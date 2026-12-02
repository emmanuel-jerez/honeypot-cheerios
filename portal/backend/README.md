# Portal backend

The patient portal's API: Django 6.1 and Django Ninja on Python 3.15, with Postgres 18 ([ADR 0003](../../docs/adr/0003-portal-architecture.md)). It holds synthetic data only.

## Run it locally

From the repository root, run `scripts/setup.sh` once. Then, in `portal/backend`:

```sh
cp .env.example .env            # then replace the placeholder values
docker compose up -d --wait db  # local Postgres on 127.0.0.1, ready to use
set -a; . ./.env; set +a        # load the settings into this shell
uv run python manage.py migrate
uv run python manage.py createsuperuser
uv run python manage.py runserver
```

The API's endpoints are under <http://127.0.0.1:8000/api/>, such as `/api/me`; the admin is at `/api/admin/`, and, with `DJANGO_DEBUG=true`, the interactive docs at `/api/docs`.

## What is set up so far

- **Login required everywhere:** the whole API needs a signed-in session unless an endpoint opts out with `auth=None`. `GET /api/me` shows the signed-in user.
- **Custom user model:** `accounts.User`, with one role each: patient, clinician, or admin. New accounts are patients.
- **Fails closed:** without `DJANGO_SECRET_KEY` the settings refuse to load; debug is off, no hosts are allowed, and cookies need HTTPS unless set otherwise.
- **Docs only in development:** `/api/docs` and `/api/openapi.json` exist only when `DJANGO_DEBUG=true`.

Login, logout, and the permission table for every endpoint and viewer come next.

## Checks

`scripts/check.sh` at the repository root checks that `uv.lock` matches `pyproject.toml`, then runs mypy (strict, with django-stubs), Bandit, Django's system checks, a missing-migration check, and the tests. The tests run against a throwaway Postgres in Docker that `scripts/with-test-db.sh` creates and deletes on each run.
