import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../map_config.dart';
import '../utils/map_pin_bitmap_generator.dart';
import '../../../features/home/data/models/venue_model.dart';

/// Centralized MapLibre controller for rendering tenant venues with:
/// - Clustering at lower zoom levels with count badges
/// - Amber teardrop pin markers registered at runtime
/// - Brand violet highlight ring on selection
/// - Anti-collision venue name labels with contrasting halos (zoom >= 12)
/// - Idempotent re-initialization across theme style reloads
/// - Camera fitting to venue bounding boxes
class MapVenuesLayerController {
  static const String sourceId = 'tenant-venues-source';
  static const String clusterCirclesLayerId = 'venues-cluster-circles';
  static const String clusterCountLayerId = 'venues-cluster-count';
  static const String eventGlowLayerId = 'venues-event-glow';
  static const String unclusteredPinsLayerId = 'venues-unclustered-pins';
  static const String unclusteredLabelsLayerId = 'venues-unclustered-labels';
  static const String selectedLabelsLayerId = 'venues-selected-label';

  /// Anti-collision filter for unclustered labels: excludes clustered points and selected venues.
  static const List<dynamic> unclusteredLabelsFilter = [
    'all',
    [
      '!',
      ['has', 'point_count'],
    ],
    [
      '!=',
      ['get', 'is_selected'],
      true,
    ],
  ];

  /// Filter for selected label: strictly matching the actively selected venue.
  static const List<dynamic> selectedLabelsFilter = [
    'all',
    [
      '!',
      ['has', 'point_count'],
    ],
    [
      '==',
      ['get', 'is_selected'],
      true,
    ],
  ];

  MapLibreMapController? _mapController;
  List<VenueModel> _venues = [];
  int? _selectedVenueId;
  bool _isDark = false;
  bool _isLayerActive = false;
  bool _isRecreating = false;
  bool _pendingRecreate = false;
  bool _hasFittedInitialCamera = false;
  DateTime? _lastTapTime;
  int? _lastTappedVenueId;
  void Function(VenueModel venue)? onVenueSelected;

  MapLibreMapController? get mapController => _mapController;
  List<VenueModel> get venues => List.unmodifiable(_venues);
  int? get selectedVenueId => _selectedVenueId;
  bool get hasFittedInitialCamera => _hasFittedInitialCamera;

  /// Resets initial camera bounds state so next venue load can re-fit.
  void resetInitialCameraFit() {
    _hasFittedInitialCamera = false;
  }

  /// Returns only venues that have valid, plottable GPS coordinates.
  List<VenueModel> get validVenues {
    return _venues
        .where((v) => isValidCoordinate(v.latitude, v.longitude))
        .toList();
  }

  /// Returns venues that have missing or invalid (0, 0) coordinates.
  List<VenueModel> get venuesWithoutLocation {
    return _venues
        .where((v) => !isValidCoordinate(v.latitude, v.longitude))
        .toList();
  }

  /// Helper to check if latitude and longitude form a valid geographical point.
  static bool isValidCoordinate(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    if (lat == 0.0 && lng == 0.0) return false;
    if (lat < -90.0 || lat > 90.0) return false;
    if (lng < -180.0 || lng > 180.0) return false;
    return true;
  }

  /// Builds a valid GeoJSON FeatureCollection compliant with RFC 7946 from venues.
  /// Note: GeoJSON coordinates are ALWAYS [longitude, latitude].
  static Map<String, dynamic> buildGeoJson(
    List<VenueModel> venues, {
    int? selectedVenueId,
  }) {
    final features = <Map<String, dynamic>>[];

    for (final v in venues) {
      if (!isValidCoordinate(v.latitude, v.longitude)) continue;

      final isSelected = v.id == selectedVenueId;
      String iconName;
      if (!v.isActive) {
        iconName = MapPinBitmapGenerator.pinArchived;
      } else if (isSelected) {
        if (v.isLive) {
          iconName = MapPinBitmapGenerator.pinLiveSelected;
        } else if (v.isUpcoming || v.hasEvents) {
          iconName = MapPinBitmapGenerator.pinUpcomingSelected;
        } else {
          iconName = MapPinBitmapGenerator.pinSelected;
        }
      } else {
        if (v.isLive) {
          iconName = MapPinBitmapGenerator.pinLive;
        } else if (v.isUpcoming || v.hasEvents) {
          iconName = MapPinBitmapGenerator.pinUpcoming;
        } else {
          iconName = MapPinBitmapGenerator.pinAmber;
        }
      }

      features.add({
        'type': 'Feature',
        'id': v.id,
        'geometry': {
          'type': 'Point',
          'coordinates': [v.longitude!, v.latitude!],
        },
        'properties': {
          'id': v.id,
          'venue_id': v.id,
          'name': v.name,
          'city': v.city,
          'address': v.address,
          'capacity': v.capacity ?? 0,
          'is_active': v.isActive,
          'is_selected': isSelected,
          'event_state': v.eventState,
          'has_events': v.hasEvents ? 1 : 0,
          'icon': iconName,
        },
      });
    }

    return {'type': 'FeatureCollection', 'features': features};
  }

