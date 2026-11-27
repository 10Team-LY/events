import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../events/presentation/providers/events_provider.dart';
import '../providers/guests_provider.dart';

class CopyGuestsSheet extends StatefulWidget {
  final int targetEventId;
  final GuestsProvider guestsProvider;

  const CopyGuestsSheet({
    super.key,
    required this.targetEventId,
    required this.guestsProvider,
  });

  static Future<void> show(
    BuildContext context, {
    required int targetEventId,
    required GuestsProvider guestsProvider,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CopyGuestsSheet(
        targetEventId: targetEventId,
        guestsProvider: guestsProvider,
      ),
    );
  }

  @override
  State<CopyGuestsSheet> createState() => _CopyGuestsSheetState();
}

class _CopyGuestsSheetState extends State<CopyGuestsSheet> {
  int? _selectedSourceEventId;
  bool _includeCompanions = true;
  bool _isSubmitting = false;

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

    final eventsProvider = context.watch<EventsProvider>();
    final availableSourceEvents = eventsProvider.events
        .where((e) => e.id != widget.targetEventId)
        .toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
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
                  l10n.copyFromEventTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  color: textSecondary,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Form Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.sourceEventLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (availableSourceEvents.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2C2C2E)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'No other events available to copy from.',
                        style: TextStyle(color: textSecondary),
                      ),
                    )
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _selectedSourceEventId,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      hint: Text(
                        l10n.sourceEventLabel,
                        style: TextStyle(color: textSecondary),
                      ),
                      items: availableSourceEvents.map((ev) {
                        return DropdownMenuItem<int>(
                          value: ev.id,
                          child: Text(
                            ev.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedSourceEventId = val),
                    ),

                  const SizedBox(height: 16),

                  CheckboxListTile(
                    value: _includeCompanions,
                    onChanged: (val) =>
                        setState(() => _includeCompanions = val ?? true),
                    title: Text(
                      l10n.includeCompanionsLabel,
                      style: TextStyle(fontSize: 14, color: textPrimary),
                    ),
                    activeColor: const Color(0xFF8B6BF7),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: Color(0xFF3B82F6),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Guests already present in this event with the same phone number will be automatically skipped.',
                            style: TextStyle(fontSize: 12, color: textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Submit Button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: AppButton(
              label: l10n.continueBtn,
              isLoading: _isSubmitting,
              onPressed: _selectedSourceEventId == null
                  ? null
                  : () async {
                      setState(() => _isSubmitting = true);
                      try {
                        final res = await widget.guestsProvider.copyFromEvent(
                          sourceEventId: _selectedSourceEventId!,
                          targetEventId: widget.targetEventId,
                          includeCompanions: _includeCompanions,
                        );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          final copied = res.copiedCount;
                          final skipped = res.duplicatesCount;
                          AppToast.success(
                            context,
                            l10n.copyGuestsSuccess(copied, skipped),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          AppToast.error(context, 'Failed to copy guests: $e');
                        }
                      } finally {
                        if (mounted) setState(() => _isSubmitting = false);
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }
}
