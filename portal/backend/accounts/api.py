from typing import cast

from django.http import HttpRequest
from ninja import Router, Schema

from accounts.models import User

router = Router(tags=["accounts"])


class MeOut(Schema):
    username: str
    role: User.Role


@router.get("/me", response=MeOut)
def me(request: HttpRequest) -> MeOut:
    """The signed-in user. The API-wide login requirement keeps anonymous callers out."""
    user = cast(User, request.user)
    return MeOut(username=user.username, role=User.Role(user.role))
