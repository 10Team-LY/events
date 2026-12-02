import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/network/connectivity/connectivity_monitor.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/elevated_card.dart';
import '../../../events/data/repositories/events_repository.dart';
import '../../data/invitations_repository.dart';

class InvitationDesignerArgs {
  final int? eventId;
  final String eventTitle;
  final DateTime? eventDate;
  final String venueName;
  final String venueAddress;
  final String accessMode;
  final Map<String, dynamic> initialConfig;
  final bool hasAlreadySentCard;

  const InvitationDesignerArgs({
    this.eventId,
    this.eventTitle = '',
    this.eventDate,
    this.venueName = '',
    this.venueAddress = '',
    this.accessMode = 'event_pass',
    this.initialConfig = const {},
    this.hasAlreadySentCard = false,
  });
}

class InvitationDesignerScreen extends StatefulWidget {
  final InvitationDesignerArgs args;
  final InvitationsRepository? repositoryOverride;
  final EventsRepository? eventsRepositoryOverride;
  final Duration previewDebounceDuration;
  final bool bypassConnectivityCheck;

  const InvitationDesignerScreen({
    super.key,
    required this.args,
    this.repositoryOverride,
    this.eventsRepositoryOverride,
    this.previewDebounceDuration = const Duration(milliseconds: 600),
    this.bypassConnectivityCheck = false,
  });

  @override
  State<InvitationDesignerScreen> createState() =>
      _InvitationDesignerScreenState();
}

