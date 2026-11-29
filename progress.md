# Frontend progress

| Ticket | Status | Tests | Notes |
|---|---|---|---|
| #1 Walking skeleton | In progress (local) | 5 passing: Landing widget test; Playwright heading by role, cold load < 3 s, HSTS + CSP | Built under the old Supabase plan, not yet committed |

## Pending
- #1: change the CSP and its test from `*.supabase.co` to the API and R2 hosts; deploy to staging; pick the notifier style (O-4).

## Blockers
- Staging needs a Cloudflare Pages project, the app domain, and GitHub secrets/variables (human steps).
