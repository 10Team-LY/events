import 'package:maplibre_gl/maplibre_gl.dart';

/// Single source of truth for all mapping configuration across GuestFlow.
/// Provider-agnostic tokens allow swapping map providers without changing UI screens.
class MapConfig {
  MapConfig._();

  /// OpenFreeMap Liberty style for light mode.
  static const String styleUrlLight = 'https://tiles.openfreemap.org/styles/liberty';

  /// OpenFreeMap Dark style (Carto Dark Matter fork) matching our Facebook dark mode.
  static const String styleUrlDark = 'https://tiles.openfreemap.org/styles/dark';

  /// Riyadh baseline coordinates for initial center.
  static const LatLng defaultCenter = LatLng(24.7136, 46.6753);

  /// Default camera zoom level.
  static const double defaultZoom = 15.0;

  /// High-detail target zoom for animated fly-to selections.
  static const double selectionZoom = 16.5;

  /// Whether geo-search (Photon places proxy) is enabled.
  static const bool geoSearchEnabled = true;

  /// Required attribution text. Must be visibly rendered on every map instance.
  static const String attributionText =
      '© OpenFreeMap © OpenMapTiles © OpenStreetMap contributors';

  /// Cache TTL for patched Arabic style JSON files (7 days).
  static const Duration styleCacheTtl = Duration(days: 7);
}

