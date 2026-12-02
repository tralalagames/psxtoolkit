/* Visual review runner. Uses the locally bundled Playwright and installed Chrome. */
const { chromium } = require('C:/Users/jeffe/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
(async()=>{
 const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
 const page=await browser.newPage({viewport:{width:1440,height:1000},deviceScaleFactor:1});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 const url=pathToFileURL(path.join(__dirname,'index.html')).href;
 await page.goto(url);await page.evaluate(()=>localStorage.clear());await page.reload();
 const captures=path.join(__dirname,'screenshots');fs.mkdirSync(captures,{recursive:true});
 const views=['overview','wizard','rooms','cutscenes','items','inventory','player','controls','systems','saves','rhythm','icons'];
 const results=[];
 for(const v of views){
  await page.goto(url+'#'+v);await page.waitForTimeout(100);
  const layout=await page.evaluate(()=>({bodyOverflow:document.documentElement.scrollWidth>innerWidth,screenOverflow:document.getElementById('screen').scrollWidth>document.getElementById('screen').clientWidth}));
  await page.screenshot({path:path.join(captures,v+'.png')});results.push({view:v,...layout});
 }
 await page.goto(url+'#wizard');
 if(await page.locator('[data-genre]').count()!==17)throw Error('Missing genre cards');
 await page.locator('[data-genre="13"]').click();
 await page.locator('[data-action="wizard-next"]').click();
 await page.screenshot({path:path.join(captures,'wizard-options.png')});
 await page.locator('[data-action="wizard-next"]').click();
 await page.screenshot({path:path.join(captures,'wizard-review.png')});
 await page.locator('[data-action="wizard-create"]').click();
 await page.goto(url+'#cutscenes');
 await page.locator('[data-clip="Give moonstone"]').click();
 if(!await page.getByText('Resume cutscene afterward').isVisible())throw Error('Missing item continuation');
 await page.screenshot({path:path.join(captures,'cutscene-item.png')});
 await page.locator('[data-action="transition"]').first().click();
 await page.screenshot({path:path.join(captures,'transition-picker.png')});
 await page.locator('[data-transition="Crack & fall"]').click();
 await page.locator('[data-action="add-room"]').click();await page.locator('#new-room-name').fill('Crystal vault');await page.locator('[data-action="confirm-add-room"]').click();
 if(await page.locator('.room-segment').count()!==3)throw Error('Add room failed');
 await page.locator('[data-action="remove-room"]').click();await page.locator('[data-action="confirm-remove-room"]').click();
 if(await page.locator('.room-segment').count()!==2)throw Error('Remove room failed');
 await page.locator('#undo-button').click();if(await page.locator('.room-segment').count()!==3)throw Error('Undo failed');
 await page.goto(url+'#inventory');const grid=page.locator('#inventory-drag');const rect=await grid.boundingBox();const before=await page.locator('#inv-x').inputValue();
 await page.mouse.move(rect.x+20,rect.y+15);await page.mouse.down();await page.mouse.move(rect.x+55,rect.y+30,{steps:5});await page.mouse.up();
 if(await page.locator('#inv-x').inputValue()===before)throw Error('Inventory drag did not update position');
 await page.locator('#inventory-slots').fill('10');await page.locator('#inventory-columns').click();if(await page.locator('.slot').count()!==10)throw Error('Slot count did not update');
 await page.goto(url+'#controls');const initial=await page.locator('[data-bind="Use item"][data-device="Controller"]').textContent();await page.locator('[data-action="swap-controls"]').click();if(initial===await page.locator('[data-bind="Use item"][data-device="Controller"]').textContent())throw Error('Button swap failed');
 await page.goto(url+'#systems');await page.locator('#system-genre').selectOption('16');await page.locator('#all-concepts').uncheck();if(await page.locator('.nav-item[href="#items"]').count())throw Error('Irrelevant items still visible');if(!await page.locator('.nav-item[href="#rhythm"]').count())throw Error('Rhythm editor missing');await page.locator('#all-concepts').check();
 await page.goto(url+'#saves');await page.locator('[data-action="preview-save"]').click();await page.locator('[data-action="overwrite-save"]').click();if(!await page.getByRole('heading',{name:'Overwrite slot 01?'}).isVisible())throw Error('Overwrite confirmation missing');await page.screenshot({path:path.join(captures,'save-confirmation.png')});await page.locator('[data-action="close-dialog"]').first().click();
 await page.goto(url+'#items');await page.locator('#item-type').selectOption('Consumable');if(!await page.getByText('Use effect',{exact:true}).isVisible())throw Error('Contextual consumable fields missing');
 for(const size of [{width:1024,height:768},{width:800,height:640}]){
  await page.setViewportSize(size);await page.goto(url+'#wizard');await page.evaluate(()=>{state.wizardStep=1;render();});
  const next=await page.locator('[data-action="wizard-next"]').boundingBox();if(next.y+next.height>size.height)throw Error('Wizard footer outside viewport at '+size.width);
  await page.screenshot({path:path.join(captures,'wizard-'+size.width+'.png')});
 }
 await page.setViewportSize({width:1440,height:1000});await page.goto(url+'#rooms');await page.locator('[data-room-view="map"]').click();await page.screenshot({path:path.join(captures,'connected-map.png')});
 if(errors.length)throw Error(errors.join('\n'));
 fs.writeFileSync(path.join(captures,'validation.json'),JSON.stringify({results,interactions:'genre selection, wizard steps, clip inspector, transitions, add/remove room and undo, inventory drag/slot count, button swap, contextual navigation, overwrite confirmation, contextual item fields, compact wizard footer',pageErrors:errors},null,2));
 console.log(JSON.stringify({screens:results.length,captures:fs.readdirSync(captures).filter(x=>x.endsWith('.png')).length,results,pageErrors:errors}));await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
