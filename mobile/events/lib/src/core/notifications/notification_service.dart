import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../firebase_options.dart';
import '../../features/staff_shell/presentation/providers/staff_capabilities_provider.dart';
import '../live_update/live_update_event.dart';
import '../live_update/live_update_service.dart';
import '../network/api_constants.dart';
import '../network/connectivity/connectivity_monitor.dart';
import '../network/dio_client.dart';
import '../providers/auth_provider.dart';
import '../sync/sync_service.dart';
import '../utils/secure_storage_service.dart';

/// Top-level background message handler executed in an isolated Dart background port.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM_BG_MSG] Received ID: ${message.messageId}, type: ${message.data['type']}');
  // Background wake-up payloads are data-only and safe to ignore or process locally
}

/// Abstract contract for NotificationService (Dependency Inversion / SOLID)
abstract class INotificationService {
  Future<void> initialize();
  Future<String?> getToken();
  Future<void> registerDeviceToken({String? forceToken});
  Future<void> unregisterDeviceToken({bool skipRemoteRequest = false});
  void attachSyncService(SyncService syncService);
  void attachConnectivityMonitor(ConnectivityMonitor connectivityMonitor);
  void attachRouter(GoRouter router);
  bool get isInitialized;
}

class NotificationService with WidgetsBindingObserver implements INotificationService {
  static NotificationService? _instance;
  static NotificationService get instance => _instance ??= NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final SecureStorageService _secureStorage = SecureStorageService();
  DioClient? _dioClient;
  SyncService? _syncService;
  ConnectivityMonitor? _connectivityMonitor;
  AuthProvider? _authProvider;
  StaffCapabilitiesProvider? _staffCapabilitiesProvider;
  GoRouter? _router;

  bool _isInitialized = false;
  Completer<void>? _initCompleter;
  Future<void>? _activeRegistrationFlight;
  String? _lastRegisteredToken;
  String? _lastRegisteredTenantSlug;
  String? _lastRegisteredUsername;
  StreamSubscription<String>? _tokenRefreshSub;

  int? _lastRegistrationStatusCode;
  DateTime? _lastRegistrationTime;
  DateTime? _lastMessageReceivedTime;
  String? _lastMessageReceivedType;

  int? get lastRegistrationStatusCode => _lastRegistrationStatusCode;
  DateTime? get lastRegistrationTime => _lastRegistrationTime;
  DateTime? get lastMessageReceivedTime => _lastMessageReceivedTime;
  String? get lastMessageReceivedType => _lastMessageReceivedType;
  String? get lastRegisteredToken => _lastRegisteredToken;
  SyncService? get syncService => _syncService;

  static const String channelId = 'guestflow_high_importance';
  static const String channelName = 'GuestFlow Notifications';
  static const String channelDescription = 'High importance notifications for events, gate check-in, and tasks.';

  NotificationService._internal();

  @visibleForTesting
  factory NotificationService.withDependencies({
    DioClient? dioClient,
    SyncService? syncService,
    ConnectivityMonitor? connectivityMonitor,
  }) {
    final s = NotificationService._internal();
    s._dioClient = dioClient;
    s._syncService = syncService;
    s._connectivityMonitor = connectivityMonitor;
    return s;
  }

  @override
  bool get isInitialized => _isInitialized;

  @override
  void attachSyncService(SyncService syncService) {
    _syncService = syncService;
    LiveUpdateService.instance.attachSyncService(syncService);
  }

  @override
  void attachConnectivityMonitor(ConnectivityMonitor connectivityMonitor) {
    _connectivityMonitor = connectivityMonitor;
    _connectivityMonitor?.addListener(_onConnectivityChanged);
  }

  @override
  void attachRouter(GoRouter router) {
    _router = router;
  }

  void attachDioClient(DioClient dioClient) {
    _dioClient = dioClient;
    // As soon as DioClient is attached, trigger device registration if already initialized
    if (_isInitialized) {
      unawaited(registerDeviceToken());
    }
  }

  void attachAuthProvider(AuthProvider authProvider) {
    _authProvider = authProvider;
  }

