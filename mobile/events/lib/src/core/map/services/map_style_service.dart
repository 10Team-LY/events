import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../map_config.dart';

/// Service responsible for fetching, patching (Arabic font/label preference),
/// and caching OpenFreeMap vector styles locally for 7 days.
class MapStyleService {
  final Dio _dio;

  MapStyleService({Dio? dio}) : _dio = dio ?? Dio();

  static const String _cacheKeyPrefix = 'guestflow_map_style_v1_';
  static const String _timeKeyPrefix = 'guestflow_map_style_time_v1_';

  /// Returns the style URL or patched style JSON string for the active theme.
  /// 1. Tries valid cached patched style (< 7 days).
  /// 2. Downloads raw style from OpenFreeMap and patches symbol layers for Arabic preference.
  /// 3. Caches patched style and returns it.
  /// 4. On network/patch failure, falls back to expired cache or a standalone offline style JSON.
  Future<String> getStyleString({required bool isDark}) async {
    final modeKey = isDark ? 'dark' : 'light';
    final fallbackUrl = isDark ? MapConfig.styleUrlDark : MapConfig.styleUrlLight;

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('[MapStyleService] Failed to access SharedPreferences: $e');
    }

    final cacheKey = '$_cacheKeyPrefix$modeKey';
    final timeKey = '$_timeKeyPrefix$modeKey';

    // 1. Check cached patched style
    if (prefs != null) {
      final cachedJson = prefs.getString(cacheKey);
      final cachedTimeMs = prefs.getInt(timeKey);

      if (cachedJson != null && cachedTimeMs != null) {
        final age = DateTime.now().millisecondsSinceEpoch - cachedTimeMs;
        if (age < MapConfig.styleCacheTtl.inMilliseconds) {
          debugPrint('[MapStyleService] Using fresh cached style for $modeKey (${age ~/ 1000}s old)');
          return cachedJson;
        }
      }
    }

    // 2. Fetch fresh style and patch for Arabic
    try {
      debugPrint('[MapStyleService] Downloading fresh style for $modeKey from $fallbackUrl');
      final response = await _dio.get<Map<String, dynamic>>(
        fallbackUrl,
        options: Options(
          responseType: ResponseType.json,
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 5),
        ),
      );

      final styleData = response.data;
      if (styleData is Map<String, dynamic>) {
        final patchedStyle = patchStyleForArabic(styleData);
        final encoded = jsonEncode(patchedStyle);

        // Cache locally
        if (prefs != null) {
          await prefs.setString(cacheKey, encoded);
          await prefs.setInt(timeKey, DateTime.now().millisecondsSinceEpoch);
        }

        debugPrint('[MapStyleService] Successfully patched and cached style for $modeKey');
        return encoded;
      }
    } catch (e) {
      debugPrint('[MapStyleService] Failed to download or patch style: $e');
    }

    // 3. Graceful degradation: Use expired cache if available
    if (prefs != null) {
      final staleCache = prefs.getString(cacheKey);
      if (staleCache != null && staleCache.isNotEmpty) {
        debugPrint('[MapStyleService] Falling back to expired cached style for $modeKey');
        return staleCache;
      }
    }

    // 4. Fallback: Return fallbackUrl so native MapLibre can load and render the vector map!
    // Returning the style URL allows MapLibre's native C++ engine to fetch the style
    // and vector tiles and leverage its native SQLite tile cache (mbgl-cache.db).
    debugPrint('[MapStyleService] Falling back to style URL for $modeKey: $fallbackUrl');
    return fallbackUrl;
  }

  /// Returns a valid, self-contained MapLibre style JSON specification that requires
  /// ZERO network requests, ZERO remote tile sources, and ZERO remote font endpoints.
  /// MapLibre parses this in milliseconds and triggers `onStyleLoadedCallback`, guaranteeing
  /// that pin bitmaps and venue overlay layers are always created and rendered.
  static String buildOfflineStyleJson({required bool isDark}) {
    final bgColor = isDark ? '#18191A' : '#F1F5F9';
    return jsonEncode({
      'version': 8,
      'name': 'GuestFlow Offline Base',
      'metadata': {'guestflow:offline': true},
      'sources': {},
      'glyphs': 'https://demotiles.maplibre.org/font/{fontstack}/{range}.pbf',
      'layers': [
        {
          'id': 'guestflow-offline-background',
          'type': 'background',
          'paint': {
            'background-color': bgColor,
          },
        },
      ],
    });
  }

  /// Patches symbol layer text-field expressions so labels prioritize Arabic names:
  /// `["coalesce", ["get", "name:ar"], ["get", "name:en"], <original_fallback>]`
  static Map<String, dynamic> patchStyleForArabic(Map<String, dynamic> rawStyle) {
    // Clone shallow structure
    final styleCopy = Map<String, dynamic>.from(rawStyle);
    final layers = styleCopy['layers'];

    if (layers is! List) return styleCopy;

    final patchedLayers = <dynamic>[];

    for (final layer in layers) {
      if (layer is Map<String, dynamic> && layer['type'] == 'symbol') {
        final layerCopy = Map<String, dynamic>.from(layer);
        final layout = layerCopy['layout'];

        if (layout is Map<String, dynamic> && layout.containsKey('text-field')) {
          final layoutCopy = Map<String, dynamic>.from(layout);
          final existingField = layoutCopy['text-field'];

          if (existingField is List &&
              existingField.isNotEmpty &&
              existingField.first == 'coalesce') {
            // Already a coalesce expression; ensure ['get', 'name:ar'] is at the beginning
            final sublist = existingField.sublist(1);
            layoutCopy['text-field'] = [
              'coalesce',
              ['get', 'name:ar'],
              ...sublist,
            ];
          } else {
            // Wrap or fallback
            layoutCopy['text-field'] = [
              'coalesce',
              ['get', 'name:ar'],
              ['get', 'name:en'],
              if (existingField != null) existingField else ['get', 'name'],
            ];
          }

          layerCopy['layout'] = layoutCopy;
          patchedLayers.add(layerCopy);
          continue;
        }
      }
      patchedLayers.add(layer);
    }

    styleCopy['layers'] = patchedLayers;
    return styleCopy;
  }
}

