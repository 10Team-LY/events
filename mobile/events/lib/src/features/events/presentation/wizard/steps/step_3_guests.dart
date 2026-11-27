import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/features/events/presentation/wizard/providers/event_wizard_provider.dart';
import 'package:events/src/features/events/presentation/widgets/select_guests_sheet.dart';
import 'package:events/src/features/venues/presentation/providers/venues_provider.dart';

class Step3GuestsView extends StatelessWidget {
  final VoidCallback onSaveDraftAndExit;

  const Step3GuestsView({super.key, required this.onSaveDraftAndExit});

  void _openSelectGuestsSheet(BuildContext context) {
    final prov = context.read<EventWizardProvider>();
    final existingPhones = prov.payload.guests
        .map((g) => g.snapshotPhone)
        .toSet();

    SelectGuestsSheet.show(
      context,
      eventId: 0,
      existingPhones: existingPhones,
      onDraftGuestsSelected: (newGuests) {
        prov.addGuests(newGuests);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final prov = context.watch<EventWizardProvider>();
    final guests = prov.payload.guests;

    // Resolve venue capacity from VenuesProvider
    final venuesProv = context.watch<VenuesProvider>();
    final venue = venuesProv.allVenues
        .where((v) => v.id == prov.payload.venueId)
        .firstOrNull;
    final capacity = venue?.capacity;

    final totalParties = guests.length;
    final totalCompanions = guests.fold<int>(
      0,
      (sum, g) => sum + g.allowedCompanions,
    );
    final totalPeople = totalParties + totalCompanions;
    final isOverCapacity = capacity != null && totalPeople > capacity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Metric Cards
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  children: [
                    Text(
                      '$totalParties',
                      style: AppTypography.headlineMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isRtl ? 'المدعوون الأساسيون' : 'Primary Guests',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 11.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  children: [
                    Text(
                      '$totalPeople',
                      style: AppTypography.headlineMd.copyWith(
                        color: isOverCapacity ? colors.danger : colors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isRtl ? 'إجمالي الحضور المتوقع' : 'Total Expected Heads',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 11.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Capacity Progress Alert
        if (capacity != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isOverCapacity
                  ? colors.danger.withValues(alpha: 0.1)
                  : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isOverCapacity ? colors.danger : colors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isOverCapacity
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline,
                  color: isOverCapacity ? colors.danger : colors.accent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isRtl
                        ? (isOverCapacity
                              ? 'تحذير: إجمالي الحضور ($totalPeople) يتجاوز سعة القاعة ($capacity) بمقدار ${totalPeople - capacity} شخص.'
                              : 'سعة القاعة: $capacity شخص. المتبقي: ${capacity - totalPeople} مكان.')
                        : (isOverCapacity
                              ? 'Warning: Total guests ($totalPeople) exceeds venue capacity ($capacity) by ${totalPeople - capacity}.'
                              : 'Venue capacity: $capacity. Remaining: ${capacity - totalPeople} seats.'),
                    style: TextStyle(
                      color: isOverCapacity
                          ? colors.danger
                          : colors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: isOverCapacity
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Header with Add Guests Button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isRtl
                  ? 'قائمة المدعوين ($totalParties)'
                  : 'Guest List ($totalParties)',
              style: AppTypography.bodyMd.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: () => _openSelectGuestsSheet(context),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: Text(isRtl ? 'إضافة ضيوف' : 'Add Guests'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: colors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Guests list or empty state
        if (guests.isEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.group_outlined,
                  size: 40,
                  color: colors.textSecondary,
                ),
                const SizedBox(height: 8),
                Text(
                  isRtl ? 'لم تتم إضافة أي ضيوف بعد' : 'No guests added yet',
                  style: AppTypography.bodyMd.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isRtl
                      ? 'أضف ضيوفاً من دليلك، المجموعات، أو استيراد جهات الاتصال.'
                      : 'Add guests from your directory, groups, or phone contacts.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: isRtl ? 'إضافة ضيوف' : 'Add Guests',
                  onPressed: () => _openSelectGuestsSheet(context),
                ),
              ],
            ),
          ),
        ] else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: guests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (ctx, idx) {
              final g = guests[idx];
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: colors.accent.withValues(alpha: 0.15),
                      child: Text(
                        g.snapshotName.isNotEmpty
                            ? g.snapshotName[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: colors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  g.snapshotName,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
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
                                    color: colors.accent.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '+${g.allowedCompanions}',
                                    style: TextStyle(
                                      color: colors.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            g.snapshotPhone,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: colors.textSecondary,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => prov.removeGuest(g.clientKey),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        const SizedBox(height: 24),

        // Navigation
        AppButton(
          label: isRtl ? 'المتابعة إلى الطاولات' : 'Continue to Seating',
          onPressed: () => prov.nextStep(),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => prov.nextStep(),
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
            onPressed: () async {
              await prov.saveDraftNow();
              onSaveDraftAndExit();
            },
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
