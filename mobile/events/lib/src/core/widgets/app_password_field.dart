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

class AppPasswordField extends StatefulWidget {
  final String name;
  final String? labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final String? Function(String?)? validator;
  final void Function(String?)? onChanged;
  final void Function(String?)? onSubmitted;
  final bool enabled;
  final FocusNode? focusNode;

  const AppPasswordField({
    super.key,
    required this.name,
    this.labelText = 'Password',
    this.hintText,
    this.prefixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.focusNode,
  });

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  bool _obscureText = true;

  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final effectiveFillColor = isDark
        ? AppColors.darkSurfaceElevated
        : AppColors.lightSurfaceElevated;

    final effectiveBorderColor = isDark
        ? AppColors.darkBorder
        : AppColors.lightBorder;

    final effectiveTextColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;

    final effectiveMutedColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final effectivePrimary = colorScheme.primary;

    return LegacyMaterialBridge(
      child: FormBuilderTextField(
        name: widget.name,
        focusNode: widget.focusNode,
        obscureText: _obscureText,
        keyboardType: TextInputType.visiblePassword,
        validator: widget.validator,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        enabled: widget.enabled,
        style: AppTypography.bodyMd.copyWith(color: effectiveTextColor),
        cursorColor: effectivePrimary,
        decoration: legacy.InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          hintStyle: AppTypography.bodyMd.copyWith(color: effectiveMutedColor),
          prefixIcon: widget.prefixIcon != null
              ? Icon(widget.prefixIcon, color: effectiveMutedColor, size: 20)
              : null,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureText
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: effectiveMutedColor,
              size: 20,
            ),
            onPressed: _toggleVisibility,
          ),
          filled: true,
          fillColor: effectiveFillColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: legacy.OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
            borderSide: BorderSide(color: effectiveBorderColor, width: 1.0),
          ),
          enabledBorder: legacy.OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
            borderSide: BorderSide(color: effectiveBorderColor, width: 1.0),
          ),
          focusedBorder: legacy.OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
            borderSide: BorderSide(color: effectivePrimary, width: 1.5),
          ),
          errorBorder: legacy.OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
            borderSide: const BorderSide(color: AppColors.error, width: 1.5),
          ),
          focusedErrorBorder: legacy.OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
            borderSide: const BorderSide(color: AppColors.error, width: 2),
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
