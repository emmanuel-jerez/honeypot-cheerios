"""The portal's API (ADR 0003).

Login is required for the whole API by default. An endpoint that should be
public must say so with auth=None, which the permission table test will list.
"""

from django.conf import settings
from ninja import NinjaAPI
from ninja.security import django_auth

from accounts.api import router as accounts_router

# The interactive docs and the OpenAPI description are a map of the API, so
# they exist only in development. Whether a deployed portal shows them is still open.
api = NinjaAPI(
    title="Honeypot Cheerios patient portal",
    auth=django_auth,
    docs_url="/docs" if settings.DEBUG else None,
    openapi_url="/openapi.json" if settings.DEBUG else None,
)

api.add_router("/", accounts_router)
