import { test, expect } from '@playwright/test';

// Spec "Bundled fonts" › Offline font: with font CDNs blocked, text still renders in Lora and Inter.
test('Offline font: Lora and Inter come from the app, nothing from font CDNs', async ({ page }) => {
  const cdn: string[] = [];
  const loaded = new Set<string>();
  await page.route(/fonts\.(googleapis|gstatic)\.com/, (route) => {
    cdn.push(route.request().url());
    return route.abort();
  });
  page.on('response', (r) => {
    const m = r.url().match(/assets\/fonts\/(Lora|Inter)-\w+\.ttf$/);
    if (m && r.ok()) loaded.add(m[1]);
  });

  await page.goto('/');
  await page.getByRole('heading', { name: 'TimeCapsule' }).waitFor();

  expect(cdn).toEqual([]);
  expect([...loaded].sort()).toEqual(['Inter', 'Lora']);
});
