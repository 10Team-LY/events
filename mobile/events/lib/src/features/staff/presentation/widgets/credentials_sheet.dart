import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';

class CredentialsSheet extends StatelessWidget {
  final String fullName;
  final String phoneNumber;
  final String temporaryPassword;

  const CredentialsSheet({
    super.key,
    required this.fullName,
    required this.phoneNumber,
    required this.temporaryPassword,
  });

  /// Displays the modal sheet that cannot be dismissed by dragging or tapping outside.
  static Future<void> show(
    BuildContext context, {
    required String fullName,
    required String phoneNumber,
    required String temporaryPassword,
  }) {
    return showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CredentialsSheet(
        fullName: fullName,
        phoneNumber: phoneNumber,
        temporaryPassword: temporaryPassword,
      ),
    );
  }

  String _buildShareMessage(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if (isArabic) {
      return 'مرحباً $fullName!\n'
          'تم إنشاء حسابك كمنظم بوابة في تطبيق مراسم.\n\n'
          'بيانات تسجيل الدخول:\n'
          '📱 اسم المستخدم / الهاتف: $phoneNumber\n'
          '🔑 كلمة المرور المؤقتة: $temporaryPassword\n\n'
          '⚠️ ملاحظة هامة: سيُطلب منك تعيين كلمة مرور جديدة عند تسجيل الدخول لأول مرة.';
    }

    return 'Hello $fullName!\n'
        'You have been added as Gate Staff on MARASEM.\n\n'
        'Login Credentials:\n'
        '📱 Username / Phone: $phoneNumber\n'
        '🔑 Temporary Password: $temporaryPassword\n\n'
        '⚠️ Note: You will be asked to choose a new password upon your first login.';
  }

  Future<void> _sendViaWhatsApp(BuildContext context) async {
    final message = _buildShareMessage(context);
    await ExternalLauncher.openWhatsAppChat(
      phoneNumber,
      message,
      context: context,
    );
  }

  void _copyToClipboard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = _buildShareMessage(context);
    Clipboard.setData(ClipboardData(text: text));
    AppToast.success(
      context,
      l10n?.credentialsCopied ?? 'Credentials copied to clipboard',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final sheetBg = colors.surface;
    final cardBg = colors.surfaceRaised;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;
    final warningBorder = colors.warning;
    final warningBg = colors.warningContainer;

    return PopScope(
      canPop: false, // Disallow hardware/gesture back without clicking Done
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Success Header Icon
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colors.successContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: colors.success,
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Title
                Text(
                  l10n?.staffCreatedSuccess ?? 'Staff Account Created!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n?.shareCredentialsWith(fullName) ??
                      'Share these login credentials with $fullName to enable gate check-in.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: textSecondary),
                ),
                const SizedBox(height: 18),

                // Credentials Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Identifier
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              l10n?.loginIdentifierUpper ?? 'LOGIN IDENTIFIER',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: textSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            phoneNumber,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 20, color: colors.border),

                      // Temporary Password
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              l10n?.tempPasswordUpper ?? 'TEMPORARY PASSWORD',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: textSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceSunken,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              temporaryPassword,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                color: colors.accent,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Warning Notice
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: warningBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: warningBorder, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: warningBorder,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n?.tempPasswordWarning ??
                              'This password will NOT be shown again. Please share it securely before closing.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: colors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Action Buttons
                Row(
                  children: [
                    // Copy Button
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: Text(l10n?.copyCredentials ?? 'Copy'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          foregroundColor: textPrimary,
                          side: BorderSide(color: colors.border),
                        ),
                        onPressed: () => _copyToClipboard(context),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // WhatsApp Button
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: Text(l10n?.whatsAppAction ?? 'WhatsApp'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _sendViaWhatsApp(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Done Button
                AppButton(
                  label: l10n?.doneBtn ?? 'Done',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
