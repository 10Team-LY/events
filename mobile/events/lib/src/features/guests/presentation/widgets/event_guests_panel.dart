import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../data/models/guest_model.dart';
import '../providers/guests_provider.dart';
import '../../../events/presentation/widgets/select_guests_sheet.dart';
import 'guest_details_sheet.dart';
import 'guest_filter_bar.dart';
import 'guest_filters_sheet.dart';
import 'guest_list_item.dart';
import 'guest_selection_bottom_bar.dart';

class EventGuestsPanel extends StatefulWidget {
  final int? eventId;
  final bool isOwner;
  final VoidCallback? onGuestMetricsChanged;
  final bool showHeader;
  final ScrollController? scrollController;
  final Widget? topBanner;

  const EventGuestsPanel({
    super.key,
    this.eventId,
    this.isOwner = true,
    this.onGuestMetricsChanged,
    this.showHeader = true,
    this.scrollController,
    this.topBanner,
  });

  @override
  State<EventGuestsPanel> createState() => _EventGuestsPanelState();
}

class _EventGuestsPanelState extends State<EventGuestsPanel> {
  late final ScrollController _scrollController;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController = widget.scrollController ?? ScrollController();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<GuestsProvider>();
      if (widget.eventId != null && prov.currentEventId != widget.eventId) {
        prov.setEventScope(widget.eventId);
      }
    });
  }

  @override
  void didUpdateWidget(EventGuestsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eventId != oldWidget.eventId && widget.eventId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<GuestsProvider>().setEventScope(widget.eventId);
      });
    }
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final prov = context.read<GuestsProvider>();
      if (prov.hasNext && !prov.isLoading && !prov.isLoadingMore) {
        prov.loadMore();
      }
    }
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      context.read<GuestsProvider>().setSearchQuery(query);
    });
  }

  Future<void> _callGuest(String phone) async {
    await ExternalLauncher.openPhone(phone, context: context);
  }

  Future<void> _whatsAppGuest(String phone) async {
    await ExternalLauncher.openWhatsAppChat(phone, '', context: context);
  }

  Future<void> _whatsAppCallGuest(String phone) async {
    await ExternalLauncher.openWhatsAppCall(phone, context: context);
  }

  void _openDetails(GuestItemModel guest, GuestsProvider prov) {
    GuestDetailsSheet.show(
      context,
      guest: guest,
      provider: prov,
      isOwner: widget.isOwner,
    ).then((_) {
      widget.onGuestMetricsChanged?.call();
    });
  }

  void _openAddGuestsSheet(GuestsProvider prov) {
    final targetEventId = widget.eventId ?? prov.currentEventId;
    if (targetEventId == null || targetEventId <= 0) {
      AppToast.info(context, 'Please select an event first');
      return;
    }

    SelectGuestsSheet.show(
      context,
      eventId: targetEventId,
      existingPhones: prov.guests.map((g) => g.phone).toSet(),
      onGuestsAdded: () {
        prov.loadGuests(refresh: true);
        widget.onGuestMetricsChanged?.call();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);
    final textSecondary = isDark
        ? const Color(0xFFB0B3B8)
        : const Color(0xFF65676B);

    final prov = context.watch<GuestsProvider>();

    return Column(
      children: [
        if (widget.showHeader) ...[
          // Search & Filter Header (when used inside Event Details Tab)
          Container(
            color: cardBg,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF3A3B3C)
                    : const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cardBorder),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: TextStyle(color: textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: l10n.searchGuestsHint,
                  hintStyle: TextStyle(color: textSecondary, fontSize: 13),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: textSecondary,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
        ],

        if (widget.topBanner != null) widget.topBanner!,

        // Summary Strip & Filter Chips Bar
        GuestFilterBar(
          provider: prov,
          onOpenFilterSheet: () =>
              GuestFiltersSheet.show(context, provider: prov),
        ),
        const Divider(height: 1),

        // List / Empty State / Loading
        Expanded(
          child: Stack(
            children: [
              AppPullToRefresh(
                onRefresh: () => prov.loadGuests(refresh: true),
                child: prov.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF8B6BF7),
                        ),
                      )
                    : prov.errorMessage != null
                    ? AppEmptyState(
                        icon: Icons.error_outline_rounded,
                        title: l10n.serverError,
                        description: prov.errorMessage!,
                        actionLabel: l10n.retryBtn,
                        onAction: () => prov.loadGuests(refresh: true),
                      )
                    : prov.guests.isEmpty
                    ? AppEmptyState(
                        icon: Icons.person_search_rounded,
                        title: l10n.noGuestsYet,
                        description: l10n.noGuestsYetDesc,
                        actionLabel: widget.isOwner
                            ? l10n.addGuestsSheetTitle
                            : null,
                        actionIcon: Icons.person_add_alt_rounded,
                        onAction: widget.isOwner
                            ? () => _openAddGuestsSheet(prov)
                            : null,
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          16,
                          16,
                          prov.isSelectionMode ? 100 : 90,
                        ),
                        itemCount:
                            prov.guests.length + (prov.isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, idx) {
                          if (idx >= prov.guests.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                  color: Color(0xFF8B6BF7),
                                ),
                              ),
                            );
                          }
                          final guest = prov.guests[idx];
                          final isSelected = prov.selectedIds.contains(
                            guest.id,
                          );

                          return GuestListItem(
                            guest: guest,
                            isSelected: isSelected,
                            isSelectionMode: prov.isSelectionMode,
                            onTap: () {
                              if (prov.isSelectionMode) {
                                prov.toggleSelection(guest.id);
                              } else {
                                _openDetails(guest, prov);
                              }
                            },
                            onLongPress: widget.isOwner
                                ? () => prov.toggleSelection(guest.id)
                                : null,
                            onCall: () => _callGuest(guest.phone),
                            onWhatsApp: () => _whatsAppGuest(guest.phone),
                            onWhatsAppCall: () =>
                                _whatsAppCallGuest(guest.phone),
                          );
                        },
                      ),
              ),

              // Bottom Add Guests Floating Button for Organizers (when inside event scoped tab)
              if (widget.isOwner &&
                  widget.eventId != null &&
                  !prov.isSelectionMode)
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B6BF7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                    ),
                    icon: const Icon(Icons.person_add_alt_rounded),
                    label: Text(
                      l10n.addGuestsSheetTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => _openAddGuestsSheet(prov),
                  ),
                ),

              // Sticky Multi-Selection Bottom Bar
              if (prov.isSelectionMode)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: GuestSelectionBottomBar(
                    provider: prov,
                    onActionCompleted: () {
                      widget.onGuestMetricsChanged?.call();
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
