// Test giao diện: menu chuột phải của Bảng khối lượng (tiêu đề cột, dòng, dòng nhóm): sắp xếp, ẩn cột, nhóm, độ rộng, tự chọn dòng không thu phóng, thu phóng riêng.
// Không có Ruby thật: kiểm tra các lệnh giao diện gửi đi (table_select có quiet, table_zoom). Phần camera SketchUp chưa xác minh trong SketchUp thật.
// Chạy: node dev/test_ui_context.cjs (đặt VGD_PLAYWRIGHT_MODULE nếu cần; cần ruby để lấy dữ liệu thật)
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
  const toggleColumn=async label=>{await openColumns();await page.locator('.col-side .pop-col',{hasText:label}).first().locator('input').click();};
  const settle=ms=>page.waitForTimeout(ms||150);

  await receive('config',config('table'));await receive('table',table());
  const menu=()=>page.locator('.ctx-menu');
  const items=async()=>(await menu().locator('button').allInnerTexts()).map(t=>t.trim());
  const item=text=>menu().locator('button',{hasText:text}).first();
  const disabled=async text=>await item(text).isDisabled();
  const rightClick=sel=>page.locator(sel).first().click({button:'right'});
  const rowCell=(i,key)=>page.locator(`.grid tbody tr[data-index="${i}"] td[data-key="${key}"]`);

  // ---- Chuột phải vào tiêu đề cột ----
  await rightClick('.grid thead th[data-key="description"]');
  const headerItems=await items();
  ok(await menu().count()===1,'chuột phải tiêu đề cột: hiện menu riêng của plugin');
  ok(['Sắp xếp tăng dần','Sắp xếp giảm dần','Bỏ sắp xếp','Ẩn cột này','Đổi tên cột…','Về tên gốc','Vừa độ rộng nội dung','Đặt lại độ rộng','Chọn cột…'].every(t=>headerItems.includes(t)),'menu cột có đủ mục cơ bản: '+headerItems.join(' | '));
  ok(await disabled('Bỏ sắp xếp') && await disabled('Về tên gốc') && await disabled('Đặt lại độ rộng'),'cột chưa sắp xếp / đổi tên / chỉnh độ rộng: ba mục tương ứng mờ đi');
  await page.keyboard.press('Escape');
  ok(await menu().count()===0,'Esc đóng menu');
  await rightClick('.grid thead th[data-key="description"]');await page.mouse.click(5,5);
  ok(await menu().count()===0,'bấm ra ngoài đóng menu');

  await rightClick('.grid thead th[data-key="description"]');await item('Sắp xếp giảm dần').click();
  ok((await page.locator('.grid thead th[data-key="description"]').innerText()).includes('▼'),'Sắp xếp giảm dần: tiêu đề có mũi tên ▼');
  await rightClick('.grid thead th[data-key="description"]');
  ok(!(await disabled('Bỏ sắp xếp')),'cột đang sắp xếp: Bỏ sắp xếp dùng được');
  await item('Bỏ sắp xếp').click();
  ok(!(await page.locator('.grid thead th[data-key="description"]').innerText()).includes('▼'),'Bỏ sắp xếp: hết mũi tên');
  await rightClick('.grid thead th[data-key="description"]');await item('Sắp xếp tăng dần').click();
  ok((await page.locator('.grid thead th[data-key="description"]').innerText()).includes('▲'),'Sắp xếp tăng dần: tiêu đề có mũi tên ▲');

  const width=key=>page.evaluate(k=>Math.round(document.querySelector(`.grid thead th[data-key="${k}"]`).getBoundingClientRect().width),key);
  const before=await width('description');
  await rightClick('.grid thead th[data-key="description"]');await item('Vừa độ rộng nội dung').click();
  const fitted=await width('description');
  ok(fitted!==before && fitted>=48 && fitted<=600,`Vừa độ rộng nội dung: cột đổi độ rộng (${before} → ${fitted} px)`);
  await rightClick('.grid thead th[data-key="description"]');
  ok(!(await disabled('Đặt lại độ rộng')),'đã chỉnh độ rộng: Đặt lại độ rộng dùng được');
  await item('Đặt lại độ rộng').click();
  ok(await width('description')===before,'Đặt lại độ rộng: về độ rộng ban đầu');

  await rightClick('.grid thead th[data-key="description"]');await item('Đổi tên cột…').click();
  ok(await page.locator('.grid thead .header-input').count()===1,'Đổi tên cột…: tiêu đề thành ô nhập');
  await page.locator('.grid thead .header-input').fill('Ghi chú');await page.keyboard.press('Enter');
  ok((await heads()).includes('Ghi chú'),'đổi tên cột xong: tiêu đề mới hiện');
  await rightClick('.grid thead th[data-key="description"]');
  ok(!(await disabled('Về tên gốc')),'cột đã đổi tên: Về tên gốc dùng được');
  await item('Về tên gốc').click();
  ok((await heads()).includes('Mô tả') && !(await heads()).includes('Ghi chú'),'Về tên gốc: trả lại tên chuẩn');

  await rightClick('.grid thead th[data-key="description"]');await item('Ẩn cột này').click();
  ok(!(await heads()).includes('Mô tả'),'Ẩn cột này: cột biến mất');
  await rightClick('.grid thead th[data-key="name"], .grid thead th[data-key="instance"]');await item('Chọn cột…').click();await settle(400);
  ok(await page.locator('#col-side.open').count()===1,'Chọn cột…: mở ngăn Chọn cột');
  await toggleColumn('Mô tả');await settle();
  ok((await heads()).includes('Mô tả'),'khôi phục cột Mô tả bằng ngăn Chọn cột');
  await page.click('#cols-btn');await settle(350);

  // ---- Chuột phải vào dòng: tự chọn dòng nhưng không thu phóng ----
  await clear();
  await rightClick('.grid tbody tr[data-index="1"] td[data-key="instance"]');
  const picked=await json('table_select');
  ok(!!picked && JSON.stringify(picked.indexes)==='[1]' && picked.quiet===true,'chuột phải dòng chưa chọn: tự chọn dòng đó, gửi cờ quiet (không thu phóng)');
  ok(await page.locator('.grid tbody tr[data-index="1"].selected').count()===1,'dòng vừa chuột phải được tô chọn');
  const rowItems=await items();
  ok(['Thu phóng tới món','Sửa ô này','Đổi tên…','Mặt trước…','Chụp lại ảnh','Chọn các dòng cùng giá trị ô này'].every(t=>rowItems.includes(t)) && !rowItems.includes('Mở link'),'menu dòng có đủ mục cơ bản, không có Mở link khi món không có link: '+rowItems.join(' | '));
  await clear();
  await item('Thu phóng tới món').click();
  const zoom=await json('table_zoom');
  ok(!!zoom && JSON.stringify(zoom.indexes)==='[1]','Thu phóng tới món: gửi table_zoom cho dòng đang chọn');

  // dòng đã nằm trong vùng chọn nhiều dòng: giữ nguyên vùng chọn
  await page.locator('.grid tbody tr[data-index="0"] td[data-key="instance"]').click();await settle(400);
  await page.locator('.grid tbody tr[data-index="2"] td[data-key="instance"]').click({modifiers:['Control']});await settle(100);
  await clear();
  await rightClick('.grid tbody tr[data-index="0"] td[data-key="instance"]');
  ok((await calls('table_select')).length===0,'chuột phải dòng đã nằm trong vùng chọn: không đổi vùng chọn, không gửi lại table_select');
  await item('Thu phóng tới món').click();
  ok(JSON.stringify((await json('table_zoom')).indexes.sort())==='[0,2]','Thu phóng tới món áp dụng cho cả vùng chọn nhiều dòng');

  // ô sửa được / không sửa được
  await rightClick('.grid tbody tr[data-index="0"] td[data-key="entity"]');
  ok(await disabled('Sửa ô này'),'chuột phải ô không sửa được: mục Sửa ô này mờ đi');
  await page.keyboard.press('Escape');
  await rightClick('.grid tbody tr[data-index="0"] td[data-key="description"]');
  ok(!(await disabled('Sửa ô này')),'chuột phải ô sửa được: Sửa ô này dùng được');
  await item('Sửa ô này').click();
  ok(await rowCell(0,'description').locator('input').count()===1,'Sửa ô này: ô thành ô nhập');
  await rowCell(0,'description').locator('input').click({button:'right'});
  ok(await menu().count()===0,'chuột phải trong ô nhập: không hiện menu của bảng (giữ menu Sao chép / Dán mặc định)');
  await page.keyboard.press('Escape');await settle(200);

  // chọn các dòng cùng giá trị
  await clear();
  await rightClick('.grid tbody tr[data-index="0"] td[data-key="definition"]');await item('Chọn các dòng cùng giá trị ô này').click();
  const same=await json('table_select');
  ok(!!same && JSON.stringify(same.indexes.slice().sort())==='[0,1,2]' && !same.quiet,'Chọn các dòng cùng giá trị: chọn cả 3 dòng Cabinet, như bấm chuột trái (không quiet)');

  // ---- Dòng nhóm ----
  await rightClick('.grid thead th[data-key="definition"]');await item('Nhóm theo cột này').click();await settle(300);
  ok(await page.locator('.grid tbody tr.group-row').count()>=1,'Nhóm theo cột này: bảng có dòng nhóm');
  await clear();
  await rightClick('.grid tbody tr.group-row');
  ok(JSON.stringify(await items())==='["Chọn cả nhóm","Thu gọn tất cả nhóm","Mở tất cả nhóm","Bỏ nhóm"]','menu dòng nhóm có bốn mục');
  await item('Chọn cả nhóm').click();
  ok((await calls('table_select')).length===1,'Chọn cả nhóm: chọn các dòng trong nhóm');
  ok((await calls('table_select')).every(c=>!JSON.parse(c.args[0]).quiet),'chuột phải dòng nhóm không tự chọn; Chọn cả nhóm hoạt động như bấm chuột trái');
  const rowsOpen=await page.locator('.grid tbody tr[data-index]').count();
  await rightClick('.grid tbody tr.group-row');await item('Thu gọn tất cả nhóm').click();
  ok(await page.locator('.grid tbody tr[data-index]').count()===0 && rowsOpen>0,'Thu gọn tất cả nhóm: các dòng trong nhóm được ẩn');
  await rightClick('.grid tbody tr.group-row');await item('Mở tất cả nhóm').click();
  ok(await page.locator('.grid tbody tr[data-index]').count()===rowsOpen,'Mở tất cả nhóm: dòng hiện lại');
  await rightClick('.grid tbody tr.group-row');await item('Bỏ nhóm').click();await settle(300);
  ok(await page.locator('.grid tbody tr.group-row').count()===0,'Bỏ nhóm: hết dòng nhóm');

  // ---- Tiếng Anh ----
  const strings=['Sắp xếp tăng dần','Sắp xếp giảm dần','Bỏ sắp xếp','Ẩn cột này','Đổi tên cột…','Về tên gốc','Nhóm theo cột này','Bỏ nhóm','Vừa độ rộng nội dung','Đặt lại độ rộng','Chọn cột…','Thu phóng tới món','Sửa ô này','Đổi tên…','Mặt trước…','Chụp lại ảnh','Dán ảnh từ clipboard','Mở link','Chọn các dòng cùng giá trị ô này','Chọn cả nhóm','Thu gọn tất cả nhóm','Mở tất cả nhóm'];
  const untranslated=await page.evaluate(list=>{VGD_I18N.setLanguage('en');const r=list.filter(t=>VGD_I18N.translateText(t)===t);VGD_I18N.setLanguage('vi');return r;},strings);
  ok(untranslated.length===0,'mọi mục menu chuột phải có bản dịch tiếng Anh'+(untranslated.length?': thiếu '+untranslated.join(', '):''));

  ok(errors.length===0,'không có lỗi JavaScript'+(errors.length?': '+errors.join(' | '):''));
 }finally{await browser.close();}
 console.log(failed?`${failed} lỗi`:'Done');
})().catch(e=>{console.log('FAIL  '+e.message);process.exit(1);});
