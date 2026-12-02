import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../invitations/data/invitations_repository.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/models/guest_model.dart';
import '../providers/guests_provider.dart';
import 'table_picker_sheet.dart';

class GuestDetailsSheet extends StatefulWidget {
  final GuestItemModel guest;
  final GuestsProvider provider;
  final bool isOwner;

  const GuestDetailsSheet({
    super.key,
    required this.guest,
    required this.provider,
    this.isOwner = true,
  });

  static Future<void> show(
    BuildContext context, {
    required GuestItemModel guest,
    required GuestsProvider provider,
    bool isOwner = true,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          GuestDetailsSheet(guest: guest, provider: provider, isOwner: isOwner),
    );
  }

  @override
  State<GuestDetailsSheet> createState() => _GuestDetailsSheetState();
}

class _GuestDetailsSheetState extends State<GuestDetailsSheet> {
  late GuestItemModel _guest;
  late int _draftCompanions;
  bool _isSavingCompanions = false;
  bool _isDispatchingInvite = false;

  InvitationsRepository? _resolveInvRepo() {
    final repo = Provider.of<InvitationsRepository?>(context, listen: false);
    if (repo != null) return repo;
    final dio = Provider.of<DioClient?>(context, listen: false);
    final db = Provider.of<AppDatabase?>(context, listen: false);
    if (dio != null) return InvitationsRepository(dio, database: db);
    return null;
  }

  String _localizedWaStatus(AppLocalizations l10n, String raw) {
    switch (raw.toLowerCase()) {
      case 'queued':
        return l10n.waStatusQueued;
      case 'sent':
        return l10n.waStatusSent;
      case 'delivered':
        return l10n.waStatusDelivered;
      case 'read':
        return l10n.waStatusRead;
      case 'failed':
        return l10n.waStatusFailed;
      default:
        return l10n.waStatusNotSent;
    }
  }

  String _localizedRsvpSource(AppLocalizations l10n, String source) {
    switch (source.toLowerCase()) {
      case 'whatsapp':
        return l10n.rsvpSourceWhatsapp;
      case 'public_link':
        return l10n.rsvpSourcePublicLink;
      default:
        return l10n.rsvpSourceManual;
    }
  }

