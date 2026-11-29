# Frontend progress

| Ticket | Status | Tests | Notes |
|---|---|---|---|
| #1 Walking skeleton | Built, staging not set up | 4 passing: Landing widget test; Playwright heading by role, cold load < 3 s, HSTS + CSP (app, API, R2 only) | CSP hosts are placeholders filled by `scripts/fill-headers.sh`; notifier style chosen (O-4) |
| #3 Error reporting | Built | 2 added: Scrubbing test on `scrubbedReport`; long stacks cut | Uncaught errors POST type + stack to the API's `/client-errors`; `API_BASE_URL` now read in `main.dart`. `AppError.unknown` reporting is wired when `AppError` lands in #6 |
| #4 Design system | Built | 16 added: contrast (21 pairings), raw-colour scan, theme basics, breakpoints; badge semantics, HTML title literal, 200 % text, countdown text, counter, confirm dialog, 48 px targets; 4 goldens (badge, card, buttons and inputs in default/hover/focus/disabled/error); Playwright now at 360/768/1280/1920 + offline-font test | Tokens in `core/theme/app_theme.dart`, `breakpoints.dart`, shared widgets in `core/widgets/`. Lora + Inter Latin subsets bundled (257 KB, OFL, from Google Fonts). Cold load ~2.0 s at every width. Playwright runs one worker so timing is fair. Focus ring is a 2 px border (no 2 px offset) |
| #6 Sign up, verify, log in, log out | Built; staging smoke test pending | 14 added: AppError mapping by code (incl. auth 429 ≠ AI 429, offline, unknown reported), dio refresh-once/retry, refresh fails ends session, auth routes not retried, cookies sent; widget flows: weak password, sign up with browser zone, verify link, 3 login errors, login → Profile settings → log out, refresh fails → Log in, refresh restores session; Playwright: verify link opens Verify, private page → Log in | Riverpod (class Notifiers), go_router with session guard, path URLs, `AppError` + texts in `core/errors`, session (token in memory, single-flight refresh) in `core/api`, IANA zone from the browser. Signed-in home is Profile settings until #14 |
| #7 Password reset | Built | 3 added: forgot sends without revealing, reset sets password, expired link text + Forgot password link | Forgot and Reset screens, "Forgot password?" on Log in |
| #8 Profile settings and Home Time Zone | Built | 6 added: email not editable, reminders off + rename saved, searchable zone picker, weak/same password texts + success, travelling-user prompt and accept, no prompt when zones match | Profile settings form, password change (re-signs this device), app-wide mismatch banner. Avatar is #13 |
| #9 Draft: title, Category, Message and delete | Built | 7 added: counter at 64/80, create with Category, Other shows Custom Label, server limit on the title field, offline banner keeps text + Retry, delete only after confirm, not-yours shows "Capsule not found" | Editor at `/capsules/new` and `/capsules/:id/edit`; "New capsule" on Profile settings until the Timeline (#14) |
| #10 Draft Recipient | Built | 5 added: no Recipient sends nothing, add later, half-filled keeps the Draft with an inline email error, own-email text, Myself then clear | Recipient chips (Not yet / Myself / Someone else) in the editor |
| #11 Draft cover image | Built | 5 added: placeholder then 16:9 cover after upload, wrong type and > 10 MB refused before upload, server reason shown | Browser file chooser via `package:web` (no new dependency), upload with progress, cover shown from the pre-signed URL |

## Pending
- Reduced motion: no animated transition exists yet; the first animated screen (#14/#16) must read `MediaQuery.disableAnimations` and skip motion.
- Known by design (D-26, English only): glyphs outside the bundled Latin fonts (Bangla, emoji, CJK) would need Flutter's fallback from `fonts.gstatic.com`, which the CSP blocks.
- #1: run the staging deploy once the human steps below are done.

## Blockers
- Staging needs a Cloudflare Pages project, the app domain, and GitHub `staging` environment: secrets `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`; variables `CLOUDFLARE_PAGES_PROJECT`, `STAGING_URL`, `API_BASE_URL`, `API_ORIGIN`, `R2_ORIGIN` (human steps).
