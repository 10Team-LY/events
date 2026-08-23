from django.db import connection
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import AuthenticationFailed


class TenantJWTAuthentication(JWTAuthentication):
    """
    Every Postgres schema (including 'public') has its own, completely
    separate accounts_user table. A User with pk=7 in the "acme" schema
    and a User with pk=7 in the "beta" schema are two unrelated people
    who just happen to share a primary key. A plain JWT only carries a
    user id, so without this check a token minted on one tenant's domain
    could authenticate as a DIFFERENT, unrelated person if it were ever
    replayed against another tenant's domain.

    We embed the schema_name the token was issued for (see
    accounts.serializers.CustomTokenObtainPairSerializer.get_token) and
    reject the token if it doesn't match the schema TenantMainMiddleware
    already resolved for the CURRENT request (available as
    connection.schema_name, since MIDDLEWARE runs before authentication).
    """

    def get_validated_token(self, raw_token):
        validated_token = super().get_validated_token(raw_token)
        token_schema = validated_token.get('schema_name')
        current_schema = getattr(connection, 'schema_name', None)

        if token_schema != current_schema:
            raise AuthenticationFailed(
                'This token was not issued for this tenant.',
                code='tenant_mismatch',
            )
        return validated_token