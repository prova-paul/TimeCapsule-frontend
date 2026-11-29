# Frontend progress

| Ticket | Status | Tests | Notes |
|---|---|---|---|
| #1 Walking skeleton | Built, staging not set up | 4 passing: Landing widget test; Playwright heading by role, cold load < 3 s, HSTS + CSP (app, API, R2 only) | CSP hosts are placeholders filled by `scripts/fill-headers.sh`; notifier style chosen (O-4) |
| #3 Error reporting | Built | 2 added: Scrubbing test on `scrubbedReport`; long stacks cut | Uncaught errors POST type + stack to the API's `/client-errors`; `API_BASE_URL` now read in `main.dart`. `AppError.unknown` reporting is wired when `AppError` lands in #6 |

## Pending
- Flutter's font fallback (glyphs Roboto lacks: Bangla, emoji, CJK) loads from `fonts.gstatic.com`, which the CSP blocks. Before the first screen shows user text: bundle Noto fallback fonts and set `fontFallbackBaseUrl` to our host.
- #1: run the staging deploy once the human steps below are done.

## Blockers
- Staging needs a Cloudflare Pages project, the app domain, and GitHub `staging` environment: secrets `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`; variables `CLOUDFLARE_PAGES_PROJECT`, `STAGING_URL`, `API_BASE_URL`, `API_ORIGIN`, `R2_ORIGIN` (human steps).
