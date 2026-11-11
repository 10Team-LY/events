import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/network/dio_client.dart';
import 'package:events/src/core/utils/idempotency_utils.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/guests/data/repositories/guest_repository.dart';
import 'package:events/src/features/guests/data/repositories/directory_guest_repository.dart';

class MockHttpAdapter implements HttpClientAdapter {
  final Map<String, dynamic> Function(RequestOptions options) handler;

  MockHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final responseMap = handler(options);
    final statusCode = responseMap['statusCode'] as int? ?? 200;
    final body = responseMap['data'];
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;
  late DioClient dioClient;
  RequestOptions? lastRequestOptions;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'));
    dioClient = DioClient(dio: dio);
  });

  tearDown(() async {
    await db.close();
  });

  group('Idempotency Key Generator', () {
    test('generates valid RFC 4122 UUID v4', () {
      final uuidRegex = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        caseSensitive: false,
      );
      final key1 = generateIdempotencyKey();
      final key2 = generateIdempotencyKey();

      expect(uuidRegex.hasMatch(key1), isTrue);
      expect(uuidRegex.hasMatch(key2), isTrue);
      expect(key1, isNot(equals(key2)));
    });
  });

  group('EventsRepository Mutation Reconciliation', () {
    test('createEvent sends Idempotency-Key and applies envelope to Drift', () async {
      dio.httpClientAdapter = MockHttpAdapter((options) {
        lastRequestOptions = options;
        return {
          'statusCode': 201,
          'data': {
            'id': 101,
            'title': 'Tech Summit 2026',
            'status': 'upcoming',
            'date': '2026-12-01T10:00:00Z',
            'venue_name': 'Convention Center',
            'data': {
              'id': 101,
              'title': 'Tech Summit 2026',
              'status': 'upcoming',
              'date': '2026-12-01T10:00:00Z',
              'venue_name': 'Convention Center',
            },
            'changes': {
              'events': [
                {
                  'id': 101,
                  'title': 'Tech Summit 2026',
                  'status': 'upcoming',
                  'date': '2026-12-01T10:00:00Z',
                  'venue_name': 'Convention Center',
                  'total_guests': 0,
                  'confirmed_guests': 0,
                  'declined_guests': 0,
                  'pending_guests': 0,
                  'checked_in_guests': 0,
                  'version': 1,
                  'updated_at': '2026-11-06T12:00:00Z',
                }
              ]
            },
            'deleted': {},
            'cursor': 42,
          }
        };
      });

      final repo = EventsRepository(dioClient, db);
      final event = await repo.createEvent({
        'title': 'Tech Summit 2026',
        'date': '2026-12-01T10:00:00Z',
      });

      expect(event.id, 101);
      expect(event.title, 'Tech Summit 2026');
      expect(lastRequestOptions?.headers['Idempotency-Key'], isNotNull);

      // Verify Drift database received the event from the mutation envelope
      final eventsInDb = await db.watchEvents().first;
      expect(eventsInDb.length, 1);
      expect(eventsInDb.first.id, 101);
      expect(eventsInDb.first.title, 'Tech Summit 2026');
    });

    test('deleteEvent sends Idempotency-Key and reconciles deletion in Drift', () async {
      // Seed database with an event
      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 101,
              'title': 'To Be Deleted',
              'status': 'upcoming',
              'date': '2026-12-01T10:00:00Z',
              'version': 1,
              'updated_at': '2026-11-06T12:00:00Z',
            }
          ]
        },
        deleted: {},
      );

      dio.httpClientAdapter = MockHttpAdapter((options) {
        lastRequestOptions = options;
        return {
          'statusCode': 200,
          'data': {
            'data': {'id': 101, 'deleted': true},
            'changes': {},
            'deleted': {'events': [101]},
            'cursor': 43,
          }
        };
      });

      final repo = EventsRepository(dioClient, db);
      await repo.deleteEvent(101);

      expect(lastRequestOptions?.headers['Idempotency-Key'], isNotNull);
      final eventsInDb = await db.watchEvents().first;
      expect(eventsInDb, isEmpty);
    });
  });

  group('GuestRepository Mutation Reconciliation', () {
    test('updateGuestRsvp reconciles event guest and cascaded event in Drift', () async {
      // Seed an event and a guest in Drift
      await db.applySyncChanges(
        changes: {
          'events': [
            {
              'id': 10,
              'title': 'Annual Gala',
              'status': 'upcoming',
              'date': '2026-12-05T19:00:00Z',
              'total_guests': 1,
              'confirmed_guests': 0,
              'pending_guests': 1,
              'version': 1,
              'updated_at': '2026-11-06T12:00:00Z',
            }
          ],
          'event_guests': [
            {
              'id': 501,
              'event': 10,
              'snapshot_name': 'Majid Omar',
              'snapshot_phone': '+962791112233',
              'rsvp_status': 'pending',
              'version': 1,
              'updated_at': '2026-11-06T12:00:00Z',
            }
          ]
        },
        deleted: {},
      );

      dio.httpClientAdapter = MockHttpAdapter((options) {
        lastRequestOptions = options;
        return {
          'statusCode': 200,
          'data': {
            'data': {
              'id': 501,
              'name': 'Majid Omar',
              'phone': '+962791112233',
              'rsvp_status': 'confirmed',
            },
            'changes': {
              'event_guests': [
                {
                  'id': 501,
                  'event': 10,
                  'snapshot_name': 'Majid Omar',
                  'snapshot_phone': '+962791112233',
                  'rsvp_status': 'confirmed',
                  'version': 2,
                  'updated_at': '2026-11-06T12:05:00Z',
                }
              ],
              'events': [
                {
                  'id': 10,
                  'title': 'Annual Gala',
                  'status': 'upcoming',
                  'date': '2026-12-05T19:00:00Z',
                  'total_guests': 1,
                  'confirmed_guests': 1,
                  'pending_guests': 0,
                  'version': 2,
                  'updated_at': '2026-11-06T12:05:00Z',
                }
              ]
            },
            'deleted': {},
            'cursor': 55,
          }
        };
      });

      final repo = GuestRepository(dioClient, db);
      final updatedGuest = await repo.updateGuestRsvp(501, 'confirmed');

      expect(updatedGuest.id, 501);
      expect(updatedGuest.rsvpStatus, 'confirmed');
      expect(lastRequestOptions?.headers['Idempotency-Key'], isNotNull);

      // Verify Drift state updated for both the guest and the event
      final guestsInDb = await db.watchEventGuests(10).first;
      expect(guestsInDb.first.rsvpStatus, 'confirmed');

      final eventsInDb = await db.watchEvents().first;
      expect(eventsInDb.first.confirmedGuests, 1);
      expect(eventsInDb.first.pendingGuests, 0);
    });
  });

  group('DirectoryGuestRepository Mutation Reconciliation', () {
    test('createGroup and addMembersToGroup reconcile into Drift', () async {
      dio.httpClientAdapter = MockHttpAdapter((options) {
        lastRequestOptions = options;
        if (options.path.endsWith('guests/groups/')) {
          return {
            'statusCode': 201,
            'data': {
              'data': {'id': 7, 'name': 'Speakers', 'color': 'indigo'},
              'changes': {
                'guest_groups': [
                  {
                    'id': 7,
                    'name': 'Speakers',
                    'color': 'indigo',
                    'member_count': 0,
                    'version': 1,
                    'updated_at': '2026-11-06T12:00:00Z',
                  }
                ]
              },
              'deleted': {},
              'cursor': 60,
            }
          };
        } else {
          return {
            'statusCode': 200,
            'data': {
              'data': {'added_count': 1, 'total_members': 1},
              'changes': {
                'guest_groups': [
                  {
                    'id': 7,
                    'name': 'Speakers',
                    'color': 'indigo',
                    'member_count': 1,
                    'version': 2,
                    'updated_at': '2026-11-06T12:01:00Z',
                  }
                ],
                'guest_group_memberships': [
                  {
                    'id': 101,
                    'guest': 88,
                    'group': 7,
                    'added_at': '2026-11-06T12:01:00Z',
                    'version': 1,
                  }
                ]
              },
              'deleted': {},
              'cursor': 62,
            }
          };
        }
      });

      final repo = DirectoryGuestRepository(dioClient, db);

      // 1. Create group
      final group = await repo.createGroup('Speakers', 'indigo');
      expect(group.id, 7);

      final groupsInDb = await db.watchGuestGroups().first;
      expect(groupsInDb.length, 1);
      expect(groupsInDb.first.name, 'Speakers');

      // 2. Add members to group
      await repo.addMembersToGroup(7, [88]);

      final updatedGroupsInDb = await db.watchGuestGroups().first;
      expect(updatedGroupsInDb.first.memberCount, 1);

      final memberships = await db.select(db.guestGroupMembershipsTable).get();
      expect(memberships.length, 1);
      expect(memberships.first.groupId, 7);
      expect(memberships.first.guestId, 88);
    });
  });
}

