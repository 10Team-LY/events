import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Venues Hub Sheet Header does not overflow in 42.4px box', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 411.4,
              height:
                  42.4, // Exact height that threw the 6.6px overflow exception
              child: LayoutBuilder(
                builder: (context, sheetConstraints) {
                  final isVeryCompact = sheetConstraints.maxHeight < 48;
                  return Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: Column(
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Center(
                              child: Container(
                                width: 36,
                                height: 4,
                                margin: EdgeInsets.only(
                                  top: isVeryCompact ? 4 : 6,
                                  bottom: isVeryCompact ? 2 : 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: isVeryCompact ? 1 : 2,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: const [
                                      Icon(
                                        Icons.location_city_rounded,
                                        size: 15,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'VENUES (5)',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: const [
                                      Text(
                                        'Drag up for list',
                                        style: TextStyle(fontSize: 10.5),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(
                                        Icons.keyboard_arrow_up_rounded,
                                        size: 15,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (!isVeryCompact)
                          const Divider(height: 1, thickness: 1),
                        Expanded(
                          child: ListView(children: const [Text('Item 1')]),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('VENUES (5)'), findsOneWidget);
  });

  testWidgets(
    'Venues Hub Sheet Header does not overflow in 35px extreme constraint',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 411.4,
                height: 35.0,
                child: LayoutBuilder(
                  builder: (context, sheetConstraints) {
                    final isVeryCompact = sheetConstraints.maxHeight < 48;
                    return Container(
                      decoration: const BoxDecoration(color: Colors.white),
                      child: Column(
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: Container(
                                  width: 36,
                                  height: 4,
                                  margin: EdgeInsets.only(
                                    top: isVeryCompact ? 4 : 6,
                                    bottom: isVeryCompact ? 2 : 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: isVeryCompact ? 1 : 2,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: const [
                                        Icon(
                                          Icons.location_city_rounded,
                                          size: 15,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'VENUES (0)',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: const [
                                        Text(
                                          'Drag up for list',
                                          style: TextStyle(fontSize: 10.5),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(
                                          Icons.keyboard_arrow_up_rounded,
                                          size: 15,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (!isVeryCompact)
                            const Divider(height: 1, thickness: 1),
                          Expanded(
                            child: ListView(children: const [Text('Empty')]),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('VENUES (0)'), findsOneWidget);
    },
  );
}
