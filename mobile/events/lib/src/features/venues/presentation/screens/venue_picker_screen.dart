import 'package:material_ui/material_ui.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:provider/provider.dart';

import '../../../../core/map/controllers/map_venues_layer_controller.dart';
import '../../../../core/map/map_config.dart';
import '../../../../core/map/widgets/app_map_view.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../home/data/models/venue_model.dart';
import '../providers/venues_provider.dart';
import 'venue_form_screen.dart';

/// Interactive Map + List venue picker tailored for event creation & editing.
///
/// Combines the full MapLibre vector map with venue pins and an interactive
/// bottom sheet list with search. Organizers can select a venue from either
/// the map pin or the attached list with bidirectional synchronization.
class VenuePickerScreen extends StatefulWidget {
  final int? initialVenueId;

  const VenuePickerScreen({super.key, this.initialVenueId});

  static Future<VenueModel?> push(BuildContext context, {int? initialVenueId}) {
    return Navigator.of(context).push<VenueModel>(
      MaterialPageRoute(
        builder: (_) => VenuePickerScreen(initialVenueId: initialVenueId),
      ),
    );
  }

  @override
  State<VenuePickerScreen> createState() => _VenuePickerScreenState();
}

class _VenuePickerScreenState extends State<VenuePickerScreen> {
  final MapVenuesLayerController _layerController = MapVenuesLayerController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final TextEditingController _searchCtrl = TextEditingController();

