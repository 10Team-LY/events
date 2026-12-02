import 'package:material_ui/material_ui.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../invitations/presentation/widgets/send_invitations_sheet.dart';
import 'package:events/l10n/app_localizations.dart';
import '../providers/guests_provider.dart';
import 'table_picker_sheet.dart';

class GuestSelectionBottomBar extends StatelessWidget {
  final GuestsProvider provider;
  final VoidCallback? onActionCompleted;

  const GuestSelectionBottomBar({
    super.key,
    required this.provider,
    this.onActionCompleted,
  });

  Future<void> _assignTable(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final tableId = await TablePickerSheet.show(
      context,
      tables: provider.tables,
      partySize: provider.selectedCount,
    );

    if (tableId != null && context.mounted) {
      try {
        final assignedId = tableId == -1 ? null : tableId;
        await provider.bulkAction(
          action: 'assign_table',
          payload: {'table_id': assignedId},
        );
        provider.clearSelection();
        onActionCompleted?.call();
        if (context.mounted) {
          AppToast.success(context, l10n.tableAssignedSuccess);
        }
      } catch (e) {
        if (context.mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _setRsvp(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.setRsvpManually,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF10B981),
                ),
                title: Text(l10n.filterAccepted),
                onTap: () => Navigator.of(ctx).pop('confirmed'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.cancel_rounded,
                  color: Color(0xFFEF4444),
                ),
                title: Text(l10n.filterDeclined),
                onTap: () => Navigator.of(ctx).pop('declined'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.help_outline_rounded,
                  color: Color(0xFF94A3B8),
                ),
                title: Text(l10n.filterNoReply),
                onTap: () => Navigator.of(ctx).pop('pending'),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null && context.mounted) {
      try {
        await provider.bulkAction(
          action: 'set_rsvp',
          payload: {'rsvp_status': selected},
        );
        provider.clearSelection();
        onActionCompleted?.call();
        if (context.mounted) AppToast.success(context, 'RSVP status updated');
      } catch (e) {
        if (context.mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _bulkDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final count = provider.selectedCount;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.bulkDeleteTitle),
        content: Text(l10n.bulkDeleteConfirm(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteBtn),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await provider.bulkAction(action: 'delete');
        provider.clearSelection();
        onActionCompleted?.call();
        if (context.mounted) AppToast.success(context, 'Guests removed');
      } catch (e) {
        if (context.mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    AppToast.info(context, l10n.exportingCsv);
    try {
      final csv = await provider.exportCsv();
      if (context.mounted) {
        AppToast.success(context, 'Exported ${csv.length} bytes');
      }
    } catch (e) {
      if (context.mounted) AppToast.error(context, ApiErrorParser.parse(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!provider.isSelectionMode) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final border = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);

    final allSelected = provider.selectedCount >= provider.guests.length;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header row: count & select all toggle & cancel
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: provider.clearSelection,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.selectedCountLabel(provider.selectedCount),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: allSelected
                    ? provider.clearSelection
                    : provider.selectAll,
                child: Text(
                  allSelected ? l10n.deselectAllBtn : l10n.selectAllBtn,
                  style: const TextStyle(
                    color: Color(0xFF8B6BF7),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Actions row
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildActionButton(
                context: context,
                icon: Icons.table_restaurant_rounded,
                label: l10n.tableFilterLabel,
                color: const Color(0xFF8B6BF7),
                onTap: () => _assignTable(context),
              ),
              _buildActionButton(
                context: context,
                icon: Icons.how_to_reg_rounded,
                label: l10n.rsvpStatusLabel,
                color: const Color(0xFF10B981),
                onTap: () => _setRsvp(context),
              ),
              _buildActionButton(
                context: context,
                icon: Icons.file_download_outlined,
                label: 'CSV',
                color: const Color(0xFF3B82F6),
                onTap: () => _exportCsv(context),
              ),
              _buildActionButton(
                context: context,
                icon: Icons.send_rounded,
                label: l10n.sendInvitationsBtn,
                color: context.colors.accent,
                onTap: provider.currentEventId == null
                    ? null
                    : () async {
                        final res = await SendInvitationsSheet.show(
                          context,
                          eventId: provider.currentEventId!,
                          preselectedGuestIds: provider.selectedIds.toList(),
                        );
                        if (res != null && context.mounted) {
                          provider.clearSelection();
                          onActionCompleted?.call();
                        }
                      },
              ),
              _buildActionButton(
                context: context,
                icon: Icons.delete_outline_rounded,
                label: l10n.deleteBtn,
                color: const Color(0xFFEF4444),
                onTap: () => _bulkDelete(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
