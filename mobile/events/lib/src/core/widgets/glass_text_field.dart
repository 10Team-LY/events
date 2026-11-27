// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show InputBorder, InputDecoration;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';

import '../theme/app_radius.dart';
import 'legacy_material_bridge.dart';

class GlassTextField extends StatelessWidget {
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
  final String? initialValue;
  final FocusNode? focusNode;
  final double blur;
  final double opacity;
  final bool borderless;
  final bool isCard;

  const GlassTextField({
    super.key,
    required this.name,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.initialValue,
    this.focusNode,
    this.blur = 8.0,
    this.opacity = 1.0,
    this.borderless = false,
    this.isCard =
        true, // By default, it renders as the elevated card from the design
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(AppRadius.defaultRadius);

    // 1. The Core Form Field
    final Widget textFieldWidget = LegacyMaterialBridge(
      child: FormBuilderTextField(
        name: name,
        initialValue: initialValue,
        focusNode: focusNode,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        enabled: enabled,
        cursorColor: const Color(0xFF7C3AED), // Evento purple cursor
        cursorWidth: 1.8,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1E293B), // Dark slate text
        ),
        decoration: legacy.InputDecoration(
          isDense: true,
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: Color(0xFF94A3B8), // Soft muted placeholder
          ),
          prefixIcon: prefixIcon != null
              ? Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    prefixIcon,
                    color: const Color(0xFF94A3B8),
                    size: 20,
                  ),
                )
              : null,
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          filled: false,
          contentPadding: EdgeInsets.zero,
          border: legacy.InputBorder.none,
          enabledBorder: legacy.InputBorder.none,
          focusedBorder: legacy.InputBorder.none,
          errorBorder: legacy.InputBorder.none,
          focusedErrorBorder: legacy.InputBorder.none,
          errorStyle: const TextStyle(
            height: 0,
            fontSize: 0,
            color: Colors.transparent,
          ),
        ),
      ),
    );

    // 2. Stacked Label + Input Field Layout
    Widget content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (labelText != null) ...[
                Text(
                  labelText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B), // Slate muted label
                  ),
                ),
                const SizedBox(height: 3),
              ],
              textFieldWidget,
            ],
          ),
        ),
        ?suffixIcon,
      ],
    );

    // 3. If nested inside another container / borderless mode
    if (borderless || !isCard) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: content,
      );
    }

    // 4. Standalone Elevated Card (matching the screenshot)
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B)
            : Colors.white.withValues(alpha: opacity),
        borderRadius: borderRadius,
        // Soft, diffused ambient drop shadow
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: content,
        ),
      ),
    );
  }
}
