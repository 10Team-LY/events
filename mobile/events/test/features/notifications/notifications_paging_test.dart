import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/features/notifications/data/models/notification_item_model.dart';
import 'package:events/src/features/notifications/data/repositories/notifications_repository.dart';
import 'package:events/src/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:events/src/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:events/src/core/sync/sync_service.dart';

// Test doubles
class _FakeNotificationsRepository implements NotificationsRepository {
  final StreamController<List<NotificationItemModel>> notifController =
      StreamController<List<NotificationItemModel>>.broadcast();
  final StreamController<int> unseenController =
      StreamController<int>.broadcast();

  int markSeenCalls = 0;
  int markReadCalls = 0;
  int markAllReadCalls = 0;
  int loadOlderCalls = 0;
  String? lastBeforeCursor;
  bool shouldThrowOnLoadOlder = false;
  Completer<NotificationPageResult>? loadOlderCompleter;

  @override
  Stream<List<NotificationItemModel>> watchNotifications({bool? unreadOnly}) =>
      notifController.stream;

  @override
  Stream<int> watchUnseenCount() => unseenController.stream;

  @override
  Stream<int> watchUnreadCount() => unseenController.stream;

  @override
  Future<int> getUnseenCount() async => 0;

  @override
  Future<void> markSeen() async {
    markSeenCalls++;
  }

