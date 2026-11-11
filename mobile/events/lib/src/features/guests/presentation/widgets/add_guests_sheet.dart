import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/repositories/guest_repository.dart';
import '../../data/repositories/directory_guest_repository.dart';
import '../providers/directory_guests_provider.dart';

class ParsedGuestRow {
  String name;
  String phone;
  int companions;
  String? error;
  bool isDuplicate;
  bool isSelected;

  ParsedGuestRow({
    required this.name,
    required this.phone,
    this.companions = 0,
    this.error,
    this.isDuplicate = false,
    this.isSelected = true,
  });

  bool get isValid => error == null && !isDuplicate && name.isNotEmpty && phone.isNotEmpty;
}

class AddGuestsSheet extends StatefulWidget {
  final int? eventId;
  final List<String> existingPhones;
  final VoidCallback? onGuestsAdded;

  const AddGuestsSheet({
    super.key,
    this.eventId,
    this.existingPhones = const [],
    this.onGuestsAdded,
  });

  static Future<void> show(
    BuildContext context, {
    int? eventId,
    List<String> existingPhones = const [],
    VoidCallback? onGuestsAdded,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddGuestsSheet(
        eventId: eventId,
        existingPhones: existingPhones,
        onGuestsAdded: onGuestsAdded,
      ),
    );
  }

  @override
  State<AddGuestsSheet> createState() => AddGuestsSheetState();
}

