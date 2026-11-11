import 'package:events/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/venue_location.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_toast.dart';

/// Fallback widget displayed when map tiles or vector styles cannot load (offline or server error).
/// Guarantees that venue creation is NEVER blocked by allowing GPS capture, link resolution,
/// or manual coordinate confirmation.
class MapOfflineFallback extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
  final void Function(VenueLocation location) onLocationConfirmed;

  const MapOfflineFallback({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
    required this.onLocationConfirmed,
  });

  @override
  State<MapOfflineFallback> createState() => _MapOfflineFallbackState();
}

class _MapOfflineFallbackState extends State<MapOfflineFallback> {
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _currentSource = 'manual';
  String? _placeId;
  String? _mapsSourceUrl;
  bool _isLocating = false;

  double _round6(double val) => double.parse(val.toStringAsFixed(6));

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null) {
      _latCtrl.text = widget.initialLatitude!.toStringAsFixed(6);
    }
    if (widget.initialLongitude != null) {
      _lngCtrl.text = widget.initialLongitude!.toStringAsFixed(6);
    }
    if (widget.initialAddress != null) {
      _addressCtrl.text = widget.initialAddress!;
    }
  }

  @override
  void dispose() {
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          AppToast.warning(
            context,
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

      setState(() {
        _latCtrl.text = roundedLat.toStringAsFixed(6);
        _lngCtrl.text = roundedLng.toStringAsFixed(6);
        _currentSource = 'gps';
      });

      if (mounted) {
        AppToast.success(context, 'Captured GPS coordinates successfully!');
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Could not determine GPS position: $e');
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _confirm() {
    final lat = double.tryParse(_latCtrl.text.trim());
    final lng = double.tryParse(_lngCtrl.text.trim());

    if (lat == null || lng == null) {
      AppToast.error(
        context,
        'Please provide valid latitude and longitude coordinates.',
      );
      return;
    }

    if (lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180 ||
        (lat == 0 && lng == 0)) {
      AppToast.error(context, 'Coordinates are outside valid ranges.');
      return;
    }

    final location = VenueLocation(
      latitude: _round6(lat),
      longitude: _round6(lng),
      source: _currentSource,
      address: _addressCtrl.text.trim().isNotEmpty
          ? _addressCtrl.text.trim()
          : null,
      placeId: _placeId,
      mapsSourceUrl: _mapsSourceUrl,
    );

    widget.onLocationConfirmed(location);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Warning Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      color: Colors.amber,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.offlineLocationModeTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.offlineLocationModeDesc,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 1. GPS Button
              AppButton(
                label: l10n.useCurrentGpsBtn,
                icon: Icons.my_location_rounded,
                isLoading: _isLocating,
                onPressed: _getCurrentLocation,
              ),
              const SizedBox(height: 16),

              // Divider with 'OR'
              Row(
                children: [
                  Expanded(child: Divider(color: cardBorder)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      l10n.or,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: cardBorder)),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Coordinates Input (Latitude, Longitude)
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      name: 'latitude',
                      controller: _latCtrl,
                      labelText: l10n.latitudeLabel,
                      hintText: 'e.g. 24.713600',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      name: 'longitude',
                      controller: _lngCtrl,
                      labelText: l10n.longitudeLabel,
                      hintText: 'e.g. 46.675300',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Street Address
              AppTextField(
                name: 'address',
                controller: _addressCtrl,
                labelText: l10n.streetAddressOptionalHint,
                hintText: 'e.g. King Fahd Road, Al Olaya',
                prefixIcon: Icons.home_work_outlined,
              ),
              const SizedBox(height: 20),

              // Confirm Button
              AppButton(
                label: l10n.confirmCoordinatesBtn,
                onPressed: _confirm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
