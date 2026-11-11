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
    final isDark = theme.brightness == Brightness.dark;

    final radius = BorderRadius.circular(borderRadius);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3A3B3C) : Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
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
          backgroundColor: Colors.transparent,
          foregroundColor: isDark ? const Color(0xFFE4E6EB) : const Color(0xFF050505),
          side: BorderSide.none,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/icons/google-color-icon.svg',
              width: 22,
              height: 22,
            ),
            const SizedBox(width: 12),
            Text(
              AppLocalizations.of(context)!.googleSignIn,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: isDark ? const Color(0xFFE4E6EB) : const Color(0xFF050505),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
