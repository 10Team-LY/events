import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
import '../theme/app_radius.dart';
import '../theme/app_typography.dart';

class AppOtpField extends StatelessWidget {
  final int length;
  final void Function(String) onCompleted;
  final void Function(String)? onChanged;
  final bool hasError;
  final bool autofocus;

  const AppOtpField({
    super.key,
    this.length = 6,
    required this.onCompleted,
    this.onChanged,
    this.hasError = false,
    this.autofocus = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    final defaultPinTheme = PinTheme(
      width: 52,
      height: 60,
      textStyle: AppTypography.headlineSm.copyWith(color: colorScheme.onSurface),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
        border: Border.all(color: hasError ? colorScheme.error : colorScheme.outlineVariant, width: 1.5),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: hasError ? colorScheme.error : colorScheme.primary, width: 2),
    );

    final submittedPinTheme = defaultPinTheme.copyDecorationWith(
      color: colorScheme.surfaceContainerLowest,
    );

    return Pinput(
      length: length,
      defaultPinTheme: defaultPinTheme,
      focusedPinTheme: focusedPinTheme,
      submittedPinTheme: submittedPinTheme,
      errorPinTheme: defaultPinTheme.copyDecorationWith(
        border: Border.all(color: colorScheme.error, width: 2),
      ),
      pinputAutovalidateMode: PinputAutovalidateMode.onSubmit,
      showCursor: true,
      cursor: Container(
        width: 2,
        height: 24,
        color: colorScheme.primary,
      ),
      autofocus: autofocus,
      onCompleted: onCompleted,
      onChanged: onChanged,
      // Enable SMS autofill (default behavior in pinput handles this usually)
    );
  }
}
