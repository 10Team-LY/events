import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/evento_background.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_password_field.dart';
import '../../../core/widgets/glass_text_field.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/theme_toggle.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../routing/app_router.dart';
import '../../../core/providers/auth_provider.dart';
import 'login_provider.dart';
import 'widgets/google_sign_in_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormBuilderState>();

  Future<void> _submitForm(BuildContext context) async {
    // Unfocus keyboard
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
        );
      } else if (provider.state == LoginState.failure &&
          provider.errorMessage != null) {
        AppToast.error(
          context,
          provider.errorMessage ?? AppLocalizations.of(context)!.serverError,
        );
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: EventoBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.mobileHorizontalMargin,
                    vertical: 40.0,
                  ),
                  child: Consumer<LoginProvider>(
                    builder: (context, loginProvider, child) {
                      return GlassContainer(
                        opacity: 0.5,
                        padding: const EdgeInsets.all(24.0),
                        child: FormBuilder(
                          key: _formKey,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Align(
                                alignment: Alignment.center,
                                child: AppLogo(size: 40),
                              ),

                              const SizedBox(height: 32),

                              Text(
                                AppLocalizations.of(context)!.welcomeBack,
                                style: AppTypography.headlineMd.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                                textAlign: TextAlign.center,
                              ),

                              const SizedBox(height: 8),

                              Text(
                                AppLocalizations.of(context)!.loginSubtitle,
                                style: AppTypography.bodyMd.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),

                              const SizedBox(height: 40),

                              // Email / Phone Field
                              GlassTextField(
                                name: 'username',
                                labelText: AppLocalizations.of(
                                  context,
                                )!.emailLabel,
                                hintText: AppLocalizations.of(
                                  context,
                                )!.emailHint,
                                prefixIcon: Icons.person_outline,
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
                              GlassPasswordField(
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
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: loginProvider.isLoading
                                      ? null
                                      : () {},
                                  style: TextButton.styleFrom(
                                    foregroundColor: colorScheme.primary,
                                    textStyle: AppTypography.labelMd,
                                  ),
                                  child: Text(
                                    AppLocalizations.of(
                                      context,
                                    )!.forgotPassword,
                                  ),
                                ),
                              ),

                              const SizedBox(height: AppSpacing.lg),

                              // Sign In Button
                              AppButton(
                                label: AppLocalizations.of(context)!.signIn,
                                isLoading: loginProvider.isLoading,
                                onPressed: () => _submitForm(context),
                              ),

                              const SizedBox(height: 32),

                              // OR Divider
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                    ),
                                    child: Text(
                                      AppLocalizations.of(context)!.or,
                                      style: AppTypography.labelSm.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 32),

                              // Google Sign-In Button
                              const GoogleSignInButton(),

                              const SizedBox(height: 32),

                              // Transition to Signup
                              AppButton(
                                label: AppLocalizations.of(
                                  context,
                                )!.createAccount,
                                variant: AppButtonVariant.secondary,
                                isLoading: loginProvider.isLoading,
                                onPressed: () =>
                                    context.push(RouteNames.signup),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Language Toggle
              const PositionedDirectional(
                top: 16,
                end: 16,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ThemeToggle(),
                    SizedBox(width: 8),
                    LanguageToggle(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
