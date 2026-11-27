import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../../home/data/models/venue_model.dart';
import '../../../home/presentation/providers/dashboard_provider.dart';
import '../../../venues/presentation/providers/venues_provider.dart';
import '../../../venues/presentation/screens/venue_form_screen.dart';
import '../../data/repositories/events_repository.dart';
import '../providers/events_provider.dart';

class EventFormScreen extends StatefulWidget {
  final EventSummaryModel? initialEvent;
  final bool isDuplicate;

  const EventFormScreen({
    super.key,
    this.initialEvent,
    this.isDuplicate = false,
  });

  static Future<EventSummaryModel?> push(
    BuildContext context, {
    EventSummaryModel? initialEvent,
    bool isDuplicate = false,
  }) {
    return Navigator.of(context).push<EventSummaryModel>(
      MaterialPageRoute(
        builder: (_) => EventFormScreen(
          initialEvent: initialEvent,
          isDuplicate: isDuplicate,
        ),
      ),
    );
  }

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _expectedGuestsCtrl;

  DateTime? _startDate;
  TimeOfDay? _startTime;
  DateTime? _endDate;
  TimeOfDay? _endTime;

  VenueModel? _selectedVenue;
  List<VenueModel> _venues = [];
  bool _isLoadingVenues = true;
  bool _isSubmitting = false;

  bool get isEdit => widget.initialEvent != null && !widget.isDuplicate;

  @override
  void initState() {
    super.initState();
    final ev = widget.initialEvent;

    String initialTitle = '';
    if (widget.isDuplicate && ev != null) {
      initialTitle = '${ev.title} (copy)';
    } else if (ev != null) {
      initialTitle = ev.title;
    }

    _titleCtrl = TextEditingController(text: initialTitle);
    _descCtrl = TextEditingController(text: ev?.description ?? '');
    _expectedGuestsCtrl = TextEditingController(
      text: ev != null && ev.expectedGuests > 0 ? '${ev.expectedGuests}' : '',
    );

    if (ev != null && !widget.isDuplicate) {
      _startDate = ev.date;
      _startTime = TimeOfDay.fromDateTime(ev.date);
      if (ev.endsAt != null) {
        _endDate = ev.endsAt;
        _endTime = TimeOfDay.fromDateTime(ev.endsAt!);
      }
    } else if (!widget.isDuplicate) {
      // Default new event to tomorrow at 18:00
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _startDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
      _startTime = const TimeOfDay(hour: 18, minute: 0);
    }

    _loadVenues();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _expectedGuestsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadVenues() async {
    // 1. Immediately read from ambient VenuesProvider or local Drift SQLite
    List<VenueModel> localVenues = [];
    try {
      final venuesProv = context.read<VenuesProvider>();
      localVenues = venuesProv.allVenues.where((v) => v.isActive).toList();
    } catch (_) {}

    if (localVenues.isEmpty) {
      try {
        final db = context.read<AppDatabase>();
        final dbVenues = await db.getVenues();
        localVenues = dbVenues.map((v) => VenueModel.fromLocal(v)).toList();
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _venues = localVenues;
        _isLoadingVenues = false;
        _matchVenueSelection();
      });
    }
  }

