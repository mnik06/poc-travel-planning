# Middleware

Server middleware would live in `server/middleware/`. **There is none in the PoC** — no auth, no login, no role guards. Don't add one without a plan that asks for it.

## Why There Is None

- No user accounts: the traveller is identified by the trip they created, and a trip is reached by its random UUID (the link in the WhatsApp message)
- Access checks are per-endpoint and data-shaped, not identity-shaped: load the trip by `tripId`, 404 if missing, and verify that every child id (day, item) belongs to that trip. That lives in the controller, not in middleware
- No inbound webhooks: Twilio is used for outbound messages only

## If Middleware Is Ever Added

- Filename ordering matters — Nitro runs them in lexicographic order, so prefix with `01.`, `02.` for explicit sequencing
- Never put request-shape validation in middleware — that belongs in the route handler via `readValidatedBody` / `getValidatedQuery` / `getValidatedRouterParams`
- Middleware runs on every request — keep it fast, no DB queries unless unavoidable, and cache anything it resolves on `event.context`
- Scope it by path (`if (!event.path.startsWith('/api/...')) return`) so `/api/health` stays untouched
- An inbound webhook (e.g. a future Twilio status callback) authenticates by verifying the provider's signature inside the handler, via that provider's service — not via middleware