  MapLibreMapController? _mapController;
  VenueModel? _selectedVenue;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final venuesProv = context.read<VenuesProvider>();
      if (venuesProv.allVenues.isEmpty && !venuesProv.isLoading) {
        venuesProv.loadVenues();
      }
      _resolveInitialSelection();
    });
  }

  void _resolveInitialSelection() {
    if (widget.initialVenueId != null) {
      final venuesProv = context.read<VenuesProvider>();
      final match = venuesProv.allVenues.where(
        (v) => v.id == widget.initialVenueId,
      );
      if (match.isNotEmpty) {
        setState(() {
          _selectedVenue = match.first;
        });
        _layerController.selectVenue(match.first.id, animateCamera: true);
      }
    }
  }

  @override
  void dispose() {
    _layerController.detach();
    _sheetController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onVenueSelected(VenueModel venue) {
    setState(() {
      _selectedVenue = venue;
    });
    _layerController.selectVenue(venue.id, animateCamera: true);

    if (venue.hasLocation && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(venue.latitude!, venue.longitude!),
          15.0,
        ),
      );
    }
  }

  Future<void> _handleCreateVenue() async {
    final created = await VenueFormScreen.push(context);
    if (created != null && mounted) {
      final venuesProv = context.read<VenuesProvider>();
      await venuesProv.loadVenues();
      if (!mounted) return;

      final activeVenues = venuesProv.allVenues
          .where((v) => v.isActive)
          .toList();
      await _layerController.updateVenues(activeVenues, forceRecreate: true);

      _onVenueSelected(created);
    }
  }

  void _confirmSelection() {
    if (_selectedVenue != null) {
      Navigator.of(context).pop(_selectedVenue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final venuesProv = context.watch<VenuesProvider>();

    // Only active venues are eligible for new events
    final activeVenues = venuesProv.allVenues.where((v) => v.isActive).toList();

    // Filter by search query
    final displayVenues = _searchQuery.trim().isEmpty
        ? activeVenues
        : activeVenues.where((v) {
            final q = _searchQuery.trim().toLowerCase();
            return v.name.toLowerCase().contains(q) ||
                v.city.toLowerCase().contains(q) ||
                v.address.toLowerCase().contains(q);
          }).toList();

    // Update map layer with current active venues
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _layerController.updateVenues(activeVenues);
      }
    });

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          isRtl ? 'اختيار القاعة / المكان' : 'Select Venue / Hall',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: colors.surface,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _handleCreateVenue,
            icon: const Icon(Icons.add, size: 16),
            label: Text(isRtl ? 'قاعة جديدة' : 'New Venue'),
            style: TextButton.styleFrom(
              foregroundColor: colors.accent,
              textStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Vector Map with Venue Pins
          Positioned.fill(
            child: AppMapView(
              initialTarget: _selectedVenue?.hasLocation == true
                  ? LatLng(
                      _selectedVenue!.latitude!,
                      _selectedVenue!.longitude!,
                    )
                  : MapConfig.defaultCenter,
              initialZoom: _selectedVenue?.hasLocation == true
                  ? 15.0
                  : MapConfig.defaultZoom,
              onMapCreated: (controller) {
                _mapController = controller;
                _layerController.attach(
                  controller,
                  isDark: isDark,
                  onVenueSelectedCallback: (venue) {
                    _onVenueSelected(venue);
                  },
                );
              },
              onStyleLoaded: () async {
                await _layerController.onStyleLoaded(
                  isDark: isDark,
                  initialVenues: activeVenues,
                );
                if (_selectedVenue != null && mounted) {
                  _layerController.selectVenue(
                    _selectedVenue!.id,
                    animateCamera: true,
                  );
                }
              },
            ),
          ),

          // 2. Selection Confirmation Bar (Floats above sheet when a venue is picked)
          if (_selectedVenue != null)
            Positioned(
              top: 12,
              left: 14,
              right: 14,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(14),
                color: colors.surface,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.accent, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colors.accent.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: colors.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _selectedVenue!.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colors.textPrimary,
                                fontSize: 13.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${_selectedVenue!.city}${_selectedVenue!.capacity != null ? " • ${isRtl ? "سعة: " : "Cap: "}${_selectedVenue!.capacity}" : ""}',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 11.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _confirmSelection,
                        child: Text(
                          isRtl ? 'تأكيد الاختيار' : 'Confirm',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 3. Draggable Venues List Bottom Sheet
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.38,
            minChildSize: 0.14,
            maxChildSize: 0.82,
            snap: true,
            snapSizes: const [0.14, 0.38, 0.82],
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Sheet Handle Bar
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(top: 8, bottom: 6),
                        decoration: BoxDecoration(
                          color: colors.textSecondary.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Sheet Header with Count & Search
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.location_city_rounded,
                                size: 16,
                                color: colors.accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isRtl
                                    ? 'قاعات ومواقع الفعاليات (${displayVenues.length})'
                                    : 'Venues & Locations (${displayVenues.length})',
                                style: AppTypography.labelMd.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isRtl
                                ? 'اختر من القائمة أو الخريطة'
                                : 'Tap pin or list item',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Search input
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                      child: SizedBox(
                        height: 38,
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (val) =>
                              setState(() => _searchQuery = val),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: isRtl
                                ? 'بحث بالاسم أو المدينة...'
                                : 'Search by name or city...',
                            hintStyle: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              size: 18,
                              color: colors.textSecondary,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: colors.surfaceRaised,
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: colors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: colors.border),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const Divider(height: 1, thickness: 0.5),

                    // List of Venues
                    Expanded(
                      child: displayVenues.isEmpty
                          ? Center(
                              child: AppEmptyState(
                                icon: Icons.location_off_outlined,
                                title: isRtl
                                    ? 'لا توجد قاعات مطابقة'
                                    : 'No matching venues',
                                description: isRtl
                                    ? 'جرب البحث باسم آخر أو أضف قاعة جديدة'
                                    : 'Try another search term or add a new venue',
                                actionLabel: isRtl ? 'قاعة جديدة' : 'New Venue',
                                onAction: _handleCreateVenue,
                              ),
                            )
                          : ListView.builder(
                              controller: scrollController,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              itemCount: displayVenues.length,
                              itemBuilder: (context, index) {
                                final venue = displayVenues[index];
                                final isSelected =
                                    _selectedVenue?.id == venue.id;

                                return _VenuePickerCard(
                                  venue: venue,
                                  isSelected: isSelected,
                                  onTap: () => _onVenueSelected(venue),
                                  onDoubleTap: () {
                                    _onVenueSelected(venue);
                                    _confirmSelection();
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VenuePickerCard extends StatelessWidget {
  final VenueModel venue;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  const _VenuePickerCard({
    required this.venue,
    required this.isSelected,
    required this.onTap,
    required this.onDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? colors.surfaceRaised : colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? colors.accent : colors.border,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          onDoubleTap: onDoubleTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Selection Radio / Check Indicator
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? colors.accent
                          : colors.textSecondary.withValues(alpha: 0.5),
                      width: 2,
                    ),
                    color: isSelected ? colors.accent : Colors.transparent,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 12),

                // Venue Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              venue.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: colors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (venue.hasLocation)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.pin_drop,
                                    size: 11,
                                    color: colors.accent,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    isRtl ? 'على الخريطة' : 'On map',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: colors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${venue.city} • ${venue.address.isNotEmpty ? venue.address : (isRtl ? "بدون عنوان محدد" : "No address specified")}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (venue.capacity != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.people_outline_rounded,
                              size: 13,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isRtl
                                  ? 'السعة: ${venue.capacity} شخص'
                                  : 'Capacity: ${venue.capacity} guests',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
