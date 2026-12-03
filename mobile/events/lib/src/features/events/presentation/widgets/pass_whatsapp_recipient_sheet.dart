import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/models/country_code.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/arabic_text_utils.dart';
import '../../../../core/utils/phone_normalizer.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_keyboard_aware_sheet.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';

/// Selected recipient returned by [PassWhatsAppRecipientSheet].
class PassWhatsAppRecipientSelection {
  final String name;
  final String phone;

  const PassWhatsAppRecipientSelection({
    required this.name,
    required this.phone,
  });
}

/// Local-first bottom sheet allowing an organizer to pick an Event Host,
/// a saved Directory Guest, or enter a custom phone number to launch WhatsApp
/// directly for sharing an Event Pass invitation.
class PassWhatsAppRecipientSheet extends StatefulWidget {
  final List<LocalEventHost> hosts;

  const PassWhatsAppRecipientSheet({super.key, this.hosts = const []});

  static Future<PassWhatsAppRecipientSelection?> show(
    BuildContext context, {
    List<LocalEventHost> hosts = const [],
  }) {
    return AppKeyboardAwareSheet.show<PassWhatsAppRecipientSelection>(
      context: context,
      builder: (_) => PassWhatsAppRecipientSheet(hosts: hosts),
    );
  }

  @override
  State<PassWhatsAppRecipientSheet> createState() =>
      _PassWhatsAppRecipientSheetState();
}

class _PassWhatsAppRecipientSheetState
    extends State<PassWhatsAppRecipientSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _customPhone = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      if (_searchQuery != _searchCtrl.text) {
        setState(() => _searchQuery = _searchCtrl.text);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesQuery(String name, String phone) {
    final trimmed = _searchQuery.trim();
    if (trimmed.isEmpty) return true;
    final normQuery = normalizeArabicText(trimmed);
    final normName = normalizeArabicText(name);
    if (normName.contains(normQuery)) return true;

    final queryDigits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
    if (queryDigits.isNotEmpty) {
      final phoneDigits = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (phoneDigits.contains(queryDigits)) return true;
    }
    return false;
  }

  void _selectRecipient(String name, String phone) {
    Navigator.of(
      context,
    ).pop(PassWhatsAppRecipientSelection(name: name, phone: phone));
  }

  void _submitCustomPhone() {
    final l10n = AppLocalizations.of(context)!;
    final digits = PhoneNormalizer.toWhatsAppDigits(_customPhone);
    if (digits == null) {
      AppToast.warning(context, l10n.invalidPhone);
      return;
    }
    Navigator.of(
      context,
    ).pop(PassWhatsAppRecipientSelection(name: '', phone: _customPhone.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final db = context.read<AppDatabase?>();

    final matchingHosts = widget.hosts
        .where(
          (h) => h.phone.trim().isNotEmpty && _matchesQuery(h.name, h.phone),
        )
        .toList();

    return AppKeyboardAwareSheet(
      title: l10n.pickWhatsAppRecipientTitle,
      subtitle: l10n.pickWhatsAppRecipientSubtitle,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colors.accent.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.whatsappDirectTextNotice,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            AppTextField(
              name: 'pass_whatsapp_recipient_search',
              controller: _searchCtrl,
              hintText: l10n.searchGuestsHint,
              prefixIcon: Icons.search_rounded,
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () => _searchCtrl.clear(),
                    )
                  : null,
            ),
            const SizedBox(height: 14),

            if (matchingHosts.isNotEmpty) ...[
              Text(
                l10n.hostsSectionTitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              ...matchingHosts.map(
                (host) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _RecipientTile(
                    name: host.name,
                    phone: host.phone,
                    icon: Icons.person_outline_rounded,
                    onTap: () => _selectRecipient(host.name, host.phone),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],

            if (db != null)
              StreamBuilder<List<LocalDirectoryGuest>>(
                stream: db.watchDirectoryGuests(),
                builder: (context, snapshot) {
                  final allGuests =
                      snapshot.data ?? const <LocalDirectoryGuest>[];
                  final matchingGuests = allGuests
                      .where(
                        (g) =>
                            g.isActive &&
                            !g.doNotMessage &&
                            g.phone.trim().isNotEmpty &&
                            _matchesQuery(g.name, g.phone),
                      )
                      .toList();

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.directoryGuestsSectionTitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (matchingGuests.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: AppEmptyState(
                            icon: Icons.people_outline_rounded,
                            title: l10n.noGuestsInDirectory,
                            description: l10n.pickWhatsAppRecipientSubtitle,
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: matchingGuests.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final guest = matchingGuests[idx];
                            return _RecipientTile(
                              name: guest.name,
                              phone: guest.phone,
                              icon: Icons.person_pin_circle_outlined,
                              onTap: () =>
                                  _selectRecipient(guest.name, guest.phone),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),

            const SizedBox(height: 12),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: 12),

            Text(
              l10n.customRecipientPhoneLabel,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            AppPhoneField(
              defaultCountry: CountryCodes.defaultCountry,
              onChanged: (val) => setState(() => _customPhone = val),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: l10n.sendWhatsAppNowBtn,
              icon: Icons.chat_outlined,
              onPressed: PhoneNormalizer.toWhatsAppDigits(_customPhone) != null
                  ? _submitCustomPhone
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipientTile extends StatelessWidget {
  final String name;
  final String phone;
  final IconData icon;
  final VoidCallback onTap;

  const _RecipientTile({
    required this.name,
    required this.phone,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.surfaceSunken,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: colors.accent.withValues(alpha: 0.14),
              child: Icon(icon, size: 18, color: colors.accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    phone,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chat_outlined, size: 20, color: colors.success),
          ],
        ),
      ),
    );
  }
}
