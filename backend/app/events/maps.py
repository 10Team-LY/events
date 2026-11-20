"""
Maps and Venue Location Utility Module for GuestFlow.

Provides safe, cost-free URL generation for guest directions (Google Maps, Apple Maps, Waze)
and SSRF-hardened resolution of Google Maps links without calling paid Google APIs.
"""
import ipaddress
import re
import socket
import urllib.parse
import urllib.request
from typing import Dict, Optional, Tuple


ALLOWLISTED_HOSTS = {
    'google.com',
    'www.google.com',
    'maps.google.com',
    'maps.app.goo.gl',
    'goo.gl',
}


def build_directions_urls(
    latitude: Optional[float],
    longitude: Optional[float],
    place_id: Optional[str] = None,
) -> Dict[str, Optional[str]]:
    """
    Computes directions and search URLs for Google Maps, Apple Maps, and Waze.
    Does not call any external APIs.
    """
    if latitude is None or longitude is None:
        return {
            'directions_url_google': None,
            'directions_url_apple': None,
            'directions_url_waze': None,
            'view_url_google': None,
        }

    lat_str = f"{float(latitude):.6f}".rstrip('0').rstrip('.')
    lng_str = f"{float(longitude):.6f}".rstrip('0').rstrip('.')

    google_dest = f"{lat_str},{lng_str}"
    google_dir = f"https://www.google.com/maps/dir/?api=1&destination={google_dest}"
    if place_id:
        google_dir += f"&destination_place_id={urllib.parse.quote(str(place_id))}"

    apple_dir = f"https://maps.apple.com/?daddr={lat_str},{lng_str}"
    waze_dir = f"https://waze.com/ul?ll={lat_str},{lng_str}&navigate=yes"
    google_view = f"https://www.google.com/maps/search/?api=1&query={lat_str},{lng_str}"

    return {
        'directions_url_google': google_dir,
        'directions_url_apple': apple_dir,
        'directions_url_waze': waze_dir,
        'view_url_google': google_view,
    }


def _is_safe_ip(ip_str: str) -> bool:
    """Checks whether an IP address is public and safe to connect to (SSRF prevention)."""
    try:
        ip = ipaddress.ip_address(ip_str)
        return not (
            ip.is_private
            or ip.is_loopback
            or ip.is_link_local
            or ip.is_multicast
            or ip.is_reserved
            or ip.is_unspecified
        )
    except ValueError:
        return False


def _is_host_allowlisted(host: str) -> bool:
    """Checks whether the hostname is an approved Google Maps domain."""
    host = host.lower().split(':')[0]
    for allowed in ALLOWLISTED_HOSTS:
        if host == allowed or host.endswith('.' + allowed):
            return True
    return False


def extract_coordinates_from_url(url: str) -> Tuple[Optional[float], Optional[float], Optional[str], Optional[str]]:
    """
    Attempts to extract latitude, longitude, place_id, and place name from a Google Maps URL string.
    Patterns supported:
      - @lat,lng
      - !3dlat!4dlng
      - q=lat,lng or query=lat,lng
      - ll=lat,lng
      - daddr=lat,lng
    """
    unquoted = urllib.parse.unquote(url)

    # 1. Pattern: @lat,lng
    match_at = re.search(r'@(-?\d+\.\d+),(-?\d+\.\d+)', unquoted)
    if match_at:
        lat, lng = float(match_at.group(1)), float(match_at.group(2))
        return lat, lng, _extract_place_id(unquoted), _extract_name_from_url(unquoted)

    # 2. Pattern: !3dLAT!4dLNG
    match_data = re.search(r'!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)', unquoted)
    if match_data:
        lat, lng = float(match_data.group(1)), float(match_data.group(2))
        return lat, lng, _extract_place_id(unquoted), _extract_name_from_url(unquoted)

    # 3. Query params: q=lat,lng, ll=lat,lng, daddr=lat,lng, query=lat,lng
    parsed = urllib.parse.urlparse(unquoted)
    params = urllib.parse.parse_qs(parsed.query)

    for param_name in ('q', 'query', 'll', 'daddr'):
        if param_name in params and params[param_name]:
            val = params[param_name][0]
            coord_match = re.search(r'^(-?\d+\.\d+),(-?\d+\.\d+)$', val.strip())
            if coord_match:
                lat, lng = float(coord_match.group(1)), float(coord_match.group(2))
                return lat, lng, _extract_place_id(unquoted), _extract_name_from_url(unquoted)

    return None, None, None, None


