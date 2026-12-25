# Changelog

## v2.2 (Level 7 Integrator)
### Added
- Partner client (lib/partner.dart): timeout, retries with backoff, 429 waits, Idempotency-Key, ETag cache
- POST /hooks/partner: signed webhooks, each event once
- GET /ready: store + settings check
- openapi.json, Dockerfile, render.yaml
### Settings
- PARTNER_URL, PARTNER_TOKEN, WEBHOOK_SECRET from the environment

## v2.1 (Level 6 Team Player)
- GET /api/range (PR 1) and GET /api/version (pair session), 4 team tests, CI on every push.

## v2.0 (Level 5 Builder)
- 6 customer features (export, search, stats, batch, answer, docs), each accepted.

## v1.1 (Level 4 Problem Solver)
- 8 bugs from user reports fixed, each proven by its report.

## v1.0
- The Level 3 mini app.
