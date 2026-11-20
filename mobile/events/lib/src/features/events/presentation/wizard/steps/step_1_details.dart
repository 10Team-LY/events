import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/data/models/venue_model.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';
import 'package:events/src/features/venues/presentation/screens/venue_form_screen.dart';
import 'package:events/src/features/venues/presentation/screens/venue_picker_screen.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import '../widgets/duration_picker_chips.dart';
import '../widgets/venue_conflict_banner.dart';

class Step1DetailsView extends StatefulWidget {
  final EventSummaryModel? initialEvent;
  final int? initialVenueId;
  final DateTime? initialDate;
  final TimeOfDay? initialStartTime;
  final Duration? initialDuration;
  final bool fromCalendar;
  final ValueChanged<EventSummaryModel> onDraftSaved;
  final VoidCallback onContinue;
  final VoidCallback onSaveDraftAndExit;

  const Step1DetailsView({
    super.key,
    this.initialEvent,
    this.initialVenueId,
    this.initialDate,
    this.initialStartTime,
    this.initialDuration,
    this.fromCalendar = false,
    required this.onDraftSaved,
    required this.onContinue,
    required this.onSaveDraftAndExit,
  });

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
  Map<String, dynamic>? _conflictingEvent;
  List<Map<String, dynamic>> _nextAvailableSlots = [];
  Timer? _debounceTimer;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final ev = widget.initialEvent;
    _titleCtrl = TextEditingController(text: ev?.title ?? '');
    _descCtrl = TextEditingController(text: ev?.description ?? '');

