// Test giao diện: hai cột Cao độ gốc trục (từ cốt 0 và từ sàn tầng) của Bảng khối lượng: hiện trong Chọn cột (mặc định ẩn), số âm, ô trống, đổi đơn vị, xuất.
// Dữ liệu cao độ do Ruby tính (core/table.rb, test dev/test_build.rb); ở đây chỉ kiểm tra phần hiển thị và xuất.
// Chạy: node dev/test_ui_elevation.cjs (đặt VGD_PLAYWRIGHT_MODULE nếu cần; cần ruby để lấy dữ liệu thật)
const fs=require('fs'),path=require('path'),{pathToFileURL}=require('url'),{execFileSync}=require('child_process');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
let failed=0;
const ok=(cond,msg)=>{console.log((cond?'PASS  ':'FAIL  ')+msg);if(!cond){failed++;process.exitCode=1;}};
const F=JSON.parse(execFileSync('ruby',[path.resolve(__dirname,'ui_fixture.rb')],{encoding:'utf8'}));
const presets=JSON.parse(fs.readFileSync(path.resolve(__dirname,'../runtime/vgd_bim/config/presets.json'),'utf8'));
const NAMES=['Tủ bếp dưới','Tủ bếp trên','Bàn ăn'];
const config=(mode,o={},excluded=[],file='C:\\data\\a_VGD_BIM')=>({mode,version:'1.1.0',language:'vi',file,app:{settings:{language:'vi',exclude_words:'tay nắm, handle',exclude_tags:excluded},dir:file,dir_exists:true,saved:true},preset_info:F.preset_info,table:{columns:F.columns,presets:F.presets,view:{}},fields:F.fields,categories:F.categories,units:F.units,methods:F.methods,presets,locale:F.vi,vi_en:null,scan_options:{scope:'model',faces:true},...o});
const rows=()=>NAMES.map((n,i)=>({index:i,entity_type:'Nhóm',definition:'Cabinet',name:n,description:i===0?'Mô tả cũ':'',lenX:1200,lenY:600,lenZ:800,areaXZ:0.96,areaXY:0.72,areaFace:2.1,areaProjected:1.5,volume:0.5,ifc:'',tag:'',tag_group:'Phần thô',material:'',status:'new',owner:'',url:'',size:'',price:null,total:null,locked:false,quantity:1,parents:[],parent:'',pid:900+i,has_image:false,image_stamp:0,image_url:null}));
const table=(o={})=>({columns:F.columns,presets:F.presets,groups:F.groups,statuses:F.statuses,options:{zoom:true,isolate:false,deep:false,projected:false,isolating:false},rows:rows(),selected:[],hint:null,view:{},choices:{tags:[],materials:[],model_tags:['Cửa','Tường','Rèm'],suggest:{name:['Tủ bếp dưới','Bàn ăn đôi'],description:['Giao tuần sau']}},...o});
(async()=>{
 const browser=await chromium.launch({headless:true,channel:process.env.VGD_BROWSER_CHANNEL||undefined,ignoreDefaultArgs:['--hide-scrollbars']});
 try{
  const page=await browser.newPage({viewport:{width:1100,height:800}}),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(()=>{try{localStorage.setItem('vgd.bim.tools.open',JSON.stringify({export:true,table:true,data:true,site:true,check:true}));}catch(_){}/* mọi nhóm menu Công cụ mở sẵn để test bấm thẳng; mặc định gập kiểm riêng */window.calls=[];window.sketchup=new Proxy({}, {get:(_,name)=>(...args)=>window.calls.push({name,args})})});
  await page.goto(pathToFileURL(path.resolve(__dirname,'../runtime/vgd_bim/html/index.html')).href);
  const receive=(event,data)=>page.evaluate(([e,d])=>window.VGD.receive(e,d),[event,data]);
  const calls=name=>page.evaluate(n=>window.calls.filter(c=>c.name===n).map(c=>({name:c.name,args:c.args})),name);
  const last=async name=>{const c=await calls(name);return c.length?c[c.length-1]:null;};
  const json=async name=>{const c=await last(name);return c?JSON.parse(c.args[0]):null;};
  const clear=()=>page.evaluate(()=>{window.calls.length=0;});
  const message=()=>page.locator('#message').innerText();
  const tabs=()=>page.locator('.sheetbar .sheet-tab').allInnerTexts();
  const activeTab=()=>page.locator('.sheetbar .sheet-tab[aria-selected=true]').innerText();
  const heads=()=>page.locator('.grid thead tr:first-child').innerText();
  const openColumns=async()=>{if(!(await page.locator('#col-side.open').count()))await page.click('#cols-btn');await page.waitForTimeout(350);};
  const settle=ms=>page.waitForTimeout(ms||150);
  const toggleColumn=async label=>{await openColumns();await page.locator('.col-side .pop-col',{hasText:label}).first().locator('input').click();};
  const withElev=table({rows:rows().map((r,i)=>({...r,elev_origin:[3350,-120,null][i],elev_level:[350,-120,null][i]}))});
  await receive('config',config('table'));await receive('table',withElev);
  const O='Cao độ gốc trục (cốt 0)',L='Cao độ gốc trục (sàn tầng)';
  ok(F.columns.some(c=>c.key==='elev_origin')&&F.columns.some(c=>c.key==='elev_level'),'Ruby gửi hai cột elev_origin và elev_level');
  ok(!(await heads()).includes('Cao độ gốc trục'),'mặc định ẩn: preset Tất cả không hiện hai cột cao độ');
  await toggleColumn(O);await toggleColumn(L);await settle(250);
  const h=await heads();
  ok(h.includes(O)&&h.includes(L),'tick trong Chọn cột: hai cột hiện với nhãn có đơn vị mm');
  const cell=(i,key)=>page.locator(`.grid tbody tr[data-index="${i}"] td[data-key="${key}"]`).innerText();
  ok((await cell(0,'elev_origin'))==='3.350' && (await cell(0,'elev_level'))==='350','món 0: cao độ từ cốt 0 là 3.350 và từ sàn tầng là 350 (mm, dấu chấm ngăn hàng nghìn như cột Rộng / Cao)');
  ok((await cell(1,'elev_origin'))==='-120' && (await cell(1,'elev_level'))==='-120','món 1: số âm hiện đúng dấu trừ');
  ok((await cell(2,'elev_origin'))==='' && (await cell(2,'elev_level'))==='','món 2: chưa có giá trị thì ô để trống (không hiện 0)');
  ok(await page.locator('.grid tbody tr[data-index="0"] td[data-key="elev_level"].num').count()===1,'hai cột là cột số (căn phải)');
  ok(await page.locator('.grid thead th[data-key="elev_origin"]').isVisible() && (await page.locator('.grid thead th[data-key="elev_origin"]').getAttribute('title')).length>0,'tiêu đề cột có thể sắp xếp như các cột số khác');
  await page.locator('.grid thead th[data-key="elev_origin"]').click();await settle(400);
  const order=await page.locator('.grid tbody tr[data-index]').evaluateAll(rs=>rs.map(r=>r.dataset.index));
  ok(JSON.stringify(order)==='["2","1","0"]','sắp xếp tăng dần theo Cao độ cốt 0: ô trống trước, rồi -120, rồi 3.350');
  ok(await page.evaluate(()=>siFactor('elev_origin')===siFactor('lenX')&&siFactor('elev_level')===siFactor('lenX')&&NUMERIC.has('elev_origin')&&NUMERIC.has('elev_level')),'xuất Excel / PDF: hai cột đổi đơn vị như Rộng / Sâu / Cao');
  const cols=await page.evaluate(()=>{const m=viewModel();return exportColumnsFor(m.cols,m.rows).map(x=>x.col.key);});
  ok(cols.includes('elev_origin')&&cols.includes('elev_level'),'danh sách cột xuất có hai cột cao độ khi đang hiện');

  // đổi đơn vị chiều dài sang mét: giá trị quy đổi như Rộng / Sâu / Cao
  const inMetres=await page.evaluate(()=>{workSettings().length_unit='m';return [scaledValue('elev_origin',3350),scaledValue('lenX',3350)];});
  ok(Math.abs(inMetres[0]-3.35)<1e-9&&inMetres[0]===inMetres[1],'đơn vị mét: 3350 mm thành 3,35 m, giống cột Rộng');

  ok(errors.length===0,'không có lỗi JavaScript'+(errors.length?': '+errors.join(' | '):''));
 }finally{await browser.close();}
 console.log(failed?`${failed} lỗi`:'Done');
})().catch(e=>{console.log('FAIL  '+e.message);process.exit(1);});
