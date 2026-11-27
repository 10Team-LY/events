import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/secure_storage_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../data/repositories/staff_repository.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _oldPasswordCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  bool _isSubmitting = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _oldPasswordCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitChangePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final repo = context.read<StaffRepository>();
      final res = await repo.changePassword(
        oldPassword: _oldPasswordCtrl.text,
        newPassword: _newPasswordCtrl.text,
      );

      // Save fresh tokens
      final storage = SecureStorageService();
      if (res['access'] != null) {
        await storage.writeAccessToken(res['access'] as String);
      }
      if (res['refresh'] != null) {
        await storage.writeRefreshToken(res['refresh'] as String);
      }

      if (!mounted) return;
      final authProv = context.read<AuthProvider>();
      authProv.clearMustChangePassword();

      final l10n = AppLocalizations.of(context);
      AppToast.success(
        context,
        l10n?.passwordChangedSuccess ?? 'Password changed successfully!',
      );

      // Navigate to app home
      context.go('/');
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n?.changePasswordTitle ?? 'Change Password'),
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        automaticallyImplyLeading:
            false, // Prevent skipping first password change
        actions: [
          IconButton(
            icon: Icon(Icons.logout_rounded, color: colors.danger),
            tooltip: l10n?.logOut ?? 'Log Out',
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Header Notice
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.accentContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_reset_rounded,
                    color: colors.accent,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n?.changePasswordTitle ?? 'First Login Security Setup',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n?.changePasswordSubtitle ??
                    'Please set a permanent strong password for your gate staff account before continuing.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: colors.textSecondary),
              ),
              const SizedBox(height: 24),

              // Password Fields Card
              ElevatedFieldCard(
                child: Column(
                  children: [
                    // Old / Temporary Password
                    AppTextField(
                      name: 'old_password',
                      labelText:
                          '${l10n?.currentPassword ?? 'Temporary Password'} *',
                      controller: _oldPasswordCtrl,
                      hintText:
                          l10n?.tempPasswordInputHint ??
                          'Enter your 10-character temporary password',
                      obscureText: _obscureOld,
                      prefixIcon: Icons.vpn_key_outlined,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureOld
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscureOld = !_obscureOld),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return l10n?.tempPasswordRequired ??
                              'Temporary password is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // New Password
                    AppTextField(
                      name: 'new_password',
                      labelText: '${l10n?.newPassword ?? 'New Password'} *',
                      controller: _newPasswordCtrl,
                      hintText:
                          l10n?.newPasswordInputHint ??
                          'Minimum 8 characters with letters & numbers',
                      obscureText: _obscureNew,
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscureNew = !_obscureNew),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return l10n?.newPasswordRequired ??
                              'New password is required';
                        }
                        if (val.length < 8) {
                          return l10n?.passwordTooShort ??
                              'Password must be at least 8 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Confirm Password
                    AppTextField(
                      name: 'confirm_password',
                      labelText:
                          '${l10n?.confirmNewPassword ?? 'Confirm New Password'} *',
                      controller: _confirmPasswordCtrl,
                      hintText:
                          l10n?.confirmPasswordInputHint ??
                          'Re-enter your new password',
                      obscureText: _obscureConfirm,
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (val) {
                        if (val != _newPasswordCtrl.text) {
                          return l10n?.passwordsDoNotMatch ??
                              'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Submit Button
              AppButton(
                label:
                    l10n?.setPasswordAndAccessGate ??
                    'Set Password & Access Gate',
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submitChangePassword,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
