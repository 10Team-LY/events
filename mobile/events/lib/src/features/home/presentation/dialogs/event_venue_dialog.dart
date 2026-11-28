import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../venues/presentation/screens/venue_form_screen.dart';
import '../../data/models/event_summary_model.dart';
import '../../data/models/venue_model.dart';

class EventVenueDialog extends StatelessWidget {
  final EventSummaryModel event;

  const EventVenueDialog({super.key, required this.event});

  static Future<void> show(BuildContext context, EventSummaryModel event) {
    return showDialog(
      context: context,
      builder: (ctx) => EventVenueDialog(event: event),
    );
  }

  @override
  Widget build(BuildContext context) {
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

    final venue = event.venue;
    final venueName = venue?.name.isNotEmpty == true
        ? venue!.name
        : (event.venueName.isNotEmpty ? event.venueName : 'Venue TBD');
    final venueAddress = venue?.address.isNotEmpty == true
        ? venue!.address
        : (event.venueAddress.isNotEmpty
              ? event.venueAddress
              : 'No address provided');
    final mapsUrl = venue?.mapsUrl ?? '';
    final gates = venue?.gates ?? [];

    return Dialog(
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B6BF7).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFF8B6BF7),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venueName,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (venue?.city.isNotEmpty == true)
                        Text(
                          venue!.city,
                          style: TextStyle(color: textSecondary, fontSize: 13),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(color: borderCol, height: 1),
            const SizedBox(height: 16),
            Text(
              'Address',
              style: TextStyle(
                color: textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              venueAddress,
              style: TextStyle(color: textPrimary, fontSize: 14),
            ),
            if (gates.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Assigned Gates',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: gates.map((gate) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3A3B3C)
                          : const Color(0xFFF0F2F5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderCol),
                    ),
                    child: Text(
                      gate,
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Copy Address',
                    icon: Icons.copy_rounded,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: venueAddress));
                      AppToast.success(context, 'Address copied to clipboard');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Directions',
                    icon: Icons.directions_rounded,
                    onPressed: () async {
                      VenueModel? resolved = venue;
                      final vId = event.effectiveVenueId;
                      if (vId != null) {
                        try {
                          final db = context.read<AppDatabase?>();
                          final localVenue = await db?.getVenue(vId);
                          if (localVenue != null) {
                            resolved = VenueModel.fromLocal(localVenue);
                          }
                        } catch (_) {}
                      }
                      if (!context.mounted) return;
                      await ExternalLauncher.openDirections(
                        resolved?.latitude,
                        resolved?.longitude,
                        label: resolved?.name ?? venueName,
                        address: resolved?.address ?? venueAddress,
                        fallbackUrl: (resolved?.mapsUrl.isNotEmpty == true)
                            ? resolved!.mapsUrl
                            : (mapsUrl.isNotEmpty ? mapsUrl : null),
                        onEditVenueLocation: resolved != null
                            ? () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        VenueFormScreen(initialVenue: resolved),
                                  ),
                                );
                              }
                            : null,
                        context: context,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
