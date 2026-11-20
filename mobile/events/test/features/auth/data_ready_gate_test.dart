import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:events/src/core/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('isBootstrapComplete returns true when cursor is 0 and lastBootstrapAt is present', () async {
    expect(await db.isBootstrapComplete(), isFalse);

    await db.applySyncChanges(
      changes: {},
      deleted: {},
      cursor: 0,
      serverTime: '2026-11-13T18:30:00Z',
    );

    expect(await db.isBootstrapComplete(), isTrue);
  });

  test('hasTier1Data returns false for empty database and true after venue insertion', () async {
    expect(await db.hasTier1Data(), isFalse);

    await db.applySyncChanges(
      changes: {
        'venues': [
          {'id': 1, 'name': 'New Hall', 'is_active': true}
        ]
      },
      deleted: {},
      cursor: 1,
    );

    expect(await db.hasTier1Data(), isTrue);
  });
}