  Future<void> _resendInvitation() async {
    final l10n = AppLocalizations.of(context)!;
    final monitor = Provider.of<ConnectivityMonitor?>(context, listen: false);
    if (monitor != null) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.sendInvitations,
        monitorOverride: monitor,
      );
      if (!allowed || !mounted) return;
    }
    final repo = _resolveInvRepo();
    if (repo == null) return;
    final db = Provider.of<AppDatabase?>(context, listen: false);
    setState(() => _isDispatchingInvite = true);
    try {
      final res = await repo.resendGuestInvitation(
        eventId: _guest.eventId,
        eventGuestId: _guest.id,
        database: db,
      );
      if (!mounted) return;
      setState(() {
        _guest = GuestItemModel(
          id: _guest.id,
          eventId: _guest.eventId,
          tableId: _guest.tableId,
          tableNumber: _guest.tableNumber,
          name: _guest.name,
          phone: _guest.phone,
          allowedCompanions: _guest.allowedCompanions,
          confirmedCompanions: _guest.confirmedCompanions,
          rsvpStatus: _guest.rsvpStatus,
          whatsappStatus: 'queued',
          rsvpSentAt: _guest.rsvpSentAt,
          rsvpRespondedAt: _guest.rsvpRespondedAt,
          qrToken: _guest.qrToken,
          isConfirmed: _guest.isConfirmed,
          isCheckedIn: _guest.isCheckedIn,
          seatLocked: _guest.seatLocked,
          confirmedAt: _guest.confirmedAt,
          createdAt: _guest.createdAt,
        );
        _isDispatchingInvite = false;
      });
      AppToast.success(context, l10n.sendInvitationsQueuedSuccess(res.queuedCount));
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
        setState(() => _isDispatchingInvite = false);
      }
    }
  }

  Future<void> _simulateWebhookAction(String action) async {
    final repo = _resolveInvRepo();
    if (repo == null) return;
    final db = Provider.of<AppDatabase?>(context, listen: false);
    setState(() => _isDispatchingInvite = true);
    try {
      final res = await repo.simulateWebhook(
        eventId: _guest.eventId,
        eventGuestId: _guest.id,
        action: action,
        database: db,
      );
      if (!mounted) return;
      setState(() {
        _guest = GuestItemModel(
          id: _guest.id,
          eventId: _guest.eventId,
          tableId: _guest.tableId,
          tableNumber: _guest.tableNumber,
          name: _guest.name,
          phone: _guest.phone,
          allowedCompanions: _guest.allowedCompanions,
          confirmedCompanions: _guest.confirmedCompanions,
          rsvpStatus: res['rsvp_status']?.toString() ?? _guest.rsvpStatus,
          whatsappStatus:
              res['whatsapp_status']?.toString() ?? _guest.whatsappStatus,
          rsvpSentAt: _guest.rsvpSentAt,
          rsvpRespondedAt: DateTime.now(),
          qrToken: _guest.qrToken,
          isConfirmed:
              (res['rsvp_status']?.toString() ?? _guest.rsvpStatus) == 'confirmed',
          isCheckedIn: _guest.isCheckedIn,
          seatLocked: _guest.seatLocked,
          confirmedAt: _guest.confirmedAt,
          createdAt: _guest.createdAt,
        );
        _isDispatchingInvite = false;
      });
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
        setState(() => _isDispatchingInvite = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _guest = widget.guest;
    _draftCompanions = widget.guest.allowedCompanions;
  }

  Color _getStatusColor() {
    if (_guest.isAccepted) return const Color(0xFF10B981);
    if (_guest.isDeclined) return const Color(0xFFEF4444);
    return const Color(0xFF94A3B8);
  }

  Future<void> _call() async {
    await ExternalLauncher.openPhone(_guest.phone, context: context);
  }

  Future<void> _whatsApp() async {
    await ExternalLauncher.openWhatsAppChat(_guest.phone, '', context: context);
  }

  Future<void> _whatsAppCall() async {
    await ExternalLauncher.openWhatsAppCall(_guest.phone, context: context);
  }

  Future<void> _setRsvp() async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.setRsvpManually}: ${_guest.name}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF10B981),
                ),
                title: Text(l10n.filterAccepted),
                onTap: () => Navigator.of(ctx).pop('confirmed'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.cancel_rounded,
                  color: Color(0xFFEF4444),
                ),
                title: Text(l10n.filterDeclined),
                onTap: () => Navigator.of(ctx).pop('declined'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.help_outline_rounded,
                  color: Color(0xFF94A3B8),
                ),
                title: Text(l10n.filterNoReply),
                onTap: () => Navigator.of(ctx).pop('pending'),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null && mounted) {
      try {
        await widget.provider.updateGuestRsvp(_guest.id, selected);
        setState(() {
          _guest = _guest.copyWith(
            rsvpStatus: selected,
            isConfirmed: selected == 'confirmed',
          );
        });
        if (mounted) AppToast.success(context, 'RSVP updated');
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _changeTable() async {
    final l10n = AppLocalizations.of(context)!;
    final tableId = await TablePickerSheet.show(
      context,
      tables: widget.provider.tables,
      currentTableId: _guest.tableId,
      partySize: _guest.totalPartySize,
    );

    if (tableId != null && mounted) {
      try {
        final assignedId = tableId == -1 ? null : tableId;
        await widget.provider.updateGuest(_guest.id, {'table': assignedId});
        final updatedTable = assignedId != null
            ? widget.provider.tables
                  .where((t) => t.id == assignedId)
                  .firstOrNull
            : null;
        setState(() {
          _guest = _guest.copyWith(
            tableId: assignedId,
            tableNumber: updatedTable?.tableNumber,
          );
        });
        if (mounted) AppToast.success(context, l10n.tableAssignedSuccess);
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  void _adjustDraftCompanions(int delta) {
    if (_isSavingCompanions) return;
    final next = (_draftCompanions + delta).clamp(0, 20);
    if (next != _draftCompanions) {
      setState(() => _draftCompanions = next);
    }
  }

  Future<void> _saveCompanions() async {
    if (_draftCompanions == _guest.allowedCompanions || _isSavingCompanions) {
      return;
    }

    setState(() => _isSavingCompanions = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      await widget.provider.updateGuest(_guest.id, {
        'allowed_companions': _draftCompanions,
      });
      setState(() {
        _guest = _guest.copyWith(allowedCompanions: _draftCompanions);
        _isSavingCompanions = false;
      });
      if (mounted) AppToast.success(context, l10n.guestUpdatedSuccess);
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingCompanions = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _deleteGuest() async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await AppConfirmationDialog.show(
      context,
      title: l10n.deleteEventAction,
      message: l10n.deleteGuestConfirm(_guest.name),
      confirmLabel: l10n.deleteBtn,
      cancelLabel: l10n.cancelBtn,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirm == true && mounted) {
      try {
        await widget.provider.deleteGuest(_guest.id);
        if (mounted) {
          Navigator.of(context).pop();
          AppToast.success(context, 'Guest removed');
        }
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final border = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final statusColor = _getStatusColor();

    final dateFormat = DateFormat('MMM d, yyyy · h:mm a');

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Text(
                  l10n.guestDetailsTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  color: textSecondary,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Body Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Top Row
                  Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor.withValues(alpha: 0.12),
                          border: Border.all(color: statusColor, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _guest.initials,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _guest.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _guest.phone,
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // RSVP Status Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: statusColor),
                        ),
                        child: Text(
                          _guest.isAccepted
                              ? l10n.filterAccepted
                              : _guest.isDeclined
                              ? l10n.filterDeclined
                              : l10n.filterNoReply,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Action Buttons (Normal Call, WhatsApp Chat, WhatsApp Call)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: BorderSide(color: border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.call_rounded,
                            size: 18,
                            color: Color(0xFF8B6BF7),
                          ),
                          label: Text(
                            l10n.callGuestTooltip,
                            style: TextStyle(color: textPrimary, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: _call,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: BorderSide(color: border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.chat_bubble_rounded,
                            size: 18,
                            color: Color(0xFF25D366),
                          ),
                          label: Text(
                            l10n.whatsAppGuestTooltip,
                            style: TextStyle(color: textPrimary, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: _whatsApp,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            side: BorderSide(color: border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.phone_in_talk_rounded,
                            size: 18,
                            color: Color(0xFF25D366),
                          ),
                          label: Text(
                            l10n.whatsAppCallGuestTooltip,
                            style: TextStyle(color: textPrimary, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: _whatsAppCall,
                        ),
                      ),
                    ],
                  ),
                  if (widget.isOwner) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B6BF7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.how_to_reg_rounded, size: 18),
                        label: Text(l10n.filterAccepted),
                        onPressed: _setRsvp,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_resolveInvRepo() != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceRaised,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${l10n.whatsappDeliveryStatsTitle}: ${_localizedWaStatus(l10n, _guest.whatsappStatus)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: context.colors.border,
                                    ),
                                  ),
                                  child: Text(
                                    '${l10n.rsvpSourceLabel}: ${_localizedRsvpSource(l10n, _guest.rsvpSource)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _isDispatchingInvite
                                      ? null
                                      : _resendInvitation,
                                  icon: const Icon(Icons.send_rounded, size: 16),
                                  label: Text(l10n.resendInvitationBtn),
                                ),
                                OutlinedButton(
                                  onPressed: _isDispatchingInvite
                                      ? null
                                      : () => _simulateWebhookAction('confirm'),
                                  child: Text(l10n.simulateAcceptBtn),
                                ),
                                OutlinedButton(
                                  onPressed: _isDispatchingInvite
                                      ? null
                                      : () => _simulateWebhookAction('decline'),
                                  child: Text(l10n.simulateDeclineBtn),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 20),

                  // Table Assignment Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF242526)
                          : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.table_restaurant_rounded,
                          size: 22,
                          color: const Color(0xFF8B6BF7),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tableAssignedLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _guest.tableNumber ?? l10n.unassignedTable,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.isOwner)
                          TextButton(
                            onPressed: _changeTable,
                            child: Text(
                              l10n.changeTableBtn,
                              style: const TextStyle(
                                color: Color(0xFF8B6BF7),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Allowed Companions Card
                  if (widget.isOwner)
                    Builder(
                      builder: (context) {
                        final hasUnsavedCompanions =
                            _draftCompanions != _guest.allowedCompanions;
                        final draftTotalParty = 1 + _draftCompanions;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF242526)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: hasUnsavedCompanions
                                  ? const Color(
                                      0xFF8B6BF7,
                                    ).withValues(alpha: 0.5)
                                  : border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: 22,
                                    color: Color(0xFF8B6BF7),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.companionsCountLabel,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '+$_draftCompanions (Total Party: $draftTotalParty)',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                    ),
                                    onPressed: _isSavingCompanions
                                        ? null
                                        : () => _adjustDraftCompanions(-1),
                                    color: textSecondary,
                                  ),
                                  Text(
                                    '$_draftCompanions',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.add_circle_outline_rounded,
                                    ),
                                    onPressed: _isSavingCompanions
                                        ? null
                                        : () => _adjustDraftCompanions(1),
                                    color: const Color(0xFF8B6BF7),
                                  ),
                                ],
                              ),
                              if (hasUnsavedCompanions) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF8B6BF7,
                                          ),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                        ),
                                        onPressed: _isSavingCompanions
                                            ? null
                                            : _saveCompanions,
                                        icon: _isSavingCompanions
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.check_rounded,
                                                size: 18,
                                              ),
                                        label: Text(
                                          l10n.saveChangesBtn,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (!_isSavingCompanions) ...[
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 20,
                                        ),
                                        tooltip: l10n.cancelBtn,
                                        onPressed: () => setState(
                                          () => _draftCompanions =
                                              _guest.allowedCompanions,
                                        ),
                                        color: textSecondary,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),

                  // Timeline (read-only)
                  Text(
                    l10n.timelineTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildTimelineItem(
                    icon: Icons.person_add_rounded,
                    title: l10n.addedAtLabel,
                    time: dateFormat.format(_guest.createdAt),
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                  ),
                  if (_guest.whatsappStatus != 'not_sent' ||
                      _guest.whatsappSentAt != null) ...[
                    _buildTimelineDivider(border),
                    _buildTimelineItem(
                      icon: Icons.send_rounded,
                      title: l10n.invitedAtLabel,
                      time: _guest.whatsappSentAt != null
                          ? dateFormat.format(_guest.whatsappSentAt!)
                          : _localizedWaStatus(l10n, _guest.whatsappStatus),
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                  if (_guest.whatsappDeliveredAt != null) ...[
                    _buildTimelineDivider(border),
                    _buildTimelineItem(
                      icon: Icons.done_all_rounded,
                      title: l10n.deliveredAtLabel,
                      time: dateFormat.format(_guest.whatsappDeliveredAt!),
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                  if (_guest.whatsappReadAt != null) ...[
                    _buildTimelineDivider(border),
                    _buildTimelineItem(
                      icon: Icons.visibility_rounded,
                      title: l10n.readAtLabel,
                      time: dateFormat.format(_guest.whatsappReadAt!),
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                  if (_guest.whatsappStatus == 'failed' ||
                      _guest.whatsappFailedAt != null) ...[
                    _buildTimelineDivider(border),
                    _buildTimelineItem(
                      icon: Icons.error_outline_rounded,
                      title: _guest.whatsappError.isNotEmpty
                          ? '${l10n.failedAtLabel} (${_guest.whatsappError})'
                          : l10n.failedAtLabel,
                      time: _guest.whatsappFailedAt != null
                          ? dateFormat.format(_guest.whatsappFailedAt!)
                          : l10n.waStatusFailed,
                      textPrimary: const Color(0xFFEF4444),
                      textSecondary: textSecondary,
                    ),
                  ],
                  if (_guest.rsvpRespondedAt != null) ...[
                    _buildTimelineDivider(border),
                    _buildTimelineItem(
                      icon: Icons.how_to_reg_rounded,
                      title:
                          '${l10n.repliedAtLabel} (${_localizedRsvpSource(l10n, _guest.rsvpSource)})',
                      time: dateFormat.format(_guest.rsvpRespondedAt!),
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                  if (_guest.isCheckedIn) ...[
                    _buildTimelineDivider(border),
                    _buildTimelineItem(
                      icon: Icons.check_circle_rounded,
                      title: l10n.checkedInAtLabel,
                      time: _guest.confirmedAt != null
                          ? dateFormat.format(_guest.confirmedAt!)
                          : 'Checked in',
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Delete Guest Button
                  if (widget.isOwner)
                    Center(
                      child: TextButton.icon(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFEF4444),
                        ),
                        label: Text(
                          l10n.deleteBtn,
                          style: const TextStyle(
                            color: Color(0xFFEF4444),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: _deleteGuest,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required IconData icon,
    required String title,
    required String time,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF8B6BF7).withValues(alpha: 0.12),
          ),
          child: Icon(icon, size: 14, color: const Color(0xFF8B6BF7)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
        ),
        Text(time, style: TextStyle(fontSize: 12, color: textSecondary)),
      ],
    );
  }

  Widget _buildTimelineDivider(Color border) {
    return Container(
      margin: const EdgeInsets.only(left: 13, top: 4, bottom: 4),
      width: 2,
      height: 12,
      color: border,
    );
  }
}
