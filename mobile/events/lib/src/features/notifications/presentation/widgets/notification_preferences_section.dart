import 'package:material_ui/material_ui.dart';
import '../../../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/notifications_repository.dart';

class NotificationPreferencesSection extends StatefulWidget {
  final NotificationsRepository repository;

  const NotificationPreferencesSection({super.key, required this.repository});

  @override
  State<NotificationPreferencesSection> createState() =>
      _NotificationPreferencesSectionState();
}

class _NotificationPreferencesSectionState
    extends State<NotificationPreferencesSection> {
  bool _guestsEnabled = true;
  bool _systemEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await widget.repository.getPreferences();
    if (mounted) {
      setState(() {
        for (final p in prefs) {
          final cat = p['category'];
          final en = p['enabled'] ?? true;
          if (cat == 'guests') _guestsEnabled = en;
          if (cat == 'system') _systemEnabled = en;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _toggle(String category, bool val) async {
    setState(() {
      if (category == 'guests') _guestsEnabled = val;
      if (category == 'system') _systemEnabled = val;
    });
    final success = await widget.repository.updatePreference(category, val);
    if (!success && mounted) {
      // Revert if failed
      setState(() {
        if (category == 'guests') _guestsEnabled = !val;
        if (category == 'system') _systemEnabled = !val;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.notifications_active_outlined,
                  size: 20,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n?.notificationPreferencesTitle ??
                          'Notification Preferences',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      l10n?.notificationPreferencesDesc ??
                          'Choose which notifications you receive',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            )
          else ...[
            // 1. Events (Critical / Locked)
            _buildPrefTile(
              title: l10n?.prefEventsTitle ?? 'Events & Schedules',
              subtitle:
                  l10n?.prefEventsDesc ??
                  'Time, venue changes and cancellations (Mandatory)',
              isEnabled: true,
              isLocked: true,
              colors: colors,
            ),
            const Divider(height: 16),

            // 2. Gate & Check-in (Critical / Locked)
            _buildPrefTile(
              title: l10n?.prefGateTitle ?? 'Gate & Staff Assignments',
              subtitle:
                  l10n?.prefGateDesc ??
                  'Shift assignments and ticket scanner alerts (Mandatory)',
              isEnabled: true,
              isLocked: true,
              colors: colors,
            ),
            const Divider(height: 16),

            // 3. Guests & RSVPs (Mutable)
            _buildPrefTile(
              title: l10n?.prefGuestsTitle ?? 'RSVP Activity Digests',
              subtitle:
                  l10n?.prefGuestsDesc ??
                  'Periodic summary of confirmed and declined RSVPs',
              isEnabled: _guestsEnabled,
              isLocked: false,
              colors: colors,
              onChanged: (val) => _toggle('guests', val),
            ),
            const Divider(height: 16),

            // 4. System (Mutable)
            _buildPrefTile(
              title: l10n?.prefSystemTitle ?? 'System Updates',
              subtitle:
                  l10n?.prefSystemDesc ??
                  'General platform maintenance and announcements',
              isEnabled: _systemEnabled,
              isLocked: false,
              colors: colors,
              onChanged: (val) => _toggle('system', val),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrefTile({
    required String title,
    required String subtitle,
    required bool isEnabled,
    required bool isLocked,
    required AppColors colors,
    ValueChanged<bool>? onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (isLocked) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: colors.textSecondary.withValues(alpha: 0.6),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(color: colors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: isEnabled,
          activeTrackColor: colors.accent,
          onChanged: isLocked ? null : onChanged,
        ),
      ],
    );
  }
}
