import 'dart:async';
import 'dart:typed_data';

import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/share_service.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../data/invitations_repository.dart';
import 'send_invitations_sheet.dart';

/// Local-first MARASAM Invitations Center tab for `personal_invites` events.
/// Derives all delivery & RSVP counters and guest lists directly from Drift
/// (`EventGuestsTable`), lazily loads campaign controls, polls `syncDelta`
/// every 15s only while a campaign is `sending`, and executes bulk retry /
/// resend in single API calls.
class EventInvitationsTab extends StatefulWidget {
  final EventSummaryModel event;
  final List<LocalEventGuest> guests;
  final InvitationStatusCounters counters;
  final bool isOwner;

  const EventInvitationsTab({
    super.key,
    required this.event,
    required this.guests,
    required this.counters,
    this.isOwner = true,
  });

  @override
  State<EventInvitationsTab> createState() => _EventInvitationsTabState();
}

class _EventInvitationsTabState extends State<EventInvitationsTab> {
  String _selectedFilter = 'all';
  bool _loadingCampaigns = false;
  bool _actionBusy = false;
  List<InvitationCampaignModel> _campaigns = const [];
  Timer? _livePollTimer;

  InvitationsRepository? _resolveRepo() {
    final repo = Provider.of<InvitationsRepository?>(context, listen: false);
    if (repo != null) return repo;
    final dio = Provider.of<DioClient?>(context, listen: false);
    final db = Provider.of<AppDatabase?>(context, listen: false);
    if (dio != null) return InvitationsRepository(dio, database: db);
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  @override
  void didUpdateWidget(covariant EventInvitationsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event.id != widget.event.id) {
      _stopLivePolling();
      _loadCampaigns();
    }
  }

  @override
  void dispose() {
    _stopLivePolling();
    super.dispose();
  }

  Future<void> _loadCampaigns() async {
    final repo = _resolveRepo();
    if (repo == null) return;
    if (mounted) setState(() => _loadingCampaigns = true);
    try {
      final list = await repo.fetchCampaigns(widget.event.id);
      if (!mounted) return;
      setState(() {
        _campaigns = list;
        _loadingCampaigns = false;
      });
      _syncPollingState();
    } catch (_) {
      if (mounted) setState(() => _loadingCampaigns = false);
    }
  }

