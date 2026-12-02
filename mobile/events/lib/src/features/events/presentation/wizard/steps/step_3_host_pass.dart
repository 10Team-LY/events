import 'package:events/l10n/app_localizations.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import 'package:events/src/core/models/country_code.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_phone_field.dart';
import 'package:events/src/core/widgets/app_text_field.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/invitations/presentation/screens/invitation_designer_screen.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';

class Step3HostPassView extends StatefulWidget {
  final VoidCallback onSaveDraftAndExit;

  const Step3HostPassView({super.key, required this.onSaveDraftAndExit});

  @override
  State<Step3HostPassView> createState() => _Step3HostPassViewState();
}

class _Step3HostPassViewState extends State<Step3HostPassView> {
  late final TextEditingController _quotaCtrl;
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    final prov = context.read<EventWizardProvider>();
    final passCfg = prov.payload.passConfig;
    var defaultQuota = passCfg.quota;
    if (defaultQuota == null && prov.payload.expectedGuests > 0) {
      defaultQuota = prov.payload.expectedGuests;
    }
    _quotaCtrl = TextEditingController(
      text: defaultQuota != null ? '$defaultQuota' : '',
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _quotaCtrl.text.isNotEmpty) return;
      try {
        final venuesProv = context.read<VenuesProvider>();
        final venue = venuesProv.allVenues
            .where((v) => v.id == prov.payload.venueId)
            .firstOrNull;
        if (venue?.capacity != null) {
          _quotaCtrl.text = '${venue!.capacity}';
          prov.updatePassConfig(passCfg.copyWith(quota: venue.capacity));
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _quotaCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddHostDialog({DraftHost? existing}) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var phoneVal = existing?.phone ?? '';

    final saved = await showDialog<DraftHost>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: colors.surface,
          title: Text(
            l10n.addHostBtn,
            style: TextStyle(color: colors.textPrimary),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  name: 'host_name',
                  controller: nameCtrl,
                  labelText: l10n.hostNameLabel,
                  maxLength: 120,
                ),
                const SizedBox(height: 12),
                AppPhoneField(
                  initialValue: phoneVal,
                  defaultCountry: CountryCodes.defaultCountry,
                  onChanged: (v) => phoneVal = v,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  name: 'host_notes',
                  controller: notesCtrl,
                  labelText: l10n.hostNotesLabel,
                  maxLength: 300,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancelBtn),
            ),
            TextButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || phoneVal.trim().length < 7) {
                  AppToast.warning(ctx, l10n.fieldRequiredError);
                  return;
                }
                Navigator.pop(
                  ctx,
                  DraftHost(
                    clientKey: existing?.clientKey ?? const Uuid().v4(),
                    name: nameCtrl.text.trim(),
                    phone: phoneVal.trim(),
                    notes: notesCtrl.text.trim(),
                  ),
                );
              },
              child: Text(
                l10n.confirmCheckInBtn,
                style: TextStyle(color: colors.accent, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    nameCtrl.dispose();
    notesCtrl.dispose();

    if (saved != null && mounted) {
      final prov = context.read<EventWizardProvider>();
      if (existing != null) {
        prov.updateHost(saved);
      } else {
        prov.addHost(saved);
      }
    }
  }

  Future<void> _pickFromContacts() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final status = await FlutterContacts.permissions.request(PermissionType.read);
      if (status != PermissionStatus.granted &&
          status != PermissionStatus.limited) {
        if (mounted) AppToast.warning(context, l10n.fieldRequiredError);
        return;
      }
      final contacts = await FlutterContacts.getAll(
        properties: {ContactProperty.name, ContactProperty.phone},
      );
      final valid = contacts.where((c) => c.phones.isNotEmpty).toList();
      if (!mounted || valid.isEmpty) return;

      final chosen = await showModalBottomSheet<Contact>(
        context: context,
        backgroundColor: context.colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => ListView.builder(
          itemCount: valid.length,
          itemBuilder: (_, idx) {
            final c = valid[idx];
            return ListTile(
              title: Text(c.displayName ?? ''),
              subtitle: Text(c.phones.first.number),
              onTap: () => Navigator.pop(ctx, c),
            );
          },
        ),
      );

      if (chosen != null && mounted) {
        context.read<EventWizardProvider>().addHost(
              DraftHost(
                clientKey: const Uuid().v4(),
                name: chosen.displayName ?? l10n.hostNameLabel,
                phone: chosen.phones.first.number,
              ),
            );
      }
    } catch (e) {
      if (mounted) AppToast.error(context, e.toString());
    }
  }

  Future<void> _pickDateTime(bool isStart) async {
    final prov = context.read<EventWizardProvider>();
    final cfg = prov.payload.passConfig;
    final baseDate = isStart
        ? (cfg.validFrom ??
            (prov.payload.date?.subtract(const Duration(hours: 3)) ??
                DateTime.now()))
        : (cfg.validUntil ??
            (prov.payload.endsAt?.add(const Duration(hours: 3)) ??
                DateTime.now().add(const Duration(hours: 6))));

    final d = await showDatePicker(
      context: context,
      initialDate: baseDate,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(baseDate),
    );
    if (t == null || !mounted) return;
    final dt = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    prov.updatePassConfig(
      isStart ? cfg.copyWith(validFrom: dt) : cfg.copyWith(validUntil: dt),
    );
  }

  Future<void> _openDesigner() async {
    final prov = context.read<EventWizardProvider>();
    final result = await context.push<Map<String, dynamic>>(
      '/events/draft/invitation',
      extra: InvitationDesignerArgs(
        eventTitle: prov.payload.title,
        eventDate: prov.payload.date,
        venueName: prov.payload.venueName,
        venueAddress: prov.payload.venueAddress,
        accessMode: prov.payload.accessMode,
        initialConfig: prov.payload.invitationConfig,
      ),
    );
    if (result != null && mounted) {
      prov.updateInvitationConfig(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.watch<EventWizardProvider>();
    final passCfg = prov.payload.passConfig;
    final hosts = prov.payload.hosts;

    int? venueCap;
    try {
      venueCap = context
          .watch<VenuesProvider>()
          .allVenues
          .where((v) => v.id == prov.payload.venueId)
          .firstOrNull
          ?.capacity;
    } catch (_) {}

    final parsedQuota = int.tryParse(_quotaCtrl.text.trim());
    final quotaAboveCap =
        venueCap != null && parsedQuota != null && parsedQuota > venueCap;

    final invTemplate = prov.payload.invitationConfig['template_id']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hosts Header + Actions
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l10n.hostsSectionTitle,
              style: AppTypography.bodyMd.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: _pickFromContacts,
              icon: const Icon(Icons.contacts_outlined, size: 16),
              label: Text(l10n.pickHostFromContactsBtn),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (hosts.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.warningContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.warning),
            ),
            child: Text(
              l10n.noHostAddedWarning,
              style: TextStyle(color: colors.textPrimary, fontSize: 12.5),
            ),
          )
        else
          ...hosts.map(
            (h) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          h.name,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          h.phone,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: colors.accent, size: 18),
                    onPressed: () => _showAddHostDialog(existing: h),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: colors.danger, size: 18),
                    onPressed: () => prov.removeHost(h.clientKey),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _showAddHostDialog(),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(l10n.addHostBtn),
        ),
        const SizedBox(height: 18),

        // Soft Quota
        AppTextField(
          name: 'pass_quota',
          controller: _quotaCtrl,
          labelText: l10n.passQuotaLabel,
          hintText: l10n.passQuotaUnlimitedHint,
          keyboardType: TextInputType.number,
          onChanged: (val) {
            final q = int.tryParse((val ?? '').trim());
            prov.updatePassConfig(
              q == null
                  ? passCfg.copyWith(clearQuota: true)
                  : passCfg.copyWith(quota: q),
            );
          },
        ),
        if (quotaAboveCap) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.warningContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.warning),
            ),
            child: Text(
              l10n.passQuotaAboveCapacityWarning(parsedQuota, venueCap),
              style: TextStyle(color: colors.textPrimary, fontSize: 12),
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Advanced Collapsible
        InkWell(
          onTap: () => setState(() => _showAdvanced = !_showAdvanced),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, color: colors.accent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.advancedPassSettingsTitle,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  _showAdvanced ? Icons.expand_less : Icons.expand_more,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (_showAdvanced) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surfaceSunken,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.validityWindowLabel,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickDateTime(true),
                      icon: const Icon(Icons.schedule_rounded, size: 16),
                      label: Text(
                        passCfg.validFrom != null
                            ? '${l10n.validFromLabel}: ${passCfg.validFrom!.hour}:${passCfg.validFrom!.minute.toString().padLeft(2, '0')}'
                            : l10n.validFromLabel,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickDateTime(false),
                      icon: const Icon(Icons.schedule_rounded, size: 16),
                      label: Text(
                        passCfg.validUntil != null
                            ? '${l10n.validUntilLabel}: ${passCfg.validUntil!.hour}:${passCfg.validUntil!.minute.toString().padLeft(2, '0')}'
                            : l10n.validUntilLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: passCfg.separatePerHost,
                  activeThumbColor: colors.accent,
                  title: Text(
                    l10n.separatePassPerHostLabel,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.separatePassPerHostDesc,
                    style: TextStyle(color: colors.textSecondary, fontSize: 12),
                  ),
                  onChanged: (v) => prov.updatePassConfig(
                    passCfg.copyWith(separatePerHost: v),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Design the Invitation Card
        InkWell(
          onTap: _openDesigner,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: invTemplate != null
                  ? colors.accentContainer
                  : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: invTemplate != null ? colors.accent : colors.border,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.accent.withValues(alpha: 0.15),
                  child: Icon(Icons.palette_outlined, color: colors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.designInvitationCardTitle,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        invTemplate != null
                            ? l10n.designInvitationCardConfigured(invTemplate)
                            : l10n.designInvitationCardUnconfigured,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        AppButton(
          label: isRtl ? 'المتابعة للمراجعة' : 'Continue to Review',
          onPressed: () => prov.nextStep(),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () async {
              await prov.saveDraftNow();
              widget.onSaveDraftAndExit();
            },
            child: Text(
              isRtl ? 'حفظ كمسودة وخروج' : 'Save draft & exit',
              style: TextStyle(color: colors.textSecondary, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}
