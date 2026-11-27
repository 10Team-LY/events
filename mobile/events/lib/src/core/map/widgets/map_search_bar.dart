import 'dart:async';
import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../utils/arabic_text_utils.dart';

class MapSearchResultItem {
  final String title;
  final String subtitle;
  final double latitude;
  final double longitude;
  final String type; // 'venue' or 'place'

  const MapSearchResultItem({
    required this.title,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
    required this.type,
  });
}

/// Dual-section map search bar:
/// 1. "My Venues": instant offline filtering of tenant halls with Arabic normalization.
/// 2. "Places": 400ms debounced proxy search against Photon with stale-request cancellation.
class MapSearchBar extends StatefulWidget {
  final List<Map<String, dynamic>> localVenues;
  final Future<Map<String, dynamic>> Function(
    String query, {
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  })
  onSearchPlaces;
  final void Function(MapSearchResultItem item) onResultSelected;
  final double? biasLatitude;
  final double? biasLongitude;

  const MapSearchBar({
    super.key,
    required this.localVenues,
    required this.onSearchPlaces,
    required this.onResultSelected,
    this.biasLatitude,
    this.biasLongitude,
  });

  @override
  State<MapSearchBar> createState() => _MapSearchBarState();
}

class _MapSearchBarState extends State<MapSearchBar> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _debounceTimer;
  CancelToken? _cancelToken;

  List<MapSearchResultItem> _venueResults = [];
  List<MapSearchResultItem> _placeResults = [];
  bool _isLoadingPlaces = false;
  bool _placesDegraded = false;
  bool _showDropdown = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _searchCtrl.text.isEmpty) {
        setState(() => _showDropdown = false);
      }
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _cancelToken?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _debounceTimer?.cancel();
      _cancelToken?.cancel();
      setState(() {
        _venueResults = [];
        _placeResults = [];
        _isLoadingPlaces = false;
        _placesDegraded = false;
        _showDropdown = false;
      });
      return;
    }

    setState(() => _showDropdown = true);

    // 1. Instant local search in "My Venues" with Arabic normalization
    _searchLocalVenues(trimmed);

    // 2. Debounced places search (400ms, min 3 chars)
    _debounceTimer?.cancel();
    if (trimmed.length < 3) {
      setState(() {
        _placeResults = [];
        _isLoadingPlaces = false;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _searchRemotePlaces(trimmed);
    });
  }

  void _searchLocalVenues(String query) {
    final normalizedQuery = normalizeArabicText(query);
    final results = <MapSearchResultItem>[];

    for (final venue in widget.localVenues) {
      final props = venue['properties'] as Map<String, dynamic>? ?? venue;
      final geom = venue['geometry'] as Map<String, dynamic>?;
      final coords = geom != null ? (geom['coordinates'] as List?) : null;

      final name = (props['name'] as String?) ?? '';
      final city = (props['city'] as String?) ?? '';
      final address = (props['address'] as String?) ?? '';

      final normalizedName = normalizeArabicText(name);
      final normalizedCity = normalizeArabicText(city);
      final normalizedAddress = normalizeArabicText(address);

      if (normalizedName.contains(normalizedQuery) ||
          normalizedCity.contains(normalizedQuery) ||
          normalizedAddress.contains(normalizedQuery)) {
        double? lat;
        double? lng;

        if (coords != null && coords.length >= 2) {
          lng = (coords[0] as num).toDouble();
          lat = (coords[1] as num).toDouble();
        } else if (props['latitude'] != null && props['longitude'] != null) {
          lat = (props['latitude'] as num).toDouble();
          lng = (props['longitude'] as num).toDouble();
        }

        if (lat != null && lng != null) {
          results.add(
            MapSearchResultItem(
              title: name,
              subtitle: [
                if (city.isNotEmpty) city,
                if (address.isNotEmpty) address,
              ].join(' - '),
              latitude: lat,
              longitude: lng,
              type: 'venue',
            ),
          );
        }
      }
    }

    setState(() {
      _venueResults = results;
    });
  }

  Future<void> _searchRemotePlaces(String query) async {
    // Cancel stale in-flight request
    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    setState(() {
      _isLoadingPlaces = true;
      _placesDegraded = false;
    });

    try {
      final res = await widget.onSearchPlaces(
        query,
        lat: widget.biasLatitude,
        lng: widget.biasLongitude,
        cancelToken: _cancelToken,
      );

      final rawList = res['results'] as List? ?? [];
      final isDegraded = res['degraded'] == true;

      final items = rawList.map((e) {
        final map = e as Map<String, dynamic>;
        return MapSearchResultItem(
          title: (map['name'] as String?) ?? query,
          subtitle: (map['label'] as String?) ?? '',
          latitude: (map['lat'] as num).toDouble(),
          longitude: (map['lng'] as num).toDouble(),
          type: 'place',
        );
      }).toList();

      if (mounted) {
        setState(() {
          _placeResults = items;
          _isLoadingPlaces = false;
          _placesDegraded = isDegraded;
        });
      }
    } catch (e) {
      if (mounted &&
          !CancelToken.isCancel(
            e is DioException
                ? e
                : DioException(requestOptions: RequestOptions()),
          )) {
        setState(() {
          _placeResults = [];
          _isLoadingPlaces = false;
          _placesDegraded = true;
        });
      }
    }
  }

  void _selectItem(MapSearchResultItem item) {
    widget.onResultSelected(item);
    _searchCtrl.clear();
    _focusNode.unfocus();
    setState(() {
      _showDropdown = false;
      _venueResults = [];
      _placeResults = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search Input Bar
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              Icon(
                Icons.search_rounded,
                size: 20,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  focusNode: _focusNode,
                  onChanged: _onQueryChanged,
                  decoration: InputDecoration(
                    hintText: l10n.searchPlacesHint,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              if (_searchCtrl.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    _onQueryChanged('');
                  },
                ),
              const SizedBox(width: 6),
            ],
          ),
        ),

        // Dropdown Results Card
        if (_showDropdown) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  // Section 1: My Venues
                  if (_venueResults.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.storefront_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.myVenuesHeader,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ..._venueResults.map(
                      (v) => _buildResultTile(v, isVenue: true),
                    ),
                  ],

                  // Section 2: Places
                  if (_isLoadingPlaces)
                    const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else if (_placeResults.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                      child: Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            l10n.placesHeader,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ..._placeResults.map(
                      (p) => _buildResultTile(p, isVenue: false),
                    ),
                  ],

                  // Degraded Search Warning
                  if (_placesDegraded)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        'Places search unavailable. Drop the pin or paste a link.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.amber.shade700,
                        ),
                      ),
                    ),

                  // Empty State
                  if (!_isLoadingPlaces &&
                      _venueResults.isEmpty &&
                      _placeResults.isEmpty &&
                      _searchCtrl.text.length >= 3)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Center(
                        child: Text(
                          'No venues or places found.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultTile(MapSearchResultItem item, {required bool isVenue}) {
    return InkWell(
      onTap: () => _selectItem(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Icon(
              isVenue ? Icons.business_rounded : Icons.location_on_outlined,
              size: 18,
              color: isVenue ? AppColors.primary : Colors.grey,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.subtitle.isNotEmpty)
                    Text(
                      item.subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
