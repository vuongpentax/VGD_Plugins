// Layout: layers (show/hide, lock, add, delete) and the colour and size of text, dimensions and captions.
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
  const layers=[{id:'views',name:'Views',visible:true,locked:false},{id:'captions',name:'Chú thích view',visible:true,locked:false},{id:'dims',name:'Dim',visible:true,locked:false},{id:'texts',name:'Text',visible:true,locked:false}];
  const entry={id:'101',name:'TOP',label:'TOP',role:'VIEW',scale:10,x:30,y:20,w:120,h:80,sheet:1,extent_mm:[800,500],caption:'Mặt bằng',show_scale:true,layer:'views',cap_layer:'captions',cap_color:'#000000',cap_size:10};
  const text={id:'n1',type:'text',x:200,y:40,text:'Ghi chú đỏ',size:12,color:'#ff0000',layer:'texts'};
  const dim={id:'n2',type:'dim',x1:50,y1:150,x2:150,y2:150,offset:10,scale:10,color:'#0000ff',size:6,weight:1,layer:'dims'};
  const plan={paper:'A3_L',denominator:10,sheets:[[entry]],items:[[text,dim]],layers,warnings:[],pad_model_mm:450,texts:[{page_name:'T'}],typed_names:['T1']};
  const state={model:'m1',title:'Nhà A',doc,scenes:[{id:'101',name:'TOP'}],papers,presets:{iso:{top:10,bottom:10,left:20,right:10}},needs_save:false,save_reminder:'',plan,plan_warning:null};
  await page.evaluate(([e,d])=>VGDDesigner.receive(e,d),['state',state]);
  const at=async(x,y)=>page.evaluate(([x,y])=>{const r=document.getElementById('stage').getBoundingClientRect(),k=r.width/420;return [r.left+x*k,r.top+y*k];},[x,y]);
  const exported=async()=>{await page.evaluate(()=>{calls.length=0;});await page.click('.menu[data-menu="file"] .menu-title');await page.click('.menu[data-menu="file"] [data-cmd="export"]');await page.click('#export');const sent=await page.evaluate(()=>calls.filter(c=>c.action==='export').at(-1));await page.evaluate(()=>VGDDesigner.receive('result',{success:true,message:'ok'}));return sent;};
  const rows=()=>page.evaluate(()=>[...document.querySelectorAll('#layerList .layer-row')].map(r=>r.querySelector('input').value+':'+r.querySelector('small').textContent).join('|'));

  // The Layers panel lists the layers with how many things each holds on this page; looks come from the notes.
  assert(await rows()==='Views:1|Chú thích view:1|Dim:1|Text:1','Layers panel: '+await rows());
  const look=await page.evaluate(()=>({text:getComputedStyle(document.querySelector('.note-box')).color,size:getComputedStyle(document.querySelector('.note-box')).fontSize,dim:document.querySelector('.dims g').getAttribute('style'),dimSize:document.querySelector('.dims text').style.fontSize}));
  assert(look.text==='rgb(255, 0, 0)'&&look.dim.includes('--dc:#0000ff')&&parseFloat(look.dimSize)>2&&parseFloat(look.dimSize)<2.2,'Note and dimension show their colour and size: '+JSON.stringify(look));

  // Hide a layer: its things are not drawn; Undo brings them back; the export carries the flag.
  await page.click('#layerList [data-layer="texts"] [data-eye]');
  assert(await page.locator('.note-box').count()===0&&await page.locator('.dims g').count()===1,'Hiding Text hides the note only');
  let out=await exported();
  assert(out.plan.layers.find(l=>l.id==='texts').visible===false&&out.plan.items[0].length===2,'The export carries the hidden flag and keeps the note');
  await page.keyboard.press('Control+z');
  assert(await page.locator('.note-box').count()===1,'Undo shows the layer again');

  // Lock a layer: its things cannot be picked.
  await page.click('#layerList [data-layer="dims"] [data-lock]');
  let p=await at(100,160);await page.mouse.click(p[0],p[1]);
  assert(await page.locator('#dimTray').isHidden(),'A dimension on a locked layer cannot be picked');
  await page.click('#layerList [data-layer="dims"] [data-lock]');
  p=await at(100,160);await page.mouse.click(p[0],p[1]);
  assert(await page.locator('#dimTray').isVisible()&&await page.inputValue('#dColor')==='#0000ff'&&await page.inputValue('#dSize')==='6'&&await page.inputValue('#dWeight')==='1','Unlocked, the dimension is picked and its look is shown');

  // Change the look of the dimension and the text.
  await page.fill('#dColor','#00aa00');await page.fill('#dSize','4.5');await page.locator('#dSize').blur();await page.fill('#dWeight','0.25');await page.locator('#dWeight').blur();
  out=await exported();let d=out.plan.items[0].find(i=>i.type==='dim');
  assert(d.color==='#00aa00'&&d.size===4.5&&d.weight===0.25,'Dimension colour, number size and weight are saved: '+JSON.stringify(d));
  await page.locator('.note-box').click();
  await page.fill('#nColor','#112233');await page.fill('#nSize','20');await page.locator('#nSize').blur();
  out=await exported();let t=out.plan.items[0].find(i=>i.type==='text');
  assert(t.color==='#112233'&&t.size===20,'Text colour and size are saved: '+JSON.stringify(t));

  // Caption of a view: colour, size and layer.
  let b=await page.locator('.view-box').first().boundingBox();await page.mouse.click(b.x+30,b.y+30);
  await page.fill('#vCapColor','#0000ff');await page.fill('#vCapSize','14');await page.locator('#vCapSize').blur();
  const cap=await page.evaluate(()=>{const c=document.querySelector('.cap-box');return [getComputedStyle(c).color,c.style.fontSize];});
  assert(cap[0]==='rgb(0, 0, 255)'&&parseFloat(cap[1])>0,'Caption colour and size: '+cap);

  // Add a layer, move the note to it, hide the layer, then delete it: the note goes back to the first layer.
  await page.click('#layerAdd');
  assert((await rows()).split('|').length===5,'A fifth layer is added');
  await page.locator('.note-box').click();
  const newId=await page.evaluate(()=>[...document.querySelectorAll('#nLayer option')].at(-1).value);
  await page.selectOption('#nLayer',newId);
  assert((await rows()).endsWith('Layer 5:1'),'The note is counted on the new layer: '+await rows());
  await page.click('#layerList [data-layer="'+newId+'"] [data-eye]');
  assert(await page.locator('.note-box').count()===0&&await page.locator('#textTray').isHidden(),'Hiding the layer hides the note and lets go of its selection');
  await page.click('#layerList [data-layer="'+newId+'"] [data-eye]');
  await page.click('#layerList [data-layer="'+newId+'"] input');
  await page.click('#layerDel');
  out=await exported();t=out.plan.items[0].find(i=>i.type==='text');
  assert(out.plan.layers.length===4&&t.layer==='views','Deleting a layer moves its things to the first layer: '+JSON.stringify(t));
  assert(errors.length===0,'No script errors: '+errors.join(' | '));
  console.log('PASS: Layout layers — panel with counts, hide and lock, add and delete, colour and size of text, dimensions and captions, layer of each thing, export payload, Undo');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
