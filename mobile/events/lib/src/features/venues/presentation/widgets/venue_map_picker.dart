import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:provider/provider.dart';

import '../../../../core/map/map_config.dart';
import '../../../../core/map/models/venue_location.dart';
import '../../../../core/map/screens/location_picker_screen.dart';
import '../../../../core/map/widgets/app_map_view.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../home/data/repositories/dashboard_repository.dart';

class VenueMapPicker extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final void Function({
    required double latitude,
    required double longitude,
    required String source,
    String? placeId,
    String? mapsSourceUrl,
  })
  onLocationSelected;

  const VenueMapPicker({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    required this.onLocationSelected,
  });

  @override
  State<VenueMapPicker> createState() => _VenueMapPickerState();
}

class _VenueMapPickerState extends State<VenueMapPicker> {
  MapLibreMapController? _mapController;
  late LatLng _currentLatLng;
  String _currentSource = 'pin';
  String? _placeId;
  String? _mapsSourceUrl;
  bool _isLocating = false;

  static const LatLng _defaultLocation = LatLng(
    24.7136,
    46.6753,
  ); // Riyadh baseline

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
      _currentLatLng = _defaultLocation;
    }

    // Emit initial location immediately on mount so parent forms have valid coordinates by default
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onLocationSelected(
          latitude: _round6(_currentLatLng.latitude),
          longitude: _round6(_currentLatLng.longitude),
          source: _currentSource,
        );
      }
    });
  }

  @override
  void dispose() {
    _mapController = null;
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          AppToast.warning(
            context,
            l10n?.locationServicesDisabled ??
                'Location services are disabled on your device.',
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            AppToast.warning(
              context,
              l10n?.locationPermissionsDenied ??
                  'Location permissions are denied.',
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          AppToast.error(
            context,
            l10n?.locationPermissionsPermanentlyDenied ??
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
      _currentLatLng = newLatLng;
      _currentSource = 'gps';
      _placeId = null;
      _mapsSourceUrl = null;

      if (mounted && _mapController != null) {
        try {
          if (!_mapController!.isDisposed) {
            _mapController!.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(target: newLatLng, zoom: 16.5),
              ),
            );
          }
        } catch (_) {}
      }

      widget.onLocationSelected(
        latitude: roundedLat,
        longitude: roundedLng,
        source: 'gps',
      );

      if (mounted) {
        AppToast.success(
          context,
          l10n?.movedToCurrentLocation ?? 'Moved to current location',
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(
          context,
          l10n?.couldNotDetermineGps(e.toString()) ??
              'Could not determine GPS position: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBorder = isDark
        ? const Color(0xFF3E4042)
        : const Color(0xFFE4E6EB);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Interactive Map with Fixed Center Pin
        Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AppMapView(
                  initialTarget: _currentLatLng,
                  initialZoom: 15.0,
                  showAttribution:
                      false, // Attribution is placed under the container
                  onMapCreated: (controller) => _mapController = controller,
                  onCameraIdle: () {
                    if (!mounted) return;
                    final controller = _mapController;
                    if (controller == null) return;
                    try {
                      if (controller.isDisposed) return;
                      final target = controller.cameraPosition?.target;
                      if (target != null && mounted) {
                        _currentLatLng = target;
                        _currentSource = 'pin';
                        _placeId = null;
                        _mapsSourceUrl = null;
                        widget.onLocationSelected(
                          latitude: _round6(_currentLatLng.latitude),
                          longitude: _round6(_currentLatLng.longitude),
                          source: _currentSource,
                          placeId: _placeId,
                          mapsSourceUrl: _mapsSourceUrl,
                        );
                        setState(() {});
                      }
                    } catch (_) {
                      // Handled if controller was disposed during unmount
                    }
                  },
                ),

                // Fixed Center Pin
                IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 40,
                        color: Color(0xFF7C3AED), // Brand purple
                      ),
                      Container(
                        width: 8,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),

                // GPS Current Location Floating Button
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Material(
                    color: isDark ? const Color(0xFF242526) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    elevation: 3,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _isLocating ? null : _getCurrentLocation,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: _isLocating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                Icons.my_location_rounded,
                                size: 20,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.lightTextPrimary,
                              ),
                      ),
                    ),
                  ),
                ),

                // Fullscreen Map Expand Button
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Material(
                    color: isDark ? const Color(0xFF242526) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    elevation: 3,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        DashboardRepository? repo;
                        try {
                          repo = context.read<DashboardRepository>();
                        } catch (_) {}

                        final result = await Navigator.push<VenueLocation>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LocationPickerScreen(
                              mode: LocationPickerMode.edit,
                              initialLatitude: _currentLatLng.latitude,
                              initialLongitude: _currentLatLng.longitude,
                              onFetchVenuesGeoJson: repo != null
                                  ? ({bbox}) =>
                                        repo!.fetchVenuesGeoJson(bbox: bbox)
                                  : null,
                              onSearchPlaces: repo != null
                                  ? (q, {lat, lng, cancelToken}) =>
                                        repo!.searchPlaces(
                                          q,
                                          lat: lat,
                                          lng: lng,
                                          cancelToken: cancelToken,
                                        )
                                  : null,
                            ),
                          ),
                        );
                        if (result != null) {
                          final newLatLng = LatLng(
                            result.latitude,
                            result.longitude,
                          );
                          _currentLatLng = newLatLng;
                          _currentSource = result.source;
                          _placeId = result.placeId;
                          _mapsSourceUrl = result.mapsSourceUrl;
                          _mapController?.animateCamera(
                            CameraUpdate.newCameraPosition(
                              CameraPosition(target: newLatLng, zoom: 16.5),
                            ),
                          );
                          widget.onLocationSelected(
                            latitude: result.latitude,
                            longitude: result.longitude,
                            source: result.source,
                            placeId: result.placeId,
                            mapsSourceUrl: result.mapsSourceUrl,
                          );
                          setState(() {});
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Icon(
                          Icons.fullscreen_rounded,
                          size: 20,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                  ),
                ),

                // Coordinates pill badge at bottom
                Positioned(
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.pin_drop_outlined,
                          size: 12,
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
              ],
            ),
          ),
        ),

        // Attribution
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 4, end: 6),
          child: Text(
            MapConfig.attributionText,
            style: TextStyle(
              fontSize: 9,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
