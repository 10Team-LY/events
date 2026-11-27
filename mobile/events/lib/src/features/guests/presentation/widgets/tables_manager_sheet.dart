import 'package:material_ui/material_ui.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/models/table_model.dart';
import '../providers/guests_provider.dart';

class TablesManagerSheet extends StatefulWidget {
  final GuestsProvider provider;

  const TablesManagerSheet({super.key, required this.provider});

  static Future<void> show(
    BuildContext context, {
    required GuestsProvider provider,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TablesManagerSheet(provider: provider),
    );
  }

  @override
  State<TablesManagerSheet> createState() => _TablesManagerSheetState();
}

class _TablesManagerSheetState extends State<TablesManagerSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.provider.loadTables();
    });
  }

  Future<void> _openAddTableDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '8');

    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.addTableBtn),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tableNumberLabel,
                  hintText: 'e.g. VIP-1',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.capacityLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.continueBtn),
          ),
        ],
      ),
    );

    if (res == true && mounted) {
      final name = nameCtrl.text.trim();
      final cap = int.tryParse(capCtrl.text.trim()) ?? 8;
      if (name.isEmpty) return;
      try {
        await widget.provider.createTable(tableNumber: name, capacity: cap);
        if (mounted) AppToast.success(context, 'Table created');
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _openEditTableDialog(TableModel table) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController(text: table.tableNumber);
    final capCtrl = TextEditingController(text: '${table.capacity}');

    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.editTableBtn),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tableNumberLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.capacityLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.continueBtn),
          ),
        ],
      ),
    );

    if (res == true && mounted) {
      final name = nameCtrl.text.trim();
      final cap = int.tryParse(capCtrl.text.trim()) ?? table.capacity;
      try {
        await widget.provider.updateTable(
          table.id,
          tableNumber: name,
          capacity: cap,
        );
        if (mounted) AppToast.success(context, 'Table updated');
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _openBatchGenerateDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final prefixCtrl = TextEditingController(text: 'Table');
    final countCtrl = TextEditingController(text: '10');
    final capCtrl = TextEditingController(text: '8');
    final startCtrl = TextEditingController(text: '1');

    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.generateTablesTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: prefixCtrl,
                decoration: InputDecoration(
                  labelText: l10n.generateTablesPrefix,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: countCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.generateTablesCount,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.capacityLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: startCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.generateTablesStartNumber,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.continueBtn),
          ),
        ],
      ),
    );

    if (res == true && mounted) {
      final prefix = prefixCtrl.text.trim();
      final count = int.tryParse(countCtrl.text.trim()) ?? 10;
      final cap = int.tryParse(capCtrl.text.trim()) ?? 8;
      final start = int.tryParse(startCtrl.text.trim()) ?? 1;

      try {
        await widget.provider.generateTables(
          prefix: prefix.isEmpty ? 'Table' : prefix,
          count: count,
          capacity: cap,
          startFrom: start,
        );
        if (mounted) AppToast.success(context, 'Tables generated successfully');
      } catch (e) {
        if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _deleteTable(TableModel table) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await AppConfirmationDialog.show(
      context,
      title: l10n.deleteTableBtn,
      message: 'Delete ${table.tableNumber}?',
      confirmLabel: l10n.deleteBtn,
      cancelLabel: l10n.cancelBtn,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );

    if (confirm == true && mounted) {
      try {
        await widget.provider.deleteTable(table.id);
        if (mounted) AppToast.success(context, 'Table deleted');
      } catch (e) {
        final err = e.toString();
        if (err.contains('table_has_guests') ||
            err.contains('409') ||
            err.contains('guests')) {
          if (mounted) AppToast.error(context, l10n.tableHasGuestsConflict);
        } else {
          if (mounted) AppToast.error(context, ApiErrorParser.parse(e));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final border = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final tables = widget.provider.tables;
    final totalCapacity = tables.fold<int>(0, (sum, t) => sum + t.capacity);
    final totalSeated = tables.fold<int>(0, (sum, t) => sum + t.seatedCount);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Text(
                  l10n.tablesTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: l10n.generateTablesTitle,
                  icon: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Color(0xFF8B6BF7),
                  ),
                  onPressed: _openBatchGenerateDialog,
                ),
                IconButton(
                  tooltip: l10n.addTableBtn,
                  icon: const Icon(Icons.add_rounded, color: Color(0xFF8B6BF7)),
                  onPressed: _openAddTableDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  color: textSecondary,
                ),
              ],
            ),
          ),

          // Summary KPI Strip
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildKpi(
                  '${tables.length}',
                  l10n.tablesTitle,
                  textPrimary,
                  textSecondary,
                ),
                _buildKpi(
                  '$totalCapacity',
                  l10n.capacityLabel,
                  textPrimary,
                  textSecondary,
                ),
                _buildKpi(
                  '$totalSeated',
                  l10n.seatedCountLabel,
                  const Color(0xFF8B6BF7),
                  textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),

          // Tables List
          Flexible(
            child: widget.provider.isLoadingTables
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(
                        color: Color(0xFF8B6BF7),
                      ),
                    ),
                  )
                : tables.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.table_restaurant_outlined,
                            size: 48,
                            color: textSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No tables created yet',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _openBatchGenerateDialog,
                            icon: const Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                            ),
                            label: Text(l10n.generateTablesTitle),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF8B6BF7),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: tables.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final table = tables[idx];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF242526)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.table_restaurant_rounded,
                                  size: 20,
                                  color: const Color(0xFF8B6BF7),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  table.tableNumber,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                                if (table.isFull) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFEF4444,
                                      ).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      l10n.tableFullBadge,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  onPressed: () => _openEditTableDialog(table),
                                  color: textSecondary,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () => _deleteTable(table),
                                  color: const Color(0xFFEF4444),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: table.occupancyRatio.clamp(
                                        0.0,
                                        1.0,
                                      ),
                                      minHeight: 6,
                                      backgroundColor: isDark
                                          ? const Color(0xFF3E4042)
                                          : const Color(0xFFE4E6EB),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        table.isFull
                                            ? const Color(0xFFEF4444)
                                            : const Color(0xFF8B6BF7),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${table.seatedCount} / ${table.capacity}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpi(String val, String label, Color valColor, Color labelColor) {
    return Column(
      children: [
        Text(
          val,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: valColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: labelColor)),
      ],
    );
  }
}