  void _syncPollingState() {
    final hasActiveSending = _campaigns.any((c) => c.isSending);
    if (hasActiveSending && _livePollTimer == null) {
      _livePollTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
        final sync = Provider.of<SyncService?>(context, listen: false);
        try {
          await sync?.syncDelta();
        } catch (_) {}
        await _loadCampaigns();
      });
    } else if (!hasActiveSending) {
      _stopLivePolling();
    }
  }

  void _stopLivePolling() {
    _livePollTimer?.cancel();
    _livePollTimer = null;
  }

  Future<bool> _ensureOnline() async {
    final monitor = Provider.of<ConnectivityMonitor?>(context, listen: false);
    if (monitor == null) return true;
    return ConnectivityGate.ensureActionAllowed(
      context,
      action: AppAction.sendInvitations,
      monitorOverride: monitor,
    );
  }

  Future<void> _retryFailedBulk() async {
    if (!await _ensureOnline() || !mounted) return;
    final repo = _resolveRepo();
    if (repo == null) return;
    final l10n = AppLocalizations.of(context)!;
    final db = Provider.of<AppDatabase?>(context, listen: false);

    setState(() => _actionBusy = true);
    try {
      final res = await repo.retryFailed(widget.event.id, database: db);
      if (mounted) {
        AppToast.success(
          context,
          l10n.sendInvitationsQueuedSuccess(res.queuedCount),
        );
      }
      await _loadCampaigns();
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _resendNoReplyBulk() async {
    if (!await _ensureOnline() || !mounted) return;
    final repo = _resolveRepo();
    if (repo == null) return;
    final l10n = AppLocalizations.of(context)!;
    final db = Provider.of<AppDatabase?>(context, listen: false);

    setState(() => _actionBusy = true);
    try {
      final res = await repo.resendNoReply(widget.event.id, database: db);
      if (mounted) {
        AppToast.success(
          context,
          l10n.sendInvitationsQueuedSuccess(res.queuedCount),
        );
      }
      await _loadCampaigns();
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _handleCampaignAction(
    InvitationCampaignModel campaign,
    String action,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    if (action == 'cancel') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AppConfirmationDialog(
          title: l10n.cancelCampaignBtn,
          message: l10n.cancelCampaignConfirmBody,
          confirmLabel: l10n.cancelCampaignBtn,
          isDestructive: true,
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    if (!await _ensureOnline() || !mounted) return;
    final repo = _resolveRepo();
    if (repo == null) return;
    final db = Provider.of<AppDatabase?>(context, listen: false);

    setState(() => _actionBusy = true);
    try {
      if (action == 'pause') {
        await repo.pauseCampaign(widget.event.id, campaign.id, database: db);
      } else if (action == 'resume') {
        await repo.resumeCampaign(widget.event.id, campaign.id, database: db);
      } else {
        await repo.cancelCampaign(widget.event.id, campaign.id, database: db);
      }
      await _loadCampaigns();
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _openGuestCardDialog(LocalEventGuest guest) async {
    final repo = _resolveRepo();
    if (repo == null) return;
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text(
          l10n.guestCardTitle(guest.name),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        content: FutureBuilder<Uint8List>(
          future: repo.fetchGuestCardBytes(widget.event.id, guest.id),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError || !snap.hasData) {
              return SizedBox(
                height: 120,
                child: Center(
                  child: Text(
                    ApiErrorParser.parse(snap.error ?? 'Failed to load card'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.danger, fontSize: 13),
                  ),
                ),
              );
            }
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(snap.data!, fit: BoxFit.contain),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.doneBtn),
          ),
        ],
      ),
    );
  }

  Future<void> _shareGuestManually(LocalEventGuest guest) async {
    final share = Provider.of<ShareService?>(context, listen: false);
    if (share == null) return;
    if (!await _ensureOnline() || !mounted) return;
    try {
      await share.shareGuestCard(
        context,
        eventId: widget.event.id,
        eventGuestId: guest.id,
        guestName: guest.name,
        eventTitle: widget.event.title,
        eventDate: widget.event.date,
        venueName: widget.event.effectiveVenueName,
        venueAddress: widget.event.effectiveVenueAddress,
        invitationConfig: widget.event.invitationConfig,
      );
    } catch (e) {
      if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
    }
  }

  List<LocalEventGuest> _filteredGuests() {
    return widget.guests.where((g) {
      final wa = g.whatsappStatus.toLowerCase();
      final rsvp = g.rsvpStatus.toLowerCase();
      return switch (_selectedFilter) {
        'queued' => wa == 'queued',
        'sent' => wa == 'sent',
        'delivered' => wa == 'delivered',
        'read' => wa == 'read',
        'failed' => wa == 'failed',
        'accepted' => rsvp == 'confirmed',
        'declined' => rsvp == 'declined',
        'no_reply' => rsvp == 'pending',
        _ => true,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final counters = widget.counters;
    final filtered = _filteredGuests();
    final latestCampaign = _campaigns.isNotEmpty ? _campaigns.first : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Local-first delivery & RSVP counter strips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _CounterTile(
                label: l10n.waStatusQueued,
                count: counters.queued,
                color: colors.accent,
              ),
              _CounterTile(
                label: l10n.waStatusSent,
                count: counters.sent,
                color: colors.info,
              ),
              _CounterTile(
                label: l10n.waStatusDelivered,
                count: counters.delivered,
                color: colors.success,
              ),
              _CounterTile(
                label: l10n.waStatusRead,
                count: counters.read,
                color: colors.success,
              ),
              _CounterTile(
                label: l10n.waStatusFailed,
                count: counters.failed,
                color: colors.danger,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _CounterTile(
                label: l10n.rsvpAcceptedLabel,
                count: counters.accepted,
                color: colors.success,
              ),
              _CounterTile(
                label: l10n.rsvpDeclinedLabel,
                count: counters.declined,
                color: colors.danger,
              ),
              _CounterTile(
                label: l10n.rsvpNoReplyLabel,
                count: counters.noReply,
                color: colors.warning,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Lazy Campaign Status Banner
        if (_loadingCampaigns && latestCampaign == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(minHeight: 2),
          )
        else if (latestCampaign != null) ...[
          _CampaignControlCard(
            campaign: latestCampaign,
            busy: _actionBusy,
            isOwner: widget.isOwner,
            onPause: () => _handleCampaignAction(latestCampaign, 'pause'),
            onResume: () => _handleCampaignAction(latestCampaign, 'resume'),
            onCancel: () => _handleCampaignAction(latestCampaign, 'cancel'),
          ),
          const SizedBox(height: 12),
        ],

        // 3. Action bar: Prepare & Send + 1-request Bulk Retry Failed + Bulk Resend No Reply
        if (widget.isOwner)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: _actionBusy
                    ? null
                    : () async {
                        await SendInvitationsSheet.show(
                          context,
                          eventId: widget.event.id,
                        );
                        await _loadCampaigns();
                      },
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text(l10n.launchCampaignBtn),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (counters.failed > 0)
                OutlinedButton.icon(
                  onPressed: _actionBusy ? null : _retryFailedBulk,
                  icon: Icon(
                    Icons.refresh_rounded,
                    size: 16,
                    color: colors.danger,
                  ),
                  label: Text(
                    l10n.retryFailedBulkBtn(counters.failed),
                    style: TextStyle(color: colors.danger, fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              if (counters.noReply > 0)
                OutlinedButton.icon(
                  onPressed: _actionBusy ? null : _resendNoReplyBulk,
                  icon: Icon(
                    Icons.mark_chat_unread_outlined,
                    size: 16,
                    color: colors.warning,
                  ),
                  label: Text(
                    l10n.resendNoReplyBulkBtn(counters.noReply),
                    style: TextStyle(color: colors.textPrimary, fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colors.warning),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 12),

        // 4. Filter chips (horizontal scroll, zero overflow at 320px/200%)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppFilterChip(
                label: '${l10n.sendFilterAll} (${counters.total})',
                isSelected: _selectedFilter == 'all',
                onTap: () => setState(() => _selectedFilter = 'all'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.waStatusQueued} (${counters.queued})',
                isSelected: _selectedFilter == 'queued',
                onTap: () => setState(() => _selectedFilter = 'queued'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.waStatusSent} (${counters.sent})',
                isSelected: _selectedFilter == 'sent',
                onTap: () => setState(() => _selectedFilter = 'sent'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.waStatusDelivered} (${counters.delivered})',
                isSelected: _selectedFilter == 'delivered',
                onTap: () => setState(() => _selectedFilter = 'delivered'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.waStatusRead} (${counters.read})',
                isSelected: _selectedFilter == 'read',
                onTap: () => setState(() => _selectedFilter = 'read'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.waStatusFailed} (${counters.failed})',
                isSelected: _selectedFilter == 'failed',
                onTap: () => setState(() => _selectedFilter = 'failed'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.rsvpAcceptedLabel} (${counters.accepted})',
                isSelected: _selectedFilter == 'accepted',
                onTap: () => setState(() => _selectedFilter = 'accepted'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.rsvpDeclinedLabel} (${counters.declined})',
                isSelected: _selectedFilter == 'declined',
                onTap: () => setState(() => _selectedFilter = 'declined'),
              ),
              const SizedBox(width: 6),
              AppFilterChip(
                label: '${l10n.rsvpNoReplyLabel} (${counters.noReply})',
                isSelected: _selectedFilter == 'no_reply',
                onTap: () => setState(() => _selectedFilter = 'no_reply'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 5. Filtered guest list
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                l10n.invitationsCenterEmpty,
                style: TextStyle(color: colors.textSecondary, fontSize: 13),
              ),
            ),
          )
        else
          ...filtered.map(
            (g) => _GuestInvitationTile(
              guest: g,
              onViewCard: () => _openGuestCardDialog(g),
              onShareManually: () => _shareGuestManually(g),
            ),
          ),
      ],
    );
  }
}

class _CounterTile extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _CounterTile({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsetsDirectional.only(end: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampaignControlCard extends StatelessWidget {
  final InvitationCampaignModel campaign;
  final bool busy;
  final bool isOwner;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;

  const _CampaignControlCard({
    required this.campaign,
    required this.busy,
    required this.isOwner,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    final statusLabel = switch (campaign.status) {
      'sending' => l10n.campaignStatusSending,
      'paused' => l10n.campaignStatusPaused,
      'scheduled' => l10n.campaignStatusScheduled,
      'draft' => l10n.campaignStatusDraft,
      'completed' => l10n.campaignStatusCompleted,
      'cancelled' => l10n.campaignStatusCancelled,
      'failed' => l10n.campaignStatusFailed,
      _ => campaign.status,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.campaign_rounded, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  campaign.name.isNotEmpty
                      ? campaign.name
                      : l10n.activeCampaignLabel,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${campaign.sentCount + campaign.failedCount}/${campaign.totalTargets} • ${l10n.waStatusFailed}: ${campaign.failedCount}',
            style: TextStyle(fontSize: 12, color: colors.textSecondary),
          ),
          if (isOwner && (campaign.isActive || campaign.isDraft)) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (campaign.isSending)
                  OutlinedButton.icon(
                    onPressed: busy ? null : onPause,
                    icon: const Icon(Icons.pause_rounded, size: 16),
                    label: Text(l10n.pauseCampaignBtn),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: busy ? null : onResume,
                    icon: const Icon(Icons.play_arrow_rounded, size: 16),
                    label: Text(l10n.resumeCampaignBtn),
                  ),
                OutlinedButton.icon(
                  onPressed: busy ? null : onCancel,
                  icon: Icon(
                    Icons.cancel_outlined,
                    size: 16,
                    color: colors.danger,
                  ),
                  label: Text(
                    l10n.cancelCampaignBtn,
                    style: TextStyle(color: colors.danger),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestInvitationTile extends StatelessWidget {
  final LocalEventGuest guest;
  final VoidCallback onViewCard;
  final VoidCallback onShareManually;

  const _GuestInvitationTile({
    required this.guest,
    required this.onViewCard,
    required this.onShareManually,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final wa = guest.whatsappStatus.toLowerCase();
    final rsvp = guest.rsvpStatus.toLowerCase();
    final isFailed = wa == 'failed';

    final waLabel = switch (wa) {
      'queued' => l10n.waStatusQueued,
      'sent' => l10n.waStatusSent,
      'delivered' => l10n.waStatusDelivered,
      'read' => l10n.waStatusRead,
      'failed' => l10n.waStatusFailed,
      _ => l10n.waStatusNotSent,
    };

    final waColor = switch (wa) {
      'read' || 'delivered' => colors.success,
      'sent' || 'queued' => colors.info,
      'failed' => colors.danger,
      _ => colors.textSecondary,
    };

    final rsvpLabel = switch (rsvp) {
      'confirmed' => l10n.rsvpAcceptedLabel,
      'declined' => l10n.rsvpDeclinedLabel,
      _ => l10n.rsvpNoReplyLabel,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFailed ? colors.danger.withValues(alpha: 0.45) : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            guest.name,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: colors.textPrimary,
            ),
          ),
          if (guest.tableNumber != null && guest.tableNumber!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              l10n.tableBadgeLabel(guest.tableNumber!),
              style: TextStyle(
                fontSize: 12,
                color: colors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: waColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  waLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: waColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  rsvpLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (isFailed && guest.whatsappError.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              guest.whatsappError,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: colors.danger),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              TextButton.icon(
                onPressed: onViewCard,
                icon: const Icon(Icons.badge_outlined, size: 16),
                label: Text(l10n.viewGuestCardBtn),
              ),
              if (isFailed || wa == 'not_sent')
                TextButton.icon(
                  onPressed: onShareManually,
                  icon: Icon(
                    Icons.share_rounded,
                    size: 16,
                    color: isFailed ? colors.danger : colors.accent,
                  ),
                  label: Text(
                    l10n.shareManuallyBtn,
                    style: TextStyle(
                      color: isFailed ? colors.danger : colors.accent,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