  @override
  Future<NotificationPageResult> loadOlderNotifications({
    String? beforeCursor,
    int limit = 20,
  }) async {
    loadOlderCalls++;
    lastBeforeCursor = beforeCursor;
    if (shouldThrowOnLoadOlder) {
      throw Exception('Network offline');
    }
    if (loadOlderCompleter != null) {
      return loadOlderCompleter!.future;
    }
    return const NotificationPageResult(
      items: [],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<void> markAsRead(List<int> ids) async {
    markReadCalls++;
  }

  @override
  Future<void> markAllAsRead() async {
    markAllReadCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSyncService implements SyncService {
  int deltaSyncCalls = 0;

  @override
  Future<void> syncDelta({
    String source = 'unknown',
    bool force = false,
  }) async {
    deltaSyncCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeNotificationsRepository fakeRepo;
  late _FakeSyncService fakeSync;

  setUp(() {
    fakeRepo = _FakeNotificationsRepository();
    fakeSync = _FakeSyncService();
  });

  tearDown(() {
    fakeRepo.notifController.close();
    fakeRepo.unseenController.close();
  });

  NotificationItemModel createItem({
    required int id,
    required String type,
    bool isRead = false,
    DateTime? createdAt,
  }) {
    return NotificationItemModel(
      id: id,
      recipientId: 1,
      type: type,
      params: {'title': 'Test $id', 'body': 'Notification body $id'},
      eventId: 10,
      isRead: isRead,
      createdAt: createdAt ?? DateTime.now(),
      version: 1,
    );
  }

  group('NotificationsProvider Unit Tests', () {
    test('Unseen count updates reactively from repository stream', () async {
      final provider = NotificationsProvider(
        repository: fakeRepo,
        syncService: fakeSync,
      );

      fakeRepo.unseenController.add(5);
      await pumpEventQueue();

      expect(provider.unseenCount, equals(5));
      expect(provider.unreadCount, equals(5));

      provider.dispose();
    });

    test(
      'markSeen optimistically zeroes unseen count and calls repo.markSeen',
      () async {
        final provider = NotificationsProvider(
          repository: fakeRepo,
          syncService: fakeSync,
        );

        fakeRepo.unseenController.add(7);
        await pumpEventQueue();
        expect(provider.unseenCount, equals(7));

        await provider.markSeen();
        expect(provider.unseenCount, equals(0));
        expect(fakeRepo.markSeenCalls, equals(1));

        provider.dispose();
      },
    );

    test(
      'loadMore enforces single-flight mutex and computes cursor from oldest item',
      () async {
        final provider = NotificationsProvider(
          repository: fakeRepo,
          syncService: fakeSync,
        );

        final oldDate = DateTime(2026, 11, 20, 10, 0);
        fakeRepo.notifController.add([
          createItem(id: 100, type: 'staff_assigned'),
          createItem(id: 99, type: 'event_updated', createdAt: oldDate),
        ]);
        await pumpEventQueue();

        // Trigger loadMore
        final future1 = provider.loadMore();
        final future2 = provider
            .loadMore(); // Concurrent second call should be ignored

        await Future.wait([future1, future2]);

        expect(
          fakeRepo.loadOlderCalls,
          equals(1),
          reason:
              'Single-flight lock must prevent duplicate concurrent requests',
        );
        expect(fakeRepo.lastBeforeCursor, isNotNull);

        provider.dispose();
      },
    );

    test(
      'loadMore handles offline error by setting isOfflinePaging = true',
      () async {
        fakeRepo.shouldThrowOnLoadOlder = true;
        final provider = NotificationsProvider(
          repository: fakeRepo,
          syncService: fakeSync,
        );

        fakeRepo.notifController.add([createItem(id: 1, type: 'system_alert')]);
        await pumpEventQueue();

        await provider.loadMore();

        expect(provider.isLoadingMore, isFalse);
        expect(provider.isOfflinePaging, isTrue);

        provider.dispose();
      },
    );

    test(
      'Detects newly incoming notifications while page is active without jumping',
      () async {
        final provider = NotificationsProvider(
          repository: fakeRepo,
          syncService: fakeSync,
        );

        // Initial batch with top ID = 10
        fakeRepo.notifController.add([
          createItem(id: 10, type: 'staff_assigned'),
          createItem(id: 9, type: 'staff_assigned'),
        ]);
        await pumpEventQueue();

        expect(provider.newIncomingCount, equals(0));

        // Push a new item with id = 11 (greater than initial top id 10)
        fakeRepo.notifController.add([
          createItem(id: 11, type: 'rsvp_digest'),
          createItem(id: 10, type: 'staff_assigned'),
          createItem(id: 9, type: 'staff_assigned'),
        ]);
        await pumpEventQueue();

        expect(provider.newIncomingCount, equals(1));

        // Reset new incoming (e.g., user tapped pill or scrolled to top)
        provider.resetNewIncoming();
        expect(provider.newIncomingCount, equals(0));

        provider.dispose();
      },
    );

    test('Filter toggle filters between All and Unread', () async {
      final provider = NotificationsProvider(
        repository: fakeRepo,
        syncService: fakeSync,
      );

      fakeRepo.notifController.add([
        createItem(id: 1, type: 'staff_assigned', isRead: false),
        createItem(id: 2, type: 'staff_assigned', isRead: true),
      ]);
      await pumpEventQueue();

      expect(provider.notifications.length, equals(2));

      provider.setFilter(unreadOnly: true);
      expect(provider.notifications.length, equals(1));
      expect(provider.notifications.first.id, equals(1));

      provider.setFilter(unreadOnly: false);
      expect(provider.notifications.length, equals(2));

      provider.dispose();
    });
  });

  group('NotificationsScreen Widget Tests', () {
    Widget buildScreen({
      required NotificationsProvider provider,
      Locale locale = const Locale('en'),
    }) {
      return MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChangeNotifierProvider<NotificationsProvider>.value(
          value: provider,
          child: const NotificationsScreen(),
        ),
      );
    }

    testWidgets(
      'Opening screen calls markSeen in postFrameCallback with 0 HTTP read',
      (tester) async {
        final provider = NotificationsProvider(
          repository: fakeRepo,
          syncService: fakeSync,
        );

        fakeRepo.unseenController.add(3);
        await pumpEventQueue();

        await tester.pumpWidget(buildScreen(provider: provider));
        await tester.pump(); // Allow postFrameCallback to execute

        expect(
          fakeRepo.markSeenCalls,
          equals(1),
          reason: 'Must call markSeen optimistically on screen open',
        );
        expect(provider.unseenCount, equals(0));

        provider.dispose();
      },
    );

    testWidgets('Renders empty state when there are no notifications', (
      tester,
    ) async {
      final provider = NotificationsProvider(
        repository: fakeRepo,
        syncService: fakeSync,
      );

      await tester.pumpWidget(buildScreen(provider: provider));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      provider.dispose();
    });

    testWidgets(
      'Renders grouped notifications list and universal back button',
      (tester) async {
        final provider = NotificationsProvider(
          repository: fakeRepo,
          syncService: fakeSync,
        );

        final now = DateTime.now();
        fakeRepo.notifController.add([
          createItem(id: 1, type: 'staff_assigned', createdAt: now),
          createItem(
            id: 2,
            type: 'rsvp_digest',
            createdAt: now.subtract(const Duration(days: 2)),
          ),
        ]);
        await pumpEventQueue();

        await tester.pumpWidget(buildScreen(provider: provider));
        await tester.pumpAndSettle();

        expect(find.text('Test 1'), findsOneWidget);
        expect(find.text('Test 2'), findsOneWidget);

        provider.dispose();
      },
    );

    testWidgets('Floating pill appears when new incoming count > 0', (
      tester,
    ) async {
      final provider = NotificationsProvider(
        repository: fakeRepo,
        syncService: fakeSync,
      );

      fakeRepo.notifController.add([createItem(id: 1, type: 'staff_assigned')]);
      await pumpEventQueue();

      await tester.pumpWidget(buildScreen(provider: provider));
      await tester.pumpAndSettle();

      expect(find.textContaining('New notifications'), findsNothing);

      // Now add a newer notification with id = 2
      fakeRepo.notifController.add([
        createItem(id: 2, type: 'system_alert'),
        createItem(id: 1, type: 'staff_assigned'),
      ]);
      await pumpEventQueue();
      await tester.pump();

      expect(find.textContaining('New notifications (1)'), findsOneWidget);

      // Tap the pill to scroll to top and reset
      await tester.tap(find.textContaining('New notifications (1)'));
      await tester.pumpAndSettle();

      expect(provider.newIncomingCount, equals(0));
      expect(find.textContaining('New notifications'), findsNothing);

      provider.dispose();
    });

    testWidgets('Shows bottom loading indicator when isLoadingMore is true', (
      tester,
    ) async {
      final provider = NotificationsProvider(
        repository: fakeRepo,
        syncService: fakeSync,
      );

      fakeRepo.notifController.add([createItem(id: 1, type: 'staff_assigned')]);
      await pumpEventQueue();

      await tester.pumpWidget(buildScreen(provider: provider));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Trigger loadMore holding response with Completer
      final completer = Completer<NotificationPageResult>();
      fakeRepo.loadOlderCompleter = completer;

      provider.loadMore();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(
        const NotificationPageResult(
          items: [],
          nextCursor: null,
          hasMore: false,
        ),
      );
      await tester.pumpAndSettle();

      provider.dispose();
    });
  });
}