  /// Calculates the bounding box that encompasses all valid venues.
  static LatLngBounds? calculateBounds(List<VenueModel> venues) {
    final valid = venues
        .where((v) => isValidCoordinate(v.latitude, v.longitude))
        .toList();
    if (valid.isEmpty) return null;

    double minLat = valid.first.latitude!;
    double maxLat = valid.first.latitude!;
    double minLng = valid.first.longitude!;
    double maxLng = valid.first.longitude!;

    for (final v in valid) {
      minLat = math.min(minLat, v.latitude!);
      maxLat = math.max(maxLat, v.latitude!);
      minLng = math.min(minLng, v.longitude!);
      maxLng = math.max(maxLng, v.longitude!);
    }

    // Add tiny buffer if all venues share the exact same coordinate
    if (minLat == maxLat && minLng == maxLng) {
      minLat -= 0.005;
      maxLat += 0.005;
      minLng -= 0.005;
      maxLng += 0.005;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  /// Attach the map controller and initialize listeners.
  void attach(
    MapLibreMapController controller, {
    required bool isDark,
    void Function(VenueModel venue)? onVenueSelectedCallback,
  }) {
    _mapController = controller;
    _isDark = isDark;
    if (onVenueSelectedCallback != null) {
      onVenueSelected = onVenueSelectedCallback;
    }

    _mapController!.onFeatureTapped.add(_handleFeatureTapped);
  }

  /// Detach controller and clean up listeners.
  void detach() {
    if (_mapController != null) {
      _mapController!.onFeatureTapped.remove(_handleFeatureTapped);
      _mapController = null;
    }
    _isLayerActive = false;
  }

  /// Called whenever the map style finishes loading (including theme changes).
  /// Re-registers pin bitmaps and completely re-adds GeoJSON source & layers.
  Future<void> onStyleLoaded({
    required bool isDark,
    List<VenueModel>? initialVenues,
  }) async {
    _isDark = isDark;
    if (initialVenues != null) {
      _venues = List.from(initialVenues);
    }
    if (_mapController == null) return;

    _isLayerActive = false;
    // 1. Re-register pin bitmaps (style reloads discard loaded textures)
    await MapPinBitmapGenerator.registerAllPinBitmaps(_mapController!);

    // 2. Set up layers
    await _recreateLayers();

    // 3. Auto-fit camera if venues exist and haven't fitted yet
    if (validVenues.isNotEmpty && !_hasFittedInitialCamera) {
      _hasFittedInitialCamera = true;
      await fitBoundsToVenues();
    }
  }

  /// Updates the list of venues and pushes new data to the GeoJSON source.
  Future<void> updateVenues(
    List<VenueModel> newVenues, {
    bool autoFitCameraIfFirstLoad = false,
    bool forceRecreate = false,
  }) async {
    final previousValidCount = validVenues.length;
    _venues = List.from(newVenues);

    if (_mapController == null) return;

    final geoJson = buildGeoJson(_venues, selectedVenueId: _selectedVenueId);

    // If layer was previously active with 0 valid venues and now has valid venues,
    // or if forceRecreate is requested, perform full layer recreate so MapLibre binds cleanly.
    final shouldRecreate =
        forceRecreate ||
        !_isLayerActive ||
        (previousValidCount == 0 && validVenues.isNotEmpty);

    if (!shouldRecreate) {
      try {
        await _mapController!.setGeoJsonSource(sourceId, geoJson);
      } catch (_) {
        // Source may have been destroyed during style change; recreate
        await _recreateLayers();
      }
    } else {
      await _recreateLayers();
    }

    if (validVenues.isNotEmpty &&
        (autoFitCameraIfFirstLoad || !_hasFittedInitialCamera)) {
      _hasFittedInitialCamera = true;
      await fitBoundsToVenues();
    }
  }

  /// Selects a venue, updating pin icons and centering camera.
  Future<void> selectVenue(int? venueId, {bool animateCamera = true}) async {
    _selectedVenueId = venueId;

    if (_mapController != null && _isLayerActive) {
      final geoJson = buildGeoJson(_venues, selectedVenueId: _selectedVenueId);
      try {
        await _mapController!.setGeoJsonSource(sourceId, geoJson);
      } catch (_) {}
    }

    if (venueId != null && animateCamera && _mapController != null) {
      final matches = _venues.where((v) => v.id == venueId);
      if (matches.isNotEmpty) {
        final venue = matches.first;
        if (isValidCoordinate(venue.latitude, venue.longitude)) {
          await _mapController!.animateCamera(
            CameraUpdate.newLatLngZoom(
              LatLng(venue.latitude!, venue.longitude!),
              15.5,
            ),
          );
        }
      }
    }
  }

  /// Smoothly zooms and pans camera to fit all valid venues with safe insets.
  Future<void> fitBoundsToVenues({
    EdgeInsets insets = const EdgeInsets.only(
      top: 80,
      bottom: 220,
      left: 40,
      right: 40,
    ),
  }) async {
    if (_mapController == null) return;

    final valid = validVenues;
    if (valid.isEmpty) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          MapConfig.defaultCenter,
          MapConfig.defaultZoom,
        ),
      );
      return;
    }

