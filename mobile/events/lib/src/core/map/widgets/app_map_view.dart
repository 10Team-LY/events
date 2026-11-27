import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../map_config.dart';
import '../services/map_style_service.dart';
import '../../theme/app_colors.dart';

/// Reusable wrapper around MapLibreMap supporting theme-aware OpenFreeMap vector styles,
/// 7-day style caching, Arabic label preference, camera control, and visible attribution.
class AppMapView extends StatefulWidget {
  final LatLng initialTarget;
  final double initialZoom;
  final void Function(MapLibreMapController controller)? onMapCreated;
  final VoidCallback? onStyleLoaded;
  final VoidCallback? onCameraIdle;
  final bool myLocationEnabled;
  final bool compassEnabled;
  final bool showAttribution;
  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;

  const AppMapView({
    super.key,
    this.initialTarget = MapConfig.defaultCenter,
    this.initialZoom = MapConfig.defaultZoom,
    this.onMapCreated,
    this.onStyleLoaded,
    this.onCameraIdle,
    this.myLocationEnabled = false,
    this.compassEnabled = false,
    this.showAttribution = true,
    this.gestureRecognizers,
  });

  @override
  State<AppMapView> createState() => _AppMapViewState();
}

class _AppMapViewState extends State<AppMapView> {
  final MapStyleService _styleService = MapStyleService();
  String? _resolvedStyleString;
  bool _isLoadingStyle = true;
  bool _lastIsDark = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_resolvedStyleString == null || _lastIsDark != isDark) {
      _lastIsDark = isDark;
      _loadStyle(isDark);
    }
  }

  Future<void> _loadStyle(bool isDark) async {
    setState(() {
      _isLoadingStyle = true;
    });

    try {
      final style = await _styleService.getStyleString(isDark: isDark);
      if (mounted) {
        setState(() {
          _resolvedStyleString = style;
          _isLoadingStyle = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _resolvedStyleString = isDark
              ? MapConfig.styleUrlDark
              : MapConfig.styleUrlLight;
          _isLoadingStyle = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoadingStyle && _resolvedStyleString == null) {
      return Container(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    final effectiveStyle =
        _resolvedStyleString ??
        (isDark ? MapConfig.styleUrlDark : MapConfig.styleUrlLight);

    final defaultGestures = <Factory<OneSequenceGestureRecognizer>>{
      Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
    };

    return Stack(
      children: [
        MapLibreMap(
          initialCameraPosition: CameraPosition(
            target: widget.initialTarget,
            zoom: widget.initialZoom,
          ),
          styleString: effectiveStyle,
          gestureRecognizers: widget.gestureRecognizers ?? defaultGestures,
          onMapCreated: widget.onMapCreated,
          onStyleLoadedCallback: widget.onStyleLoaded,
          onCameraIdle: widget.onCameraIdle,
          trackCameraPosition: true,

          myLocationEnabled: widget.myLocationEnabled,
          compassEnabled: widget.compassEnabled,
          attributionButtonMargins: const Point(
            -200,
            -200,
          ), // Render custom visible badge
        ),

        // Visible Attribution Badge
        if (widget.showAttribution)
          Positioned(
            left: 8,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: (isDark ? Colors.black : Colors.white).withValues(
                  alpha: 0.7,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                MapConfig.attributionText,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