class _InvitationDesignerScreenState extends State<InvitationDesignerScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  InvitationsRepository? _repo;

  bool _isLoadingCatalog = true;
  String? _catalogError;
  InvitationCatalog? _catalog;

  String _selectedCategory = 'wedding';
  String? _selectedTemplateId;
  String? _selectedPaletteId;
  final Map<String, TextEditingController> _fieldControllers = {};
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _sampleGuestController = TextEditingController();
  String _messageLang = 'ar';

  // Live preview state
  Timer? _debounce;
  CancelToken? _previewCancelToken;
  Uint8List? _previewBytes;
  bool _isPreviewLoading = false;
  String? _previewError;
  bool _isRateLimited = false;

  // Message preview state
  String _renderedMessage = '';
  List<String> _messageWarnings = const [];
  bool _isSaving = false;
  bool _hasSentPass = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _hasSentPass = widget.args.hasAlreadySentCard;

    final initCfg = widget.args.initialConfig;
    if (initCfg['message_lang'] is String) {
      _messageLang = initCfg['message_lang'] as String;
    }
    if (initCfg['message_text'] is String) {
      _messageController.text = initCfg['message_text'] as String;
    }
    if (initCfg['template_id'] is String) {
      _selectedTemplateId = initCfg['template_id'] as String;
    }
    if (initCfg['palette_id'] is String) {
      _selectedPaletteId = initCfg['palette_id'] as String;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _repo = widget.repositoryOverride ?? context.read<InvitationsRepository>();
      _checkSentStatusLocal();
      _loadCatalog();
    });
  }

  Future<void> _checkSentStatusLocal() async {
    if (widget.args.eventId == null) return;
    try {
      final db = context.read<AppDatabase?>();
      if (db == null) return;
      final passes = await db.getPassesForEvent(widget.args.eventId!);
      if (passes.any((p) => p.cardSentAt != null) && mounted) {
        setState(() => _hasSentPass = true);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _previewCancelToken?.cancel('disposed');
    _tabController.dispose();
    _messageController.dispose();
    _sampleGuestController.dispose();
    for (final c in _fieldControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    if (_repo == null) return;
    setState(() {
      _isLoadingCatalog = true;
      _catalogError = null;
    });
    try {
      final cat = await _repo!.fetchCatalog();
      if (!mounted) return;
      _catalog = cat;
      _applyInitialSelection(cat);
      setState(() => _isLoadingCatalog = false);
      _schedulePreview(immediate: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingCatalog = false;
        _catalogError = e.toString();
      });
    }
  }

  void _applyInitialSelection(InvitationCatalog cat) {
    if (cat.templates.isEmpty) return;
    InvitationTemplateSpec? chosen;
    if (_selectedTemplateId != null) {
      chosen = cat.templates
          .where((t) => t.id == _selectedTemplateId)
          .firstOrNull;
    }
    chosen ??= cat.templates.first;
    _selectedCategory = chosen.category;
    _selectedTemplateId = chosen.id;
    final paletteExists = chosen.palettes.any((p) => p.id == _selectedPaletteId);
    if (!paletteExists && chosen.palettes.isNotEmpty) {
      _selectedPaletteId = chosen.palettes.first.id;
    }
    _syncFieldControllers(chosen);
  }

  InvitationTemplateSpec? get _activeTemplate {
    final cat = _catalog;
    if (cat == null || _selectedTemplateId == null) return null;
    return cat.templates.where((t) => t.id == _selectedTemplateId).firstOrNull;
  }

  void _syncFieldControllers(InvitationTemplateSpec tmpl) {
    final initFields = widget.args.initialConfig['fields'] is Map
        ? Map<String, dynamic>.from(widget.args.initialConfig['fields'] as Map)
        : const <String, dynamic>{};

    for (final f in tmpl.fields) {
      final existing = _fieldControllers[f.key];
      if (existing == null) {
        var initialVal = initFields[f.key]?.toString() ?? '';
        if (initialVal.isEmpty &&
            (f.key == 'eventTitle' || f.key == 'exhibitionTitle') &&
            widget.args.eventTitle.isNotEmpty) {
          initialVal = widget.args.eventTitle;
        } else if (initialVal.isEmpty && f.defaultValue.isNotEmpty) {
          initialVal = f.defaultValue;
        }
        _fieldControllers[f.key] = TextEditingController(text: initialVal);
      }
    }
  }

  Map<String, dynamic> _collectFieldsMap() {
    final tmpl = _activeTemplate;
    if (tmpl == null) return const {};
    final map = <String, dynamic>{};
    for (final f in tmpl.fields) {
      final val = _fieldControllers[f.key]?.text.trim() ?? '';
      if (val.isNotEmpty) {
        map[f.key] = val;
      }
    }
    return map;
  }

  Map<String, dynamic> _buildConfigPayload() {
    return {
      if (_selectedTemplateId != null) 'template_id': _selectedTemplateId,
      if (_selectedPaletteId != null) 'palette_id': _selectedPaletteId,
      'fields': _collectFieldsMap(),
      if (_messageController.text.trim().isNotEmpty)
        'message_text': _messageController.text.trim(),
      'message_lang': _messageLang,
    };
  }

  void _schedulePreview({bool immediate = false}) {
    _debounce?.cancel();
    _refreshMessagePreview();
    if (immediate) {
      _runPreviewRequest();
      return;
    }
    _debounce = Timer(widget.previewDebounceDuration, _runPreviewRequest);
  }

  void _refreshMessagePreview() {
    final tmpl = _activeTemplate;
    final fields = _collectFieldsMap();
    final category = tmpl?.category ?? _selectedCategory;
    try {
      final res = MessageTemplateComposer.renderLocally(
        category: category,
        lang: _messageLang,
        eventTitle: widget.args.eventTitle.isNotEmpty
            ? widget.args.eventTitle
            : (fields['eventTitle']?.toString() ?? ''),
        date: widget.args.eventDate ?? DateTime.now().add(const Duration(days: 1)),
        venueName: widget.args.venueName,
        venueAddress: widget.args.venueAddress,
        fields: fields,
        customMessageText: _messageController.text,
        guestName: _sampleGuestController.text.trim().isNotEmpty
            ? _sampleGuestController.text.trim()
            : null,
      );
      if (mounted) {
        setState(() {
          _renderedMessage = res.text;
          _messageWarnings = res.warningCodes;
        });
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          _renderedMessage = e.message;
          _messageWarnings = const ['invalid_placeholder'];
        });
      }
    }
  }

  Future<void> _runPreviewRequest() async {
    if (_repo == null || _selectedTemplateId == null) return;

    _previewCancelToken?.cancel('superseded');
    final token = CancelToken();
    _previewCancelToken = token;

    if (mounted) {
      setState(() {
        _isPreviewLoading = true;
        _previewError = null;
        _isRateLimited = false;
      });
    }

    try {
      final bytes = await _repo!.previewCard(
        templateId: _selectedTemplateId!,
        paletteId: _selectedPaletteId,
        fields: _collectFieldsMap(),
        eventId: widget.args.eventId,
        sampleGuestName: widget.args.accessMode == 'personal_invites'
            ? (_sampleGuestController.text.trim().isNotEmpty
                ? _sampleGuestController.text.trim()
                : (_messageLang == 'ar' ? 'ضيفنا الكريم' : 'Valued Guest'))
            : null,
        messageLang: _messageLang,
        cancelToken: token,
      );
      if (!mounted || token.isCancelled) return;
      setState(() {
        _previewBytes = bytes;
        _isPreviewLoading = false;
      });
    } on PreviewRateLimitedException catch (e) {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _isPreviewLoading = false;
        _isRateLimited = true;
      });
      _debounce?.cancel();
      _debounce = Timer(Duration(seconds: e.retryAfterSeconds), _runPreviewRequest);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || token.isCancelled) return;
      if (!mounted) return;
      setState(() {
        _isPreviewLoading = false;
        _previewError = e.response?.statusCode == 400
            ? (e.response?.data?.toString() ?? 'Invalid card configuration')
            : e.message;
      });
    } catch (e) {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _isPreviewLoading = false;
        _previewError = e.toString();
      });
    }
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context)!;
    final tmpl = _activeTemplate;
    if (tmpl == null) return;

    // Validate required fields
    for (final f in tmpl.fields.where((f) => f.required)) {
      final v = _fieldControllers[f.key]?.text.trim() ?? '';
      if (v.isEmpty) {
        final label = Localizations.localeOf(context).languageCode == 'ar'
            ? f.labelAr
            : f.labelEn;
        AppToast.warning(context, '$label ${l10n.fieldRequiredError}');
        return;
      }
    }

    // Validate message placeholders locally before saving
    if (_messageController.text.trim().isNotEmpty) {
      try {
        MessageTemplateComposer.validatePlaceholders(_messageController.text);
      } on FormatException catch (e) {
        AppToast.error(context, e.message);
        return;
      }
    }

    if (widget.args.eventId != null && _hasSentPass) {
      final proceed = await AppConfirmationDialog.show(
        context,
        title: l10n.cardAlreadySentTitle,
        message: l10n.cardAlreadySentBody,
        confirmLabel: l10n.saveInvitationDesignBtn,
      );
      if (proceed != true || !mounted) return;
    }

    final config = _buildConfigPayload();
    if (widget.args.eventId == null) {
      Navigator.of(context).pop(config);
      return;
    }

    Future<void> saveCall() async {
      final eventsRepo =
          widget.eventsRepositoryOverride ?? context.read<EventsRepository>();
      await eventsRepo.updateEventInvitationConfig(widget.args.eventId!, config);
    }

    setState(() => _isSaving = true);
    try {
      if (widget.bypassConnectivityCheck) {
        await saveCall();
      } else {
        await ConnectivityGate.runAction<void>(
          context,
          action: AppAction.designInvitation,
          onRequest: saveCall,
        );
      }
      if (!mounted) return;
      AppToast.success(context, l10n.saveInvitationDesignBtn);
      Navigator.of(context).pop(config);
    } catch (e) {
      if (mounted) AppToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _insertPlaceholder(String placeholder) {
    final token = '{$placeholder}';
    final ctrl = _messageController;
    final sel = ctrl.selection;
    final current = ctrl.text;
    if (sel.isValid && sel.start >= 0 && sel.end >= 0) {
      final updated = current.replaceRange(sel.start, sel.end, token);
      ctrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: sel.start + token.length),
      );
    } else {
      ctrl.text = '$current $token'.trimLeft();
    }
    _schedulePreview();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final monitor = context.watch<ConnectivityMonitor?>();
    final isOffline = !widget.bypassConnectivityCheck && monitor != null && !monitor.isOnline;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        leading: const AppBackButton(),
        title: Text(
          l10n.invitationDesignerTitle,
          style: AppTypography.headlineSm.copyWith(color: colors.textPrimary),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppButton(
            label: l10n.saveInvitationDesignBtn,
            isLoading: _isSaving,
            onPressed: (_isLoadingCatalog || isOffline) ? null : _handleSave,
          ),
        ),
      ),
      body: isOffline
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 48, color: colors.warning),
                    const SizedBox(height: 12),
                    Text(
                      l10n.offlineModeTitle,
                      style: AppTypography.headlineSm.copyWith(color: colors.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.offlineModeSubtitle,
                      style: AppTypography.bodyMd.copyWith(color: colors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : _isLoadingCatalog
              ? const Center(child: CircularProgressIndicator())
              : _catalogError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _catalogError!,
                              style: TextStyle(color: colors.danger),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            AppButton(
                              label: l10n.retryBtn,
                              onPressed: _loadCatalog,
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        // Live Preview Banner Card
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                          child: _buildLivePreviewBox(colors, l10n),
                        ),
                        if (_isRateLimited)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: colors.warningContainer,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: colors.warning),
                            ),
                            child: Text(
                              l10n.previewThrottleWarning,
                              style: TextStyle(color: colors.textPrimary, fontSize: 12),
                            ),
                          ),
                        TabBar(
                          controller: _tabController,
                          labelColor: colors.accent,
                          unselectedLabelColor: colors.textSecondary,
                          indicatorColor: colors.accent,
                          tabs: [
                            Tab(text: l10n.designerTabDesign),
                            Tab(text: l10n.designerTabMessage),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildDesignTab(colors, l10n, isAr),
                              _buildMessageTab(colors, l10n, isAr),
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildLivePreviewBox(AppColors colors, AppLocalizations l10n) {
    return ElevatedFieldCard(
      backgroundColor: colors.surface,
      borderRadius: 16,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 126,
            decoration: BoxDecoration(
              color: colors.surfaceSunken,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: _isPreviewLoading
                ? Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.accent,
                      ),
                    ),
                  )
                : _previewBytes != null && _previewBytes!.isNotEmpty
                    ? Image.memory(_previewBytes!, fit: BoxFit.cover)
                    : Icon(Icons.image_outlined, color: colors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _activeTemplate != null
                      ? (Localizations.localeOf(context).languageCode == 'ar'
                          ? _activeTemplate!.nameAr
                          : _activeTemplate!.nameEn)
                      : l10n.invitationDesignerTitle,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                if (_previewError != null)
                  Text(
                    _previewError!,
                    style: TextStyle(color: colors.danger, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )
                else
                  Text(
                    widget.args.eventTitle,
                    style: TextStyle(color: colors.textSecondary, fontSize: 12.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (widget.args.accessMode == 'personal_invites') ...[
                  const SizedBox(height: 6),
                  AppTextField(
                    name: 'sample_guest',
                    controller: _sampleGuestController,
                    hintText: l10n.sampleGuestPreviewLabel,
                    onChanged: (_) => _schedulePreview(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesignTab(AppColors colors, AppLocalizations l10n, bool isAr) {
    final cat = _catalog!;
    final templatesInCat = cat.templates
        .where((t) => t.category == _selectedCategory)
        .toList();
    final activeTmpl = _activeTemplate;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.categoryLabel,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cat.categories.map((c) {
              return AppFilterChip(
                label: isAr ? c.labelAr : c.labelEn,
                isSelected: _selectedCategory == c.id,
                onTap: () {
                  final firstTmpl = cat.templates
                      .where((t) => t.category == c.id)
                      .firstOrNull;
                  setState(() {
                    _selectedCategory = c.id;
                    if (firstTmpl != null) {
                      _selectedTemplateId = firstTmpl.id;
                      _selectedPaletteId = firstTmpl.palettes.firstOrNull?.id;
                      _syncFieldControllers(firstTmpl);
                    }
                  });
                  _schedulePreview(immediate: true);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.templateGalleryLabel,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templatesInCat.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (ctx, idx) {
                final tmpl = templatesInCat[idx];
                final selected = tmpl.id == _selectedTemplateId;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedTemplateId = tmpl.id;
                      if (!tmpl.palettes.any((p) => p.id == _selectedPaletteId)) {
                        _selectedPaletteId = tmpl.palettes.firstOrNull?.id;
                      }
                      _syncFieldControllers(tmpl);
                    });
                    _schedulePreview(immediate: true);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 100,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? colors.accent : colors.border,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: FutureBuilder<Uint8List?>(
                            future: _repo?.fetchTemplateThumb(tmpl.id),
                            builder: (_, snap) {
                              if (snap.hasData && snap.data != null) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    snap.data!,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  ),
                                );
                              }
                              return Container(
                                decoration: BoxDecoration(
                                  color: colors.surfaceSunken,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.style_outlined,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAr ? tmpl.nameAr : tmpl.nameEn,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (activeTmpl != null && activeTmpl.palettes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l10n.paletteLabel,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: activeTmpl.palettes.map((pal) {
                final selected = pal.id == _selectedPaletteId;
                final swatch = _parseHexColor(pal.swatchHex, colors.accent);
                return InkWell(
                  onTap: () {
                    setState(() => _selectedPaletteId = pal.id);
                    _schedulePreview(immediate: true);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? colors.accentContainer : colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? colors.accent : colors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: swatch,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.border),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isAr ? pal.labelAr : pal.labelEn,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 12,
                            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (activeTmpl != null) ...[
            const SizedBox(height: 16),
            Text(
              l10n.fieldsSectionLabel,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ...activeTmpl.fields.map((field) {
              final ctrl = _fieldControllers[field.key];
              final label = isAr ? field.labelAr : field.labelEn;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppTextField(
                  name: 'field_${field.key}',
                  controller: ctrl,
                  labelText: field.required ? '$label *' : label,
                  maxLength: field.maxLength,
                  onChanged: (_) => _schedulePreview(),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageTab(AppColors colors, AppLocalizations l10n, bool isAr) {
    final placeholders = [
      ('event_title', l10n.placeholderEventTitle),
      ('guest_name', l10n.placeholderGuestName),
      ('date', l10n.placeholderDate),
      ('time', l10n.placeholderTime),
      ('venue_name', l10n.placeholderVenueName),
      ('address', l10n.placeholderAddress),
      ('location_link', l10n.placeholderLocationLink),
      ('host_names', l10n.placeholderHostNames),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.messageLanguageLabel,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              AppFilterChip(
                label: 'العربية',
                isSelected: _messageLang == 'ar',
                onTap: () {
                  setState(() => _messageLang = 'ar');
                  _schedulePreview();
                },
              ),
              AppFilterChip(
                label: 'English',
                isSelected: _messageLang == 'en',
                onTap: () {
                  setState(() => _messageLang = 'en');
                  _schedulePreview();
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            l10n.insertPlaceholderLabel,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: placeholders
                .map(
                  (p) => AppFilterChip.action(
                    label: p.$2,
                    onTap: () => _insertPlaceholder(p.$1),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          AppTextField(
            name: 'message_text',
            controller: _messageController,
            labelText: l10n.designerTabMessage,
            maxLines: 5,
            maxLength: 2000,
            onChanged: (_) => _refreshMessagePreview(),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.liveMessagePreviewLabel,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _renderedMessage,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                if (_messageWarnings.contains('venue_no_location')) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.venueLocationMissingError,
                    style: TextStyle(color: colors.warning, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _parseHexColor(String hex, Color fallback) {
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return fallback;
    return Color(0xFF000000 | parsed);
  }
}
