import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/idempotency_utils.dart';

class PreviewRateLimitedException implements Exception {
  final int retryAfterSeconds;
  const PreviewRateLimitedException([this.retryAfterSeconds = 5]);
}

class InvitationCategorySpec {
  final String id;
  final String labelAr;
  final String labelEn;

  const InvitationCategorySpec({
    required this.id,
    required this.labelAr,
    required this.labelEn,
  });

  factory InvitationCategorySpec.fromJson(Map<String, dynamic> json) {
    return InvitationCategorySpec(
      id: json['id']?.toString() ?? '',
      labelAr: json['label_ar']?.toString() ?? '',
      labelEn: json['label_en']?.toString() ?? '',
    );
  }
}

class InvitationPaletteSpec {
  final String id;
  final String labelAr;
  final String labelEn;
  final String swatchHex;

  const InvitationPaletteSpec({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.swatchHex,
  });

  factory InvitationPaletteSpec.fromJson(Map<String, dynamic> json) {
    return InvitationPaletteSpec(
      id: json['id']?.toString() ?? '',
      labelAr: json['label_ar']?.toString() ?? '',
      labelEn: json['label_en']?.toString() ?? '',
      swatchHex: json['swatch_hex']?.toString() ?? '#8B6BF7',
    );
  }
}

class InvitationFieldSpec {
  final String key;
  final String labelAr;
  final String labelEn;
  final bool required;
  final int maxLength;
  final String defaultValue;

  const InvitationFieldSpec({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    this.required = false,
    this.maxLength = 80,
    this.defaultValue = '',
  });

  factory InvitationFieldSpec.fromJson(Map<String, dynamic> json) {
    return InvitationFieldSpec(
      key: json['key']?.toString() ?? '',
      labelAr: json['label_ar']?.toString() ?? '',
      labelEn: json['label_en']?.toString() ?? '',
      required: json['required'] == true,
      maxLength: json['max_length'] as int? ?? 80,
      defaultValue: json['default']?.toString() ?? '',
    );
  }
}

class InvitationTemplateSpec {
  final String id;
  final String category;
  final String nameAr;
  final String nameEn;
  final String thumbUrl;
  final List<InvitationPaletteSpec> palettes;
  final List<InvitationFieldSpec> fields;

  const InvitationTemplateSpec({
    required this.id,
    required this.category,
    required this.nameAr,
    required this.nameEn,
    required this.thumbUrl,
    required this.palettes,
    required this.fields,
  });

