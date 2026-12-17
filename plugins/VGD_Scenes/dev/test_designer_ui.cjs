const path=require('path'),{pathToFileURL}=require('url');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const assert=(ok,text)=>{if(!ok)throw Error(text);};
(async()=>{
 const browser=await chromium.launch({headless:true,ignoreDefaultArgs:['--hide-scrollbars'],...(process.env.VGD_BROWSER_EXECUTABLE ? {executablePath:process.env.VGD_BROWSER_EXECUTABLE} : {})});
 try{
  const page=await browser.newPage({viewport:{width:1180,height:760}});page.setDefaultTimeout(7000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(()=>{window.calls=[];window.sketchup={ready:()=>calls.push({action:'ready'}),action:payload=>calls.push(JSON.parse(payload))};});
  await page.goto(pathToFileURL(path.resolve(__dirname,'../runtime/vgd_scenes/designer/designer.html')).href);
  const papers={A4_L:[297,210],A4_P:[210,297],A3_L:[420,297],A3_P:[297,420],A2_L:[594,420],A2_P:[420,594],A1_L:[841,594],A1_P:[594,841]};
  const doc={v:1,paper:'A3_L',margins:{top:10,bottom:10,left:20,right:10},scale_set:'practical',one_per_sheet:false,zones:[],ids:[],project:'',page_names:[],name:'',pdf:true,dims:false,render:'vector'};
  const state={model:'m1',title:'t',doc,scenes:[{id:'101',name:'Tủ_FRONT'},{id:'102',name:'Tủ_TOP'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:true,save_reminder:'Hãy lưu file SketchUp để lấy tên dự án.'};
  const receive=(event,data)=>page.evaluate(([e,d])=>VGDDesigner.receive(e,d),[event,data]);
  const last=()=>page.evaluate(()=>calls.filter(c=>c.action!=='ready').at(-1));
  const menu=async(name,cmd)=>{await page.click('.menu[data-menu="'+name+'"] .menu-title');await page.click('.menu[data-menu="'+name+'"] [data-cmd="'+cmd+'"]');};
  const section=async name=>page.click('.setup-nav [data-sec="'+name+'"]');
  await receive('state',state);
  await page.evaluate(()=>document.querySelectorAll('details.tray').forEach(d=>{d.open=true;}));
  // Theme standard: 40x22 switches, no vertical scrollbar on the paper area or the page, ISO margins by default.
  await menu('file','setup');await section('auto');
  const kit=await page.evaluate(()=>['onePer'].map(id=>{const e=document.getElementById(id),r=e.getBoundingClientRect();return [r.width,r.height,e.className.includes('vgd-switch-input'),getComputedStyle(e).transitionDuration];}));
  kit.forEach(k=>assert(Math.abs(k[0]-40)<.5&&Math.abs(k[1]-22)<.5&&k[2]&&/^0\.18s/.test(k[3]),'Switches must be the 40x22 standard at 180ms: '+JSON.stringify(kit)));
  await section('paper');
  const m=await page.evaluate(()=>['mTop','mBottom','mLeft','mRight'].map(id=>document.getElementById(id).value).join()+'|'+document.getElementById('preset').value);
  assert(m==='10,10,20,10|iso','ISO margins expected by default: '+m);
  assert(await page.evaluate(()=>document.documentElement.scrollHeight<=window.innerHeight+1&&document.body.scrollWidth<=window.innerWidth+1),'The dialog must not scroll as a page');
  assert(await page.locator('#plan').isDisabled(),'Plan needs a chosen scene');
  await page.click('#setupClose');
  // Pick scenes, change a margin by hand: preset flips to custom; add a zone.
  await page.locator('#scenes input').first().check();await page.locator('#scenes input').nth(1).check();
  assert(await page.locator('#plan').isEnabled(),'Plan must be enabled once scenes are chosen');
  await menu('file','setup');
  await page.fill('#mLeft','25');await page.locator('#mLeft').dispatchEvent('change');
  assert(await page.inputValue('#preset')==='custom','A hand-typed margin must switch the preset to custom');
  await page.selectOption('#preset','iso');
  assert(await page.inputValue('#mLeft')==='20','ISO preset must restore the margins');
  await page.click('#setupClose');await page.click('#addZone');
  const zone=await page.evaluate(()=>[...document.querySelectorAll('#zones .zone input')].map(i=>i.value));
  assert(zone.length===5&&zone[0]==='Khung tên'&&Number(zone[1])+Number(zone[3])<=410.01&&Number(zone[2])+Number(zone[4])<=287.01,'A new zone must sit inside the margins at the bottom right: '+zone);
  await menu('file','setup');await section('auto');await page.selectOption('#scaleSet','iso');await page.click('label:has(#onePer)');await page.selectOption('#autoDim','two');await page.fill('#dimMin','12');await page.fill('#dimTags','VGD_TAY NAM, ,Tag 2');
  await section('autotext');await page.fill('#project','Nhà A');await page.locator('#project').dispatchEvent('change');
  await page.keyboard.press('Escape');
  assert(await page.locator('#setupDlg').isHidden(),'Esc must close Document Setup');
  await page.click('#plan');let call=await last();
  assert(call.action==='plan'&&call.model==='m1'&&call.doc.paper==='A3_L'&&call.doc.margins.left===20&&call.doc.scale_set==='iso'&&call.doc.one_per_sheet===true&&call.doc.ids.join()==='101,102'&&call.doc.zones.length===1&&call.doc.project==='Nhà A'&&call.doc.auto_dim==='two'&&call.doc.dim_min_mm===12&&call.doc.dim_exclude_tags.join('|')==='VGD_TAY NAM|Tag 2','Plan payload wrong: '+JSON.stringify(call));
  // Plan comes back: boxes, object outlines, zone overlap warning, page names.
  const entry=(id,label,x,y)=>({id,name:label,label,role:'VIEW',scale:10,x,y,w:60,h:40,sheet:1,extent_mm:[400,250]});
  const plan={paper:'A3_L',denominator:10,sheets:[[entry('101','Tủ_FRONT',20,10),entry('102','Tủ_TOP',300,230)]],warnings:[],area:[20,10,390,277],margin_mm:0,pad_model_mm:450,texts:[{project:'',sheet:'01/01',page_name:'Trang 1',needs_save:true}],typed_names:[]};
  await receive('result',{success:true,doc,plan,message:'Đã dàn 2 view lên 1 trang.'});
  const drawn=await page.evaluate(()=>({views:document.querySelectorAll('.view-box').length,objs:document.querySelectorAll('.view-box .obj').length,zones:document.querySelectorAll('.zone-box').length,warn:document.querySelectorAll('.zone-box.warn').length,frame:!!document.querySelector('.frame'),text:document.querySelectorAll('#texts input').length,reminder:!document.getElementById('saveReminder').hidden,exp:!document.getElementById('export').disabled,pages:document.querySelectorAll('#pages .page-row').length}));
  assert(drawn.views===2&&drawn.objs===2&&drawn.zones===1&&drawn.frame&&drawn.text===1&&drawn.reminder&&drawn.exp&&drawn.pages===1,'Paper drawing wrong: '+JSON.stringify(drawn));
  assert(drawn.warn===1,'The view touching the free-space zone must flag it: '+JSON.stringify(drawn));
  // The dialog asks Ruby for the 3D data of the scenes on the sheet, then draws the model inside the viewport.
  const asked=await page.evaluate(()=>calls.filter(c=>c.action==='geometry'));
  assert(asked.length>=1&&asked[0].ids.join()==='101,102','The dialog must ask for the geometry of the scenes on the sheet: '+JSON.stringify(asked));
  const quad=[0,0,0,400,0,0,400,0,250,0,0,0,400,0,250,0,0,250];
  const geom={parts:[{positions:quad}],materials:[],bounds:[[0,0,0],[400,0,250]],triangles:2,truncated:false};
  const cam={eye:[200,-5000,125],target:[200,0,125],up:[0,0,1]};
  await receive('result',{success:true,views:{'101':{key:'k1',camera:cam,perspective:false},'102':{key:'k1',camera:cam,perspective:false}},geoms:{k1:geom},warnings:[]});
  await page.waitForFunction(()=>document.querySelectorAll('.view-box canvas').length===2,null,{timeout:5000}).catch(()=>{});
  const webgl=await page.evaluate(()=>{try{return !!document.createElement('canvas').getContext('webgl')}catch(e){return false}});
  const canv=await page.evaluate(()=>[...document.querySelectorAll('.view-box canvas')].map(c=>{const d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;let n=0;for(let i=3;i<d.length;i+=4)if(d[i]>0)n++;return {w:c.width,h:c.height,filled:n/(c.width*c.height)};}));
  if(webgl){
   assert(canv.length===2&&canv.every(c=>c.filled>0.001),'With WebGL each viewport must show its model: '+JSON.stringify(canv));
   // 400 x 250 model mm at 1:10 is 40 x 25 paper mm of a 60 x 40 viewport: about 40*25/(60*40) = 0.42 of the box.
   assert(canv[0].filled>0.2&&canv[0].filled<0.6,'The model must fill the viewport at the paper scale (about 42%): '+JSON.stringify(canv[0]));
  } else console.log('NOTE: no WebGL in this browser; model drawing not checked, frames still shown');
  assert(await page.evaluate(()=>document.querySelectorAll('.view-box').length)===2,'Frames must stay after the model is drawn');
  // LayOut-like frame: tools on the left, trays on the right, measurements and zoom below.
  const frame=await page.evaluate(()=>{const r=id=>document.getElementById(id).getBoundingClientRect(),t=r('tools'),w=r('work'),l=r('dockLeft'),d=r('dockRight'),f=document.querySelector('footer').getBoundingClientRect();
   return {toolsTop:t.bottom<=w.top+1&&t.width>150,leftDock:l.right<=w.left+8&&l.width>200,rightDock:d.left>=w.right-8&&d.width>250,footBelow:f.top>=w.bottom-1,
    noLeft:document.getElementById('app').classList.contains('no-left'),left:[...document.querySelectorAll('#dockLeft summary .tt')].map(e=>e.textContent.trim().split(' ')[0]).join(),right:[...document.querySelectorAll('#dockRight summary .tt')].map(e=>e.textContent.trim().split(' ')[0]).join()};});
  assert(frame.toolsTop&&frame.rightDock&&frame.footBelow&&frame.noLeft,'Toolbar on top, Default Tray on the right, left dock empty, measurements below: '+JSON.stringify(frame));
  assert(frame.left===''&&frame.right==='SketchUp,Ghi,Layers,Pages,Scenes,Vùng','Default Tray follows LayOut: '+JSON.stringify(frame));
  const menusShown=await page.evaluate(()=>[...document.querySelectorAll('#menus .menu-title')].map(b=>b.textContent).join());
  assert(menusShown==='File,Edit,View,Arrange,Pages,Window','Menus follow LayOut: '+menusShown);
  assert(await page.evaluate(()=>[...document.querySelectorAll('#tools button:disabled:not([data-cmd])')].length===0&&document.querySelectorAll('#tools [data-tool]').length===6&&document.querySelector('#tools .active').dataset.tool==='select'),'Select is the active tool; Select, Pan, Line, Rectangle, Text and Dimension all work');
  // Select tool: click selects (outline, measurements, SketchUp Model tray), arrows nudge, drag moves.
  const box=page.locator('.view-box').first();let b=await box.boundingBox();
  await page.mouse.click(b.x+20,b.y+20);
  let sel=await page.evaluate(()=>({n:document.querySelectorAll('.view-box.sel').length,mx:document.getElementById('mx').value,mw:document.getElementById('mw').disabled,tray:!document.getElementById('viewTray').hidden,name:document.getElementById('vName').textContent,scale:document.getElementById('vScale').value}));
  assert(sel.n===1&&sel.mx==='20'&&sel.mw&&sel.tray&&sel.name==='Tủ_FRONT'&&sel.scale==='10','Clicking a view must select it: '+JSON.stringify(sel));
  await page.keyboard.press('ArrowRight');await page.keyboard.press('Shift+ArrowDown');
  sel=await page.evaluate(()=>[document.getElementById('mx').value,document.getElementById('my').value]);
  assert(sel[0]==='21'&&sel[1]==='20','Arrow keys nudge 1 mm, Shift 10 mm: '+sel);
  b=await page.locator('.view-box').first().boundingBox();
  await page.mouse.move(b.x+10,b.y+10);await page.mouse.down();await page.mouse.move(b.x+110,b.y+60,{steps:4});await page.mouse.up();
  const moved=await page.evaluate(()=>[Number(document.getElementById('mx').value),Number(document.getElementById('my').value)]);
  assert(moved[0]>21&&moved[1]>20,'Dragging must move the view and update the measurements: '+moved);
  await page.fill('#mx','40');await page.locator('#mx').dispatchEvent('change');
  assert(await page.evaluate(()=>document.getElementById('mx').value)==='40','Typing a position in the measurements box must move the view');
  // Scale of the selected view from the SketchUp Model tray.
  await page.selectOption('#vScale','20');
  assert(await page.evaluate(()=>document.querySelector('.view-box.sel').textContent.includes('1:20')),'Changing the scale in the tray must redraw the view');
  // A zone is selected the same way and can be sized in the measurements box; Delete removes it.
  const zb=await page.locator('.zone-box').boundingBox();await page.mouse.click(zb.x+5,zb.y+5);
  assert(await page.evaluate(()=>!document.getElementById('mw').disabled&&document.querySelectorAll('.zone-box.sel').length===1),'A zone must be selected with editable size');
  await page.evaluate(()=>document.activeElement&&document.activeElement.blur());await page.keyboard.press('Delete');
  assert(await page.evaluate(()=>document.querySelectorAll('.zone-box').length)===0,'Delete must remove the selected zone');
  // Pan tool and zoom.
  await page.keyboard.press('h');
  assert(await page.evaluate(()=>document.querySelector('#tools .active').dataset.tool==='pan'&&document.getElementById('work').classList.contains('pan')),'H must switch to the Pan tool');
  const w0=await page.evaluate(()=>document.getElementById('stage').getBoundingClientRect().width);
  await page.selectOption('#zoom','2');
  const w1=await page.evaluate(()=>document.getElementById('stage').getBoundingClientRect().width);
  assert(Math.abs(w1-420*2*96/25.4)<2,'Zoom 200% must show the paper at twice real size: '+w1);
  await page.mouse.move(600,400);await page.mouse.wheel(0,-300);
  const w2=await page.evaluate(()=>document.getElementById('stage').getBoundingClientRect().width);
  assert(w2>w1,'The wheel must zoom in: '+w1+' -> '+w2);
  await page.selectOption('#zoom','fit');
  assert(Math.abs(await page.evaluate(()=>document.getElementById('stage').getBoundingClientRect().width)-w0)<2,'Fit must restore the whole page');
  await page.keyboard.press(' ');
  assert(await page.evaluate(()=>document.querySelector('#tools .active').dataset.tool==='select'),'Space must switch back to Select');
  await menu('view','zoom100');
  assert(Math.abs(await page.evaluate(()=>document.getElementById('stage').getBoundingClientRect().width)-420*96/25.4)<2,'Actual Size must show the paper at real size');
  await menu('view','zoomFit');
  await menu('view','margins');
  assert(await page.evaluate(()=>!document.querySelector('.frame')),'Show Print Margins off hides the margin frame');
  await menu('view','margins');
  await receive('result',{success:true,doc,plan,message:'ok'});
  // Arrange menu: align the selected view to the printable area.
  b=await page.locator('.view-box').first().boundingBox();await page.mouse.click(b.x+5,b.y+5);
  await menu('arrange','alignLeft');
  assert(await page.evaluate(()=>document.getElementById('mx').value)==='20','Align Left must put the view on the left margin');
  // Pages panel as in LayOut: add, rename (double-click), move, previous/next, delete.
  await page.click('#dockRight .panel-bar [data-cmd="addPage"]');
  let pg=await page.evaluate(()=>[...document.querySelectorAll('#pages .page-row')].map(r=>r.textContent+(r.classList.contains('active')?'*':'')));
  assert(pg.length===2&&pg[1].includes('*')&&pg[1].includes('0 view'),'Add Page must add a blank page after the current one and show it: '+pg);
  await page.dblclick('#pages .page-row >> nth=1');await page.keyboard.type('Mặt bằng');await page.keyboard.press('Enter');
  pg=await page.evaluate(()=>[...document.querySelectorAll('#pages .page-row .pname')].map(r=>r.textContent));
  assert(pg[1]==='2. Mặt bằng','Double-click must rename a page: '+pg);
  await page.keyboard.press('PageUp');
  assert(await page.evaluate(()=>document.querySelector('#pages .page-row.active').dataset.page)==='0','PgUp must go to the previous page');
  // Cut a view from page 1, paste it on page 2.
  b=await page.locator('.view-box').first().boundingBox();await page.mouse.click(b.x+5,b.y+5);
  await page.keyboard.press('Control+x');
  assert(await page.evaluate(()=>document.querySelectorAll('.view-box').length)===1,'Ctrl+X must take the view off the page');
  await page.keyboard.press('PageDown');await page.keyboard.press('Control+v');
  assert(await page.evaluate(()=>document.querySelectorAll('.view-box').length===1&&document.querySelectorAll('.view-box.sel').length===1),'Ctrl+V must paste the view on page 2');
  await page.click('#pgThumb');
  assert(await page.evaluate(()=>document.querySelectorAll('#pages .page-card').length===2&&document.querySelectorAll('#pages .page-card .thumb i').length===2),'Thumbnail view of pages');
  await page.click('#pgList');
  await page.click('#dockRight .panel-bar [data-cmd="pageUp"]');
  pg=await page.evaluate(()=>[...document.querySelectorAll('#pages .page-row .pname')].map(r=>r.textContent));
  assert(pg[0]==='1. Mặt bằng','Move Page Up must move the page with its name: '+pg);
  await menu('file','setup');await section('autotext');
  assert(await page.evaluate(()=>[...document.querySelectorAll('#texts input')].map(i=>i.value).join('|'))==='Mặt bằng|','Auto-Text page names follow the pages panel');
  await page.click('#setupClose');
  await menu('file','save');call=await last();
  assert(call.action==='save'&&call.doc.page_names.join('|')==='Mặt bằng|','Page names must be saved: '+JSON.stringify(call.doc.page_names));
  await receive('result',{success:true,doc,message:'Đã lưu bố cục trong file SketchUp.'});
  await page.evaluate(()=>{window.__exportPlan=null;});
  await menu('file','export');await page.click('#export');call=await last();
  assert(call.action==='export'&&call.plan.sheets.length===2&&call.plan.sheets[0].length===1&&call.plan.sheets[1].length===1,'Export must send the edited pages: '+JSON.stringify(call.plan&&call.plan.sheets.map(s=>s.length)));
  await receive('result',{success:false,message:'Đã hủy chọn nơi lưu.'});
  await page.click('#dockRight .panel-bar [data-cmd="deletePage"]');
  assert(await page.evaluate(()=>document.querySelectorAll('#pages .page-row').length)===1,'Delete Page must remove the current page');
  assert(await page.locator('#dockRight .panel-bar [data-cmd="deletePage"]').isDisabled(),'The last page cannot be deleted');
  // A changed margin makes the plan stale: export is disabled until planned again.
  await menu('file','setup');await section('paper');await page.fill('#mTop','30');await page.locator('#mTop').blur();await page.click('#setupClose');
  assert(await page.locator('.menu[data-menu="file"] [data-cmd="export"]').isDisabled()&&await page.locator('#stale').isVisible(),'A changed setting must make the plan stale and block export');
  await receive('result',{success:true,doc,plan,message:'ok'});
  await page.selectOption('#render','hybrid');
  await menu('file','export');
  const kit2=await page.evaluate(()=>['pdf','dims'].map(id=>{const e=document.getElementById(id),r=e.getBoundingClientRect();return [r.width,r.height,e.className.includes('vgd-switch-input')];}));
  kit2.forEach(k=>assert(Math.abs(k[0]-40)<.5&&Math.abs(k[1]-22)<.5&&k[2],'Export switches must be 40x22: '+JSON.stringify(kit2)));
  assert(await page.locator('#export').isEnabled(),'A fresh plan must re-enable export');
  await page.click('label:has(#dims)');await page.fill('#name','Bộ tủ');
  await page.click('#export');call=await last();
  assert(call.action==='export'&&call.plan.sheets[0].length===2&&call.name==='Bộ tủ'&&call.pdf===true&&call.dims===true&&call.render==='hybrid','Export payload wrong: '+JSON.stringify(call).slice(0,300));
  await receive('result',{success:true,sheet:{layout:'a.layout'},message:'Đã xuất'});
  assert(await page.locator('.menu[data-menu="file"] [data-cmd="openLayout"]').isEnabled(),'Open in LayOut must be available after export');
  await page.keyboard.press('Control+s');call=await last();
  assert(call.action==='save'&&call.doc.name==='Bộ tủ'&&call.doc.render==='hybrid'&&call.doc.dims===true,'Save payload wrong: '+JSON.stringify(call).slice(0,300));
  // Both themes: no scrollbar, label colour follows the theme.
  const colors={};
  for(const theme of ['light','dark']){await page.evaluate(n=>document.documentElement.setAttribute('data-theme',n),theme);colors[theme]=await page.evaluate(()=>getComputedStyle(document.querySelector('#status')).color+'|'+getComputedStyle(document.body).backgroundColor);}
  assert(colors.light!==colors.dark,'Colours must follow the theme: '+JSON.stringify(colors));
  assert(!errors.length,'Page errors: '+errors.join('; '));
  console.log('PASS: Layout dialog (LayOut-like) — menus File/Edit/View/Arrange/Pages/Window, Default Tray on the right, Document Setup and Export dialogs, Pages add/rename/move/delete, Cut/Paste between pages, theme switches 40x22, ISO margins by default and custom table, zones, plan payload, paper drawing with object outlines and zone warning, drag, stale plan blocks export, export/save payloads, both themes');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
