import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_confirmation_dialog.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/presentation/wizard/widgets/duration_picker_chips.dart';
import 'package:events/src/features/events/presentation/wizard/widgets/venue_conflict_banner.dart';
import 'package:events/src/features/events/wizard/domain/venue_conflict_engine.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:events/src/features/venues/presentation/screens/venue_form_screen.dart';
import 'package:events/src/features/venues/presentation/screens/venue_picker_screen.dart';

class Step1DetailsView extends StatefulWidget {
  final VoidCallback onSaveDraftAndExit;

  const Step1DetailsView({super.key, required this.onSaveDraftAndExit});

  @override
  State<Step1DetailsView> createState() => _Step1DetailsViewState();
}

class _Step1DetailsViewState extends State<Step1DetailsView> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;

  DateTime? _startDate;
  TimeOfDay? _startTime;
  Duration _selectedDuration = const Duration(hours: 4);
  bool _isCustomDuration = false;

  VenueModel? _selectedVenue;
  bool _isCheckingConflict = false;
  int? _lastAutoCheckedVenueId;
  Map<String, dynamic>? _conflictingEvent;
  List<Map<String, dynamic>> _nextAvailableSlots = [];
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    final prov = context.read<EventWizardProvider>();
    final payload = prov.payload;

    _titleCtrl = TextEditingController(text: payload.title);
    _descCtrl = TextEditingController(text: payload.description);

    if (payload.date != null) {
      _startDate = payload.date;
      _startTime = TimeOfDay.fromDateTime(payload.date!);
      if (payload.endsAt != null) {
        final diff = payload.endsAt!.difference(payload.date!);
        if (diff.inMinutes > 0) {
          _selectedDuration = diff;
          _isCustomDuration =
              !DurationPickerChips.presetHours.contains(diff.inHours) ||
              diff.inMinutes % 60 != 0;
        }
      }
    } else {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _startDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
      _startTime = const TimeOfDay(hour: 18, minute: 0);
    }

    if (payload.venueId != null) {
      final venuesProv = context.read<VenuesProvider>();
      final match = venuesProv.allVenues
          .where((v) => v.id == payload.venueId)
          .firstOrNull;
      if (match != null) {
        _selectedVenue = match;
      } else if (payload.venueName.isNotEmpty) {
        _selectedVenue = VenueModel(
          id: payload.venueId!,
          name: payload.venueName,
          address: payload.venueAddress,
          city: '',
          isActive: true,
        );
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkVenueAvailability();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  DateTime? get _computedStart {
    if (_startDate == null || _startTime == null) return null;
    return DateTime(
      _startDate!.year,
      _startDate!.month,
      _startDate!.day,
      _startTime!.hour,
      _startTime!.minute,
    );
  }

  DateTime? get _computedEnd {
    final start = _computedStart;
    if (start == null) return null;
    return start.add(_selectedDuration);
  }

  void _onScheduleOrVenueChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _checkVenueAvailability();
    });
  }

  Future<void> _checkVenueAvailability() async {
    final start = _computedStart;
    final end = _computedEnd;
    final venue = _selectedVenue;
    if (start == null || end == null || venue == null) {
      if (mounted && _conflictingEvent != null) {
        setState(() {
          _conflictingEvent = null;
          _nextAvailableSlots = [];
        });
      }
      return;
    }

    setState(() => _isCheckingConflict = true);

    try {
      final db = context.read<AppDatabase>();
      final allEvents = await db.getEvents();

      if (!mounted) return;

      final conflicts = VenueConflictEngine.findConflicts(
        venueId: venue.id,
        start: start,
        end: end,
        events: allEvents,
      );

      if (conflicts.isNotEmpty) {
        final firstConflict = conflicts.first;
        final nextSlots = VenueConflictEngine.findNextAvailableSlots(
          venueId: venue.id,
          duration: _selectedDuration,
          preferredStart: start,
          events: allEvents,
        );

        setState(() {
          _isCheckingConflict = false;
          _conflictingEvent = {
            'id': firstConflict.id,
            'title': firstConflict.title,
            'date': firstConflict.date.toIso8601String(),
            'ends_at': firstConflict.endsAt?.toIso8601String(),
          };
          _nextAvailableSlots = nextSlots
              .map(
                (s) => {
                  'starts_at': s.startsAt.toIso8601String(),
                  'ends_at': s.endsAt.toIso8601String(),
                },
              )
              .toList();
        });
      } else {
        setState(() {
          _isCheckingConflict = false;
          _conflictingEvent = null;
          _nextAvailableSlots = [];
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isCheckingConflict = false);
      }
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = picked);
      _onScheduleOrVenueChanged();
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null && mounted) {
      setState(() => _startTime = picked);
      _onScheduleOrVenueChanged();
    }
  }

  Future<void> _pickCustomDuration() async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final ctrl = TextEditingController(
      text: (_selectedDuration.inMinutes / 60).toStringAsFixed(1),
    );

    final hours = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text(
          isRtl ? 'مدة مخصصة (بالساعات)' : 'Custom Duration (Hours)',
          style: TextStyle(color: context.colors.textPrimary),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: context.colors.textPrimary),
          decoration: InputDecoration(
            hintText: 'e.g., 2.5',
            hintStyle: TextStyle(color: context.colors.textSecondary),
            suffixText: isRtl ? 'ساعة' : 'hours',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isRtl ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = double.tryParse(ctrl.text.trim());
              if (parsed != null && parsed > 0 && parsed <= 24) {
                Navigator.of(ctx).pop(parsed);
              }
            },
            child: Text(isRtl ? 'تطبيق' : 'Apply'),
          ),
        ],
      ),
    );

    if (hours != null && mounted) {
      final totalMinutes = (hours * 60).round();
      setState(() {
        _selectedDuration = Duration(minutes: totalMinutes);
        _isCustomDuration = true;
      });
      _onScheduleOrVenueChanged();
    }
  }

  Future<void> _openVenuePicker() async {
    final result = await VenuePickerScreen.push(
      context,
      initialVenueId: _selectedVenue?.id,
    );
    if (result != null && mounted) {
      setState(() => _selectedVenue = result);
      _onScheduleOrVenueChanged();
    }
  }

  Future<void> _openCreateVenue() async {
    final created = await Navigator.of(context).push<VenueModel>(
      MaterialPageRoute(builder: (_) => const VenueFormScreen()),
    );
    if (created != null && mounted) {
      setState(() => _selectedVenue = created);
      _onScheduleOrVenueChanged();
    }
  }

  void _syncToProvider() {
    final prov = context.read<EventWizardProvider>();
    prov.updateDetails(
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      venueId: _selectedVenue?.id,
      venueName: _selectedVenue?.name ?? '',
      venueAddress: _selectedVenue?.address ?? '',
      date: _computedStart,
      endsAt: _computedEnd,
    );
  }

  Future<void> _handleContinue() async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedVenue == null) {
      AppToast.warning(
        context,
        isRtl ? 'يرجى اختيار القاعة أولاً' : 'Please select a venue first',
      );
      return;
    }

    if (_conflictingEvent != null) {
      AppToast.warning(
        context,
        isRtl
            ? 'يرجى حل تعارض حجز القاعة قبل المتابعة'
            : 'Please resolve venue conflict before continuing',
      );
      return;
    }

    _syncToProvider();
    context.read<EventWizardProvider>().nextStep();
  }

  Future<void> _handleSaveDraftAndExit() async {
    _syncToProvider();
    await context.read<EventWizardProvider>().saveDraftNow();
    widget.onSaveDraftAndExit();
  }

  Future<void> _selectAccessMode(String targetMode) async {
    final prov = context.read<EventWizardProvider>();
    if (prov.payload.accessMode == targetMode) return;
    if (targetMode == 'event_pass' && prov.payload.guests.isNotEmpty) {
      final l10n = AppLocalizations.of(context)!;
      final confirmed = await AppConfirmationDialog.show(
        context,
        title: l10n.switchModeWithGuestsTitle,
        message: l10n.switchModeWithGuestsBody,
        confirmLabel: l10n.switchModeConfirmBtn,
      );
      if (confirmed != true || !mounted) return;
    }
    prov.setAccessMode(targetMode);
  }

  Widget _buildAccessModeSelector(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final currentMode = context.watch<EventWizardProvider>().payload.accessMode;

    Widget modeCard({
      required String modeKey,
      required IconData icon,
      required String title,
      required String subtitle,
      required String bestFor,
    }) {
      final selected = currentMode == modeKey;
      return InkWell(
        onTap: () => _selectAccessMode(modeKey),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? colors.accentContainer : colors.surfaceRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.accent : colors.border,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: selected ? colors.accent : colors.surfaceSunken,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: selected ? colors.textOnAccent : colors.textSecondary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.tips_and_updates_outlined,
                            size: 13,
                            color: selected ? colors.accent : colors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            bestFor,
                            style: TextStyle(
                              color: selected ? colors.accent : colors.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? colors.accent : colors.textSecondary,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.accessModeSectionTitle,
          style: AppTypography.labelMd.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        modeCard(
          modeKey: 'event_pass',
          icon: Icons.qr_code_2_rounded,
          title: l10n.accessModePassName,
          subtitle: l10n.accessModePassSubtitle,
          bestFor: l10n.accessModePassBestFor,
        ),
        const SizedBox(height: 8),
        modeCard(
          modeKey: 'personal_invites',
          icon: Icons.mark_chat_read_outlined,
          title: l10n.accessModeInvitesName,
          subtitle: l10n.accessModeInvitesSubtitle,
          bestFor: l10n.accessModeInvitesBestFor,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final venuesProv = context.watch<VenuesProvider>();
    final venues = venuesProv.allVenues;
    final wizardProv = context.watch<EventWizardProvider>();

    final preselectedVenueId = wizardProv.payload.venueId;
    if (_selectedVenue == null &&
        preselectedVenueId != null &&
        wizardProv.isVenuePreselectedFromHistory) {
      final matches = venues.where((v) => v.id == preselectedVenueId);
      _selectedVenue = matches.isNotEmpty
          ? matches.first
          : VenueModel(
              id: preselectedVenueId,
              name: wizardProv.payload.venueName,
              address: wizardProv.payload.venueAddress,
              city: '',
            );
      if (_lastAutoCheckedVenueId != preselectedVenueId) {
        _lastAutoCheckedVenueId = preselectedVenueId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedVenue?.id == preselectedVenueId) {
            _checkVenueAvailability();
          }
        });
      }
    }

    if (_selectedVenue != null && venues.isNotEmpty) {
      final match = venues.where((v) => v.id == _selectedVenue!.id);
      if (match.isNotEmpty) {
        _selectedVenue = match.first;
      }
    }

    final startFormatted = _startDate != null
        ? '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}'
        : (isRtl ? 'اختر التاريخ' : 'Select date');
    final timeFormatted = _startTime != null
        ? '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}'
        : (isRtl ? 'اختر الوقت' : 'Select time');

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isRtl ? 'عنوان الحدث *' : 'Event Title *',
            style: AppTypography.labelMd.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _titleCtrl,
            style: TextStyle(color: colors.textPrimary),
            decoration: InputDecoration(
              hintText: isRtl
                  ? 'مثال: حفل الاستقبال السنوي 2026'
                  : 'e.g., Annual Tech Gala 2026',
              hintStyle: TextStyle(color: colors.textSecondary),
              filled: true,
              fillColor: colors.surfaceRaised,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.accent, width: 2),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return isRtl
                    ? 'يرجى إدخال عنوان الحدث'
                    : 'Please enter an event title';
              }
              return null;
            },
            onChanged: (text) => _syncToProvider(),
          ),
          const SizedBox(height: 18),
          _buildAccessModeSelector(context),
          const SizedBox(height: 18),

          LayoutBuilder(
            builder: (context, constraints) {
              final stackFields =
                  constraints.maxWidth < 340 ||
                  MediaQuery.textScalerOf(context).scale(14) > 22;

              Widget buildStartDateField() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRtl ? 'تاريخ البدء *' : 'Start Date *',
                        style: AppTypography.labelMd.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickStartDate,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceRaised,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  startFormatted,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _startDate != null
                                        ? colors.textPrimary
                                        : colors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );

              Widget buildStartTimeField() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRtl ? 'وقت البدء *' : 'Start Time *',
                        style: AppTypography.labelMd.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickStartTime,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceRaised,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 18,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  timeFormatted,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _startTime != null
                                        ? colors.textPrimary
                                        : colors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );

              if (stackFields) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    buildStartDateField(),
                    const SizedBox(height: 12),
                    buildStartTimeField(),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: buildStartDateField()),
                  const SizedBox(width: 12),
                  Expanded(child: buildStartTimeField()),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          DurationPickerChips(
            selectedDuration: _selectedDuration,
            startDate: _startDate,
            startTime: _startTime,
            isCustom: _isCustomDuration,
            onDurationChanged: (dur) {
              setState(() {
                _selectedDuration = dur;
                _isCustomDuration = false;
              });
              _onScheduleOrVenueChanged();
            },
            onCustomDurationPressed: _pickCustomDuration,
          ),
          const SizedBox(height: 18),

          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      isRtl ? 'القاعة / المكان' : 'Venue / Hall',
                      style: AppTypography.labelMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_isCheckingConflict) ...[
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ],
              ),
              TextButton.icon(
                onPressed: _openCreateVenue,
                icon: const Icon(Icons.add, size: 16),
                label: Text(isRtl ? 'قاعة جديدة' : 'New Venue'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: colors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_selectedVenue == null)
            InkWell(
              onTap: _openVenuePicker,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.map_outlined,
                        color: colors.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRtl
                                ? 'اختر القاعة من الخريطة أو القائمة'
                                : 'Select venue from map or list',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isRtl
                                ? 'استعراض مواقع وسعات القاعات المتوفرة'
                                : 'Browse available venues and capacities',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isRtl
                          ? Icons.arrow_back_ios_new_rounded
                          : Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.accent.withValues(alpha: 0.8),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: colors.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (wizardProv.isVenuePreselectedFromHistory)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.history_rounded,
                                      size: 13,
                                      color: colors.accent,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        l10n.wizardVenueDefaultPreviousBadge,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: colors.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Text(
                              _selectedVenue!.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_selectedVenue!.city.isNotEmpty ? '${_selectedVenue!.city} • ' : ''}${_selectedVenue!.address.isNotEmpty ? _selectedVenue!.address : (isRtl ? "بدون عنوان محدد" : "No address specified")}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                            ),
                            if (_selectedVenue!.capacity != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                isRtl
                                    ? 'السعة: ${_selectedVenue!.capacity} شخص'
                                    : 'Capacity: ${_selectedVenue!.capacity} guests',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: colors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16, thickness: 0.5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _selectedVenue = null;
                            _lastAutoCheckedVenueId = null;
                          });
                          context.read<EventWizardProvider>().updateDetails(
                            clearVenueId: true,
                          );
                          _onScheduleOrVenueChanged();
                        },
                        icon: const Icon(Icons.close, size: 15),
                        label: Text(isRtl ? 'إلغاء التحديد' : 'Clear'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: colors.danger,
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _openVenuePicker,
                        icon: const Icon(Icons.map_outlined, size: 15),
                        label: Text(
                          isRtl ? 'تغيير من الخريطة' : 'Change on Map',
                        ),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: colors.accent,
                          side: BorderSide(color: colors.accent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          if (_conflictingEvent != null && _selectedVenue != null)
            VenueConflictBanner(
              venueName: _selectedVenue!.name,
              conflictingEvent: _conflictingEvent,
              nextAvailableSlots: _nextAvailableSlots,
              onSelectSlot: (slotStart) {
                setState(() {
                  _startDate = slotStart;
                  _startTime = TimeOfDay.fromDateTime(slotStart);
                });
                _onScheduleOrVenueChanged();
              },
              onSwitchVenue: () {
                setState(() {
                  _selectedVenue = null;
                  _lastAutoCheckedVenueId = null;
                });
                context.read<EventWizardProvider>().updateDetails(
                  clearVenueId: true,
                );
                _onScheduleOrVenueChanged();
              },
            ),

          const SizedBox(height: 24),

          AppButton(
            label: isRtl ? 'المتابعة إلى الفريق' : 'Continue to Team',
            onPressed: _handleContinue,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _handleSaveDraftAndExit,
              child: Text(
                isRtl ? 'حفظ كمسودة وخروج' : 'Save draft & exit',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
