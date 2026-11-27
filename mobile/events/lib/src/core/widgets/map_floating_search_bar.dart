import 'dart:async';
import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'app_back_button.dart';
import '../theme/app_colors.dart';
import '../utils/arabic_text_utils.dart';
import '../../features/home/data/models/venue_model.dart';
import '../map/widgets/map_search_bar.dart';

/// Reusable Google Maps-style floating search widget.
/// - Resting state: sleek floating pill button on top of the map.
/// - Expanded state: slides open input header with autofocus, raising the keyboard.
/// - Dual results dropdown: "My Venues" (instant local) + "Places & Addresses" (Photon proxy).
/// - Selecting an item closes the search, dismisses keyboard, and fires selection callbacks.
class MapFloatingSearchBar extends StatefulWidget {
  final List<VenueModel> venues;
  final void Function(VenueModel venue)? onVenueSelected;
  final void Function(MapSearchResultItem place)? onPlaceSelected;
  final Future<Map<String, dynamic>> Function(
    String query, {
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  })?
  onSearchPlaces;
  final double? biasLatitude;
  final double? biasLongitude;
  final String? placeholder;
  final EdgeInsets margin;

  const MapFloatingSearchBar({
    super.key,
    required this.venues,
    this.onVenueSelected,
    this.onPlaceSelected,
    this.onSearchPlaces,
    this.biasLatitude,
    this.biasLongitude,
    this.placeholder,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  @override
  State<MapFloatingSearchBar> createState() => _MapFloatingSearchBarState();
}

class _MapFloatingSearchBarState extends State<MapFloatingSearchBar> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isExpanded = false;
  bool _isLoadingPlaces = false;
  Timer? _debounceTimer;
  CancelToken? _cancelToken;

  List<VenueModel> _venueResults = [];
  List<MapSearchResultItem> _placeResults = [];

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _cancelToken?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _expandSearch() {
    setState(() {
      _isExpanded = true;
      _filterVenues(_searchCtrl.text);
    });
    Future.delayed(const Duration(milliseconds: 50), () {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _collapseSearch() {
    _debounceTimer?.cancel();
    _cancelToken?.cancel();
    _focusNode.unfocus();
    setState(() {
      _isExpanded = false;
      _isLoadingPlaces = false;
    });
  }

  void _onQueryChanged(String query) {
    final trimmed = query.trim();
    _filterVenues(trimmed);

    _debounceTimer?.cancel();
    _cancelToken?.cancel();

    if (trimmed.length < 3 || widget.onSearchPlaces == null) {
      setState(() {
        _placeResults = [];
        _isLoadingPlaces = false;
      });
      return;
    }

    setState(() => _isLoadingPlaces = true);

    _debounceTimer = Timer(const Duration(milliseconds: 400), () async {
      await _fetchRemotePlaces(trimmed);
    });
  }

  void _filterVenues(String query) {
    final normalized = normalizeArabicText(query);
    if (normalized.isEmpty) {
      // Show up to 5 initial venues when query is empty
      setState(() {
        _venueResults = widget.venues.take(5).toList();
      });
      return;
    }

    final matches = widget.venues.where((v) {
      final nameNorm = normalizeArabicText(v.name);
      final cityNorm = normalizeArabicText(v.city);
      final addrNorm = normalizeArabicText(v.address);
      return nameNorm.contains(normalized) ||
          cityNorm.contains(normalized) ||
          addrNorm.contains(normalized);
    }).toList();

    setState(() {
      _venueResults = matches;
    });
  }

  Future<void> _fetchRemotePlaces(String query) async {
    _cancelToken = CancelToken();

    try {
      final data = await widget.onSearchPlaces!(
        query,
        lat: widget.biasLatitude,
        lng: widget.biasLongitude,
        cancelToken: _cancelToken,
      );

      final features = data['features'] as List? ?? [];
      final results = <MapSearchResultItem>[];

      for (final f in features) {
        if (f is! Map<String, dynamic>) continue;
        final geom = f['geometry'] as Map<String, dynamic>?;
        final props = f['properties'] as Map<String, dynamic>?;
        if (geom == null || props == null) continue;

        final coords = geom['coordinates'] as List?;
        if (coords == null || coords.length < 2) continue;

        final lng = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();

        final name =
            (props['name'] as String?) ?? (props['street'] as String?) ?? query;
        final city =
            (props['city'] as String?) ?? (props['state'] as String?) ?? '';
        final country = (props['country'] as String?) ?? '';

        final subtitleParts = [
          if (city.isNotEmpty) city,
          if (country.isNotEmpty) country,
        ];

        results.add(
          MapSearchResultItem(
            title: name,
            subtitle: subtitleParts.join(', '),
            latitude: lat,
            longitude: lng,
            type: 'place',
          ),
        );
      }

      if (mounted) {
        setState(() {
          _placeResults = results;
          _isLoadingPlaces = false;
        });
      }
    } catch (e) {
      if (mounted && !DioExceptionType.cancel.name.contains(e.toString())) {
        setState(() {
          _isLoadingPlaces = false;
        });
      }
    }
  }

  void _selectVenue(VenueModel venue) {
    _collapseSearch();
    widget.onVenueSelected?.call(venue);
  }

  void _selectPlace(MapSearchResultItem place) {
    _collapseSearch();
    widget.onPlaceSelected?.call(place);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final placeholderText =
        widget.placeholder ??
        (l10n?.searchVenuesOrPlaces ?? 'Search venues, places or addresses...');

    return Padding(
      padding: widget.margin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Search Bar (Resting Pill or Active Header)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 48,
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(_isExpanded ? 16 : 24),
              border: Border.all(
                color: _isExpanded ? AppColors.primary : borderColor,
                width: _isExpanded ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                if (_isExpanded)
                  AppBackButton(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    onPressed: _collapseSearch,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Icon(
                      Icons.search_rounded,
                      size: 22,
                      color: AppColors.primary,
                    ),
                  ),

                Expanded(
                  child: _isExpanded
                      ? TextField(
                          controller: _searchCtrl,
                          focusNode: _focusNode,
                          onChanged: _onQueryChanged,
                          style: TextStyle(
                            fontSize: 14,
                            color: textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: placeholderText,
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: textSecondary,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        )
                      : InkWell(
                          onTap: _expandSearch,
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            alignment: Alignment.centerLeft,
                            height: double.infinity,
                            child: Text(
                              placeholderText,
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                ),

                if (_isExpanded && _searchCtrl.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    color: textSecondary,
                    onPressed: () {
                      _searchCtrl.clear();
                      _onQueryChanged('');
                    },
                  ),

                if (!_isExpanded)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.accentVenue.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: AppColors.accentVenue,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 2. Results Dropdown Card (Shown when expanded)
          if (_isExpanded)
            Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 340),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isLoadingPlaces)
                      LinearProgressIndicator(
                        minHeight: 2.5,
                        backgroundColor: Colors.transparent,
                        color: AppColors.primary,
                      ),

                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        children: [
                          // Section: My Venues
                          if (_venueResults.isNotEmpty) ...[
                            _buildSectionHeader(
                              '${l10n?.myVenuesSection ?? 'MY VENUES'} (${_venueResults.length})',
                              Icons.business_rounded,
                              AppColors.accentVenue,
                              textSecondary,
                            ),
                            ..._venueResults.map(
                              (v) => _buildVenueTile(
                                v,
                                isDark,
                                textPrimary,
                                textSecondary,
                              ),
                            ),
                          ],

                          // Section: Places & Addresses
                          if (_placeResults.isNotEmpty) ...[
                            _buildSectionHeader(
                              l10n?.placesAndAddressesSection ??
                                  'PLACES & ADDRESSES',
                              Icons.place_rounded,
                              AppColors.primary,
                              textSecondary,
                            ),
                            ..._placeResults.map(
                              (p) => _buildPlaceTile(
                                p,
                                isDark,
                                textPrimary,
                                textSecondary,
                              ),
                            ),
                          ],

                          // Empty State
                          if (_venueResults.isEmpty &&
                              _placeResults.isEmpty &&
                              !_isLoadingPlaces)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 24,
                                horizontal: 16,
                              ),
                              child: Center(
                                child: Text(
                                  _searchCtrl.text.isEmpty
                                      ? (l10n?.startTypingToSearch ??
                                            'Start typing to search venues or places')
                                      : (l10n?.noMatchingPlacesFound ??
                                            'No matching venues or places found'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    IconData icon,
    Color iconColor,
    Color textColor,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVenueTile(
    VenueModel venue,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final hasLoc = venue.hasLocation;

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: (hasLoc ? AppColors.accentVenue : Colors.grey).withValues(
            alpha: 0.15,
          ),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.apartment_rounded,
          size: 16,
          color: hasLoc ? AppColors.accentVenue : Colors.grey,
        ),
      ),
      title: Text(
        venue.name,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      subtitle: Text(
        [
          if (venue.city.isNotEmpty) venue.city,
          if (venue.address.isNotEmpty) venue.address,
          if (!hasLoc) '(No location pin)',
        ].join(' - '),
        style: TextStyle(
          fontSize: 11.5,
          color: hasLoc ? textSecondary : Colors.amber.shade700,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: venue.capacity != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${venue.capacity} cap',
                style: TextStyle(fontSize: 10, color: textSecondary),
              ),
            )
          : null,
      onTap: () => _selectVenue(venue),
    );
  }

  Widget _buildPlaceTile(
    MapSearchResultItem place,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.location_on_rounded,
          size: 16,
          color: AppColors.primary,
        ),
      ),
      title: Text(
        place.title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      subtitle: Text(
        place.subtitle,
        style: TextStyle(fontSize: 11.5, color: textSecondary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => _selectPlace(place),
    );
  }
}
