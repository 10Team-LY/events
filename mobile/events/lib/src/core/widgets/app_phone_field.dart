import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:events/src/core/models/country_code.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/utils/phone_normalizer.dart';
import 'country_picker_bottom_sheet.dart';

/// A production-ready, international phone number input field with country flag & prefix selector.
/// Default country is Libya (+218).
/// Emits full E.164 international phone number (e.g. `+218927633595`).
class AppPhoneField extends StatefulWidget {
  final String? initialValue;
  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final String? helperText;
  final bool readOnly;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<CountryCode>? onCountryChanged;
  final FormFieldValidator<String>? validator;
  final CountryCode defaultCountry;

  const AppPhoneField({
    super.key,
    this.initialValue,
    this.controller,
    this.labelText,
    this.hintText,
    this.helperText,
    this.readOnly = false,
    this.enabled = true,
    this.onChanged,
    this.onCountryChanged,
    this.validator,
    this.defaultCountry = CountryCodes.defaultCountry,
  });

  @override
  State<AppPhoneField> createState() => _AppPhoneFieldState();
}

class _AppPhoneFieldState extends State<AppPhoneField> {
  late CountryCode _selectedCountry;
  late TextEditingController _nationalNumberCtrl;
  bool _internalCtrlCreated = false;

  @override
  void initState() {
    super.initState();

    final initial = widget.initialValue;
    if (initial != null && initial.isNotEmpty) {
      final parsed = CountryCodes.extractCountry(
        initial,
        fallback: widget.defaultCountry,
      );
      _selectedCountry = parsed.country;
      _nationalNumberCtrl = TextEditingController(text: parsed.nationalNumber);
      _internalCtrlCreated = true;
    } else if (widget.controller != null) {
      _selectedCountry = widget.defaultCountry;
      _nationalNumberCtrl = widget.controller!;
    } else {
      _selectedCountry = widget.defaultCountry;
      _nationalNumberCtrl = TextEditingController();
      _internalCtrlCreated = true;
    }

    _nationalNumberCtrl.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant AppPhoneField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != null) {
      final parsed = CountryCodes.extractCountry(
        widget.initialValue,
        fallback: widget.defaultCountry,
      );
      _selectedCountry = parsed.country;
      if (_nationalNumberCtrl.text != parsed.nationalNumber) {
        _nationalNumberCtrl.text = parsed.nationalNumber;
      }
    }
  }

  @override
  void dispose() {
    _nationalNumberCtrl.removeListener(_onTextChanged);
    if (_internalCtrlCreated) {
      _nationalNumberCtrl.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    final text = _nationalNumberCtrl.text;

    // Check if the user pasted a full international number with + or 00
    if (text.startsWith('+') || text.startsWith('00')) {
      final parsed = CountryCodes.extractCountry(
        text,
        fallback: _selectedCountry,
      );
      if (parsed.country != _selectedCountry || parsed.nationalNumber != text) {
        setState(() {
          _selectedCountry = parsed.country;
        });
        _nationalNumberCtrl.text = parsed.nationalNumber;
        _nationalNumberCtrl.selection = TextSelection.collapsed(
          offset: parsed.nationalNumber.length,
        );
        widget.onCountryChanged?.call(_selectedCountry);
        return;
      }
    }

    widget.onChanged?.call(fullE164Number);
  }

  /// Calculates the full normalized E.164 phone number (e.g. `+218927633595`).
  String get fullE164Number {
    final rawDigits = PhoneNormalizer.normalizeDigits(
      _nationalNumberCtrl.text.trim(),
    );
    if (rawDigits.isEmpty) return '';

    // Strip domestic leading '0' (e.g. 0927633595 -> 927633595)
    String national = rawDigits;
    if (national.startsWith('0')) {
      national = national.substring(1);
    }

    return '${_selectedCountry.dialCode}$national';
  }

  Future<void> _openCountryPicker() async {
    if (widget.readOnly || !widget.enabled) return;

    final chosen = await CountryPickerBottomSheet.show(
      context,
      selectedCountry: _selectedCountry,
    );

    if (chosen != null && chosen != _selectedCountry && mounted) {
      setState(() => _selectedCountry = chosen);
      widget.onCountryChanged?.call(chosen);
      widget.onChanged?.call(fullE164Number);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isInteractive = widget.enabled && !widget.readOnly;

    final effectiveFillColor = isInteractive
        ? colors.surfaceSunken
        : colors.surfaceRaised;
    final defaultHint =
        widget.hintText ??
        (_selectedCountry.isoCode == 'LY'
            ? '09xxxxxxxx'
            : _selectedCountry.example);

    return FormField<String>(
      initialValue: fullE164Number,
      validator: (val) {
        if (widget.validator != null) {
          return widget.validator!(fullE164Number);
        }
        return null;
      },
      builder: (fieldState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.labelText != null) ...[
              Text(
                widget.labelText!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isInteractive
                      ? colors.textPrimary
                      : colors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Input Container with Country Prefix + National Number
            Container(
              decoration: BoxDecoration(
                color: effectiveFillColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: fieldState.hasError
                      ? colors.danger
                      : isInteractive
                      ? colors.border
                      : colors.borderStrong.withValues(alpha: 0.3),
                  width: fieldState.hasError ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  // Country Selector Button
                  InkWell(
                    onTap: isInteractive ? _openCountryPicker : null,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedCountry.flag,
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 6),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              _selectedCountry.dialCode,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isInteractive
                                    ? colors.textPrimary
                                    : colors.textSecondary,
                              ),
                            ),
                          ),
                          if (isInteractive) ...[
                            const SizedBox(width: 2),
                            Icon(
                              Icons.arrow_drop_down_rounded,
                              size: 20,
                              color: colors.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Divider
                  Container(
                    width: 1,
                    height: 24,
                    color: colors.border,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),

                  // National Number Field
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextField(
                        controller: _nationalNumberCtrl,
                        readOnly: widget.readOnly,
                        enabled: widget.enabled,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[\d\s\-\+\(\)]'),
                          ),
                        ],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isInteractive
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                        decoration: InputDecoration(
                          hintText: defaultHint,
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary.withValues(alpha: 0.7),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Helper / Error Text
            if (fieldState.hasError) ...[
              const SizedBox(height: 4),
              Text(
                fieldState.errorText!,
                style: TextStyle(fontSize: 11.5, color: colors.danger),
              ),
            ] else if (widget.helperText != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.helperText!,
                style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
              ),
            ],
          ],
        );
      },
    );
  }
}
