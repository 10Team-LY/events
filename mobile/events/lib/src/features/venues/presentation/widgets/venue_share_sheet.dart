import 'package:events/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../home/data/models/venue_model.dart';

class VenueShareSheet extends StatelessWidget {
  final VenueModel venue;

  const VenueShareSheet({super.key, required this.venue});

  static Future<void> show(BuildContext context, VenueModel venue) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => VenueShareSheet(venue: venue),
    );
  }

  String _formatShareText() {
    final buffer = StringBuffer();
    buffer.writeln('📍 ${venue.name}');
    if (venue.address.isNotEmpty) {
      if (venue.city.isNotEmpty) {
        buffer.writeln('${venue.address}, ${venue.city}');
      } else {
        buffer.writeln(venue.address);
      }
    }

    final url =
        venue.directionsUrlGoogle ??
        (venue.hasLocation
            ? 'https://maps.google.com/?q=${venue.latitude},${venue.longitude}'
            : null);

    if (url != null) {
      buffer.writeln();
      buffer.writeln('Directions: $url');
    }

    return buffer.toString().trim();
  }

  Future<void> _shareToWhatsApp(BuildContext context) async {
    final text = _formatShareText();
    final encoded = Uri.encodeComponent(text);
    final uri = Uri.parse('https://wa.me/?text=$encoded');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          AppToast.error(
            context,
            'WhatsApp is not installed or cannot be opened.',
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        AppToast.error(context, 'Error launching WhatsApp: $e');
      }
    }
  }

  Future<void> _launchExternalMap(
    BuildContext context,
    String? urlString,
  ) async {
    if (urlString == null || urlString.isEmpty) {
      AppToast.warning(context, 'Directions link unavailable for this venue.');
      return;
    }

    final uri = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          AppToast.error(context, 'Could not launch map app.');
        }
      }
    } catch (e) {
      if (context.mounted) AppToast.error(context, 'Error: $e');
    }
  }

  void _copyToClipboard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final text = _formatShareText();
    Clipboard.setData(ClipboardData(text: text));
    AppToast.success(context, l10n.directionsCopiedToast);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final googleUrl =
        venue.directionsUrlGoogle ??
        (venue.hasLocation
            ? 'https://www.google.com/maps/dir/?api=1&destination=${venue.latitude},${venue.longitude}'
            : null);
    final appleUrl =
        venue.directionsUrlApple ??
        (venue.hasLocation
            ? 'https://maps.apple.com/?daddr=${venue.latitude},${venue.longitude}'
            : null);
    final wazeUrl =
        venue.directionsUrlWaze ??
        (venue.hasLocation
            ? 'https://waze.com/ul?ll=${venue.latitude},${venue.longitude}&navigate=yes'
            : null);

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderCol)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentVenue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.share_location_rounded,
                  color: AppColors.accentVenue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.shareDirections,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      venue.name,
                      style: TextStyle(fontSize: 12, color: textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 1. WhatsApp One-Tap Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366), // WhatsApp Green
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.chat_rounded, size: 20),
            label: Text(
              l10n.shareViaWhatsApp,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            onPressed: () => _shareToWhatsApp(context),
          ),
          const SizedBox(height: 10),

          // 2. Copy Link Button
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: textPrimary,
              side: BorderSide(color: borderCol),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(l10n.copyDirectionsLink),
            onPressed: () => _copyToClipboard(context),
          ),
          const SizedBox(height: 16),

          // 3. Navigation Apps Row (Google, Apple, Waze)
          if (venue.hasLocation) ...[
            Text(
              l10n.openInNavApp,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: textSecondary,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: borderCol),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(
                      Icons.map_rounded,
                      size: 16,
                      color: Color(0xFF4285F4),
                    ),
                    label: Text(
                      'Google',
                      style: TextStyle(color: textPrimary, fontSize: 12),
                    ),
                    onPressed: () => _launchExternalMap(context, googleUrl),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: borderCol),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(
                      Icons.navigation_rounded,
                      size: 16,
                      color: Color(0xFF8B6BF7),
                    ),
                    label: Text(
                      'Apple',
                      style: TextStyle(color: textPrimary, fontSize: 12),
                    ),
                    onPressed: () => _launchExternalMap(context, appleUrl),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: borderCol),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(
                      Icons.directions_car_rounded,
                      size: 16,
                      color: Color(0xFF33CCFF),
                    ),
                    label: Text(
                      'Waze',
                      style: TextStyle(color: textPrimary, fontSize: 12),
                    ),
                    onPressed: () => _launchExternalMap(context, wazeUrl),
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.amber,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No coordinates set for this venue. Set location on map to enable GPS directions.',
                      style: TextStyle(fontSize: 11, color: Colors.amber),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

