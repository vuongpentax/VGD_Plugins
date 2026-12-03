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

  // ---- nhập cao độ để dời món: nhấp đúp ô, gõ số theo đơn vị đang hiện, Enter mới gửi Ruby (đổi hình học nên bấm ra ngoài / Esc là hủy) ----
  ok(F.columns.find(c=>c.key==='elev_origin').editable==='elev_origin'&&F.columns.find(c=>c.key==='elev_level').editable==='elev_level','Ruby đánh dấu hai cột cao độ là sửa được (editable)');
  await page.evaluate(()=>{workSettings().length_unit='mm';});
  await page.locator('.grid thead th[data-key="elev_origin"]').click();await settle(300); // đổi lại thứ tự cho dễ đọc, kiểm theo data-index
  const td=(i,key)=>page.locator(`.grid tbody tr[data-index="${i}"] td[data-key="${key}"]`);
  ok((await td(0,'elev_origin').getAttribute('title'))&&(await td(0,'elev_origin').getAttribute('title')).includes('Enter'),'ô cao độ có chú thích cách nhập (Enter để dời)');
  const startEdit=async(i,key)=>{await clear();await td(i,key).dblclick();await settle(120);};
  await clear();await startEdit(0,'elev_origin');
  ok(await td(0,'elev_origin').locator('input').count()===1&&(await td(0,'elev_origin').locator('input').inputValue())==='3.350','nhấp đúp: hiện ô nhập, giá trị hiện tại theo đơn vị của bảng (3.350 mm)');
  await td(0,'elev_origin').locator('input').fill('2400');await page.keyboard.press('Enter');await settle(150);
  let sent=await json('table_set_elevation');
  ok(sent&&sent.field==='elev_origin'&&sent.value===2400&&JSON.stringify(sent.indexes)==='[0]','Enter: gửi table_set_elevation đúng cột, đúng dòng, giá trị 2400 mm');
  ok(await page.locator('.grid td input').count()===0,'sau Enter ô nhập đóng lại');

  await startEdit(0,'elev_origin');await page.keyboard.press('Enter');await settle(100);
  ok(!(await last('table_set_elevation')),'Enter khi không đổi số: không gửi gì');
  await startEdit(0,'elev_origin');await td(0,'elev_origin').locator('input').fill('999');await page.keyboard.press('Escape');await settle(100);
  ok(!(await last('table_set_elevation'))&&await page.locator('.grid td input').count()===0,'Esc: hủy, không gửi, ô nhập đóng');
  await startEdit(0,'elev_origin');await td(0,'elev_origin').locator('input').fill('999');await page.locator('#message').click({force:true});await settle(100);
  ok(!(await last('table_set_elevation')),'bấm ra ngoài: hủy, không dời món (khác ô chữ, vì đây đổi hình học)');
  await startEdit(0,'elev_origin');await td(0,'elev_origin').locator('input').fill('999');await page.keyboard.press('Tab');await settle(100);
  ok(!(await last('table_set_elevation')),'Tab: hủy, không dời');

  // các cách gõ số: dấu thập phân của preset là ",", dấu ngăn hàng nghìn là "."
  const parse=text=>page.evaluate(t=>parseElevationText(t),text);
  const cases=[['2400',2400],['2.400',2400],['2400,5',2400.5],['-120',-120],['−120',-120],['1.234.567',1234567],['3,5',3.5],['3.5',3.5],[' 2 400 ',2400],['1.234,5',1234.5]];
  for(const [text,want] of cases)ok((await parse(text))===want,`gõ "${text}" -> ${want}`);
  for(const text of ['abc','','-','1,2,3','1,234.5','12a','1..2'])ok((await parse(text))===null,`gõ "${text}" -> không phải số`);
  await page.evaluate(()=>{workSettings().decimal_separator='.';});
  ok((await parse('1,234'))===1234&&(await parse('1,234.5'))===1234.5&&(await parse('3.5'))===3.5&&(await parse('2,5'))===2.5,'dấu thập phân "." : 1,234 là 1234; 1,234.5; 3.5; 2,5 hiểu là 2.5');
  await page.evaluate(()=>{workSettings().decimal_separator=',';});

  await startEdit(0,'elev_origin');await td(0,'elev_origin').locator('input').fill('abc');await page.keyboard.press('Enter');await settle(120);
  ok(!(await last('table_set_elevation'))&&(await message()).includes('Hãy nhập một số'),'gõ chữ: báo lỗi, không gửi');

  // cao độ từ sàn tầng: dòng chưa có giá trị (chưa gán tầng) thì không mở ô nhập
  await startEdit(2,'elev_level');
  ok(await td(2,'elev_level').locator('input').count()===0&&(await message()).includes('chưa gán tầng'),'món chưa gán tầng: không mở ô nhập cao độ sàn tầng, báo hướng dẫn gán tầng');
  await startEdit(0,'elev_level');await td(0,'elev_level').locator('input').fill('500');await page.keyboard.press('Enter');await settle(120);
  sent=await json('table_set_elevation');
  ok(sent&&sent.field==='elev_level'&&sent.value===500,'cột sàn tầng: gửi field elev_level, giá trị 500');

  // nhiều dòng đang chọn (gồm dòng sửa): áp cho tất cả
  await page.evaluate(()=>{tableState.sel=new Set([0,1]);});
  await startEdit(0,'elev_origin');await td(0,'elev_origin').locator('input').fill('1000');await page.keyboard.press('Enter');await settle(120);
  sent=await json('table_set_elevation');
  ok(sent&&JSON.stringify(sent.indexes.slice().sort())==='[0,1]'&&sent.value===1000,'chọn nhiều dòng: một lần nhập gửi cho mọi dòng đang chọn');
  await page.evaluate(()=>{tableState.sel=new Set();});

  // đơn vị mét: số gõ theo mét, gửi đi đã đổi sang mm
  await page.evaluate(()=>{workSettings().length_unit='m';workSettings().length_digits=3;});await page.evaluate(()=>renderGrid($('grid-host')));await settle(150);
  await startEdit(0,'elev_origin');
  ok((await td(0,'elev_origin').locator('input').inputValue())==='3,35','đơn vị m: ô nhập hiện 3,35 (m)');
  await td(0,'elev_origin').locator('input').fill('3,5');await page.keyboard.press('Enter');await settle(120);
  sent=await json('table_set_elevation');
  ok(sent&&sent.value===3500,'đơn vị m: gõ 3,5 gửi 3500 mm (không có sai số dấu phẩy động)');
  await startEdit(0,'elev_origin');await td(0,'elev_origin').locator('input').fill('0,3');await page.keyboard.press('Enter');await settle(120);
  sent=await json('table_set_elevation');
  ok(sent&&sent.value===300,'đơn vị m: 0,3 gửi 300 mm');
  await page.evaluate(()=>{workSettings().length_unit='mm';workSettings().length_digits=0;});await page.evaluate(()=>renderGrid($('grid-host')));await settle(150);

  // món bị khóa: không mở ô nhập
  await receive('table',table({rows:rows().map((r,i)=>({...r,locked:i===0,elev_origin:[3350,-120,null][i],elev_level:[350,-120,null][i]}))}));await settle(200);
  await startEdit(0,'elev_origin');
  ok(await td(0,'elev_origin').locator('input').count()===0&&(await message()).includes('khóa'),'món bị khóa: không mở ô nhập, báo bị khóa');
  // menu chuột phải "Sửa ô này" dùng chung đường nhập cao độ
  await clear();await td(1,'elev_origin').click({button:'right'});await settle(150);
  await page.locator('.ctx-menu button',{hasText:'Sửa ô này'}).click();await settle(120);
  ok(await td(1,'elev_origin').locator('input').count()===1,'chuột phải > Sửa ô này: mở ô nhập cao độ');
  await page.keyboard.press('Escape');await settle(80);

  // đổi đơn vị chiều dài sang mét: giá trị quy đổi như Rộng / Sâu / Cao
  const inMetres=await page.evaluate(()=>{workSettings().length_unit='m';return [scaledValue('elev_origin',3350),scaledValue('lenX',3350)];});
  ok(Math.abs(inMetres[0]-3.35)<1e-9&&inMetres[0]===inMetres[1],'đơn vị mét: 3350 mm thành 3,35 m, giống cột Rộng');

  ok(errors.length===0,'không có lỗi JavaScript'+(errors.length?': '+errors.join(' | '):''));
 }finally{await browser.close();}
 console.log(failed?`${failed} lỗi`:'Done');
})().catch(e=>{console.log('FAIL  '+e.message);process.exit(1);});
