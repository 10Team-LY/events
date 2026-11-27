import 'package:material_ui/material_ui.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_otp_field.dart';
import '../../../core/widgets/app_password_field.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../../../core/widgets/app_segmented_control.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../routing/app_router.dart';
import 'signup_provider.dart';

class SignupWizardScreen extends StatefulWidget {
  const SignupWizardScreen({super.key});

  @override
  State<SignupWizardScreen> createState() => _SignupWizardScreenState();
}

class _SignupWizardScreenState extends State<SignupWizardScreen> {
  late PageController _pageController;
  final _step1FormKey = GlobalKey<FormBuilderState>();
  final _step2FormKey = GlobalKey<FormBuilderState>();

  int _selectedSegmentIndex = 0; // 0 for Email, 1 for Phone

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onStepChanged(int stepIndex) {
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        stepIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final provider = context.read<SignupProvider>();
        if (provider.currentStepIndex > 0) {
          provider.previousStep();
        } else {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RouteNames.authGate);
          }
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: Consumer<SignupProvider>(
            builder: (context, provider, _) {
              if (provider.currentStepIndex > 0) {
                return AppBackButton(onPressed: () => provider.previousStep());
              }
              return IconButton(
                icon: Icon(Icons.close_rounded, color: textPrimary, size: 22),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(RouteNames.authGate);
                  }
                },
              );
            },
          ),
          title: const AppLogo(size: 24),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Consumer<SignupProvider>(
            builder: (context, provider, child) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_pageController.hasClients &&
                    _pageController.page?.round() !=
                        provider.currentStepIndex) {
                  _onStepChanged(provider.currentStepIndex);
                }

                if (provider.errorMessage != null) {
                  AppToast.error(context, provider.errorMessage!);
                  provider.clearError();
                }

                if (provider.pollingState == PollingState.ready) {
                  final fullName = '${provider.firstName} ${provider.lastName}'
                      .trim();
                  SharedPreferences.getInstance().then((prefs) {
                    prefs.setBool('has_seen_onboarding', true);
                  });
                  context.read<AuthProvider>().setAuthenticated(
                    role: provider.role ?? 'admin',
                    tenantSlug: provider.tenantSlugResult ?? '',
                    fullName: fullName.isNotEmpty ? fullName : null,
                  );
                  context.go(RouteNames.authGate);
                }
              });

              return Column(
                children: [
                  const SizedBox(height: 12),
                  Text(
                    AppLocalizations.of(
                      context,
                    )!.stepXofY(provider.currentStepIndex + 1, 3),
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.mobileHorizontalMargin,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: AppProgressBar(
                          totalSteps: 3,
                          currentStep: provider.currentStepIndex,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildStep1(provider),
                        _buildStep2(provider),
                        _buildStep3(provider),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(SignupProvider provider) {
    final theme = Theme.of(context);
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

    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mobileHorizontalMargin,
          vertical: 16.0,
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(28.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: FormBuilder(
            key: _step1FormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppLocalizations.of(context)!.createYourAccount,
                  style: AppTypography.headlineMd.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.signupSubtitle,
                  style: AppTypography.bodyMd.copyWith(color: textSecondary),
                ),
                const SizedBox(height: 28),
                AppTextField(
                  name: 'tenant_slug',
                  labelText: AppLocalizations.of(context)!.workspaceSlug,
                  hintText: AppLocalizations.of(context)!.workspaceSlugHint,
                  prefixIcon: Icons.domain_outlined,
                  validator: FormBuilderValidators.compose([
                    FormBuilderValidators.required(
                      errorText: AppLocalizations.of(
                        context,
                      )!.validationRequired,
                    ),
                    (value) {
                      if (value == null || value.isEmpty) return null;
                      if (!RegExp(r'^[a-z0-9-]+$').hasMatch(value)) {
                        return 'Only lowercase letters, numbers, and hyphens allowed';
                      }
                      return null;
                    },
                  ]),
                  onChanged: (val) =>
                      provider.checkWorkspaceAvailability(val ?? ''),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  name: 'first_name',
                  labelText: AppLocalizations.of(context)!.firstNameLabel,
                  hintText: AppLocalizations.of(context)!.firstNameHint,
                  prefixIcon: Icons.person_outline,
                  validator: FormBuilderValidators.compose([
                    FormBuilderValidators.required(
                      errorText: AppLocalizations.of(
                        context,
                      )!.validationRequired,
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  name: 'last_name',
                  labelText: AppLocalizations.of(context)!.lastNameLabel,
                  hintText: AppLocalizations.of(context)!.lastNameHint,
                  prefixIcon: Icons.person_outline,
                  validator: FormBuilderValidators.compose([
                    FormBuilderValidators.required(
                      errorText: AppLocalizations.of(
                        context,
                      )!.validationRequired,
                    ),
                  ]),
                ),
                const SizedBox(height: 36),
                AppButton(
                  label: AppLocalizations.of(context)!.nextBtn,
                  onPressed: () {
                    if (_step1FormKey.currentState?.saveAndValidate() ??
                        false) {
                      final values = _step1FormKey.currentState!.value;
                      provider.firstName =
                          values['first_name']?.toString().trim() ?? '';
                      provider.lastName =
                          values['last_name']?.toString().trim() ?? '';
                      provider.tenantSlug =
                          values['tenant_slug']?.toString().trim() ?? '';
                      provider.nextStep();
                    } else {
                      final errors = _step1FormKey.currentState?.errors;
                      if (errors != null && errors.isNotEmpty) {
                        AppToast.error(context, errors.values.first.toString());
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep2(SignupProvider provider) {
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

    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mobileHorizontalMargin,
          vertical: 16.0,
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(28.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: FormBuilder(
            key: _step2FormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppLocalizations.of(context)!.accountDetails,
                  style: AppTypography.headlineMd.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.accountDetailsSubtitle,
                  style: AppTypography.bodyMd.copyWith(color: textSecondary),
                ),
                const SizedBox(height: 28),
                AppSegmentedControl(
                  segments: [
                    AppLocalizations.of(context)!.emailTab,
                    AppLocalizations.of(context)!.phoneTab,
                  ],
                  selectedIndex: _selectedSegmentIndex,
                  onValueChanged: (index) {
                    setState(() {
                      _selectedSegmentIndex = index;
                    });
                  },
                ),
                const SizedBox(height: 24),
                AppTextField(
                  name: 'identifier',
                  initialValue: provider.identifier,
                  labelText: _selectedSegmentIndex == 1
                      ? AppLocalizations.of(context)!.phoneLabel
                      : AppLocalizations.of(context)!.emailLabel,
                  hintText: _selectedSegmentIndex == 1
                      ? AppLocalizations.of(context)!.phoneHint
                      : AppLocalizations.of(context)!.emailHint,
                  prefixIcon: _selectedSegmentIndex == 1
                      ? Icons.phone_outlined
                      : Icons.email_outlined,
                  keyboardType: _selectedSegmentIndex == 1
                      ? TextInputType.phone
                      : TextInputType.emailAddress,
                  validator: FormBuilderValidators.compose([
                    FormBuilderValidators.required(
                      errorText: AppLocalizations.of(
                        context,
                      )!.validationRequired,
                    ),
                    if (_selectedSegmentIndex == 0)
                      FormBuilderValidators.email(
                        errorText: AppLocalizations.of(
                          context,
                        )!.validationInvalidEmail,
                      ),
                  ]),
                ),
                if (provider.isAvailable == false) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      AppLocalizations.of(context)!.workspaceTaken,
                      style: AppTypography.labelSm.copyWith(
                        color: colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppPasswordField(
                  name: 'password',
                  labelText: AppLocalizations.of(context)!.passwordLabel,
                  hintText: AppLocalizations.of(context)!.passwordHint,
                  validator: FormBuilderValidators.compose([
                    FormBuilderValidators.required(
                      errorText: AppLocalizations.of(
                        context,
                      )!.validationRequired,
                    ),
                    FormBuilderValidators.minLength(
                      8,
                      errorText: AppLocalizations.of(
                        context,
                      )!.validationPasswordLength,
                    ),
                  ]),
                ),
                const SizedBox(height: AppSpacing.md),
                AppPasswordField(
                  name: 'confirmPassword',
                  labelText: AppLocalizations.of(context)!.confirmPasswordLabel,
                  hintText: AppLocalizations.of(context)!.confirmPasswordHint,
                  validator: (val) {
                    final password =
                        _step2FormKey.currentState?.fields['password']?.value;
                    if (val == null || val.isEmpty) {
                      return AppLocalizations.of(context)!.validationRequired;
                    }
                    if (val != password) {
                      return AppLocalizations.of(
                        context,
                      )!.validationPasswordMismatch;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 36),
                AppButton(
                  label: AppLocalizations.of(context)!.continueBtn,
                  isLoading: provider.isLoading,
                  onPressed: provider.isLoading
                      ? null
                      : () async {
                          if (_step2FormKey.currentState?.saveAndValidate() ??
                              false) {
                            if (provider.isAvailable == false) {
                              AppToast.error(
                                context,
                                AppLocalizations.of(context)!.workspaceTaken,
                              );
                              return;
                            }
                            final values = _step2FormKey.currentState!.value;
                            provider.identifier =
                                values['identifier']?.toString().trim() ?? '';
                            provider.identifierType = _selectedSegmentIndex == 1
                                ? 'phone'
                                : 'email';
                            provider.password =
                                values['password']?.toString().trim() ?? '';

                            final success = await provider.submitStep2();
                            if (!success && provider.errorMessage != null) {
                              if (mounted) {
                                AppToast.error(context, provider.errorMessage!);
                                provider.clearError();
                              }
                            }
                          } else {
                            final errors = _step2FormKey.currentState?.errors;
                            if (errors != null && errors.isNotEmpty) {
                              AppToast.error(
                                context,
                                errors.values.first.toString(),
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep3(SignupProvider provider) {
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

    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mobileHorizontalMargin,
          vertical: 16.0,
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(28.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppLocalizations.of(context)!.verifyCode,
                style: AppTypography.headlineMd.copyWith(
                  color: textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.verifyCodeSubtitle(
                  provider.identifier.isNotEmpty
                      ? provider.identifier
                      : AppLocalizations.of(context)!.yourDevice,
                ),
                style: AppTypography.bodyMd.copyWith(color: textSecondary),
              ),
              const SizedBox(height: 36),
              Center(
                child: AppOtpField(
                  length: 6,
                  autofocus: true,
                  onCompleted: (pin) {
                    provider.verifyOtp(pin);
                  },
                ),
              ),
              const SizedBox(height: 32),
              if (provider.pollingState == PollingState.provisioning)
                Column(
                  children: [
                    const SizedBox(
                      height: 40,
                      width: 40,
                      child: CircularProgressIndicator(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context)!.provisioningWorkspace,
                      style: AppTypography.labelMd.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.didntReceiveCode,
                      style: AppTypography.bodyMd.copyWith(
                        color: textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: provider.otpCountdown > 0
                          ? null
                          : () => provider.resendOtp(),
                      style: TextButton.styleFrom(
                        foregroundColor: colorScheme.primary,
                        textStyle: AppTypography.labelMd,
                      ),
                      child: Text(
                        provider.otpCountdown > 0
                            ? 'Resend in ${provider.otpCountdown}s'
                            : 'Resend Code',
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
