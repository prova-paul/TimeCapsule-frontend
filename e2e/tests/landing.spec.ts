import { test, expect } from '@playwright/test';

test('Landing heading is reachable by role and name', async ({ page }) => {
  await page.goto('/');

  await expect(page.getByRole('heading', { name: 'TimeCapsule' })).toBeVisible();
});
