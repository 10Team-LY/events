import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import 'package:events/src/features/home/data/models/event_summary_model.dart';
import 'package:events/src/features/guests/data/models/guest_model.dart';
import 'package:events/src/features/events/data/repositories/events_repository.dart';
import 'package:events/src/features/events/presentation/widgets/select_guests_sheet.dart';

class Step3GuestsView extends StatefulWidget {
  final EventSummaryModel currentEvent;
  final ValueChanged<EventSummaryModel> onEventUpdated;
  final VoidCallback onContinue;
  final VoidCallback onSkip;
  final VoidCallback onSaveDraftAndExit;

  const Step3GuestsView({
    super.key,
    required this.currentEvent,
    required this.onEventUpdated,
    required this.onContinue,
    required this.onSkip,
    required this.onSaveDraftAndExit,
  });

  @override
  State<Step3GuestsView> createState() => _Step3GuestsViewState();
}

class _Step3GuestsViewState extends State<Step3GuestsView> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<GuestItemModel> _guests = [];
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _loadGuests();
  }

  Future<void> _loadGuests() async {
    setState(() => _isLoading = true);
    try {
      final repo = context.read<EventsRepository>();
      final result = await repo.fetchGuests(
        eventId: widget.currentEvent.id,
        pageSize: 50,
      );

      if (!mounted) return;

      setState(() {
        _guests = result.guests;
        _totalCount = result.totalCount;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  int get _computedTotalPeople {
    return _guests.fold<int>(0, (sum, g) => sum + g.totalPartySize);
  }

  void _openSelectGuestsSheet({int initialTab = 0}) {
    final existingPhones = _guests.map((g) => g.phone).toSet();
    SelectGuestsSheet.show(
      context,
      eventId: widget.currentEvent.id,
      existingPhones: existingPhones,
      initialTab: initialTab,
      onGuestsAdded: _loadGuests,
    );
  }

  Future<void> _handleContinue() async {
    setState(() => _isSaving = true);
    try {
      final repo = context.read<EventsRepository>();
      final updated = await repo.updateEvent(widget.currentEvent.id, {
        'wizard_step': 4,
      });
      widget.onEventUpdated(updated);
      widget.onContinue();
    } catch (e) {
      if (mounted) {
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final venue = widget.currentEvent.venue;
    final capacity = venue?.capacity;
    final totalPeople = _computedTotalPeople;
    final isOverCapacity = capacity != null && totalPeople > capacity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Metric Cards
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? 'إجمالي الحضور' : 'Total People',
                      style: TextStyle(color: colors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$totalPeople',
                      style: AppTypography.headlineSm.copyWith(
                        color: isOverCapacity ? colors.warning : colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      isRtl ? 'مع المرافقين' : 'incl. companions',
                      style: TextStyle(color: colors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? 'المدعوون' : 'Invited Guests',
                      style: TextStyle(color: colors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_totalCount',
                      style: AppTypography.headlineSm.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      capacity != null
                          ? (isRtl ? 'سعة القاعة: $capacity' : 'Venue cap: $capacity')
                          : (isRtl ? 'بدون حد للقاعة' : 'No venue limit'),
                      style: TextStyle(color: colors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Capacity Warning Banner
        if (isOverCapacity) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.warningContainer.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.warning.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.warning, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isRtl
                        ? 'عدد الحضور ($totalPeople) يتجاوز سعة القاعة ($capacity). قد لا تتوفر مقاعد لبعض الضيوف.'
                        : 'Guest count ($totalPeople) exceeds venue capacity ($capacity). Some guests may not have seats.',
                    style: TextStyle(color: colors.warning, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Single Unified Guest Addition Action Button
        ElevatedButton.icon(
          onPressed: () => _openSelectGuestsSheet(initialTab: 0),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
          label: Text(
            isRtl ? 'إضافة وتحديد المدعوين للفعالية' : 'Add & Select Event Guests',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            isRtl
                ? 'يمكنك الاختيار من دليل الضيوف، المجموعات، أو استيراد من فعاليات سابقة'
                : 'Select from guest directory, groups, or import from past events',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textSecondary, fontSize: 11.5),
          ),
        ),
        const SizedBox(height: 16),

        // Guest List Preview
        Text(
          isRtl ? 'معاينة قائمة الضيوف (${_guests.length} معروض)' : 'Guest List Preview (${_guests.length} shown)',
          style: AppTypography.bodyMd.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),

        if (_isLoading) ...[
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          ),
        ] else if (_guests.isEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Icon(Icons.people_outline, size: 36, color: colors.textSecondary),
                const SizedBox(height: 8),
                Text(
                  isRtl ? 'لم تتم إضافة ضيوف بعد' : 'No guests added yet',
                  style: TextStyle(color: colors.textPrimary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  isRtl
                      ? 'أضف ضيوفاً من الدليل، أو اختر مجموعات جاهزة، أو أضف ضيفاً جديداً.'
                      : 'Add guests from your directory, select groups, or create a new guest.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ] else ...[
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: _guests.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: colors.border),
              itemBuilder: (context, index) {
                final guest = _guests[index];
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: colors.accent.withValues(alpha: 0.15),
                    child: Text(
                      guest.initials,
                      style: TextStyle(color: colors.accent, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    guest.name,
                    style: TextStyle(color: colors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    guest.phone,
                    style: TextStyle(color: colors.textSecondary, fontSize: 11),
                  ),
                  trailing: guest.allowedCompanions > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            '+${guest.allowedCompanions}',
                            style: TextStyle(color: colors.textSecondary, fontSize: 11),
                          ),
                        )
                      : null,
                );
              },
            ),
          ),
        ],

        const SizedBox(height: 24),

        // Primary & Secondary Actions
        AppButton(
          label: isRtl ? 'المتابعة إلى الطاولات' : 'Continue to Seating',
          isLoading: _isSaving,
          onPressed: _handleContinue,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: _isSaving ? null : widget.onSkip,
            child: Text(
              isRtl ? 'تخطي الآن' : 'Skip for now',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: _isSaving ? null : widget.onSaveDraftAndExit,
            child: Text(
              isRtl ? 'حفظ كمسودة وخروج' : 'Save draft & exit',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
