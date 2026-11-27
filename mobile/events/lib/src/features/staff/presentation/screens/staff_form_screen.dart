import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:events/l10n/app_localizations.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../events/data/repositories/events_repository.dart';
import '../../../home/data/models/event_summary_model.dart';
import '../../data/models/staff_member_model.dart';
import '../../data/repositories/staff_repository.dart';
import '../providers/staff_provider.dart';
import '../widgets/credentials_sheet.dart';
import '../widgets/staff_form_sheet.dart';

class StaffFormScreen extends StatefulWidget {
  final StaffMemberModel? initialStaff;

  const StaffFormScreen({super.key, this.initialStaff});

  static Future<bool?> push(
    BuildContext context, {
    StaffMemberModel? initialStaff,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StaffFormScreen(initialStaff: initialStaff),
      ),
    );
  }

  /// Displays the staff creation/editing flow as a keyboard-aware bottom sheet.
  static Future<bool?> showSheet(
    BuildContext context, {
    StaffMemberModel? initialStaff,
    VoidCallback? onStaffSaved,
  }) {
    return StaffFormSheet.show(
      context,
      initialStaff: initialStaff,
      onStaffSaved: onStaffSaved,
    );
  }

  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _fullPhoneNumber = '';
  String _selectedRole = 'gate_scanner';

  final Set<int> _selectedEventIds = {};
  List<EventSummaryModel> _availableEvents = [];
  bool _isLoadingEvents = true;
  bool _isSaving = false;

  bool get isEdit => widget.initialStaff != null;

  @override
  void initState() {
    super.initState();
    final staff = widget.initialStaff;
    if (staff != null) {
      _nameCtrl.text = staff.fullName;
      _phoneCtrl.text = staff.phoneNumber;
      _fullPhoneNumber = staff.phoneNumber;
      _emailCtrl.text = staff.email;
      if (staff.defaultRole.isNotEmpty) {
        _selectedRole = staff.defaultRole;
      }
      _selectedEventIds.addAll(staff.assignedEvents.map((e) => e.id));
    }

    _loadAvailableEvents();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAvailableEvents() async {
    try {
      final eventsRepo = context.read<EventsRepository>();
      final result = await eventsRepo.fetchEvents(status: 'upcoming');
      if (mounted) {
        setState(() {
          _availableEvents = result.events;
          _isLoadingEvents = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingEvents = false);
      }
    }
  }

  Future<void> _saveStaff() async {
    if (!_formKey.currentState!.validate()) return;

    if (!isEdit) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.createStaff,
      );
      if (!allowed || !mounted) return;
    }

    setState(() => _isSaving = true);
    final staffProv = context.read<StaffProvider>();

    final fullName = _nameCtrl.text.trim();
    final phone = _fullPhoneNumber.isNotEmpty
        ? _fullPhoneNumber
        : _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();

    try {
      if (!isEdit) {
        // Create Mode
        final response = await staffProv.createStaff(
          fullName: fullName,
          phoneNumber: phone,
          email: email.isNotEmpty ? email : null,
          defaultRole: _selectedRole,
          eventIds: _selectedEventIds.toList(),
        );

        if (!mounted) return;
        setState(() => _isSaving = false);

        // Show CredentialsSheet
        await CredentialsSheet.show(
          context,
          fullName: response.staff.fullName,
          phoneNumber: response.staff.phoneNumber,
          temporaryPassword: response.temporaryPassword,
        );

        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        // Edit Mode
        final staffId = widget.initialStaff!.id;
        await staffProv.updateStaff(
          staffId,
          fullName: fullName,
          phoneNumber: phone,
          email: email.isNotEmpty ? email : null,
          defaultRole: _selectedRole,
        );

        // Update assigned events
        await staffProv.assignEvents(staffId, _selectedEventIds.toList());

        if (!mounted) return;
        setState(() => _isSaving = false);
        final l10n = AppLocalizations.of(context);
        AppToast.success(
          context,
          l10n?.staffUpdatedSuccess ?? 'Staff details updated successfully',
        );
        Navigator.of(context).pop(true);
      }
    } on StaffLimitReachedException catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppToast.error(context, e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        final parsed = ApiErrorParser.parse(e);
        AppToast.error(context, parsed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final scaffoldBg = colors.background;
    final cardBg = colors.surface;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          isEdit
              ? (l10n?.editStaff ?? 'Edit Staff Member')
              : (l10n?.addStaff ?? 'Add Staff Member'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
        ),
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      body: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: SafeArea(
          top: false,
          bottom: keyboardInset == 0,
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Staff Details Card
                      ElevatedFieldCard(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n?.staffInfoUpper ?? 'STAFF INFORMATION',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Full Name Field
                              AppTextField(
                                name: 'full_name',
                                labelText:
                                    '${l10n?.staffName ?? 'Full Name'} *',
                                controller: _nameCtrl,
                                hintText:
                                    l10n?.staffNameHint ??
                                    'e.g. Ahmad Al-Mansoor',
                                prefixIcon: Icons.person_outline_rounded,
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return l10n?.fullNameRequired ??
                                        'Full name is required';
                                  }
                                  if (val.trim().length < 2) {
                                    return l10n?.nameMinLength ??
                                        'Name must be at least 2 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // Phone Number Field with Country Prefix (Read-only in Edit Mode)
                              AppPhoneField(
                                initialValue: widget.initialStaff?.phoneNumber,
                                labelText:
                                    '${l10n?.staffPhone ?? 'Phone Number'} *',
                                readOnly: isEdit,
                                helperText: isEdit
                                    ? 'Phone number cannot be modified after account creation.'
                                    : null,
                                onChanged: (full) {
                                  _fullPhoneNumber = full;
                                  _phoneCtrl.text = full;
                                },
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return l10n?.phoneRequired ??
                                        'Phone number is required';
                                  }
                                  final clean = val.replaceAll(
                                    RegExp(r'[\s\-\(\)\+]'),
                                    '',
                                  );
                                  if (clean.length < 8) {
                                    return l10n?.invalidPhone ??
                                        'Please enter a valid phone number';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // Email Field (Optional)
                              AppTextField(
                                name: 'email',
                                labelText:
                                    l10n?.staffEmail ??
                                    'Email Address (Optional)',
                                controller: _emailCtrl,
                                hintText:
                                    l10n?.staffEmailHint ?? 'staff@example.com',
                                prefixIcon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                validator: (val) {
                                  if (val != null && val.trim().isNotEmpty) {
                                    final emailRegex = RegExp(
                                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                    );
                                    if (!emailRegex.hasMatch(val.trim())) {
                                      return l10n?.invalidEmail ??
                                          'Invalid email address';
                                    }
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Role Selection
                              Text(
                                l10n?.localeName == 'ar'
                                    ? 'الدور الافتراضي والصلاحيات'
                                    : 'Default Role & Capabilities',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildRoleChip(
                                    roleKey: 'gate_scanner',
                                    label: l10n?.localeName == 'ar'
                                        ? 'ماسح البوابة'
                                        : 'Gate Scanner',
                                    icon: Icons.qr_code_scanner_rounded,
                                  ),
                                  _buildRoleChip(
                                    roleKey: 'reception',
                                    label: l10n?.localeName == 'ar'
                                        ? 'استقبال'
                                        : 'Reception',
                                    icon: Icons.how_to_reg_rounded,
                                  ),
                                  _buildRoleChip(
                                    roleKey: 'usher',
                                    label: l10n?.localeName == 'ar'
                                        ? 'مرشد'
                                        : 'Usher',
                                    icon: Icons.person_pin_circle_rounded,
                                  ),
                                  _buildRoleChip(
                                    roleKey: 'supervisor',
                                    label: l10n?.localeName == 'ar'
                                        ? 'مشرف ميداني'
                                        : 'Supervisor',
                                    icon: Icons.shield_rounded,
                                    isSupervisor: true,
                                  ),
                                ],
                              ),
                              if (_selectedRole == 'supervisor') ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: colors.success.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: colors.success.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.stars_rounded,
                                        size: 18,
                                        color: colors.success,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          l10n?.localeName == 'ar'
                                              ? 'المشرف يمكنه إنشاء فعاليات خاصة به وإدارتها، وتوجيه ومتابعة بوابات الدخول والمهام.'
                                              : 'Supervisors can create and manage their own events, supervise gate staff, seating and tasks.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colors.success,
                                            height: 1.3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Assign to Events Card
                      ElevatedFieldCard(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    l10n?.assignToEventsUpper ??
                                        'ASSIGN TO EVENTS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: textSecondary,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  if (_selectedEventIds.isNotEmpty)
                                    Text(
                                      l10n?.selectedEventsCount(
                                            _selectedEventIds.length,
                                          ) ??
                                          '${_selectedEventIds.length} selected',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: colors.accent,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                l10n?.assignEventsDescription ??
                                    'Staff will only be able to scan tickets and view attendee lists for assigned events.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),

                              if (_isLoadingEvents)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: colors.accent,
                                    ),
                                  ),
                                )
                              else if (_availableEvents.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(
                                    l10n?.noUpcomingEventsToAssign ??
                                        'No upcoming events available to assign.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: textSecondary,
                                    ),
                                  ),
                                )
                              else
                                Column(
                                  children: _availableEvents.map((event) {
                                    final isAssigned = _selectedEventIds
                                        .contains(event.id);
                                    final dateStr = DateFormat(
                                      'yyyy-MM-dd',
                                    ).format(event.date);
                                    return CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      activeColor: colors.accent,
                                      checkColor: colors.textOnAccent,
                                      value: isAssigned,
                                      title: Text(
                                        event.title,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '$dateStr • ${event.effectiveVenueName}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: textSecondary,
                                        ),
                                      ),
                                      onChanged: (val) {
                                        setState(() {
                                          if (val == true) {
                                            _selectedEventIds.add(event.id);
                                          } else {
                                            _selectedEventIds.remove(event.id);
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: AppButton(
                    label: isEdit
                        ? (l10n?.saveChangesBtn ?? 'Save Changes')
                        : (l10n?.createStaffSubmitBtn ??
                              'Create Staff & Generate Credentials'),
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _saveStaff,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleChip({
    required String roleKey,
    required String label,
    required IconData icon,
    bool isSupervisor = false,
  }) {
    final colors = context.colors;
    final isSelected = _selectedRole == roleKey;

    final selectedBg = isSupervisor
        ? colors.success.withValues(alpha: 0.15)
        : colors.accent.withValues(alpha: 0.15);
    final selectedBorder = isSupervisor ? colors.success : colors.accent;
    final selectedText = isSupervisor ? colors.success : colors.accent;

    return InkWell(
      onTap: () => setState(() => _selectedRole = roleKey),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? selectedBorder : colors.border,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? selectedText : colors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? selectedText : colors.textPrimary,
              ),
            ),
            if (isSupervisor) ...[
              const SizedBox(width: 4),
              Icon(Icons.star_rounded, size: 14, color: colors.success),
            ],
          ],
        ),
      ),
    );
  }
}
