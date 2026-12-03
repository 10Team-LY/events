import 'dart:async';

import 'package:events/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/sync/outbox_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/utils/share_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_keyboard_aware_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../../core/widgets/role_gate.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../invitations/data/invitations_repository.dart';
import '../../../invitations/presentation/screens/invitation_designer_screen.dart';
import '../../data/repositories/events_repository.dart';
import 'pass_whatsapp_recipient_sheet.dart';

/// Event Pass management & telemetry tab inside [EventDetailsScreen].
///
/// Reactively watches local Drift tables (`event_passes`, `event_hosts`,
/// `pending_pass_entries`, `check_in_logs`) so UI remains responsive offline and
/// reconciles immediately when sync or pass mutations finish.
class EventPassTab extends StatefulWidget {
  final EventSummaryModel event;
  final VoidCallback? onDesignInvitation;

  const EventPassTab({
    super.key,
    required this.event,
    this.onDesignInvitation,
  });

  @override
  State<EventPassTab> createState() => _EventPassTabState();
}

class _EventPassTabState extends State<EventPassTab> {
  final Set<int> _busyPassIds = <int>{};

  Future<void> _openInvitationDesigner(BuildContext context) async {
    if (widget.onDesignInvitation != null) {
      widget.onDesignInvitation!();
      return;
    }
    final monitor = context.read<ConnectivityMonitor?>();
    if (monitor != null) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.designInvitation,
        monitorOverride: monitor,
      );
      if (!allowed || !context.mounted) return;
    }
    if (!context.mounted) return;
    context.push(
      '/events/${widget.event.id}/invitation',
      extra: InvitationDesignerArgs(
        eventId: widget.event.id,
        initialConfig: widget.event.invitationConfig,
        eventTitle: widget.event.title,
        eventDate: widget.event.date,
        venueName: widget.event.effectiveVenueName,
        venueAddress: widget.event.effectiveVenueAddress,
      ),
    );
  }

  Future<void> _sharePassCard(LocalEventPass pass) async {
    if (_busyPassIds.contains(pass.id)) return;
    setState(() => _busyPassIds.add(pass.id));
    try {
      final shareService = context.read<ShareService?>();
      if (shareService == null) {
        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          AppToast.error(context, l10n.serverError);
        }
        return;
      }
      await shareService.sharePassCard(
        context,
        eventId: widget.event.id,
        passId: pass.id,
        eventTitle: widget.event.title,
        eventDate: widget.event.date,
        venueName: widget.event.effectiveVenueName,
        venueAddress: widget.event.effectiveVenueAddress,
        invitationConfig: widget.event.invitationConfig,
      );
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  Future<String> _composeFallbackPassCaption(
    BuildContext context, {
    String? recipientName,
  }) async {
    final lang = Localizations.localeOf(context).languageCode;
    final shareService = context.read<ShareService?>();
    if (shareService != null) {
      return shareService.resolveShareCaption(
        eventId: widget.event.id,
        eventTitle: widget.event.title,
        eventDate: widget.event.date,
        venueName: widget.event.effectiveVenueName,
        venueAddress: widget.event.effectiveVenueAddress,
        lang: lang,
        guestName: recipientName,
        invitationConfig: widget.event.invitationConfig,
      );
    }
    return MessageTemplateComposer.renderLocally(
      category: 'general',
      lang: lang,
      eventTitle: widget.event.title,
      date: widget.event.date,
      venueName: widget.event.effectiveVenueName,
      venueAddress: widget.event.effectiveVenueAddress,
      guestName: recipientName,
      fields: widget.event.invitationConfig['fields'] is Map
          ? Map<String, dynamic>.from(
              widget.event.invitationConfig['fields'] as Map,
            )
          : const {},
      customMessageText: widget.event.invitationConfig['message_text']?.toString(),
    ).text;
  }

  Future<void> _launchWhatsAppForPass(
    LocalEventPass pass, {
    required String phone,
    String? recipientName,
  }) async {
    if (_busyPassIds.contains(pass.id)) return;
    setState(() => _busyPassIds.add(pass.id));
    try {
      final shareService = context.read<ShareService?>();
      if (shareService != null) {
        await shareService.launchPassToWhatsApp(
          context,
          eventId: widget.event.id,
          passId: pass.id,
          rawPhone: phone,
          recipientName: recipientName,
          eventTitle: widget.event.title,
          eventDate: widget.event.date,
          venueName: widget.event.effectiveVenueName,
          venueAddress: widget.event.effectiveVenueAddress,
          invitationConfig: widget.event.invitationConfig,
          promptMarkSent: pass.cardSentAt == null,
        );
      } else {
        final caption = await _composeFallbackPassCaption(
          context,
          recipientName: recipientName,
        );
        if (!mounted) return;
        await ExternalLauncher.openWhatsAppChat(
          phone,
          caption,
          context: context,
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  Future<void> _sendPassViaWhatsApp(
    LocalEventPass pass,
    List<LocalEventHost> hosts,
    LocalEventHost? assignedHost,
  ) async {
    if (assignedHost != null && assignedHost.phone.trim().isNotEmpty) {
      await _launchWhatsAppForPass(
        pass,
        phone: assignedHost.phone,
        recipientName: assignedHost.name,
      );
      return;
    }

    final selection = await PassWhatsAppRecipientSheet.show(
      context,
      hosts: hosts,
    );
    if (selection == null || !mounted) return;
    await _launchWhatsAppForPass(
      pass,
      phone: selection.phone,
      recipientName: selection.name.isNotEmpty ? selection.name : null,
    );
  }

  Future<void> _launchHostQuickWhatsApp(LocalEventHost host) async {
    try {
      final caption = await _composeFallbackPassCaption(
        context,
        recipientName: host.name,
      );
      if (!mounted) return;
      await ExternalLauncher.openWhatsAppChat(
        host.phone,
        caption,
        context: context,
      );
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _editQuota(LocalEventPass pass) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final controller = TextEditingController(
      text: pass.quota != null ? '${pass.quota}' : '',
    );

    final result = await showModalBottomSheet<_QuotaEditOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppKeyboardAwareSheet(
        title: l10n.editQuotaTitle,
        subtitle: pass.label.isNotEmpty ? pass.label : widget.event.title,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              name: 'quota',
              controller: controller,
              labelText: l10n.passQuotaLabel,
              hintText: l10n.passQuotaUnlimitedHint,
              keyboardType: TextInputType.number,
              prefixIcon: Icons.groups_2_outlined,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => Navigator.of(ctx).pop(
                const _QuotaEditOutcome(clearQuota: true),
              ),
              icon: Icon(
                Icons.all_inclusive_rounded,
                size: 18,
                color: colors.textSecondary,
              ),
              label: Text(
                l10n.passQuotaUnlimitedHint,
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
          ],
        ),
        footer: AppButton(
          label: l10n.saveChangesBtn,
          onPressed: () {
            final raw = controller.text.trim();
            if (raw.isEmpty) {
              Navigator.of(ctx).pop(const _QuotaEditOutcome(clearQuota: true));
              return;
            }
            final parsed = int.tryParse(raw);
            if (parsed == null || parsed < 1) {
              AppToast.warning(ctx, l10n.fieldRequiredError);
              return;
            }
            Navigator.of(ctx).pop(_QuotaEditOutcome(quota: parsed));
          },
        ),
      ),
    );
    controller.dispose();

    if (result == null || !mounted) return;
    setState(() => _busyPassIds.add(pass.id));
    try {
      await context.read<EventsRepository>().updatePass(
            pass.id,
            quota: result.quota,
            clearQuota: result.clearQuota,
          );
      if (mounted) AppToast.success(context, l10n.saveChangesBtn);
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  Future<void> _editValidity(LocalEventPass pass) async {
    final l10n = AppLocalizations.of(context)!;
    final initialFrom = pass.validFrom?.toLocal() ?? widget.event.date.toLocal();
    final initialUntil = pass.validUntil?.toLocal() ??
        (widget.event.endsAt?.toLocal() ??
            widget.event.date.toLocal().add(const Duration(hours: 6)));

    final pickedFromDate = await showDatePicker(
      context: context,
      initialDate: initialFrom,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (pickedFromDate == null || !mounted) return;

    final pickedFromTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialFrom),
    );
    if (pickedFromTime == null || !mounted) return;

    final newFrom = DateTime(
      pickedFromDate.year,
      pickedFromDate.month,
      pickedFromDate.day,
      pickedFromTime.hour,
      pickedFromTime.minute,
    );

    final pickedUntilDate = await showDatePicker(
      context: context,
      initialDate: initialUntil.isAfter(newFrom) ? initialUntil : newFrom,
      firstDate: newFrom,
      lastDate: DateTime(2035),
    );
    if (pickedUntilDate == null || !mounted) return;

    final pickedUntilTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialUntil),
    );
    if (pickedUntilTime == null || !mounted) return;

    final newUntil = DateTime(
      pickedUntilDate.year,
      pickedUntilDate.month,
      pickedUntilDate.day,
      pickedUntilTime.hour,
      pickedUntilTime.minute,
    );

    setState(() => _busyPassIds.add(pass.id));
    try {
      await context.read<EventsRepository>().updatePass(
            pass.id,
            validFrom: newFrom,
            validUntil: newUntil,
          );
      if (mounted) AppToast.success(context, l10n.saveChangesBtn);
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  Future<void> _rotatePass(LocalEventPass pass) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: l10n.rotatePassTitle,
      message: l10n.rotatePassBody,
      confirmLabel: l10n.rotatePassBtn,
      cancelLabel: l10n.cancelBtn,
      icon: Icons.refresh_rounded,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyPassIds.add(pass.id));
    try {
      await context.read<EventsRepository>().rotatePass(pass.id);
      if (mounted) AppToast.success(context, l10n.passRotatedSuccess);
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  Future<void> _revokePass(LocalEventPass pass) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: l10n.revokePassTitle,
      message: l10n.revokePassBody,
      confirmLabel: l10n.revokePassBtn,
      cancelLabel: l10n.cancelBtn,
      isDestructive: true,
      icon: Icons.block_rounded,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyPassIds.add(pass.id));
    try {
      await context.read<EventsRepository>().revokePass(pass.id);
      if (mounted) AppToast.success(context, l10n.passRevokedSuccess);
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  Future<void> _markPassSentManually(LocalEventPass pass) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busyPassIds.add(pass.id));
    try {
      final outbox = context.read<OutboxService?>();
      await context.read<EventsRepository>().markPassSent(
            pass.id,
            outbox: outbox,
          );
      if (mounted) AppToast.success(context, l10n.passMarkedSentSuccess);
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _busyPassIds.remove(pass.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final db = context.watch<AppDatabase?>();

    if (db == null) {
      return AppEmptyState(
        icon: Icons.qr_code_2_rounded,
        title: l10n.tabPass,
        description: l10n.noEventsTitle,
      );
    }

    return StreamBuilder<List<EventPassWithLiveCount>>(
      stream: db.watchPassesWithLiveCountsForEvent(widget.event.id),
      builder: (context, passSnap) {
        final passes = passSnap.data ?? const <EventPassWithLiveCount>[];
        return StreamBuilder<List<LocalEventHost>>(
          stream: db.watchEventHostsForEvent(widget.event.id),
          builder: (context, hostSnap) {
            final hosts = hostSnap.data ?? const <LocalEventHost>[];
            final hostById = <int, LocalEventHost>{
              for (final h in hosts) h.id: h,
            };
            return StreamBuilder<PassEntryStats>(
              stream: db.watchPassEntryStats(widget.event.id),
              builder: (context, statsSnap) {
                final stats = statsSnap.data ?? const PassEntryStats();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Owner quick card for Invitation Designer
                    RoleGate(
                      requireOwner: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ElevatedFieldCard(
                          backgroundColor: colors.surface,
                          borderRadius: 14,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: colors.accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.palette_outlined,
                                      color: colors.accent,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.designInvitationCardTitle,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: colors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          l10n.designInvitationCardUnconfigured,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: AppButton(
                                  label: l10n.invitationQuickAction,
                                  isFullWidth: false,
                                  height: 36,
                                  borderRadius: 10,
                                  onPressed: () =>
                                      _openInvitationDesigner(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Entry Telemetry & Timeline Summary
                    _PassStatsCard(stats: stats),
                    const SizedBox(height: 16),

                    // Pass cards
                    if (passes.isEmpty)
                      AppEmptyState(
                        icon: Icons.qr_code_2_rounded,
                        title: l10n.tabPass,
                        description: l10n.noEventsTitle,
                      )
                    else
                      ...passes.map(
                        (item) {
                          final assignedHost = item.pass.hostId != null
                              ? hostById[item.pass.hostId!]
                              : null;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _EventPassCard(
                              item: item,
                              host: assignedHost,
                              isBusy: _busyPassIds.contains(item.pass.id),
                              onShare: () => _sharePassCard(item.pass),
                              onWhatsAppSend: () => _sendPassViaWhatsApp(
                                item.pass,
                                hosts,
                                assignedHost,
                              ),
                              onEditQuota: () => _editQuota(item.pass),
                              onEditValidity: () => _editValidity(item.pass),
                              onRotate: () => _rotatePass(item.pass),
                              onRevoke: () => _revokePass(item.pass),
                              onMarkSent: () =>
                                  _markPassSentManually(item.pass),
                            ),
                          );
                        },
                      ),

                    // Hosts Contact Directory
                    if (hosts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.hostsSectionTitle,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...hosts.map(
                        (h) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _HostContactCard(
                            host: h,
                            onWhatsApp: () => _launchHostQuickWhatsApp(h),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _QuotaEditOutcome {
  final int? quota;
  final bool clearQuota;

  const _QuotaEditOutcome({this.quota, this.clearQuota = false});
}

class _PassStatsCard extends StatelessWidget {
  final PassEntryStats stats;

  const _PassStatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final totalQuota = stats.totalQuota;
    final ratio = totalQuota != null && totalQuota > 0
        ? (stats.totalEntered / totalQuota).clamp(0.0, 1.0)
        : 0.0;
    final quotaDisplay = totalQuota != null
        ? '${stats.totalEntered} / $totalQuota'
        : '${stats.totalEntered} / ∞';

    final sortedHours = stats.hourlyBuckets.keys.toList()..sort();
    final maxBucket = sortedHours.isEmpty
        ? 1
        : sortedHours
            .map((h) => stats.hourlyBuckets[h] ?? 0)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1, 1000000);

    return ElevatedFieldCard(
      backgroundColor: colors.surface,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.analytics_outlined, color: colors.accent, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.entryStatsTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                quotaDisplay,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: totalQuota != null && stats.totalEntered > totalQuota
                      ? colors.danger
                      : colors.accent,
                ),
              ),
            ],
          ),
          if (totalQuota != null && totalQuota > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: colors.border.withValues(alpha: 0.4),
                valueColor: AlwaysStoppedAnimation<Color>(
                  stats.totalEntered > totalQuota
                      ? colors.danger
                      : colors.accent,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.speed_rounded, size: 16, color: colors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.last15MinRateLabel,
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
              ),
              Text(
                '${stats.last15MinEntered}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          if (sortedHours.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l10n.hourlyTimelineLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 54,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: sortedHours.take(8).map((hour) {
                  final count = stats.hourlyBuckets[hour] ?? 0;
                  final hFactor = (count / maxBucket).clamp(0.15, 1.0);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 32 * hFactor,
                            decoration: BoxDecoration(
                              color: colors.accent.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${hour.toString().padLeft(2, '0')}h',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EventPassCard extends StatelessWidget {
  final EventPassWithLiveCount item;
  final LocalEventHost? host;
  final bool isBusy;
  final VoidCallback onShare;
  final VoidCallback onWhatsAppSend;
  final VoidCallback onEditQuota;
  final VoidCallback onEditValidity;
  final VoidCallback onRotate;
  final VoidCallback onRevoke;
  final VoidCallback onMarkSent;

  const _EventPassCard({
    required this.item,
    this.host,
    required this.isBusy,
    required this.onShare,
    required this.onWhatsAppSend,
    required this.onEditQuota,
    required this.onEditValidity,
    required this.onRotate,
    required this.onRevoke,
    required this.onMarkSent,
  });

  String _formatWindow(DateTime? from, DateTime? until, AppLocalizations l10n) {
    if (from == null && until == null) return l10n.passQuotaUnlimitedHint;
    String fmt(DateTime dt) {
      final local = dt.toLocal();
      final m = local.month.toString().padLeft(2, '0');
      final d = local.day.toString().padLeft(2, '0');
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '$m/$d $hh:$mm';
    }

    if (from != null && until != null) return '${fmt(from)} → ${fmt(until)}';
    if (from != null) return '${l10n.validFromLabel}: ${fmt(from)}';
    return '${l10n.validUntilLabel}: ${fmt(until!)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final pass = item.pass;
    final isRevoked = pass.revokedAt != null;
    final isOverQuota = pass.quota != null && item.liveEnteredCount > pass.quota!;
    final title = pass.label.isNotEmpty
        ? pass.label
        : (host != null ? host!.name : l10n.tabPass);
    final qrPayload = 'GFP1:${pass.token}';

    return ElevatedFieldCard(
      backgroundColor: colors.surface,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                  if (host != null && host!.name != title) ...[
                    const SizedBox(height: 2),
                    Text(
                      host!.name,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (pass.cardSentAt != null)
                    _StatusBadge(
                      label: l10n.passSentBadge,
                      color: colors.success,
                    ),
                  _StatusBadge(
                    label: isRevoked
                        ? l10n.passRevokedBadge
                        : l10n.passActiveLabel,
                    color: isRevoked ? colors.danger : colors.accent,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Live Headcount vs Quota
          Row(
            children: [
              Expanded(
                child: Text(
                  pass.quota != null
                      ? '${item.liveEnteredCount} / ${pass.quota}'
                      : '${item.liveEnteredCount} / ∞',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isOverQuota ? colors.danger : colors.textPrimary,
                  ),
                ),
              ),
              if (item.pendingCount > 0)
                _StatusBadge(
                  label: '+${item.pendingCount}',
                  color: colors.warning,
                ),
            ],
          ),
          if (pass.quota != null && pass.quota! > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (item.liveEnteredCount / pass.quota!).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: colors.border.withValues(alpha: 0.4),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverQuota ? colors.danger : colors.success,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.schedule_outlined,
                size: 14,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _formatWindow(pass.validFrom, pass.validUntil, l10n),
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
              ),
            ],
          ),

          // Organizer-only QR & pass management controls
          RoleGate(
            requireOwner: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: QrImageView(
                      data: qrPayload,
                      version: QrVersions.auto,
                      size: 132,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: l10n.sendCardToHostBtn,
                  icon: Icons.share_rounded,
                  isLoading: isBusy,
                  onPressed: isRevoked || isBusy ? null : onShare,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: isRevoked || isBusy ? null : onWhatsAppSend,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.success,
                    side: BorderSide(
                      color: isRevoked
                          ? colors.border
                          : colors.success.withValues(alpha: 0.55),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.chat_outlined, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          host != null && host!.phone.trim().isNotEmpty
                              ? l10n.sendViaWhatsAppToHostBtn(host!.name)
                              : l10n.sendPassToRecipientWhatsAppBtn,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PassActionButton(
                      onPressed: isBusy ? null : onEditQuota,
                      icon: Icons.groups_outlined,
                      label: l10n.editQuotaTitle,
                    ),
                    _PassActionButton(
                      onPressed: isBusy ? null : onEditValidity,
                      icon: Icons.date_range_outlined,
                      label: l10n.editValidityTitle,
                    ),
                    if (pass.cardSentAt == null)
                      _PassActionButton(
                        onPressed: isBusy ? null : onMarkSent,
                        icon: Icons.mark_chat_read_outlined,
                        label: l10n.markAsSentBtn,
                      ),
                    _PassActionButton(
                      onPressed: isRevoked || isBusy ? null : onRotate,
                      icon: Icons.refresh_rounded,
                      label: l10n.rotatePassBtn,
                    ),
                    if (!isRevoked)
                      _PassActionButton(
                        onPressed: isBusy ? null : onRevoke,
                        icon: Icons.block_rounded,
                        label: l10n.revokePassBtn,
                        color: colors.danger,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HostContactCard extends StatelessWidget {
  final LocalEventHost host;
  final VoidCallback? onWhatsApp;

  const _HostContactCard({required this.host, this.onWhatsApp});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    return ElevatedFieldCard(
      backgroundColor: colors.surface,
      borderRadius: 14,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: colors.accent.withValues(alpha: 0.14),
            child: Icon(Icons.person_outline_rounded, color: colors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  host.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                if (host.phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    host.phone,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                if (host.notes.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    host.notes,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (host.phone.isNotEmpty)
            RoleGate(
              requireOwner: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.callAction,
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(),
                    icon: Icon(Icons.call_outlined, color: colors.accent),
                    onPressed: () =>
                        ExternalLauncher.openPhone(host.phone, context: context),
                  ),
                  IconButton(
                    tooltip: l10n.whatsAppAction,
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(),
                    icon: Icon(Icons.chat_outlined, color: colors.success),
                    onPressed: onWhatsApp ??
                        () => ExternalLauncher.openWhatsAppChat(
                              host.phone,
                              '',
                              context: context,
                            ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PassActionButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final Color? color;

  const _PassActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: color == null
          ? null
          : OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color!.withValues(alpha: 0.5)),
            ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
