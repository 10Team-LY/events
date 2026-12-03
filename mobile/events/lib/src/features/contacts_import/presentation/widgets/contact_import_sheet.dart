import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_keyboard_aware_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../guests/data/repositories/directory_guest_repository.dart';
import '../../../guests/presentation/providers/directory_guests_provider.dart';
import '../../../staff/data/repositories/staff_repository.dart';
import '../../../staff/presentation/providers/staff_provider.dart';
import '../../data/services/file_picker_service.dart';
import '../../data/services/phone_contacts_service.dart';
import '../../data/services/vcf_parser_service.dart';
import '../../domain/models/import_contact_model.dart';
import '../providers/contact_import_provider.dart';

class ContactImportSheet extends StatefulWidget {
  final ImportTarget target;
  final ImportSource? initialSource;
  final int? eventId;
  final List<String> existingPhones;
  final VoidCallback? onImportCompleted;
  @visibleForTesting
  final List<ImportContactModel>? debugInitialContacts;

  const ContactImportSheet({
    super.key,
    required this.target,
    this.initialSource,
    this.eventId,
    this.existingPhones = const [],
    this.onImportCompleted,
    this.debugInitialContacts,
  });

  /// Displays the contact import sheet starting directly with Phone Contacts.
  static Future<void> showPhoneContacts(
    BuildContext context, {
    required ImportTarget target,
    int? eventId,
    List<String> existingPhones = const [],
    VoidCallback? onImportCompleted,
  }) {
    return AppKeyboardAwareSheet.show(
      context: context,
      builder: (_) => ContactImportSheet(
        target: target,
        initialSource: ImportSource.phoneContacts,
        eventId: eventId,
        existingPhones: existingPhones,
        onImportCompleted: onImportCompleted,
      ),
    );
  }

  /// Displays the contact import sheet starting directly with VCF File picker.
  static Future<void> showVcf(
    BuildContext context, {
    required ImportTarget target,
    int? eventId,
    List<String> existingPhones = const [],
    VoidCallback? onImportCompleted,
  }) {
    return AppKeyboardAwareSheet.show(
      context: context,
      builder: (_) => ContactImportSheet(
        target: target,
        initialSource: ImportSource.vcfFile,
        eventId: eventId,
        existingPhones: existingPhones,
        onImportCompleted: onImportCompleted,
      ),
    );
  }

  /// Displays the contact import sheet with a source chooser (Phone Contacts vs VCF File).
  static Future<void> showChooser(
    BuildContext context, {
    required ImportTarget target,
    int? eventId,
    List<String> existingPhones = const [],
    VoidCallback? onImportCompleted,
  }) {
    return AppKeyboardAwareSheet.show(
      context: context,
      builder: (_) => ContactImportSheet(
        target: target,
        initialSource: null,
        eventId: eventId,
        existingPhones: existingPhones,
        onImportCompleted: onImportCompleted,
      ),
    );
  }

  @override
  State<ContactImportSheet> createState() => _ContactImportSheetState();
}

class _ContactImportSheetState extends State<ContactImportSheet> {
  static const int _maxStaffBatchSize = 50;

  late final ContactImportProvider _provider;
  final PhoneContactsService _phoneContactsService =
      const PhoneContactsService();
  final FilePickerService _filePickerService = const FilePickerService(
    vcfParser: VcfParserService(),
  );

  final TextEditingController _searchCtrl = TextEditingController();

  ImportSource? _activeSource;
  bool _isPermissionDenied = false;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _activeSource = widget.initialSource;

    final db = context.read<AppDatabase?>();
    _provider = ContactImportProvider(
      database: db,
      target: widget.target,
      eventId: widget.eventId,
      existingPhones: widget.existingPhones,
    );

