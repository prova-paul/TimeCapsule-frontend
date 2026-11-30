# Frontend (Flutter web)

> Requirements: `../docs/implementation-spec.md`. Vocabulary: `../GLOSSARY.md`. API contract: `../backend/openapi.json`.

## Architecture

- Light Clean Architecture (ADR-0011), per feature in `lib/features/<feature>/`:
  - `domain/`: entities, abstract `<Feature>Repository`, pure rule functions. Pure Dart only.
  - `data/`: `dio` repository implementing the contract; JSON mapping as plain functions.
  - `presentation/`: screens, widgets, Riverpod notifiers. Never calls the API.
  - `providers.dart`: wires contract → `dio` version; tests override it with a fake.
- Dependencies point to `domain/`. No use-case class unless logic spans 2+ repositories or screens. No get_it, freezed, dartz.
- `lib/core/`: theme, widgets, routing, errors, time, reporting, entities used by 2+ features. A feature imports only `core/`, never another feature. A layer file exists only when it holds real code.
- Errors: repositories turn API errors into one sealed `AppError`, mapped **by code only** (ADR-0010); screens show the texts in spec › Error mapping.
- Auth: access token in memory only; the refresh token is an `HttpOnly` cookie the app never reads (ADR-0007). On 401, refresh once, else go to Log in.
- Only the public API base URL reaches the build (`--dart-define=API_BASE_URL`). CSP in `web/_headers` allows only the app, API and file hosts (locally the API serves files, so both are `http://localhost:3000`); the hosts are `__API_ORIGIN__` / `__R2_ORIGIN__` placeholders filled after the build by `scripts/fill-headers.sh`.
- One Riverpod notifier style throughout (O-4): class-based `Notifier` / `AsyncNotifier`, hand-written providers, no code generation.

## Commands

```bash
flutter run -d chrome --web-port 8788 --dart-define=API_BASE_URL=http://localhost:3000   # local dev (ADR-0013)
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=<url>
API_ORIGIN=https://api.example.test R2_ORIGIN=https://r2.example.test scripts/fill-headers.sh
cd e2e && API_ORIGIN=https://api.example.test R2_ORIGIN=https://r2.example.test npm test   # Playwright on a local Pages emulator (nothing is uploaded)
# Production-like local build against the local API: build with API_BASE_URL=http://localhost:3000, then
# API_ORIGIN=http://localhost:3000 R2_ORIGIN=http://localhost:3000 scripts/fill-headers.sh && cd e2e && npx wrangler pages dev ../build/web --port 8788
```

## Testing: strict TDD, one ticket at a time

1. Work on **one ticket** at a time, in blocker order.
2. For each small behaviour in that ticket:
   1. **Write the test first**, at a seam agreed for this ticket.
   2. **Run it and confirm it fails**, for the expected reason.
   3. Write only enough code to make it pass, then run it again.
   4. If a test that should fail passes at once, prove it can fail (break the input once), then restore it.
3. Write **only the tests this ticket needs** (its acceptance scenarios). Never create test files for later tickets.
4. Fix every failure before the part counts as done. No separate testing phase; refactor at `/code-review`.
5. After each part, update `progress.md`: what was built, which tests were added, pass/fail, blockers.

Test types, used only when the ticket needs them: widget and controller tests with fake repositories (ADR-0004); Playwright on the web build for user-visible flows.
