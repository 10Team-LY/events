import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/layout/shell_insets.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/features/events/calendar/domain/calendar_models.dart';

class SlotActionBar extends StatelessWidget {
  final CalendarSlotSelection slot;
  final ValueChanged<Duration> onDurationChanged;
  final ValueChanged<CalendarSlotSelection> onProceed;
  final VoidCallback onDismiss;

  const SlotActionBar({
    super.key,
    required this.slot,
    required this.onDurationChanged,
    required this.onProceed,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final insets = ShellInsets.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final primaryAccent = isDark
        ? const Color(0xFF8B6BF7)
        : const Color(0xFF6C4CE8);

    final timeFormat = DateFormat.jm();
    final startStr = timeFormat.format(slot.startDateTime);
    final endStr = timeFormat.format(slot.endDateTime);
    final venueColor = context.venueColor(slot.venueId);

    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, insets.bottomInset + 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: venueColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  slot.venueName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onDismiss,
              ),
            ],
          ),

          const SizedBox(height: 4),

          // Time range and duration
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 14, color: textSecondary),
              const SizedBox(width: 4),
              Text(
                '$startStr - $endStr (${slot.duration.inHours > 0 ? "${slot.duration.inHours}h" : ""}${slot.duration.inMinutes % 60 > 0 ? " ${slot.duration.inMinutes % 60}m" : ""})',
                style: TextStyle(
                  fontSize: 13,
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Duration quick chips
          Row(
            children: [
              _buildDurationChip(
                const Duration(minutes: 30),
                '30m',
                primaryAccent,
              ),
              const SizedBox(width: 8),
              _buildDurationChip(const Duration(hours: 1), '1h', primaryAccent),
              const SizedBox(width: 8),
              _buildDurationChip(const Duration(hours: 2), '2h', primaryAccent),
              const SizedBox(width: 8),
              _buildDurationChip(const Duration(hours: 3), '3h', primaryAccent),
              const SizedBox(width: 8),
              _buildDurationChip(const Duration(hours: 4), '4h', primaryAccent),
            ],
          ),

          if (slot.hasConflict) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFEF4444), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${l10n.slotConflictAlert}: ${slot.conflictingEventTitle ?? ""}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Primary Create Action Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: slot.hasConflict
                  ? const Color(0xFF64748B)
                  : primaryAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => onProceed(slot),
            child: Text(
              l10n.createEventAtSlot,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationChip(Duration dur, String label, Color accentColor) {
    final isSelected = slot.duration == dur;
    return GestureDetector(
      onTap: () => onDurationChanged(dur),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? accentColor : accentColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected
                ? accentColor
                : accentColor.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : accentColor,
          ),
        ),
      ),
    );
  }
}