    if (valid.length == 1) {
      final v = valid.first;
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(v.latitude!, v.longitude!), 15.0),
      );
      return;
    }

    final bounds = calculateBounds(valid);
    if (bounds != null) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          bounds,
          left: insets.left,
          top: insets.top,
          right: insets.right,
          bottom: insets.bottom,
        ),
      );
    }
  }

  /// Animate camera to zoom in by 1.0 level.
  Future<void> zoomIn() async {
    if (_mapController != null) {
      await _mapController!.animateCamera(CameraUpdate.zoomIn());
    }
  }

  /// Animate camera to zoom out by 1.0 level.
  Future<void> zoomOut() async {
    if (_mapController != null) {
      await _mapController!.animateCamera(CameraUpdate.zoomOut());
    }
  }

  /// Safely removes prior layers and sources, then rebuilds them with current data.
  Future<void> _recreateLayers() async {
    if (_mapController == null) return;
    if (_isRecreating) {
      _pendingRecreate = true;
      return;
    }
    _isRecreating = true;

    // Remove existing layers & source defensively to avoid duplicate ID exceptions
    try {
      await _mapController!.removeLayer(selectedLabelsLayerId);
    } catch (_) {}
    try {
      await _mapController!.removeLayer(unclusteredLabelsLayerId);
    } catch (_) {}
    try {
      await _mapController!.removeLayer(unclusteredPinsLayerId);
    } catch (_) {}
    try {
      await _mapController!.removeLayer(eventGlowLayerId);
    } catch (_) {}
    try {
      await _mapController!.removeLayer(clusterCountLayerId);
    } catch (_) {}
    try {
      await _mapController!.removeLayer(clusterCirclesLayerId);
    } catch (_) {}
    try {
      await _mapController!.removeSource(sourceId);
    } catch (_) {}

    // Ensure all pin bitmaps are registered on the map style
    await MapPinBitmapGenerator.registerAllPinBitmaps(_mapController!);

    final geoJson = buildGeoJson(_venues, selectedVenueId: _selectedVenueId);

    try {
      // 1. Add Clustered GeoJSON Source
      // Cluster only at country/regional zoom levels (< 10) so city/neighborhood views (>= 10)
      // always show the actual venue teardrop pins directly!
      await _mapController!.addSource(
        sourceId,
        GeojsonSourceProperties(
          data: geoJson,
          cluster: true,
          clusterMaxZoom: 9,
          clusterRadius: 45,
        ),
      );

      // 2. Cluster Circles Layer (Active only at zoom < 10)
      await _mapController!.addCircleLayer(
        sourceId,
        clusterCirclesLayerId,
        const CircleLayerProperties(
          circleColor: '#F59E0B', // Warm Amber
          circleRadius: 18.0,
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.5,
        ),
        filter: ['has', 'point_count'],
        maxzoom: 10.0,
        enableInteraction: true,
      );

      // 3. Cluster Count Text Layer (Active only at zoom < 10)
      await _mapController!.addSymbolLayer(
        sourceId,
        clusterCountLayerId,
        const SymbolLayerProperties(
          textField: '{point_count}',
          textFont: ['Noto Sans Regular'],
          textSize: 12.0,
          textColor: '#FFFFFF',
          textAllowOverlap: true,
          textIgnorePlacement: true,
        ),
        filter: ['has', 'point_count'],
        maxzoom: 10.0,
        enableInteraction: false,
      );

      // 4. Venue Event Glow Layer (Soft green circle below pins for venues with events)
      await _mapController!.addCircleLayer(
        sourceId,
        eventGlowLayerId,
        const CircleLayerProperties(
          circleColor: '#10B981', // Emerald / Success Green
          circleOpacity: 0.25,
          circleRadius: 18.0,
          circleStrokeColor: '#10B981',
          circleStrokeWidth: 1.5,
          circleStrokeOpacity: 0.50,
        ),
        filter: [
          'all',
          [
            '!',
            ['has', 'point_count'],
          ],
          [
            '==',
            ['get', 'has_events'],
            1,
          ],
        ],
        enableInteraction: false,
      );

      // 5. Individual Venue Pins Layer (Always active, prominent teardrop pins with event indicators)
      await _mapController!.addSymbolLayer(
        sourceId,
        unclusteredPinsLayerId,
        const SymbolLayerProperties(
          iconImage: '{icon}',
          iconAnchor: 'bottom',
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
          iconSize: 0.75,
        ),
        filter: [
          '!',
          ['has', 'point_count'],
        ],
        enableInteraction: true,
      );

      // 6. Individual Venue Name Labels (anchored directly above the pin head, visible at zoom >= 9.0)
      try {
        await _mapController!.addSymbolLayer(
          sourceId,
          unclusteredLabelsLayerId,
          SymbolLayerProperties(
            textField: '{name}',
            textFont: const ['Noto Sans Regular'],
            textAnchor: 'bottom',
            textOffset: const [0, -3.2],
            textSize: 14.0,
            textMaxWidth: 11.0,
            textOptional:
                true, // Guarantees pin icons stay visible even if glyphs fail
            textAllowOverlap: true,
            textIgnorePlacement: true,
            textColor: _isDark ? '#F8FAFC' : '#0F172A',
            textHaloColor: _isDark ? '#000000' : '#FFFFFF',
            textHaloWidth: 2.2,
          ),
          filter: unclusteredLabelsFilter,
          minzoom: 9.0,
          enableInteraction: true,
        );
      } catch (e) {
        debugPrint(
          '[MapVenuesLayerController] Warning creating labels layer: $e',
        );
      }

      // 7. Selected Venue Name Label (Always shown with prominent halo & overlap directly above pin head)
      try {
        await _mapController!.addSymbolLayer(
          sourceId,
          selectedLabelsLayerId,
          SymbolLayerProperties(
            textField: '{name}',
            textFont: const ['Noto Sans Regular'],
            textAnchor: 'bottom',
            textOffset: const [0, -3.4],
            textSize: 15.0,
            textMaxWidth: 11.0,
            textOptional: true,
            textColor: _isDark ? '#FFFFFF' : '#0F172A',
            textHaloColor: _isDark ? '#000000' : '#FFFFFF',
            textHaloWidth: 2.6,
            textAllowOverlap: true,
            textIgnorePlacement: true,
          ),
          filter: selectedLabelsFilter,
          minzoom: 9.0,
          enableInteraction: true,
        );
      } catch (e) {
        debugPrint(
          '[MapVenuesLayerController] Warning creating selected label layer: $e',
        );
      }

      _isLayerActive = true;
    } catch (e) {
      debugPrint('[MapVenuesLayerController] Error creating map layers: $e');
      _isLayerActive = false;
    } finally {
      _isRecreating = false;
      if (_pendingRecreate) {
        _pendingRecreate = false;
        await _recreateLayers();
      }
    }
  }

  /// Handles user taps on cluster circles or unclustered venue pins.
  void _handleFeatureTapped(
    dynamic point,
    LatLng? latLng,
    String? id,
    String? layerId,
    dynamic annotation,
  ) {
    if (_mapController == null) return;

    // Cluster tap -> zoom into cluster
    if (layerId == clusterCirclesLayerId && latLng != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          latLng,
          (_mapController!.cameraPosition?.zoom ?? 11.0) + 2.5,
        ),
      );
      return;
    }

    // Pin or Label tap -> select venue
    if ((layerId == unclusteredPinsLayerId ||
        layerId == unclusteredLabelsLayerId ||
        layerId == selectedLabelsLayerId)) {
      VenueModel? matchedVenue;

      // 1. Try matching top-level feature id
      if (id != null) {
        final parsedId = int.tryParse(id);
        if (parsedId != null) {
          final matches = _venues.where((v) => v.id == parsedId);
          if (matches.isNotEmpty) matchedVenue = matches.first;
        }
      }

      // 2. Fallback: match nearest venue coordinate
      if (matchedVenue == null && latLng != null) {
        double minDistance = double.infinity;
        for (final v in validVenues) {
          final d = math.sqrt(
            math.pow(v.latitude! - latLng.latitude, 2) +
                math.pow(v.longitude! - latLng.longitude, 2),
          );
          if (d < minDistance && d < 0.005) {
            minDistance = d;
            matchedVenue = v;
          }
        }
      }

      if (matchedVenue != null) {
        final now = DateTime.now();
        if (_lastTapTime != null &&
            now.difference(_lastTapTime!) < const Duration(milliseconds: 400) &&
            _lastTappedVenueId == matchedVenue.id) {
          return;
        }
        _lastTapTime = now;
        _lastTappedVenueId = matchedVenue.id;

        selectVenue(matchedVenue.id, animateCamera: true);
        onVenueSelected?.call(matchedVenue);
      }
    }
  }
}
