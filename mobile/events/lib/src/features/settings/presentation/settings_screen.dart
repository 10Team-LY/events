import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../core/widgets/more_tab_scaffold.dart';
import '../../notifications/data/repositories/notifications_repository.dart';
import '../../notifications/presentation/widgets/notification_preferences_section.dart';
import 'widgets/sync_offline_status_sheet.dart';

/// Settings screen for configuring app language, theme, and workspace preferences.
/// Uses [MoreTabScaffold] for consistent secondary page layout and animations.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = ThemeModeController.isDarkMode(context);
    final currentMode = ThemeModeController.currentMode(context);
    final localeProvider = context.watch<LocaleProvider>();
    final authProvider = context.watch<AuthProvider>();
    final colors = context.colors;

    final currentLocale = localeProvider.locale;
    final isArabic = currentLocale.languageCode == 'ar';

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF0F0F0F);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    return MoreTabScaffold(
      title: l10n?.settingsTitle ?? 'Settings',
      subtitle:
          l10n?.settingsSubtitle ??
          'App preferences and workspace configuration',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Account / Workspace Snapshot Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.accent, colors.accentHover],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: colors.accent.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      authProvider.getLocalizedInitial(context),
                      style: TextStyle(
                        color: colors.textOnAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              authProvider.getLocalizedDisplayName(context),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: authProvider.isOwner
                                  ? colors.accentContainer
                                  : colors.successContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              authProvider.getLocalizedRole(context),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: authProvider.isOwner
                                    ? colors.accent
                                    : colors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'SQLite Local-First Ready',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•  ${authProvider.permissions.length} ${isArabic ? 'صلاحيات' : 'perms'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 2. Language Section
          _buildSectionHeader(
            icon: Icons.translate_rounded,
            title: l10n?.languageSection ?? 'Language',
            subtitle:
                l10n?.languageSubtitle ??
                'Choose your preferred display language',
            iconColor: const Color(0xFF0284C7),
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildSelectionTile(
                  title: 'العربية',
                  subtitle: 'Arabic (RTL)',
                  badge: 'RTL',
                  isSelected: isArabic,
                  isDark: isDark,
                  cardBg: cardBg,
                  cardBorder: cardBorder,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    localeProvider.setLocale(const Locale('ar'));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSelectionTile(
                  title: 'English',
                  subtitle: 'الإنجليزية (LTR)',
                  badge: 'LTR',
                  isSelected: !isArabic,
                  isDark: isDark,
                  cardBg: cardBg,
                  cardBorder: cardBorder,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    localeProvider.setLocale(const Locale('en'));
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // 3. Appearance & Theme Section
          _buildSectionHeader(
            icon: Icons.palette_outlined,
            title: l10n?.appearanceSection ?? 'Appearance',
            subtitle:
                l10n?.appearanceSubtitle ??
                'Customize how GuestFlow looks on your device',
            iconColor: const Color(0xFFF59E0B),
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildThemeTile(
                    icon: Icons.light_mode_rounded,
                    label: l10n?.lightTheme ?? 'Light',
                    isSelected: currentMode.isLight,
                    isDark: isDark,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ThemeModeController.setLight(context);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildThemeTile(
                    icon: Icons.dark_mode_rounded,
                    label: l10n?.darkTheme ?? 'Dark',
                    isSelected: currentMode.isDark,
                    isDark: isDark,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ThemeModeController.setDark(context);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildThemeTile(
                    icon: Icons.brightness_auto_rounded,
                    label: l10n?.systemTheme ?? 'System',
                    isSelected: currentMode.isSystem,
                    isDark: isDark,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ThemeModeController.setSystem(context);
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 4. Notification Preferences
          NotificationPreferencesSection(
            repository: context.read<NotificationsRepository>(),
          ),

          const SizedBox(height: 22),

          // 5. System & Security Information
          _buildSectionHeader(
            icon: Icons.shield_outlined,
            title: l10n?.workspaceSection ?? 'Workspace & Security',
            subtitle: isArabic
                ? 'حالة التخزين والأمان للنظام'
                : 'System storage & security status',
            iconColor: const Color(0xFF10B981),
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.lock_outline_rounded,
                  label: isArabic ? 'أمان الجلسة' : 'Session Security',
                  value: isArabic ? 'نشط (إلغاء تلقائي)' : 'Active Token',
                  valueColor: const Color(0xFF10B981),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 1, color: cardBorder),
                _buildInfoRow(
                  icon: Icons.storage_rounded,
                  label: l10n?.syncAndOfflineTitle ?? 'Sync & Offline Storage',
                  value: isArabic ? 'عرض الحالة' : 'View Status',
                  valueColor: colors.accent,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  onTap: () => SyncOfflineStatusSheet.show(context),
                ),
                Divider(height: 1, color: cardBorder),
                _buildInfoRow(
                  icon: Icons.info_outline_rounded,
                  label: l10n?.versionLabel ?? 'Version',
                  value: '1.0.0 (Build 42)',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // 5. Version & Brand Footer
          Center(
            child: Column(
              children: [
                Text(
                  l10n?.appVersionLabel ?? 'MARASEM Platform',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '© 2026 MARASEM. All rights reserved.',
                  style: TextStyle(
                    fontSize: 11,
                    color: textSecondary.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F0F0F),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark
                      ? const Color(0xFFB0B3B8)
                      : const Color(0xFF65676B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectionTile({
    required String title,
    required String subtitle,
    required String badge,
    required bool isSelected,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    final activeBg = isSelected
        ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.08)
        : cardBg;
    final activeBorder = isSelected ? AppColors.primary : cardBorder;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: activeBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: activeBorder,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: isDark ? 0.25 : 0.10,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : (isDark
                              ? const Color(0xFF3A3B3C)
                              : const Color(0xFFF0F2F5)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                                ? const Color(0xFFE4E6EB)
                                : const Color(0xFF65676B)),
                    ),
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: isSelected
                      ? AppColors.primary
                      : (isDark
                            ? const Color(0xFF777985)
                            : const Color(0xFFA0A3BD)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppColors.primary : textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11.5, color: textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeTile({
    required IconData icon,
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final activeBg = isSelected
        ? AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.10)
        : (isDark
              ? const Color(0xFF3A3B3C).withValues(alpha: 0.4)
              : const Color(0xFFF0F2F5));
    final activeBorder = isSelected
        ? AppColors.primary
        : (isDark ? const Color(0xFF3E4042) : Colors.transparent);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: activeBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: activeBorder,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: isDark ? 0.20 : 0.08,
                    ),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected
                  ? AppColors.primary
                  : (isDark
                        ? const Color(0xFFE4E6EB)
                        : const Color(0xFF1E2022)),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? AppColors.primary
                    : (isDark
                          ? const Color(0xFFE4E6EB)
                          : const Color(0xFF1E2022)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    required Color textPrimary,
    required Color textSecondary,
    VoidCallback? onTap,
  }) {
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: textSecondary),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? textSecondary,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: valueColor ?? textSecondary,
                ),
              ],
            ],
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(10),
        child: rowContent,
      );
    }
    return rowContent;
  }
}
