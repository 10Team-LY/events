import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/widgets/elevated_card.dart';
import 'package:events/src/features/staff/data/models/staff_member_model.dart';
import 'package:events/src/features/staff/presentation/providers/staff_provider.dart';
import 'package:events/src/features/staff/presentation/screens/staff_details_screen.dart';

// Simple mock for StaffProvider to provide initial staff member without hitting real repositories
class _MockStaffProvider extends ChangeNotifier implements StaffProvider {
  final StaffMemberModel testStaff;
  _MockStaffProvider(this.testStaff);

  @override
  List<StaffMemberModel> get allStaff => [testStaff];

  @override
  StaffFilter get currentFilter => StaffFilter.all;

  @override
  String get searchQuery => '';

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Set<int> get selectedIds => {};

  @override
  bool get isMultiSelectMode => false;

  @override
  int get selectedCount => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final sampleStaff = StaffMemberModel(
    id: 42,
    username: 'staff_ali',
    email: 'ali@example.com',
    fullName: 'Ali Mansour',
    phoneNumber: '+218912345678',
    role: 'staff',
    isActive: true,
    status: 'active',
    assignedEventsCount: 1,
    assignedEvents: [
      const StaffAssignedEventModel(
        id: 1,
        title: 'Annual Gala 2026',
        venueName: 'Al-Safwah Hall',
      ),
    ],
  );

  Widget createSubject({
    required TextDirection direction,
    double width = 375,
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: direction,
        child: MaterialApp(
          home: ChangeNotifierProvider<StaffProvider>.value(
            value: _MockStaffProvider(sampleStaff),
            child: const StaffDetailsScreen(staffId: 42),
          ),
        ),
      ),
    );
  }

  group('StaffDetailsScreen Card Padding & Inset Tests', () {
    testWidgets(
      'all ElevatedFieldCards have padding of at least 16dp on all sides',
      (tester) async {
        await tester.pumpWidget(createSubject(direction: TextDirection.ltr));
        await tester.pumpAndSettle();

        final cardFinder = find.byType(ElevatedFieldCard);
        expect(
          cardFinder,
          findsNWidgets(3),
        ); // Profile Header, Assigned Events, Account Management

        for (final element in cardFinder.evaluate()) {
          final card = element.widget as ElevatedFieldCard;
          expect(
            card.padding,
            equals(const EdgeInsets.all(16.0)),
            reason:
                'All container cards in Staff Details must have 16dp uniform padding',
          );
        }
      },
    );

    testWidgets('title text has at least 16dp inset from card edge in LTR', (
      tester,
    ) async {
      await tester.pumpWidget(createSubject(direction: TextDirection.ltr));
      await tester.pumpAndSettle();

      final firstCardFinder = find.byType(ElevatedFieldCard).first;
      final nameFinder = find.descendant(
        of: firstCardFinder,
        matching: find.text('Ali Mansour'),
      );

      final cardTopLeft = tester.getTopLeft(firstCardFinder);
      final textTopLeft = tester.getTopLeft(nameFinder);

      // In LTR, text should be offset horizontally and vertically by at least 16dp from card top-left
      expect(textTopLeft.dx - cardTopLeft.dx, greaterThanOrEqualTo(16.0));
      expect(textTopLeft.dy - cardTopLeft.dy, greaterThanOrEqualTo(16.0));
    });

    testWidgets(
      'title text has at least 16dp inset from card edge in RTL (Arabic)',
      (tester) async {
        await tester.pumpWidget(createSubject(direction: TextDirection.rtl));
        await tester.pumpAndSettle();

        final firstCardFinder = find.byType(ElevatedFieldCard).first;
        final nameFinder = find.descendant(
          of: firstCardFinder,
          matching: find.text('Ali Mansour'),
        );

        final cardTopRight = tester.getTopRight(firstCardFinder);
        final textTopRight = tester.getTopRight(nameFinder);

        // In RTL, text should be offset from the right card edge by at least 16dp
        expect(cardTopRight.dx - textTopRight.dx, greaterThanOrEqualTo(16.0));
        expect(textTopRight.dy - cardTopRight.dy, greaterThanOrEqualTo(16.0));
      },
    );

    testWidgets(
      'renders cleanly on narrow 320px screen with 200% text scale without overflow',
      (tester) async {
        await tester.pumpWidget(
          createSubject(
            direction: TextDirection.rtl,
            width: 320,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason:
              'Must not trigger RenderFlex overflow on narrow 320px with high font scale',
        );
        final firstCardFinder = find.byType(ElevatedFieldCard).first;
        expect(
          find.descendant(
            of: firstCardFinder,
            matching: find.text('Ali Mansour'),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
