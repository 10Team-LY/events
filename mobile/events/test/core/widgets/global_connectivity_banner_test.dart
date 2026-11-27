import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/network/connectivity/connectivity_monitor.dart';
import 'package:events/src/core/network/connectivity/connectivity_state.dart';
import 'package:events/src/core/widgets/global_connectivity_banner.dart';
import 'package:events/src/core/sync/sync_service.dart';

class TestableConnectivityMonitor extends ChangeNotifier
    implements ConnectivityMonitor {
  ConnectivityState _state;

  TestableConnectivityMonitor([ConnectivityState? state])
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

  void setState(ConnectivityState newState) {
    _state = newState;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('GlobalConnectivityBanner Widget Tests', () {
    late TestableConnectivityMonitor monitor;

    setUp(() {
      monitor = TestableConnectivityMonitor();
    });

    Widget createTestApp({
      required Widget child,
      Locale locale = const Locale('en'),
      SyncService? syncService,
    }) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ConnectivityMonitor>.value(value: monitor),
          if (syncService != null)
            ChangeNotifierProvider<SyncService>.value(value: syncService),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets('Renders offline warning banner when monitor is offline', (
      tester,
    ) async {
      monitor.setState(ConnectivityState.offline());

      await tester.pumpWidget(
        createTestApp(child: const GlobalConnectivityBanner()),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("You're offline. Your changes are saved locally."),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    });

    testWidgets('Renders Arabic text correctly when in RTL Arabic locale', (
      tester,
    ) async {
      monitor.setState(ConnectivityState.offline());

      await tester.pumpWidget(
        createTestApp(
          child: const GlobalConnectivityBanner(),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('أنت غير متصل بالإنترنت. تم حفظ التغييرات محلياً.'),
        findsOneWidget,
      );
    });

    testWidgets('Renders reconnecting banner with spinner when reconnecting', (
      tester,
    ) async {
      monitor.setState(
        ConnectivityState(
          status: ConnectivityStatus.reconnecting,
          networkType: NetworkType.wifi,
          isValidated: true,
        ),
      );

      await tester.pumpWidget(
        createTestApp(child: const GlobalConnectivityBanner()),
      );
      await tester.pump();

      expect(find.text('Reconnecting to network...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('Renders reconnecting banner in Arabic when reconnecting', (
      tester,
    ) async {
      monitor.setState(
        ConnectivityState(
          status: ConnectivityStatus.reconnecting,
          networkType: NetworkType.wifi,
          isValidated: true,
        ),
      );

      await tester.pumpWidget(
        createTestApp(
          locale: const Locale('ar'),
          child: const GlobalConnectivityBanner(),
        ),
      );
      await tester.pump();

      expect(find.text('جارٍ إعادة الاتصال بالشبكة...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
      'Hides completely when online and idle (silent background sync)',
      (tester) async {
        monitor.setState(ConnectivityState.online());

        await tester.pumpWidget(
          createTestApp(child: const GlobalConnectivityBanner()),
        );
        await tester.pumpAndSettle();

        expect(
          find.text("You're offline. Your changes are saved locally."),
          findsNothing,
        );
        expect(find.text("You're back online."), findsNothing);
        expect(find.text('Reconnecting to network...'), findsNothing);
        expect(find.text('Synchronizing pending changes...'), findsNothing);
        expect(find.text('جارٍ مزامنة التغييرات المعلقة...'), findsNothing);
      },
    );

    testWidgets(
      'Wraps child in dedicated layout height pushing screen content down without overlap',
      (tester) async {
        monitor.setState(ConnectivityState.offline());

        await tester.pumpWidget(
          createTestApp(
            child: const GlobalConnectivityBanner(
              child: Text('Screen Content Below Banner'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Banner message is visible
        expect(
          find.text("You're offline. Your changes are saved locally."),
          findsOneWidget,
        );

        // Child screen content is rendered inside the layout
        expect(find.text('Screen Content Below Banner'), findsOneWidget);

        // Banner and screen content both exist simultaneously in separate vertical layout positions
        final bannerPos = tester.getTopLeft(
          find.text("You're offline. Your changes are saved locally."),
        );
        final contentPos = tester.getTopLeft(
          find.text('Screen Content Below Banner'),
        );
        expect(contentPos.dy, greaterThan(bannerPos.dy));
      },
    );
  });
}
