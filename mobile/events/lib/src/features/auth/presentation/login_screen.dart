import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_password_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../routing/app_router.dart';
import '../../../core/providers/auth_provider.dart';
import 'login_provider.dart';
import 'screens/account_deletion_pending_screen.dart';
import 'widgets/google_sign_in_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormBuilderState>();

  Future<void> _submitForm(BuildContext context) async {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.saveAndValidate() ?? false) {
      final values = _formKey.currentState!.value;
      final provider = context.read<LoginProvider>();

      final username = values['username']?.toString().trim() ?? '';
      final password = values['password']?.toString().trim() ?? '';

      await provider.submitLogin(username, password);

      if (!context.mounted) return;

      if (provider.state == LoginState.success) {
        context.read<AuthProvider>().setAuthenticated(
          role: provider.role ?? 'user',
          tenantSlug: provider.tenantSlug ?? '',
          defaultRole: provider.defaultRole,
          fullName: provider.fullName,
          username: provider.username,
          organizationName: provider.organizationName,
          hasUsablePassword: provider.hasUsablePassword,
          deletionGraceDays: provider.deletionGraceDays,
        );
      } else if (provider.state == LoginState.failure) {
        if (provider.errorCode == 'account_deletion_pending') {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider<LoginProvider>.value(
                value: provider,
                child: AccountDeletionPendingScreen(
                  initialIdentifier: username,
                  scheduledFor: provider.deletionScheduledFor,
                ),
              ),
            ),
          );
        } else if (provider.errorCode == 'workspace_unavailable') {
          AppToast.error(
            context,
            AppLocalizations.of(context)!.workspaceUnavailableMessage,
          );
        } else if (provider.errorMessage != null) {
          AppToast.error(
            context,
            provider.errorMessage ?? AppLocalizations.of(context)!.serverError,
          );
        }
      }
    } else {
      final errors = _formKey.currentState?.errors;
      if (errors != null && errors.isNotEmpty) {
        AppToast.error(context, errors.values.first);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);
    final dividerColor = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.mobileHorizontalMargin,
                  vertical: 24.0,
                ),
                child: Consumer<LoginProvider>(
                  builder: (context, loginProvider, child) {
                    return Container(
                      constraints: const BoxConstraints(maxWidth: 440),
                      padding: const EdgeInsets.all(28.0),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20.0),
                        border: Border.all(color: cardBorder, width: 1.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.35 : 0.05,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: FormBuilder(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.center,
                              child: AppLogo(size: 34),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              AppLocalizations.of(context)!.welcomeBack,
                              style: AppTypography.headlineMd.copyWith(
                                color: textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppLocalizations.of(context)!.loginSubtitle,
                              style: AppTypography.bodyMd.copyWith(
                                color: textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),

                            // Email / Identifier Field
                            AppTextField(
                              name: 'username',
                              labelText: AppLocalizations.of(
                                context,
                              )!.emailLabel,
                              hintText: AppLocalizations.of(context)!.emailHint,
                              prefixIcon: Icons.email_outlined,
                              enabled: !loginProvider.isLoading,
                              validator: FormBuilderValidators.compose([
                                FormBuilderValidators.required(
                                  errorText: AppLocalizations.of(
                                    context,
                                  )!.validationRequired,
                                ),
                              ]),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Password Field
                            AppPasswordField(
                              name: 'password',
                              labelText: AppLocalizations.of(
                                context,
                              )!.passwordLabel,
                              hintText: AppLocalizations.of(
                                context,
                              )!.passwordHint,
                              prefixIcon: Icons.lock_outline,
                              enabled: !loginProvider.isLoading,
                              validator: FormBuilderValidators.compose([
                                FormBuilderValidators.required(
                                  errorText: AppLocalizations.of(
                                    context,
                                  )!.validationRequired,
                                ),
                              ]),
                            ),
                            const SizedBox(height: AppSpacing.sm),

                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: loginProvider.isLoading
                                    ? null
                                    : () {},
                                style: TextButton.styleFrom(
                                  foregroundColor: colorScheme.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  textStyle: AppTypography.labelMd,
                                ),
                                child: Text(
                                  AppLocalizations.of(context)!.forgotPassword,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Sign In Button
                            AppButton(
                              label: AppLocalizations.of(context)!.signIn,
                              isLoading: loginProvider.isLoading,
                              onPressed: () => _submitForm(context),
                            ),
                            const SizedBox(height: 24),

                            // OR Divider
                            Row(
                              children: [
                                Expanded(child: Divider(color: dividerColor)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Text(
                                    AppLocalizations.of(context)!.or,
                                    style: AppTypography.labelSm.copyWith(
                                      color: textSecondary,
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider(color: dividerColor)),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Google Sign-In Button
                            const GoogleSignInButton(),
                            const SizedBox(height: 20),

                            // Transition to Signup
                            AppButton(
                              label: AppLocalizations.of(
                                context,
                              )!.createAccount,
                              variant: AppButtonVariant.secondary,
                              isLoading: loginProvider.isLoading,
                              onPressed: () => context.push(RouteNames.signup),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Top Quick Toggle (Language)
            const PositionedDirectional(
              top: 16,
              end: 16,
              child: LanguageToggle(),
            ),
          ],
        ),
      ),
    );
  }
}
