import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_support_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/more_tab_scaffold.dart';
import 'package:events/l10n/app_localizations.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  int? _expandedFaqIndex;

  Future<void> _launchUrlSafe(String urlString) async {
    HapticFeedback.lightImpact();
    await ExternalLauncher.openUrl(urlString, context: context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return MoreTabScaffold(
      title: l10n.navHelp,
      subtitle: l10n.moreMenuHelpSubtitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Direct Contact Support Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cardBorder, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.headset_mic_rounded,
                        color: Color(0xFFF59E0B),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.contactSupport,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppSupportConstants.supportPhoneDisplay,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.contactSupportDesc,
                  style: TextStyle(
                    fontSize: 13,
                    color: textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),

                // Contact Actions Row
                Row(
                  children: [
                    // WhatsApp
                    Expanded(
                      child: _ContactActionButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: l10n.contactViaWhatsApp,
                        color: const Color(0xFF10B981), // Emerald/WhatsApp
                        onTap: () => _launchUrlSafe(
                          AppSupportConstants.supportWhatsAppUrl,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Phone
                    Expanded(
                      child: _ContactActionButton(
                        icon: Icons.phone_outlined,
                        label: l10n.contactViaPhone,
                        color: const Color(0xFF0284C7), // Sky Blue
                        onTap: () => _launchUrlSafe(
                          'tel:${AppSupportConstants.supportPhone}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Email
                    Expanded(
                      child: _ContactActionButton(
                        icon: Icons.mail_outline_rounded,
                        label: l10n.contactViaEmail,
                        color: const Color(0xFF6C4CE8), // Brand Purple
                        onTap: () => _launchUrlSafe(
                          'mailto:${AppSupportConstants.supportEmail}',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 2. FAQ Section
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
            child: Text(
              l10n.faqSectionTitle,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),

          _buildFaqItem(
            index: 0,
            question: l10n.faqOfflineCheckinTitle,
            answer: l10n.faqOfflineCheckinDesc,
            icon: Icons.wifi_off_rounded,
            iconColor: const Color(0xFF10B981),
            isDark: isDark,
            cardBg: cardBg,
            cardBorder: cardBorder,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            index: 1,
            question: l10n.faqStaffManagementTitle,
            answer: l10n.faqStaffManagementDesc,
            icon: Icons.badge_outlined,
            iconColor: const Color(0xFF0284C7),
            isDark: isDark,
            cardBg: cardBg,
            cardBorder: cardBorder,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            index: 2,
            question: l10n.faqVenueMapTitle,
            answer: l10n.faqVenueMapDesc,
            icon: Icons.location_on_outlined,
            iconColor: const Color(0xFF7C3AED),
            isDark: isDark,
            cardBg: cardBg,
            cardBorder: cardBorder,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            index: 3,
            question: l10n.faqGuestsRsvpTitle,
            answer: l10n.faqGuestsRsvpDesc,
            icon: Icons.people_outline_rounded,
            iconColor: const Color(0xFFF59E0B),
            isDark: isDark,
            cardBg: cardBg,
            cardBorder: cardBorder,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),

          const SizedBox(height: 24),

          // 3. Legal & Policies Section
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
            child: Text(
              l10n.legalAndPolicies,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),

          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cardBorder, width: 1),
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _buildLegalTile(
                    icon: Icons.privacy_tip_outlined,
                    title: l10n.privacyPolicy,
                    url: AppSupportConstants.privacyPolicyUrl,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    showDivider: true,
                    dividerColor: cardBorder,
                  ),
                  _buildLegalTile(
                    icon: Icons.description_outlined,
                    title: l10n.termsOfService,
                    url: AppSupportConstants.termsOfServiceUrl,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    showDivider: false,
                    dividerColor: cardBorder,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          // 4. App Version & Build Footer
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (isDark
                                ? const Color(0xFF383A40)
                                : Colors.grey.shade200)
                            .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.appVersionLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.appVersionBuild,
                  style: TextStyle(fontSize: 11, color: textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFaqItem({
    required int index,
    required String question,
    required String answer,
    required IconData icon,
    required Color iconColor,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isExpanded = _expandedFaqIndex == index;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded ? iconColor.withValues(alpha: 0.5) : cardBorder,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _expandedFaqIndex = isExpanded ? null : index;
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: iconColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        question,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: textSecondary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                if (isExpanded) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(right: 6, left: 6),
                    child: Text(
                      answer,
                      style: TextStyle(
                        fontSize: 13,
                        color: textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegalTile({
    required IconData icon,
    required String title,
    required String url,
    required Color textPrimary,
    required Color textSecondary,
    required bool showDivider,
    required Color dividerColor,
  }) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 2,
          ),
          leading: Icon(icon, color: textSecondary, size: 22),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          trailing: Icon(
            Icons.open_in_new_rounded,
            size: 18,
            color: textSecondary,
          ),
          onTap: () => _launchUrlSafe(url),
        ),
        if (showDivider) Divider(height: 1, thickness: 1, color: dividerColor),
      ],
    );
  }
}

class _ContactActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ContactActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
