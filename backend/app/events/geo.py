import json
import logging
import urllib.parse
import urllib.request
import urllib.error
from django.conf import settings
from django.core.cache import cache

logger = logging.getLogger(__name__)

# Default base URL pointing to public Photon instance. Can be overridden in settings for self-hosted instances.
PHOTON_DEFAULT_BASE_URL = 'https://photon.komoot.io/api'
USER_AGENT = 'GuestFlow-Platform/1.0 (+https://guestflow.app)'


class GeoSearchProvider:
    """
    Service wrapper for geocoding queries against Photon (OSM-based geocoder).
    Enforces timeout, User-Agent, result normalization, and 24-hour caching.
    Guarantees no 500 error on upstream failure by returning degraded response.
    Uses standard library urllib for zero-dependency portability.
    """

    def __init__(self, base_url: str | None = None, timeout_seconds: float = 3.0):
        self.base_url = (
            base_url
            or getattr(settings, 'PHOTON_API_BASE_URL', None)
            or PHOTON_DEFAULT_BASE_URL
        ).rstrip('/')
        self.timeout_seconds = timeout_seconds

    def _fetch_upstream(self, query: str, lat: float | None, lng: float | None, limit: int) -> dict:
        """Executes the upstream HTTP request via standard library urllib."""
        params = {
            'q': query,
            'limit': limit,
        }
        if lat is not None and lng is not None:
            params['lat'] = lat
            params['lon'] = lng

        url = f"{self.base_url}?{urllib.parse.urlencode(params)}"
        req = urllib.request.Request(
            url,
            headers={
                'User-Agent': USER_AGENT,
                'Accept': 'application/json',
            },
        )
        with urllib.request.urlopen(req, timeout=self.timeout_seconds) as response:
            status_code = getattr(response, 'status', None) or response.getcode()
            if status_code != 200:
                raise urllib.error.HTTPError(url, status_code, "Upstream error", response.headers, None)
            return json.loads(response.read().decode('utf-8'))

    def search(
        self,
        query: str,
        lat: float | None = None,
        lng: float | None = None,
        limit: int = 5,
    ) -> dict:
        """
        Executes a geocoding query against the upstream provider.
        Returns a dictionary: {"results": [...], "degraded": bool}
        """
        query = (query or '').strip()
        if len(query) < 3:
            return {"results": [], "degraded": False}

        # Clamp limit to range 1..8
        clamped_limit = max(1, min(int(limit), 8))

        # Generate cache key: normalized query + rounded bias coordinates
        round_lat = f"{round(lat, 2):.2f}" if lat is not None else "none"
        round_lng = f"{round(lng, 2):.2f}" if lng is not None else "none"
        cache_key = f"geo_search:{query.lower()}:{round_lat}:{round_lng}:{clamped_limit}"

        cached_results = cache.get(cache_key)
        if cached_results is not None:
            return {"results": cached_results, "degraded": False}

        try:
            data = self._fetch_upstream(query, lat, lng, clamped_limit)
            features = data.get('features', [])
            normalized = []

            for feature in features:
                geometry = feature.get('geometry', {})
                coords = geometry.get('coordinates', [])
                if len(coords) < 2:
                    continue

                props = feature.get('properties', {})
                name = props.get('name') or props.get('street') or query
                city = props.get('city') or props.get('town') or props.get('district')
                state = props.get('state')
                country = props.get('country')

                # Assemble descriptive label
                label_parts = [name]
                if city and city != name:
                    label_parts.append(city)
                if state and state != city and state != name:
                    label_parts.append(state)
                if country:
                    label_parts.append(country)

                label = ", ".join(label_parts)
                place_type = props.get('type') or props.get('osm_value') or 'place'

                normalized.append({
                    'label': label,
                    'name': name,
                    'lat': float(coords[1]),
                    'lng': float(coords[0]),
                    'type': place_type,
                    'source': 'photon',
                })

            # Cache successful results for 24 hours (86400 seconds)
            cache.set(cache_key, normalized, timeout=86400)
            return {"results": normalized, "degraded": False}

        except Exception as exc:
            logger.warning(f"[GeoSearchProvider] Upstream request failed: {exc}")
            # Graceful degradation: never raise 500
            return {"results": [], "degraded": True}
