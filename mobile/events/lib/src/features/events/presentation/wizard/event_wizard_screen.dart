import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/database/app_database.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/widgets/wizard_step_scaffold.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_1_details.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_2_team.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_3_guests.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_3_host_pass.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_4_seating.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_5_review.dart';
import 'package:events/src/features/events/wizard/domain/event_draft_models.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/routing/app_router.dart';

class EventWizardScreen extends StatelessWidget {
  final int? eventId;
  final String? draftId;
  final int? initialVenueId;
  final DateTime? initialDate;
  final TimeOfDay? initialStartTime;
  final Duration? initialDuration;
  final bool fromCalendar;

  const EventWizardScreen({
    super.key,
    this.eventId,
    this.draftId,
    this.initialVenueId,
    this.initialDate,
    this.initialStartTime,
    this.initialDuration,
    this.fromCalendar = false,
  });

  static Future<void> push(
    BuildContext context, {
    int? eventId,
    String? draftId,
  }) {
    if (draftId != null) {
      return context.push('/events/new?draftId=$draftId');
    }
    if (eventId != null) {
      return context.push('/events/$eventId/setup');
    }
    return context.push('/events/new');
  }

  @override
  Widget build(BuildContext context) {
    DateTime? computedDate = initialDate;
    DateTime? computedEndsAt;
    if (initialDate != null) {
      final hour = initialStartTime?.hour ?? 18;
      final minute = initialStartTime?.minute ?? 0;
      computedDate = DateTime(
        initialDate!.year,
        initialDate!.month,
        initialDate!.day,
        hour,
        minute,
      );
      final duration = initialDuration ?? const Duration(hours: 4);
      computedEndsAt = computedDate.add(duration);
    }

    final initialPayload = EventDraftPayload(
      venueId: initialVenueId,
      date: computedDate,
      endsAt: computedEndsAt,
    );

    return ChangeNotifierProvider<EventWizardProvider>(
      create: (ctx) => EventWizardProvider(
        db: ctx.read<AppDatabase>(),
        repository: ctx.read<EventsRepository>(),
        initialDraftId: draftId,
        initialPayload: initialPayload,
        sourceContext: fromCalendar ? {'from_calendar': true} : null,
      ),
      child: const _EventWizardContent(),
    );
  }
}

class _EventWizardContent extends StatefulWidget {
  const _EventWizardContent();

  @override
  State<_EventWizardContent> createState() => _EventWizardContentState();
}

class _EventWizardContentState extends State<_EventWizardContent> {
  static const List<Map<String, String>> _stepsMetadataEn = [
    {
      'title': 'Event Details & Schedule',
      'subtitle':
          'Specify event title, venue, and time window with conflict prevention.',
    },
    {
      'title': 'Team & Capabilities',
      'subtitle': 'Assign gate scanners, ushers, and customize permissions.',
    },
    {
      'title': 'Guests & Companions',
      'subtitle': 'Add invited guests and groups, and check venue capacity.',
    },
    {
      'title': 'Tables & Seating',
      'subtitle': 'Generate tables and run deterministic group auto-seating.',
    },
    {
      'title': 'Review & Publish',
      'subtitle': 'Audit your event checklist before publishing.',
    },
  ];

  static const List<Map<String, String>> _stepsMetadataAr = [
    {
      'title': 'تفاصيل الحدث والجدول الزمني',
      'subtitle': 'حدد عنوان الحدث، القاعة، والفترة الزمنية مع منع التعارض.',
    },
    {
      'title': 'فريق العمل والصلاحيات',
      'subtitle': 'عيّن ماسحي البوابات والمرشدين وخصص الصلاحيات.',
    },
    {
      'title': 'الضيوف والمرافقون',
      'subtitle': 'إضافة المدعوين والمجموعات والتحقق من سعة القاعة.',
    },
    {
      'title': 'الطاولات وتوزيع الجلوس',
      'subtitle': 'توليد الطاولات وتوزيع المجموعات تلقائياً.',
    },
    {
      'title': 'المراجعة والنشر',
      'subtitle': 'مراجعة جاهزية الحدث قبل النشر النهائي.',
    },
  ];

  Future<void> _confirmExit() async {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text(
          isRtl ? 'الخروج من الإعداد؟' : 'Exit Setup?',
          style: TextStyle(color: colors.textPrimary),
        ),
        content: Text(
          isRtl
              ? 'سيتم حفظ تقدم المسودة محلياً على هذا الجهاز تلقائياً، ويمكنك استئنافها في أي وقت.'
              : 'Your draft progress is saved locally on this device. You can resume setup anytime.',
          style: TextStyle(color: colors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              isRtl ? 'متابعة التعديل' : 'Keep Editing',
              style: TextStyle(color: colors.accent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              isRtl ? 'الخروج إلى الفعاليات' : 'Exit to Events',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      context.read<EventWizardProvider>().saveDraftNow();
      _safeExitToEvents();
    }
  }

  void _safeExitToEvents() {
    try {
      context.read<NavigationProvider>().setIndex(1);
    } catch (_) {}
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.events);
    }
  }

  Widget _buildStepContent(WizardStepKey stepKey, bool isEventPass) {
    switch (stepKey) {
      case WizardStepKey.details:
        return Step1DetailsView(onSaveDraftAndExit: _safeExitToEvents);
      case WizardStepKey.team:
        return Step2TeamView(onSaveDraftAndExit: _safeExitToEvents);
      case WizardStepKey.hostPassOrGuests:
        return isEventPass
            ? Step3HostPassView(onSaveDraftAndExit: _safeExitToEvents)
            : Step3GuestsView(onSaveDraftAndExit: _safeExitToEvents);
      case WizardStepKey.seating:
        return Step4SeatingView(onSaveDraftAndExit: _safeExitToEvents);
      case WizardStepKey.review:
        return Step5ReviewView(onPublished: _safeExitToEvents);
    }
  }

  Map<String, String> _stepMetaForKey(
    WizardStepKey key,
    bool isEventPass,
    bool isRtl,
    AppLocalizations l10n,
  ) {
    if (key == WizardStepKey.hostPassOrGuests && isEventPass) {
      return {
        'title': l10n.wizardStepHostPassTitle,
        'subtitle': l10n.wizardStepHostPassSubtitle,
      };
    }
    final list = isRtl ? _stepsMetadataAr : _stepsMetadataEn;
    return list[(key.logicalValue - 1).clamp(0, list.length - 1)];
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<EventWizardProvider>();
    if (prov.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final l10n = AppLocalizations.of(context)!;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final stepKey = prov.activeStepKey;
    final meta = _stepMetaForKey(stepKey, prov.isEventPassMode, isRtl, l10n);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (prov.currentStep > 0) {
            prov.prevStep();
          } else {
            _confirmExit();
          }
        }
      },
      child: WizardStepScaffold(
        currentStep: prov.currentStep,
        totalSteps: prov.totalSteps,
        title: meta['title']!,
        subtitle: meta['subtitle']!,
        content: _buildStepContent(stepKey, prov.isEventPassMode),
        primaryButtonLabel: '',
        onBackPressed: () {
          if (prov.currentStep > 0) {
            prov.prevStep();
          } else {
            _confirmExit();
          }
        },
      ),
    );
  }
}
