import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/layout/shell_insets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/always_right_fab_location.dart';
import '../../../../core/widgets/app_dropdown_search_bar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_floating_action_button.dart';
import '../../../../core/widgets/app_pull_to_refresh.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:events/l10n/app_localizations.dart';
import '../../../../routing/app_router.dart';
import '../../../events/data/repositories/events_repository.dart';
import '../../../events/presentation/providers/events_provider.dart';
import '../../../events/presentation/screens/event_details_screen.dart';
import '../../../events/presentation/screens/event_form_screen.dart';
import '../../../events/presentation/widgets/event_card.dart';
import 'package:events/src/features/events/calendar/presentation/providers/events_calendar_provider.dart';
import 'package:events/src/features/events/calendar/presentation/views/events_calendar_view.dart';
import '../../../venues/presentation/providers/venues_provider.dart';
import '../dialogs/create_venue_dialog.dart';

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
    } else if (userScrollDirection == ScrollDirection.forward &&
        !_isFabExpanded) {
      setState(() => _isFabExpanded = true);
    }

    // Paginated infinite scroll
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final eventsProv = context.read<EventsProvider>();
      if (eventsProv.hasNext &&
          !eventsProv.isLoading &&
          !eventsProv.isLoadingMore) {
        eventsProv.loadMore();
      }
    }
  }

  void _openCreateEvent(BuildContext context) async {
    final venuesProv = context.read<VenuesProvider>();
    final isOwner = context.read<AuthProvider>().isOwner;

    // Check if venue onboarding step 1 is required (no venues created yet)
    if (isOwner && venuesProv.allVenues.isEmpty) {
      final venue = await CreateVenueDialog.show(context);
      if (venue == null || !context.mounted) return;
    }

    if (!context.mounted) return;

    final calendarProv = context.read<EventsCalendarProvider>();
    if (calendarProv.isCalendarModeActive) {
      context.pushNewEvent(
        initialDate: calendarProv.selectedDate,
        initialVenueId: calendarProv.selectedVenueId,
        fromCalendar: true,
      );
    } else {
      context.pushNewEvent();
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
        final updated = await EventFormScreen.push(
          context,
          initialEvent: event,
        );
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
        EventDetailsScreen.push(
          context,
          eventId: event.id,
          initialEvent: event,
        );
        break;

      case EventCardAction.cancel:
        final reason = await _showCancelEventDialog(l10n);
        if (reason != null && mounted) {
          final cancelled = await eventsProv.cancelEvent(
            event.id,
            reason: reason,
          );
          if (cancelled != null && mounted) {
            AppToast.success(context, 'Event cancelled');
          }
        }
        break;

      case EventCardAction.delete:
        final confirm = await _showDeleteEventDialog(l10n);
        if (confirm == true && mounted) {
          try {
            final success = await eventsProv.deleteEvent(
              event.id,
              draftId: event.draftId,
            );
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
            Text(
              l10n.confirmCancelEventDesc,
              style: const TextStyle(fontSize: 13),
            ),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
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
        content: Text(
          l10n.confirmDeleteEventDesc,
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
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

    final scaffoldBg = isDark
        ? AppColors.darkScaffold
        : AppColors.lightScaffold;
    final cardBg = isDark ? const Color(0xFF242526) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);
    final textPrimary = isDark
        ? const Color(0xFFE4E6EB)
        : const Color(0xFF050505);

    final authProvider = context.watch<AuthProvider>();
    final isOwner = authProvider.isOwner;
    final canCreateEvents = isOwner || authProvider.isSupervisor;
    final eventsProv = context.watch<EventsProvider>();
    final calendarProv = Provider.of<EventsCalendarProvider?>(context);
    final isCalendarMode = calendarProv?.isCalendarModeActive ?? false;
    final hasFab =
        canCreateEvents && (isCalendarMode || eventsProv.events.isNotEmpty);
    final baseInsets = ShellInsets.of(context);
    final insets = baseInsets.copyWith(fabVisible: hasFab);

    return ShellInsets(
      data: insets,
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          title: Text(
            l10n.eventsHeader,
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          backgroundColor: cardBg,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: false,
          actions: [
            if (!isCalendarMode)
              IconButton(
                icon: Icon(
                  _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
                  color: _isSearchOpen ? const Color(0xFF8B6BF7) : textPrimary,
                  size: 24,
                ),
                tooltip: _isSearchOpen
                    ? l10n.closeSearchTooltip
                    : l10n.searchEventsHint,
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
        body: isCalendarMode
            ? EventsCalendarView(isOwner: isOwner)
            : Stack(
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
                          child:
                              eventsProv.isLoading && eventsProv.events.isEmpty
                              ? _buildLoadingSkeletons(
                                  cardBg,
                                  cardBorder,
                                  isDark,
                                )
                              : eventsProv.state == EventsLoadingState.error &&
                                    eventsProv.events.isEmpty
                              ? AppEmptyState(
                                  icon: Icons.error_outline_rounded,
                                  title: l10n.serverError,
                                  description: eventsProv.errorMessage ?? '',
                                  actionLabel: l10n.retryBtn,
                                  onAction: () =>
                                      eventsProv.loadEvents(refresh: true),
                                )
                              : eventsProv.events.isEmpty
                              ? (eventsProv.searchQuery.isNotEmpty ||
                                        eventsProv.selectedStatus != 'upcoming')
                                    ? AppEmptyState(
                                        icon: Icons.filter_alt_off_rounded,
                                        title: l10n.noFilteredEvents,
                                        description: l10n.clearFilter,
                                        actionLabel: l10n.clearFilter,
                                        onAction: () {
                                          _searchController.clear();
                                          eventsProv.clearSearch();
                                          eventsProv.setStatusFilter(
                                            'upcoming',
                                          );
                                        },
                                      )
                                    : AppEmptyState(
                                        icon: Icons.event_available_rounded,
                                        title: l10n.noEventsTitle,
                                        description: isOwner
                                            ? l10n.noEventsDesc
                                            : l10n.noAssignedEventsStaff,
                                        actionLabel: isOwner
                                            ? l10n.newEventBtn
                                            : null,
                                        actionIcon: Icons.add_rounded,
                                        onAction: isOwner
                                            ? () => _openCreateEvent(context)
                                            : null,
                                      )
                              : ListView.separated(
                                  controller: _scrollController,
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    16,
                                    16,
                                    insets.bottomInset,
                                  ),
                                  itemCount:
                                      eventsProv.events.length +
                                      (eventsProv.isLoadingMore ? 1 : 0),
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (ctx, idx) {
                                    if (idx >= eventsProv.events.length) {
                                      return const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(
                                            color: Color(0xFF8B6BF7),
                                          ),
                                        ),
                                      );
                                    }
                                    final event = eventsProv.events[idx];
                                    return EventCard(
                                      event: event,
                                      isOwner: isOwner,
                                      onTap: () {
                                        if (event.isDraft) {
                                          if (event.draftId != null) {
                                            context.pushNewEvent(
                                              draftId: event.draftId,
                                            );
                                          } else {
                                            context.pushEventSetup(event.id);
                                          }
                                        } else {
                                          EventDetailsScreen.push(
                                            context,
                                            eventId: event.id,
                                            initialEvent: event,
                                          );
                                        }
                                      },
                                      onAction: isOwner
                                          ? (action) => _handleEventCardAction(
                                              action,
                                              event,
                                              eventsProv,
                                              l10n,
                                            )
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
        floatingActionButton:
            (!canCreateEvents && !isCalendarMode) ||
                (eventsProv.events.isEmpty && !isCalendarMode)
            ? null
            : IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: _buildModeToggleFab(
                        context: context,
                        isCalendarMode: isCalendarMode,
                        isDark: isDark,
                        l10n: l10n,
                        onToggle: () => context
                            .read<EventsCalendarProvider>()
                            .setCalendarModeActive(!isCalendarMode),
                      ),
                    ),
                    if (canCreateEvents &&
                        (isCalendarMode || eventsProv.events.isNotEmpty)) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: AppFloatingActionButton.extended(
                          heroTag: 'events_view_fab',
                          label: l10n.newEventBtn,
                          icon: const Icon(Icons.add_rounded),
                          isExtended: _isFabExpanded,
                          onPressed: () => _openCreateEvent(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
        floatingActionButtonLocation: AlwaysRightFloatFabLocation.of(context),
      ),
    );
  }

  Widget _buildModeToggleFab({
    required BuildContext context,
    required bool isCalendarMode,
    required bool isDark,
    required AppLocalizations l10n,
    required VoidCallback onToggle,
  }) {
    final tooltip = isCalendarMode ? l10n.listView : l10n.calendarView;
    final icon = isCalendarMode
        ? Icons.view_list_rounded
        : Icons.calendar_month_rounded;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark ? const Color(0xFF242526) : Colors.white,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: const Color(0xFF8B6BF7).withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                icon,
                key: ValueKey<bool>(isCalendarMode),
                color: const Color(0xFF8B6BF7),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilterBar(
    EventsProvider eventsProv,
    AppLocalizations l10n,
  ) {
    return AppFilterBar(
      children: [
        _buildFilterChip('upcoming', l10n.statusUpcoming, eventsProv),
        _buildFilterChip('live', l10n.statusLive, eventsProv),
        _buildFilterChip('draft', 'Drafts', eventsProv),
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
            Container(
              width: 180,
              height: 16,
              color: cardBorder.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Container(
              width: 120,
              height: 12,
              color: cardBorder.withValues(alpha: 0.3),
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              height: 6,
              color: cardBorder.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}
