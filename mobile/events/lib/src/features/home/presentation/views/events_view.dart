import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/always_right_fab_location.dart';
import '../../../../core/widgets/app_dropdown_search_bar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../events/data/repositories/events_repository.dart';
import '../../../events/presentation/providers/events_provider.dart';
import '../../../events/presentation/screens/event_details_screen.dart';
import '../../../events/presentation/screens/event_form_screen.dart';
import '../../../events/presentation/widgets/event_card.dart';
import '../dialogs/create_venue_dialog.dart';
import '../providers/dashboard_provider.dart';

class EventsView extends StatefulWidget {
  const EventsView({super.key});

  @override
  State<EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends State<EventsView> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  bool _isSearchOpen = false;
  bool _isFabExpanded = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventsProvider>().loadEvents();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _handleScroll() {
    // FAB collapse/expand based on scroll direction
    final userScrollDirection = _scrollController.position.userScrollDirection;
    if (userScrollDirection == ScrollDirection.reverse && _isFabExpanded) {
      setState(() => _isFabExpanded = false);
    } else if (userScrollDirection == ScrollDirection.forward && !_isFabExpanded) {
      setState(() => _isFabExpanded = true);
    }

    // Paginated infinite scroll
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final eventsProv = context.read<EventsProvider>();
      if (eventsProv.hasNext && !eventsProv.isLoading && !eventsProv.isLoadingMore) {
        eventsProv.loadMore();
      }
    }
  }

  void _openCreateEvent(BuildContext context) async {
    final dashProvider = context.read<DashboardProvider>();
    final isOwner = context.read<AuthProvider>().isOwner;

    // Check if venue onboarding step 1 is required
    if (isOwner && dashProvider.venues.isEmpty) {
      final venue = await CreateVenueDialog.show(context);
      if (venue == null || !context.mounted) return;
    }

    if (!context.mounted) return;
    final created = await EventFormScreen.push(context);
    if (created != null && context.mounted) {
      context.read<EventsProvider>().loadEvents(refresh: true);
    }
  }

  Future<void> _handleEventCardAction(
    EventCardAction action,
    dynamic event,
    EventsProvider eventsProv,
    AppLocalizations l10n,
  ) async {
    switch (action) {
      case EventCardAction.edit:
        final updated = await EventFormScreen.push(context, initialEvent: event);
        if (updated != null && mounted) {
          eventsProv.updateEventInList(updated);
        }
        break;

      case EventCardAction.duplicate:
        final duplicated = await eventsProv.duplicateEvent(event.id);
        if (duplicated != null && mounted) {
          AppToast.success(context, 'Event duplicated');
        }
        break;

      case EventCardAction.addGuests:
        EventDetailsScreen.push(context, eventId: event.id, initialEvent: event);
        break;

      case EventCardAction.cancel:
        final reason = await _showCancelEventDialog(l10n);
        if (reason != null && mounted) {
          final cancelled = await eventsProv.cancelEvent(event.id, reason: reason);
          if (cancelled != null && mounted) {
            AppToast.success(context, 'Event cancelled');
          }
        }
        break;

      case EventCardAction.delete:
        final confirm = await _showDeleteEventDialog(l10n);
        if (confirm == true && mounted) {
          try {
            final success = await eventsProv.deleteEvent(event.id);
            if (success && mounted) {
              AppToast.success(context, 'Event deleted');
            }
          } on EventHasGuestsException catch (e) {
            if (mounted) _showDeleteBlockedDialog(l10n, e.guestsCount);
          }
        }
        break;
    }
  }

  Future<String?> _showCancelEventDialog(AppLocalizations l10n) async {
    final reasonCtrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmCancelEventTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.confirmCancelEventDesc, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                hintText: l10n.cancelReasonLabel,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.of(ctx).pop(reasonCtrl.text.trim()),
            child: Text(l10n.cancelEventConfirmBtn),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteEventDialog(AppLocalizations l10n) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmDeleteEventTitle),
        content: Text(l10n.confirmDeleteEventDesc, style: const TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteBtn),
          ),
        ],
      ),
    );
  }

  void _showDeleteBlockedDialog(AppLocalizations l10n, int count) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Color(0xFFEF4444)),
            const SizedBox(width: 8),
            Text(l10n.cancelEventAction),
          ],
        ),
        content: Text(
          'Cannot delete this event because $count guests have already been invited. Cancel the event instead to preserve records.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final scaffoldBg = isDark ? AppColors.darkScaffold : AppColors.lightScaffold;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF3E4042) : const Color(0xFFE4E6EB);
    final textPrimary = isDark ? const Color(0xFFE4E6EB) : const Color(0xFF050505);

    final authProvider = context.watch<AuthProvider>();
    final isOwner = authProvider.isOwner;
    final eventsProv = context.watch<EventsProvider>();

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        title: Text(
          l10n.eventsHeader,
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(
              _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
              color: _isSearchOpen ? const Color(0xFF8B6BF7) : textPrimary,
              size: 24,
            ),
            tooltip: _isSearchOpen ? l10n.closeSearchTooltip : l10n.searchEventsHint,
            onPressed: () {
              setState(() {
                _isSearchOpen = !_isSearchOpen;
                if (_isSearchOpen) {
                  _searchFocusNode.requestFocus();
                } else {
                  _searchFocusNode.unfocus();
                  _searchController.clear();
                  eventsProv.clearSearch();
                }
              });
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Status Filter Chips Row
              Container(
                color: cardBg,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _buildStatusFilterBar(eventsProv, l10n),
              ),

              const Divider(height: 1),

              // Main Events List / Loading / Empty States
              Expanded(
                child: AppPullToRefresh(
                  onRefresh: () => eventsProv.loadEvents(refresh: true),
                  child: eventsProv.isLoading && eventsProv.events.isEmpty
                      ? _buildLoadingSkeletons(cardBg, cardBorder, isDark)
                      : eventsProv.state == EventsLoadingState.error && eventsProv.events.isEmpty
                          ? AppEmptyState(
                              icon: Icons.error_outline_rounded,
                              title: l10n.serverError,
                              description: eventsProv.errorMessage ?? '',
                              actionLabel: l10n.retryBtn,
                              onAction: () => eventsProv.loadEvents(refresh: true),
                            )
                          : eventsProv.events.isEmpty
                              ? (eventsProv.searchQuery.isNotEmpty || eventsProv.selectedStatus != 'upcoming')
                                  ? AppEmptyState(
                                      icon: Icons.filter_alt_off_rounded,
                                      title: l10n.noFilteredEvents,
                                      description: l10n.clearFilter,
                                      actionLabel: l10n.clearFilter,
                                      onAction: () {
                                        _searchController.clear();
                                        eventsProv.clearSearch();
                                        eventsProv.setStatusFilter('upcoming');
                                      },
                                    )
                                  : AppEmptyState(
                                      icon: Icons.event_available_rounded,
                                      title: l10n.noEventsTitle,
                                      description: isOwner ? l10n.noEventsDesc : l10n.noAssignedEventsStaff,
                                      actionLabel: isOwner ? l10n.newEventBtn : null,
                                      actionIcon: Icons.add_rounded,
                                      onAction: isOwner ? () => _openCreateEvent(context) : null,
                                    )
                              : ListView.separated(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                                  itemCount: eventsProv.events.length + (eventsProv.isLoadingMore ? 1 : 0),
                                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                                  itemBuilder: (ctx, idx) {
                                    if (idx >= eventsProv.events.length) {
                                      return const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(color: Color(0xFF8B6BF7)),
                                        ),
                                      );
                                    }
                                    final event = eventsProv.events[idx];
                                    return EventCard(
                                      event: event,
                                      isOwner: isOwner,
                                      onTap: () {
                                        EventDetailsScreen.push(
                                          context,
                                          eventId: event.id,
                                          initialEvent: event,
                                        );
                                      },
                                      onAction: isOwner
                                          ? (action) => _handleEventCardAction(action, event, eventsProv, l10n)
                                          : null,
                                    );
                                  },
                                ),
                ),
              ),
            ],
          ),

          // Animated Dropdown Search Bar (Drops smoothly from above when search icon in AppBar is tapped)
          AppDropdownSearchBar(
            isOpen: _isSearchOpen,
            controller: _searchController,
            focusNode: _searchFocusNode,
            hintText: l10n.searchEventsHint,
            accentColor: const Color(0xFF8B6BF7),
            onChanged: (q) {
              eventsProv.onSearchChanged(q);
              setState(() {});
            },
            onClear: () {
              _searchController.clear();
              eventsProv.clearSearch();
              setState(() {});
            },
            onCollapse: () {
              setState(() {
                _isSearchOpen = false;
                _searchFocusNode.unfocus();
              });
            },
            bottomChild: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _buildStatusFilterBar(eventsProv, l10n),
            ),
          ),
        ],
      ),
      floatingActionButton: isOwner
          ? AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: _isFabExpanded
                  ? FloatingActionButton.extended(
                      heroTag: 'events_view_fab_extended',
                      backgroundColor: const Color(0xFF8B6BF7),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        l10n.newEventBtn,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _openCreateEvent(context),
                    )
                  : FloatingActionButton(
                      heroTag: 'events_view_fab_collapsed',
                      backgroundColor: const Color(0xFF8B6BF7),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      child: const Icon(Icons.add_rounded),
                      onPressed: () => _openCreateEvent(context),
                    ),
            )
          : null,
      floatingActionButtonLocation: const AlwaysRightFloatFabLocation(offsetY: 70),
    );
  }

  Widget _buildStatusFilterBar(EventsProvider eventsProv, AppLocalizations l10n) {
    return AppFilterBar(
      children: [
        _buildFilterChip('upcoming', l10n.statusUpcoming, eventsProv),
        _buildFilterChip('live', l10n.statusLive, eventsProv),
        _buildFilterChip('finished', l10n.statusFinished, eventsProv),
        _buildFilterChip('cancelled', l10n.statusCancelled, eventsProv),
      ],
    );
  }

  Widget _buildFilterChip(
    String statusKey,
    String label,
    EventsProvider provider,
  ) {
    return AppFilterChip(
      label: label,
      isSelected: provider.selectedStatus == statusKey,
      onTap: () => provider.setStatusFilter(statusKey),
    );
  }

  Widget _buildLoadingSkeletons(Color cardBg, Color cardBorder, bool isDark) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => Container(
        height: 130,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cardBorder),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 180, height: 16, color: cardBorder.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Container(width: 120, height: 12, color: cardBorder.withValues(alpha: 0.3)),
            const Spacer(),
            Container(width: double.infinity, height: 6, color: cardBorder.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }
}
