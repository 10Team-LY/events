import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/auth_repository.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/more_tab_scaffold.dart';
import '../../../../routing/app_router.dart';
import '../../../guests/presentation/providers/directory_guests_provider.dart';
import '../../../home/presentation/providers/navigation_provider.dart';

class DeleteAccountScreen extends StatefulWidget {
  final AppDatabase? database;
  final AuthRepository? authRepository;
  final Dio? dio;
  final int? graceDaysOverride;
  final Future<void> Function()? csvExportOverride;

  const DeleteAccountScreen({
    super.key,
    this.database,
    this.authRepository,
    this.dio,
    this.graceDaysOverride,
    this.csvExportOverride,
  });

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _formKey = GlobalKey<FormBuilderState>();

  WorkspaceDeleteCounts? _counts;
  bool _isLoadingCounts = true;
  bool _isExportingCsv = false;
  bool _isSubmitting = false;

  String _confirmText = '';
  bool _understood = false;
  String? _inlineError;
  String? _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final authProvider = widget.graceDaysOverride == null
        ? context.read<AuthProvider>()
        : null;
    try {
      final db = widget.database ?? context.read<AppDatabase>();
      final counts = await db.getWorkspaceDeleteCounts();
      if (mounted) {
        setState(() {
          _counts = counts;
          _isLoadingCounts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _counts = const WorkspaceDeleteCounts();
          _isLoadingCounts = false;
        });
      }
    }