    _searchCtrl.addListener(() {
      _provider.setSearchQuery(_searchCtrl.text);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initAndLoad();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _provider.dispose();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    await _provider.initLocalRecords();
    if (widget.debugInitialContacts != null) {
      if (mounted) {
        setState(() => _activeSource ??= ImportSource.phoneContacts);
      }
      _provider.setContacts(widget.debugInitialContacts!);
      return;
    }
    if (_activeSource == ImportSource.phoneContacts) {
      await _loadPhoneContacts();
    } else if (_activeSource == ImportSource.vcfFile) {
      await _loadVcfFile();
    }
  }

  Future<void> _loadPhoneContacts() async {
    setState(() {
      _activeSource = ImportSource.phoneContacts;
      _isPermissionDenied = false;
    });

    _provider.setLoading(true);

    final perm = await _phoneContactsService.requestPermission();
    if (perm != ContactPermissionState.granted) {
      _provider.setLoading(false);
      if (mounted) {
        setState(() => _isPermissionDenied = true);
      }
      return;
    }

    try {
      final contacts = await _phoneContactsService.getContacts();
      _provider.setContacts(contacts);
    } catch (e) {
      _provider.setError(e.toString());
    } finally {
      _provider.setLoading(false);
    }
  }

  Future<void> _loadVcfFile() async {
    setState(() {
      _activeSource = ImportSource.vcfFile;
      _isPermissionDenied = false;
    });

    _provider.setLoading(true);

    try {
      final contacts = await _filePickerService.pickAndParseVcf();
      if (contacts == null) {
        // User cancelled file picker
        if (_provider.totalCount == 0) {
          setState(() => _activeSource = null);
        }
        _provider.setLoading(false);
        return;
      }
      _provider.setContacts(contacts);
    } catch (e) {
      _provider.setError(e.toString());
    } finally {
      _provider.setLoading(false);
    }
  }

  Future<void> _confirmImport() async {
    final l10n = AppLocalizations.of(context)!;
    final selected = _provider.getSelectedValidContacts();

    if (selected.isEmpty) {
      AppToast.warning(context, l10n.noGuestsToAdd);
      return;
    }

    if (widget.target == ImportTarget.staff &&
        selected.length > _maxStaffBatchSize) {
      AppToast.warning(
        context,
        l10n.staffImportBatchLimitError(_maxStaffBatchSize),
      );
      return;
    }

    setState(() => _isImporting = true);

    try {
      if (widget.target == ImportTarget.guests) {
        // Import Guests: Always import into the permanent Tenant Directory.
        // Event attendee selection is handled explicitly by the user in SelectGuestsSheet.
        final payload = selected
            .map(
              (c) => {
                'name': c.name,
                'phone': c.selectedPhone,
                if (c.selectedEmail != null && c.selectedEmail!.isNotEmpty)
                  'email': c.selectedEmail,
                'default_companions': 0,
                'allowed_companions': 0,
              },
            )
            .toList();

        final dirRepo = context.read<DirectoryGuestRepository>();
        final result = await dirRepo.bulkCreate(guests: payload);

        if (!mounted) return;
        final created = result['created_count'] as int? ?? 0;
        final updated = result['updated_count'] as int? ?? 0;
        final total = created + updated;
        AppToast.success(context, l10n.guestsImportSuccess(total));
        context.read<DirectoryGuestsProvider>().refresh();

        // Trigger single background delta sync after batch persistence
        try {
          context
              .read<SyncService?>()
              ?.syncDelta(source: 'guests_import', force: true)
              .ignore();
        } catch (_) {}
      } else {
        // Import Staff
        final staffRepo = context.read<StaffRepository>();
        final staffPayload = selected
            .map(
              (c) => {
                'full_name': c.name,
                'phone_number': c.selectedPhone,
                if (c.selectedEmail != null && c.selectedEmail!.isNotEmpty)
                  'email': c.selectedEmail,
              },
            )
            .toList();

        final result = await staffRepo.bulkCreateStaff(
          staff: staffPayload,
          eventIds: widget.eventId != null ? [widget.eventId!] : null,
        );

        if (!mounted) return;
        AppToast.success(context, l10n.staffImportSuccess(result.createdCount));
        context.read<StaffProvider>().refreshStaff();

        // Trigger single background delta sync after batch persistence
        try {
          context
              .read<SyncService?>()
              ?.syncDelta(source: 'staff_import', force: true)
              .ignore();
        } catch (_) {}
      }

      widget.onImportCompleted?.call();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(
          context,
          ApiErrorParser.parse(e, locale: l10n.localeName),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  void _showPhoneNumberPicker(ImportContactModel contact) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            l10n.selectPhoneTitle,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.selectPhoneDesc,
                style: TextStyle(fontSize: 13, color: colors.textSecondary),
              ),
              const SizedBox(height: 12),
              ...contact.phoneNumbers.map((phone) {
                final isSelected =
                    contact.selectedPhone ==
                    ContactImportProvider.normalizePhone(phone);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: isSelected ? colors.accent : colors.textSecondary,
                  ),
                  title: Text(
                    phone,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: colors.textPrimary,
                    ),
                  ),
                  onTap: () {
                    _provider.selectPhoneNumber(contact, phone);
                    Navigator.of(ctx).pop();
                  },
                );
              }),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                MaterialLocalizations.of(context).closeButtonLabel,
                style: TextStyle(color: colors.accent),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;

