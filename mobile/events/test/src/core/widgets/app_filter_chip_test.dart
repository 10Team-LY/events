import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/widgets/app_filter_chip.dart';

void main() {
  Widget buildThemedWidget({
    required Widget child,
    Brightness brightness = Brightness.light,
  }) {
    return MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppFilterChip Light Mode', () {
    testWidgets('unselected chip has subtle grey background and dark text', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildThemedWidget(
          brightness: Brightness.light,
          child: const AppFilterChip(label: 'All', isSelected: false),
        ),
      );

      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFFF2F2F2));

      final text = tester.widget<Text>(find.text('All'));
      expect(text.style?.color, const Color(0xFF0F0F0F));
      expect(text.style?.fontWeight, FontWeight.w500);
    });

    testWidgets(
      'selected chip inverts to high-contrast black background and white text',
      (tester) async {
        await tester.pumpWidget(
          buildThemedWidget(
            brightness: Brightness.light,
            child: const AppFilterChip(label: 'Music', isSelected: true),
          ),
        );

        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.color, const Color(0xFF0F0F0F));

        final text = tester.widget<Text>(find.text('Music'));
        expect(text.style?.color, const Color(0xFFFFFFFF));
        expect(text.style?.fontWeight, FontWeight.w600);
      },
    );
  });

  group('AppFilterChip Dark Mode', () {
    testWidgets(
      'unselected chip has translucent dark background and light text',
      (tester) async {
        await tester.pumpWidget(
          buildThemedWidget(
            brightness: Brightness.dark,
            child: const AppFilterChip(label: 'Gaming', isSelected: false),
          ),
        );

        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.color, const Color(0xFF272727));

        final text = tester.widget<Text>(find.text('Gaming'));
        expect(text.style?.color, isNotNull);
        expect(text.style?.fontWeight, FontWeight.w500);
      },
    );

    testWidgets(
      'selected chip inverts to high-contrast white background and black text',
      (tester) async {
        await tester.pumpWidget(
          buildThemedWidget(
            brightness: Brightness.dark,
            child: const AppFilterChip(label: 'Podcasts', isSelected: true),
          ),
        );

        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final decoration = container.decoration as BoxDecoration;
        expect(decoration.color, const Color(0xFFF1F1F1));

        final text = tester.widget<Text>(find.text('Podcasts'));
        expect(text.style?.color, const Color(0xFF0F0F0F));
        expect(text.style?.fontWeight, FontWeight.w600);
      },
    );
  });

  group('AppFilterChip Features', () {
    testWidgets('renders count badge correctly', (tester) async {
      await tester.pumpWidget(
        buildThemedWidget(
          child: const AppFilterChip(
            label: 'VIP',
            count: 14,
            isSelected: false,
          ),
        ),
      );

      expect(find.text('VIP (14)'), findsOneWidget);
    });

    testWidgets('triggers onTap callback when tapped', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        buildThemedWidget(
          child: AppFilterChip(
            label: 'Live',
            isSelected: false,
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.text('Live'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('renders leading avatar or icon', (tester) async {
      await tester.pumpWidget(
        buildThemedWidget(
          child: const AppFilterChip(
            label: 'Group A',
            avatar: CircleAvatar(radius: 4, backgroundColor: Colors.green),
          ),
        ),
      );

      expect(find.byType(CircleAvatar), findsOneWidget);
    });

    testWidgets('AppFilterChip.action renders action icon and label', (
      tester,
    ) async {
      bool actionTapped = false;
      await tester.pumpWidget(
        buildThemedWidget(
          child: AppFilterChip.action(
            label: 'New Group',
            icon: Icons.add,
            onTap: () => actionTapped = true,
          ),
        ),
      );

      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.text('New Group'), findsOneWidget);

      await tester.tap(find.text('New Group'));
      expect(actionTapped, isTrue);
    });
  });

  group('AppFilterBar', () {
    testWidgets('renders multiple filter chips horizontally', (tester) async {
      await tester.pumpWidget(
        buildThemedWidget(
          child: const AppFilterBar(
            children: [
              AppFilterChip(label: 'All', isSelected: true),
              AppFilterChip(label: 'VIP', count: 5),
              AppFilterChip(label: 'Family', count: 12),
            ],
          ),
        ),
      );

      expect(find.text('All'), findsOneWidget);
      expect(find.text('VIP (5)'), findsOneWidget);
      expect(find.text('Family (12)'), findsOneWidget);
    });
  });
}
