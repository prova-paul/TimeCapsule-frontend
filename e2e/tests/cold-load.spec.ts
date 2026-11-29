import { test, expect } from '@playwright/test';

// NFR-03 / D-13: every screen interactive within 3 s on 20 Mbps, first cold visit included.
const TWENTY_MBPS_BYTES_PER_SECOND = (20 * 1000 * 1000) / 8;

test('Cold load at 20 Mbps is interactive within 3 s', async ({ page }) => {
  const cdp = await page.context().newCDPSession(page);
  await cdp.send('Network.enable');
  await cdp.send('Network.setCacheDisabled', { cacheDisabled: true });
  await cdp.send('Network.emulateNetworkConditions', {
    offline: false,
    latency: 0,
    downloadThroughput: TWENTY_MBPS_BYTES_PER_SECOND,
    uploadThroughput: TWENTY_MBPS_BYTES_PER_SECOND,
  });

  const started = Date.now();
  await page.goto('/');
  await page.getByRole('heading', { name: 'TimeCapsule' }).waitFor();
  const elapsed = Date.now() - started;

  expect(elapsed).toBeLessThan(3000);
});