    if (authProvider != null && mounted) {
      try {
        await authProvider.fetchUserProfile();
      } catch (_) {}
    }
  }

  bool get _hasValidConfirmWord {
    final trimmed = _confirmText.trim();
    return trimmed.toUpperCase() == 'DELETE' || trimmed == 'حذف';
  }

  bool get _canSubmit {
    if (_isSubmitting) return false;
    if (_counts?.hasLiveEvent == true) return false;
    return _understood && _hasValidConfirmWord;
  }

  void _resetIdempotencyKey() {
    _idempotencyKey = null;
  }

  Future<void> _exportCsv() async {
    if (_isExportingCsv) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isExportingCsv = true);
    try {
      if (widget.csvExportOverride != null) {
        await widget.csvExportOverride!();
      } else {
        await context.read<DirectoryGuestsProvider>().exportCsv();
      }
      if (mounted) {
        AppToast.success(context, l10n.exportGuestsCsvDone);
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(
          context,
          ApiErrorParser.parse(e, defaultMessage: l10n.serverError),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingCsv = false);
      }
    }
  }

  Future<void> _handleDeleteSubmit() async {
    FocusScope.of(context).unfocus();
    if (!_canSubmit) return;

    final l10n = AppLocalizations.of(context)!;
    final allowed = await ConnectivityGate.ensureActionAllowed(
      context,
      action: AppAction.deleteAccount,
    );
    if (!allowed || !mounted) return;

    HapticFeedback.mediumImpact();
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: l10n.deleteAccountConfirmDialogTitle,
      message: l10n.deleteAccountConfirmDialogBody,
      confirmLabel: l10n.deleteAccountSubmitBtn,
      cancelLabel: l10n.cancelBtn,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    _idempotencyKey ??= const Uuid().v4();

    setState(() {
      _isSubmitting = true;
      _inlineError = null;
    });

    try {
      final repo = widget.authRepository ?? AuthRepository();
      final dio = widget.dio ?? DioClient.instance?.dio;
      if (dio == null) {
        throw AuthException(l10n.serverError);
      }
      await repo.deleteAccount(
        dio: dio,
        confirmText: _confirmText.trim(),
        idempotencyKey: _idempotencyKey!,
      );
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      final navProvider = Provider.of<NavigationProvider?>(
        context,
        listen: false,
      );
      final router = GoRouter.maybeOf(context);
      final navigator = Navigator.of(context);
      final successText = l10n.deleteAccountSuccessSnack;

      await authProvider.logout(skipRemoteCleanup: true);
      navProvider?.setIndex(0);

      if (router != null) {
        router.go(RouteNames.authGate);
        final rootCtx = router.routerDelegate.navigatorKey.currentContext;
        if (rootCtx != null && rootCtx.mounted) {
          AppToast.success(rootCtx, successText);
        }
      } else if (mounted) {
        AppToast.success(context, successText);
        if (navigator.canPop()) {
          navigator.popUntil((route) => route.isFirst);
        }
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _inlineError = e.code == 'live_event_in_progress'
            ? l10n.deleteAccountLiveEventBlocker
            : e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _inlineError = ApiErrorParser.parse(
          e,
          defaultMessage: l10n.serverError,
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final authProvider = Provider.of<AuthProvider?>(context);
    final graceDays =
        widget.graceDaysOverride ?? authProvider?.deletionGraceDays ?? 7;

    final counts = _counts ?? const WorkspaceDeleteCounts();

    return MoreTabScaffold(
      title: l10n.deleteAccountScreenTitle,
      scrollable: true,
      body: FormBuilder(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Warning banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.dangerContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colors.danger.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: colors.danger,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.deleteAccountWarningTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.danger,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          graceDays <= 0
                              ? l10n.deleteAccountImmediateWarningBody
                              : l10n.deleteAccountWarningBody(graceDays),
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (counts.hasLiveEvent) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.warningContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.live_tv_rounded,
                      color: colors.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.deleteAccountLiveEventBlocker,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Impact counts card + CSV export
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.deleteAccountImpactTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingCounts)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else ...[
                    _ImpactCountRow(
                      icon: Icons.event_outlined,
                      label: l10n.deleteCountEvents(counts.eventsCount),
                    ),
                    _ImpactCountRow(
                      icon: Icons.people_outline_rounded,
                      label: l10n.deleteCountGuests(counts.guestsCount),
                    ),
                    _ImpactCountRow(
                      icon: Icons.mail_outline_rounded,
                      label: l10n.deleteCountInvitations(
                        counts.invitationsCount,
                      ),
                    ),
                    _ImpactCountRow(
                      icon: Icons.location_on_outlined,
                      label: l10n.deleteCountVenues(counts.venuesCount),
                    ),
                    _ImpactCountRow(
                      icon: Icons.badge_outlined,
                      label: l10n.deleteCountStaff(counts.staffCount),
                    ),
                    _ImpactCountRow(
                      icon: Icons.qr_code_scanner_rounded,
                      label: l10n.deleteCountCheckIns(counts.checkInsCount),
                    ),
                  ],
                  const SizedBox(height: 12),
                  AppButton(
                    label: l10n.exportGuestsCsvFirstBtn,
                    variant: AppButtonVariant.secondary,
                    icon: Icons.file_download_outlined,
                    isLoading: _isExportingCsv,
                    onPressed: _isExportingCsv ? null : _exportCsv,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Word confirmation & understanding card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    name: 'confirm_text',
                    labelText: l10n.deleteAccountConfirmWordPrompt(
                      l10n.deleteAccountConfirmWordValue,
                    ),
                    hintText: l10n.deleteAccountConfirmWordValue,
                    enabled: !_isSubmitting,
                    onChanged: (val) {
                      setState(() {
                        _confirmText = val ?? '';
                        _inlineError = null;
                        _resetIdempotencyKey();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: Colors.transparent,
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _understood,
                      activeColor: colors.danger,
                      onChanged: _isSubmitting
                          ? null
                          : (val) {
                              setState(() {
                                _understood = val ?? false;
                                _inlineError = null;
                              });
                            },
                      title: Text(
                        l10n.deleteAccountUnderstandCheckbox,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_inlineError != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.dangerContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _inlineError!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.danger,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            AppButton(
              label: l10n.deleteAccountSubmitBtn,
              variant: AppButtonVariant.destructive,
              icon: Icons.delete_forever_rounded,
              isLoading: _isSubmitting,
              onPressed: _canSubmit ? _handleDeleteSubmit : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _ImpactCountRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ImpactCountRow({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
