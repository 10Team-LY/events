import 'package:material_ui/material_ui.dart';
import 'package:events/src/core/theme/app_colors.dart';
import 'package:events/src/core/theme/app_typography.dart';
import 'package:events/src/core/widgets/app_button.dart';

class TableGeneratorSheet extends StatefulWidget {
  final int totalGuests;
  final int existingTablesCount;
  final Future<void> Function({
    required int count,
    required int capacity,
    required int startNumber,
    required String shape,
    required String zone,
  })
  onGenerate;

  const TableGeneratorSheet({
    super.key,
    required this.totalGuests,
    required this.existingTablesCount,
    required this.onGenerate,
  });

  static Future<void> show(
    BuildContext context, {
    required int totalGuests,
    required int existingTablesCount,
    required Future<void> Function({
      required int count,
      required int capacity,
      required int startNumber,
      required String shape,
      required String zone,
    })
    onGenerate,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TableGeneratorSheet(
        totalGuests: totalGuests,
        existingTablesCount: existingTablesCount,
        onGenerate: onGenerate,
      ),
    );
  }

  @override
  State<TableGeneratorSheet> createState() => _TableGeneratorSheetState();
}

class _TableGeneratorSheetState extends State<TableGeneratorSheet> {
  late int _capacity;
  late int _count;
  late int _startNumber;
  String _shape = 'round';
  final _zoneCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _capacity = 8;
    _startNumber = widget.existingTablesCount + 1;
    // Suggest count based on guests
    if (widget.totalGuests > 0) {
      _count = (widget.totalGuests / _capacity).ceil().clamp(1, 100);
    } else {
      _count = 10;
    }
  }

  @override
  void dispose() {
    _zoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleGenerate() async {
    setState(() => _isLoading = true);
    try {
      await widget.onGenerate(
        count: _count,
        capacity: _capacity,
        startNumber: _startNumber,
        shape: _shape,
        zone: _zoneCtrl.text.trim(),
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            isRtl ? 'توليد الطاولات' : 'Generate Tables',
            style: AppTypography.headlineSm.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isRtl
                ? 'إنشاء مجموعة طاولات دفعة واحدة بسعة وشكل موحدين.'
                : 'Batch create tables with uniform capacity and shape.',
            style: TextStyle(color: colors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),

          // Number of tables & Capacity row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? 'عدد الطاولات' : 'Number of Tables',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _count > 1
                              ? () => setState(() => _count--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                          color: colors.accent,
                        ),
                        Text(
                          '$_count',
                          style: AppTypography.headlineSm.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _count++),
                          icon: const Icon(Icons.add_circle_outline),
                          color: colors.accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRtl ? 'المقاعد لكل طاولة' : 'Seats per Table',
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _capacity > 2
                              ? () => setState(() => _capacity--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                          color: colors.accent,
                        ),
                        Text(
                          '$_capacity',
                          style: AppTypography.headlineSm.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _capacity++),
                          icon: const Icon(Icons.add_circle_outline),
                          color: colors.accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Shape selector
          Text(
            isRtl ? 'شكل الطاولة' : 'Table Shape',
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  avatar: Icon(
                    Icons.circle_outlined,
                    size: 18,
                    color: _shape == 'round'
                        ? colors.textOnAccent
                        : colors.textPrimary,
                  ),
                  label: Text(isRtl ? 'دائرية' : 'Round'),
                  selected: _shape == 'round',
                  selectedColor: colors.accent,
                  backgroundColor: colors.surfaceRaised,
                  labelStyle: TextStyle(
                    color: _shape == 'round'
                        ? colors.textOnAccent
                        : colors.textPrimary,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _shape = 'round');
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChoiceChip(
                  avatar: Icon(
                    Icons.crop_square_rounded,
                    size: 18,
                    color: _shape == 'rect'
                        ? colors.textOnAccent
                        : colors.textPrimary,
                  ),
                  label: Text(isRtl ? 'مستطيلة' : 'Rectangular'),
                  selected: _shape == 'rect',
                  selectedColor: colors.accent,
                  backgroundColor: colors.surfaceRaised,
                  labelStyle: TextStyle(
                    color: _shape == 'rect'
                        ? colors.textOnAccent
                        : colors.textPrimary,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _shape = 'rect');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Zone text field
          Text(
            isRtl ? 'المنطقة (اختياري)' : 'Zone (Optional)',
            style: TextStyle(color: colors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _zoneCtrl,
            style: TextStyle(color: colors.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: isRtl
                  ? 'مثال: كبار الشخصيات، العائلات، قسم أ'
                  : 'e.g., VIP, Family, Section A',
              hintStyle: TextStyle(color: colors.textSecondary),
              filled: true,
              fillColor: colors.surfaceRaised,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.border),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Summary and Generate Button
          Text(
            isRtl
                ? 'سيتم إنشاء $_count طاولة (السعة الإجمالية: ${_count * _capacity} مقعد)'
                : 'Will create $_count tables (Total capacity: ${_count * _capacity} seats)',
            style: TextStyle(
              color: colors.accent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          AppButton(
            label: isRtl ? 'توليد الطاولات' : 'Generate Tables',
            isLoading: _isLoading,
            onPressed: _handleGenerate,
          ),
        ],
      ),
    );
  }
}
