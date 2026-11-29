import { test, expect } from '@playwright/test';

// Spec: "Security headers and CORS" — HSTS, and a CSP allowing only the app and
// Supabase domains, with no runtime font downloads.
const ALLOWED_SOURCE = /^('self'|'none'|'unsafe-inline'|'wasm-unsafe-eval'|data:|blob:|https:\/\/\*\.supabase\.co)$/;

test('Responses carry HSTS and a CSP limited to the app and Supabase', async ({ request }) => {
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
  for (const sources of Object.values(directives)) {
    for (const source of sources) expect(source).toMatch(ALLOWED_SOURCE);
  }
});
