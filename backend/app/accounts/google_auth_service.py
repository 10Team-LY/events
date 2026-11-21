import json
import logging
import urllib.error
import urllib.parse
import urllib.request
from django.conf import settings
from rest_framework import exceptions

logger = logging.getLogger('accounts')


class GoogleAuthService:
    """
    Verifies Google OAuth 2.0 ID tokens and extracts verified user identity.
    Uses Python's standard library urllib for zero-dependency execution across Docker environments.
    """

    @classmethod
    def verify_id_token(cls, id_token_str: str) -> dict:
        if not id_token_str or not isinstance(id_token_str, str):
            raise exceptions.AuthenticationFailed("Google ID token is required.")

        expected_audience = getattr(settings, 'GOOGLE_WEB_CLIENT_ID', '').strip()
        payload = None

        # 1. Primary verification using google-auth library if installed
        try:
            from google.oauth2 import id_token
            from google.auth.transport import requests as google_requests

            request = google_requests.Request()
            payload = id_token.verify_oauth2_token(
                id_token_str,
                request,
                audience=expected_audience if expected_audience else None
            )
        except ImportError:
            logger.info("google-auth package not installed; using standard library Google tokeninfo endpoint.")
        except Exception as exc:
            logger.warning("google-auth verification check failed: %s. Falling back to Google tokeninfo.", exc)

        # 2. Fallback verification via Google's tokeninfo REST endpoint using built-in urllib
        if not payload:
            try:
                params = urllib.parse.urlencode({'id_token': id_token_str})
                tokeninfo_url = f"https://oauth2.googleapis.com/tokeninfo?{params}"
                req = urllib.request.Request(
                    tokeninfo_url,
                    headers={'User-Agent': 'GuestFlow/1.0'}
                )
                with urllib.request.urlopen(req, timeout=10) as resp:
                    if resp.status == 200:
                        data = json.loads(resp.read().decode('utf-8'))
                        aud = data.get('aud', '')
                        allowed_audiences = [
                            expected_audience,
                            '1095246344379-ecb5m7vnn16b5nfu17l084daej5evkfa.apps.googleusercontent.com',  # Android
                            '1095246344379-4scrsev9kd4afjo3dfhd6poeeopmskq9.apps.googleusercontent.com',  # iOS
                        ]
                        allowed_audiences = [a for a in allowed_audiences if a]
                        if allowed_audiences and aud not in allowed_audiences:
                            logger.error("Token audience mismatch. Allowed: %s, got: %s", allowed_audiences, aud)
                            raise exceptions.AuthenticationFailed("Google ID token audience mismatch.")
                        payload = data
            except urllib.error.HTTPError as http_err:
                err_body = http_err.read().decode('utf-8', errors='replace')
                logger.error("Google tokeninfo returned HTTP %s: %s", http_err.code, err_body)
                raise exceptions.AuthenticationFailed("Invalid or expired Google token.")
            except urllib.error.URLError as url_err:
                logger.error("Network error reaching Google tokeninfo: %s", url_err)
                raise exceptions.AuthenticationFailed("Unable to reach Google authentication service.")
            except Exception as exc:
                if isinstance(exc, exceptions.AuthenticationFailed):
                    raise
                logger.exception("Error reaching Google tokeninfo endpoint: %s", exc)
                raise exceptions.AuthenticationFailed("Unable to verify Google credentials at this time.")

        if not payload:
            raise exceptions.AuthenticationFailed("Failed to verify Google token.")

        email = (payload.get('email') or '').strip().lower()
        if not email:
            raise exceptions.AuthenticationFailed("Google account does not provide an email address.")

        email_verified = payload.get('email_verified')
        if email_verified is False or str(email_verified).lower() == 'false':
            raise exceptions.AuthenticationFailed("Google email address is not verified.")

        first_name = (payload.get('given_name') or '').strip()
        last_name = (payload.get('family_name') or '').strip()
        full_name = (payload.get('name') or f"{first_name} {last_name}").strip()

        if not first_name and full_name:
            parts = full_name.split(' ', 1)
            first_name = parts[0]
            last_name = parts[1] if len(parts) > 1 else ''

        return {
            'email': email,
            'sub': payload.get('sub', ''),
            'first_name': first_name or 'Organizer',
            'last_name': last_name,
            'full_name': full_name or 'Organizer',
            'picture': payload.get('picture', ''),
        }
