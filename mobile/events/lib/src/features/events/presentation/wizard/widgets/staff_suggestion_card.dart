import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';

class StaffAssignmentItem {
  final int staffId;
  final String fullName;
  final String phone;
  final String email;
  bool isIncluded;
  String role;
  List<String> capabilities;
  String? gateName;
  final bool isConflict;
  final String? conflictReason;

  StaffAssignmentItem({
    required this.staffId,
    required this.fullName,
    this.phone = '',
    this.email = '',
    this.isIncluded = true,
    this.role = 'gate_scanner',
    List<String>? capabilities,
    this.gateName,
    this.isConflict = false,
    this.conflictReason,
  }) : capabilities = capabilities ?? [];

  factory StaffAssignmentItem.fromSuggestion(Map<String, dynamic> json) {
    final caps = json['suggested_capabilities'] is List
        ? List<String>.from(json['suggested_capabilities'])
        : (json['capabilities'] is List
              ? List<String>.from(json['capabilities'])
              : <String>[]);

    return StaffAssignmentItem(
      staffId: json['staff_id'] as int? ?? (json['staff'] as int? ?? 0),
      fullName: json['full_name']?.toString() ?? 'Staff Member',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      isIncluded: !(json['is_conflict'] as bool? ?? false),
      role:
          json['suggested_role']?.toString() ??
          (json['role']?.toString() ?? 'gate_scanner'),
      capabilities: caps,
      gateName:
          json['suggested_gate']?.toString() ?? json['gate_name']?.toString(),
      isConflict: json['is_conflict'] as bool? ?? false,
      conflictReason: json['conflict_reason']?.toString(),
    );
  }

  factory StaffAssignmentItem.fromDraft(dynamic draft) {
    return StaffAssignmentItem(
      staffId: draft.staffId as int,
      fullName: draft.staffName as String,
      phone: draft.staffPhone as String,
      isIncluded: draft.included as bool,
      role: draft.role as String,
      capabilities: List<String>.from(draft.capabilities as List),
      gateName: draft.gateName?.toString(),
      isConflict: draft.hasConflict as bool,
      conflictReason: draft.reason as String?,
    );
  }

  dynamic toDraft() {
    return {
      'staff_id': staffId,
      'staff_name': fullName,
      'staff_phone': phone,
      'role': role,
      'capabilities': capabilities,
      'gate_name': gateName ?? '',
      'included': isIncluded,
      'has_conflict': isConflict,
      'reason': conflictReason,
    };
  }

  Map<String, dynamic> toApiPayload() {
    return {
      'staff': staffId,
      'role': role,
      'capabilities': capabilities,
      if (gateName != null && gateName!.isNotEmpty) 'gate_name': gateName,
    };
  }
}

class StaffSuggestionCard extends StatelessWidget {
  final StaffAssignmentItem item;
  final List<String> venueGates;
  final ValueChanged<bool> onToggleInclude;
  final ValueChanged<String> onRoleChanged;
  final ValueChanged<String?> onGateChanged;
  final ValueChanged<List<String>> onCapabilitiesChanged;

  const StaffSuggestionCard({
    super.key,
    required this.item,
    this.venueGates = const [],
    required this.onToggleInclude,
    required this.onRoleChanged,
    required this.onGateChanged,
    required this.onCapabilitiesChanged,
  });

  static const List<Map<String, String>> roleOptionsEn = [
    {'value': 'gate_scanner', 'label': 'Gate Scanner'},
    {'value': 'reception', 'label': 'Reception'},
    {'value': 'usher', 'label': 'Usher'},
    {'value': 'supervisor', 'label': 'Supervisor'},
  ];

  static const List<Map<String, String>> roleOptionsAr = [
    {'value': 'gate_scanner', 'label': 'ماسح تذاكر البوابة'},
    {'value': 'reception', 'label': 'الاستقبال'},
    {'value': 'usher', 'label': 'مرشد وتوجيه'},
    {'value': 'supervisor', 'label': 'مشرف'},
  ];

