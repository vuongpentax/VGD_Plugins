// Layout: Text and Dimension tools, auto text, captions under views, notes with Cut/Paste/Delete/Undo and in the export.
const path=require('path'),{pathToFileURL}=require('url');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const assert=(ok,text)=>{if(!ok)throw Error(text);};
(async()=>{
 const browser=await chromium.launch({headless:true,...(process.env.VGD_BROWSER_EXECUTABLE ? {executablePath:process.env.VGD_BROWSER_EXECUTABLE} : {})});
 try{
  const page=await browser.newPage({viewport:{width:1280,height:800}});page.setDefaultTimeout(7000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(()=>{window.calls=[];window.sketchup={ready(){},action:payload=>calls.push(JSON.parse(payload))};});
  await page.goto(pathToFileURL(path.resolve(__dirname,'../runtime/vgd_scenes/designer/designer.html')).href);
  const papers={A4_L:[297,210],A4_P:[210,297],A3_L:[420,297],A3_P:[297,420],A2_L:[594,420],A2_P:[420,594],A1_L:[841,594],A1_P:[594,841]};
  const doc={v:1,paper:'A3_L',margins:{top:10,bottom:10,left:20,right:10},scale_set:'practical',one_per_sheet:false,zones:[],ids:['101','102'],project:'',page_names:['Mặt bằng tầng 1'],name:'',pdf:true,dims:false,render:'vector'};
  const entry=(id,label,x,y,caption)=>({id,name:label,label,role:'VIEW',scale:10,x,y,w:120,h:80,sheet:1,extent_mm:[800,500],caption,show_scale:true});
  const plan={paper:'A3_L',denominator:10,sheets:[[entry('101','TOP',30,20,'Mặt bằng'),entry('102','FRONT',200,20,null)]],items:[[]],warnings:[],pad_model_mm:450,texts:[{page_name:'Tủ'}],typed_names:['Mặt bằng tầng 1']};
  const state={model:'m1',title:'Nhà A',doc,scenes:[{id:'101',name:'TOP'},{id:'102',name:'FRONT'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:false,save_reminder:'',plan,plan_warning:null};
  const receive=(event,data)=>page.evaluate(([e,d])=>VGDDesigner.receive(e,d),[event,data]);
  await receive('state',state);
  const at=async(x,y)=>page.evaluate(([x,y])=>{const r=document.getElementById('stage').getBoundingClientRect(),k=r.width/420;return [r.left+x*k,r.top+y*k];},[x,y]);
  const measure=()=>page.evaluate(()=>['mx','my','mw','mh'].map(id=>Number(document.getElementById(id).value)));
  const exported=async()=>{await page.evaluate(()=>{calls.length=0;});await page.click('.menu[data-menu="file"] .menu-title');await page.click('.menu[data-menu="file"] [data-cmd="export"]');await page.click('#export');return page.evaluate(()=>calls.filter(c=>c.action==='export').at(-1));};
  // Captions under the views: typed text and scale; the old text when none was set.
  const caps=await page.evaluate(()=>[...document.querySelectorAll('.cap-box')].map(e=>e.textContent));
  assert(caps.join('|')==='Mặt bằng  1:10|FRONT  1:10','Captions under the views: '+caps);
  let b=await page.locator('.view-box').first().boundingBox();await page.mouse.click(b.x+30,b.y+30);
  assert(await page.inputValue('#vCaption')==='Mặt bằng'&&await page.locator('#vShowScale').isChecked(),'The caption fields show the view\'s caption');
  await page.fill('#vCaption','Mặt bằng tầng 1');await page.locator('#vCaption').blur();
  await page.click('label:has(#vShowScale)');
  assert(await page.evaluate(()=>document.querySelector('.cap-box').textContent)==='Mặt bằng tầng 1','Caption can be changed and the scale hidden');
  await page.keyboard.press('Control+z');
  assert(await page.evaluate(()=>document.querySelector('.cap-box').textContent)==='Mặt bằng tầng 1  1:10','Undo brings the scale back');
  // Text tool: T, click on the paper.
  await page.keyboard.press('t');
  assert(await page.evaluate(()=>document.getElementById('work').classList.contains('tool-draw')&&document.querySelector('#tools .active').dataset.tool==='text'),'T must switch to the Text tool');
  let p=await at(60,200);await page.mouse.click(p[0],p[1]);
  assert(await page.locator('.note-box').count()===1&&await page.locator('#textTray').isVisible()&&await page.inputValue('#nText')==='Ghi chú','A click with the Text tool must add a note and show its panel');
  assert(await page.evaluate(()=>document.querySelector('#tools .active').dataset.tool)==='select','Back to Select after placing a note');
  const m0=await measure();assert(Math.abs(m0[0]-60)<0.5&&Math.abs(m0[1]-200)<0.5,'The note sits where it was clicked: '+m0);
  // Typing shows at once; auto-text words are expanded for the preview.
  await page.fill('#nText','Tờ <PageNumber>/<PageCount> - <PageName> - <FileName>');
  assert(await page.evaluate(()=>document.querySelector('.note-box').textContent)==='Tờ 1/1 - Mặt bằng tầng 1 - Nhà A','Auto text is shown with trial values: '+await page.evaluate(()=>document.querySelector('.note-box').textContent));
  await page.locator('#nText').blur();
  await page.fill('#nSize','20');await page.locator('#nSize').blur();
  const fs=await page.evaluate(()=>parseFloat(getComputedStyle(document.querySelector('.note-box')).fontSize)/(document.getElementById('stage').getBoundingClientRect().width/420));
  assert(Math.abs(fs-20*25.4/72)<0.05,'Font size follows the paper scale (20 pt): '+fs);
  await page.locator('#nText').click();await page.keyboard.press('Control+a');await page.keyboard.type('Ngày: ');
  await page.click('[data-token="Date"]');
  const dt=await page.evaluate(()=>document.querySelector('.note-box').textContent);assert(/^Ngày: \d\d\/\d\d\/\d{4}$/.test(dt),'An auto-text button inserts the word at the cursor: '+JSON.stringify(dt));
  await page.fill('#nText','');await page.locator('#nText').blur();
  assert(await page.inputValue('#nText')!==''&&await page.locator('.note-box').count()===1,'An empty note text is refused');
  // Drag the note.
  const nb=await page.locator('.note-box').boundingBox();
  await page.mouse.move(nb.x+4,nb.y+4);await page.mouse.down();await page.mouse.move(nb.x+4+80,nb.y+4+40,{steps:4});await page.mouse.up();
  const moved=await measure();
  assert(moved[0]>60&&moved[1]>200,'Dragging moves the note: '+moved);
  // Dimension tool: D, click two corners of the object in the first view (snaps to them).
  await page.keyboard.press('d');
  const r=await page.evaluate(()=>VGDOrtho.objectRect({x:30,y:20,w:120,h:80,scale:10,extent_mm:[800,500]}));
  let a=await at(r.x+0.8,r.y+0.5), c=await at(r.x+r.w-0.7,r.y-0.4);       // near, not on, the corners
  await page.mouse.click(a[0],a[1]);
  assert(await page.locator('.dims .draft').count()===1,'The first click starts a dimension');
  await page.mouse.move(c[0],c[1]);await page.mouse.click(c[0],c[1]);
  assert(await page.locator('#dimTray').isVisible()&&await page.locator('.dims .on').count()===1,'The second click completes the dimension');
  const dv=await page.textContent('#dValue');
  assert(dv==='800 mm'&&await page.inputValue('#dScale')==='10','The value is the paper length times the scale of the view under it: '+dv);
  await page.fill('#dOffset','-15');await page.locator('#dOffset').blur();
  assert(await page.inputValue('#dOffset')==='-15','Offset can be negative (other side)');
  await page.selectOption('#dScale','20');
  assert(await page.textContent('#dValue')==='1600 mm','Changing the scale changes the value');
  // Esc cancels a dimension in progress; a too short one is refused.
  await page.keyboard.press('d');p=await at(300,250);await page.mouse.click(p[0],p[1]);await page.keyboard.press('Escape');
  assert(await page.locator('.dims .draft').count()===0,'Esc must cancel the dimension in progress');
  await page.mouse.click(p[0],p[1]);await page.mouse.click(p[0]+1,p[1]);
  assert(await page.evaluate(()=>document.getElementById('status').classList.contains('error')),'A dimension shorter than 1 mm is refused');
  await page.keyboard.press('Escape');await page.keyboard.press('v');
  // Export carries captions, notes, page names.
  let call=await exported();
  const sheet0=call.plan.items[0];
  assert(sheet0.length===2&&sheet0[0].type==='text'&&sheet0[0].text==='Ngày: <Date>'&&sheet0[1].type==='dim'&&sheet0[1].scale===20&&sheet0[1].offset===-15,'Export carries the notes: '+JSON.stringify(sheet0));
  assert(call.plan.page_names.join()==='Mặt bằng tầng 1'&&call.plan.sheets[0][0].caption==='Mặt bằng tầng 1'&&call.plan.sheets[0][1].caption===null,'Export carries page names and captions: '+JSON.stringify(call.plan.page_names));
  await receive('result',{success:false,message:'Đã hủy chọn nơi lưu.'});
  // Select the dimension, cut it, paste it on a new page (Add Page keeps notes aligned), then Undo.
  const hit=await page.evaluate(()=>{const l=document.querySelector('.dims line.hit').getBoundingClientRect();return [l.left+l.width/2,l.top+l.height/2];});
  await page.mouse.click(hit[0],hit[1]);
  assert(await page.locator('.dims .on').count()===1&&await page.locator('.dims .end').count()===2,'Clicking a dimension selects it with two end handles');
  await page.keyboard.press('Control+x');
  assert(await page.locator('.dims g').count()===0,'Cut takes the dimension off the page');
  await page.click('#dockRight .panel-bar [data-cmd="addPage"]');await page.keyboard.press('Control+v');
  assert(await page.locator('.dims g').count()===1&&await page.evaluate(()=>document.querySelectorAll('.note-box').length)===0,'Paste puts the dimension on the new page');
  await page.keyboard.press('PageUp');
  assert(await page.locator('.note-box').count()===1&&await page.locator('.dims g').count()===0,'Each page keeps its own notes');
  // Delete the note, then Undo.
  const nb2=await page.locator('.note-box').boundingBox();await page.mouse.click(nb2.x+3,nb2.y+3);await page.keyboard.press('Delete');
  assert(await page.locator('.note-box').count()===0,'Delete removes the note');
  await page.keyboard.press('Control+z');
  assert(await page.locator('.note-box').count()===1,'Undo brings the note back');
  // Save carries the notes; they come back when the dialog opens again.
  await page.keyboard.press('Control+s');
  const save=await page.evaluate(()=>calls.filter(c=>c.action==='save').at(-1));
  assert(save.plan.items.length===2&&save.plan.items[0].length===1&&save.plan.items[1].length===1,'Save carries the notes of every page: '+JSON.stringify(save.plan.items.map(l=>l.length)));
  await receive('state',{...state,plan:save.plan});
  assert(await page.locator('.note-box').count()===1&&await page.locator('.cap-box').count()===2,'Saved notes and captions come back');
  assert(!errors.length,'Page errors: '+errors.join('; '));
  console.log('PASS: Layout notes — captions under views, Text tool with auto-text words and size, Dimension tool with snapping, offset and scale, drag, Esc, Cut/Paste/Delete/Undo, notes per page, export and save payloads');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
