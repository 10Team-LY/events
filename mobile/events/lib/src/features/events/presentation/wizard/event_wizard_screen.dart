import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/core/widgets/wizard_step_scaffold.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/routing/app_router.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_1_details.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_2_team.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_3_guests.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_4_seating.dart';
import 'package:events/src/features/events/presentation/wizard/steps/step_5_review.dart';

class EventWizardScreen extends StatefulWidget {
  final int? eventId;
  final int? initialVenueId;
  final DateTime? initialDate;
  final TimeOfDay? initialStartTime;
  final Duration? initialDuration;
  final bool fromCalendar;

  const EventWizardScreen({
    super.key,
    this.eventId,
    this.initialVenueId,
    this.initialDate,
    this.initialStartTime,
    this.initialDuration,
    this.fromCalendar = false,
  });

  static Future<void> push(BuildContext context, {int? eventId}) {
    if (eventId != null) {
      return context.push('/events/$eventId/setup');
    }
    return context.push('/events/new');
  }

  @override
  State<EventWizardScreen> createState() => _EventWizardScreenState();
}

class _EventWizardScreenState extends State<EventWizardScreen> {
  int _currentStep = 0;
  EventSummaryModel? _currentEvent;
  bool _isLoading = false;

  static const List<Map<String, String>> _stepsMetadataEn = [
    {
      'title': 'Event Details & Schedule',
      'subtitle': 'Specify event title, venue, and time window with conflict prevention.',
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

  @override
  void initState() {
    super.initState();
    if (widget.eventId != null) {
      _loadDraftEvent(widget.eventId!);
    }
  }

  Future<void> _loadDraftEvent(int eventId) async {
    setState(() => _isLoading = true);
    try {
      final repo = context.read<EventsRepository>();
      final ev = await repo.fetchEvent(eventId);
      if (mounted) {
        setState(() {
          _currentEvent = ev;
          // Step from backend is 1-indexed (1..5)
          _currentStep = (ev.wizardStep - 1).clamp(0, 4);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  void _onDraftSaved(EventSummaryModel event) {
    setState(() => _currentEvent = event);
  }

  void _nextStep() {
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      _confirmExit();
    }
  }

  void _jumpToStep(int step) {
    setState(() => _currentStep = step.clamp(0, 4));
  }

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
              ? 'سيتم حفظ تقدم المسودة تلقائياً، يمكنك استئناف هذا الإعداد في أي وقت.'
              : 'Any saved draft progress will be preserved. You can resume this setup anytime.',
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
      context.go(RouteNames.authGate);
    }
  }

  Widget _buildStepContent() {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    if (_currentStep == 0) {
      return Step1DetailsView(
        initialEvent: _currentEvent,
        initialVenueId: widget.initialVenueId,
        initialDate: widget.initialDate,
        initialStartTime: widget.initialStartTime,
        initialDuration: widget.initialDuration,
        fromCalendar: widget.fromCalendar,
        onDraftSaved: _onDraftSaved,
        onContinue: _nextStep,
        onSaveDraftAndExit: _safeExitToEvents,
      );
    }

    final ev = _currentEvent;
    if (ev == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                isRtl ? 'يرجى إكمال الخطوة الأولى أولاً.' : 'Please complete step 1 first.',
                style: TextStyle(color: context.colors.textSecondary),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => setState(() => _currentStep = 0),
                child: Text(isRtl ? 'الانتقال للخطوة 1' : 'Go to Step 1'),
              ),
            ],
          ),
        ),
      );
    }

    switch (_currentStep) {
      case 1:
        return Step2TeamView(
          currentEvent: ev,
          onEventUpdated: _onDraftSaved,
          onContinue: _nextStep,
          onSkip: _nextStep,
          onSaveDraftAndExit: _safeExitToEvents,
        );
      case 2:
        return Step3GuestsView(
          currentEvent: ev,
          onEventUpdated: _onDraftSaved,
          onContinue: _nextStep,
          onSkip: _nextStep,
          onSaveDraftAndExit: _safeExitToEvents,
        );
      case 3:
        return Step4SeatingView(
          currentEvent: ev,
          onEventUpdated: _onDraftSaved,
          onContinue: _nextStep,
          onSkip: _nextStep,
          onSaveDraftAndExit: _safeExitToEvents,
          onGoBackToGuests: () => setState(() => _currentStep = 2),
        );
      case 4:
        return Step5ReviewView(
          currentEvent: ev,
          onJumpToStep: _jumpToStep,
          onPublished: _safeExitToEvents,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final metaList = isRtl ? _stepsMetadataAr : _stepsMetadataEn;
    final meta = metaList[_currentStep];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _prevStep();
      },
      child: WizardStepScaffold(
        currentStep: _currentStep,
        totalSteps: 5,
        title: meta['title']!,
        subtitle: meta['subtitle']!,
        content: _buildStepContent(),
        primaryButtonLabel: '', // Managed within step widgets
        onBackPressed: _prevStep,
      ),
    );
  }
}
