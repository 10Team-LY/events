import 'dart:async';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/network/connectivity/action_policy.dart';
import 'package:events/src/core/network/connectivity/connectivity_gate.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/connectivity/connectivity_state.dart';
import 'package:events/src/core/widgets/app_toast.dart';

class MockConnectivityMonitor extends ChangeNotifier
    with WidgetsBindingObserver
    implements ConnectivityMonitor {
  ConnectivityState _state;

  MockConnectivityMonitor([ConnectivityState? state])
    : _state = state ?? ConnectivityState.initial();

  @override
  ConnectivityState get state => _state;

  @override
  bool get isOnline => _state.isOnline;

  @override
  bool get isOffline => _state.isOffline;

  @override
  bool get isReconnecting => _state.isReconnecting;

  @override
  bool get isChecking => _state.isChecking;

  @override
  NetworkType get connectionType => _state.networkType;

  @override
  bool get isValidated => _state.isValidated;

  @override
  DateTime? get lastOnlineAt => _state.lastOnlineAt;

  @override
  DateTime? get lastChangedAt => _state.lastChangedAt;

  @override
  void init() {}

  void setState(ConnectivityState newState) {
    _state = newState;
    notifyListeners();
  }

  @override
  void onApiSuccess() {}

  @override
  void onNetworkError(dynamic error) {}

  @override
  void simulateLifecycleChange(AppLifecycleState state) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget createTestApp({
  required Widget child,
  required MockConnectivityMonitor monitor,
  Locale locale = const Locale('en'),
}) {
  return ChangeNotifierProvider<ConnectivityMonitor>.value(
    value: monitor,
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Builder(builder: (context) => child)),
    ),
  );
}

