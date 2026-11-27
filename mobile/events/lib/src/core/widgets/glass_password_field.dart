// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show InputBorder, InputDecoration;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';

import '../theme/app_radius.dart';
import 'legacy_material_bridge.dart';

class GlassPasswordField extends StatefulWidget {
  final String name;
  final String? labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final String? Function(String?)? validator;
  final void Function(String?)? onChanged;
  final void Function(String?)? onSubmitted;
  final bool enabled;
  final FocusNode? focusNode;
  final double blur;
  final double opacity;
  final bool borderless;
  final bool isCard;

  const GlassPasswordField({
    super.key,
    required this.name,
    this.labelText = 'Password',
    this.hintText = '•••••••••',
    this.prefixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.focusNode,
    this.blur = 8.0,
    this.opacity = 1.0,
    this.borderless = false,
    this.isCard =
        true, // By default, it renders as the elevated card from the design
  });

  @override
  State<GlassPasswordField> createState() => _GlassPasswordFieldState();
}

class _GlassPasswordFieldState extends State<GlassPasswordField> {
  bool _obscureText = true;

  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(AppRadius.defaultRadius);

    // 1. The Core Form Field
    final Widget textFieldWidget = LegacyMaterialBridge(
      child: FormBuilderTextField(
        name: widget.name,
        focusNode: widget.focusNode,
        obscureText: _obscureText,
        keyboardType: TextInputType.visiblePassword,
        validator: widget.validator,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        enabled: widget.enabled,
        cursorColor: const Color(0xFF7C3AED), // Evento purple cursor
        cursorWidth: 1.8,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF1E293B), // Dark slate text
          letterSpacing: _obscureText ? 2.5 : 0.0, // Spaced dots when masked
        ),
        decoration: legacy.InputDecoration(
          isDense: true,
          hintText: widget.hintText,
          hintStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: Color(0xFF94A3B8), // Soft muted placeholder
            letterSpacing: 2.0,
          ),
          prefixIcon: widget.prefixIcon != null
              ? Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    widget.prefixIcon,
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

    // 2. Stacked Label + Field + Visibility Icon Layout
    Widget content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.labelText != null) ...[
                Text(
                  widget.labelText!,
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
        IconButton(
          icon: Icon(
            _obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: const Color(0xFF94A3B8),
            size: 20,
          ),
          splashRadius: 18,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          onPressed: _toggleVisibility,
        ),
      ],
    );

    // 3. When nested inside another container / borderless mode
    if (widget.borderless || !widget.isCard) {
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
            : Colors.white.withValues(alpha: widget.opacity),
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
