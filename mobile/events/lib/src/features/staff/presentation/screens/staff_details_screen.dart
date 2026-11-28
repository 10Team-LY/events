import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../data/models/staff_member_model.dart';
import '../../data/repositories/staff_repository.dart';
import '../providers/staff_provider.dart';
import '../widgets/credentials_sheet.dart';
import '../widgets/staff_form_sheet.dart';

class StaffDetailsScreen extends StatefulWidget {
  final int staffId;

  const StaffDetailsScreen({super.key, required this.staffId});

  static Future<void> push(BuildContext context, int staffId) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StaffDetailsScreen(staffId: staffId)),
    );
  }

  @override
  State<StaffDetailsScreen> createState() => _StaffDetailsScreenState();
}

class _StaffDetailsScreenState extends State<StaffDetailsScreen> {
  StaffMemberModel? _staff;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription? _staffSub;

  @override
  void initState() {
    super.initState();
    _loadStaffDetail();
  }

  @override
  void dispose() {
    _staffSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStaffDetail() async {
    setState(() {
      _isLoading = _staff == null;
      _errorMessage = null;
    });

    final staffProv = context.read<StaffProvider>();
    final cachedMatch = staffProv.allStaff.where((s) => s.id == widget.staffId);
    if (cachedMatch.isNotEmpty && mounted) {
      setState(() {
        _staff = cachedMatch.first;
        _isLoading = false;
      });
    }

    final db = context.read<AppDatabase?>();
    if (db != null) {
      final local = await db.getStaffMember(widget.staffId);
      final localEvents = await db.getEvents();
      final localAssignments = (await db.getMyAssignments())
          .where((a) => a.staffId == widget.staffId && a.responseStatus != 'declined')
          .toList();
      final eventsById = <int, LocalEvent>{for (final e in localEvents) e.id: e};

      StaffMemberModel enrichFromLocal(LocalStaff s) {
        final model = StaffMemberModel.fromLocal(s);
        final assignedEventIds = <int>{
          ...model.assignedEventIds,
          ...localAssignments.map((a) => a.eventId),
        };
        final enrichedEvents = assignedEventIds.map((id) {
          final ev = eventsById[id];
          if (ev != null) {
            return StaffAssignedEventModel(
              id: ev.id,
              title: ev.title,
              date: ev.date,
              status: ev.status,
              venueName: ev.venueName,
            );
          }
          return StaffAssignedEventModel(id: id, title: 'Event #$id');
        }).toList();
        return model.copyWith(
          assignedEvents: enrichedEvents,
          assignedEventsCount: enrichedEvents.length,
        );
      }

      if (local != null && mounted) {
        setState(() {
          _staff = enrichFromLocal(local);
          _isLoading = false;
        });
      } else if (localAssignments.isNotEmpty && mounted) {
        final firstAssign = localAssignments.first;
        final enrichedEvents = localAssignments.map((a) {
          final ev = eventsById[a.eventId];
          return StaffAssignedEventModel(
            id: a.eventId,
            title: ev?.title ?? 'Event #${a.eventId}',
            date: ev?.date,
            status: ev?.status ?? 'upcoming',
            venueName: ev?.venueName ?? '',
          );
        }).toList();
        setState(() {
          _staff = StaffMemberModel(
            id: widget.staffId,
            fullName: firstAssign.staffName.isNotEmpty
                ? firstAssign.staffName
                : 'Staff #${widget.staffId}',
            phoneNumber: firstAssign.staffPhone,
            defaultRole: firstAssign.role,
            assignedEventsCount: enrichedEvents.length,
            assignedEvents: enrichedEvents,
          );
          _isLoading = false;
        });
      }

      _staffSub ??= db.watchStaffMember(widget.staffId).listen((localStaff) {
        if (localStaff != null && mounted) {
          setState(() {
            _staff = enrichFromLocal(localStaff);
            _isLoading = false;
          });
        }
      });

      if (_staff != null) return;
    }

    try {
      final detail = await staffProv.repository.getStaffDetail(widget.staffId);
      if (mounted) {
        setState(() {
          _staff = detail;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && _staff == null) {
        setState(() {
          _errorMessage = ApiErrorParser.parse(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshStaffDetail() async {
    final syncService = context.read<SyncService?>();
    if (syncService != null) {
      try {
        await syncService.syncDelta(
          source: 'staff_details_pull_to_refresh',
          force: true,
        );
      } catch (e) {
        if (mounted) {
          AppToast.error(context, e.toString());
        }
      }
      return;
    }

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
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _callPhone(String phone) async {
    await ExternalLauncher.openPhone(phone, context: context);
  }

  Future<void> _openWhatsApp(String phone) async {
    await ExternalLauncher.openWhatsAppChat(phone, '', context: context);
  }

  Future<void> _callWhatsApp(String phone) async {
    await ExternalLauncher.openWhatsAppCall(phone, context: context);
  }

  Future<void> _confirmResetPassword() async {
    final staff = _staff;
    if (staff == null) return;
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final confirmed = await AppConfirmationDialog.show(
      context,
      title: l10n?.resetPasswordConfirmTitle ?? 'Reset Staff Password?',
      message:
          l10n?.resetPasswordConfirmBody(staff.fullName) ??
          'This will generate a new 10-character temporary password and immediately revoke all active sessions for ${staff.fullName}.',
      confirmLabel: l10n?.resetPassword ?? 'Reset Password',
      cancelLabel: l10n?.cancelBtn ?? 'Cancel',
      icon: Icons.lock_reset_rounded,
      confirmColor: colors.accent,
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
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: isDeactivating
          ? (l10n?.deactivateStaffConfirmTitle ?? 'Deactivate Staff Member?')
          : (l10n?.activateStaff ?? 'Activate Staff Member?'),
      message: isDeactivating
          ? (l10n?.deactivateStaffConfirmBody(staff.fullName) ??
                '${staff.fullName} will immediately be logged out and unable to scan tickets until reactivated.')
          : (l10n?.activateStaffConfirmBody(staff.fullName) ??
                '${staff.fullName} will regain access to their account and assigned events.'),
      confirmLabel: isDeactivating
          ? (l10n?.deactivateStaff ?? 'Deactivate')
          : (l10n?.activateStaff ?? 'Activate'),
      cancelLabel: l10n?.cancelBtn ?? 'Cancel',
      isDestructive: isDeactivating,
      icon: isDeactivating
          ? Icons.pause_circle_outline_rounded
          : Icons.play_circle_outline_rounded,
    );

    if (confirmed == true && mounted) {
      try {
        final staffProv = context.read<StaffProvider>();
        if (isDeactivating) {
          final updated = await staffProv.deactivateStaff(staff.id);
          setState(() => _staff = updated);
          if (mounted) {
            AppToast.success(
              context,
              l10n?.staffDeactivatedSuccess ?? 'Staff member deactivated',
            );
          }
        } else {
          final updated = await staffProv.activateStaff(staff.id);
          setState(() => _staff = updated);
          if (mounted) {
            AppToast.success(
              context,
              l10n?.staffActivatedSuccess ?? 'Staff member activated',
            );
          }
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

    final confirmed = await AppConfirmationDialog.show(
      context,
      title: l10n?.deleteStaffConfirmTitle ?? 'Delete Staff Account?',
      message:
          l10n?.deleteStaffConfirmBody(staff.fullName) ??
          'Are you sure you want to delete ${staff.fullName}? Accounts with check-in history cannot be deleted and must be deactivated instead.',
      confirmLabel: l10n?.deleteStaff ?? 'Delete',
      cancelLabel: l10n?.cancelBtn ?? 'Cancel',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirmed == true && mounted) {
      try {
        final staffProv = context.read<StaffProvider>();
        await staffProv.deleteStaff(staff.id);
        if (mounted) {
          AppToast.success(
            context,
            l10n?.staffDeletedSuccess ?? 'Staff member deleted',
          );
          Navigator.of(context).pop();
        }
      } on StaffHasHistoryException catch (e) {
        if (mounted) {
          final deactivate = await AppConfirmationDialog.show(
            context,
            title: l10n?.staffHasHistoryTitle ?? 'Cannot Delete Staff',
            message: e.message,
            confirmLabel: l10n?.deactivateInstead ?? 'Deactivate Instead',
            cancelLabel: l10n?.cancelBtn ?? 'Cancel',
            icon: Icons.info_outline_rounded,
          );
          if (deactivate == true && mounted) {
            _toggleActivation();
          }
        }
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final scaffoldBg = colors.background;
    final cardBg = colors.surface;
    final cardBorder = colors.border;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;

    if (_isLoading && _staff == null) {
      return Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(l10n?.staffDetails ?? 'Staff Details'),
          backgroundColor: cardBg,
        ),
        body: Center(child: CircularProgressIndicator(color: colors.accent)),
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

    // Status pill colors using design tokens
    final Color statusBg;
    final Color statusFg;
    final String statusLabel;

    if (staff.isDisabled) {
      statusBg = colors.surfaceSunken;
      statusFg = colors.textDisabled;
      statusLabel = l10n?.staffStatusDisabled ?? 'Disabled';
    } else if (staff.isInvited) {
      statusBg = colors.warningContainer;
      statusFg = colors.warning;
      statusLabel =
          l10n?.invitedPendingLogin ?? 'Invited (Pending First Login)';
    } else {
      statusBg = colors.successContainer;
      statusFg = colors.success;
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
              final updated = await StaffFormSheet.show(
                context,
                initialStaff: staff,
              );
              if (updated == true && mounted) {
                _loadStaffDetail();
              }
            },
          ),
        ],
      ),
      body: AppPullToRefresh(
        onRefresh: _refreshStaffDetail,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Profile Header Card
            ElevatedFieldCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Large Initials Avatar
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: colors.surfaceRaised,
                        child: Text(
                          staff.initials,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: colors.accent,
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
                            const SizedBox(height: 4),
                            Text(
                              staff.phoneNumber,
                              style: TextStyle(
                                fontSize: 14,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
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
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.phone_rounded,
                          label: l10n?.callAction ?? 'Call',
                          onTap: () => _callPhone(staff.phoneNumber),
                          colors: colors,
                        ),
                      ),
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: l10n?.whatsAppAction ?? 'WhatsApp',
                          onTap: () => _openWhatsApp(staff.phoneNumber),
                          colors: colors,
                        ),
                      ),
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.phone_in_talk_rounded,
                          label: l10n?.whatsAppCallAction ?? 'WA Call',
                          onTap: () => _callWhatsApp(staff.phoneNumber),
                          colors: colors,
                        ),
                      ),
                      Expanded(
                        child: _buildQuickAction(
                          icon: Icons.vpn_key_outlined,
                          label: l10n?.resetPasswordAction ?? 'Reset Pw',
                          onTap: _confirmResetPassword,
                          colors: colors,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Assigned Events Card
            ElevatedFieldCard(
              padding: const EdgeInsets.all(16),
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
                        icon: const Icon(
                          Icons.edit_calendar_outlined,
                          size: 16,
                        ),
                        label: Text(l10n?.editBtn ?? 'Edit'),
                        onPressed: () async {
                          final updated = await StaffFormSheet.show(
                            context,
                            initialStaff: staff,
                          );
                          if (updated == true && mounted) _loadStaffDetail();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (staff.assignedEvents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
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
                            color: colors.accentContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.event_rounded,
                            size: 20,
                            color: colors.accent,
                          ),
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
              padding: const EdgeInsets.all(16),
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
                  const SizedBox(height: 12),

                  // Deactivate / Activate Tile
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      staff.isActive
                          ? Icons.block_flipped
                          : Icons.check_circle_outline_rounded,
                      color: staff.isActive ? colors.warning : colors.success,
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
                  Divider(height: 16, color: cardBorder),

                  // Delete Account Tile
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.danger,
                    ),
                    title: Text(
                      l10n?.deleteStaff ?? 'Delete Staff Account',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.danger,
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
    required AppColors colors,
  }) {
    final fg = colors.textPrimary;
    final bg = colors.surfaceRaised;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: fg),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
