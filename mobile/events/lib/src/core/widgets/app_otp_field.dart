import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';
import '../theme/app_radius.dart';
import '../theme/app_typography.dart';
import 'legacy_material_bridge.dart';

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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    final pinBg = isDark ? const Color(0xFF3A3B3C) : const Color(0xFFF0F2F5);
    final pinBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final pinText = isDark ? const Color(0xFFE4E6EB) : const Color(0xFF050505);

    final defaultPinTheme = PinTheme(
      width: 52,
      height: 60,
      textStyle: AppTypography.headlineSm.copyWith(color: pinText),
      decoration: BoxDecoration(
        color: pinBg,
        borderRadius: BorderRadius.circular(AppRadius.defaultRadius),
        border: Border.all(
          color: hasError ? colorScheme.error : pinBorder,
          width: 1.5,
        ),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(
        color: hasError ? colorScheme.error : colorScheme.primary,
        width: 2,
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyDecorationWith(color: pinBg);

    return LegacyMaterialBridge(
      child: Pinput(
        length: length,
        defaultPinTheme: defaultPinTheme,
        focusedPinTheme: focusedPinTheme,
        submittedPinTheme: submittedPinTheme,
        errorPinTheme: defaultPinTheme.copyDecorationWith(
          border: Border.all(color: colorScheme.error, width: 2),
        ),
        pinputAutovalidateMode: PinputAutovalidateMode.onSubmit,
        showCursor: true,
        cursor: Container(width: 2, height: 24, color: colorScheme.primary),
        autofocus: autofocus,
        onCompleted: onCompleted,
        onChanged: onChanged,
        // Enable SMS autofill (default behavior in pinput handles this usually)
      ),
    );
  }
}
