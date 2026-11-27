import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../routing/app_router.dart';
import '../../home/presentation/providers/dashboard_provider.dart';
import '../../venues/presentation/screens/venue_form_screen.dart';
import '../data/models/onboarding_models.dart';
import '../../staff/presentation/widgets/credentials_sheet.dart';
import 'providers/organizer_onboarding_provider.dart';
import 'widgets/wizard_step_scaffold.dart';

class OrganizerOnboardingWizardScreen extends StatefulWidget {
  const OrganizerOnboardingWizardScreen({super.key});

  @override
  State<OrganizerOnboardingWizardScreen> createState() =>
      _OrganizerOnboardingWizardScreenState();
}

class _OrganizerOnboardingWizardScreenState
    extends State<OrganizerOnboardingWizardScreen> {
  // Step 2: Event controllers
  final _eventTitleCtrl = TextEditingController();
  DateTime _eventDate = DateTime.now().add(const Duration(days: 7));
  final _eventDescCtrl = TextEditingController();

  // Step 3: Guests controllers & parsed list
  final _pasteGuestsCtrl = TextEditingController();
  final List<BulkGuestInput> _parsedGuests = [];

  // Step 4: Staff controllers
  final _staffFirstNameCtrl = TextEditingController();
  final _staffLastNameCtrl = TextEditingController();
  final _staffContactCtrl = TextEditingController();
  bool _assignToCurrentEvent = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrganizerOnboardingProvider>().init();
    });
  }

  @override
  void dispose() {
    _eventTitleCtrl.dispose();
    _eventDescCtrl.dispose();

    _pasteGuestsCtrl.dispose();

    _staffFirstNameCtrl.dispose();
    _staffLastNameCtrl.dispose();
    _staffContactCtrl.dispose();
    super.dispose();
  }

  // Helper to parse pasted guests (one per line: Name, Phone, Companions)
  void _parsePastedGuests(String text) {
    _parsedGuests.clear();
    final lines = text.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final parts = trimmed.split(RegExp(r'[,;\t]'));
      if (parts.isNotEmpty) {
        final name = parts[0].trim();
        final phone = parts.length > 1 ? parts[1].trim() : '';
        int comp = 0;
        if (parts.length > 2) {
          comp = int.tryParse(parts[2].trim()) ?? 0;
        }

        if (name.isNotEmpty && phone.isNotEmpty) {
          _parsedGuests.add(
            BulkGuestInput(name: name, phone: phone, allowedCompanions: comp),
          );
        }
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrganizerOnboardingProvider>();
    final int step = provider.currentStepIndex;

    // Step 5: Done screen
    if (step >= 4) {
      return _buildDoneScreen(provider);
    }

    // Active Stepper steps
    switch (step) {
      case 0:
        return _buildStep1Venue(provider);
      case 1:
        return _buildStep2Event(provider);
      case 2:
        return _buildStep3Guests(provider);
      case 3:
      default:
        return _buildStep4Staff(provider);
    }
  }

  // --- Step 1: Venue ---
  Widget _buildStep1Venue(OrganizerOnboardingProvider provider) {
    return VenueFormScreen(
      isWizardStep: true,
      wizardCurrentStep: 0,
      wizardTotalSteps: provider.totalSteps,
      onCustomCreate:
          ({
            required String name,
            required String address,
            required double latitude,
            required double longitude,
            String? city,
            int? capacity,
            String? contactPhone,
            String? placeId,
            String? mapsSourceUrl,
            String locationSource = 'pin',
            String? description,
          }) {
            return provider.submitVenue(
              name: name,
              address: address,
              latitude: latitude,
              longitude: longitude,
              city: city,
              capacity: capacity,
              contactPhone: contactPhone,
              placeId: placeId,
              mapsSourceUrl: mapsSourceUrl,
              locationSource: locationSource,
              description: description,
            );
          },
    );
  }

  // --- Step 2: First Event ---
  Widget _buildStep2Event(OrganizerOnboardingProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    final venueName = provider.createdVenue?.name ?? 'Venue from Step 1';

    return WizardStepScaffold(
      currentStep: 1,
      totalSteps: provider.totalSteps,
      title: l10n.onboardingCreateEventTitle,
      subtitle: l10n.onboardingCreateEventSubtitle,
      isSkippable: true,
      primaryButtonLabel: l10n.createEventAndContinue,
      isPrimaryLoading: provider.isLoading,
      onBackPressed: () => provider.previousStep(),
      onSkipPressed: () => provider.skipCurrentStep(),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            name: 'event_title',
            controller: _eventTitleCtrl,
            labelText: l10n.eventTitleLabel,
            hintText: l10n.eventTitleHint,
            prefixIcon: Icons.event_note_rounded,
          ),
          const SizedBox(height: 14),

          // Date & Time Picker Tile
          InkWell(
            onTap: () async {
              final pickedDate = await showDatePicker(
                context: context,
                initialDate: _eventDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 730)),
              );
              if (pickedDate != null && mounted) {
                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_eventDate),
                );
                if (pickedTime != null && mounted) {
                  setState(() {
                    _eventDate = DateTime(
                      pickedDate.year,
                      pickedDate.month,
                      pickedDate.day,
                      pickedTime.hour,
                      pickedTime.minute,
                    );
                  });
                }
              }
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF3E4042)
                      : const Color(0xFFE4E6EB),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 20,
                    color: Color(0xFF7C3AED),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Event Date & Time',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat(
                          'EEE, MMM d, yyyy — hh:mm a',
                        ).format(_eventDate),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Venue Preselected Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF7C3AED),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assigned Venue',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF7C3AED),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        venueName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          AppTextField(
            name: 'event_desc',
            controller: _eventDescCtrl,
            labelText: 'Description (Optional)',
            hintText: 'Brief summary of dress code or entry instructions...',
            prefixIcon: Icons.notes_rounded,
          ),
        ],
      ),
      onPrimaryPressed: () async {
        final title = _eventTitleCtrl.text.trim();
        if (title.isEmpty) {
          AppToast.error(context, l10n.eventTitleValidation);
          return;
        }
        if (provider.createdVenue == null) {
          AppToast.error(context, 'Venue is missing. Please return to Step 1.');
          return;
        }

        try {
          await provider.submitEvent(
            title: title,
            date: _eventDate,
            venueId: provider.createdVenue!.id,
            description: _eventDescCtrl.text.trim(),
          );
          if (mounted) {
            AppToast.success(context, l10n.eventScheduledSuccess);
          }
        } catch (e) {
          if (mounted) {
            AppToast.error(
              context,
              provider.errorMessage ?? 'Failed to create event',
            );
          }
        }
      },
    );
  }

  // --- Step 3: Add Guests ---
  Widget _buildStep3Guests(OrganizerOnboardingProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return WizardStepScaffold(
      currentStep: 2,
      totalSteps: provider.totalSteps,
      title: l10n.onboardingAddGuestsTitle,
      subtitle: l10n.onboardingAddGuestsSubtitle,
      isSkippable: true,
      primaryButtonLabel: l10n.saveGuestsAndContinue,
      isPrimaryLoading: provider.isLoading,
      onBackPressed: () => provider.previousStep(),
      onSkipPressed: () => provider.skipCurrentStep(),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF18191A) : const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Format per line: Name, Phone, Companions\nExample:\nAhmed Ali, +218927633595, 1\nSara Khalid, 0915551234, 0',
              style: TextStyle(fontSize: 11, color: Colors.grey, height: 1.4),
            ),
          ),
          const SizedBox(height: 12),
          AppTextField(
            name: 'paste_guests',
            controller: _pasteGuestsCtrl,
            labelText: 'Paste Guest List',
            hintText: 'Paste guests list here...',
            onChanged: (val) => _parsePastedGuests(val ?? ''),
          ),
          const SizedBox(height: 12),

          // Live parsing preview
          if (_parsedGuests.isNotEmpty) ...[
            Text(
              'Preview (${_parsedGuests.length} valid guests detected):',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(maxHeight: 140),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF3E4042)
                      : const Color(0xFFE4E6EB),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _parsedGuests.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final g = _parsedGuests[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 16,
                          color: Color(0xFF7C3AED),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            g.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          g.phone,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                        if (g.allowedCompanions > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF7C3AED,
                              ).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '+${g.allowedCompanions}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF7C3AED),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
      onPrimaryPressed: () async {
        if (_parsedGuests.isEmpty) {
          AppToast.warning(
            context,
            'Please paste at least one guest, or tap Skip.',
          );
          return;
        }

        try {
          final res = await provider.submitGuests(_parsedGuests);
          if (mounted) {
            AppToast.success(
              context,
              l10n.guestsAddedSuccess(res.createdCount),
            );
          }
        } catch (e) {
          if (mounted) {
            AppToast.error(
              context,
              provider.errorMessage ?? 'Failed to add guests',
            );
          }
        }
      },
    );
  }

  // --- Step 4: Add Staff ---
  Widget _buildStep4Staff(OrganizerOnboardingProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    return WizardStepScaffold(
      currentStep: provider.step2EventCreated ? 3 : 2,
      totalSteps: provider.totalSteps,
      title: l10n.onboardingAddStaffTitle,
      subtitle: l10n.onboardingAddStaffSubtitle,
      isSkippable: true,
      primaryButtonLabel: l10n.addStaffAndFinish,
      isPrimaryLoading: provider.isLoading,
      onBackPressed: () => provider.previousStep(),
      onSkipPressed: () => provider.skipCurrentStep(),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  name: 'staff_first_name',
                  controller: _staffFirstNameCtrl,
                  labelText: '${l10n.firstNameLabel} *',
                  hintText: 'e.g. Omar',
                  prefixIcon: Icons.badge_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextField(
                  name: 'staff_last_name',
                  controller: _staffLastNameCtrl,
                  labelText: '${l10n.lastNameLabel} *',
                  hintText: 'e.g. Tariq',
                  prefixIcon: Icons.person_outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppTextField(
            name: 'staff_contact',
            controller: _staffContactCtrl,
            labelText: 'Email or Phone *',
            hintText: 'e.g. staff1@event.com or +218927633595',
            prefixIcon: Icons.contact_mail_outlined,
          ),
          const SizedBox(height: 14),

          if (provider.createdEvent != null) ...[
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.assignToCurrentEvent,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                l10n.staffCanScanSubtitle(provider.createdEvent!.title),
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              value: _assignToCurrentEvent,
              activeTrackColor: const Color(0xFF7C3AED),
              onChanged: (val) => setState(() => _assignToCurrentEvent = val),
            ),
          ],
        ],
      ),
      onPrimaryPressed: () async {
        final fName = _staffFirstNameCtrl.text.trim();
        final lName = _staffLastNameCtrl.text.trim();
        final contact = _staffContactCtrl.text.trim();

        if (fName.isEmpty || lName.isEmpty || contact.isEmpty) {
          AppToast.error(context, l10n.staffFieldsValidation);
          return;
        }

        try {
          final tempPassword = await provider.submitStaff(
            emailOrPhone: contact,
            firstName: fName,
            lastName: lName,
            assignToCurrentEvent: _assignToCurrentEvent,
          );
          if (mounted) {
            if (tempPassword != null && tempPassword.isNotEmpty) {
              await CredentialsSheet.show(
                context,
                fullName: '$fName $lName'.trim(),
                phoneNumber: contact,
                temporaryPassword: tempPassword,
              );
            } else {
              AppToast.success(context, l10n.staffCreatedSuccess);
            }
          }
        } catch (e) {
          if (mounted) {
            AppToast.error(
              context,
              provider.errorMessage ?? 'Failed to create staff',
            );
          }
        }
      },
    );
  }

  // --- Step 5: Done Screen ---
  Widget _buildDoneScreen(OrganizerOnboardingProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 48,
                        color: Color(0xFF7C3AED),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.onboardingDoneTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineLg.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.onboardingDoneSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 24),

                  // Summary badges
                  _buildSummaryItem(
                    icon: Icons.location_city_rounded,
                    title: 'Venue created',
                    subtitle:
                        provider.createdVenue?.name ??
                        'Venue saved with map location',
                    isDone: true,
                  ),
                  const SizedBox(height: 10),
                  _buildSummaryItem(
                    icon: Icons.event_available_rounded,
                    title: provider.createdEvent != null
                        ? 'Event scheduled'
                        : 'Event setup pending',
                    subtitle:
                        provider.createdEvent?.title ??
                        'Can be created from home dashboard',
                    isDone: provider.createdEvent != null,
                  ),
                  const SizedBox(height: 10),
                  _buildSummaryItem(
                    icon: Icons.people_alt_rounded,
                    title: provider.addedGuestsCount > 0
                        ? '${provider.addedGuestsCount} guests added'
                        : 'Guests pending',
                    subtitle: provider.addedGuestsCount > 0
                        ? 'Ready for review'
                        : 'Can be imported later',
                    isDone: provider.addedGuestsCount > 0,
                  ),
                  const SizedBox(height: 10),
                  _buildSummaryItem(
                    icon: Icons.badge_outlined,
                    title: provider.addedStaffCount > 0
                        ? '${provider.addedStaffCount} staff registered'
                        : 'Staff setup pending',
                    subtitle: provider.addedStaffCount > 0
                        ? 'Gate check-in active'
                        : 'Add operators anytime',
                    isDone: provider.addedStaffCount > 0,
                  ),

                  const SizedBox(height: 32),
                  AppButton(
                    label: l10n.goToDashboard,
                    onPressed: () async {
                      await provider.completeOnboarding();
                      if (mounted) {
                        // Refresh home dashboard provider
                        context.read<DashboardProvider>().loadDashboard();
                        context.go(RouteNames.decider);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDone,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDone
            ? const Color(0xFF00B894).withValues(alpha: 0.08)
            : Colors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isDone
                ? Icons.check_circle_outline_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isDone ? const Color(0xFF00B894) : Colors.grey,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isDone ? null : Colors.grey,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
