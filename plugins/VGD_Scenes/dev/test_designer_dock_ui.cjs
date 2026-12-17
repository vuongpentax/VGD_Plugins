const path=require('path'),{pathToFileURL}=require('url');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const assert=(ok,text)=>{if(!ok)throw Error(text);};
(async()=>{
 const browser=await chromium.launch({headless:true,ignoreDefaultArgs:['--hide-scrollbars'],...(process.env.VGD_BROWSER_EXECUTABLE ? {executablePath:process.env.VGD_BROWSER_EXECUTABLE} : {})});
 try{
  const context=await browser.newContext({viewport:{width:1280,height:800}});
  const page=await context.newPage();page.setDefaultTimeout(7000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(()=>{if(!window.calls)window.calls=[];window.sketchup={ready:()=>{},action:payload=>calls.push(JSON.parse(payload))};});
  const url=pathToFileURL(path.resolve(__dirname,'../runtime/vgd_scenes/designer/designer.html')).href;
  const papers={A4_L:[297,210],A4_P:[210,297],A3_L:[420,297],A3_P:[297,420],A2_L:[594,420],A2_P:[420,594],A1_L:[841,594],A1_P:[594,841]};
  const doc={v:1,paper:'A3_L',margins:{top:10,bottom:10,left:20,right:10},scale_set:'practical',one_per_sheet:false,zones:[],ids:['101'],project:'',page_names:[],name:'',pdf:true,dims:false,render:'vector'};
  const state={model:'m1',title:'t',doc,scenes:[{id:'101',name:'Tủ_FRONT'},{id:'102',name:'Tủ_TOP'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:false,save_reminder:''};
  const load=async()=>{await page.goto(url);await page.evaluate(s=>VGDDesigner.receive('state',s),state);};
  const where=()=>page.evaluate(()=>({left:[...document.querySelectorAll('#dockLeft [data-tray]')].map(e=>e.dataset.tray).join(),right:[...document.querySelectorAll('#dockRight [data-tray]')].map(e=>e.dataset.tray).join(),
    hidden:[...document.querySelectorAll('#trayStore [data-tray]')].map(e=>e.dataset.tray).join(),dl:document.getElementById('dockLeft').getBoundingClientRect().width+'px',dr:document.getElementById('dockRight').getBoundingClientRect().width+'px'}));
  const windowMenu=()=>page.click('.menu[data-menu="window"] .menu-title');
  await load();await page.evaluate(()=>localStorage.clear());await load();
  let w=await where();
  assert(w.left===''&&w.right==='model,notes,layers,pages,scenes,zones'&&w.hidden===''&&parseFloat(w.dl)<2,'Default placement (Default Tray on the right, left dock closed): '+JSON.stringify(w));
  // Move to the other side with the arrow button: the left dock opens.
  await page.click('[data-tray="zones"] .tmove');w=await where();
  assert(w.left==='zones'&&w.right==='model,notes,layers,pages,scenes'&&parseFloat(w.dl)>200,'The ⇄ button must move a tray to the other dock: '+JSON.stringify(w));
  // Hide with × and show again from the Window menu.
  await page.click('[data-tray="scenes"] .thide');w=await where();
  assert(w.hidden==='scenes'&&!w.right.includes('scenes'),'The × button must hide a tray: '+JSON.stringify(w));
  await windowMenu();
  const ticks=await page.evaluate(()=>[...document.querySelectorAll('#trayList [data-tray-toggle]')].map(b=>b.dataset.trayToggle+':'+b.getAttribute('aria-checked')).join());
  assert(ticks==='model:true,notes:true,layers:true,pages:true,scenes:false,zones:true','The Window menu must list all trays, the hidden one unticked: '+ticks);
  await page.click('#trayList [data-tray-toggle="scenes"]');w=await where();
  assert(w.hidden===''&&w.right.endsWith('scenes'),'Ticking a tray in the Window menu must show it again: '+JSON.stringify(w));
  // Drag a tray by its header to the other dock, above another tray.
  await page.mouse.click(600,400);
  const from=page.locator('[data-tray="model"] summary'),to=page.locator('[data-tray="zones"]');
  await from.dragTo(to,{targetPosition:{x:40,y:4}});w=await where();
  assert(w.left==='model,zones','Dragging a tray header onto another tray must place it before: '+JSON.stringify(w));
  // The layout is remembered after the dialog is opened again.
  await load();w=await where();
  assert(w.left==='model,zones'&&w.right==='notes,layers,pages,scenes','The layout must be remembered: '+JSON.stringify(w));
  // Closing a tray's body is remembered too.
  await page.locator('[data-tray="zones"] summary .tt').click();await page.waitForTimeout(150);
  await load();assert(await page.evaluate(()=>document.querySelector('[data-tray="zones"]').open)===true,'An opened tray stays opened');
  await page.locator('[data-tray="pages"] summary .tt').click();await page.waitForTimeout(150);
  await load();assert(await page.evaluate(()=>document.querySelector('[data-tray="pages"]').open)===false,'A closed tray stays closed');
  // Resize a dock by its edge; limits 220 to 520.
  const sp=await page.locator('[data-split="left"]').boundingBox();
  await page.mouse.move(sp.x+3,sp.y+200);await page.mouse.down();await page.mouse.move(sp.x+143,sp.y+200,{steps:5});await page.mouse.up();
  w=await where();assert(Math.abs(parseFloat(w.dl)-420)<3,'Dragging the edge must widen the left dock from 280 to about 420 px: '+w.dl);
  const sp2=await page.locator('[data-split="left"]').boundingBox();
  await page.mouse.move(sp2.x+3,sp2.y+200);await page.mouse.down();await page.mouse.move(sp2.x+900,sp2.y+200,{steps:5});await page.mouse.up();
  w=await where();assert(parseFloat(w.dl)<=521,'The dock width must stop at 520 px: '+w.dl);
  // Empty dock disappears so the paper gets the room.
  await page.evaluate(()=>{document.querySelectorAll('#dockRight .thide').forEach(b=>b.click());});
  assert(await page.evaluate(()=>document.getElementById('app').classList.contains('no-right')&&document.getElementById('dockRight').getBoundingClientRect().width<2),'An empty dock must close up');
  // Reset.
  await windowMenu();await page.click('.menu[data-menu="window"] [data-cmd="trayReset"]');w=await where();
  assert(w.left===''&&w.right==='model,notes,layers,pages,scenes,zones'&&w.hidden==='','Reset must restore the default layout: '+JSON.stringify(w));
  // Scenes: list or thumbnails.
  await page.evaluate(()=>{calls.length=0;});
  await page.click('#scThumb');
  const asked=await page.evaluate(()=>calls.filter(c=>c.action==='geometry'));
  assert(asked.length===1&&asked[0].ids.join()==='101,102','Thumbnail mode must ask for the model of every scene: '+JSON.stringify(asked));
  assert(await page.evaluate(()=>document.querySelectorAll('#scenes .scene-card').length)===2&&await page.evaluate(()=>document.querySelectorAll('#scenes .scene-card .blank').length)===2,'Two cards with a placeholder until the model arrives');
  const quad=[0,0,0,400,0,0,400,0,250,0,0,0,400,0,250,0,0,250];
  const geom={parts:[{positions:quad}],materials:[],bounds:[[0,0,0],[400,0,250]],triangles:2,truncated:false},cam={eye:[200,-5000,125],target:[200,0,125],up:[0,0,1]};
  await page.evaluate(([g,c])=>VGDDesigner.receive('result',{success:true,views:{'101':{key:'k',camera:c,perspective:false},'102':{key:'k',camera:c,perspective:false}},geoms:{k:g},warnings:[]}),[geom,cam]);
  const webgl=await page.evaluate(()=>{try{return !!document.createElement('canvas').getContext('webgl')}catch(e){return false}});
  await page.waitForFunction(()=>document.querySelectorAll('#scenes .scene-card canvas').length===2,null,{timeout:4000}).catch(()=>{});
  if(webgl){
   const filled=await page.evaluate(()=>[...document.querySelectorAll('#scenes canvas')].map(c=>{const d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;let n=0;for(let i=3;i<d.length;i+=4)if(d[i]>0)n++;return n/(c.width*c.height);}));
   assert(filled.length===2&&filled.every(f=>f>0.3&&f<0.9),'Each thumbnail must show the whole model filling most of the card: '+JSON.stringify(filled));
  }
  // Clicking a card toggles the scene for the plan, as the list does.
  assert(await page.locator('#scenes input').nth(0).isChecked()&&!(await page.locator('#scenes input').nth(1).isChecked()),'Selection carries over from the list');
  await page.locator('#scenes .scene-card').nth(1).click();
  assert(await page.locator('#scenes input').nth(1).isChecked()&&await page.evaluate(()=>document.querySelectorAll('.scene-card.on').length)===2,'Clicking a card must select the scene');
  await page.click('#plan');const planCall=await page.evaluate(()=>calls.filter(c=>c.action==='plan').at(-1));
  assert(planCall.doc.ids.join()==='101,102','The plan must use the cards that are ticked: '+JSON.stringify(planCall.doc.ids));
  await page.click('#scList');assert(await page.evaluate(()=>document.querySelectorAll('#scenes .scene-card').length)===0&&await page.locator('#scenes input').count()===2,'Back to the list');
  await page.reload();await page.evaluate(s=>VGDDesigner.receive('state',s),state);
  // Pages: a thumbnail of each sheet; Arrange: align the selected view inside the margins.
  const e=(id,label,x,y,w,h)=>({id,name:label,label,role:'VIEW',scale:20,x,y,w,h,sheet:1,extent_mm:[1000,800]});
  const plan={paper:'A3_L',denominator:20,sheets:[[e('101','Tủ_FRONT',100,100,60,50)],[e('102','Tủ_TOP',30,30,60,50)]],warnings:[],area:[20,10,390,277],margin_mm:0,pad_model_mm:450,texts:[],typed_names:[]};
  await page.evaluate(p=>VGDDesigner.receive('result',{success:true,plan:p,message:'ok'}),plan);
  await page.click('#pgThumb');
  assert(await page.evaluate(()=>document.querySelectorAll('#pages .page-card').length)===2&&await page.evaluate(()=>document.querySelectorAll('#pages .thumb i').length)===2,'Pages tray shows a thumbnail per sheet with its views');
  await page.locator('#pages .page-card').nth(1).click();
  assert(await page.evaluate(()=>document.querySelector('.view-box').textContent.includes('Tủ_TOP')),'Clicking a page thumbnail must show that sheet');
  const vb=await page.locator('.view-box').boundingBox();await page.mouse.click(vb.x+6,vb.y+6);
  const aligned=[];
  for(const kind of ['left','right','top','bottom','hcenter','vcenter']){const cmd='align'+kind[0].toUpperCase()+kind.slice(1);await page.click('.menu[data-menu="arrange"] .menu-title');await page.click('.menu[data-menu="arrange"] [data-cmd="'+cmd+'"]');aligned.push([kind,await page.evaluate(()=>[Number(document.getElementById('mx').value),Number(document.getElementById('my').value)])]);}
  const A=Object.fromEntries(aligned);
  assert(A.left[0]===20&&A.right[0]===410-60&&A.top[1]===10&&A.bottom[1]===287-50&&Math.abs(A.hcenter[0]-(20+(390-60)/2))<0.11&&Math.abs(A.vcenter[1]-(10+(277-50)/2))<0.11,'Arrange must align inside the margins: '+JSON.stringify(A));
  assert(!errors.length,'Page errors: '+errors.join('; '));
  console.log('PASS: Layout trays — default dock placement, move with ⇄, hide and show from the Window menu, drag and drop, layout remembered, dock resize with limits, empty dock closes, reset, scene list/thumbnail toggle, page thumbnails, Arrange menu alignment');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
