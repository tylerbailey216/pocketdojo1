const { chromium } = require('playwright');
const fs = require('node:fs');
(async () => {
  const browser=await chromium.launch({channel:process.env.CI?undefined:'chrome',headless:true,args:['--enable-unsafe-swiftshader']});
  try {
    const page=await browser.newPage({viewport:{width:480,height:854}});
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    page.on('console',m=>{if(m.type()==='error') errors.push(m.text());});
    const url=new URL(process.argv[2]||'http://127.0.0.1:8768/'); url.searchParams.set('qa','1');
    const state=()=>page.evaluate(()=>window.__pocketDojoQA);
    async function click(text) {
      try {await page.waitForFunction(t=>window.__pocketDojoQA?.buttons?.some(b=>b.text===t),text);}
      catch(error) {console.error('Quest state at button failure:',await state());await page.screenshot({path:'test-results/quest-failure.png'});throw error;}
      const b=(await state()).buttons.find(b=>b.text===text);
      await page.mouse.click(b.x,b.y); await page.waitForTimeout(180);
    }
    async function walk(key,predicate,timeout=30000) {
      await page.keyboard.down(key);
      try { await page.waitForFunction(predicate,null,{timeout}); }
      catch(error) { console.error('Quest state at navigation failure:',await state()); await page.screenshot({path:'test-results/quest-failure.png'}); throw error; }
      finally {await page.keyboard.up(key);}
      await page.waitForTimeout(450);
    }
    await page.goto(url.href);
    await page.waitForFunction(()=>window.__pocketDojoQA?.screen==='home',null,{timeout:60000});
    const before=await state();
    await click('Quest Mode · Harbor');
    await click('New Harbor Run');
    await page.waitForFunction(()=>window.__pocketDojoQA?.screen==='quest');
    await page.waitForFunction(()=>window.__pocketDojoQA?.quest_enemy_action==='idle' && window.__pocketDojoQA.quest_enemy_frame>0);
    fs.mkdirSync('test-results',{recursive:true});
    await page.screenshot({path:'test-results/quest-entry.png'});
    // Touch a direction, release, then keyboard navigation into the sentry.
    const right=(await state()).buttons.find(b=>b.text==='Right');
    await page.mouse.move(right.x,right.y); await page.mouse.down(); await page.waitForTimeout(900); await page.mouse.up();
    const moved=(await state()).quest_position[0];
    if(moved<=160) throw Error('Touch direction did not move Blue Guard');
    await walk('ArrowRight',()=>window.__pocketDojoQA?.screen==='quest_bout');
    await page.screenshot({path:'test-results/quest-sentry.png'});
    for(let i=0;i<240;i++) {
      if((await state()).buttons.some(b=>b.text==='Continue Quest')) break;
      await page.keyboard.press('k'); await page.waitForTimeout(160);
    }
    await click('Continue Quest');
    let s=await state();
    if(!s.quest.cleared.includes('entry')||s.quest.health<1) throw Error('Sentry did not checkpoint victory');
    const hp=s.quest.health;
    await click('Save & Return to Dojo');
    await page.reload();
    await page.waitForFunction(()=>window.__pocketDojoQA?.screen==='home');
    await click('Quest Mode · Harbor'); await click('Resume Harbor Quest');
    s=await state();
    if(s.quest.health!==hp||!s.quest.cleared.includes('entry')||s.fighter!==before.fighter||s.xp!==before.xp||s.energy!==before.energy) throw Error('Quest resume changed checkpoint or active profile');
    // Move around the crate to the now-open junction doorway.
    await walk('ArrowRight',()=>window.__pocketDojoQA?.quest_position?.[0]>=215);
    await walk('ArrowUp',()=>window.__pocketDojoQA?.quest?.room==='junction');
    await page.screenshot({path:'test-results/quest-junction.png'});
    await page.setViewportSize({width:960,height:540}); await page.waitForTimeout(350);
    await page.screenshot({path:'test-results/quest-landscape.png'});
    await page.setViewportSize({width:480,height:854});
    await walk('ArrowRight',()=>window.__pocketDojoQA?.quest_position?.[0]>=435);
    await walk('ArrowUp',()=>window.__pocketDojoQA?.quest?.room==='service');
    await walk('ArrowRight',()=>window.__pocketDojoQA?.quest_position?.[0]>=435);
    await walk('ArrowUp',()=>window.__pocketDojoQA?.quest?.room==='boss');
    await walk('ArrowRight',()=>window.__pocketDojoQA?.screen==='quest_bout');
    await page.screenshot({path:'test-results/quest-boss.png'});
    for(let i=0;i<600;i++) {
      const combat=await state();
      if(combat.buttons.some(b=>b.text==='Quest Results')) break;
      if(combat.buttons.some(b=>b.text==='Retry from Checkpoint')) throw Error('Champion defeated the range-control playthrough');
      if(combat.player_busy===0) await page.keyboard.press(combat.gap<3?'ArrowLeft':combat.gap>3?'ArrowRight':'k');
      await page.waitForTimeout(100);
    }
    await click('Quest Results');
    s=await state();
    if(!s.quest.complete||!s.quest.paid) throw Error('Boss victory did not finish and pay the quest');
    await page.screenshot({path:'test-results/quest-victory.png'});
    await click('Return to Fighter Room');
    if((await state()).fighter!==before.fighter) throw Error('Quest changed active roster selection');
    await click('Blue Guard');
    if((await state()).xp!==40) throw Error('Quest did not award Blue Guard exactly 40 XP');
    await page.reload();
    await page.waitForFunction(()=>window.__pocketDojoQA?.screen==='home');
    if((await state()).xp!==40) throw Error('Quest XP did not persist');
    if(errors.length) throw Error(errors.join('\n'));
    console.log('PASS: Quest touch/keyboard navigation, sentry, checkpoint/reload, service route, boss victory, single saved payout and preserved active fighter; no browser errors');
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