  factory InvitationTemplateSpec.fromJson(Map<String, dynamic> json) {
    return InvitationTemplateSpec(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
      nameAr: json['name_ar']?.toString() ?? '',
      nameEn: json['name_en']?.toString() ?? '',
      thumbUrl: json['thumb_url']?.toString() ?? '',
      palettes: (json['palettes'] as List<dynamic>? ?? [])
          .map((e) => InvitationPaletteSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      fields: (json['fields'] as List<dynamic>? ?? [])
          .map((e) => InvitationFieldSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class InvitationCatalog {
  final int schema;
  final List<InvitationCategorySpec> categories;
  final List<InvitationTemplateSpec> templates;
  final String? etag;

  const InvitationCatalog({
    this.schema = 1,
    required this.categories,
    required this.templates,
    this.etag,
  });

  factory InvitationCatalog.fromJson(Map<String, dynamic> json, {String? etag}) {
    return InvitationCatalog(
      schema: json['schema'] as int? ?? 1,
      categories: (json['categories'] as List<dynamic>? ?? [])
          .map((e) => InvitationCategorySpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      templates: (json['templates'] as List<dynamic>? ?? [])
          .map((e) => InvitationTemplateSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      etag: etag,
    );
  }
}

class MessagePreviewResult {
  final String text;
  final List<String> warningCodes;

  const MessagePreviewResult({
    required this.text,
    this.warningCodes = const [],
  });
}

/// Client-side placeholder & category composer mirroring Phase 2 backend rules
/// cleanly for instant offline fallback & test-vector parity checks.
class MessageTemplateComposer {
  static const List<String> allowedPlaceholders = [
    'event_title',
    'guest_name',
    'date',
    'time',
    'venue_name',
    'address',
    'location_link',
    'host_names',
  ];

  static const Map<String, Map<String, String>> categoryDefaults = {
    'wedding': {
      'ar': 'مرحباً {guest_name}\n'
          'نتشرف بدعوتكم لحضور حفل {event_title}\n'
          'التاريخ: {date} — {time}\n'
          'المكان: {venue_name} ({address})\n'
          'الموقع: {location_link}',
      'en': 'Dear {guest_name},\n'
          'You are warmly invited to celebrate {event_title}.\n'
          'Date: {date} at {time}\n'
          'Venue: {venue_name} ({address})\n'
          'Directions: {location_link}',
    },
    'graduation': {
      'ar': 'مرحباً {guest_name}\n'
          'يسعدنا حضوركم حفل تخرج {event_title}\n'
          'التاريخ: {date} — {time}\n'
          'المكان: {venue_name} ({address})\n'
          'الموقع: {location_link}',
      'en': 'Dear {guest_name},\n'
          'Join us to celebrate the graduation of {event_title}.\n'
          'Date: {date} at {time}\n'
          'Venue: {venue_name} ({address})\n'
          'Directions: {location_link}',
    },
    'general': {
      'ar': 'مرحباً {guest_name}\n'
          'تتشرف {host_names} بدعوتكم لحضور {event_title}\n'
          'التاريخ: {date} — {time}\n'
          'المكان: {venue_name} ({address})\n'
          'الموقع: {location_link}',
      'en': 'Hello {guest_name},\n'
          '{host_names} invites you to {event_title}.\n'
          'Date: {date} at {time}\n'
          'Venue: {venue_name} ({address})\n'
          'Directions: {location_link}',
    },
    'exhibition': {
      'ar': 'مرحباً {guest_name}\n'
          'ندعوكم لزيارة {event_title} بتنظيم {host_names}\n'
          'التاريخ: {date} — {time}\n'
          'المكان: {venue_name} ({address})\n'
          'الموقع: {location_link}',
      'en': 'Hello {guest_name},\n'
          'You are invited to attend {event_title} organized by {host_names}.\n'
          'Date: {date} at {time}\n'
          'Venue: {venue_name} ({address})\n'
          'Directions: {location_link}',
    },
  };

  static final RegExp _placeholderRe = RegExp(r'\{([a-zA-Z0-9_]+)\}');

  static void validatePlaceholders(String text) {
    for (final m in _placeholderRe.allMatches(text)) {
      final name = m.group(1);
      if (name != null && !allowedPlaceholders.contains(name)) {
        throw FormatException('Unknown placeholder: {$name}');
      }
    }
  }

  static String? buildGoogleDirectionsUrl(double? lat, double? lng) {
    if (lat == null || lng == null) return null;
    if (lat == 0.0 && lng == 0.0) return null;
    String fmt(double v) {
      final s = v.toStringAsFixed(6);
      return s.replaceFirst(RegExp(r'\.?0+$'), '');
    }

    return 'https://www.google.com/maps/dir/?api=1&destination=${fmt(lat)},${fmt(lng)}';
  }

  static String extractHostNames(
    String category,
    Map<String, dynamic> fields,
    String lang,
  ) {
    if (category == 'wedding') {
      final groom = (fields['groomName']?.toString() ?? '').trim();
      final bride = (fields['brideName']?.toString() ?? '').trim();
      if (groom.isNotEmpty && bride.isNotEmpty) return '$groom & $bride';
      return groom.isNotEmpty ? groom : bride;
    }
    if (category == 'graduation') {
      return (fields['graduateName']?.toString() ?? '').trim();
    }
    if (category == 'exhibition') {
      return (fields['organizerName']?.toString() ?? '').trim();
    }
    final host = (fields['hostName']?.toString() ?? '').trim();
    if (host.isNotEmpty) return host;
    return lang == 'ar' ? 'أصحاب الدعوة' : 'Event Host';
  }

  static MessagePreviewResult renderLocally({
    required String category,
    required String lang,
    required String eventTitle,
    required DateTime date,
    String venueName = '',
    String venueAddress = '',
    String city = '',
    double? latitude,
    double? longitude,
    Map<String, dynamic> fields = const {},
    String? customMessageText,
    String? guestName,
  }) {
    final normLang = lang == 'en' ? 'en' : 'ar';
    var template = (customMessageText ?? '').trim();
    if (template.isEmpty) {
      template = (categoryDefaults[category] ?? categoryDefaults['general']!)[normLang]!;
    } else {
      validatePlaceholders(template);
    }

    final warnings = <String>[];
    final link = buildGoogleDirectionsUrl(latitude, longitude);
    if (link == null && template.contains('{location_link}')) {
      warnings.add('venue_no_location');
      final lines = template.split('\n');
      final kept = <String>[];
      for (final line in lines) {
        if (line.contains('{location_link}')) {
          final stripped = line
              .replaceAll('{location_link}', '')
              .replaceAll('الموقع', '')
              .replaceAll('Directions', '')
              .replaceAll(':', '')
              .replaceAll('—', '')
              .replaceAll('-', '')
              .trim();
          if (stripped.isEmpty) continue;
        }
        kept.add(line);
      }
      template = kept.join('\n');
    }

    final guestDisplay = (guestName != null && guestName.trim().isNotEmpty)
        ? guestName.trim()
        : (normLang == 'ar' ? 'ضيفنا الكريم' : 'Valued Guest');
    final addrParts = [venueAddress.trim(), city.trim()].where((e) => e.isNotEmpty);
    final addressStr = addrParts.join(normLang == 'ar' ? '، ' : ', ');
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    final values = {
      'event_title': eventTitle.isNotEmpty
          ? eventTitle
          : (fields['eventTitle']?.toString() ?? fields['exhibitionTitle']?.toString() ?? ''),
      'guest_name': guestDisplay,
      'date': dateStr,
      'time': timeStr,
      'venue_name': venueName,
      'address': addressStr,
      'location_link': link ?? '',
      'host_names': extractHostNames(category, fields, normLang),
    };

    var out = template;
    values.forEach((k, v) {
      out = out.replaceAll('{$k}', v);
    });
    out = out.replaceAll(RegExp(r'\s*\(\s*\)'), '').trim();
    return MessagePreviewResult(text: out, warningCodes: warnings);
  }
}

class InvitationsRepository {
  final Dio _dio;
  final Map<String, Uint8List> _previewMemCache = {};
  final Map<String, Uint8List> _thumbMemCache = {};
  final AppDatabase? _database;
  InvitationCatalog? _cachedCatalog;

  InvitationsRepository(DioClient dioClient, {AppDatabase? database})
      : _dio = dioClient.dio,
        _database = database;

  Future<Directory?> _safeCacheDir(String subdir) async {
    try {
      final base = await getTemporaryDirectory();
      final dir = Directory(p.join(base.path, subdir));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<InvitationCatalog> fetchCatalog({bool forceRefresh = false}) async {
    final headers = <String, dynamic>{};
    if (!forceRefresh && _cachedCatalog?.etag != null) {
      headers['If-None-Match'] = _cachedCatalog!.etag;
    }
    final response = await _dio.get(
      ApiConstants.invitationsTemplates,
      options: Options(
        headers: headers,
        validateStatus: (s) => s == 200 || s == 304,
      ),
    );
    if (response.statusCode == 304 && _cachedCatalog != null) {
      return _cachedCatalog!;
    }
    final etag = response.headers.value('etag');
    _cachedCatalog = InvitationCatalog.fromJson(
      response.data as Map<String, dynamic>,
      etag: etag,
    );
    return _cachedCatalog!;
  }

  Future<Uint8List?> fetchTemplateThumb(String templateId) async {
    if (_thumbMemCache.containsKey(templateId)) {
      return _thumbMemCache[templateId];
    }
    final dir = await _safeCacheDir('inv_thumbs');
    if (dir != null) {
      final f = File(p.join(dir.path, '$templateId.png'));
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        _thumbMemCache[templateId] = bytes;
        return bytes;
      }
    }
    final response = await _dio.get<List<int>>(
      ApiConstants.invitationsTemplateThumb(templateId),
      options: Options(responseType: ResponseType.bytes),
    );
    if (response.statusCode == 200 && response.data != null) {
      final bytes = Uint8List.fromList(response.data!);
      _thumbMemCache[templateId] = bytes;
      if (dir != null) {
        try {
          await File(p.join(dir.path, '$templateId.png')).writeAsBytes(bytes);
        } catch (_) {}
      }
      return bytes;
    }
    return null;
  }

  String computePreviewHash({
    required String templateId,
    String? paletteId,
    required Map<String, dynamic> fields,
    int? eventId,
    String? sampleGuestName,
    String messageLang = 'ar',
  }) {
    final raw = jsonEncode({
      't': templateId,
      'p': paletteId,
      'f': fields,
      'e': eventId,
      'g': sampleGuestName ?? '',
      'l': messageLang,
    });
    return sha256.convert(utf8.encode(raw)).toString().substring(0, 24);
  }

  Future<Uint8List> previewCard({
    required String templateId,
    String? paletteId,
    required Map<String, dynamic> fields,
    int? eventId,
    String? sampleGuestName,
    String messageLang = 'ar',
    CancelToken? cancelToken,
  }) async {
    final hash = computePreviewHash(
      templateId: templateId,
      paletteId: paletteId,
      fields: fields,
      eventId: eventId,
      sampleGuestName: sampleGuestName,
      messageLang: messageLang,
    );
    if (_previewMemCache.containsKey(hash)) {
      return _previewMemCache[hash]!;
    }
    final dir = await _safeCacheDir('inv_previews');
    if (dir != null) {
      final f = File(p.join(dir.path, '$hash.png'));
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        _previewMemCache[hash] = bytes;
        return bytes;
      }
    }

    try {
      final response = await _dio.post<List<int>>(
        ApiConstants.invitationsPreview,
        cancelToken: cancelToken,
        data: {
          'template_id': templateId,
          'palette_id': ?paletteId,
          'fields': fields,
          'event_id': ?eventId,
          if (sampleGuestName != null && sampleGuestName.isNotEmpty)
            'sample_guest_name': sampleGuestName,
          'message_lang': messageLang,
        },
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = Uint8List.fromList(response.data ?? const []);
      _previewMemCache[hash] = bytes;
      if (dir != null && bytes.isNotEmpty) {
        try {
          await File(p.join(dir.path, '$hash.png')).writeAsBytes(bytes);
        } catch (_) {}
      }
      return bytes;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        final retry = int.tryParse(e.response?.headers.value('retry-after') ?? '') ?? 5;
        throw PreviewRateLimitedException(retry);
      }
      rethrow;
    }
  }

  Future<MessagePreviewResult> previewMessage({
    int? eventId,
    String? templateId,
    Map<String, dynamic>? fields,
    String? messageText,
    String messageLang = 'ar',
    String? sampleGuestName,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.post(
      ApiConstants.invitationsMessagePreview,
      cancelToken: cancelToken,
      data: {
        'event_id': ?eventId,
        'template_id': ?templateId,
        'fields': ?fields,
        'message_text': ?messageText,
        'message_lang': messageLang,
        'sample_guest_name': ?sampleGuestName,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final warnings = (data['warnings'] as List<dynamic>? ?? [])
        .map((w) => (w as Map)['code']?.toString() ?? '')
        .where((c) => c.isNotEmpty)
        .toList();
    return MessagePreviewResult(
      text: data['text']?.toString() ?? '',
      warningCodes: warnings,
    );
  }

  /// Queues personalized WhatsApp invitations via the backend Transactional Outbox
  /// and reconciles returned guest/event envelopes immediately into Drift.
  Future<InvitationDispatchResult> sendInvitations({
    required int eventId,
    List<int>? guestIds,
    String filter = 'unsent',
    String? messageLang,
    AppDatabase? database,
  }) async {
    final response = await _dio.post(
      ApiConstants.invitationsSend(eventId),
      options: Options(headers: {'Idempotency-Key': generateIdempotencyKey()}),
      data: {
        'guest_ids': ?guestIds,
        'filter': filter,
        'message_lang': ?messageLang,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final targetDb = database ?? _database;
    if (targetDb != null && data['changes'] is Map) {
      await targetDb.applySyncChanges(
        changes: Map<String, dynamic>.from(data['changes'] as Map),
        deleted: data['deleted'] is Map
            ? Map<String, dynamic>.from(data['deleted'] as Map)
            : const {},
      );
    }
    return InvitationDispatchResult.fromJson(data);
  }

  /// Resends an RSVP template or 24h session QR card for a single event guest.
  Future<InvitationDispatchResult> resendGuestInvitation({
    required int eventId,
    required int eventGuestId,
    AppDatabase? database,
  }) async {
    final response = await _dio.post(
      ApiConstants.invitationsResendGuest(eventId, eventGuestId),
      options: Options(headers: {'Idempotency-Key': generateIdempotencyKey()}),
    );
    final data = response.data as Map<String, dynamic>;
    final targetDb = database ?? _database;
    if (targetDb != null && data['changes'] is Map) {
      await targetDb.applySyncChanges(
        changes: Map<String, dynamic>.from(data['changes'] as Map),
        deleted: data['deleted'] is Map
            ? Map<String, dynamic>.from(data['deleted'] as Map)
            : const {},
      );
    }
    return InvitationDispatchResult.fromJson(data);
  }

  /// Fetches delivery & RSVP telemetry plus active messaging provider status.
  Future<EventDeliveryStatsResult> fetchDeliveryStats(int eventId) async {
    final response = await _dio.get(ApiConstants.invitationsDeliveryStats(eventId));
    return EventDeliveryStatsResult.fromJson(response.data as Map<String, dynamic>);
  }

  /// Fetches tenant messaging provider preferences (placeholder vs cloud/waapi).
  Future<MessagingProviderConfigInfo> fetchMessagingConfig() async {
    final response = await _dio.get(ApiConstants.invitationsMessagingConfig);
    return MessagingProviderConfigInfo.fromJson(response.data as Map<String, dynamic>);
  }

  /// Fetches tenant messaging readiness checklist & server pacing metadata.
  Future<MessagingReadinessResult> fetchMessagingReadiness({
    int? eventId,
  }) async {
    final response = await _dio.get(
      ApiConstants.invitationsMessagingReadiness,
      queryParameters: {
        'event_id': ?eventId,
      },
    );
    return MessagingReadinessResult.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// Fetches campaigns for a MARASAM event lazily when the organizer opens the tab.
  Future<List<InvitationCampaignModel>> fetchCampaigns(int eventId) async {
    final response = await _dio.get(ApiConstants.invitationsCampaigns(eventId));
    final data = response.data as Map<String, dynamic>;
    final list = data['results'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(InvitationCampaignModel.fromJson)
        .toList();
  }

  Future<InvitationCampaignModel> fetchCampaignDetail(
    int eventId,
    String campaignId,
  ) async {
    final response = await _dio.get(
      ApiConstants.invitationsCampaignDetail(eventId, campaignId),
    );
    return InvitationCampaignModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// Launches, schedules, or saves a campaign draft (send_now | schedule | draft).
  Future<CampaignActionResult> createOrLaunchCampaign({
    required int eventId,
    required String actionMode,
    String filter = 'unsent',
    String campaignKind = 'initial',
    int reminderAfterDays = 3,
    bool deferOverCap = true,
    List<int>? guestIds,
    DateTime? scheduledAt,
    bool consentAccepted = false,
    String? messageLang,
    String name = '',
    AppDatabase? database,
  }) async {
    final response = await _dio.post(
      ApiConstants.invitationsCampaigns(eventId),
      options: Options(headers: {'Idempotency-Key': generateIdempotencyKey()}),
      data: {
        'action_mode': actionMode,
        'filter': filter,
        'campaign_kind': campaignKind,
        'reminder_after_days': reminderAfterDays,
        'defer_over_cap': deferOverCap,
        'guest_ids': ?guestIds,
        if (scheduledAt != null)
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
        'consent_accepted': consentAccepted,
        'message_lang': ?messageLang,
        if (name.isNotEmpty) 'name': name,
      },
    );
    final data = response.data as Map<String, dynamic>;
    await _reconcileEnvelope(data, database: database);
    return CampaignActionResult.fromJson(data);
  }

  Future<CampaignActionResult> pauseCampaign(
    int eventId,
    String campaignId, {
    AppDatabase? database,
  }) => _postCampaignAction(eventId, campaignId, 'pause', database: database);

  Future<CampaignActionResult> resumeCampaign(
    int eventId,
    String campaignId, {
    AppDatabase? database,
  }) => _postCampaignAction(eventId, campaignId, 'resume', database: database);

  Future<CampaignActionResult> cancelCampaign(
    int eventId,
    String campaignId, {
    AppDatabase? database,
  }) => _postCampaignAction(eventId, campaignId, 'cancel', database: database);

  Future<CampaignActionResult> _postCampaignAction(
    int eventId,
    String campaignId,
    String action, {
    AppDatabase? database,
  }) async {
    final response = await _dio.post(
      ApiConstants.invitationsCampaignAction(eventId, campaignId, action),
      options: Options(headers: {'Idempotency-Key': generateIdempotencyKey()}),
    );
    final data = response.data as Map<String, dynamic>;
    await _reconcileEnvelope(data, database: database);
    return CampaignActionResult.fromJson(data);
  }

  /// Retries all failed invitations for an event in ONE bulk request.
  Future<InvitationDispatchResult> retryFailed(
    int eventId, {
    AppDatabase? database,
  }) => sendInvitations(
    eventId: eventId,
    filter: 'failed',
    database: database,
  );

  /// Resends invitations to all guests with pending RSVP in ONE bulk request.
  Future<InvitationDispatchResult> resendNoReply(
    int eventId, {
    AppDatabase? database,
  }) => sendInvitations(
    eventId: eventId,
    filter: 'no_reply',
    database: database,
  );

  /// Downloads personalized 1080x1620 guest QR card PNG bytes.
  Future<Uint8List> fetchGuestCardBytes(int eventId, int eventGuestId) async {
    final response = await _dio.get<List<int>>(
      ApiConstants.invitationGuestCard(eventId, eventGuestId),
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Empty guest card image returned by server');
    }
    return Uint8List.fromList(bytes);
  }

  Future<void> _reconcileEnvelope(
    Map<String, dynamic> data, {
    AppDatabase? database,
  }) async {
    final targetDb = database ?? _database;
    if (targetDb != null && data['changes'] is Map) {
      await targetDb.applySyncChanges(
        changes: Map<String, dynamic>.from(data['changes'] as Map),
        deleted: data['deleted'] is Map
            ? Map<String, dynamic>.from(data['deleted'] as Map)
            : const {},
      );
    }
  }

  /// Sandbox webhook simulator (available while using Placeholder adapter).
  Future<Map<String, dynamic>> simulateWebhook({
    required int eventId,
    required int eventGuestId,
    required String action,
    AppDatabase? database,
  }) async {
    final response = await _dio.post(
      ApiConstants.invitationsSimulateWebhook(eventId),
      data: {
        'event_guest_id': eventGuestId,
        'action': action,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final targetDb = database ?? _database;
    if (targetDb != null && data['changes'] is Map) {
      await targetDb.applySyncChanges(
        changes: Map<String, dynamic>.from(data['changes'] as Map),
        deleted: data['deleted'] is Map
            ? Map<String, dynamic>.from(data['deleted'] as Map)
            : const {},
      );
    }
    return data;
  }
}

class InvitationDispatchResult {
  final int queuedCount;
  final int skippedCount;
  final String provider;
  final bool isPlaceholder;
  final List<String> outboxIds;

  const InvitationDispatchResult({
    required this.queuedCount,
    required this.skippedCount,
    required this.provider,
    required this.isPlaceholder,
    this.outboxIds = const [],
  });

  factory InvitationDispatchResult.fromJson(Map<String, dynamic> json) {
    return InvitationDispatchResult(
      queuedCount: (json['queued_count'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
      provider: json['provider']?.toString() ?? 'placeholder_whatsapp',
      isPlaceholder: json['is_placeholder'] as bool? ?? true,
      outboxIds: (json['outbox_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class MessagingProviderConfigInfo {
  final String configuredProvider;
  final String activeProvider;
  final bool isPlaceholder;
  final bool hasCloudCredentials;
  final String templateName;
  final String templateLang;

  const MessagingProviderConfigInfo({
    required this.configuredProvider,
    required this.activeProvider,
    required this.isPlaceholder,
    required this.hasCloudCredentials,
    required this.templateName,
    required this.templateLang,
  });

  factory MessagingProviderConfigInfo.fromJson(Map<String, dynamic> json) {
    return MessagingProviderConfigInfo(
      configuredProvider: json['configured_provider']?.toString() ?? 'placeholder',
      activeProvider: json['active_provider']?.toString() ?? 'placeholder_whatsapp',
      isPlaceholder: json['is_placeholder'] as bool? ?? true,
      hasCloudCredentials: json['has_cloud_credentials'] as bool? ?? false,
      templateName: json['template_name']?.toString() ?? 'marasam_invitation_rsvp',
      templateLang: json['template_lang']?.toString() ?? 'ar',
    );
  }
}

class EventDeliveryStatsResult {
  final String provider;
  final bool isPlaceholder;
  final int totalGuests;
  final int notSent;
  final int queued;
  final int sent;
  final int delivered;
  final int read;
  final int failed;
  final int confirmed;
  final int declined;
  final int pending;

  const EventDeliveryStatsResult({
    required this.provider,
    required this.isPlaceholder,
    required this.totalGuests,
    required this.notSent,
    required this.queued,
    required this.sent,
    required this.delivered,
    this.read = 0,
    required this.failed,
    required this.confirmed,
    required this.declined,
    required this.pending,
  });

  factory EventDeliveryStatsResult.fromJson(Map<String, dynamic> json) {
    final summary = (json['summary'] as Map<String, dynamic>?) ?? const {};
    return EventDeliveryStatsResult(
      provider: json['provider']?.toString() ?? 'placeholder_whatsapp',
      isPlaceholder: json['is_placeholder'] as bool? ?? true,
      totalGuests: (summary['total_guests'] as num?)?.toInt() ?? 0,
      notSent: (summary['not_sent'] as num?)?.toInt() ?? 0,
      queued: (summary['queued'] as num?)?.toInt() ?? 0,
      sent: (summary['sent'] as num?)?.toInt() ?? 0,
      delivered: (summary['delivered'] as num?)?.toInt() ?? 0,
      read: (summary['read'] as num?)?.toInt() ?? 0,
      failed: (summary['failed'] as num?)?.toInt() ?? 0,
      confirmed: (summary['confirmed'] as num?)?.toInt() ?? 0,
      declined: (summary['declined'] as num?)?.toInt() ?? 0,
      pending: (summary['pending'] as num?)?.toInt() ?? 0,
    );
  }
}

class MessagingReadinessCheck {
  final String key;
  final bool ok;
  final String labelAr;
  final String labelEn;
  final bool required;

  const MessagingReadinessCheck({
    required this.key,
    required this.ok,
    required this.labelAr,
    required this.labelEn,
    this.required = true,
  });

  factory MessagingReadinessCheck.fromJson(Map<String, dynamic> json) {
    return MessagingReadinessCheck(
      key: json['key']?.toString() ?? '',
      ok: json['ok'] as bool? ?? false,
      labelAr: json['label_ar']?.toString() ?? '',
      labelEn: json['label_en']?.toString() ?? '',
      required: json['required'] as bool? ?? true,
    );
  }

  String labelForLocale(String lang) => lang == 'ar' ? labelAr : labelEn;
}

class MessagingReadinessResult {
  final bool ready;
  final String provider;
  final bool isPlaceholder;
  final String templateName;
  final bool templateApproved;
  final double pacingSecondsPerMessage;
  final int estimatedSeconds;
  final int totalGuests;
  final int validPhones;
  final int unsent;
  final int noReply;
  final int failed;
  final int optedOut;
  final int dailyCap;
  final int usedToday;
  final int remainingToday;
  final String messagingTier;
  final String qualityRating;
  final bool inQuietHours;
  final double unitCostUsd;
  final double estimatedCostUsd;
  final double estimatedLiveCostUsd;
  final String sendWindowStart;
  final String sendWindowEnd;
  final String sendTimezone;
  final List<MessagingReadinessCheck> checks;

  const MessagingReadinessResult({
    this.ready = false,
    this.provider = 'placeholder_whatsapp',
    this.isPlaceholder = true,
    this.templateName = 'marasam_invitation_rsvp',
    this.templateApproved = true,
    this.pacingSecondsPerMessage = 1.5,
    this.estimatedSeconds = 0,
    this.totalGuests = 0,
    this.validPhones = 0,
    this.unsent = 0,
    this.noReply = 0,
    this.failed = 0,
    this.optedOut = 0,
    this.dailyCap = 250,
    this.usedToday = 0,
    this.remainingToday = 250,
    this.messagingTier = 'TIER_250',
    this.qualityRating = 'GREEN',
    this.inQuietHours = false,
    this.unitCostUsd = 0.035,
    this.estimatedCostUsd = 0.0,
    this.estimatedLiveCostUsd = 0.0,
    this.sendWindowStart = '09:00',
    this.sendWindowEnd = '22:00',
    this.sendTimezone = 'Africa/Tripoli',
    this.checks = const [],
  });

  factory MessagingReadinessResult.fromJson(Map<String, dynamic> json) {
    final counts = (json['counts'] as Map<String, dynamic>?) ?? const {};
    final sendWindow =
        (json['send_window'] as Map<String, dynamic>?) ?? const {};
    return MessagingReadinessResult(
      ready: json['ready'] as bool? ?? false,
      provider: json['provider']?.toString() ?? 'placeholder_whatsapp',
      isPlaceholder: json['is_placeholder'] as bool? ?? true,
      templateName: json['template_name']?.toString() ?? 'marasam_invitation_rsvp',
      templateApproved: json['template_approved'] as bool? ?? true,
      pacingSecondsPerMessage:
          (json['pacing_seconds_per_message'] as num?)?.toDouble() ?? 1.5,
      estimatedSeconds: (json['estimated_seconds'] as num?)?.toInt() ?? 0,
      totalGuests: (counts['total_guests'] as num?)?.toInt() ?? 0,
      validPhones: (counts['valid_phones'] as num?)?.toInt() ?? 0,
      unsent: (counts['unsent'] as num?)?.toInt() ?? 0,
      noReply: (counts['no_reply'] as num?)?.toInt() ?? 0,
      failed: (counts['failed'] as num?)?.toInt() ?? 0,
      optedOut: (counts['opted_out'] as num?)?.toInt() ?? 0,
      dailyCap: (json['daily_cap'] as num?)?.toInt() ?? 250,
      usedToday: (json['used_today'] as num?)?.toInt() ?? 0,
      remainingToday: (json['remaining_today'] as num?)?.toInt() ?? 250,
      messagingTier: json['messaging_tier']?.toString() ?? 'TIER_250',
      qualityRating: json['quality_rating']?.toString() ?? 'GREEN',
      inQuietHours: json['in_quiet_hours'] as bool? ?? false,
      unitCostUsd: (json['unit_cost_usd'] as num?)?.toDouble() ?? 0.035,
      estimatedCostUsd:
          (json['estimated_cost_usd'] as num?)?.toDouble() ?? 0.0,
      estimatedLiveCostUsd:
          (json['estimated_live_cost_usd'] as num?)?.toDouble() ?? 0.0,
      sendWindowStart: sendWindow['start']?.toString() ?? '09:00',
      sendWindowEnd: sendWindow['end']?.toString() ?? '22:00',
      sendTimezone: sendWindow['timezone']?.toString() ?? 'Africa/Tripoli',
      checks: (json['checks'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MessagingReadinessCheck.fromJson)
          .toList(),
    );
  }
}

class InvitationCampaignModel {
  final String id;
  final int eventId;
  final String name;
  final String campaignKind;
  final int reminderAfterDays;
  final String targetFilter;
  final String messageLang;
  final String status; // draft, scheduled, sending, paused, completed, cancelled, failed
  final DateTime? scheduledAt;
  final DateTime? deferredUntil;
  final bool consentAccepted;
  final double pacingSeconds;
  final int estimatedRemainingSeconds;
  final int totalTargets;
  final int queuedCount;
  final int sentCount;
  final int deliveredCount;
  final int readCount;
  final int failedCount;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? createdAt;

  const InvitationCampaignModel({
    required this.id,
    required this.eventId,
    this.name = '',
    this.campaignKind = 'initial',
    this.reminderAfterDays = 3,
    this.targetFilter = 'unsent',
    this.messageLang = 'ar',
    this.status = 'draft',
    this.scheduledAt,
    this.deferredUntil,
    this.consentAccepted = false,
    this.pacingSeconds = 1.5,
    this.estimatedRemainingSeconds = 0,
    this.totalTargets = 0,
    this.queuedCount = 0,
    this.sentCount = 0,
    this.deliveredCount = 0,
    this.readCount = 0,
    this.failedCount = 0,
    this.startedAt,
    this.completedAt,
    this.createdAt,
  });

  bool get isSending => status == 'sending';
  bool get isPaused => status == 'paused';
  bool get isScheduled => status == 'scheduled';
  bool get isDraft => status == 'draft';
  bool get isActive =>
      status == 'sending' || status == 'paused' || status == 'scheduled';

  factory InvitationCampaignModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    return InvitationCampaignModel(
      id: json['id']?.toString() ?? '',
      eventId: (json['event_id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      campaignKind: json['campaign_kind']?.toString() ?? 'initial',
      reminderAfterDays: (json['reminder_after_days'] as num?)?.toInt() ?? 3,
      targetFilter: json['target_filter']?.toString() ?? 'unsent',
      messageLang: json['message_lang']?.toString() ?? 'ar',
      status: json['status']?.toString() ?? 'draft',
      scheduledAt: parseDt(json['scheduled_at']),
      deferredUntil: parseDt(json['deferred_until']),
      consentAccepted: json['consent_accepted'] as bool? ?? false,
      pacingSeconds: (json['pacing_seconds'] as num?)?.toDouble() ?? 1.5,
      estimatedRemainingSeconds:
          (json['estimated_remaining_seconds'] as num?)?.toInt() ?? 0,
      totalTargets: (json['total_targets'] as num?)?.toInt() ?? 0,
      queuedCount: (json['queued_count'] as num?)?.toInt() ?? 0,
      sentCount: (json['sent_count'] as num?)?.toInt() ?? 0,
      deliveredCount: (json['delivered_count'] as num?)?.toInt() ?? 0,
      readCount: (json['read_count'] as num?)?.toInt() ?? 0,
      failedCount: (json['failed_count'] as num?)?.toInt() ?? 0,
      startedAt: parseDt(json['started_at']),
      completedAt: parseDt(json['completed_at']),
      createdAt: parseDt(json['created_at']),
    );
  }
}

class CampaignActionResult {
  final InvitationCampaignModel campaign;
  final int queuedCount;
  final int skippedCount;
  final int deferredCount;
  final DateTime? deferredUntil;
  final String? deferredCampaignId;
  final bool quietHoursDelayed;
  final int quietHoursDelaySeconds;
  final String provider;
  final bool isPlaceholder;

  const CampaignActionResult({
    required this.campaign,
    this.queuedCount = 0,
    this.skippedCount = 0,
    this.deferredCount = 0,
    this.deferredUntil,
    this.deferredCampaignId,
    this.quietHoursDelayed = false,
    this.quietHoursDelaySeconds = 0,
    this.provider = 'placeholder_whatsapp',
    this.isPlaceholder = true,
  });

  factory CampaignActionResult.fromJson(Map<String, dynamic> json) {
    final campJson = (json['campaign'] as Map<String, dynamic>?) ?? const {};
    return CampaignActionResult(
      campaign: InvitationCampaignModel.fromJson(campJson),
      queuedCount: (json['queued_count'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
      deferredCount: (json['deferred_count'] as num?)?.toInt() ?? 0,
      deferredUntil: json['deferred_until'] != null
          ? DateTime.tryParse(json['deferred_until'].toString())
          : null,
      deferredCampaignId: json['deferred_campaign_id']?.toString(),
      quietHoursDelayed: json['quiet_hours_delayed'] as bool? ?? false,
      quietHoursDelaySeconds:
          (json['quiet_hours_delay_seconds'] as num?)?.toInt() ?? 0,
      provider: json['provider']?.toString() ?? 'placeholder_whatsapp',
      isPlaceholder: json['is_placeholder'] as bool? ?? true,
    );
  }
}
