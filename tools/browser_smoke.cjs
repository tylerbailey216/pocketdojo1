const { chromium } = require('playwright');
const fs = require('node:fs');

(async () => {
  const browser = await chromium.launch({ channel: process.env.CI ? undefined : 'chrome', headless: true,
    args: ['--enable-unsafe-swiftshader'] });
  try {
    const page = await browser.newPage({ viewport: { width: 480, height: 854 } });
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => {
      console.log('Browser:', message.text());
      if (message.type() === 'error') errors.push(message.text());
    });
    page.on('requestfailed', request => console.log('Request failed:', request.url(), request.failure()));
    await page.goto(process.argv[2] || 'http://127.0.0.1:8768/');
    try {
      await page.waitForFunction(() => !document.querySelector('#status'), null, { timeout: 60000 });
    } catch (error) {
      console.error('Loading notice:', await page.locator('body').innerText(), errors);
      throw error;
    }
    await page.locator('#canvas').waitFor({ state: 'visible' });
    fs.mkdirSync('test-results', { recursive: true });
    await page.screenshot({ path: 'test-results/home.png' });
    // Exercise the real canvas buttons, then verify the arena renders and animates.
    await page.mouse.click(240, 720); // Train unlocks CPU Bout on a fresh profile.
    await page.mouse.click(350, 774);
    await page.waitForTimeout(500);
    const frame = await page.screenshot({ path: 'test-results/arena.png' });
    await page.waitForTimeout(350);
    const movingFrame = await page.screenshot({ path: 'test-results/arena-motion.png' });
    if (frame.equals(movingFrame)) throw new Error('Arena is not animating');
    await page.mouse.click(135, 574); // Step.
    await page.waitForTimeout(300);
    await page.mouse.click(313, 574); // Quick.
    await page.waitForTimeout(250);
    await page.screenshot({ path: 'test-results/arena-action.png' });
    if (errors.length) throw new Error(errors.join('\n'));
    console.log('PASS: Godot browser startup, animated arena and combat inputs; no browser errors');
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
