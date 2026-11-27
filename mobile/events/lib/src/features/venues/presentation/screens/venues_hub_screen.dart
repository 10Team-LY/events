import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_navigation_constants.dart';

import '../../../../core/map/controllers/map_venues_layer_controller.dart';
import '../../../../core/map/map_config.dart';
import '../../../../core/map/widgets/app_map_view.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_dropdown_search_bar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/sync_freshness_subtitle.dart';
import '../../../home/data/models/venue_model.dart';
import '../providers/venues_provider.dart';
import '../widgets/venue_details_sheet.dart';
import '../widgets/venue_list_item.dart';
import 'venue_form_screen.dart';

class VenuesHubScreen extends StatelessWidget {
  const VenuesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _VenuesHubContent();
  }
}

class _VenuesHubContent extends StatefulWidget {
  const _VenuesHubContent();

  @override
  State<_VenuesHubContent> createState() => _VenuesHubContentState();
}

class _VenuesHubContentState extends State<_VenuesHubContent> {
  final MapVenuesLayerController _layerController = MapVenuesLayerController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  MapLibreMapController? _mapController;
  bool _isLocating = false;
  bool _isSearchOpen = false;
  bool _isFabVisible = true;

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_onSheetChanged);
  }

  void _onSheetChanged() {
    if (_sheetController.isAttached) {
      final isNowVisible = _sheetController.size <= 0.18;
      if (isNowVisible != _isFabVisible && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && isNowVisible != _isFabVisible) {
            setState(() {
              _isFabVisible = isNowVisible;
            });
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _sheetController.removeListener(_onSheetChanged);
    _layerController.detach();
    _sheetController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _minimizeSheet() {
    if (_sheetController.isAttached && _sheetController.size > 0.12) {
      _sheetController.animateTo(
        0.10,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onVenueSelected(VenueModel venue) {
    context.read<VenuesProvider>().selectVenue(venue);
    _layerController.selectVenue(venue.id, animateCamera: true);
    _showVenueDetails(venue);
  }

  void _showVenueDetails(VenueModel venue) {
    VenueDetailsSheet.show(
      context,
      venue: venue,
      onEdit: () async {
        final updated = await VenueFormScreen.push(context, venue: venue);
        await _handleVenueUpdated(updated);
      },
      onArchiveToggle: () => _handleArchiveToggle(venue),
      onDelete: () => _handleDeleteVenue(venue),
    );
  }

  Future<void> _handleVenueCreated(VenueModel? created) async {
    if (created == null || !mounted) return;
    final venuesProv = context.read<VenuesProvider>();
    await venuesProv.loadVenues();
    if (!mounted) return;

    await _layerController.updateVenues(
      venuesProv.filteredVenues,
      forceRecreate: true,
    );

    if (created.hasLocation && _mapController != null && mounted) {
      _layerController.selectVenue(created.id, animateCamera: true);
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(created.latitude!, created.longitude!),
          15.0,
        ),
      );
    } else if (mounted) {
      await _layerController.fitBoundsToVenues();
    }
  }

  Future<void> _handleVenueUpdated(VenueModel? updated) async {
    if (updated == null || !mounted) return;
    final venuesProv = context.read<VenuesProvider>();
    await venuesProv.loadVenues();
    if (!mounted) return;

    await _layerController.updateVenues(
      venuesProv.filteredVenues,
      forceRecreate: true,
    );

    if (updated.hasLocation && _mapController != null && mounted) {
      _layerController.selectVenue(updated.id, animateCamera: true);
    }
  }

  Future<void> _locateUser() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);

    try {
      final l10n = AppLocalizations.of(context)!;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          if (mounted) AppToast.error(context, l10n.locationPermissionDenied);
          return;
        }
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (_mapController != null && mounted) {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(position.latitude, position.longitude),
            15.0,
          ),
        );
        if (mounted) AppToast.success(context, l10n.movedToCurrentLocation);
      }
    } catch (e) {
      if (mounted) AppToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _handleDeleteVenue(VenueModel venue) async {
    final venuesProvider = context.read<VenuesProvider>();
    final l10n = AppLocalizations.of(context)!;

    if (venue.eventsCount > 0) {
      final shouldArchive = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.venueInUseTitle),
          content: Text(l10n.venueInUseDesc(venue.name, venue.eventsCount)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancelBtn),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentVenue,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.archiveVenue),
            ),
          ],
        ),
      );

      if (shouldArchive == true && mounted) {
        final success = await venuesProvider.setVenueActive(venue.id, false);
        if (success && mounted) {
          AppToast.success(context, l10n.venueArchivedToast);
        }
      }
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteVenue),
        content: Text(l10n.deleteVenueConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.deleteBtn),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final success = await venuesProvider.deleteVenue(venue.id);
      if (success && mounted) {
        AppToast.success(context, l10n.venueDeletedToast);
      } else if (mounted) {
        AppToast.error(
          context,
          venuesProvider.errorMessage ?? l10n.deleteVenueFailed,
        );
      }
    }
  }

  Future<void> _handleArchiveToggle(VenueModel venue) async {
    final venuesProvider = context.read<VenuesProvider>();
    final l10n = AppLocalizations.of(context)!;
    final newActiveState = !venue.isActive;
    final success = await venuesProvider.setVenueActive(
      venue.id,
      newActiveState,
    );
    if (success && mounted) {
      AppToast.success(
        context,
        newActiveState ? l10n.venueRestoredToast : l10n.venueArchivedToast,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final venuesProvider = context.watch<VenuesProvider>();
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = colors.surface;
    final textPrimary = colors.textPrimary;
    final textSecondary = colors.textSecondary;
    final borderCol = colors.border;

    final fabBottom = AppNavigationConstants.getFloatingBottomOffset(
      context,
      hasBottomNav: false,
      additionalOffset: 72.0,
    );
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    final filteredVenues = venuesProvider.filteredVenues;
    final selectedVenue = venuesProvider.selectedVenue;
    final unlocatedCount = _layerController.venuesWithoutLocation.length;

    // Reactively update map layer whenever provider updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _layerController.updateVenues(filteredVenues);
      }
    });

    final searchButton = IconButton(
      icon: Icon(
        _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
        color: _isSearchOpen ? AppColors.accentVenue : textPrimary,
        size: 24,
      ),
      tooltip: _isSearchOpen
          ? l10n.closeSearchTooltip
          : l10n.searchVenuesTooltip,
      onPressed: () {
        setState(() {
          _isSearchOpen = !_isSearchOpen;
          if (_isSearchOpen) {
            _searchFocusNode.requestFocus();
          } else {
            _searchFocusNode.unfocus();
            _searchController.clear();
            venuesProvider.setSearchQuery('');
          }
        });
      },
    );

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.venuesAndHalls,
              style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
            ),
            const SyncFreshnessSubtitle(),
          ],
        ),
        actions: [searchButton],
      ),
      body: Stack(
        children: [
          // 1. Fullscreen Map Canvas wrapped with Touch Listener (minimizes sheet on map touch)
          Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _minimizeSheet(),
            child: AppMapView(
              initialTarget:
                  (selectedVenue != null && selectedVenue.hasLocation)
                  ? LatLng(selectedVenue.latitude!, selectedVenue.longitude!)
                  : MapConfig.defaultCenter,
              initialZoom: 11.0,
              onMapCreated: (ctrl) {
                _mapController = ctrl;
                _layerController.attach(
                  ctrl,
                  isDark: isDark,
                  onVenueSelectedCallback: (venue) {
                    _onVenueSelected(venue);
                  },
                );
              },
              onStyleLoaded: () async {
                await _layerController.onStyleLoaded(
                  isDark: isDark,
                  initialVenues: filteredVenues,
                );
              },
            ),
          ),

          // 2. Animated Dropdown Search Bar (Drops smoothly from above when search icon in AppBar is tapped)
          AppDropdownSearchBar(
            isOpen: _isSearchOpen,
            controller: _searchController,
            focusNode: _searchFocusNode,
            hintText: l10n.searchVenuesPlaceholder,
            accentColor: AppColors.accentVenue,
            onChanged: (q) {
              venuesProvider.setSearchQuery(q);
              setState(() {});
            },
            onClear: () {
              _searchController.clear();
              venuesProvider.setSearchQuery('');
              setState(() {});
            },
            onCollapse: () {
              setState(() {
                _isSearchOpen = false;
                _searchFocusNode.unfocus();
              });
            },
            bottomChild: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Filter Chips Row
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: AppFilterBar(
                    children: [
                      _buildFilterChip(
                        label:
                            '${l10n.allFilter} (${venuesProvider.allVenues.length})',
                        filter: VenuesFilter.all,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      _buildFilterChip(
                        label: l10n.withEventsFilter,
                        filter: VenuesFilter.withEvents,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      _buildFilterChip(
                        label: l10n.noEventsFilter,
                        filter: VenuesFilter.noEvents,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      _buildFilterChip(
                        label: l10n.activeFilter,
                        filter: VenuesFilter.active,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      _buildFilterChip(
                        label: l10n.archivedFilter,
                        filter: VenuesFilter.archived,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      _buildFilterChip(
                        label: '${l10n.needsPinFilter} ($unlocatedCount)',
                        filter: VenuesFilter.needsLocation,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),

                // Missing Location Banner inside dropdown
                if (unlocatedCount > 0 &&
                    venuesProvider.currentFilter != VenuesFilter.needsLocation)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (isDark
                                    ? Colors.amber.shade900
                                    : Colors.amber.shade50)
                                .withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.amber.shade600,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.unlocatedVenuesWarning(unlocatedCount),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.amber.shade200
                                    : Colors.amber.shade900,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => venuesProvider.setFilter(
                              VenuesFilter.needsLocation,
                            ),
                            child: Text(
                              l10n.showMoreBtn,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 3. Quick Floating Filter Chips & Map Legend (when search dropdown is closed)
          if (!_isSearchOpen) ...[
            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildQuickChip(
                        label:
                            '${l10n.allFilter} (${venuesProvider.allVenues.length})',
                        filter: VenuesFilter.all,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      const SizedBox(width: 8),
                      _buildQuickChip(
                        label: l10n.withEventsFilter,
                        icon: Icons.event_available_rounded,
                        filter: VenuesFilter.withEvents,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                      const SizedBox(width: 8),
                      _buildQuickChip(
                        label: l10n.noEventsFilter,
                        filter: VenuesFilter.noEvents,
                        current: venuesProvider.currentFilter,
                        onSelected: venuesProvider.setFilter,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // 4. Draggable List Sheet (Supports drag up/down on header & body, minimizes down to 0.10)
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.12,
            minChildSize: 0.10,
            maxChildSize: 0.85,
            snap: true,
            snapSizes: const [0.10, 0.40, 0.85],
            builder: (context, scrollController) {
              return LayoutBuilder(
                builder: (context, sheetConstraints) {
                  final isVeryCompact = sheetConstraints.maxHeight < 48;
                  return Container(
                    decoration: BoxDecoration(
                      color: sheetBg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      border: Border(top: BorderSide(color: borderCol)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 16,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Gesture-enabled Header Bar (Supports direct dragging and tap to expand/collapse)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onVerticalDragUpdate: (details) {
                            if (!_sheetController.isAttached) return;
                            final screenHeight = MediaQuery.of(
                              context,
                            ).size.height;
                            if (screenHeight <= 0) return;
                            final delta = -details.primaryDelta! / screenHeight;
                            final newSize = (_sheetController.size + delta)
                                .clamp(0.10, 0.85);
                            _sheetController.jumpTo(newSize);
                          },
                          onVerticalDragEnd: (details) {
                            if (!_sheetController.isAttached) return;
                            final current = _sheetController.size;
                            final velocity = details.primaryVelocity ?? 0;
                            if (velocity > 300) {
                              _sheetController.animateTo(
                                0.10,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                              );
                              return;
                            }
                            if (velocity < -300) {
                              _sheetController.animateTo(
                                0.85,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                              );
                              return;
                            }
                            const snapPoints = [0.10, 0.40, 0.85];
                            double closest = snapPoints.first;
                            double minDiff = (current - closest).abs();
                            for (final p in snapPoints) {
                              final diff = (current - p).abs();
                              if (diff < minDiff) {
                                minDiff = diff;
                                closest = p;
                              }
                            }
                            _sheetController.animateTo(
                              closest,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                            );
                          },
                          onTap: () {
                            if (!_sheetController.isAttached) return;
                            if (_sheetController.size < 0.25) {
                              _sheetController.animateTo(
                                0.40,
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeInOut,
                              );
                            } else {
                              _sheetController.animateTo(
                                0.10,
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: Container(
                                  width: 36,
                                  height: 4,
                                  margin: EdgeInsets.only(
                                    top: isVeryCompact ? 4 : 6,
                                    bottom: isVeryCompact ? 2 : 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: textSecondary.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: isVeryCompact ? 1 : 2,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_city_rounded,
                                          size: 15,
                                          color: AppColors.accentVenue,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${l10n.venuesAndHalls.toUpperCase()} (${filteredVenues.length})',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: textPrimary,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          _sheetController.isAttached &&
                                                  _sheetController.size > 0.3
                                              ? l10n.dragDownToViewMap
                                              : l10n.dragUpForList,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: textSecondary.withValues(
                                              alpha: 0.7,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          _sheetController.isAttached &&
                                                  _sheetController.size > 0.3
                                              ? Icons
                                                    .keyboard_arrow_down_rounded
                                              : Icons.keyboard_arrow_up_rounded,
                                          size: 15,
                                          color: textSecondary.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isVeryCompact) ...[
                          Divider(height: 1, thickness: 1, color: borderCol),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 7,
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildLegendItem(
                                    color: const Color(0xFFF59E0B),
                                    label: l10n.legendVenue,
                                    textColor: textSecondary,
                                  ),
                                  const SizedBox(width: 14),
                                  _buildLegendItem(
                                    color: const Color(0xFF10B981),
                                    label: l10n.legendUpcoming,
                                    textColor: textSecondary,
                                  ),
                                  const SizedBox(width: 14),
                                  _buildLegendItem(
                                    color: const Color(0xFF10B981),
                                    hasRing: true,
                                    label: l10n.legendLive,
                                    textColor: textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: 0.5,
                            color: borderCol.withValues(alpha: 0.4),
                          ),
                        ],

                        // Scrollable Venues ListView or Resilient Empty State
                        Expanded(
                          child: filteredVenues.isEmpty
                              ? ListView(
                                  controller: scrollController,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    4,
                                    16,
                                    24,
                                  ),
                                  children: [
                                    AppEmptyState(
                                      icon: Icons.apartment_rounded,
                                      title: l10n.noVenuesFoundTitle,
                                      description:
                                          venuesProvider.allVenues.isEmpty
                                          ? l10n.createFirstVenueDesc
                                          : l10n.noVenuesFoundDesc,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      actionLabel:
                                          venuesProvider.allVenues.isEmpty
                                          ? l10n.newVenue
                                          : l10n.clearFilter,
                                      onAction: venuesProvider.allVenues.isEmpty
                                          ? () async {
                                              final created =
                                                  await VenueFormScreen.push(
                                                    context,
                                                  );
                                              await _handleVenueCreated(
                                                created,
                                              );
                                            }
                                          : () {
                                              _searchController.clear();
                                              venuesProvider.setSearchQuery('');
                                              venuesProvider.setFilter(
                                                VenuesFilter.all,
                                              );
                                            },
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  controller: scrollController,
                                  padding: EdgeInsets.fromLTRB(
                                    12,
                                    0,
                                    12,
                                    venuesProvider.isMultiSelectMode ? 80 : 24,
                                  ),
                                  itemCount: filteredVenues.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 4),
                                  itemBuilder: (ctx, index) {
                                    final v = filteredVenues[index];
                                    final isVenueSelected =
                                        venuesProvider.isMultiSelectMode
                                        ? venuesProvider.isVenueSelected(v.id)
                                        : selectedVenue?.id == v.id;
                                    return VenueListItem(
                                      venue: v,
                                      isSelected: isVenueSelected,
                                      isMultiSelectMode:
                                          venuesProvider.isMultiSelectMode,
                                      onTap: () {
                                        if (venuesProvider.isMultiSelectMode) {
                                          venuesProvider.toggleSelection(v.id);
                                        } else {
                                          _onVenueSelected(v);
                                        }
                                      },
                                      onLongPress: () {
                                        HapticFeedback.mediumImpact();
                                        if (venuesProvider.isMultiSelectMode) {
                                          venuesProvider.toggleSelection(v.id);
                                        } else {
                                          venuesProvider.startSelection(v.id);
                                        }
                                      },
                                      onEdit: () async {
                                        final updated =
                                            await VenueFormScreen.push(
                                              context,
                                              venue: v,
                                            );
                                        await _handleVenueUpdated(updated);
                                      },
                                      onArchiveToggle: () =>
                                          _handleArchiveToggle(v),
                                      onDelete: () => _handleDeleteVenue(v),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),

          // 5. Floating Map Controls (Zoom, Fit All, GPS) - Layered UPPER from bottom sheet, strictly right-aligned
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            right: 16,
            bottom: (_isFabVisible && filteredVenues.isNotEmpty)
                ? fabBottom + 65.0
                : fabBottom,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: (_isFabVisible && !isKeyboardOpen) ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !_isFabVisible || isKeyboardOpen,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // My Location (GPS)
                    _buildMapFab(
                      icon: _isLocating
                          ? Icons.hourglass_top_rounded
                          : Icons.my_location_rounded,
                      tooltip: l10n.myLocationTooltip,
                      onPressed: _locateUser,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),

                    // Fit All Venues
                    _buildMapFab(
                      icon: Icons.fit_screen_rounded,
                      tooltip: l10n.fitAllVenuesTooltip,
                      onPressed: () => _layerController.fitBoundsToVenues(),
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),

                    // Zoom In
                    _buildMapFab(
                      icon: Icons.add_rounded,
                      tooltip: l10n.zoomInTooltip,
                      onPressed: () => _layerController.zoomIn(),
                      isDark: isDark,
                    ),
                    const SizedBox(height: 4),

                    // Zoom Out
                    _buildMapFab(
                      icon: Icons.remove_rounded,
                      tooltip: l10n.zoomOutTooltip,
                      onPressed: () => _layerController.zoomOut(),
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 6. Floating Action Button: "New Venue" - Layered UPPER from bottom sheet, strictly right-aligned (hidden during multi-select and when venues list is empty)
          if (!venuesProvider.isMultiSelectMode && filteredVenues.isNotEmpty)
            Positioned(
              right: 16,
              bottom: fabBottom,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: (_isFabVisible && !isKeyboardOpen) ? 1.0 : 0.0,
                child: IgnorePointer(
                  ignoring: !_isFabVisible || isKeyboardOpen,
                  child: FloatingActionButton.extended(
                    heroTag: 'fab_venues_hub_new_venue',
                    onPressed: () async {
                      final created = await VenueFormScreen.push(context);
                      await _handleVenueCreated(created);
                    },
                    backgroundColor: AppColors.accentVenue,
                    foregroundColor: Colors.black,
                    elevation: 4,
                    icon: const Icon(Icons.add_location_alt_rounded, size: 20),
                    label: Text(
                      l10n.newVenue,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 7. Multi-Select Bottom Action Bar
          if (venuesProvider.isMultiSelectMode)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
              child: _buildVenuesMultiSelectBar(
                context,
                venuesProvider,
                colors,
                l10n,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVenuesMultiSelectBar(
    BuildContext context,
    VenuesProvider venuesProv,
    AppColors colors,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.scrim.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            l10n.selectedCountLabel(venuesProv.selectedCount),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const Spacer(),
          TextButton(
            onPressed: venuesProv.selectAll,
            child: Text(
              l10n.selectAllBtn,
              style: TextStyle(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filledTonal(
            style: IconButton.styleFrom(
              backgroundColor: colors.danger.withValues(alpha: 0.14),
              foregroundColor: colors.danger,
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: l10n.deleteBtn,
            onPressed: () => _confirmBulkDeleteVenues(context, venuesProv),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: l10n.cancelBtn,
            color: colors.textSecondary,
            onPressed: venuesProv.clearSelection,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmBulkDeleteVenues(
    BuildContext context,
    VenuesProvider venuesProv,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.colors;
    final count = venuesProv.selectedCount;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.bulkDeleteVenuesTitle),
        content: Text(l10n.bulkDeleteVenuesConfirm(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelBtn),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteBtn),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted || !context.mounted) return;

    final allowed = await ConnectivityGate.ensureActionAllowed(
      context,
      action: AppAction.deleteItem,
    );
    if (!allowed || !mounted || !context.mounted) return;

    final success = await venuesProv.deleteSelected();
    if (!mounted || !context.mounted) return;

    if (success) {
      _layerController.updateVenues(venuesProv.filteredVenues);
      AppToast.success(context, l10n.venuesDeletedSuccess);
    } else {
      AppToast.error(
        context,
        venuesProv.errorMessage ?? l10n.deleteVenueFailed,
      );
    }
  }

  Widget _buildMapFab({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    required bool isDark,
  }) {
    final bgColor = isDark ? AppColors.darkSurface : Colors.white;
    final fgColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;

    return Material(
      color: bgColor,
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Icon(icon, size: 20, color: fgColor),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required VenuesFilter filter,
    required VenuesFilter current,
    required ValueChanged<VenuesFilter> onSelected,
    required bool isDark,
  }) {
    return AppFilterChip(
      label: label,
      isSelected: filter == current,
      onTap: () => onSelected(filter),
    );
  }

  Widget _buildQuickChip({
    required String label,
    IconData? icon,
    required VenuesFilter filter,
    required VenuesFilter current,
    required ValueChanged<VenuesFilter> onSelected,
    required bool isDark,
  }) {
    return AppFilterChip(
      label: label,
      icon: icon,
      isSelected: filter == current,
      onTap: () => onSelected(filter),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    bool hasRing = false,
    required String label,
    required Color textColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: hasRing
                ? Border.all(color: const Color(0xFF10B981), width: 2)
                : Border.all(color: Colors.white, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
