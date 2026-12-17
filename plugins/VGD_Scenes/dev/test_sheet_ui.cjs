const path=require('path'),{pathToFileURL}=require('url');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const assert=(ok,text)=>{if(!ok)throw Error(text);};
(async()=>{
 const browser=await chromium.launch({headless:true,ignoreDefaultArgs:['--hide-scrollbars'],...(process.env.VGD_BROWSER_EXECUTABLE ? {executablePath:process.env.VGD_BROWSER_EXECUTABLE} : {})});
 try{
  const page=await browser.newPage({viewport:{width:640,height:780}});page.setDefaultTimeout(7000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(()=>{window.calls=[];window.sketchup={ready:()=>calls.push({action:'ready'}),action:payload=>calls.push(JSON.parse(payload))};});
  await page.goto(pathToFileURL(path.resolve(__dirname,'../runtime/vgd_scenes/dialog.html')).href);
  const settings={project:'',template:'<OBJECT>_<VIEW>',views:['ISO','TOP'],axis_mode:'local',grouping:'combined',isolate:true,width:1920,height:1080,margin:10,grid:'thirds',format:'png',transparent:false,paper:'A3_L',section_axis:'Y',section_percent:50,section_offset:0,section_flip:false,section_name:'A-A',normal_x:0,normal_y:1,normal_z:0,ratio_locked:false,export_scale:1,date_folder:false};
  const scenes=[{id:'101',name:'Scene A',owned:true,kind:'ISO',selected:true},{id:'102',name:'Scene B',owned:true,kind:'TOP'}];
  const state={model:'model-a',title:'VGD test',selection:1,editing:false,busy:false,grid_active:false,settings,scenes,camera:{eye_z_mm:1500,perspective:true,supported:true},frame_cleanup:{count:0,restore:false}};
  const receive=(event,data)=>page.evaluate(([event,data])=>VGDScenes.receive(event,data),[event,data]);
  const last=()=>page.evaluate(()=>calls.filter(c=>c.action!=='refresh').at(-1));
  await receive('state',state);
  await page.click('[data-tab="scenes"]');await page.locator('.scene-row').first().locator('input[type=checkbox]').check();
  await page.click('[data-tab="sheet"]');
  const kit=await page.evaluate(()=>{const sw=document.getElementById('sheetOnePer'),r=sw.getBoundingClientRect(),main=document.querySelector('main'),c=getComputedStyle(main);
   return {w:r.width,h:r.height,checked:sw.checked,cls:sw.className,dur:getComputedStyle(sw).transitionDuration,labelFor:!!sw.closest('label'),bar:main.offsetWidth-main.clientWidth-parseFloat(c.borderLeftWidth)-parseFloat(c.borderRightWidth)};});
  assert(Math.abs(kit.w-40)<.5&&Math.abs(kit.h-22)<.5&&kit.cls.includes('vgd-switch-input'),'One-per-sheet option must be a 40x22 standard switch: '+JSON.stringify(kit));
  assert(kit.checked===false&&kit.labelFor,'Option must start off and sit inside its label: '+JSON.stringify(kit));
  assert(/^0\.18s(, 0\.18s)*$/.test(kit.dur)&&kit.bar===0,'Switch must animate 180ms and the tab must have no vertical scrollbar: '+JSON.stringify(kit));
  await page.click('#sheetPlan');let call=await last();
  assert(call.action==='sheetPlan'&&call.one_per_sheet===false,'Plan payload must carry one_per_sheet=false when off: '+JSON.stringify(call));
  await receive('state',state);
  await page.click('label:has(#sheetOnePer)');
  assert(await page.locator('#sheetOnePer').isChecked(),'Clicking the label must toggle the switch');
  await page.click('#sheetPlan');call=await last();
  assert(call.action==='sheetPlan'&&call.one_per_sheet===true,'Plan payload must carry one_per_sheet=true when on: '+JSON.stringify(call));
  const dims=await page.evaluate(()=>{const d=document.getElementById('sheetDims'),r=d.getBoundingClientRect();return {w:r.width,h:r.height,checked:d.checked,cls:d.className};});
  assert(Math.abs(dims.w-40)<.5&&Math.abs(dims.h-22)<.5&&dims.cls.includes('vgd-switch-input')&&dims.checked===false,'LayOut dimension option must be an off 40x22 switch: '+JSON.stringify(dims));
  await page.click('label:has(#sheetDims)');
  assert(await page.evaluate(()=>document.getElementById('sheetDims').checked),'Clicking the dimension label must toggle it');
  await page.click('label:has(#sheetDims)');
  const free=await page.evaluate(()=>['sheetReserveTop','sheetReserve','sheetReserveLeft','sheetReserveRight'].map(id=>{const e=document.getElementById(id);return [e.value,e.min,e.max,e.type];}));
  assert(free.every(f=>f[0]==='0'&&f[1]==='0'&&f[2]==='300'&&f[3]==='number'),'Four free-space fields (0-300 mm, default 0) expected: '+JSON.stringify(free));
  assert(await page.evaluate(()=>[...document.getElementById('sheetRender').options].map(o=>o.value).join()==='vector,hybrid,raster'&&document.getElementById('sheetRender').value==='vector'),'Render select must offer vector,hybrid,raster with vector first');
  await page.fill('#sheetReserveTop','30');await page.fill('#sheetReserve','40');await page.fill('#sheetReserveLeft','20');await page.fill('#sheetReserveRight','50');
  await receive('state',state);await page.click('#sheetPlan');call=await last();
  assert(call.reserve_top_mm===30&&call.reserve_bottom_mm===40&&call.reserve_left_mm===20&&call.reserve_right_mm===50,'Plan payload must carry the four free-space values: '+JSON.stringify(call));
  await page.evaluate(()=>VGDScenes.receive('result',{success:true,plan:{paper:'A3_L',denominator:20,margin_mm:15,reserve_top_mm:30,reserve_bottom_mm:40,reserve_left_mm:20,reserve_right_mm:50,sheets:[[]],warnings:[],area:[35,45,335,197],pad_model_mm:450},message:'ok'}));
  const bands=await page.evaluate(()=>[...document.querySelectorAll('#sheetStage .reserve')].map(b=>({s:b.style.cssText})));
  assert(bands.length===4,'One band per side expected in the preview: '+JSON.stringify(bands));
  const colors={};
  for(const theme of ['light','dark']){
   await page.evaluate(name=>document.documentElement.setAttribute('data-theme',name),theme);
   const bar=await page.evaluate(()=>{const m=document.querySelector('main'),c=getComputedStyle(m);return m.offsetWidth-m.clientWidth-parseFloat(c.borderLeftWidth)-parseFloat(c.borderRightWidth);});
   assert(bar===0,'No vertical scrollbar in '+theme+' theme');
   colors[theme]=await page.evaluate(()=>getComputedStyle(document.querySelector('label:has(#sheetOnePer)')).color);
  }
  assert(colors.light!==colors.dark,'Label colour must follow the theme: '+JSON.stringify(colors));
  assert(!errors.length,'Page errors: '+errors.join('; '));
  console.log('PASS: sheet tab option "Mỗi view một trang" is a 40x22 off-by-default switch with label, 180ms, no vertical scrollbar in both themes, payload carries one_per_sheet; dimension option is an off 40x22 switch');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
