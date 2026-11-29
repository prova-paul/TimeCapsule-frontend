import { defineConfig } from '@playwright/test';

// Locally: serve the release build through Cloudflare's own emulator so `_headers` applies.
// In CI against staging: set E2E_BASE_URL and no local server starts.
const baseURL = process.env.E2E_BASE_URL ?? 'http://localhost:8788';

export default defineConfig({
  testDir: './tests',
  use: { baseURL, browserName: 'chromium' },
  webServer: process.env.E2E_BASE_URL
    ? undefined
    : {
        command: 'npx wrangler pages dev ../build/web --port 8788',
        url: baseURL,
        reuseExistingServer: true,
      },
});
