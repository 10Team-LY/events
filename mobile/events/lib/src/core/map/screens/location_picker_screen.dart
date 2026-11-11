import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/map_venues_layer_controller.dart';
import '../map_config.dart';
import '../models/venue_location.dart';
import '../widgets/app_map_view.dart';
import '../widgets/map_offline_fallback.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/map_floating_search_bar.dart';
import '../../../features/home/data/models/venue_model.dart';

enum LocationPickerMode { edit, view }

/// Comprehensive full-screen or modal MapLibre Location Picker supporting:
/// - Edit Mode: Interactive pin-dropping, dual-section search (My Venues + Places),
///   GPS, pasted link resolve, venues overlay, and address input.
/// - View Mode: Display marker with external directions launchers (Google, Apple, Waze).
/// - Resilient Offline Fallback: If map cannot load or user toggles offline mode,
///   allows GPS, link pasting, or manual coordinates so venue setup is never blocked.
class LocationPickerScreen extends StatefulWidget {
  final LocationPickerMode mode;
  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
  final String? venueName;
  final String? directionsUrlGoogle;
  final String? directionsUrlApple;
  final String? directionsUrlWaze;
  final void Function(VenueLocation location)? onLocationConfirmed;
  final Future<Map<String, dynamic>> Function({String? bbox})?
  onFetchVenuesGeoJson;
  final Future<Map<String, dynamic>> Function(
    String query, {
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  })?
  onSearchPlaces;

  const LocationPickerScreen({
    super.key,
    this.mode = LocationPickerMode.edit,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
    this.venueName,
    this.directionsUrlGoogle,
    this.directionsUrlApple,
    this.directionsUrlWaze,
    this.onLocationConfirmed,
    this.onFetchVenuesGeoJson,
    this.onSearchPlaces,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  MapLibreMapController? _mapController;
  late LatLng _currentLatLng;
  String _currentSource = 'pin';
  String? _placeId;
  String? _mapsSourceUrl;
  bool _isLocating = false;
  bool _isOfflineMode = false;

  final MapVenuesLayerController _venuesLayerController = MapVenuesLayerController();
  List<VenueModel> _loadedVenues = [];

  final _addressCtrl = TextEditingController();

  double _round6(double val) => double.parse(val.toStringAsFixed(6));

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _currentLatLng = LatLng(
        widget.initialLatitude!,
        widget.initialLongitude!,
      );
    } else {
      _currentLatLng = MapConfig.defaultCenter;
    }

    if (widget.initialAddress != null) {
      _addressCtrl.text = widget.initialAddress!;
    }
  }