    if (ev != null) {
      _startDate = ev.date;
      _startTime = TimeOfDay.fromDateTime(ev.date);
      if (ev.endsAt != null) {
        final diff = ev.endsAt!.difference(ev.date);
        if (diff.inMinutes > 0) {
          _selectedDuration = diff;
          _isCustomDuration = !DurationPickerChips.presetHours.contains(diff.inHours) || diff.inMinutes % 60 != 0;
        }
      }
      _selectedVenue = ev.venue;
    } else {
      if (widget.initialDate != null) {
        _startDate = widget.initialDate;
      } else {
        final tomorrow = DateTime.now().add(const Duration(days: 1));
        _startDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
      }

      if (widget.initialStartTime != null) {
        _startTime = widget.initialStartTime;
      } else {
        _startTime = const TimeOfDay(hour: 18, minute: 0);
      }

      if (widget.initialDuration != null) {
        _selectedDuration = widget.initialDuration!;
        _isCustomDuration = !DurationPickerChips.presetHours.contains(widget.initialDuration!.inHours) ||
            widget.initialDuration!.inMinutes % 60 != 0;
      }

      if (widget.initialVenueId != null) {
        final venuesProv = context.read<VenuesProvider>();
        final match = venuesProv.allVenues.where((v) => v.id == widget.initialVenueId).firstOrNull;
        if (match != null) {
          _selectedVenue = match;
        }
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
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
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
      final repo = context.read<EventsRepository>();
      final results = await repo.fetchVenueAvailability(startsAt: start, endsAt: end);

      if (!mounted) return;

      Map<String, dynamic>? conflict;
      List<Map<String, dynamic>> slots = [];

      for (final item in results) {
        if (item['id'] == venue.id && item['is_available'] == false) {
          conflict = item['conflicting_event'] as Map<String, dynamic>?;
          if (item['next_available_slots'] is List) {
            slots = List<Map<String, dynamic>>.from(item['next_available_slots']);
          }
          break;
        }
      }

      setState(() {
        _isCheckingConflict = false;
        _conflictingEvent = conflict;
        _nextAvailableSlots = slots;
      });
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
    int hours = _selectedDuration.inHours;
    int minutes = _selectedDuration.inMinutes % 60;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final result = await showDialog<Duration>(
      context: context,
      builder: (ctx) {
        int tempHours = hours > 0 ? hours : 4;
        int tempMinutes = minutes;
        final colors = ctx.colors;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: colors.surface,
            title: Text(
              isRtl ? 'مدة مخصصة' : 'Custom Duration',
              style: AppTypography.headlineSm.copyWith(color: colors.textPrimary),
            ),
            content: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DropdownButton<int>(
                  value: tempHours,
                  dropdownColor: colors.surfaceRaised,
                  items: List.generate(24, (i) => i + 1)
                      .map((h) => DropdownMenuItem(
                            value: h,
                            child: Text(
                              isRtl ? '$h ساعات' : '$h hours',
                              style: TextStyle(color: colors.textPrimary),
                            ),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => tempHours = val);
                  },
                ),
                const SizedBox(width: 16),
                DropdownButton<int>(
                  value: tempMinutes,
                  dropdownColor: colors.surfaceRaised,
                  items: [0, 15, 30, 45]
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              isRtl ? '$m دقيقة' : '$m mins',
                              style: TextStyle(color: colors.textPrimary),
                            ),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => tempMinutes = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  isRtl ? 'إلغاء' : 'Cancel',
                  style: TextStyle(color: colors.textSecondary),
                ),
              ),
              AppButton(
                label: isRtl ? 'تحديد' : 'Set',
                onPressed: () => Navigator.of(ctx).pop(Duration(hours: tempHours, minutes: tempMinutes)),
              ),
            ],
          ),
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        _selectedDuration = result;
        _isCustomDuration = true;
      });
      _onScheduleOrVenueChanged();
    }
  }

  Future<void> _openCreateVenue() async {
    final newVenue = await Navigator.of(context).push<VenueModel>(
      MaterialPageRoute(builder: (_) => const VenueFormScreen()),
    );
    if (newVenue != null && mounted) {
      setState(() => _selectedVenue = newVenue);
      _onScheduleOrVenueChanged();
    }
  }

  Future<void> _openVenuePicker() async {
    final picked = await VenuePickerScreen.push(
      context,
      initialVenueId: _selectedVenue?.id,
    );
    if (picked != null && mounted) {
      setState(() => _selectedVenue = picked);
      _onScheduleOrVenueChanged();
    }
  }

  Future<EventSummaryModel?> _saveDraft({required int nextStep}) async {
    if (!_formKey.currentState!.validate()) return null;

    final start = _computedStart;
    final end = _computedEnd;

    if (start == null || end == null) {
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      AppToast.error(context, isRtl ? 'يرجى تحديد تاريخ ووقت بدء صحيحين' : 'Please select valid start date and time');
      return null;
    }

    setState(() => _isSaving = true);

    try {
      final repo = context.read<EventsRepository>();
      final ev = widget.initialEvent;

      final payload = <String, dynamic>{
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'date': start.toIso8601String(),
        'ends_at': end.toIso8601String(),
        'status': 'draft',
        'wizard_step': nextStep,
        if (_selectedVenue != null) ...{
          'venue': _selectedVenue!.id,
          'venue_name': _selectedVenue!.name,
          'venue_address': _selectedVenue!.address,
        },
      };

      EventSummaryModel saved;
      if (ev != null && ev.id > 0) {
        saved = await repo.updateEvent(ev.id, payload);
      } else {
        saved = await repo.createEvent(payload);
      }

      widget.onDraftSaved(saved);
      return saved;
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleContinue() async {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    if (_conflictingEvent != null) {
      AppToast.warning(
        context,
        isRtl ? 'يرجى حل تعارض حجز القاعة قبل المتابعة' : 'Please resolve venue conflict before continuing',
      );
      return;
    }
    final saved = await _saveDraft(nextStep: 2);
    if (saved != null && mounted) {
      widget.onContinue();
    }
  }

  Future<void> _handleSaveDraftAndExit() async {
    final saved = await _saveDraft(nextStep: 1);
    if (saved != null && mounted) {
      widget.onSaveDraftAndExit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final venuesProv = context.watch<VenuesProvider>();
    final venues = venuesProv.allVenues;

    // Ensure selected venue is matched with venues list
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
          // Event Title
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
              hintText: isRtl ? 'مثال: حفل الاستقبال السنوي 2026' : 'e.g., Annual Tech Gala 2026',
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
                return isRtl ? 'يرجى إدخال عنوان الحدث' : 'Please enter an event title';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),

          // Date & Start Time Pickers
          Row(
            children: [
              Expanded(
                child: Column(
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        decoration: BoxDecoration(
                          color: colors.surfaceRaised,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_outlined, size: 18, color: colors.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                startFormatted,
                                style: TextStyle(
                                  color: _startDate != null ? colors.textPrimary : colors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        decoration: BoxDecoration(
                          color: colors.surfaceRaised,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.access_time_rounded, size: 18, color: colors.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                timeFormatted,
                                style: TextStyle(
                                  color: _startTime != null ? colors.textPrimary : colors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Duration Chips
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

          // Venue Selection
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    isRtl ? 'القاعة / المكان' : 'Venue / Hall',
                    style: AppTypography.labelMd.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                      child: Icon(Icons.map_outlined, color: colors.accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRtl ? 'اختر القاعة من الخريطة أو القائمة' : 'Select venue from map or list',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isRtl ? 'استعراض مواقع وسعات القاعات المتوفرة' : 'Browse available venues and capacities',
                            style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isRtl ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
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
                border: Border.all(color: colors.accent.withValues(alpha: 0.8), width: 1.5),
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
                        child: Icon(Icons.location_on, color: colors.accent, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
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
                              '${_selectedVenue!.city} • ${_selectedVenue!.address.isNotEmpty ? _selectedVenue!.address : (isRtl ? "بدون عنوان محدد" : "No address specified")}',
                              style: TextStyle(fontSize: 12, color: colors.textSecondary),
                            ),
                            if (_selectedVenue!.capacity != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                isRtl ? 'السعة: ${_selectedVenue!.capacity} شخص' : 'Capacity: ${_selectedVenue!.capacity} guests',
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
                          setState(() => _selectedVenue = null);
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
                        label: Text(isRtl ? 'تغيير من الخريطة' : 'Change on Map'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: colors.accent,
                          side: BorderSide(color: colors.accent),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Conflict Banner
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
                setState(() => _selectedVenue = null);
                _onScheduleOrVenueChanged();
              },
            ),

          const SizedBox(height: 24),

          // Action Buttons
          AppButton(
            label: isRtl ? 'المتابعة إلى الفريق' : 'Continue to Team',
            isLoading: _isSaving,
            onPressed: _handleContinue,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _isSaving ? null : _handleSaveDraftAndExit,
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
