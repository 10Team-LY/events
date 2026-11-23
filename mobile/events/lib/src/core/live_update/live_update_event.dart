import 'package:flutter/foundation.dart';

/// Represents a targeted live update event triggered by FCM push,
/// notification tap, background wake-up, or reconnect synchronization.
@immutable
class LiveUpdateEvent {
  /// Targeted scopes extracted from push payload or business action.
  /// Standard vocabulary:
  /// - `notifications`: Inbox and unread badges
  /// - `events`: Event list or calendar
  /// - `event:<id>`: Specific event details, counters, and metadata
  /// - `event_guests:<id>`: Guests list for a specific event
  /// - `tables:<id>`: Seating board for a specific event
  /// - `tasks`: Tasks list and shifts
  /// - `staff`: Staff team directory
  /// - `venues`: Venues hub
  /// - `directory`: Directory guests
  /// - `dashboard`: High-level KPI metrics
  final Set<String> scopes;

  /// Optional backend in-app notification row ID for deduping
  final int? notificationId;

  /// Push notification type spec name (e.g. `staff_assigned`, `event_updated`)
  final String type;

  /// Optional related event ID
  final int? eventId;

  /// Source of the update trigger (e.g. `push_foreground`, `push_background_tap`, `reconnect`)
  final String source;

  /// Tenant slug this event belongs to (for multi-tenant safety check)
  final String? tenantSlug;

  /// Exact wall-clock timestamp when the live update was received
  final DateTime timestamp;

  LiveUpdateEvent({
    required Set<String> scopes,
    this.notificationId,
    required this.type,
    this.eventId,
    required this.source,
    this.tenantSlug,
    DateTime? timestamp,
  })  : scopes = Set.unmodifiable(scopes),
        timestamp = timestamp ?? DateTime.now();

  /// Parse scopes from a comma-separated string (e.g., "notifications,events,event:4")
  factory LiveUpdateEvent.fromPushData({
    required Map<String, dynamic> data,
    required String source,
    String? activeTenantSlug,
  }) {
    final typeStr = data['type']?.toString() ?? 'system';
    final notifIdStr = data['notification_id']?.toString();
    final eventIdStr = data['event_id']?.toString();
    final refreshStr = data['refresh']?.toString();
    final tenantSlug = data['tenant_slug']?.toString() ??
        data['tenant']?.toString() ??
        activeTenantSlug;

    final scopes = <String>{};
    if (refreshStr != null && refreshStr.trim().isNotEmpty) {
      for (final s in refreshStr.split(',')) {
        final trimmed = s.trim();
        if (trimmed.isNotEmpty) {
          scopes.add(trimmed);
        }
      }
    }

    // Default fallbacks if backend did not include explicit refresh string
    if (scopes.isEmpty) {
      scopes.add('notifications');
      if (eventIdStr != null && int.tryParse(eventIdStr) != null) {
        scopes.add('event:$eventIdStr');
        scopes.add('events');
      }
    }

    return LiveUpdateEvent(
      scopes: scopes,
      notificationId: notifIdStr != null ? int.tryParse(notifIdStr) : null,
      type: typeStr,
      eventId: eventIdStr != null ? int.tryParse(eventIdStr) : null,
      source: source,
      tenantSlug: tenantSlug,
    );
  }

  /// Whether this event targets a specific scope
  bool hasScope(String scope) => scopes.contains(scope);

  /// Whether this event targets a specific event ID
  bool targetsEvent(int id) => scopes.contains('event:$id');

  @override
  String toString() =>
      'LiveUpdateEvent(type: $type, scopes: [${scopes.join(', ')}], source: $source, notifId: $notificationId)';
}
