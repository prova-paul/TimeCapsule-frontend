import { test, expect } from '@playwright/test';

// Spec: "Security headers and CORS" — HSTS, and a CSP allowing only the app, API and
// R2 hosts, with no runtime font downloads. Hosts come from the same env the
// deploy uses to fill `_headers` (scripts/fill-headers.sh).
const API_ORIGIN = process.env.API_ORIGIN;
const R2_ORIGIN = process.env.R2_ORIGIN;
const KEYWORDS = ["'self'", "'none'", "'unsafe-inline'", "'wasm-unsafe-eval'", 'data:', 'blob:'];

test('Responses carry HSTS and a CSP limited to the app, API and R2', async ({ request }) => {
  expect(API_ORIGIN, 'set API_ORIGIN').toBeTruthy();
  expect(R2_ORIGIN, 'set R2_ORIGIN').toBeTruthy();

  const response = await request.get('/');
  const headers = response.headers();

  expect(headers['strict-transport-security']).toMatch(/max-age=[1-9]\d*/);

  const csp = headers['content-security-policy'] ?? '';
  const directives = Object.fromEntries(
    csp.split(';').map((d) => d.trim()).filter(Boolean).map((d) => {
      const [name, ...sources] = d.split(/\s+/);
      return [name, sources];
    }),
  );

  expect(directives['default-src']).toEqual(["'self'"]);
  expect(directives['font-src']).toEqual(["'self'"]);
  expect(directives['connect-src']).toEqual(["'self'", API_ORIGIN, R2_ORIGIN]);
  const allowed = [...KEYWORDS, API_ORIGIN, R2_ORIGIN];
  for (const sources of Object.values(directives)) {
    for (const source of sources) expect(allowed).toContain(source);
  }
});
