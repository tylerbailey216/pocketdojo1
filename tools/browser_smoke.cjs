const { chromium } = require('playwright');
const fs = require('node:fs');

(async () => {
  const browser = await chromium.launch({ channel: process.env.CI ? undefined : 'chrome', headless: true,
    args: ['--enable-unsafe-swiftshader'] });
  try {
    const page = await browser.newPage({ viewport: { width: 480, height: 800 } });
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
    if (errors.length) throw new Error(errors.join('\n'));
    console.log('PASS: Godot browser startup; canvas visible; no browser errors');
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
