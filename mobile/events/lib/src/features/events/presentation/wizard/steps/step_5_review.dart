import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/routing/app_router.dart';
import 'package:events/src/features/home/presentation/providers/navigation_provider.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/guests/data/models/table_model.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import '../widgets/invitation_placeholder_card.dart';

class Step5ReviewView extends StatefulWidget {
  final EventSummaryModel currentEvent;
  final ValueChanged<int> onJumpToStep;
  final VoidCallback onPublished;

  const Step5ReviewView({
    super.key,
    required this.currentEvent,
    required this.onJumpToStep,
    required this.onPublished,
  });

  @override
  State<Step5ReviewView> createState() => _Step5ReviewViewState();
}

class _Step5ReviewViewState extends State<Step5ReviewView> {
  bool _isLoading = true;
  bool _isPublishing = false;

  List<TableModel> _tables = [];
  List<GuestItemModel> _guests = [];
  List<Map<String, dynamic>> _staff = [];

  @override
  void initState() {
    super.initState();
    _loadSummaryData();
  }

  Future<void> _loadSummaryData() async {
    setState(() => _isLoading = true);
    try {
      final repo = context.read<EventsRepository>();
      final tablesFuture = repo.fetchTables(widget.currentEvent.id);
      final guestsFuture = repo.fetchGuests(eventId: widget.currentEvent.id, pageSize: 200);
      final staffFuture = repo.fetchStaffSuggestions(widget.currentEvent.id);

      final results = await Future.wait([tablesFuture, guestsFuture, staffFuture]);

      if (!mounted) return;

      setState(() {
        _tables = results[0] as List<TableModel>;
        _guests = (results[1] as PaginatedGuestsResult).guests;
        _staff = (results[2] as List<Map<String, dynamic>>)
            .where((s) => s['is_included'] == true || s['is_assigned'] == true)
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handlePublish() async {
    setState(() => _isPublishing = true);

    try {
      final repo = context.read<EventsRepository>();
      final publishResult = await repo.publishEvent(widget.currentEvent.id);

      if (!mounted) return;

      final EventSummaryModel publishedEvent = publishResult['event'] as EventSummaryModel;
      final warnings = publishResult['warnings'] as List<Map<String, dynamic>>? ?? [];

      _showSuccessDialog(publishedEvent, warnings);
    } on VenueConflictException catch (e) {
      if (!mounted) return;
      _showConflictDialog(e);
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isPublishing = false);
      }
    }
  }

  void _showConflictDialog(VenueConflictException e) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.warning),
            const SizedBox(width: 8),
            Text(
              isRtl ? 'تعارض في حجز القاعة' : 'Venue Conflict',
              style: TextStyle(color: colors.textPrimary),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e.message, style: TextStyle(color: colors.textPrimary, fontSize: 13)),
            if (e.nextAvailableSlots.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                isRtl ? 'الأوقات المتاحة التالية:' : 'Next available times:',
                style: TextStyle(color: colors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              ...e.nextAvailableSlots.map((s) => Text('• ${s['starts_at']}', style: TextStyle(color: colors.accent, fontSize: 12))),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onJumpToStep(0); // Jump back to step 1 to fix schedule
            },
            child: Text(isRtl ? 'تعديل الموعد' : 'Change Schedule'),
          ),
        ],
      ),
    );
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

  void _showSuccessDialog(EventSummaryModel event, List<Map<String, dynamic>> warnings) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.success.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_rounded, color: colors.success, size: 48),
            ),
            const SizedBox(height: 16),
            Text(
              isRtl ? 'تم نشر الفعالية بنجاح!' : 'Event Published!',
              style: AppTypography.headlineSm.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isRtl
                  ? 'فعاليتك "${event.title}" أصبحت منشورة وجاهزة الآن.'
                  : 'Your event "${event.title}" is now published and ready.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            if (warnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningContainer.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: warnings
                      .map((w) => Text(
                            '⚠️ ${w['message'] ?? w['code']}',
                            style: TextStyle(color: colors.warning, fontSize: 11),
                          ))
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            AppButton(
              label: isRtl ? 'الذهاب للفعالية' : 'Go to Event',
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onPublished();
                try {
                  context.read<NavigationProvider>().setIndex(1);
                } catch (_) {}
                // Replace the wizard route so popping from EventDetailsScreen returns to Events list
                context.pushReplacement('/events/${event.id}');
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onPublished();
                _safeExitToEvents();
              },
              child: Text(
                isRtl ? 'العودة للفعاليات' : 'Back to Events',
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final ev = widget.currentEvent;

    final totalPeople = _guests.fold<int>(0, (sum, g) => sum + g.totalPartySize);
    final seatedCount = _guests.where((g) => g.tableId != null).fold<int>(0, (sum, g) => sum + g.totalPartySize);
    final unseatedCount = (totalPeople - seatedCount).clamp(0, totalPeople);
    final venueCap = ev.venue?.capacity;
    final isOverCap = venueCap != null && totalPeople > venueCap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section 1: Details & Venue
        _buildSectionCard(
          title: isRtl ? 'تفاصيل الحدث والجدول الزمني' : 'Event Details & Schedule',
          stepIndex: 0,
          children: [
            _buildRow(isRtl ? 'العنوان' : 'Title', ev.title),
            _buildRow(
              isRtl ? 'التاريخ' : 'Date',
              '${ev.date.year}-${ev.date.month.toString().padLeft(2, '0')}-${ev.date.day.toString().padLeft(2, '0')}',
            ),
            if (ev.endsAt != null)
              _buildRow(
                isRtl ? 'المدة' : 'Duration',
                isRtl
                    ? '${ev.endsAt!.difference(ev.date).inHours} ساعات'
                    : '${ev.endsAt!.difference(ev.date).inHours} hours',
              ),
            _buildRow(
              isRtl ? 'القاعة / المكان' : 'Venue',
              ev.venueName.isNotEmpty ? ev.venueName : (isRtl ? 'غير محدد' : 'None specified'),
            ),
            if (ev.venue != null && ev.venue!.capacity != null)
              _buildRow(
                isRtl ? 'السعة' : 'Capacity',
                isRtl ? '${ev.venue!.capacity} مقعد' : '${ev.venue!.capacity} seats',
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Section 2: Team
        _buildSectionCard(
          title: isRtl ? 'فريق العمل المعين' : 'Assigned Team',
          stepIndex: 1,
          children: [
            _buildRow(
              isRtl ? 'إجمالي الموظفين' : 'Total Staff',
              isRtl ? '${_staff.length} موظف' : '${_staff.length} staff members',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Section 3: Guests
        _buildSectionCard(
          title: isRtl ? 'الضيوف والتأكيدات' : 'Guests & RSVPs',
          stepIndex: 2,
          children: [
            _buildRow(
              isRtl ? 'المدعوون' : 'Invited Guests',
              isRtl ? '${_guests.length} مدعو' : '${_guests.length} contacts',
            ),
            _buildRow(
              isRtl ? 'إجمالي الحضور' : 'Total People',
              isRtl ? '$totalPeople (مع المرافقين)' : '$totalPeople (incl. companions)',
            ),
            if (isOverCap)
              Text(
                isRtl
                    ? '⚠️ إجمالي الحضور يتجاوز سعة القاعة ($venueCap)'
                    : '⚠️ Total people exceed venue capacity ($venueCap)',
                style: TextStyle(color: colors.warning, fontSize: 12, fontWeight: FontWeight.w500),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Section 4: Tables & Seating
        _buildSectionCard(
          title: isRtl ? 'الطاولات وتوزيع الجلوس' : 'Tables & Seating',
          stepIndex: 3,
          children: [
            _buildRow(
              isRtl ? 'الطاولات' : 'Tables',
              isRtl ? '${_tables.length} طاولة تم إنشاؤها' : '${_tables.length} tables generated',
            ),
            _buildRow(
              isRtl ? 'الضيوف الموزعون' : 'Seated Guests',
              isRtl ? '$seatedCount / $totalPeople تم تسكينهم' : '$seatedCount / $totalPeople seated',
            ),
            if (unseatedCount > 0)
              Text(
                isRtl
                    ? '⚠️ $unseatedCount ضيف لم يتم توزيعهم بعد'
                    : '⚠️ $unseatedCount guests are not seated yet',
                style: TextStyle(color: colors.warning, fontSize: 12, fontWeight: FontWeight.w500),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Digital Invitations Placeholder Card
        const InvitationPlaceholderCard(),
        const SizedBox(height: 24),

        // Primary Publish Action
        AppButton(
          label: isRtl ? 'إنشاء ونشر الفعالية' : 'Create & Publish Event',
          isLoading: _isPublishing,
          onPressed: _handlePublish,
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required int stepIndex,
    required List<Widget> children,
  }) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTypography.bodyMd.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => widget.onJumpToStep(stepIndex),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  foregroundColor: colors.accent,
                ),
                child: Text(isRtl ? 'تعديل' : 'Edit', style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: colors.textSecondary, fontSize: 12)),
          Text(value, style: TextStyle(color: colors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
