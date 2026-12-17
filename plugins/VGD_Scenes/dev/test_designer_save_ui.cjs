// Layout: saved pages come back on opening; a new auto layout asks before dropping hand edits; Save carries the pages.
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
  const doc={v:1,paper:'A3_L',margins:{top:10,bottom:10,left:20,right:10},scale_set:'practical',one_per_sheet:false,zones:[],ids:['101','102'],project:'',page_names:['Mặt đứng',''],name:'',pdf:true,dims:false,render:'vector'};
  const entry=(id,label,x,y,sheet)=>({id,name:label,label,role:'VIEW',scale:10,x,y,w:60,h:40,sheet,extent_mm:[400,250]});
  const plan={paper:'A3_L',denominator:10,sheets:[[entry('101','Tủ_FRONT',30,10,1)],[entry('102','Tủ_TOP',40,40,2)]],warnings:[],pad_model_mm:450,texts:[{page_name:'Mặt đứng'},{page_name:'Tủ'}],typed_names:['Mặt đứng','']};
  const state=extra=>({model:'m1',title:'t',doc,scenes:[{id:'101',name:'Tủ_FRONT'},{id:'102',name:'Tủ_TOP'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:false,save_reminder:'',...extra});
  const receive=(event,data)=>page.evaluate(([e,d])=>VGDDesigner.receive(e,d),[event,data]);
  const calls=action=>page.evaluate(a=>calls.filter(c=>c.action===a),action);
  // Opening with saved pages shows them as saved.
  await receive('state',state({plan,plan_warning:null}));
  const shown=await page.evaluate(()=>({rows:[...document.querySelectorAll('#pages .page-row .pname')].map(e=>e.textContent),unsaved:!document.getElementById('unsaved').hidden,status:document.getElementById('status').textContent,views:document.querySelectorAll('.view-box').length}));
  assert(shown.rows.join('|')==='1. Mặt đứng|2. Tủ'&&!shown.unsaved&&shown.status.includes('bố cục đã lưu')&&shown.views===1,'Saved pages must open as they were saved: '+JSON.stringify(shown));
  // Saved pages may hold hand edits: a new auto layout asks first; Cancel keeps everything.
  await page.click('#plan');
  assert(await page.locator('#replanDlg').isVisible()&&(await calls('plan')).length===0,'Auto layout over saved pages must ask first');
  await page.click('#replanCancel');
  assert(await page.locator('#replanDlg').isHidden()&&(await calls('plan')).length===0,'Cancel must keep the pages');
  // A hand edit shows "Chưa lưu"; Save sends the pages as they are.
  const b=await page.locator('.view-box').first().boundingBox();await page.mouse.click(b.x+5,b.y+5);await page.keyboard.press('ArrowRight');
  assert(await page.locator('#unsaved').isVisible(),'A hand edit must show the unsaved mark');
  await page.keyboard.press('Control+s');
  const save=(await calls('save')).at(-1);
  assert(save&&save.plan&&save.plan.sheets.length===2&&save.plan.sheets[0][0].x===31&&save.doc.page_names[0]==='Mặt đứng','Save must carry the pages with the hand edit: '+JSON.stringify(save&&save.plan&&save.plan.sheets));
  await receive('result',{success:true,saved:true,message:'Đã lưu bố cục 2 trang trong file SketchUp.'});
  assert(await page.locator('#unsaved').isHidden(),'A successful save clears the unsaved mark');
  // Confirming runs the auto layout; a fresh auto layout has no hand edits, so the next one does not ask.
  await page.click('#plan');await page.click('#replanOk');
  assert((await calls('plan')).length===1&&await page.locator('#replanDlg').isHidden(),'Confirming must run the auto layout');
  await receive('result',{success:true,doc,plan:{...plan,sheets:[[entry('101','Tủ_FRONT',20,10,1),entry('102','Tủ_TOP',100,10,1)]]},message:'Đã dàn 2 view lên 1 trang.'});
  assert(await page.locator('#unsaved').isVisible(),'A new auto layout is not saved yet');
  await page.click('#plan');
  assert(await page.locator('#replanDlg').isHidden()&&(await calls('plan')).length===2,'Without hand edits the auto layout runs at once');
  await receive('result',{success:false,message:'x'});
  // Saved pages that no longer match the scenes: a clear message, no pages.
  await receive('state',state({plan:null,plan_warning:'Bố cục đã lưu không mở được (Scene không còn tồn tại.). Hãy dàn tự động lại.'}));
  const gone=await page.evaluate(()=>({rows:document.querySelectorAll('#pages .page-row').length,err:document.getElementById('status').classList.contains('error'),text:document.getElementById('status').textContent}));
  assert(gone.rows===0&&gone.err&&gone.text.includes('dàn tự động lại'),'Unusable saved pages must be reported: '+JSON.stringify(gone));
  assert(!errors.length,'Page errors: '+errors.join('; '));
  console.log('PASS: Layout save — saved pages reopen with their names, unsaved mark, Save carries hand-edited pages, auto layout asks before dropping hand edits (Cancel keeps them), unusable saved pages reported');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
