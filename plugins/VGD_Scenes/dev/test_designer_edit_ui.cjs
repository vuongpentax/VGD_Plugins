// Layout: editing views as in LayOut — corner handles resize the frame, double-click changes the scene, Undo/Redo.
const path=require('path'),{pathToFileURL}=require('url');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const assert=(ok,text)=>{if(!ok)throw Error(text);};
(async()=>{
 const browser=await chromium.launch({headless:true,...(process.env.VGD_BROWSER_EXECUTABLE ? {executablePath:process.env.VGD_BROWSER_EXECUTABLE} : {})});
 try{
  const page=await browser.newPage({viewport:{width:1180,height:760}});page.setDefaultTimeout(7000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(()=>{window.calls=[];window.sketchup={ready(){},action:payload=>calls.push(JSON.parse(payload))};});
  await page.goto(pathToFileURL(path.resolve(__dirname,'../runtime/vgd_scenes/designer/designer.html')).href);
  const papers={A4_L:[297,210],A4_P:[210,297],A3_L:[420,297],A3_P:[297,420],A2_L:[594,420],A2_P:[420,594],A1_L:[841,594],A1_P:[594,841]};
  const doc={v:1,paper:'A3_L',margins:{top:10,bottom:10,left:20,right:10},scale_set:'practical',one_per_sheet:false,zones:[{name:'Khung tên',x:300,y:220,w:100,h:60}],ids:['101','102'],project:'',page_names:[],name:'',pdf:true,dims:false,render:'vector'};
  const entry=(id,label,x,y)=>({id,name:label,label,role:'VIEW',scale:10,x,y,w:120,h:80,sheet:1,extent_mm:[400,250]});
  const plan={paper:'A3_L',denominator:10,sheets:[[entry('101','Tủ_FRONT',30,20),entry('102','Tủ_TOP',170,20)]],warnings:[],pad_model_mm:450,texts:[],typed_names:[]};
  const state={model:'m1',title:'t',doc,scenes:[{id:'101',name:'Tủ_FRONT'},{id:'102',name:'Tủ_TOP'},{id:'103',name:'Tủ_LEFT'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:false,save_reminder:'',plan:null,plan_warning:null};
  const receive=(event,data)=>page.evaluate(([e,d])=>VGDDesigner.receive(e,d),[event,data]);
  const measure=()=>page.evaluate(()=>['mx','my','mw','mh'].map(id=>Number(document.getElementById(id).value)));
  const k=()=>page.evaluate(()=>document.getElementById('stage').getBoundingClientRect().width/420);
  await receive('state',state);
  await receive('result',{success:true,doc,plan,message:'Đã dàn 2 view lên 1 trang.'});
  const undo=page.locator('.menu[data-menu="edit"] [data-cmd="undo"]');
  // Select: four corner handles appear on the selection.
  let b=await page.locator('.view-box').first().boundingBox();await page.mouse.click(b.x+30,b.y+30);
  assert(await page.locator('.view-box.sel .handle').count()===4,'The selected view must show four corner handles');
  // Drag the bottom-right handle: the frame grows, the top-left corner stays.
  const scale=await k();let h=await page.locator('.view-box.sel .handle.se').boundingBox();
  await page.mouse.move(h.x+4,h.y+4);await page.mouse.down();await page.mouse.move(h.x+4+20*scale,h.y+4+10*scale,{steps:4});await page.mouse.up();
  let m=await measure();
  assert(Math.abs(m[0]-30)<0.2&&Math.abs(m[1]-20)<0.2&&Math.abs(m[2]-140)<1&&Math.abs(m[3]-90)<1,'SE handle must grow the frame from its top-left corner: '+m);
  assert(await page.locator('#unsaved').isVisible(),'Resizing is an unsaved hand edit');
  // Shrink below the object (40 x 25 mm at 1:10): warned that LayOut will crop.
  h=await page.locator('.view-box.sel .handle.nw').boundingBox();
  await page.mouse.move(h.x+4,h.y+4);await page.mouse.down();await page.mouse.move(h.x+4+120*scale,h.y+4+75*scale,{steps:4});await page.mouse.up();
  m=await measure();
  assert(m[2]<40&&m[3]<25&&m[2]>=10&&m[3]>=10,'NW handle shrinks down to the 10 mm minimum: '+m);
  assert(await page.evaluate(()=>document.getElementById('status').textContent.includes('bị cắt')),'A frame smaller than the object must warn about cropping');
  // Undo twice brings back the first size, then the auto layout; Redo goes forward again.
  await page.keyboard.press('Control+z');
  await page.locator('.view-box').first().click({position:{x:5,y:5}});m=await measure();
  assert(Math.abs(m[2]-140)<1,'Undo must restore the previous frame: '+m);
  await page.keyboard.press('Control+z');
  await page.locator('.view-box').first().click({position:{x:5,y:5}});m=await measure();
  assert(Math.abs(m[2]-120)<0.1&&await undo.isEnabled(),'Undo back to the auto layout (which itself can be undone): '+m);
  await page.keyboard.press('Control+y');
  await page.locator('.view-box').first().click({position:{x:5,y:5}});m=await measure();
  assert(Math.abs(m[2]-140)<1,'Redo must go forward again: '+m);
  // Zones get handles too.
  b=await page.locator('.zone-box').boundingBox();await page.mouse.click(b.x+10,b.y+10);
  h=await page.locator('.zone-box.sel .handle.sw').boundingBox();
  await page.mouse.move(h.x+4,h.y+4);await page.mouse.down();await page.mouse.move(h.x+4-30*scale,h.y+4,{steps:3});await page.mouse.up();
  m=await measure();
  assert(Math.abs(m[0]-270)<1&&Math.abs(m[2]-130)<1&&await page.locator('#stale').isVisible(),'A zone resizes from its handle and marks the layout stale: '+m);
  await page.keyboard.press('Control+z');
  assert(await page.evaluate(()=>document.querySelector('#zones .zone input[type=number]').value)==='300','Undo restores the zone');
  // Double-click a view: choose another scene; scenes already on the drawing are not offered.
  await page.locator('.view-box').first().dblclick({position:{x:8,y:8}});
  assert(await page.locator('#sceneDlg').isVisible(),'Double-click must open the scene choice');
  const offered=await page.evaluate(()=>[...document.getElementById('swapScene').options].map(o=>o.value).join());
  assert(offered==='101,103','Only this view\'s scene and scenes not on the drawing are offered: '+offered);
  await page.selectOption('#swapScene','103');await page.click('#swapOk');
  const ask=await page.evaluate(()=>calls.filter(c=>c.action==='item').at(-1));
  assert(ask&&ask.id==='103','The dialog must ask Ruby for the scene data: '+JSON.stringify(ask));
  await receive('result',{success:true,item:{id:'103',name:'Tủ_LEFT',role:'VIEW',label:'Tủ_LEFT',extent_mm:[600,800]},message:'Đã đổi scene của view.'});
  const swapped=await page.evaluate(()=>({text:document.querySelector('.view-box').textContent,sel:document.getElementById('vName').textContent,w:document.getElementById('mw').value}));
  assert(swapped.text.startsWith('Tủ_LEFT')&&swapped.sel==='Tủ_LEFT'&&Math.abs(Number(swapped.w)-140)<1,'The frame shows the new scene at the same size: '+JSON.stringify(swapped));
  await page.click('#plan');
  assert(await page.locator('#replanDlg').isVisible(),'After hand edits an auto layout asks first');
  await page.click('#replanCancel');
  await page.keyboard.press('Control+z');
  assert(await page.evaluate(()=>document.querySelector('.view-box').textContent.startsWith('Tủ_FRONT')),'Undo brings the old scene back');
  assert(!errors.length,'Page errors: '+errors.join('; '));
  console.log('PASS: Layout view edits — corner handles resize views and zones (opposite corner fixed, 10 mm minimum, crop warning), Undo/Redo with Ctrl+Z/Ctrl+Y, double-click changes the scene of a frame');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
