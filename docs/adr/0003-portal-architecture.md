# 0003. Patient portal: Django Ninja API with a static SvelteKit front end

- Status: Accepted 2026-12-01. Decided by Emmanuel, who owns the portal
- Date: 2026-12-01

## Context

The lab needs a mock clinic portal to log, scan, attack, and fix. It holds only synthetic patients, runs on one shared host with 16 GB of RAM, and stays inside the lab. Later projects add Wazuh events (project 2), attacks (project 3), Entra ID login (project 4), and an ASVS review (project 6).

## Options considered

**Front end**

- **Static SvelteKit on the same origin as Django.** Chosen. A modern interface with no Node server to run, patch, or defend.
- **SvelteKit with adapter-node.** SvelteKit's docs call a separate deployment with `adapter-node` or a serverless adapter the "most recommended way" for a backend in another language. It lost because a second server would handle session cookies and patient-like data, and Django would see Node, not the user, as the source of server-rendered requests unless we added a `server` file.
- **SvelteKit with a serverless adapter.** Rejected: it would leave the lab.
- **Django templates, with or without HTMX.** Simplest, with no npm packages or few. It lost because the portal would not have a separate browser app and API to build and attack.

**Django version**

- **6.1.** Chosen. The current release, with security fixes until December 2027, well past this project.
- **5.2 LTS.** Supported longer, to April 2028, but its mainstream support ended in December 2025.

**Python, Svelte, and SvelteKit versions**

- **Latest stable when the portal starts.** Chosen. Python 3.15 is supported until October 2031, so support ending won't force a Python upgrade during the project.
- **One release back on Python (3.14).** The fallback. Every Python tool in the plan lists it, while some scanners don't list 3.15 yet.

**API framework**

- **Django Ninja 1.8 with Pydantic 2.** Chosen. Request data has real types, the OpenAPI description is built in, and it lists Django 6.1 and Python 3.15.
- **Django REST Framework (DRF).** Longest track record, with a built-in hook for per-record permissions. It lost because its type stubs give validated data the type `Any`, so type checking stops at the API boundary, and its OpenAPI add-on (drf-spectacular) lists only up to Django 6.0 and Python 3.14. pytest-django has the same gap, but it can be replaced by Django's own test runner.
- **django-modern-rest.** Stricter typing, but still alpha.

**Type checker**

- **mypy strict with django-stubs.** Chosen as the required check. django-stubs calls its mypy support full and its support for the others basic.
- **ty 1.0.** Released on 2026-12-01. It doesn't yet check query field names or recognize reverse relations, and needs a different stub package.
- **Pyrefly.** Covers a subset of Django's ORM. Optional in an editor.

**TypeScript client**

- **Hey API.** Chosen. Generates the client and Zod Mini schemas from OpenAPI. Full Zod would add more weight to every page. It is pre-1.0, so it is pinned.
- **openapi-typescript.** In maintenance mode, and accepts only TypeScript 5.
- **Hand-written types.** Drift from the API without anyone noticing.

**Business outcomes**

- **Dataclass unions with `match` and `assert_never`.** Chosen. Plain Python, checked by mypy.
- **An Effect-style library.** koka, pyfect, effectpy, and pyeffect each have one to three releases, so they are too young. `returns` is beta and adds concepts the portal doesn't need. The Svelte app is too small to need Effect.

**Login**

- **Django sessions with CSRF protection.** Chosen. Sessions can be revoked at once and no token sits in browser storage.
- **JWTs.** Generally can't be revoked before they expire, and the portal gains nothing from them on one origin.

## Decision

- **Versions:** the latest stable Python, Svelte, and SvelteKit. On 2026-12-01 that is Python 3.15.2, Svelte 5.59.2, and SvelteKit 3.4.1 with adapter-static 4.0.1. Never alphas or betas of these. Lockfiles pin exact versions, and upgrades come as their own pull requests after checking advisories.
- **Layout:** Django, Django Ninja, and Postgres in `portal/backend`, managed with uv. SvelteKit in TypeScript in `portal/frontend`, managed with pnpm.
- **Front end:** SvelteKit builds to static files with `adapter-static` and a fallback page. No SvelteKit `server` files.
- **One origin:** a reverse proxy serves the static files at `/` and sends `/api` to Django. Everything Django serves, including login and later the Entra ID callbacks, lives under `/api`. In development, Vite's proxy does the same. No CORS.
- **Authority:** Django makes every permission decision. Hiding something in the browser protects nothing, because anyone can call the API directly.
- **Deny by default:** Ninja leaves endpoints open unless told otherwise, so login is required for the whole API. A permission table test covers every URL Django serves, including those outside Ninja such as login, logout, allauth, and admin, for every viewer: signed out, patient, another patient, clinician, and admin. A new endpoint without a row fails, because one endpoint or router can turn login off for itself, and a refusal must leave the data unchanged.
- **Per-record access:** patient records are fetched only through one function that filters by the current user. Tests prove one patient can't read another's record. Types don't catch this kind of bug.
- **CSRF:** Ninja exempts its endpoints from Django's CSRF middleware and checks only endpoints that authenticate by cookie. Login needs its own protection. A regular Django view outside Ninja gets it from Django's middleware. A test proves login without a token is refused; it must turn on CSRF checks in the test client, which skips them by default.
- **Types across the stack:** For JSON bodies, Pydantic models reject unknown fields and use strict mode, except on fields such as dates, UUIDs, and enums: Ninja hands Pydantic already-parsed data, so strict mode would refuse their JSON strings. Query, path, form, header, and cookie values arrive as text, and Ninja drops undeclared ones, so those use Pydantic's normal conversion with explicit limits. Ninja publishes OpenAPI, and Hey API turns it into the TypeScript client and Zod Mini schemas. The local checks ([ADR 0004](0004-local-checks.md)) fail if the generated code is out of date. mypy strict and django-stubs check Python; TypeScript with `@tsconfig/strictest`, svelte-check, ESLint, and Prettier check the front end.
- **Outcomes:** expected business results, such as "access denied", are dataclass unions handled with `match`. Exceptions are for everything else.
- **Users:** a custom user model from the first migration, because changing it later can't be done automatically. Roles are patient, clinician, and admin.
- **Login:** Django sessions now. In project 4, Django handles Entra ID login through django-allauth, so tokens never reach the browser.
- **Data:** Synthea with a fixed seed, stored as a small fixture.
- **Logs:** Django writes security events as JSON, one per line, for Wazuh, with no patient data in them.