  void _matchVenueSelection() {
    final ev = widget.initialEvent;
    if (ev != null) {
      final match = _venues.where(
        (v) =>
            (ev.venue != null && v.id == ev.venue!.id) ||
            v.name == ev.venueName,
      );
      if (match.isNotEmpty) {
        _selectedVenue = match.first;
      }
    } else if (_venues.isNotEmpty && _selectedVenue == null) {
      _selectedVenue = _venues.first;
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final initial = _startDate ?? now.add(const Duration(days: 1));
    final first = isEdit ? DateTime(2020) : now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _pickEndDate() async {
    final initial = _endDate ?? _startDate ?? DateTime.now();
    final first = _startDate ?? DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? const TimeOfDay(hour: 22, minute: 0),
    );
    if (picked != null) {
      setState(() => _endTime = picked);
    }
  }

  Future<void> _openCreateVenue() async {
    final newVenue = await Navigator.of(context).push<VenueModel>(
      MaterialPageRoute(builder: (_) => const VenueFormScreen()),
    );
    if (newVenue != null && mounted) {
      setState(() {
        _venues.insert(0, newVenue);
        _selectedVenue = newVenue;
      });
    }
  }

  DateTime? _buildDateTime(DateTime? date, TimeOfDay? time) {
    if (date == null) return null;
    final t = time ?? const TimeOfDay(hour: 0, minute: 0);
    return DateTime(date.year, date.month, date.day, t.hour, t.minute);
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context)!;
    final startCombined = _buildDateTime(_startDate, _startTime);

    if (startCombined == null) {
      AppToast.error(context, l10n.selectDateLabel);
      return;
    }

    // Validation: Start date in the past for new events
    if (!isEdit &&
        startCombined.isBefore(
          DateTime.now().subtract(const Duration(minutes: 5)),
        )) {
      AppToast.error(context, l10n.eventTitleValidation);
      return;
    }

    DateTime? endCombined;
    if (_endDate != null || _endTime != null) {
      endCombined = _buildDateTime(
        _endDate ?? _startDate,
        _endTime ?? const TimeOfDay(hour: 23, minute: 59),
      );
      if (endCombined != null && endCombined.isBefore(startCombined)) {
        AppToast.error(context, 'End time cannot be before start time');
        return;
      }
    }

    if (_selectedVenue == null) {
      AppToast.error(context, l10n.venueHallLabel);
      return;
    }

    // Edit Safety Check: If guests invited and date/time/venue changed, confirm
    final ev = widget.initialEvent;
    if (isEdit && ev != null && ev.guestCount > 0) {
      final dateChanged = !startCombined.isAtSameMomentAs(ev.date);
      final endsChanged =
          (endCombined == null && ev.endsAt != null) ||
          (endCombined != null && ev.endsAt == null) ||
          (endCombined != null &&
              ev.endsAt != null &&
              !endCombined.isAtSameMomentAs(ev.endsAt!));
      final venueChanged = _selectedVenue?.id != ev.venue?.id;

      if (dateChanged || endsChanged || venueChanged) {
        final confirmed = await _showInviteChangedWarningDialog(ev.guestCount);
        if (!mounted || confirmed != true) return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final eventsRepo = context.read<EventsRepository>();
      final eventsProv = context.read<EventsProvider>();

      final int expectedGuests =
          int.tryParse(_expectedGuestsCtrl.text.trim()) ?? 0;

      final payload = <String, dynamic>{
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'date': startCombined.toIso8601String(),
        if (endCombined != null) 'ends_at': endCombined.toIso8601String(),
        'venue': _selectedVenue!.id,
        'venue_name': _selectedVenue!.name,
        'venue_address': _selectedVenue!.address,
        'expected_guests': expectedGuests,
      };

      EventSummaryModel saved;
      if (isEdit && ev != null) {
        saved = await eventsRepo.updateEvent(ev.id, payload);
        eventsProv.updateEventInList(saved);
        if (mounted) {
          AppToast.success(context, 'Event updated successfully');
        }
      } else {
        saved = await eventsRepo.createEvent(payload);
        eventsProv.loadEvents(refresh: true);
        if (mounted) {
          AppToast.success(context, l10n.eventScheduledSuccess);
        }
      }

      if (mounted) {
        // Also refresh dashboard provider's list
        context.read<DashboardProvider>().refresh();
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        final msg = ApiErrorParser.parse(e);
        AppToast.error(context, msg);
      }
    }
  }

  Future<bool?> _showInviteChangedWarningDialog(int guestCount) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),
            const SizedBox(width: 8),
            Text(l10n.guestsNeedUpdate),
          ],
        ),
        content: Text(
          l10n.eventDetailsChangedWarning(guestCount),
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B6BF7),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.continueAndUpdateBtn),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final scaffoldBg = isDark
        ? AppColors.darkScaffold
        : AppColors.lightScaffold;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final title = isEdit ? l10n.editEventAction : l10n.createNewEventTitle;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          title,
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Title Field
              Text(
                l10n.eventTitleLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              AppTextField(
                name: 'title',
                controller: _titleCtrl,
                hintText: l10n.eventTitleHint,
                validator: (val) {
                  if (val == null || val.trim().length < 3) {
                    return l10n.eventTitleValidation;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Venue Dropdown Selection with "+ Add New Venue"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.venueHallLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openCreateVenue,
                    icon: const Icon(
                      Icons.add_business_rounded,
                      size: 16,
                      color: Color(0xFF8B6BF7),
                    ),
                    label: Text(
                      l10n.addNewVenueAction,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF8B6BF7),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (_isLoadingVenues)
                const LinearProgressIndicator(color: Color(0xFF8B6BF7))
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cardBorder),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<VenueModel>(
                      isExpanded: true,
                      value: _selectedVenue,
                      dropdownColor: cardBg,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      hint: Text(
                        l10n.venueHallNameHint,
                        style: TextStyle(color: textSecondary),
                      ),
                      items: _venues.map((v) {
                        return DropdownMenuItem<VenueModel>(
                          value: v,
                          child: Text(
                            v.city.isNotEmpty
                                ? '${v.name} (${v.city})'
                                : v.name,
                            style: TextStyle(color: textPrimary, fontSize: 14),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedVenue = val);
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Start Date & Time
              Text(
                l10n.selectDateLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: _pickStartDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cardBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _startDate != null
                                  ? '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}'
                                  : l10n.selectDateLabel,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: InkWell(
                      onTap: _pickStartTime,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cardBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _startTime != null
                                  ? _startTime!.format(context)
                                  : l10n.selectTimeLabel,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // End Date & Time (Optional)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'End Date & Time (Optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  if (_endDate != null || _endTime != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _endDate = null;
                        _endTime = null;
                      }),
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: _pickEndDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cardBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _endDate != null
                                  ? '${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}'
                                  : 'Pick end date',
                              style: TextStyle(
                                color: _endDate != null
                                    ? textPrimary
                                    : textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: InkWell(
                      onTap: _pickEndTime,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cardBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _endTime != null
                                  ? _endTime!.format(context)
                                  : 'Pick time',
                              style: TextStyle(
                                color: _endTime != null
                                    ? textPrimary
                                    : textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Expected Guests Field (Optional)
              Text(
                l10n.expectedGuestsLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              AppTextField(
                name: 'expected_guests',
                controller: _expectedGuestsCtrl,
                hintText: l10n.capacityHint,
                keyboardType: TextInputType.number,
                helperText: l10n.expectedGuestsHelper,
              ),
              const SizedBox(height: 16),

              // Description Field (Optional)
              Text(
                'Description (Optional)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              AppTextField(
                name: 'description',
                controller: _descCtrl,
                hintText: 'Notes, schedule, or instructions...',
                maxLines: 4,
              ),
              const SizedBox(height: 32),

              // Submit Button
              AppButton(
                label: isEdit ? 'Save Changes' : l10n.createEventSubmitBtn,
                isLoading: _isSubmitting,
                onPressed: _onSubmit,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
