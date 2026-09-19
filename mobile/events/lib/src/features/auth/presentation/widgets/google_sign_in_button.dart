import 'package:events/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class GoogleSignInButton extends StatelessWidget {
  final double height;
  final double borderRadius;

  const GoogleSignInButton({
    super.key,
    this.height = 54.0,
    this.borderRadius = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final radius = BorderRadius.circular(borderRadius);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: radius,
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
      child: OutlinedButton(
        onPressed: () {
          // TODO: implement Google OAuth2
        },
        style: OutlinedButton.styleFrom(
          minimumSize: Size(double.infinity, height),
          shape: RoundedRectangleBorder(borderRadius: radius),
          backgroundColor:
              Colors.transparent, // Background handled by container
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFF1F5F9), // Subtle border
            width: 1.0,
          ),
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/icons/google-color-icon.svg',
              width: 24,
              height: 24,
            ),
            const SizedBox(width: 12),
            Text(
              AppLocalizations.of(context)!.googleSignIn,
              style:
                  const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ).copyWith(
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
