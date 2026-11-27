import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../routing/app_router.dart';
import '../../data/models/venue_model.dart';
import '../../../venues/presentation/providers/venues_provider.dart';
import '../providers/dashboard_provider.dart';
import 'create_venue_dialog.dart';

/// Modal dialog for creating a new Event in GuestFlow.
/// Follows Facebook dark mode design system and core widget standards.
///
/// Requires selecting an existing Venue from a dropdown list or creating
/// a new Venue on the fly via [CreateVenueDialog].
class CreateEventDialog extends StatefulWidget {
  final VenueModel? initialVenue;

  const CreateEventDialog({super.key, this.initialVenue});

  static Future<void> show(BuildContext context, {VenueModel? initialVenue}) {
    context.pushNewEvent(initialVenueId: initialVenue?.id);
    return Future.value();
  }

  @override
  State<CreateEventDialog> createState() => _CreateEventDialogState();
}

class _CreateEventDialogState extends State<CreateEventDialog> {
  final _titleCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 18, minute: 0);
  VenueModel? _selectedVenue;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedVenue = widget.initialVenue;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_selectedVenue == null) {
        final venues = context
            .read<VenuesProvider>()
            .allVenues
            .where((v) => v.isActive)
            .toList();
        if (venues.isNotEmpty && mounted) {
          setState(() {
            _selectedVenue = venues.first;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _openCreateVenue() async {
    final created = await CreateVenueDialog.show(context);
    if (created != null && mounted) {
      setState(() {
        _selectedVenue = created;
      });
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      AppToast.error(context, l10n.eventTitleValidation);
      return;
    }

    if (_selectedVenue == null) {
      AppToast.error(context, l10n.venueSelectValidation);
      return;
    }

    final combinedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final allowed = await ConnectivityGate.ensureActionAllowed(
      context,
      action: AppAction.createEvent,
    );
    if (!allowed || !mounted) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final dashProvider = context.read<DashboardProvider>();
      final createdEvent = await dashProvider.createEvent(
        title: title,
        date: combinedDateTime,
        venueId: _selectedVenue!.id,
        venueName: _selectedVenue!.name,
        venueAddress: _selectedVenue!.address,
      );

      if (mounted) {
        Navigator.pop(context);
        AppToast.success(
          context,
          'Event "${createdEvent.title}" created successfully!',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        final errorMsg = ApiErrorParser.extractMessage(
          e,
          defaultMessage: l10n.eventCreateError,
          locale: Localizations.localeOf(context).languageCode,
        );
        AppToast.error(context, errorMsg);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final borderCol = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final elevatedBoxBg = isDark
        ? const Color(0xFF3A3B3C)
        : const Color(0xFFF0F2F5);
    const brandPurple = Color(0xFF8B6BF7);

    final formattedDate =
        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
    final formattedTime = _selectedTime.format(context);

    final venues = context
        .watch<VenuesProvider>()
        .allVenues
        .where((v) => v.isActive)
        .toList();

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: brandPurple.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.event_note_rounded,
                          color: brandPurple,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        l10n.createNewEventTitle,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: textSecondary,
                      size: 20,
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: borderCol, height: 1),
              const SizedBox(height: 16),

              // Event Title
              Text(
                l10n.eventTitleLabel,
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              AppTextField(
                name: 'event_title',
                controller: _titleCtrl,
                hintText: l10n.eventTitleHint,
                prefixIcon: Icons.title_rounded,
              ),
              const SizedBox(height: 14),

              // Venue Selection Dropdown & Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.venueHallLabel,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  InkWell(
                    onTap: _isSubmitting ? null : _openCreateVenue,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.add_location_alt_rounded,
                            size: 14,
                            color: brandPurple,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.addNewVenueAction,
                            style: const TextStyle(
                              color: brandPurple,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              if (venues.isEmpty)
                InkWell(
                  onTap: _openCreateVenue,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: elevatedBoxBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF39C12).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFF39C12),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No venues found. Tap here to create one.',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: brandPurple,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: elevatedBoxBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderCol),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: venues.any((v) => v.id == _selectedVenue?.id)
                          ? _selectedVenue?.id
                          : null,
                      isExpanded: true,
                      dropdownColor: cardBg,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: brandPurple,
                      ),
                      hint: Text(
                        'Select a Venue',
                        style: TextStyle(color: textSecondary, fontSize: 13),
                      ),
                      onChanged: _isSubmitting
                          ? null
                          : (venueId) {
                              if (venueId == null) return;
                              setState(() {
                                _selectedVenue = venues.firstWhere(
                                  (v) => v.id == venueId,
                                );
                              });
                            },
                      items: venues.map((venue) {
                        return DropdownMenuItem<int>(
                          value: venue.id,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 16,
                                color: brandPurple,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  venue.name,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (venue.city.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Text(
                                  venue.city,
                                  style: TextStyle(
                                    color: textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              const SizedBox(height: 14),

              // Date & Time Picker Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.selectDateLabel,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _isSubmitting ? null : _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: elevatedBoxBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderCol),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: brandPurple,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    formattedDate,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.selectTimeLabel,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _isSubmitting ? null : _pickTime,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: elevatedBoxBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderCol),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: brandPurple,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    formattedTime,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
              const SizedBox(height: 22),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: borderCol),
                        ),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        l10n.cancelBtn,
                        style: TextStyle(
                          color: textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: l10n.createEventSubmitBtn,
                      icon: Icons.check_circle_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
