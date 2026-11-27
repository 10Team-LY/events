import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/language_toggle.dart';
import 'package:events/src/core/providers/auth_provider.dart';
import 'package:events/src/core/sync/sync_service.dart';

class SetupRequiredScreen extends StatefulWidget {
  final VoidCallback? onRetrySuccess;

  const SetupRequiredScreen({super.key, this.onRetrySuccess});

  @override
  State<SetupRequiredScreen> createState() => _SetupRequiredScreenState();
}

class _SetupRequiredScreenState extends State<SetupRequiredScreen> {
  bool _isRetrying = false;

  Future<void> _handleRetry() async {
    setState(() => _isRetrying = true);
    try {
      final syncService = context.read<SyncService>();
      await syncService.bootstrap(force: true);
      if (syncService.status == SyncStateStatus.success) {
        widget.onRetrySuccess?.call();
      }
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 16),
            child: LanguageToggle(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.cloud_download_rounded,
                      size: 40,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.setupRequiredTitle,
                    style: AppTypography.headlineSm.copyWith(
                      color: colors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.setupRequiredDesc,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  AppButton(
                    label: l10n.retrySetup,
                    isLoading: _isRetrying,
                    onPressed: _handleRetry,
                    icon: Icons.refresh_rounded,
                  ),
                  const SizedBox(height: 14),
                  AppButton(
                    label: l10n.logOut,
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      context.read<AuthProvider>().logout();
                    },
                    icon: Icons.logout_rounded,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
