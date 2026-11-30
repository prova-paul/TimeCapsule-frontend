import { test, expect } from '@playwright/test';

// Emailed links open their own screen (path URLs; Cloudflare Pages serves index.html for app routes).
test('A verify link opens the Verify screen', async ({ page }) => {
  await page.goto('/verify?token=abc');
  await expect(page.getByRole('heading', { name: 'Verify your email' })).toBeVisible();
});

test('A private page sends a signed-out visitor to Log in', async ({ page }) => {
  await page.goto('/settings');
  await expect(page.getByRole('heading', { name: 'Welcome back' })).toBeVisible();
});