class AddGuestsSheetState extends State<AddGuestsSheet> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<int> _selectedGroupIds = {};

  // Method 2 (Paste List) Controllers & State
  final _pasteCtrl = TextEditingController();
  List<ParsedGuestRow> _parsedRows = [];
  bool _isPreviewing = false;

  // Method 3 (Quick Add) Controllers & Queued List
  final _quickNameCtrl = TextEditingController();
  final _quickPhoneCtrl = TextEditingController();
  int _quickCompanions = 0;
  final List<ParsedGuestRow> _quickQueued = [];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pasteCtrl.dispose();
    _quickNameCtrl.dispose();
    _quickPhoneCtrl.dispose();
    super.dispose();
  }

  static String normalizePhone(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('+')) return cleaned;
    if (cleaned.startsWith('00')) return '+${cleaned.substring(2)}';
    if (cleaned.startsWith('05')) return '+966${cleaned.substring(1)}';
    if (cleaned.startsWith('966')) return '+$cleaned';
    if (cleaned.startsWith('0')) return '+966${cleaned.substring(1)}';
    if (cleaned.length >= 9) return '+966$cleaned';
    return cleaned;
  }

  void _parsePastedText() {
    final text = _pasteCtrl.text.trim();
    if (text.isEmpty) return;

    final lines = text.split(RegExp(r'\r?\n'));
    final List<ParsedGuestRow> rows = [];
    final Set<String> seenInBatch = {};

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // Extract companions if format contains +N (e.g. +1, +2)
      int companions = 0;
      String lineWithoutCompanions = trimmed;
      final companionMatch = RegExp(r'\+(\d+)\b').firstMatch(trimmed);
      if (companionMatch != null) {
        companions = int.tryParse(companionMatch.group(1) ?? '0') ?? 0;
        lineWithoutCompanions = trimmed.replaceFirst(companionMatch.group(0)!, '').trim();
      }

      // Extract phone number (7 to 15 digits, optionally with +)
      final phoneMatch = RegExp(r'(\+?\d{8,15})').firstMatch(lineWithoutCompanions);
      String phone = '';
      String name = lineWithoutCompanions;

      if (phoneMatch != null) {
        phone = normalizePhone(phoneMatch.group(0)!);
        name = lineWithoutCompanions.replaceFirst(phoneMatch.group(0)!, '').trim();
      }

      String? error;
      if (name.isEmpty) {
        error = 'Missing name';
      } else if (phone.isEmpty || phone.length < 9) {
        error = 'Invalid phone number';
      }

      final isDup = widget.existingPhones.contains(phone) || seenInBatch.contains(phone);
      if (phone.isNotEmpty && !isDup) {
        seenInBatch.add(phone);
      }

      rows.add(ParsedGuestRow(
        name: name,
        phone: phone,
        companions: companions,
        error: error,
        isDuplicate: isDup,
        isSelected: error == null && !isDup,
      ));
    }

    setState(() {
      _parsedRows = rows;
      _isPreviewing = true;
    });
  }

  void _addQuickRow() {
    final name = _quickNameCtrl.text.trim();
    final rawPhone = _quickPhoneCtrl.text.trim();

    if (name.isEmpty) {
      AppToast.error(context, 'Guest name is required');
      return;
    }
    if (rawPhone.isEmpty) {
      AppToast.error(context, 'Guest phone is required');
      return;
    }

    final phone = normalizePhone(rawPhone);
    final isDup = widget.existingPhones.contains(phone) ||
        _quickQueued.any((r) => r.phone == phone);

    setState(() {
      _quickQueued.add(ParsedGuestRow(
        name: name,
        phone: phone,
        companions: _quickCompanions,
        isDuplicate: isDup,
        isSelected: !isDup,
      ));
      _quickNameCtrl.clear();
      _quickPhoneCtrl.clear();
      _quickCompanions = 0;
    });
  }

  Future<void> _submitGuests(List<ParsedGuestRow> rows) async {
    final validRows = rows.where((r) => r.isSelected && r.isValid).toList();
    if (validRows.isEmpty) {
      AppToast.error(context, 'No valid guests selected to add');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final payload = validRows.map((r) => {
        'name': r.name,
        'phone': r.phone,
        'default_companions': r.companions,
        'allowed_companions': r.companions,
      }).toList();

      if (widget.eventId != null && widget.eventId! > 0) {
        final repo = context.read<GuestRepository>();
        final result = await repo.bulkCreateGuests(
          eventId: widget.eventId!,
          guests: payload,
        );

        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          AppToast.success(context, l10n.guestsAddedSuccess(result.createdCount));
          widget.onGuestsAdded?.call();
          Navigator.of(context).pop();
        }
      } else {
        final dirRepo = context.read<DirectoryGuestRepository>();
        final result = await dirRepo.bulkCreate(
          guests: payload,
          groupIds: _selectedGroupIds.isNotEmpty ? _selectedGroupIds.toList() : null,
        );

        if (mounted) {
          final created = result['created_count'] as int? ?? payload.length;
          final l10n = AppLocalizations.of(context)!;
          AppToast.success(context, l10n.guestsAddedSuccess(created));
          context.read<DirectoryGuestsProvider>().refresh();
          widget.onGuestsAdded?.call();
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppToast.error(context, 'Failed to add guests: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark ? const Color(0xFFE4E6EB) : const Color(0xFF050505);
    final textSecondary = isDark ? const Color(0xFFB0B3B8) : const Color(0xFF65676B);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: textSecondary.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // Header Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.addGuestsSheetTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  color: textSecondary,
                ),
              ],
            ),
          ),

          // 3 Phone-First Methods TabBar
          TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF8B6BF7),
            unselectedLabelColor: textSecondary,
            indicatorColor: const Color(0xFF8B6BF7),
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: l10n.pickFromContacts, icon: const Icon(Icons.contacts_rounded, size: 20)),
              Tab(text: l10n.pasteList, icon: const Icon(Icons.paste_rounded, size: 20)),
              Tab(text: l10n.quickAdd, icon: const Icon(Icons.person_add_alt_rounded, size: 20)),
            ],
          ),

          const Divider(height: 1),

          // Tab Bar View
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildContactsTab(l10n, textPrimary, textSecondary),
                _buildPasteListTab(l10n, textPrimary, textSecondary, cardBorder),
                _buildQuickAddTab(l10n, textPrimary, textSecondary, cardBorder),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Method 1: Phone Contacts Picker
  Widget _buildContactsTab(AppLocalizations l10n, Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF8B6BF7).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.contact_phone_rounded, size: 48, color: Color(0xFF8B6BF7)),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.pickFromContacts,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'Select guests directly from your phone address book with instant contact import.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Open Phone Contacts',
            onPressed: () {
              _tabController.animateTo(1);
              AppToast.info(context, 'Tip: Copy phone numbers from contacts and paste in tab 2');
            },
          ),
        ],
      ),
    );
  }

  // Method 2: Paste a List
  Widget _buildPasteListTab(
    AppLocalizations l10n,
    Color textPrimary,
    Color textSecondary,
    Color cardBorder,
  ) {
    if (_isPreviewing) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Preview (${_parsedRows.where((r) => r.isValid && r.isSelected).length} selected)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textPrimary),
                ),
                TextButton(
                  onPressed: () => setState(() => _isPreviewing = false),
                  child: const Text('Edit Text', style: TextStyle(color: Color(0xFF8B6BF7))),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _parsedRows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (ctx, idx) {
                final row = _parsedRows[idx];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: row.error != null
                          ? const Color(0xFFEF4444)
                          : row.isDuplicate
                              ? const Color(0xFFF59E0B)
                              : cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: row.isSelected,
                        activeColor: const Color(0xFF8B6BF7),
                        onChanged: (row.error != null)
                            ? null
                            : (val) => setState(() => row.isSelected = val ?? false),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.name.isNotEmpty ? row.name : '(No Name)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${row.phone} · +${row.companions} companions',
                              style: TextStyle(fontSize: 12, color: textSecondary),
                            ),
                            if (row.error != null)
                              Text(
                                row.error!,
                                style: const TextStyle(fontSize: 11, color: Color(0xFFEF4444)),
                              )
                            else if (row.isDuplicate)
                              const Text(
                                'Duplicate phone number',
                                style: TextStyle(fontSize: 11, color: Color(0xFFF59E0B)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
              label: 'Save Selected Guests',
              isLoading: _isSaving,
              onPressed: () => _submitGuests(_parsedRows),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.pasteListHint,
            style: TextStyle(fontSize: 12, color: textSecondary, height: 1.4),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: AppTextField(
              name: 'pasted_guests',
              controller: _pasteCtrl,
              hintText: 'Ahmed Al-Salem 0501234567 +1\nSara Khalid +966555123456 +2\nMohammed 0541112233',
              maxLines: 12,
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: l10n.validateAndPreview,
            onPressed: _parsePastedText,
          ),
        ],
      ),
    );
  }

  // Method 3: Quick Add Form
  Widget _buildQuickAddTab(
    AppLocalizations l10n,
    Color textPrimary,
    Color textSecondary,
    Color cardBorder,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppTextField(
          name: 'guest_name',
          controller: _quickNameCtrl,
          hintText: 'Guest Full Name',
          prefixIcon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 10),
        AppTextField(
          name: 'guest_phone',
          controller: _quickPhoneCtrl,
          hintText: 'Phone Number (e.g. 0501234567)',
          keyboardType: TextInputType.phone,
          prefixIcon: Icons.phone_outlined,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Allowed Companions',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  onPressed: _quickCompanions > 0
                      ? () => setState(() => _quickCompanions--)
                      : null,
                ),
                Text(
                  '$_quickCompanions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  onPressed: () => setState(() => _quickCompanions++),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Color(0xFF8B6BF7)),
                ),
                onPressed: _addQuickRow,
                icon: const Icon(Icons.add_rounded, color: Color(0xFF8B6BF7)),
                label: Text(
                  l10n.addAnotherBtn,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF8B6BF7)),
                ),
              ),
            ),
          ],
        ),
        if (_quickQueued.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Queued Guests (${_quickQueued.length}):',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textSecondary),
          ),
          const SizedBox(height: 8),
          ..._quickQueued.map((r) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: cardBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${r.name} (${r.phone}) +${r.companions}'),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFEF4444)),
                      onPressed: () => setState(() => _quickQueued.remove(r)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 16),
          AppButton(
            label: 'Save All (${_quickQueued.length})',
            isLoading: _isSaving,
            onPressed: () => _submitGuests(_quickQueued),
          ),
        ],
      ],
    );
  }
}