  static const List<Map<String, String>> availableCapabilitiesEn = [
    {'key': 'scan_tickets', 'label': 'Scan'},
    {'key': 'manual_checkin', 'label': 'Manual Check-in'},
    {'key': 'view_guests', 'label': 'View Guests'},
    {'key': 'view_phone_numbers', 'label': 'View Phones'},
    {'key': 'edit_rsvp', 'label': 'Edit RSVP'},
    {'key': 'seat_guests', 'label': 'Seat Guests'},
    {'key': 'complete_tasks', 'label': 'Tasks'},
  ];

  static const List<Map<String, String>> availableCapabilitiesAr = [
    {'key': 'scan_tickets', 'label': 'مسح التذاكر'},
    {'key': 'manual_checkin', 'label': 'تسجيل يدوي'},
    {'key': 'view_guests', 'label': 'عرض الضيوف'},
    {'key': 'view_phone_numbers', 'label': 'عرض الهواتف'},
    {'key': 'edit_rsvp', 'label': 'تعديل التأكيد'},
    {'key': 'seat_guests', 'label': 'تسكين الضيوف'},
    {'key': 'complete_tasks', 'label': 'إنجاز المهام'},
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final roleOptions = isRtl ? roleOptionsAr : roleOptionsEn;
    final availableCapabilities = isRtl
        ? availableCapabilitiesAr
        : availableCapabilitiesEn;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.isIncluded ? colors.surfaceRaised : colors.surfaceSunken,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.isConflict
              ? colors.warning.withValues(alpha: 0.8)
              : (item.isIncluded
                    ? colors.border
                    : colors.border.withValues(alpha: 0.5)),
          width: item.isConflict ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Name, Switch, Avatar
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colors.accent.withValues(alpha: 0.15),
                child: Text(
                  item.fullName.isNotEmpty
                      ? item.fullName[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.fullName,
                      style: AppTypography.bodyMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.phone.isNotEmpty)
                      Text(
                        item.phone,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Switch(
                value: item.isIncluded,
                onChanged: onToggleInclude,
                activeThumbColor: colors.accent,
              ),
            ],
          ),

          // Conflict Banner if any
          if (item.isConflict && item.conflictReason != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colors.warningContainer.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: colors.warning,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.conflictReason!,
                      style: TextStyle(
                        color: colors.warning,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (item.isIncluded) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Role and Gate Row
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    initialValue: item.role,
                    isDense: true,
                    dropdownColor: colors.surfaceRaised,
                    style: TextStyle(color: colors.textPrimary, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: isRtl ? 'الدور' : 'Role',
                      labelStyle: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    items: roleOptions
                        .map(
                          (r) => DropdownMenuItem(
                            value: r['value']!,
                            child: Text(r['label']!),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onRoleChanged(val);
                    },
                  ),
                ),
                if (item.role == 'gate_scanner' && venueGates.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: item.gateName,
                      isDense: true,
                      dropdownColor: colors.surfaceRaised,
                      style: TextStyle(color: colors.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        labelText: isRtl ? 'البوابة' : 'Gate',
                        labelStyle: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(isRtl ? 'أي بوابة' : 'Any Gate'),
                        ),
                        ...venueGates.map(
                          (g) => DropdownMenuItem(value: g, child: Text(g)),
                        ),
                      ],
                      onChanged: onGateChanged,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),

            // Capabilities chips
            Text(
              isRtl ? 'الصلاحيات:' : 'Capabilities:',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: availableCapabilities.map((cap) {
                final key = cap['key']!;
                final isSelected = item.capabilities.contains(key);
                return FilterChip(
                  label: Text(
                    cap['label']!,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? colors.textOnAccent
                          : colors.textPrimary,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: colors.accent,
                  backgroundColor: colors.surface,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  onSelected: (selected) {
                    final updated = List<String>.from(item.capabilities);
                    if (selected) {
                      if (!updated.contains(key)) updated.add(key);
                    } else {
                      updated.remove(key);
                    }
                    onCapabilitiesChanged(updated);
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
