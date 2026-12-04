import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/widgets/app_toast.dart';
import '../login_provider.dart';
import '../screens/account_deletion_pending_screen.dart';

class GoogleSignInButton extends StatelessWidget {
  final double height;
  final double borderRadius;

  const GoogleSignInButton({
    super.key,
    this.height = 54.0,
    this.borderRadius = 14.0,
  });

  Future<void> _handleGoogleSignIn(BuildContext context) async {
    final loginProvider = context.read<LoginProvider>();
    if (loginProvider.isLoading) return;

    await loginProvider.signInWithGoogle();

    if (!context.mounted) return;

    if (loginProvider.state == LoginState.success) {
      context.read<AuthProvider>().setAuthenticated(
        role: loginProvider.role ?? 'owner',
        tenantSlug: loginProvider.tenantSlug ?? '',
        fullName: loginProvider.fullName,
        username: loginProvider.username,
        organizationName: loginProvider.organizationName,
        hasUsablePassword: loginProvider.hasUsablePassword,
        deletionGraceDays: loginProvider.deletionGraceDays,
      );
    } else if (loginProvider.state == LoginState.failure) {
      if (loginProvider.errorCode == 'account_deletion_pending') {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider<LoginProvider>.value(
              value: loginProvider,
              child: AccountDeletionPendingScreen(
                scheduledFor: loginProvider.deletionScheduledFor,
              ),
            ),
          ),
        );
      } else if (loginProvider.errorCode == 'workspace_unavailable') {
        AppToast.error(
          context,
          AppLocalizations.of(context)!.workspaceUnavailableMessage,
        );
      } else if (loginProvider.errorMessage != null) {
        AppToast.error(context, loginProvider.errorMessage!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loginProvider = context.watch<LoginProvider>();
    final isLoading = loginProvider.isLoading;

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
        onPressed: isLoading ? null : () => _handleGoogleSignIn(context),
        style: OutlinedButton.styleFrom(
          minimumSize: Size(double.infinity, height),
          shape: RoundedRectangleBorder(borderRadius: radius),
          backgroundColor: Colors.transparent,
          foregroundColor: isDark
              ? const Color(0xFFE4E6EB)
              : const Color(0xFF050505),
          side: BorderSide.none,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: isDark
                      ? const Color(0xFFE4E6EB)
                      : const Color(0xFF050505),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    'assets/icons/google-color-icon.svg',
                    width: 22,
                    height: 22,
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      AppLocalizations.of(context)!.googleSignIn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: isDark
                            ? const Color(0xFFE4E6EB)
                            : const Color(0xFF050505),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
