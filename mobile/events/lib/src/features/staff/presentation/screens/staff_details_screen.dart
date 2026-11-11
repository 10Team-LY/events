import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../data/models/staff_member_model.dart';
import '../../data/repositories/staff_repository.dart';
import '../providers/staff_provider.dart';
import '../widgets/credentials_sheet.dart';
import 'staff_form_screen.dart';

class StaffDetailsScreen extends StatefulWidget {
  final int staffId;

  const StaffDetailsScreen({super.key, required this.staffId});

  static Future<void> push(BuildContext context, int staffId) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaffDetailsScreen(staffId: staffId),
      ),
    );
  }

  @override
  State<StaffDetailsScreen> createState() => _StaffDetailsScreenState();
}

class _StaffDetailsScreenState extends State<StaffDetailsScreen> {
  StaffMemberModel? _staff;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadStaffDetail();
  }

  Future<void> _loadStaffDetail() async {
    setState(() {
      _isLoading = _staff == null;
      _errorMessage = null;
    });

    try {
      final staffProv = context.read<StaffProvider>();
      final detail = await staffProv.repository.getStaffDetail(widget.staffId);
      if (mounted) {
        setState(() {
          _staff = detail;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = ApiErrorParser.parse(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _callPhone(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9\+]'), '');
    final uri = Uri.parse('tel:$clean');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(context, l10n?.couldNotLaunchPhone ?? 'Could not launch phone dialer.');
      }
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$clean');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(context, l10n?.couldNotOpenWhatsApp ?? 'Could not open WhatsApp.');
      }
    }
  }

  Future<void> _confirmResetPassword() async {
    final staff = _staff;
    if (staff == null) return;
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.resetPasswordConfirmTitle ?? 'Reset Staff Password?'),
        content: Text(
          l10n?.resetPasswordConfirmBody(staff.fullName) ??
              'This will generate a new 10-character temporary password and immediately revoke all active sessions for ${staff.fullName}.',
        ),
        actions: [
          TextButton(
            child: Text(l10n?.cancelBtn ?? 'Cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(l10n?.resetPassword ?? 'Reset Password'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final staffProv = context.read<StaffProvider>();
        final newPw = await staffProv.resetPassword(staff.id);
        if (!mounted) return;

        await CredentialsSheet.show(
          context,
          fullName: staff.fullName,
          phoneNumber: staff.phoneNumber,
          temporaryPassword: newPw,
        );
        _loadStaffDetail();
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _toggleActivation() async {
    final staff = _staff;
    if (staff == null) return;
    final l10n = AppLocalizations.of(context);

    final isDeactivating = staff.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDeactivating
            ? (l10n?.deactivateStaffConfirmTitle ?? 'Deactivate Staff Member?')
            : (l10n?.activateStaff ?? 'Activate Staff Member?')),
        content: Text(
          isDeactivating
              ? (l10n?.deactivateStaffConfirmBody(staff.fullName) ??
                  '${staff.fullName} will immediately be logged out and unable to scan tickets until reactivated.')
              : (l10n?.activateStaffConfirmBody(staff.fullName) ??
                  '${staff.fullName} will regain access to their account and assigned events.'),
        ),
        actions: [
          TextButton(
            child: Text(l10n?.cancelBtn ?? 'Cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDeactivating ? Colors.redAccent : const Color(0xFF10B981),
            ),
            child: Text(isDeactivating
                ? (l10n?.deactivateStaff ?? 'Deactivate')
                : (l10n?.activateStaff ?? 'Activate')),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final staffProv = context.read<StaffProvider>();
        if (isDeactivating) {
          final updated = await staffProv.deactivateStaff(staff.id);
          setState(() => _staff = updated);
          if (mounted) AppToast.success(context, l10n?.staffDeactivatedSuccess ?? 'Staff member deactivated');
        } else {
          final updated = await staffProv.activateStaff(staff.id);
          setState(() => _staff = updated);
          if (mounted) AppToast.success(context, l10n?.staffActivatedSuccess ?? 'Staff member activated');
        }
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _confirmDelete() async {
    final staff = _staff;
    if (staff == null) return;
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.deleteStaffConfirmTitle ?? 'Delete Staff Account?'),
        content: Text(
          l10n?.deleteStaffConfirmBody(staff.fullName) ??
              'Are you sure you want to delete ${staff.fullName}? Accounts with check-in history cannot be deleted and must be deactivated instead.',
        ),
        actions: [
          TextButton(
            child: Text(l10n?.cancelBtn ?? 'Cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: Text(l10n?.deleteStaff ?? 'Delete'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final staffProv = context.read<StaffProvider>();
        await staffProv.deleteStaff(staff.id);
        if (mounted) {
          AppToast.success(context, l10n?.staffDeletedSuccess ?? 'Staff member deleted');
          Navigator.of(context).pop();
        }
      } on StaffHasHistoryException catch (e) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(l10n?.staffHasHistoryTitle ?? 'Cannot Delete Staff'),
              content: Text(e.message),
              actions: [
                TextButton(
                  child: Text(l10n?.cancelBtn ?? 'Cancel'),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                ElevatedButton(
                  child: Text(l10n?.deactivateInstead ?? 'Deactivate Instead'),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _toggleActivation();
                  },
                ),
              ],
            ),
          );
        }
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final scaffoldBg = isDark ? AppColors.darkScaffold : AppColors.lightScaffold;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark ? const Color(0xFFE4E6EB) : const Color(0xFF0F0F0F);
    final textSecondary = isDark ? const Color(0xFFB0B3B8) : const Color(0xFF65676B);

    if (_isLoading && _staff == null) {
      return Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(l10n?.staffDetails ?? 'Staff Details'),
          backgroundColor: cardBg,
        ),
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final staff = _staff;
    if (staff == null) {
      return Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(l10n?.staffDetails ?? 'Staff Details'),
          backgroundColor: cardBg,
        ),
        body: Center(
          child: Text(
            _errorMessage ?? (l10n?.staffNotFound ?? 'Staff member not found'),
            style: TextStyle(color: textSecondary),
          ),
        ),
      );
    }

    // Status pill colors
    final Color statusBg;
    final Color statusFg;
    final String statusLabel;

    if (staff.isDisabled) {
      statusBg = isDark ? const Color(0xFF3A3B3C) : Colors.grey.shade200;
      statusFg = isDark ? Colors.grey.shade400 : Colors.grey.shade700;
      statusLabel = l10n?.staffStatusDisabled ?? 'Disabled';
    } else if (staff.isInvited) {
      statusBg = Colors.amber.shade500.withValues(alpha: 0.15);
      statusFg = isDark ? Colors.amber.shade300 : Colors.amber.shade800;
      statusLabel = l10n?.invitedPendingLogin ?? 'Invited (Pending First Login)';
    } else {
      statusBg = const Color(0xFF10B981).withValues(alpha: 0.15);
      statusFg = const Color(0xFF10B981);
      statusLabel = l10n?.staffStatusActive ?? 'Active';
    }

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          staff.fullName,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
        ),
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n?.editStaff ?? 'Edit Staff Member',
            onPressed: () async {
              final updated = await StaffFormScreen.push(context, initialStaff: staff);
              if (updated == true && mounted) {
                _loadStaffDetail();
              }
            },
          ),
        ],
      ),
      body: AppPullToRefresh(
        onRefresh: _loadStaffDetail,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Profile Header Card
            ElevatedFieldCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      // Large Initials Avatar
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: isDark ? const Color(0xFF3A3B3C) : const Color(0xFFE4E6EB),
                        child: Text(
                          staff.initials,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Name, Role, and Status Pill
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              staff.fullName,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              staff.phoneNumber,
                              style: TextStyle(fontSize: 14, color: textSecondary),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: statusFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Divider(height: 1, color: cardBorder),
                  const SizedBox(height: 12),

                  // Quick Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildQuickAction(
                        icon: Icons.phone_rounded,
                        label: l10n?.callAction ?? 'Call',
                        onTap: () => _callPhone(staff.phoneNumber),
                        isDark: isDark,
                      ),
                      _buildQuickAction(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: l10n?.whatsAppAction ?? 'WhatsApp',
                        onTap: () => _openWhatsApp(staff.phoneNumber),
                        isDark: isDark,
                      ),
                      _buildQuickAction(
                        icon: Icons.vpn_key_outlined,
                        label: l10n?.resetPasswordAction ?? 'Reset Pw',
                        onTap: _confirmResetPassword,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Assigned Events Card
            ElevatedFieldCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n?.assignedEventsUpper ?? 'ASSIGNED EVENTS'} (${staff.assignedEvents.length})',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                        label: Text(l10n?.editBtn ?? 'Edit'),
                        onPressed: () async {
                          final updated = await StaffFormScreen.push(context, initialStaff: staff);
                          if (updated == true && mounted) _loadStaffDetail();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (staff.assignedEvents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          l10n?.noEventsAssignedToStaff ??
                              'No events currently assigned to this staff member.',
                          style: TextStyle(fontSize: 13, color: textSecondary),
                        ),
                      ),
                    )
                  else
                    ...staff.assignedEvents.map((ev) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.accentEvent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.event_rounded, size: 20, color: AppColors.accentEvent),
                        ),
                        title: Text(
                          ev.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          ev.venueName.isNotEmpty
                              ? ev.venueName
                              : (l10n?.venuePending ?? 'Venue pending'),
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Account Actions Card
            ElevatedFieldCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.accountManagementUpper ?? 'ACCOUNT MANAGEMENT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Deactivate / Activate Tile
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      staff.isActive ? Icons.block_flipped : Icons.check_circle_outline_rounded,
                      color: staff.isActive ? Colors.amber.shade700 : const Color(0xFF10B981),
                    ),
                    title: Text(
                      staff.isActive
                          ? (l10n?.deactivateStaff ?? 'Deactivate Account')
                          : (l10n?.activateStaff ?? 'Activate Account'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      staff.isActive
                          ? (l10n?.deactivateStaffSubtitle ??
                              'Revokes active sessions and prevents check-in scanning')
                          : (l10n?.activateStaffSubtitle ??
                              'Restores staff login and scanning capabilities'),
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    onTap: _toggleActivation,
                  ),
                  Divider(height: 1, color: cardBorder),

                  // Delete Account Tile
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    title: Text(
                      l10n?.deleteStaff ?? 'Delete Staff Account',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.redAccent,
                      ),
                    ),
                    subtitle: Text(
                      l10n?.deleteStaffSubtitle ??
                          'Only permitted if this staff member has never logged in or scanned tickets',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    onTap: _confirmDelete,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final fg = isDark ? const Color(0xFFE4E6EB) : const Color(0xFF0F0F0F);
    final bg = isDark ? const Color(0xFF3A3B3C) : const Color(0xFFF2F4F7);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: fg),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

