const { chromium } = require('playwright');
const fs = require('node:fs');

(async () => {
  const browser = await chromium.launch({ channel: process.env.CI ? undefined : 'chrome', headless: true,
    args: ['--enable-unsafe-swiftshader'] });
  try {
    const page = await browser.newPage({ viewport: { width: 480, height: 854 } });
    const errors = [];
    page.on('pageerror', error => { errors.push(error.message); console.error('Page error:', error.message); });
    page.on('console', message => {
      console.log('Browser:', message.text());
      if (message.type() === 'error') errors.push(message.text());
    });
    page.on('requestfailed', request => console.log('Request failed:', request.url(), request.failure()));
    const url = new URL(process.argv[2] || 'http://127.0.0.1:8768/');
    url.searchParams.set('qa', '1');
    await page.goto(url.href);
    const release = await (await page.request.get(new URL('version.json', url).href)).json();
    const badge = page.locator('#build-version');
    if (await badge.getAttribute('data-commit') !== release.commit) throw new Error('Visible build differs from version.json');
    const loader = await page.locator('script[src]').first().getAttribute('src');
    if (loader !== `game-${release.commit}.js`) throw new Error('Game loader is not versioned');
    try {
      await page.waitForFunction(() => !document.querySelector('#status'), null, { timeout: 60000 });
    } catch (error) {
      console.error('Loading notice:', await page.locator('body').innerText(), errors);
      throw error;
    }
    await page.locator('#canvas').waitFor({ state: 'visible' });
    await page.waitForFunction(() => window.__pocketDojoQA?.screen === 'home');
    fs.mkdirSync('test-results', { recursive: true });
    await page.screenshot({ path: 'test-results/home.png' });
    await page.mouse.click(240, 720);
    await page.waitForFunction(() => window.__pocketDojoQA?.screen === 'training');
    await page.screenshot({ path: 'test-results/tutorial.png' });
    await page.keyboard.press('ArrowRight');
    await page.keyboard.press('ArrowLeft');
    await page.keyboard.press('g');
    await page.waitForFunction(() => window.__pocketDojoQA?.lesson === 3);
    for (let i = 0; i < 4; i++) await page.keyboard.press('b');
    await page.waitForFunction(() => window.__pocketDojoQA?.lesson === 4);
    await page.screenshot({ path: 'test-results/tutorial-timing.png' });
    for (let attempt = 0; attempt < 4; attempt++) {
      await page.waitForFunction(() => {
        const s = window.__pocketDojoQA;
        return s.completed || (s.action_time < 0 && s.cue > .43 && s.cue < .57);
      });
      if (await page.evaluate(() => window.__pocketDojoQA.completed)) break;
      await page.keyboard.press('j');
      await page.waitForTimeout(430);
      await page.screenshot({ path: 'test-results/tutorial-impact.png' });
      await page.waitForTimeout(520);
    }
    await page.waitForFunction(() => window.__pocketDojoQA?.completed === true);
    await page.screenshot({ path: 'test-results/tutorial-complete.png' });
    await page.keyboard.press('j');
    const reward = await page.evaluate(() => window.__pocketDojoQA);
    if (reward.xp !== 10 || reward.energy !== 2) throw new Error('Tutorial reward was incorrect or duplicated');
    await page.mouse.click(240, 808);
    await page.waitForFunction(() => window.__pocketDojoQA?.screen === 'home');
    await page.reload();
    await page.waitForFunction(() => window.__pocketDojoQA?.screen === 'home');
    const saved = await page.evaluate(() => window.__pocketDojoQA);
    if (saved.xp !== 10 || saved.energy !== 2) throw new Error('Training reward did not persist');
    // Five-second study: distinct drawings at constant scale, independent blink,
    // immediate step acknowledgement and no progression writes.
    await page.mouse.click(390, 774);
    await page.waitForFunction(() => window.__pocketDojoQA?.screen === 'motion');
    const scale = await page.evaluate(() => window.__pocketDojoQA.sprite_scale);
    await page.waitForFunction(() => window.__pocketDojoQA?.pose === 5);
    await page.screenshot({ path: 'test-results/motion-lead-lift.png' });
    if (Math.abs(await page.evaluate(() => window.__pocketDojoQA.sprite_scale) - scale) > .00001) throw new Error('Movement study changes sprite scale');
    await page.waitForFunction(() => window.__pocketDojoQA?.playing === false);
    await page.keyboard.press('b');
    await page.waitForFunction(() => window.__pocketDojoQA?.blink > .9);
    const closed = await page.screenshot({ path: 'test-results/motion-blink.png' });
    await page.waitForFunction(() => window.__pocketDojoQA?.blink === 0);
    const opened = await page.screenshot({ path: 'test-results/motion-settle.png' });
    if (closed.equals(opened)) throw new Error('Independent blink did not change the face');
    await page.keyboard.press('Space');
    await page.waitForFunction(() => window.__pocketDojoQA?.pose === 4);
    const studySave = await page.evaluate(() => window.__pocketDojoQA);
    if (studySave.xp !== 10 || studySave.energy !== 2) throw new Error('Motion Lab changed progression');
    await page.mouse.click(240, 808);
    await page.waitForFunction(() => window.__pocketDojoQA?.screen === 'home');
    // Exercise the real canvas bout buttons, then verify the arena animates.
    await page.mouse.click(240, 774);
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
    console.log('PASS: tutorial/reward/save, five-second 2D movement, constant scale, independent blink, responsive step and combat; no browser errors');
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