    return AnimatedBuilder(
      animation: _provider,
      builder: (context, _) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.90,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // 1. Fixed Header
              _buildHeader(l10n, colors),

              // 2. Body View (Chooser, Permission Denied, or Contact List)
              Expanded(
                child: _activeSource == null
                    ? _buildSourceChooser(l10n, colors)
                    : _isPermissionDenied
                    ? _buildPermissionDeniedView(l10n, colors)
                    : _buildContactList(l10n, colors),
              ),

              // 3. Sticky Action Footer
              if (_activeSource != null &&
                  !_isPermissionDenied &&
                  _provider.totalCount > 0)
                _buildActionFooter(l10n, colors),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(AppLocalizations l10n, AppColors colors) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),
        Container(
          width: 38,
          height: 4,
          decoration: BoxDecoration(
            color: colors.textSecondary.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.importContactsTitle,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
                color: colors.textSecondary,
              ),
            ],
          ),
        ),
        Divider(height: 1, color: colors.border),
      ],
    );
  }

  Widget _buildSourceChooser(AppLocalizations l10n, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            l10n.chooseImportMethod,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          _buildSourceOptionTile(
            icon: Icons.contacts_rounded,
            title: l10n.importFromContacts,
            subtitle: l10n.phoneContactsDesc,
            color: colors.accent,
            onTap: _loadPhoneContacts,
            colors: colors,
          ),
          const SizedBox(height: 14),
          _buildSourceOptionTile(
            icon: Icons.upload_file_rounded,
            title: l10n.importFromVcf,
            subtitle: l10n.vcfFileDesc,
            color: const Color(0xFF10B981),
            onTap: _loadVcfFile,
            colors: colors,
          ),
        ],
      ),
    );
  }

  Widget _buildSourceOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    required AppColors colors,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
          color: colors.surfaceSunken,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDeniedView(AppLocalizations l10n, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.danger.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.no_accounts_rounded,
              size: 48,
              color: colors.danger,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.contactsPermissionRequired,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.contactsPermissionRequiredDesc,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          AppButton(
            label: l10n.openSettings,
            icon: Icons.settings_rounded,
            onPressed: () => _phoneContactsService.openSettings(),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() => _activeSource = null),
            child: Text(
              l10n.chooseImportMethod,
              style: TextStyle(color: colors.accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactList(AppLocalizations l10n, AppColors colors) {
    if (_provider.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: colors.accent),
            const SizedBox(height: 12),
            Text(
              l10n.importingContacts,
              style: TextStyle(color: colors.textSecondary),
            ),
          ],
        ),
      );
    }

    final filtered = _provider.filteredContacts;

    return Column(
      children: [
        // Search Input
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: AppTextField(
            name: 'contact_search',
            controller: _searchCtrl,
            hintText: l10n.localeName.startsWith('ar')
                ? 'البحث بالاسم أو برقم الهاتف...'
                : 'Search by name or phone...',
            prefixIcon: Icons.search_rounded,
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () => _searchCtrl.clear(),
                  )
                : null,
          ),
        ),

        // Filter Bar (All, Valid, Duplicates, Invalid)
        AppFilterBar(
          children: [
            AppFilterChip(
              label: l10n.allFilter,
              count: _provider.totalCount,
              isSelected: _provider.currentFilter == ContactFilter.all,
              onTap: () => _provider.setFilter(ContactFilter.all),
            ),
            AppFilterChip(
              label: l10n.validFilter,
              count: _provider.validCount,
              isSelected: _provider.currentFilter == ContactFilter.valid,
              onTap: () => _provider.setFilter(ContactFilter.valid),
            ),
            AppFilterChip(
              label: l10n.duplicatesFilter,
              count: _provider.duplicateCount,
              isSelected: _provider.currentFilter == ContactFilter.duplicates,
              onTap: () => _provider.setFilter(ContactFilter.duplicates),
            ),
            AppFilterChip(
              label: l10n.invalidFilter,
              count: _provider.invalidCount,
              isSelected: _provider.currentFilter == ContactFilter.invalid,
              onTap: () => _provider.setFilter(ContactFilter.invalid),
            ),
          ],
        ),

        // Selection Controls Row
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.target == ImportTarget.staff
                      ? '${filtered.length} ${l10n.localeName.startsWith('ar') ? 'جهة اتصال' : 'contacts'} • ${l10n.selectedCountLabel(_provider.selectedCount)}'
                      : '${filtered.length} ${l10n.localeName.startsWith('ar') ? 'جهة اتصال' : 'contacts'}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              if (widget.target == ImportTarget.guests)
                TextButton.icon(
                  onPressed: _provider.isAllSelected
                      ? _provider.deselectAll
                      : _provider.selectAll,
                  icon: Icon(
                    _provider.isAllSelected
                        ? Icons.deselect_rounded
                        : Icons.select_all_rounded,
                    size: 16,
                    color: colors.accent,
                  ),
                  label: Text(
                    _provider.isAllSelected
                        ? l10n.deselectAll
                        : l10n.selectAll,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colors.accent,
                    ),
                  ),
                )
              else if (_provider.selectedCount > 0)
                TextButton.icon(
                  onPressed: _provider.deselectAll,
                  icon: Icon(
                    Icons.deselect_rounded,
                    size: 16,
                    color: colors.accent,
                  ),
                  label: Text(
                    l10n.deselectAll,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colors.accent,
                    ),
                  ),
                ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Scrollable Contact List
        Expanded(
          child: filtered.isEmpty
              ? AppEmptyState(
                  icon: Icons.contact_page_outlined,
                  title: l10n.noContactsFound,
                  description: l10n.noContactsFoundDesc,
                  actionLabel: _searchCtrl.text.isNotEmpty
                      ? l10n.clearFilter
                      : null,
                  onAction: _searchCtrl.text.isNotEmpty
                      ? () => _searchCtrl.clear()
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, idx) {
                    final contact = filtered[idx];
                    return _buildContactTile(contact, l10n, colors);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildContactTile(
    ImportContactModel contact,
    AppLocalizations l10n,
    AppColors colors,
  ) {
    final hasError = contact.validationError != null;
    final isDup = contact.isDuplicate;

    final borderColor = hasError
        ? colors.danger
        : isDup
        ? const Color(0xFFF59E0B)
        : contact.isSelected
        ? colors.accent
        : colors.border;

    return InkWell(
      onTap: (hasError || isDup)
          ? null
          : () => _provider.toggleSelection(contact),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.surfaceSunken,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: contact.isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Checkbox(
              value: contact.isSelected,
              onChanged: (hasError || isDup)
                  ? null
                  : (_) => _provider.toggleSelection(contact),
              activeColor: colors.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            CircleAvatar(
              radius: 18,
              backgroundColor: colors.accent.withValues(alpha: 0.15),
              child: Text(
                contact.initials,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        contact.selectedPhone,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                      if (contact.hasMultiplePhones) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _showPhoneNumberPicker(contact),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '+${contact.phoneNumbers.length} phones',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: colors.accent,
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 14,
                                  color: colors.accent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (contact.selectedEmail != null &&
                      contact.selectedEmail!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      contact.selectedEmail!,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isDup)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.duplicateBadge,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              )
            else if (hasError)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.danger.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.missingInfoBadge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colors.danger,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionFooter(AppLocalizations l10n, AppColors colors) {
    final count = _provider.selectedCount;
    final label = widget.target == ImportTarget.guests
        ? l10n.importGuestsBtn(count)
        : l10n.importStaffBtn(count);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              l10n.importSummary(
                _provider.selectedCount,
                _provider.duplicateCount,
                _provider.invalidCount,
              ),
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
          ),
          AppButton(
            label: label,
            icon: Icons.check_circle_outline_rounded,
            isLoading: _isImporting,
            onPressed: count > 0 ? _confirmImport : null,
          ),
        ],
      ),
    );
  }
}
