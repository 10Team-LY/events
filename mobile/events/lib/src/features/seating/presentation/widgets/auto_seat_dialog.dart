import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/network/api_error_parser.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';
import 'package:events/src/core/widgets/app_toast.dart';

class AutoSeatDialog extends StatefulWidget {
  final Future<Map<String, dynamic>> Function({
    required String mode,
    required bool keepGroups,
    required int spareSeats,
    required bool dryRun,
  })
  onRunAutoSeat;

  const AutoSeatDialog({super.key, required this.onRunAutoSeat});

  static Future<void> show(
    BuildContext context, {
    required Future<Map<String, dynamic>> Function({
      required String mode,
      required bool keepGroups,
      required int spareSeats,
      required bool dryRun,
    })
    onRunAutoSeat,
  }) {
    return showDialog(
      context: context,
      builder: (_) => AutoSeatDialog(onRunAutoSeat: onRunAutoSeat),
    );
  }

  @override
  State<AutoSeatDialog> createState() => _AutoSeatDialogState();
}

class _AutoSeatDialogState extends State<AutoSeatDialog> {
  String _mode = 'balanced';
  bool _keepGroups = true;
  int _spareSeats = 0;
  bool _isLoadingPreview = false;
  bool _isApplying = false;
  Map<String, dynamic>? _previewResult;

  Future<void> _fetchPreview() async {
    setState(() => _isLoadingPreview = true);
    try {
      final res = await widget.onRunAutoSeat(
        mode: _mode,
        keepGroups: _keepGroups,
        spareSeats: _spareSeats,
        dryRun: true,
      );
      if (mounted) {
        setState(() {
          _previewResult = res;
          _isLoadingPreview = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingPreview = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  Future<void> _applySeating() async {
    setState(() => _isApplying = true);
    try {
      await widget.onRunAutoSeat(
        mode: _mode,
        keepGroups: _keepGroups,
        spareSeats: _spareSeats,
        dryRun: false,
      );
      if (mounted) {
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        Navigator.of(context).pop();
        AppToast.success(
          context,
          isRtl
              ? 'تم تطبيق التوزيع التلقائي بنجاح'
              : 'Auto-seating applied successfully',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isApplying = false);
        AppToast.error(context, ApiErrorParser.parse(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.auto_awesome, color: colors.accent, size: 24),
          const SizedBox(width: 10),
          Text(
            isRtl ? 'توزيع الضيوف تلقائياً' : 'Auto-Seat Guests',
            style: AppTypography.headlineSm.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isRtl ? 'نمط التوزيع' : 'Distribution Mode',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Text(isRtl ? 'متوازن' : 'Balanced'),
                    selected: _mode == 'balanced',
                    selectedColor: colors.accent,
                    backgroundColor: colors.surfaceRaised,
                    labelStyle: TextStyle(
                      color: _mode == 'balanced'
                          ? colors.textOnAccent
                          : colors.textPrimary,
                      fontSize: 12,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _mode = 'balanced';
                          _previewResult = null;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Text(isRtl ? 'تسلسلي' : 'Sequential'),
                    selected: _mode == 'sequential',
                    selectedColor: colors.accent,
                    backgroundColor: colors.surfaceRaised,
                    labelStyle: TextStyle(
                      color: _mode == 'sequential'
                          ? colors.textOnAccent
                          : colors.textPrimary,
                      fontSize: 12,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _mode = 'sequential';
                          _previewResult = null;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Keep groups together switch
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                isRtl ? 'تجميع المجموعات معاً' : 'Cluster Groups Together',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                isRtl
                    ? 'إبقاء ضيوف المجموعة الواحدة على نفس الطاولة'
                    : 'Keep guests from the same group at the same table',
                style: TextStyle(color: colors.textSecondary, fontSize: 11),
              ),
              value: _keepGroups,
              activeThumbColor: colors.accent,
              onChanged: (val) {
                setState(() {
                  _keepGroups = val;
                  _previewResult = null;
                });
              },
            ),
            const SizedBox(height: 6),

            // Spare seats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isRtl
                      ? 'مقاعد احتياطية لكل طاولة:'
                      : 'Spare seats per table:',
                  style: TextStyle(color: colors.textPrimary, fontSize: 13),
                ),
                DropdownButton<int>(
                  value: _spareSeats,
                  dropdownColor: colors.surfaceRaised,
                  items: [0, 1, 2]
                      .map(
                        (n) => DropdownMenuItem(
                          value: n,
                          child: Text(
                            isRtl ? '$n مقاعد' : '$n seats',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _spareSeats = val;
                        _previewResult = null;
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Preview Result Box
            if (_isLoadingPreview) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              ),
            ] else if (_previewResult != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? 'نتيجة المعاينة:' : 'Preview Result:',
                      style: TextStyle(
                        color: colors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isRtl
                          ? '• الموزعون: ${_previewResult!['seated_count'] ?? 0} ضيف'
                          : '• Seated: ${_previewResult!['seated_count'] ?? 0} guests',
                      style: TextStyle(color: colors.textPrimary, fontSize: 12),
                    ),
                    Text(
                      isRtl
                          ? '• المتبقي دون تسكين: ${_previewResult!['unseated_count'] ?? 0} ضيف'
                          : '• Remaining unseated: ${_previewResult!['unseated_count'] ?? 0} guests',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: _fetchPreview,
                icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
                label: Text(isRtl ? 'معاينة المخطط' : 'Preview Layout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.accent,
                  side: BorderSide(color: colors.accent.withValues(alpha: 0.5)),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            isRtl ? 'إلغاء' : 'Cancel',
            style: TextStyle(color: colors.textSecondary),
          ),
        ),
        AppButton(
          label: isRtl ? 'تطبيق التوزيع' : 'Apply Seating',
          isLoading: _isApplying,
          onPressed: _applySeating,
        ),
      ],
    );
  }
}
