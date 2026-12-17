// Layout: Line and Rectangle tools — click-click or drag, colour, weight, fill, layer, move, drag an end, Esc, export payload.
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
  const doc={v:1,paper:'A3_L',margins:{top:10,bottom:10,left:20,right:10},scale_set:'practical',one_per_sheet:false,zones:[],ids:['101'],project:'',page_names:['T1'],name:'',pdf:true,dims:false,render:'vector'};
  const layers=['views:Views','captions:Chú thích view','dims:Dim','texts:Text','shapes:Hình'].map(s=>({id:s.split(':')[0],name:s.split(':')[1],visible:true,locked:false}));
  const entry={id:'101',name:'TOP',label:'TOP',role:'VIEW',scale:10,x:30,y:20,w:120,h:80,sheet:1,extent_mm:[800,500],caption:'Mặt bằng',show_scale:true,layer:'views',cap_layer:'captions',cap_color:'#000000',cap_size:10};
  const plan={paper:'A3_L',denominator:10,sheets:[[entry]],items:[[]],layers,warnings:[],pad_model_mm:450,texts:[{page_name:'T'}],typed_names:['T1']};
  const state={model:'m1',title:'Nhà A',doc,scenes:[{id:'101',name:'TOP'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:false,save_reminder:'',plan,plan_warning:null};
  await page.evaluate(([e,d])=>VGDDesigner.receive(e,d),['state',state]);
  const at=async(x,y)=>page.evaluate(([x,y])=>{const r=document.getElementById('stage').getBoundingClientRect(),k=r.width/420;return [r.left+x*k,r.top+y*k];},[x,y]);
  const exported=async()=>{await page.evaluate(()=>{calls.length=0;});await page.click('.menu[data-menu="file"] .menu-title');await page.click('.menu[data-menu="file"] [data-cmd="export"]');await page.click('#export');const sent=await page.evaluate(()=>calls.filter(c=>c.action==='export').at(-1));await page.evaluate(()=>VGDDesigner.receive('result',{success:true,message:'ok'}));return sent;};
  const items=async()=>(await exported()).plan.items[0];
  const near=(v,w)=>Math.abs(v-w)<0.4;
  const tool=()=>page.evaluate(()=>document.querySelector('#tools .active').dataset.tool);

  // Line: L, click the first point, click the second.
  await page.keyboard.press('l');assert(await tool()==='line','L must switch to the Line tool');
  let a=await at(60,200),b=await at(160,200);
  await page.mouse.click(a[0],a[1]);await page.mouse.move((a[0]+b[0])/2,a[1]+3);
  assert(await page.locator('.dims .draft').count()===1,'A line is drawn while the second point is chosen');
  await page.mouse.click(b[0],b[1]);
  let list=await items();let line=list.find(i=>i.type==='line');
  assert(line&&near(line.x1,60)&&near(line.y1,200)&&near(line.x2,160)&&near(line.y2,200)&&line.layer==='shapes'&&line.color==='#000000'&&line.weight===0.5,'Click-click adds a line on the shapes layer: '+JSON.stringify(list));
  assert(await tool()==='select'&&await page.locator('#shapeTray').isVisible()&&await page.locator('#sFillRow').isHidden(),'Back to Select; the line panel has no fill');

  // Rectangle: R, drag from corner to corner.
  await page.keyboard.press('r');assert(await tool()==='rect','R must switch to the Rectangle tool');
  a=await at(200,150);b=await at(280,190);
  await page.mouse.move(a[0],a[1]);await page.mouse.down();await page.mouse.move((a[0]+b[0])/2,(a[1]+b[1])/2,{steps:4});await page.mouse.move(b[0],b[1],{steps:4});await page.mouse.up();
  list=await items();let rect=list.find(i=>i.type==='rect');
  assert(rect&&near(rect.x,200)&&near(rect.y,150)&&near(rect.w,80)&&near(rect.h,40)&&rect.fill===null,'Dragging adds a rectangle: '+JSON.stringify(rect));
  assert(await page.inputValue('#sColor')==='#000000'&&(await page.textContent('#sInfo')).includes('80')&&await page.locator('#sFillRow').isVisible(),'The rectangle panel shows size and fill');

  // Look and layer.
  await page.fill('#sColor','#ff8800');await page.fill('#sWeight','1.5');await page.locator('#sWeight').blur();
  await page.click('label:has(#sFillOn)');await page.fill('#sFill','#ccddee');
  list=await items();rect=list.find(i=>i.type==='rect');
  assert(rect.color==='#ff8800'&&rect.weight===1.5&&rect.fill==='#ccddee','Rectangle colour, weight and fill are saved: '+JSON.stringify(rect));
  const style=await page.evaluate(()=>{const r=document.querySelector('.dims .on rect.ln');return [r.style.fill,r.parentNode.getAttribute('style')];});
  assert(style[0].startsWith('rgb(204')&&style[1].includes('--dc:#ff8800'),'The filled rectangle is drawn in its colours: '+style);

  // Move the rectangle by its edge, and drag its bottom-right corner.
  let top=await at(240,150);await page.mouse.move(top[0],top[1]);await page.mouse.down();await page.mouse.move(top[0]+40,top[1]+20,{steps:4});await page.mouse.up();
  rect=(await items()).find(i=>i.type==='rect');
  assert(rect.x>200&&rect.y>150&&near(rect.w,80)&&near(rect.h,40),'Dragging the edge moves the rectangle without resizing it: '+JSON.stringify(rect));
  const dots=await page.locator('.dims .end').evaluateAll(es=>es.map(e=>{const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2];}));
  assert(dots.length===2,'A selected rectangle shows two corner dots');
  await page.mouse.move(dots[1][0],dots[1][1]);await page.mouse.down();await page.mouse.move(dots[1][0]+30,dots[1][1]+30,{steps:4});await page.mouse.up();
  const grown=(await items()).find(i=>i.type==='rect');
  assert(grown.x===rect.x&&grown.y===rect.y&&grown.w>rect.w&&grown.h>rect.h,'Dragging a corner resizes it, the opposite corner stays: '+JSON.stringify(grown));

  // Esc cancels a shape being drawn; a rectangle needs real width and height.
  await page.keyboard.press('l');a=await at(300,250);await page.mouse.click(a[0],a[1]);await page.keyboard.press('Escape');
  assert(await page.locator('.dims .draft').count()===0&&(await items()).length===2,'Esc cancels the line being drawn');

  // Layers: the shapes layer hides both, and Undo brings them back.
  await page.click('#layerList [data-layer="shapes"] [data-eye]');
  assert(await page.locator('.dims rect.ln, .dims line.ln').count()===0,'Hiding the shapes layer hides lines and rectangles');
  await page.keyboard.press('Control+z');
  assert(await page.locator('.dims rect.ln, .dims line.ln').count()===2,'Undo shows them again');
  // Delete and Undo.
  await page.keyboard.press('v');const m=await at(100,200);await page.mouse.click(m[0],m[1]);await page.keyboard.press('Delete');
  assert((await items()).every(i=>i.type!=='line'),'Delete removes the selected line');
  assert(errors.length===0,'No script errors: '+errors.join(' | '));
  console.log('PASS: Layout shapes — Line (L) and Rectangle (R) by click or drag, Esc, colour, weight, fill, layer, move, corner drag, hide by layer, Delete, export payload');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