void main() {
  group('ActionPolicy & AppAction Registry', () {
    test('Offline-capable actions map correctly', () {
      const offlineActions = [
        AppAction.completeTask,
        AppAction.reopenTask,
        AppAction.editTask,
        AppAction.changeRsvp,
        AppAction.assignTable,
        AppAction.editCompanions,
        AppAction.editGuest,
        AppAction.groupMembership,
        AppAction.editEvent,
        AppAction.checkInScan,
      ];

      for (final action in offlineActions) {
        expect(
          action.policy,
          ActionPolicy.offlineCapable,
          reason: '${action.name} should be offlineCapable',
        );
      }
    });

    test('Online-only actions map correctly', () {
      const onlineActions = [
        AppAction.createEvent,
        AppAction.createVenue,
        AppAction.createStaff,
        AppAction.createTask,
        AppAction.createGuest,
        AppAction.deleteItem,
        AppAction.sendInvitations,
        AppAction.copyFromEvent,
        AppAction.exportData,
        AppAction.changePassword,
        AppAction.logoutAll,
        AppAction.deleteAccount,
        AppAction.resetPassword,
        AppAction.manualSync,
      ];

      for (final action in onlineActions) {
        expect(
          action.policy,
          ActionPolicy.onlineOnly,
          reason: '${action.name} should be onlineOnly',
        );
      }
    });

    test('Prompt-offline actions map correctly', () {
      expect(AppAction.bulkImport.policy, ActionPolicy.promptOffline);
    });
  });

  group('ConnectivityGate', () {
    late MockConnectivityMonitor monitor;

    setUp(() {
      monitor = MockConnectivityMonitor(ConnectivityState.offline());
    });

    tearDown(() {
      AppToast.dismiss();
    });

    testWidgets(
      'Offline-capable action allowed immediately when offline with 0 network calls',
      (tester) async {
        bool? result;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: ElevatedButton(
              onPressed: () async {
                result = await ConnectivityGate.ensureActionAllowed(
                  tester.element(find.byType(ElevatedButton)),
                  action: AppAction.editEvent,
                  monitorOverride: monitor,
                );
              },
              child: const Text('Edit Event'),
            ),
          ),
        );

        await tester.tap(find.text('Edit Event'));
        await tester.pump();

        expect(result, isTrue);
        expect(find.byType(BottomSheet), findsNothing);
      },
    );

    testWidgets(
      'Online-only action allowed immediately when monitor is online',
      (tester) async {
        monitor.setState(ConnectivityState.online());

        bool? result;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: ElevatedButton(
              onPressed: () async {
                result = await ConnectivityGate.ensureActionAllowed(
                  tester.element(find.byType(ElevatedButton)),
                  action: AppAction.createEvent,
                  monitorOverride: monitor,
                );
              },
              child: const Text('Create Event'),
            ),
          ),
        );

        await tester.tap(find.text('Create Event'));
        await tester.pump();

        expect(result, isTrue);
        expect(find.byType(BottomSheet), findsNothing);
      },
    );

    testWidgets(
      'Online-only action blocked when offline, triggers AppToast warning and returns false',
      (tester) async {
        bool? result;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: ElevatedButton(
              onPressed: () async {
                result = await ConnectivityGate.ensureActionAllowed(
                  tester.element(find.byType(ElevatedButton)),
                  action: AppAction.createEvent,
                  monitorOverride: monitor,
                );
              },
              child: const Text('Create Event'),
            ),
          ),
        );

        await tester.tap(find.text('Create Event'));
        await tester.pump();

        expect(result, isFalse);
        // Zero bottom sheets or modal dialogs opened
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(Dialog), findsNothing);
        // Toast notification is displayed in overlay
        expect(
          find.text(
            'No internet connection. Please check your connection and try again.',
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'Prompt-offline allows local outbox write and shows confirmation toast',
      (tester) async {
        bool? result;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: ElevatedButton(
              onPressed: () async {
                result = await ConnectivityGate.ensureActionAllowed(
                  tester.element(find.byType(ElevatedButton)),
                  action: AppAction.bulkImport,
                  monitorOverride: monitor,
                );
              },
              child: const Text('Bulk Import'),
            ),
          ),
        );

        await tester.tap(find.text('Bulk Import'));
        await tester.pump();

        expect(result, isTrue);
        expect(
          find.text(
            'Changes saved locally and will sync when internet is available.',
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
      },
    );
  });

  group('OnlineOnlyButton Widget', () {
    late MockConnectivityMonitor monitor;

    setUp(() {
      monitor = MockConnectivityMonitor(ConnectivityState.offline());
    });

    tearDown(() {
      AppToast.dismiss();
    });

    testWidgets(
      'Renders offline cloud badge when offline and blocks action on tap',
      (tester) async {
        var wasPressed = false;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: OnlineOnlyButton(
              action: AppAction.createEvent,
              label: 'New Event',
              onPressed: () => wasPressed = true,
            ),
          ),
        );

        // Offline badge is displayed
        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
        expect(find.text('New Event'), findsOneWidget);

        // Tapping blocks action and shows non-blocking toast
        await tester.tap(find.text('New Event'));
        await tester.pump();

        expect(wasPressed, isFalse);
        expect(
          find.text(
            'No internet connection. Please check your connection and try again.',
          ),
          findsOneWidget,
        );
        expect(find.byType(BottomSheet), findsNothing);
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'Invokes onPressed immediately when online without badge or sheet',
      (tester) async {
        monitor.setState(ConnectivityState.online());

        var wasPressed = false;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: OnlineOnlyButton(
              action: AppAction.createEvent,
              label: 'New Event',
              onPressed: () => wasPressed = true,
            ),
          ),
        );

        expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);

        await tester.tap(find.text('New Event'));
        await tester.pump();

        expect(wasPressed, isTrue);
        expect(find.byType(BottomSheet), findsNothing);
      },
    );
  });

  group('ConnectivityGate.runAction', () {
    late MockConnectivityMonitor monitor;

    setUp(() {
      monitor = MockConnectivityMonitor(ConnectivityState.online());
    });

    tearDown(() {
      AppToast.dismiss();
    });

    testWidgets(
      'Executes successfully and returns result when within timeout',
      (tester) async {
        String? result;
        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await ConnectivityGate.runAction<String>(
                    context,
                    onRequest: () async => 'success_data',
                  );
                },
                child: const Text('Execute'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Execute'));
        await tester.pump();

        expect(result, 'success_data');
      },
    );

    testWidgets('Handles TimeoutException by showing unreachable toast', (
      tester,
    ) async {
      String? result;
      Object? capturedError;

      await tester.pumpWidget(
        createTestApp(
          monitor: monitor,
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await ConnectivityGate.runAction<String>(
                  context,
                  timeout: const Duration(milliseconds: 50),
                  onRequest: () async {
                    await Future.delayed(const Duration(milliseconds: 200));
                    return 'delayed_data';
                  },
                  onError: (e) => capturedError = e,
                );
              },
              child: const Text('Execute Timeout'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Execute Timeout'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(result, isNull);
      expect(capturedError, isA<TimeoutException>());
      expect(
        find.text('Unable to reach the server. Please try again later.'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets(
      'Handles Dio connectionError by showing unreachable toast in Arabic',
      (tester) async {
        String? result;
        Object? capturedError;

        await tester.pumpWidget(
          createTestApp(
            locale: const Locale('ar'),
            monitor: monitor,
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await ConnectivityGate.runAction<String>(
                    context,
                    onRequest: () async {
                      throw DioException(
                        requestOptions: RequestOptions(path: '/api/test/'),
                        type: DioExceptionType.connectionError,
                      );
                    },
                    onError: (e) => capturedError = e,
                  );
                },
                child: const Text('Execute ConnectionError'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Execute ConnectionError'));
        await tester.pump();

        expect(result, isNull);
        expect(capturedError, isA<DioException>());
        expect(
          find.text(
            'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.',
          ),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'Blocks onlineOnly action if offline without executing onRequest',
      (tester) async {
        monitor.setState(ConnectivityState.offline());
        var executed = false;

        await tester.pumpWidget(
          createTestApp(
            monitor: monitor,
            child: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  await ConnectivityGate.runAction<void>(
                    context,
                    action: AppAction.createEvent,
                    onRequest: () async {
                      executed = true;
                    },
                  );
                },
                child: const Text('Execute Offline OnlineOnly'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Execute Offline OnlineOnly'));
        await tester.pump();

        expect(executed, isFalse);
        expect(
          find.text(
            'No internet connection. Please check your connection and try again.',
          ),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 5));
      },
    );
  });
}