  void attachStaffCapabilitiesProvider(StaffCapabilitiesProvider provider) {
    _staffCapabilitiesProvider = provider;
  }

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;
    if (_initCompleter != null) return _initCompleter!.future;

    _initCompleter = Completer<void>();
    try {
      // 1. Initialize Firebase with platform credentials safely
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      // Register top-level background handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // 2. Initialize Local Notifications for foreground displays
      await _initLocalNotifications();

      // Configure foreground presentation options
      if (!kIsWeb) {
        await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      // 3. Configure FCM listeners FIRST so notifications are captured immediately
      _initFCMListeners();

      // 4. Request permissions (Android 13+ & iOS) asynchronously without blocking listeners
      unawaited(_requestNotificationPermissions());

      // 5. Observe app lifecycle state to check registration on app resume
      WidgetsBinding.instance.addObserver(this);

      _isInitialized = true;
      _initCompleter?.complete();
      debugPrint('[NOTIF_SERVICE] Initialized successfully with FCM');

      // 6. Trigger device token registration now that FCM and local notifications are ready
      unawaited(registerDeviceToken());
    } catch (e) {
      // STARTUP SAFETY: Never crash or block offline startup if Firebase options fail
      _isInitialized = false;
      _initCompleter?.complete();
      debugPrint('[NOTIF_INIT_WARN] Firebase initialization gracefully disabled: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@drawable/ic_notification');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        if (response.payload != null) {
          _handlePayloadNavigation(response.payload!);
        }
      },
    );

