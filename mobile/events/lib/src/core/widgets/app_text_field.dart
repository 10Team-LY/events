// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as legacy
    show InputDecoration, OutlineInputBorder;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_typography.dart';
import 'legacy_material_bridge.dart';

class AppTextField extends StatelessWidget {
  final String name;
  final String? labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final void Function(String?)? onChanged;
  final void Function(String?)? onSubmitted;
  final bool enabled;
  final bool readOnly;
  final String? initialValue;
  final FocusNode? focusNode;
  final TextEditingController? controller;
  final int maxLines;
  final int? maxLength;
  final String? helperText;

  const AppTextField({
    super.key,
    required this.name,
    this.labelText,
    this.hintText,
    this.helperText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.readOnly = false,
    this.initialValue,
    this.focusNode,
    this.controller,
    this.maxLines = 1,
    this.maxLength,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isInteractive = enabled && !readOnly;

    final effectiveFillColor = isInteractive
        ? colors.surfaceRaised
        : colors.surfaceSunken;

    final effectiveBorderColor = colors.border;

    // Disabled and read-only text must meet text contrast (>= 4.5:1 for body text)
    // #B0B3B8 on #1E1F22 in dark mode = 7.2:1 contrast ratio (exceeds WCAG AA 4.5:1)
    final effectiveTextColor = isInteractive
        ? colors.textPrimary
        : colors.textSecondary;

    final effectiveMutedColor = colors.textSecondary;
    final effectivePrimary = colors.accent;

    final radiusBorder = BorderRadius.circular(AppRadius.defaultRadius);

    return LegacyMaterialBridge(
      child: FormBuilderTextField(
        name: name,
        controller: controller,
        initialValue: initialValue,
        focusNode: focusNode,
        obscureText: obscureText,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        validator: validator,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        enabled: enabled,
        readOnly: readOnly,
        style: AppTypography.bodyMd.copyWith(color: effectiveTextColor),
        cursorColor: effectivePrimary,
        decoration: legacy.InputDecoration(
          labelText: labelText,
          hintText: hintText,
          helperText: helperText,
          helperMaxLines: 2,
          helperStyle: AppTypography.bodySm.copyWith(color: effectiveMutedColor),
          errorStyle: AppTypography.bodySm.copyWith(color: colors.danger),
          hintStyle: AppTypography.bodyMd.copyWith(color: effectiveMutedColor),
          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, color: effectiveMutedColor, size: 20)
              : null,
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: effectiveFillColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: legacy.OutlineInputBorder(
            borderRadius: radiusBorder,
            borderSide: BorderSide(color: effectiveBorderColor, width: 1.0),
          ),
          enabledBorder: legacy.OutlineInputBorder(
            borderRadius: radiusBorder,
            borderSide: BorderSide(color: effectiveBorderColor, width: 1.0),
          ),
          disabledBorder: legacy.OutlineInputBorder(
            borderRadius: radiusBorder,
            borderSide: BorderSide(color: effectiveBorderColor, width: 1.0),
          ),
          focusedBorder: legacy.OutlineInputBorder(
            borderRadius: radiusBorder,
            borderSide: BorderSide(color: effectivePrimary, width: 1.5),
          ),
          errorBorder: legacy.OutlineInputBorder(
            borderRadius: radiusBorder,
            borderSide: BorderSide(color: colors.danger, width: 1.5),
          ),
          focusedErrorBorder: legacy.OutlineInputBorder(
            borderRadius: radiusBorder,
            borderSide: BorderSide(color: colors.danger, width: 1.5),
          ),
          labelStyle: AppTypography.bodyMd.copyWith(color: effectiveMutedColor),
          floatingLabelStyle: AppTypography.bodyMd.copyWith(
            color: effectivePrimary,
          ),
        ),
      ),
    );
  }
}
