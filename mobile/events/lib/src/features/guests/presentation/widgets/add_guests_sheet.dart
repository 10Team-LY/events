import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_normalizer.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/repositories/guest_repository.dart';
import '../../data/repositories/directory_guest_repository.dart';
import '../providers/directory_guests_provider.dart';
import '../../../contacts_import/domain/models/import_contact_model.dart';
import '../../../contacts_import/presentation/widgets/contact_import_sheet.dart';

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

  bool get isValid =>
      error == null && !isDuplicate && name.isNotEmpty && phone.isNotEmpty;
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

class AddGuestsSheetState extends State<AddGuestsSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<int> _selectedGroupIds = {};

  // Method 1 (Quick Add) Controllers & Queued List
  final _quickNameCtrl = TextEditingController();
  final _quickPhoneCtrl = TextEditingController();
  int _quickCompanions = 0;
  final List<ParsedGuestRow> _quickQueued = [];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _quickNameCtrl.dispose();
    _quickPhoneCtrl.dispose();
    super.dispose();
  }

  static String normalizePhone(String raw) {
    return PhoneNormalizer.toE164(raw, fallbackCountryCode: '218') ?? raw;
  }

  void _addQuickRow() {
    final l10n = AppLocalizations.of(context)!;
    final name = _quickNameCtrl.text.trim();
    final rawPhone = _quickPhoneCtrl.text.trim();

    if (name.isEmpty) {
      AppToast.error(context, l10n.guestNameRequired);
      return;
    }
    if (rawPhone.isEmpty) {
      AppToast.error(context, l10n.guestPhoneRequired);
      return;
    }

    final phone = normalizePhone(rawPhone);
    final isDup =
        widget.existingPhones.contains(phone) ||
        _quickQueued.any((r) => r.phone == phone);

    if (isDup) {
      AppToast.warning(context, l10n.guestPhoneAlreadyExists);
      return;
    }

    setState(() {
      _quickQueued.add(
        ParsedGuestRow(
          name: name,
          phone: phone,
          companions: _quickCompanions,
          isDuplicate: false,
          isSelected: true,
        ),
      );
      _quickNameCtrl.clear();
      _quickPhoneCtrl.clear();
      _quickCompanions = 0;
    });
  }

  Future<void> _handleQuickAddSave() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _quickNameCtrl.text.trim();
    final rawPhone = _quickPhoneCtrl.text.trim();

    final rowsToSubmit = List<ParsedGuestRow>.from(_quickQueued);

    // If current inputs are filled, validate and include them in the submission
    if (name.isNotEmpty || rawPhone.isNotEmpty) {
      if (name.isEmpty) {
        AppToast.error(context, l10n.guestNameRequired);
        return;
      }
      if (rawPhone.isEmpty) {
        AppToast.error(context, l10n.guestPhoneRequired);
        return;
      }

      final phone = normalizePhone(rawPhone);
      final isDup =
          widget.existingPhones.contains(phone) ||
          rowsToSubmit.any((r) => r.phone == phone);

      if (isDup) {
        AppToast.warning(context, l10n.guestPhoneAlreadyExists);
        return;
      }

      rowsToSubmit.add(
        ParsedGuestRow(
          name: name,
          phone: phone,
          companions: _quickCompanions,
          isDuplicate: false,
          isSelected: true,
        ),
      );
    }

    if (rowsToSubmit.isEmpty) {
      AppToast.error(context, l10n.noGuestsToAdd);
      return;
    }

    await _submitGuests(rowsToSubmit);
  }

  Future<void> _submitGuests(List<ParsedGuestRow> rows) async {
    final l10n = AppLocalizations.of(context)!;
    final validRows = rows.where((r) => r.isSelected && r.isValid).toList();
    if (validRows.isEmpty) {
      AppToast.error(context, l10n.noGuestsToAdd);
      return;
    }

    final allowed = await ConnectivityGate.ensureActionAllowed(
      context,
      action: AppAction.createGuest,
    );
    if (!allowed || !mounted) return;

    setState(() => _isSaving = true);

    try {
      final payload = validRows
          .map(
            (r) => {
              'name': r.name,
              'phone': r.phone,
              'default_companions': r.companions,
              'allowed_companions': r.companions,
            },
          )
          .toList();

      if (widget.eventId != null && widget.eventId! > 0) {
        final repo = context.read<GuestRepository>();
        final result = await repo.bulkCreateGuests(
          eventId: widget.eventId!,
          guests: payload,
        );

        if (!mounted) return;

        final created = result.createdCount;
        final duplicates = result.duplicatesCount;
        final errors = result.errors;

        if (created == 0) {
          setState(() => _isSaving = false);
          if (duplicates > 0) {
            AppToast.warning(context, l10n.guestPhoneAlreadyExists);
            return;
          }
          if (errors.isNotEmpty) {
            final firstErr = errors.first;
            final msg = ApiErrorParser.parse(firstErr, locale: l10n.localeName);
            AppToast.error(context, msg);
            return;
          }
          AppToast.warning(context, l10n.guestPhoneAlreadyExists);
          return;
        }

        if (duplicates > 0) {
          AppToast.info(
            context,
            l10n.guestsAddedWithDuplicates(created, duplicates),
          );
        } else {
          AppToast.success(context, l10n.guestsAddedSuccess(created));
        }
        widget.onGuestsAdded?.call();
        Navigator.of(context).pop();
      } else {
        final dirRepo = context.read<DirectoryGuestRepository>();
        final result = await dirRepo.bulkCreate(
          guests: payload,
          groupIds: _selectedGroupIds.isNotEmpty
              ? _selectedGroupIds.toList()
              : null,
        );

        if (!mounted) return;

        final created = result['created_count'] as int? ?? 0;
        final updated = result['updated_count'] as int? ?? 0;
        final totalSuccessful = created + updated;
        final duplicatesList = result['duplicates'] as List? ?? [];
        final duplicates =
            result['duplicates_count'] as int? ?? duplicatesList.length;
        final errors = result['errors'] as List? ?? [];

        if (totalSuccessful == 0) {
          setState(() => _isSaving = false);
          if (duplicates > 0) {
            AppToast.warning(context, l10n.guestPhoneAlreadyExists);
            return;
          }
          if (errors.isNotEmpty) {
            final firstErr = errors.first;
            final msg = ApiErrorParser.parse(firstErr, locale: l10n.localeName);
            AppToast.error(context, msg);
            return;
          }
          AppToast.warning(context, l10n.guestPhoneAlreadyExists);
          return;
        }

        if (duplicates > 0) {
          AppToast.info(
            context,
            l10n.guestsAddedWithDuplicates(totalSuccessful, duplicates),
          );
        } else {
          AppToast.success(context, l10n.guestsAddedSuccess(totalSuccessful));
        }
        if (widget.onGuestsAdded != null) {
          widget.onGuestsAdded!();
        } else {
          context.read<DirectoryGuestsProvider>().refresh();
        }
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppToast.error(
          context,
          ApiErrorParser.parse(e, locale: l10n.localeName),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            const SizedBox(height: 10),
            Container(
              width: 38,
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

            // 2 Phone-First Methods TabBar
            TabBar(
              controller: _tabController,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              labelColor: const Color(0xFF8B6BF7),
              unselectedLabelColor: textSecondary,
              indicatorColor: const Color(0xFF8B6BF7),
              indicatorWeight: 3,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              tabs: [
                Tab(
                  text: l10n.quickAdd,
                  icon: const Icon(Icons.person_add_alt_rounded, size: 20),
                ),
                Tab(
                  text: l10n.pickFromContacts,
                  icon: const Icon(Icons.contacts_rounded, size: 20),
                ),
              ],
            ),

            const Divider(height: 1),

            // Tab Bar View
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildQuickAddTab(
                    l10n,
                    textPrimary,
                    textSecondary,
                    cardBorder,
                    keyboardInset,
                  ),
                  _buildContactsTab(l10n, textPrimary, textSecondary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Method 1: Phone Contacts & VCF Picker
  Widget _buildContactsTab(
    AppLocalizations l10n,
    Color textPrimary,
    Color textSecondary,
  ) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF8B6BF7).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.contact_phone_rounded,
              size: 44,
              color: Color(0xFF8B6BF7),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.importContactsTitle,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.chooseImportMethod,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          // Option 1: Phone Contacts
          InkWell(
            onTap: () {
              ContactImportSheet.showPhoneContacts(
                context,
                target: ImportTarget.guests,
                eventId: null,
                existingPhones: widget.existingPhones,
                onImportCompleted: () {
                  widget.onGuestsAdded?.call();
                  Navigator.of(context).pop();
                },
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
                color: colors.surfaceSunken,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.contacts_rounded,
                      color: colors.accent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.importFromContacts,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.phoneContactsDesc,
                          style: TextStyle(fontSize: 11, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Option 2: VCF File
          InkWell(
            onTap: () {
              ContactImportSheet.showVcf(
                context,
                target: ImportTarget.guests,
                eventId: null,
                existingPhones: widget.existingPhones,
                onImportCompleted: () {
                  widget.onGuestsAdded?.call();
                  Navigator.of(context).pop();
                },
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
                color: colors.surfaceSunken,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.upload_file_rounded,
                      color: Color(0xFF10B981),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.importFromVcf,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.vcfFileDesc,
                          style: TextStyle(fontSize: 11, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Method 2: Quick Add Form
  Widget _buildQuickAddTab(
    AppLocalizations l10n,
    Color textPrimary,
    Color textSecondary,
    Color cardBorder,
    double keyboardInset,
  ) {
    final hasQueued = _quickQueued.isNotEmpty;
    final hasCurrentDraft =
        _quickNameCtrl.text.trim().isNotEmpty ||
        _quickPhoneCtrl.text.trim().isNotEmpty;
    final totalCount = _quickQueued.length + (hasCurrentDraft ? 1 : 0);

    return Column(
      children: [
        // 1. Scrollable Form Content Area
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppTextField(
                name: 'guest_name',
                controller: _quickNameCtrl,
                hintText: l10n.guestNameHint,
                prefixIcon: Icons.person_outline_rounded,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              AppPhoneField(
                hintText: '09xxxxxxxx',
                onChanged: (full) {
                  _quickPhoneCtrl.text = full;
                  setState(() {});
                },
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.allowedCompanionsLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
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
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        onPressed: () => setState(() => _quickCompanions++),
                      ),
                    ],
                  ),
                ],
              ),
              if (hasQueued) ...[
                const SizedBox(height: 16),
                Text(
                  '${l10n.queuedGuestsCount} (${_quickQueued.length}):',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ..._quickQueued.map(
                  (r) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${r.name} (${r.phone}) +${r.companions}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Color(0xFFEF4444),
                          ),
                          onPressed: () =>
                              setState(() => _quickQueued.remove(r)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // 2. Fixed Action Footer (Anchored above virtual keyboard, respecting SafeArea)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: cardBorder.withValues(alpha: 0.8),
                width: 1.0,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            bottom: keyboardInset == 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Primary CTA Button: Save Guest (or Save All)
                AppButton(
                  label: hasQueued && totalCount > 1
                      ? l10n.saveAllGuestsBtn(totalCount)
                      : l10n.saveGuestBtn,
                  isLoading: _isSaving,
                  onPressed: _handleQuickAddSave,
                ),
                const SizedBox(height: 8),
                // Secondary Action: Add Another to Queue
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: const BorderSide(color: Color(0xFF8B6BF7)),
                  ),
                  onPressed: _addQuickRow,
                  icon: const Icon(Icons.add_rounded, color: Color(0xFF8B6BF7)),
                  label: Text(
                    l10n.addAnotherBtn,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B6BF7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