Not decided here: the reverse proxy (Caddy or nginx), which network rules reach the portal, the portal's VM size, and whether the deployed portal shows its API documentation pages. Oscar owns the networks.

## Trade-offs

- The portal needs JavaScript to work, and first loads are slower than server-rendered pages.
- Ninja has a smaller ecosystem than DRF, and we write per-record permissions ourselves.
- The npm supply chain joins Python's, so the audits must cover both.
- Django's Content Security Policy setting covers only pages Django serves. The Svelte pages need their own policy, from the proxy or SvelteKit, and `manage.py check --deploy` won't check it.
- Django 6.1 supports Python 3.15 only from 6.1.3, so 6.1.3 is the lowest Django allowed. Django Ninja, Pydantic, django-allauth, psycopg, and mypy list 3.15. pytest-django, released django-stubs, Bandit, Semgrep, and pip-audit list only up to 3.14. The checks must prove each works on 3.15 code. A scanner that doesn't can run on 3.14 in its own environment; pytest-django can be replaced by Django's own test runner.
- "Latest" stops at Svelte and SvelteKit. SvelteKit 3.4.1 accepts TypeScript 6, not the newer TypeScript 7, so the portal uses TypeScript 6.
- There is no Node server to defend, so the project teaches nothing about that.

## Build order

One small pull request each: local checks, Django skeleton, clinic models and data, login and patient API, SvelteKit skeleton, portal pages, security events, then lab deployment once network isolation is proven.

## Revisit when

A tool the project needs can't run on Python 3.15, Ninja stops keeping up with Django, ty or Pyrefly gains full Django support, defending a Node server becomes a goal, pages need server rendering, or Django 6.2 LTS arrives (planned for April 2027).

## Sources

- SvelteKit: [separate backend](https://svelte.dev/docs/kit/project-types#Separate-backend), [single-page apps](https://svelte.dev/docs/kit/single-page-apps), [calling a separate backend](https://svelte.dev/docs/kit/faq#How-do-I-use-a-different-backend-API-server), [sessions and tokens](https://svelte.dev/docs/kit/auth)
- Versions: [Python releases](https://www.python.org/downloads/), [Python support dates](https://devguide.python.org/versions/), [Django 6.1 Python support](https://docs.djangoproject.com/en/6.1/releases/6.1/), package metadata on [PyPI](https://pypi.org/) and [npm](https://www.npmjs.com/package/@sveltejs/kit)
- Django: [supported versions](https://www.djangoproject.com/download/), [custom user models](https://docs.djangoproject.com/en/6.1/topics/auth/customizing/), [Content Security Policy](https://docs.djangoproject.com/en/6.1/ref/csp/)
- Django Ninja: [authentication](https://django-ninja.dev/guide/authentication/), [CSRF](https://django-ninja.dev/guide/csrf/)
- DRF: [serializer type stubs](https://github.com/typeddjango/djangorestframework-stubs/blob/master/rest_framework-stubs/serializers.pyi)
- Types: [Pydantic strict mode](https://pydantic.dev/docs/validation/latest/concepts/strict_mode/), [django-stubs](https://github.com/typeddjango/django-stubs), [ty's Django support](https://docs.astral.sh/ty/features/third-party/django/), [Pyrefly's Django support](https://pyrefly.org/en/docs/django/), [Hey API Zod plugin](https://heyapi.dev/openapi-ts/plugins/zod), [openapi-typescript](https://openapi-ts.dev/introduction)
- django-allauth: [Microsoft provider](https://docs.allauth.org/en/latest/socialaccount/providers/microsoft.html)
- [Synthea](https://github.com/synthetichealth/synthea)