    // Create high-importance Android channel
    if (!kIsWeb && Platform.isAndroid) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.max,
          enableVibration: true,
          showBadge: true,
          playSound: true,
        ),
      );
    }
  }

  Future<void> _requestNotificationPermissions() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      debugPrint('[NOTIF_PERMISSION] Status: ${settings.authorizationStatus}');

      // Android 13+ runtime POST_NOTIFICATIONS permission request
      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final androidGranted = await androidPlugin?.requestNotificationsPermission();
        debugPrint('[NOTIF_ANDROID_PERMISSION] Granted: $androidGranted');
      }
    } catch (e) {
      debugPrint('[NOTIF_PERMISSION_ERROR] $e');
    }
  }

  void _initFCMListeners() {
    // 1. Token Refresh
    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      debugPrint('[FCM_TOKEN_REFRESH] Received fresh token');
      registerDeviceToken(forceToken: newToken);
    });

    // 2. Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('[FCM_FOREGROUND] Received: ${message.messageId}, type: ${message.data['type']}');
      _dispatchMessage(message, isForeground: true);
    });

    // 3. User taps notification while app was in background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM_OPENED_APP] Tapped notification: ${message.messageId}');
      _dispatchMessage(message, isForeground: false, isUserTap: true);
    });

    // 4. Initial notification when launched from terminated state
    FirebaseMessaging.instance.getInitialMessage().then((initialMessage) {
      if (initialMessage != null) {
        debugPrint('[FCM_INITIAL_MSG] Opened from terminated state: ${initialMessage.messageId}');
        _dispatchMessage(initialMessage, isForeground: false, isUserTap: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('[NOTIF_RESUME] App resumed. Verifying device registration & triggering delta sync.');
      registerDeviceToken();
      final isOnline = _connectivityMonitor?.isOnline ?? true;
      final isAuthed = _authProvider?.isAuthenticated ?? true;
      if (isOnline && isAuthed && _syncService != null) {
        unawaited(_syncService!.syncDelta(source: 'app_resumed', force: true));
      }
    }
  }

  void _onConnectivityChanged() {
    if (_connectivityMonitor?.isOnline == true && _lastRegisteredToken == null) {
      registerDeviceToken();
    }
  }

  void _dispatchMessage(
    RemoteMessage message, {
    required bool isForeground,
    bool isUserTap = false,
  }) {
    final type = message.data['type']?.toString();
    final eventIdStr = message.data['event_id']?.toString();

    // Record diagnostics telemetry
    _lastMessageReceivedTime = DateTime.now();
    _lastMessageReceivedType = type;

    // 1. Dispatch targeted LiveUpdate event (triggers coalesced delta sync & emits scopes to screens)
    final liveUpdateEvent = LiveUpdateEvent.fromPushData(
      data: message.data,
      source: isForeground ? 'push_foreground' : (isUserTap ? 'push_tap' : 'push_background'),
    );
    LiveUpdateService.instance.dispatch(liveUpdateEvent);

    // 2. Deep-link navigation on user tap
    if (isUserTap) {
      _navigateToEventOrInbox(eventIdStr);
      return;
    }

    // 3. Foreground display if notification title exists and not silent data-only
    final title = message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();

    if (isForeground && title != null && title.trim().isNotEmpty) {
      // Ensure positive 31-bit integer for Android NotificationManagerCompat
      final safeId = (message.messageId?.hashCode ?? message.hashCode).abs() & 0x7FFFFFFF;
      _showLocalNotification(
        id: safeId,
        title: title,
        body: body ?? '',
        payload: jsonEncode(message.data),
      );
    }
  }

  Future<void> _showLocalNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@drawable/ic_notification',
        playSound: true,
        enableVibration: true,
        channelShowBadge: true,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _localNotifications.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
      debugPrint('[NOTIF_LOCAL_SHOWN] Displayed foreground notification #$id: $title');
    } catch (e, stack) {
      debugPrint('[NOTIF_LOCAL_ERROR] Failed displaying local notification #$id: $e\n$stack');
    }
  }

  void _navigateToEventOrInbox(String? eventIdStr) {
    final parsedId = eventIdStr != null ? int.tryParse(eventIdStr) : null;
    if (parsedId != null) {
      final isRegularStaff =
          (_authProvider?.isStaff ?? false) && !(_authProvider?.isSupervisor ?? false);
      if (isRegularStaff) {
        _staffCapabilitiesProvider?.setActiveEventId(parsedId);
        _router?.go('/home');
      } else {
        _router?.push('/events/$parsedId');
      }
    } else {
      _router?.push('/notifications');
    }
  }

  void _handlePayloadNavigation(String payloadStr) {
    try {
      final map = jsonDecode(payloadStr);
      _navigateToEventOrInbox(map['event_id']?.toString());
    } catch (_) {
      _router?.push('/notifications');
    }
  }

  @override
  Future<String?> getToken() async {
    if (!_isInitialized && _initCompleter != null) {
      await _initCompleter!.future;
    }
    if (!_isInitialized) {
      await initialize();
    }
    if (!_isInitialized) {
      debugPrint('[FCM_GET_TOKEN_SKIPPED] Firebase not initialized');
      return null;
    }
    try {
      if (!kIsWeb && Platform.isIOS) {
        final apnsToken = await FirebaseMessaging.instance.getAPNSToken();
        debugPrint('[FCM_APNS_TOKEN] APNS Token: $apnsToken');
      }
      final token = await FirebaseMessaging.instance.getToken();
      return token;
    } catch (e) {
      debugPrint('[FCM_GET_TOKEN_ERROR] $e');
      return null;
    }
  }

  @override
  Future<void> registerDeviceToken({String? forceToken}) async {
    // 1. Single-Flight Mutex: If registration is already in flight, coalesce and await active flight
    if (_activeRegistrationFlight != null) {
      debugPrint('[NOTIF_REGISTER_SKIPPED] Device registration already in flight. Awaiting active flight.');
      await _activeRegistrationFlight;
      return;
    }

    final completer = Completer<void>();
    _activeRegistrationFlight = completer.future;

    try {
      if (!_isInitialized && _initCompleter != null) {
        await _initCompleter!.future;
      }
      if (!_isInitialized) {
        await initialize();
      }
      if (!_isInitialized) {
        debugPrint('[NOTIF_REGISTER_SKIPPED] Service not initialized.');
        return;
      }

      final accessToken = await _secureStorage.readAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        debugPrint('[NOTIF_REGISTER_SKIPPED] User not authenticated yet.');
        return;
      }

      final token = forceToken ?? await getToken();
      if (token == null || token.isEmpty) {
        debugPrint('[NOTIF_REGISTER_SKIPPED] FCM token is null or empty.');
        return;
      }

      // If DioClient is attaching during app cold boot, wait briefly
      if (_dioClient == null) {
        for (var i = 0; i < 20; i++) {
          if (_dioClient != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }

      final dio = _dioClient?.dio;
      if (dio == null) {
        debugPrint('[NOTIF_REGISTER_SKIPPED] DioClient not attached yet after wait.');
        return;
      }

      final currentTenant = await _secureStorage.readTenantSlug();
      final currentUsername = await _secureStorage.readUsername();
      final isSameSession = forceToken == null &&
          _lastRegisteredToken != null &&
          _lastRegisteredToken == token &&
          _lastRegisteredTenantSlug == currentTenant &&
          _lastRegisteredUsername == currentUsername;

      if (isSameSession) {
        debugPrint('[NOTIF_REGISTER_SKIPPED] Token already registered for active session.');
        return;
      }

      final isOnline = _connectivityMonitor?.isOnline ?? true;
      if (!isOnline) {
        debugPrint('[NOTIF_REGISTER_SKIPPED] Device currently offline.');
        return;
      }

      final platform = kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android');
      final prefix = token.length > 12 ? '${token.substring(0, 12)}...' : token;
      debugPrint('[NOTIF_REGISTER_POST] Registering device token ($prefix) with platform=$platform');

      final resp = await dio.post(
        ApiConstants.notificationsDevices,
        data: {
          'token': token,
          'platform': platform,
          'locale': 'ar',
          'app_version': '1.0.0',
        },
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        _lastRegisteredToken = token;
        _lastRegisteredTenantSlug = currentTenant;
        _lastRegisteredUsername = currentUsername;
        _lastRegistrationStatusCode = resp.statusCode;
        _lastRegistrationTime = DateTime.now();
        debugPrint('[NOTIF_DEVICE_REGISTERED] Token registered with backend successfully (Status ${resp.statusCode}).');
      } else {
        _lastRegistrationStatusCode = resp.statusCode;
      }
    } catch (e) {
      _lastRegistrationStatusCode = (e is DioException) ? e.response?.statusCode ?? 500 : 500;
      debugPrint('[NOTIF_DEVICE_REGISTER_WARN] Failed registering device token: $e');
    } finally {
      completer.complete();
      _activeRegistrationFlight = null;
    }
  }

  @override
  Future<void> unregisterDeviceToken({bool skipRemoteRequest = false}) async {
    final token = _lastRegisteredToken ?? await getToken();
    _lastRegisteredToken = null;
    _lastRegisteredTenantSlug = null;
    _lastRegisteredUsername = null;

    if (!skipRemoteRequest && token != null && token.isNotEmpty) {
      try {
        final dio = _dioClient?.dio;
        if (dio != null) {
          final prefix = token.length > 12 ? '${token.substring(0, 12)}...' : token;
          debugPrint('[NOTIF_UNREGISTER_POST] Unregistering token ($prefix) from backend...');
          final resp = await dio.post(
            ApiConstants.notificationsDevicesUnregister,
            data: {'token': token},
          );
          debugPrint('[NOTIF_DEVICE_UNREGISTERED] Device token unregistered from backend (Status ${resp.statusCode}).');
        }
      } catch (e) {
        debugPrint('[NOTIF_DEVICE_UNREGISTER_WARN] Best-effort unregister failed: $e');
      }
    }

    try {
      await _localNotifications.cancelAll();
    } catch (_) {}

    try {
      if (_isInitialized) {
        await FirebaseMessaging.instance.deleteToken();
        debugPrint('[NOTIF_FCM_TOKEN_DELETED] Local FCM token deleted.');
      }
    } catch (e) {
      debugPrint('[NOTIF_FCM_DELETE_WARN] Local FCM token deletion error: $e');
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tokenRefreshSub?.cancel();
    _connectivityMonitor?.removeListener(_onConnectivityChanged);
  }
}
