# 0003. Patient portal: Django API with a static SvelteKit front end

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

**Login**

- **Django sessions with CSRF protection.** Chosen. Sessions can be revoked at once and no token sits in browser storage.
- **JWTs.** Generally can't be revoked before they expire, and the portal gains nothing from them on one origin.

## Decision

- **Versions:** the latest stable Python, Svelte, and SvelteKit. On 2026-12-01 that is Python 3.15.2, Svelte 5.59.2, and SvelteKit 3.4.1 with adapter-static 4.0.1. Never alphas or betas. Lockfiles pin exact versions, and upgrades come as their own pull requests after checking advisories.
- **Layout:** Django, Django REST Framework (DRF), and Postgres in `portal/backend`, managed with uv. SvelteKit in TypeScript in `portal/frontend`, managed with pnpm.
- **Front end:** SvelteKit builds to static files with `adapter-static` and a fallback page. No SvelteKit `server` files.
- **One origin:** a reverse proxy serves the static files at `/` and sends `/api` to Django. In development, Vite's proxy does the same. No CORS.
- **Authority:** Django makes every permission decision. Hiding something in the browser protects nothing, because anyone can call the API directly.
- **Deny by default:** DRF allows everyone unless told otherwise, so the default permission is set to refuse. Tests prove one patient can't read another's record.
- **Users:** a custom user model from the first migration, because changing it later can't be done automatically. Roles are patient, clinician, and admin.
- **Login:** Django sessions now. In project 4, Django handles Entra ID login through django-allauth, so tokens never reach the browser.
- **Data:** Synthea with a fixed seed, stored as a small fixture.
- **Logs:** Django writes security events as JSON, one per line, for Wazuh, with no patient data in them.

Not decided here: the reverse proxy (Caddy or nginx), which network rules reach the portal, and the portal's VM size. Oscar owns the networks.

## Trade-offs

- The portal needs JavaScript to work, and first loads are slower than server-rendered pages.
- The npm supply chain joins Python's, so CI must scan both.
- Django's Content Security Policy setting covers only pages Django serves. The Svelte pages need their own policy, from the proxy or SvelteKit, and `manage.py check --deploy` won't check it.
- Django 6.1 supports Python 3.15 only from 6.1.3, so 6.1.3 is the lowest Django allowed. DRF, django-allauth, and psycopg list 3.15. pytest-django, Bandit, Semgrep, and pip-audit list only up to 3.14. CI must prove each works on 3.15 code, or run it on 3.14 in its own environment.
- "Latest" stops at Svelte and SvelteKit. SvelteKit 3.4.1 accepts TypeScript 6, not the newer TypeScript 7, so the portal uses TypeScript 6.
- There is no Node server to defend, so the project teaches nothing about that.

## Build order

One small pull request each: CI, Django skeleton, clinic models and data, login and patient API, SvelteKit skeleton, portal pages, security events, then lab deployment once network isolation is proven.

## Revisit when

A tool the project needs can't run on Python 3.15, defending a Node server becomes a goal, pages need server rendering, or Django 6.2 LTS arrives (planned for April 2027).

## Sources

- SvelteKit: [separate backend](https://svelte.dev/docs/kit/project-types#Separate-backend), [single-page apps](https://svelte.dev/docs/kit/single-page-apps), [calling a separate backend](https://svelte.dev/docs/kit/faq#How-do-I-use-a-different-backend-API-server), [sessions and tokens](https://svelte.dev/docs/kit/auth)
- Versions: [Python releases](https://www.python.org/downloads/), [Python support dates](https://devguide.python.org/versions/), [Django 6.1 Python support](https://docs.djangoproject.com/en/6.1/releases/6.1/), package metadata on [PyPI](https://pypi.org/) and [npm](https://www.npmjs.com/package/@sveltejs/kit)
- Django: [supported versions](https://www.djangoproject.com/download/), [custom user models](https://docs.djangoproject.com/en/6.1/topics/auth/customizing/), [Content Security Policy](https://docs.djangoproject.com/en/6.1/ref/csp/)
- DRF: [permissions](https://www.django-rest-framework.org/api-guide/permissions/), [session authentication](https://www.django-rest-framework.org/api-guide/authentication/#sessionauthentication)
- django-allauth: [Microsoft provider](https://docs.allauth.org/en/latest/socialaccount/providers/microsoft.html)
- [Synthea](https://github.com/synthetichealth/synthea)
