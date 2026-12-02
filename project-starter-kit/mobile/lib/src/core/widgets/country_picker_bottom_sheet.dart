import 'package:material_ui/material_ui.dart';

import 'package:events/src/core/models/country_code.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/utils/arabic_text_utils.dart';

/// Modal bottom sheet allowing users to select an international country calling code.
class CountryPickerBottomSheet extends StatefulWidget {
  final CountryCode selectedCountry;

  const CountryPickerBottomSheet({super.key, required this.selectedCountry});

  /// Displays the country picker modal and returns the chosen [CountryCode].
  static Future<CountryCode?> show(
    BuildContext context, {
    required CountryCode selectedCountry,
  }) {
    return showModalBottomSheet<CountryCode>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          CountryPickerBottomSheet(selectedCountry: selectedCountry),
    );
  }

  @override
  State<CountryPickerBottomSheet> createState() =>
      _CountryPickerBottomSheetState();
}

class _CountryPickerBottomSheetState extends State<CountryPickerBottomSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final normQuery = normalizeArabicText(_searchQuery.toLowerCase());
    final cleanDigitsQuery = _searchQuery.replaceAll(RegExp(r'[^\d]'), '');

    final filteredCountries = CountryCodes.all.where((c) {
      if (_searchQuery.isEmpty) return true;
      final normAr = normalizeArabicText(c.nameAr.toLowerCase());
      final normEn = c.nameEn.toLowerCase();
      final dial = c.dialCode.replaceAll('+', '');

      return normAr.contains(normQuery) ||
          normEn.contains(normQuery) ||
          dial.contains(cleanDigitsQuery);
    }).toList();

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          bottom: keyboardInset == 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header Title
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isArabic ? 'اختر الدولة' : 'Select Country',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: colors.textSecondary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: TextField(
                  controller: _searchCtrl,
                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث باسم الدولة أو رمز الاتصال...'
                        : 'Search country name or dial code...',
                    hintStyle: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: colors.textSecondary,
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () => _searchCtrl.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: colors.surfaceSunken,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 6),
              Divider(height: 1, color: colors.border),

              // Country List
              Expanded(
                child: filteredCountries.isEmpty
                    ? Center(
                        child: Text(
                          isArabic
                              ? 'لم يتم العثور على نتائج'
                              : 'No countries found',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        itemCount: filteredCountries.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: colors.border.withValues(alpha: 0.5),
                        ),
                        itemBuilder: (context, index) {
                          final country = filteredCountries[index];
                          final isSelected = country == widget.selectedCountry;

                          return InkWell(
                            onTap: () => Navigator.of(context).pop(country),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colors.accentContainer
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  // Flag
                                  Text(
                                    country.flag,
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                  const SizedBox(width: 14),

                                  // Country Name
                                  Expanded(
                                    child: Text(
                                      country.localizedName(context),
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? colors.accent
                                            : colors.textPrimary,
                                      ),
                                    ),
                                  ),

                                  // Dial Code
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      country.dialCode,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? colors.accent
                                            : colors.textSecondary,
                                      ),
                                    ),
                                  ),

                                  if (isSelected) ...[
                                    const SizedBox(width: 10),
                                    Icon(
                                      Icons.check_rounded,
                                      color: colors.accent,
                                      size: 18,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
