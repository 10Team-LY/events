import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_keyboard_aware_sheet.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/invitations_repository.dart';

class SendInvitationsSheet extends StatefulWidget {
  final int eventId;
  final List<int>? preselectedGuestIds;
  final String initialFilter;

  const SendInvitationsSheet({
    super.key,
    required this.eventId,
    this.preselectedGuestIds,
    this.initialFilter = 'unsent',
  });

  static Future<CampaignActionResult?> show(
    BuildContext context, {
    required int eventId,
    List<int>? preselectedGuestIds,
    String initialFilter = 'unsent',
  }) {
    final repo = Provider.of<InvitationsRepository?>(context, listen: false);
    final db = Provider.of<AppDatabase?>(context, listen: false);
    final dio = Provider.of<DioClient?>(context, listen: false);
    final monitor = Provider.of<ConnectivityMonitor?>(context, listen: false);

    return showModalBottomSheet<CampaignActionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MultiProvider(
        providers: [
          if (repo != null) Provider<InvitationsRepository>.value(value: repo),
          if (db != null) Provider<AppDatabase>.value(value: db),
          if (dio != null) Provider<DioClient>.value(value: dio),
          if (monitor != null)
            ChangeNotifierProvider<ConnectivityMonitor>.value(value: monitor),
        ],
        child: SendInvitationsSheet(
          eventId: eventId,
          preselectedGuestIds: preselectedGuestIds,
          initialFilter: initialFilter,
        ),
      ),
    );
  }

  @override
  State<SendInvitationsSheet> createState() => _SendInvitationsSheetState();
}

