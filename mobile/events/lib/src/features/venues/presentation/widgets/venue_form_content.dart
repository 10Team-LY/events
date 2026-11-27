import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import 'venue_map_picker.dart';

/// Unified, reusable venue form fields component.
/// Used identically in:
/// 1. [VenueFormScreen] (Venues Hub create & edit screen)
/// 2. [OrganizerOnboardingWizardScreen] (Step 1: Venue Setup)
/// 3. [CreateVenueDialog] (Dashboard inline venue creation modal)
///
/// Ensures single-source-of-truth field layout, styling, and bilingual localization.
class VenueFormContent extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController cityController;
  final TextEditingController capacityController;
  final TextEditingController addressController;
  final TextEditingController phoneController;
  final TextEditingController? descriptionController;
  final double? initialLatitude;
  final double? initialLongitude;
  final void Function({
    required double latitude,
    required double longitude,
    required String source,
    String? placeId,
    String? mapsSourceUrl,
  })
  onLocationSelected;

  const VenueFormContent({
    super.key,
    required this.nameController,
    required this.cityController,
    required this.capacityController,
    required this.addressController,
    required this.phoneController,
    this.descriptionController,
    this.initialLatitude,
    this.initialLongitude,
    required this.onLocationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Venue / Hall Name
        Text(
          l10n.venueHallNameLabel,
          style: TextStyle(
            color: textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        AppTextField(
          name: 'venue_name',
          controller: nameController,
          hintText: l10n.venueHallNameHint,
          prefixIcon: Icons.business_rounded,
        ),
        const SizedBox(height: 14),

        // 2. City & Capacity Row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.cityLabel,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AppTextField(
                    name: 'venue_city',
                    controller: cityController,
                    hintText: l10n.cityHint,
                    prefixIcon: Icons.location_city_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.capacityLabel,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AppTextField(
                    name: 'venue_capacity',
                    controller: capacityController,
                    hintText: l10n.capacityHint,
                    prefixIcon: Icons.groups_rounded,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. Street Address
        Text(
          l10n.streetAddressLabel,
          style: TextStyle(
            color: textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        AppTextField(
          name: 'venue_address',
          controller: addressController,
          hintText: l10n.streetAddressHint,
          prefixIcon: Icons.location_on_rounded,
        ),
        const SizedBox(height: 14),

        // 4. Contact Phone
        Text(
          l10n.contactPhoneOptional,
          style: TextStyle(
            color: textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        AppPhoneField(
          initialValue: phoneController.text.isNotEmpty
              ? phoneController.text
              : null,
          hintText: '09xxxxxxxx',
          onChanged: (full) {
            phoneController.text = full;
          },
        ),
        const SizedBox(height: 14),

        // 5. Description (Optional)
        if (descriptionController != null) ...[
          Text(
            l10n.venueFormDescription,
            style: TextStyle(
              color: textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          AppTextField(
            name: 'venue_description',
            controller: descriptionController!,
            hintText: l10n.venueFormDescriptionHint,
            prefixIcon: Icons.notes_rounded,
            maxLines: 3,
          ),
          const SizedBox(height: 18),
        ] else
          const SizedBox(height: 4),

        // 6. Interactive Map Location Picker
        Text(
          l10n.venueFormLocation,
          style: TextStyle(
            color: textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        VenueMapPicker(
          initialLatitude: initialLatitude,
          initialLongitude: initialLongitude,
          onLocationSelected: onLocationSelected,
        ),
      ],
    );
  }
}
