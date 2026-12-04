import 'package:events/l10n/app_localizations.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/auth_repository.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/secure_storage_service.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_password_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../login_provider.dart';

class AccountDeletionPendingScreen extends StatefulWidget {
  final String? initialIdentifier;
  final DateTime? scheduledFor;

  const AccountDeletionPendingScreen({
    super.key,
    this.initialIdentifier,
    this.scheduledFor,
  });

  @override
  State<AccountDeletionPendingScreen> createState() =>
      _AccountDeletionPendingScreenState();
}

class _AccountDeletionPendingScreenState
    extends State<AccountDeletionPendingScreen> {
  final _formKey = GlobalKey<FormBuilderState>();
  LoginProvider? _fallbackLoginProvider;

  @override
  void dispose() {
    _fallbackLoginProvider?.dispose();
    super.dispose();
  }

  LoginProvider _ensureLoginProvider(BuildContext context) {
    final existing = Provider.of<LoginProvider?>(context, listen: false);
    if (existing != null) return existing;
    return _fallbackLoginProvider ??= LoginProvider(
      authRepository: AuthRepository(),
      secureStorage: SecureStorageService(),
    );
  }

  String? _formatScheduledDate(DateTime? dt, String locale) {
    if (dt == null) return null;
    final localDt = dt.toLocal();
    try {
      return DateFormat.yMMMd(locale).add_jm().format(localDt);
    } catch (_) {
      return DateFormat('yyyy-MM-dd HH:mm').format(localDt);
    }
  }

  void _completeLogin(BuildContext context, LoginProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    final authProvider = context.read<AuthProvider>();
    AppToast.success(context, l10n.deletionCancelledSuccess);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    authProvider.setAuthenticated(
      role: provider.role ?? 'owner',
      tenantSlug: provider.tenantSlug ?? '',
      defaultRole: provider.defaultRole,
      fullName: provider.fullName,
      username: provider.username,
      organizationName: provider.organizationName,
      hasUsablePassword: provider.hasUsablePassword,
      deletionGraceDays: provider.deletionGraceDays,
    );
  }

  Future<void> _submitPasswordRestore(BuildContext context) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.saveAndValidate() ?? false)) return;

    final values = _formKey.currentState!.value;
    final identifier = (values['identifier'] as String? ?? '').trim();
    final password = values['password'] as String? ?? '';
    final loginProvider = _ensureLoginProvider(context);

    final success = await loginProvider.cancelPendingDeletionWithPassword(
      identifier: identifier,
      password: password,
    );
    if (!context.mounted) return;
    if (success) {
      _completeLogin(context, loginProvider);
    } else if (loginProvider.errorMessage != null) {
      AppToast.error(context, loginProvider.errorMessage!);
    }
  }

  Future<void> _submitGoogleRestore(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final loginProvider = _ensureLoginProvider(context);
    final success = await loginProvider.cancelPendingDeletionWithGoogle();
    if (!context.mounted) return;
    if (success) {
      _completeLogin(context, loginProvider);
    } else if (loginProvider.errorMessage != null) {
      AppToast.error(context, loginProvider.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final hasProvidedLogin = Provider.of<LoginProvider?>(context) != null;
    final loginProvider = _ensureLoginProvider(context);
    final locale = Localizations.localeOf(context).languageCode;

    Widget buildScaffold(LoginProvider activeProvider) {
      final scheduled = widget.scheduledFor ?? activeProvider.deletionScheduledFor;
      final formattedDate = _formatScheduledDate(scheduled, locale);

      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.surface,
          elevation: 0,
          centerTitle: true,
          leading: AppBackButton(
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            l10n.pendingDeletionScreenTitle,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: FormBuilder(
                  key: _formKey,
                  initialValue: {
                    if (widget.initialIdentifier != null &&
                        widget.initialIdentifier!.isNotEmpty)
                      'identifier': widget.initialIdentifier!,
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colors.warningContainer,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: colors.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  color: colors.warning,
                                  size: 24,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    l10n.pendingDeletionHeadline,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (formattedDate != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                l10n.pendingDeletionScheduledDate(formattedDate),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colors.danger,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              l10n.pendingDeletionDescription,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              name: 'identifier',
                              labelText: l10n.emailLabel,
                              hintText: l10n.emailHint,
                              prefixIcon: Icons.person_outline_rounded,
                              enabled: !activeProvider.isLoading,
                              validator: FormBuilderValidators.required(
                                errorText: l10n.validationRequired,
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppPasswordField(
                              name: 'password',
                              labelText: l10n.passwordLabel,
                              enabled: !activeProvider.isLoading,
                              validator: FormBuilderValidators.required(
                                errorText: l10n.validationRequired,
                              ),
                            ),
                            const SizedBox(height: 18),
                            AppButton(
                              label: l10n.cancelDeletionRestoreBtn,
                              isLoading: activeProvider.isLoading,
                              onPressed: activeProvider.isLoading
                                  ? null
                                  : () => _submitPasswordRestore(context),
                            ),
                            const SizedBox(height: 12),
                            AppButton(
                              label: l10n.cancelDeletionGoogleBtn,
                              variant: AppButtonVariant.secondary,
                              icon: Icons.verified_user_outlined,
                              isLoading: activeProvider.isLoading,
                              onPressed: activeProvider.isLoading
                                  ? null
                                  : () => _submitGoogleRestore(context),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: activeProvider.isLoading
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        child: Text(
                          l10n.backToLoginBtn,
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (hasProvidedLogin) {
      return buildScaffold(loginProvider);
    }
    return ChangeNotifierProvider<LoginProvider>.value(
      value: loginProvider,
      child: AnimatedBuilder(
        animation: loginProvider,
        builder: (ctx, _) => buildScaffold(loginProvider),
      ),
    );
  }
}
