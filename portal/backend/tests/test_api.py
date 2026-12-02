"""The skeleton's guarantees: login is required by default, and new accounts get the least access.

The full permission table, every endpoint for every viewer, is Emmanuel's to write.
"""

import pytest
from django.contrib.auth import get_user_model
from django.test import Client

from accounts.models import User

pytestmark = pytest.mark.django_db


def test_the_api_refuses_an_anonymous_caller(client: Client) -> None:
    assert client.get("/api/me").status_code == 401


def test_the_api_answers_a_signed_in_user(client: Client) -> None:
    user = User.objects.create_user(username="pat", password=None)
    client.force_login(user)

    response = client.get("/api/me")

    assert response.status_code == 200
    assert response.json() == {"username": "pat", "role": "patient"}


def test_a_new_account_is_a_patient() -> None:
    user = User.objects.create_user(username="new", password=None)
    assert user.role == User.Role.PATIENT


def test_the_custom_user_model_is_in_use() -> None:
    assert get_user_model() is User


@pytest.mark.parametrize("path", ["/api/docs", "/api/openapi.json"])
def test_api_docs_are_off_outside_development(client: Client, path: str) -> None:
    assert client.get(path).status_code == 404