class _SendInvitationsSheetState extends State<SendInvitationsSheet> {
  late String _filter;
  String _campaignKind = 'initial';
  bool _loading = true;
  bool _submitting = false;
  bool _consentAccepted = false;
  MessagingReadinessResult? _readiness;
  String _samplePreviewText = '';
  String _sampleGuestName = '';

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
    _filter = widget.initialFilter;
    _loadReadinessAndSample();
  }

  Future<void> _loadReadinessAndSample() async {
    final repo = _resolveRepo();
    final db = Provider.of<AppDatabase?>(context, listen: false);

    String sampleName = '';
    if (db != null) {
      try {
        final guests = await db.getEventGuests(widget.eventId);
        if (guests.isNotEmpty) {
          sampleName = guests.first.name;
        }
      } catch (_) {}
    }

    if (repo == null) {
      if (mounted) {
        setState(() {
          _sampleGuestName = sampleName;
          _loading = false;
        });
      }
      return;
    }

    MessagingReadinessResult? readiness;
    String previewText = '';
    try {
      readiness = await repo.fetchMessagingReadiness(eventId: widget.eventId);
    } catch (_) {}

    try {
      final msgPreview = await repo.previewMessage(
        eventId: widget.eventId,
        sampleGuestName: sampleName.isNotEmpty ? sampleName : null,
      );
      previewText = msgPreview.text;
    } catch (_) {}

    if (mounted) {
      setState(() {
        _readiness = readiness;
        _sampleGuestName = sampleName;
        _samplePreviewText = previewText;
        _loading = false;
      });
    }
  }

  int _estimatedRecipientCount() {
    if (widget.preselectedGuestIds != null &&
        widget.preselectedGuestIds!.isNotEmpty) {
      return widget.preselectedGuestIds!.length;
    }
    final r = _readiness;
    if (r == null) return 0;
    return switch (_filter) {
      'unsent' => r.unsent,
      'no_reply' => r.noReply,
      'failed' => r.failed,
      'all' => r.validPhones,
      _ => r.unsent,
    };
  }

  String _formatDuration(int totalSeconds, bool isAr) {
    if (totalSeconds <= 0) return isAr ? 'أقل من دقيقة' : '< 1 min';
    if (totalSeconds < 60) {
      return isAr ? '$totalSeconds ث' : '${totalSeconds}s';
    }
    final mins = (totalSeconds / 60).ceil();
    return isAr ? '$mins د' : '${mins}m';
  }

  Future<void> _submitAction(String actionMode) async {
    final l10n = AppLocalizations.of(context)!;

    if (actionMode != 'draft' && !_consentAccepted) {
      AppToast.error(context, l10n.sendConsentRequiredError);
      return;
    }

    DateTime? scheduledAt;
    if (actionMode == 'schedule') {
      final now = DateTime.now();
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now,
        lastDate: now.add(const Duration(days: 365)),
      );
      if (pickedDate == null || !mounted) return;
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
      );
      if (pickedTime == null || !mounted) return;
      scheduledAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    }

    final monitor = Provider.of<ConnectivityMonitor?>(context, listen: false);
    if (monitor != null) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.sendInvitations,
        monitorOverride: monitor,
      );
      if (!allowed || !mounted) return;
    }

    final repo = _resolveRepo();
    if (repo == null) return;
    final db = Provider.of<AppDatabase?>(context, listen: false);

    setState(() => _submitting = true);
    try {
      final result = await repo.createOrLaunchCampaign(
        eventId: widget.eventId,
        actionMode: actionMode,
        filter: _campaignKind == 'reminder_day_before' ? 'confirmed' : _filter,
        campaignKind: _campaignKind,
        guestIds: widget.preselectedGuestIds,
        scheduledAt: scheduledAt,
        consentAccepted: _consentAccepted,
        database: db,
      );
      if (!mounted) return;

      if (actionMode == 'schedule') {
        AppToast.success(context, l10n.campaignScheduledSuccess);
      } else if (actionMode == 'draft') {
        AppToast.success(context, l10n.campaignDraftSavedSuccess);
      } else {
        AppToast.success(
          context,
          l10n.sendInvitationsQueuedSuccess(result.queuedCount),
        );
      }

      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(result);
      } else {
        setState(() => _submitting = false);
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final lang = Localizations.localeOf(context).languageCode;
    final isAr = lang == 'ar';
    final readiness = _readiness;
    final isPlaceholder = readiness?.isPlaceholder ?? true;
    final hasSelection =
        widget.preselectedGuestIds != null &&
        widget.preselectedGuestIds!.isNotEmpty;

    final pacingSecs = readiness?.pacingSecondsPerMessage ?? 1.5;
    final estimatedCount = _estimatedRecipientCount();
    final etaSeconds = (estimatedCount * pacingSecs).round();
    final estLiveCost =
        estimatedCount * (readiness?.unitCostUsd ?? 0.035);
    final estCostDisplay = isPlaceholder
        ? '\$0.00 (Sandbox)'
        : '\$${estLiveCost.toStringAsFixed(2)}';
    final canSend = !_submitting && _consentAccepted && (readiness?.ready ?? true);

    return AppKeyboardAwareSheet(
      title: l10n.sendInvitationsTitle,
      content: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.sendInvitationsSubtitle,
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
            const SizedBox(height: 12),
            if (isPlaceholder) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.science_outlined,
                      size: 18,
                      color: colors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.whatsappSandboxNotice,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (readiness != null) ...[
              Text(
                l10n.readinessChecklistTitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...readiness.checks.map(
                (chk) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        chk.ok
                            ? Icons.check_circle_rounded
                            : (chk.required
                                  ? Icons.error_outline_rounded
                                  : Icons.info_outline_rounded),
                        size: 18,
                        color: chk.ok
                            ? colors.success
                            : (chk.required ? colors.danger : colors.warning),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          chk.labelForLocale(lang),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_samplePreviewText.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.preview_outlined,
                          size: 16,
                          color: colors.accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _sampleGuestName.isNotEmpty
                                ? '${l10n.sampleGuestCardPreviewTitle} • $_sampleGuestName'
                                : l10n.sampleGuestCardPreviewTitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _samplePreviewText,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (!hasSelection) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppFilterChip(
                    label: l10n.campaignKindInitial,
                    isSelected: _campaignKind == 'initial',
                    onTap: () => setState(() {
                      _campaignKind = 'initial';
                      _filter = 'unsent';
                    }),
                  ),
                  AppFilterChip(
                    label: l10n.campaignKindNoReply,
                    isSelected: _campaignKind == 'reminder_no_reply',
                    onTap: () => setState(() {
                      _campaignKind = 'reminder_no_reply';
                      _filter = 'no_reply';
                    }),
                  ),
                  AppFilterChip(
                    label: l10n.campaignKindDayBefore,
                    isSelected: _campaignKind == 'reminder_day_before',
                    onTap: () => setState(() {
                      _campaignKind = 'reminder_day_before';
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_campaignKind == 'initial')
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppFilterChip(
                      label: readiness != null
                          ? '${l10n.sendFilterUnsent} (${readiness.unsent})'
                          : l10n.sendFilterUnsent,
                      isSelected: _filter == 'unsent',
                      onTap: () => setState(() => _filter = 'unsent'),
                    ),
                    AppFilterChip(
                      label: readiness != null
                          ? '${l10n.sendFilterNoReply} (${readiness.noReply})'
                          : l10n.sendFilterNoReply,
                      isSelected: _filter == 'no_reply',
                      onTap: () => setState(() => _filter = 'no_reply'),
                    ),
                    AppFilterChip(
                      label: readiness != null
                          ? '${l10n.sendFilterFailed} (${readiness.failed})'
                          : l10n.sendFilterFailed,
                      isSelected: _filter == 'failed',
                      onTap: () => setState(() => _filter = 'failed'),
                    ),
                    AppFilterChip(
                      label: l10n.sendFilterAll,
                      isSelected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                    ),
                  ],
                ),
            ] else
              Text(
                l10n.sendFilterSelected(widget.preselectedGuestIds!.length),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.accent,
                ),
              ),
            const SizedBox(height: 10),
            if (readiness != null && readiness.optedOut > 0) ...[
              Text(
                l10n.optedOutExcludedNote(readiness.optedOut),
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (readiness != null && readiness.inQuietHours) ...[
              Text(
                l10n.quietHoursNotice(
                  '${readiness.sendWindowStart}-${readiness.sendWindowEnd}',
                ),
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.warning,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (readiness != null && estimatedCount > readiness.remainingToday) ...[
              Text(
                l10n.dailyCapNotice(readiness.remainingToday, readiness.dailyCap),
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.warning,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              l10n.estimatedCompletionLabel(_formatDuration(etaSeconds, isAr)),
              style: TextStyle(
                fontSize: 12,
                color: colors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.estimatedCostLabel(estCostDisplay),
              style: TextStyle(
                fontSize: 11.5,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _consentAccepted,
                activeColor: colors.accent,
                title: Text(
                  l10n.sendConsentLabel,
                  style: TextStyle(fontSize: 12.5, color: colors.textPrimary),
                ),
                onChanged: (v) => setState(() => _consentAccepted = v ?? false),
              ),
            ),
          ],
        ),
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: l10n.sendNowBtn,
            icon: Icons.send_rounded,
            isLoading: _submitting,
            onPressed: canSend ? () => _submitAction('send_now') : null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: l10n.scheduleSendBtn,
                  icon: Icons.schedule_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: canSend ? () => _submitAction('schedule') : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton(
                  label: l10n.saveDraftCampaignBtn,
                  icon: Icons.bookmark_border_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: _submitting ? null : () => _submitAction('draft'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