def _extract_place_id(url: str) -> Optional[str]:
    parsed = urllib.parse.urlparse(url)
    params = urllib.parse.parse_qs(parsed.query)
    if 'place_id' in params and params['place_id']:
        return params['place_id'][0]
    if 'destination_place_id' in params and params['destination_place_id']:
        return params['destination_place_id'][0]
    match = re.search(r'!1s([a-zA-Z0-9_\-]+)', url)
    if match:
        return match.group(1)
    return None


def _extract_name_from_url(url: str) -> Optional[str]:
    # Extract name from /place/Name+Here/ or similar
    match = re.search(r'/place/([^/@?]+)', url)
    if match:
        name = match.group(1).replace('+', ' ').strip()
        if name:
            return name
    return None


class SSRFSecurityException(Exception):
    pass


class UnresolvableMapLinkException(Exception):
    pass


def resolve_and_expand_map_link(raw_url: str) -> Dict[str, Optional[any]]:
    """
    Validates, follows redirects (with strict SSRF guards), and extracts coordinates
    from Google Maps short or long links.
    """
    if not raw_url or not isinstance(raw_url, str):
        raise UnresolvableMapLinkException("A valid Google Maps link is required.")

    raw_url = raw_url.strip()
    parsed = urllib.parse.urlparse(raw_url)

    if parsed.scheme != 'https':
        raise SSRFSecurityException("Only secure HTTPS links are allowed.")

    if not _is_host_allowlisted(parsed.netloc):
        raise SSRFSecurityException(
            "Link domain is not an approved Google Maps domain. "
            "Please paste a link from google.com/maps, maps.app.goo.gl, or goo.gl."
        )

    # Check if coordinates are immediately present in the URL
    lat, lng, place_id, name = extract_coordinates_from_url(raw_url)
    if lat is not None and lng is not None:
        return {
            'latitude': lat,
            'longitude': lng,
            'place_id': place_id,
            'name': name,
        }

    # If short link or coordinates not yet visible, follow redirects safely
    current_url = raw_url
    max_redirects = 3

    for _ in range(max_redirects):
        curr_parsed = urllib.parse.urlparse(current_url)
        host = curr_parsed.netloc.split(':')[0]

        if curr_parsed.scheme != 'https':
            raise SSRFSecurityException("Redirect attempted to non-HTTPS destination.")

        if not _is_host_allowlisted(host):
            raise SSRFSecurityException(f"Redirect destination '{host}' is not an approved Google Maps domain.")

        # DNS resolution and SSRF IP check
        try:
            addr_info = socket.getaddrinfo(host, 443, family=socket.AF_UNSPEC, type=socket.SOCK_STREAM)
            for _, _, _, _, sockaddr in addr_info:
                ip = sockaddr[0]
                if not _is_safe_ip(ip):
                    raise SSRFSecurityException("Security violation: Redirect to private/loopback network detected.")
        except socket.gaierror:
            raise UnresolvableMapLinkException("Unable to resolve link host.")

        # Request header with redirect disabled
        req = urllib.request.Request(
            current_url,
            headers={
                'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            },
        )

        class NoRedirectHandler(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, req, fp, code, msg, headers, newurl):
                return None  # Prevent automatic redirect

        opener = urllib.request.build_opener(NoRedirectHandler)

        try:
            with opener.open(req, timeout=3.0) as resp:
                # If we received a 200 OK directly, check response URL or read first 2KB for meta-refresh / canonical
                content = resp.read(2048).decode('utf-8', errors='ignore')
                lat, lng, place_id, name = extract_coordinates_from_url(content)
                if lat is not None and lng is not None:
                    return {
                        'latitude': lat,
                        'longitude': lng,
                        'place_id': place_id,
                        'name': name,
                    }
                break
        except urllib.error.HTTPError as e:
            if e.code in (301, 302, 303, 307, 308):
                location = e.headers.get('Location')
                if not location:
                    break
                current_url = urllib.parse.urljoin(current_url, location)
                # Check coordinates in the new URL
                lat, lng, place_id, name = extract_coordinates_from_url(current_url)
                if lat is not None and lng is not None:
                    return {
                        'latitude': lat,
                        'longitude': lng,
                        'place_id': place_id,
                        'name': name,
                    }
            else:
                break
        except (socket.timeout, urllib.error.URLError):
            raise UnresolvableMapLinkException("Request timed out or failed while reading map link.")

    raise UnresolvableMapLinkException("Couldn't read this link. Drop the pin on the map instead.")

