const { test, expect } = require('@playwright/test');

test('compiled Flutter app reaches the onboarding screen', async ({ page }, testInfo) => {
  const pageErrors = [];
  const consoleErrors = [];
  const failedRequests = [];

  page.on('pageerror', (error) => pageErrors.push(error.stack || String(error)));
  page.on('console', (message) => {
    if (message.type() === 'error') consoleErrors.push(message.text());
  });
  page.on('requestfailed', (request) => {
    failedRequests.push(`${request.method()} ${request.url()}: ${request.failure()?.errorText || 'failed'}`);
  });

  try {
    await page.goto('/', { waitUntil: 'domcontentloaded' });

    // A Flutter bundle loading without a visible app is NOT a successful startup.
    await expect(page.locator('#splash'), 'native web splash must disappear').toHaveCount(0, { timeout: 30_000 });

    // Flutter Web paints on a canvas. Enable its accessibility DOM before
    // asking Playwright to locate the real first screen.
    const accessibility = page.getByRole('button', { name: 'Enable accessibility' });
    // Flutter's semantics activator is intentionally positioned off-screen.
    // Dispatch the activation event without requiring a visible pointer target.
    if (await accessibility.count()) await accessibility.dispatchEvent('click');

    // A fresh browser has no learning data, so the start-band onboarding comes first.
    await expect(page.getByRole('button', { name: '시작하기' }), 'onboarding must be reachable').toBeVisible({ timeout: 20_000 });
    expect(pageErrors, 'uncaught browser exceptions are not an acceptable startup').toEqual([]);
  } finally {
    await testInfo.attach('browser-diagnostics.txt', {
      body: Buffer.from([
        'PAGE ERRORS', ...pageErrors,
        '',
        'CONSOLE ERRORS', ...consoleErrors,
        '',
        'FAILED REQUESTS', ...failedRequests,
      ].join('\n')),
      contentType: 'text/plain',
    });
  }
});

// Keep this to one real route-switch smoke, rather than testing Flutter's
// built-in NavigationBar in isolation or adding a new UI testing framework.
test('onboarding leads to the tabs, which adapt without losing route state', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.stack || String(error)));

  await page.goto('/', { waitUntil: 'domcontentloaded' });
  await expect(page.locator('#splash')).toHaveCount(0, { timeout: 30_000 });
  const accessibility = page.getByRole('button', { name: 'Enable accessibility' });
  if (await accessibility.count()) await accessibility.dispatchEvent('click');

  // Keep the default start band and finish onboarding.
  await page.getByRole('button', { name: '시작하기' }).click();
  // NavigationDestination exposes the correct, tappable Flutter semantics
  // as role=tab. Clicking its child text span misses the semantics tap target.
  await expect(page.getByRole('tab', { name: '홈', selected: true })).toBeVisible({ timeout: 30_000 });
  await expect(page.getByRole('button', { name: '학습 시작' })).toBeVisible({ timeout: 20_000 });

  await page.getByRole('tab', { name: '단어북' }).click();
  await expect(page.getByRole('tab', { name: '단어북', selected: true })).toBeVisible({ timeout: 20_000 });

  await page.getByRole('tab', { name: '설정' }).click();
  await expect(page.getByRole('tab', { name: '설정', selected: true })).toBeVisible({ timeout: 20_000 });
  await expect(page.getByText('학습 기록 내보내기', { exact: true })).toBeVisible({ timeout: 20_000 });

  // Switch to expanded layout in the same session: the settings tab and current
  // AutoTabsRouter index must survive replacing the bottom bar with a rail.
  await page.setViewportSize({ width: 1280, height: 800 });
  await expect(page.getByText('학습 기록 내보내기', { exact: true })).toBeVisible({ timeout: 20_000 });
  // Flutter Web exposes NavigationRail destinations as accessible buttons
  // ("설정 탭 4개 중 4번째" in the Korean locale), whereas NavigationBar uses role=tab.
  const railSettings = page.getByRole('button', { name: '설정 탭 4개 중 4번째' });
  await expect(railSettings).toBeVisible({ timeout: 20_000 });
  const railBounds = await railSettings.boundingBox();
  expect(railBounds, 'expanded navigation destination must be rendered').not.toBeNull();
  expect(railBounds.x, 'expanded destinations belong in the left navigation rail').toBeLessThan(160);

  // A neighbouring semantics node overlaps the rail item's hit box in Flutter Web,
  // so deliver the click to the destination's own semantics element.
  await page.getByRole('button', { name: '단어북 탭 4개 중 2번째' }).dispatchEvent('click');
  await expect(page.getByRole('heading', { name: '단어북' })).toBeVisible({ timeout: 20_000 });

  // Returning to compact layout must keep the wordbook tab selected.
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(page.getByRole('tab', { name: '단어북', selected: true })).toBeVisible({ timeout: 20_000 });
  expect(pageErrors, 'tab navigation must not cause uncaught browser exceptions').toEqual([]);
});