  @override
  void dispose() {
    _venuesLayerController.detach();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _animateTo(
    LatLng target, {
    double zoom = MapConfig.selectionZoom,
  }) async {
    _currentLatLng = target;
    await _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: zoom),
      ),
    );
    setState(() {});
  }

  // GPS Current Location
  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          AppToast.warning(
            context,
            'Location services are disabled on device.',
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            AppToast.warning(context, 'Location permissions are denied.');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          AppToast.error(
            context,
            'Location permissions are permanently denied. Please enable them in system settings.',
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final roundedLat = _round6(position.latitude);
      final roundedLng = _round6(position.longitude);
      final newLatLng = LatLng(roundedLat, roundedLng);

      _currentSource = 'gps';
      await _animateTo(newLatLng);

      if (mounted) AppToast.success(context, 'Moved to current location');
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Could not determine GPS position: $e');
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  // Load Venues GeoJSON Overlay into MapLibre
  Future<void> _loadVenuesOverlay() async {
    if (widget.onFetchVenuesGeoJson == null || _mapController == null) {
      return;
    }

    try {
      final geoJson = await widget.onFetchVenuesGeoJson!();
      final features = geoJson['features'];
      if (features is! List || features.isEmpty) return;

      final venues = <VenueModel>[];
      for (final f in features) {
        if (f is! Map<String, dynamic>) continue;
        final geom = f['geometry'] as Map<String, dynamic>?;
        final props = f['properties'] as Map<String, dynamic>?;
        final coords = geom?['coordinates'] as List?;
        final id = (f['id'] as num?)?.toInt() ?? (props?['id'] as num?)?.toInt() ?? 0;
        final name = props?['name']?.toString() ?? '';
        final city = props?['city']?.toString() ?? '';
        final addr = props?['address']?.toString() ?? '';
        double? lng = coords != null && coords.isNotEmpty ? (coords[0] as num).toDouble() : null;
        double? lat = coords != null && coords.length > 1 ? (coords[1] as num).toDouble() : null;

        venues.add(
          VenueModel(
            id: id,
            name: name,
            city: city,
            address: addr,
            latitude: lat,
            longitude: lng,
          ),
        );
      }

      _loadedVenues = venues;
      await _venuesLayerController.updateVenues(venues);
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('[LocationPickerScreen] Failed to load venues overlay: $e');
    }
  }

  // Launch external map application
  Future<void> _launchExternalMap(String? urlString) async {
    if (urlString == null || urlString.isEmpty) {
      AppToast.warning(
        context,
        'Direction link is unavailable for this venue.',
      );
      return;
    }

    final uri = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) AppToast.error(context, 'Could not open map app.');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Error launching map: $e');
    }
  }

  void _confirmSelection() {
    final location = VenueLocation(
      latitude: _round6(_currentLatLng.latitude),
      longitude: _round6(_currentLatLng.longitude),
      source: _currentSource,
      address: _addressCtrl.text.trim().isNotEmpty
          ? _addressCtrl.text.trim()
          : null,
      placeId: _placeId,
      mapsSourceUrl: _mapsSourceUrl,
    );

    widget.onLocationConfirmed?.call(location);
    Navigator.of(context).maybePop(location);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final isEditMode = widget.mode == LocationPickerMode.edit;

    // Resilient Offline Fallback Screen Mode
    if (_isOfflineMode) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(l10n.offlineLocationTitle),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(l10n.tryMapBtn),
              onPressed: () => setState(() => _isOfflineMode = false),
            ),
          ],
        ),
        body: MapOfflineFallback(
          initialLatitude: _currentLatLng.latitude,
          initialLongitude: _currentLatLng.longitude,
          initialAddress: _addressCtrl.text.trim(),
          onLocationConfirmed: (location) {
            widget.onLocationConfirmed?.call(location);
            Navigator.of(context).maybePop(location);
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          isEditMode
              ? l10n.pickVenueLocationTitle
              : (widget.venueName ?? l10n.venueInfo),
        ),
        elevation: 0,
        actions: [
          if (isEditMode)
            IconButton(
              tooltip: l10n.switchToOfflineModeTooltip,
              icon: const Icon(Icons.wifi_off_rounded, size: 20),
              onPressed: () => setState(() => _isOfflineMode = true),
            ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Map Canvas
          AppMapView(
            initialTarget: _currentLatLng,
            initialZoom: isEditMode
                ? MapConfig.defaultZoom
                : MapConfig.selectionZoom,
            onMapCreated: (controller) {
              _mapController = controller;
              _venuesLayerController.attach(
                controller,
                isDark: isDark,
                onVenueSelectedCallback: (v) {
                  if (v.hasLocation) {
                    _currentSource = 'venue';
                    _animateTo(LatLng(v.latitude!, v.longitude!));
                  }
                },
              );
            },
            onStyleLoaded: () async {
              await _venuesLayerController.onStyleLoaded(isDark: isDark);
              if (isEditMode) _loadVenuesOverlay();
            },
            onCameraIdle: () {
              if (isEditMode) {
                final target = _mapController?.cameraPosition?.target;
                if (target != null) {
                  setState(() {
                    _currentLatLng = target;
                  });
                }
              }
            },
          ),

          // 2. Fixed Center Pin (Edit Mode Only)
          if (isEditMode)
            Center(
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: 40,
                  ), // Pin tip alignment
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 46,
                        color: Color(0xFF8B6BF7), // Accessible brand purple
                      ),
                      Container(
                        width: 10,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 3. Top Floating Search Bar (Edit Mode Only)
          if (isEditMode)
            Positioned(
              top: 10,
              left: 0,
              right: 0,
              child: MapFloatingSearchBar(
                venues: _loadedVenues,
                biasLatitude: _currentLatLng.latitude,
                biasLongitude: _currentLatLng.longitude,
                onSearchPlaces: widget.onSearchPlaces,
                onVenueSelected: (item) {
                  if (item.hasLocation) {
                    final target = LatLng(item.latitude!, item.longitude!);
                    _currentSource = 'venue';
                    _animateTo(target);
                  }
                },
                onPlaceSelected: (item) {
                  final target = LatLng(item.latitude, item.longitude);
                  _currentSource = 'search';
                  _animateTo(target);
                },
              ),
            ),

          // 4. Floating GPS Button
          if (isEditMode)
            Positioned(
              top: widget.onSearchPlaces != null ? 70 : 16,
              right: 16,
              child: Material(
                color: cardBg,
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isLocating ? null : _getCurrentLocation,
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: _isLocating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.my_location_rounded,
                            size: 22,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                  ),
                ),
              ),
            ),

          // 5. Floating Coordinates Chip
          Positioned(
            top: widget.onSearchPlaces != null ? 74 : 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.pin_drop_rounded,
                    size: 14,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_currentLatLng.latitude.toStringAsFixed(5)}, ${_currentLatLng.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 6. Bottom Controls Sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                border: Border(top: BorderSide(color: cardBorder)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: isEditMode
                  ? _buildEditModeBottomCard(isDark)
                  : _buildViewModeBottomCard(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditModeBottomCard(bool isDark) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Address Input
        AppTextField(
          name: 'address',
          controller: _addressCtrl,
          hintText: l10n.streetAddressOptionalHint,
          prefixIcon: Icons.home_work_outlined,
        ),
        const SizedBox(height: 14),

        // Confirm Button
        AppButton(
          label: l10n.confirmLocationBtn,
          onPressed: _confirmSelection,
        ),
      ],
    );
  }

  Widget _buildViewModeBottomCard(bool isDark) {
    final l10n = AppLocalizations.of(context)!;
    final googleUrl =
        widget.directionsUrlGoogle ??
        'https://www.google.com/maps/dir/?api=1&destination=${_currentLatLng.latitude},${_currentLatLng.longitude}';
    final appleUrl =
        widget.directionsUrlApple ??
        'https://maps.apple.com/?daddr=${_currentLatLng.latitude},${_currentLatLng.longitude}';
    final wazeUrl =
        widget.directionsUrlWaze ??
        'https://waze.com/ul?ll=${_currentLatLng.latitude},${_currentLatLng.longitude}&navigate=yes';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.venueName != null) ...[
          Text(
            widget.venueName!,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
        ],
        if (widget.initialAddress != null) ...[
          Text(
            widget.initialAddress!,
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 12),
        ],

        Text(
          l10n.getDirections,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.map_rounded, size: 16),
                label: const Text('Google', style: TextStyle(fontSize: 12)),
                onPressed: () => _launchExternalMap(googleUrl),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.navigation_rounded, size: 16),
                label: const Text('Apple', style: TextStyle(fontSize: 12)),
                onPressed: () => _launchExternalMap(appleUrl),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.directions_car_rounded, size: 16),
                label: const Text('Waze', style: TextStyle(fontSize: 12)),
                onPressed: () => _launchExternalMap(wazeUrl),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
