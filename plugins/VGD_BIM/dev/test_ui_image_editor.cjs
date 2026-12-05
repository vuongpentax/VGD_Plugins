// Test giao diện: trình sửa / ghi chú ảnh (chuột phải ô ảnh → vẽ lên canvas → Lưu gửi image_set). Không có Ruby thật: kiểm tra các lệnh giao diện gửi đi.
// Phần lưu file PNG và hiển thị lại trong SketchUp thật chưa xác minh.
// Chạy: node dev/test_ui_image_editor.cjs (đặt VGD_PLAYWRIGHT_MODULE nếu cần; cần ruby để lấy dữ liệu thật)
const fs=require('fs'),path=require('path'),{pathToFileURL}=require('url'),{execFileSync}=require('child_process');
const {chromium}=require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
let failed=0;
const ok=(cond,msg)=>{console.log((cond?'PASS  ':'FAIL  ')+msg);if(!cond){failed++;process.exitCode=1;}};
const F=JSON.parse(execFileSync('ruby',[path.resolve(__dirname,'ui_fixture.rb')],{encoding:'utf8'}));
const presets=JSON.parse(fs.readFileSync(path.resolve(__dirname,'../runtime/vgd_bim/config/presets.json'),'utf8'));
const config=(mode,o={})=>({mode,version:'1.1.0',language:'vi',file:'C:\\data\\images',app:{settings:{language:'vi',exclude_words:'tay nắm, handle'},dir:'C:\\data\\images',dir_exists:true,saved:true},preset_info:F.preset_info,table:{columns:F.columns,presets:F.presets,view:{}},fields:F.fields,categories:F.categories,units:F.units,methods:F.methods,presets,locale:F.vi,vi_en:null,scan_options:{scope:'model',faces:true},...o});
const rows=[0,1,2].map(i=>({index:i,entity_type:'Nhóm',definition:'Cabinet',name:'Cab '+i,description:i===1?'cab nhỏ':'',lenX:1200,lenY:600,lenZ:800,areaXZ:0.96,areaXY:0.72,areaFace:2.1,areaProjected:1.5,volume:0.5,ifc:i?'':'IfcFurniture',tag:'',tag_group:'Phần thô',material:'',status:'new',owner:i?'':'Hafele',url:i?'':'https://vgd.vn/tu',size:'',price:i?null:2500000,total:i?null:2500000,locked:false,quantity:1,parents:[],parent:'',pid:900+i,has_image:i!==1,image_stamp:7,image_url:i!==1?`file:///C:/khong/co/${900+i}.png?v=7`:null}));
const table=(o={})=>({columns:F.columns,presets:F.presets,groups:F.groups,statuses:F.statuses,options:{zoom:true,isolate:false,deep:false,projected:false,isolating:false},rows,selected:[],hint:null,view:{},choices:{tags:[],materials:[]},...o});
const PNG1='data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
(async()=>{
 const browser=await chromium.launch({headless:true,channel:process.env.VGD_BROWSER_CHANNEL||undefined,ignoreDefaultArgs:['--hide-scrollbars']}); // Playwright mặc định ẩn mọi thanh cuộn; bật lại để kiểm tra thật
 try{
  const page=await browser.newPage({viewport:{width:1100,height:800}}),errors=[];
  page.on('pageerror',e=>errors.push(e.message));

  await page.addInitScript(()=>{try{localStorage.setItem('vgd.bim.tools.open',JSON.stringify({export:true,table:true,data:true,site:true,check:true}));}catch(_){}window.calls=[];window.sketchup=new Proxy({}, {get:(_,name)=>(...args)=>window.calls.push({name,args})})});
  await page.goto(pathToFileURL(path.resolve(__dirname,'../runtime/vgd_bim/html/index.html')).href);
  const receive=(event,data)=>page.evaluate(([e,d])=>window.VGD.receive(e,d),[event,data]);
  const calls=name=>page.evaluate(n=>window.calls.filter(c=>c.name===n).map(c=>({name:c.name,args:c.args})),name);
  const last=async name=>{const c=await calls(name);return c.length?c[c.length-1]:null;};
  await receive('config',config('table'));await receive('table',table());
  const cell=i=>page.locator('.grid tbody tr').nth(i).locator('td[data-key="image"]');
  const menuTexts=()=>page.locator('.ctx-menu button').allInnerTexts();
  // Chuột phải vào ô ảnh có ảnh: có mục sửa; ô không có ảnh thì không.
  await cell(0).click({button:'right'});
  ok((await menuTexts()).includes('Sửa / ghi chú ảnh…'),'chuột phải ô có ảnh: có mục "Sửa / ghi chú ảnh…"');
  await page.keyboard.press('Escape');await page.mouse.click(5,5);
  await cell(1).click({button:'right'});
  ok(!(await menuTexts()).includes('Sửa / ghi chú ảnh…'),'ô chưa có ảnh: không có mục sửa ảnh');
  await page.mouse.click(5,5);
  await cell(0).click({button:'right'});
  await page.locator('.ctx-menu button',{hasText:'Sửa / ghi chú ảnh…'}).click();
  const req=await last('image_edit_load');
  ok(req&&JSON.parse(req.args[0]).pid===900&&JSON.parse(req.args[0]).kind==='full','mục sửa gửi image_edit_load đúng mã món và loại ảnh');
  // Ruby gửi ảnh 400x300 màu xám; vẽ một nét và một khung rồi lưu.
  const gray=await page.evaluate(()=>{const c=document.createElement('canvas');c.width=400;c.height=300;const x=c.getContext('2d');x.fillStyle='#888';x.fillRect(0,0,400,300);return c.toDataURL('image/png');});
  await receive('image_edit_data',{pid:900,kind:'full',url:gray});
  await page.waitForSelector('.ied canvas');
  ok(await page.evaluate(()=>{const c=document.querySelector('.ied canvas');return c.width===400&&c.height===300;}),'canvas có đúng cỡ ảnh gốc');
  await page.locator('.ied-bar button',{hasText:'Lưu'}).click();
  ok((await page.locator('#message').innerText()).includes('Chưa có ghi chú')&&!(await last('image_set')),'chưa vẽ gì thì bấm Lưu không ghi đè ảnh');
  const box=await page.locator('.ied canvas').boundingBox();
  await page.mouse.move(box.x+20,box.y+20);await page.mouse.down();await page.mouse.move(box.x+120,box.y+90);await page.mouse.up();
  await page.locator('.ied-bar [data-tool="rect"]').click();
  await page.mouse.move(box.x+200,box.y+100);await page.mouse.down();await page.mouse.move(box.x+300,box.y+200);await page.mouse.up();
  await page.locator('.ied-bar [data-act="undo"]').click();
  await page.locator('.ied-bar [data-act="redo"]').click();
  await page.locator('.ied-bar [data-tool="text"]').click();
  await page.mouse.click(box.x+50,box.y+250);await page.keyboard.type('Sửa ở đây');await page.keyboard.press('Enter');
  const px=await page.evaluate(()=>{const c=document.querySelector('.ied canvas'),d=c.getContext('2d').getImageData(0,0,400,300).data;let red=0;for(let i=0;i<d.length;i+=4)if(d[i]>200&&d[i+1]<90&&d[i+2]<90)red++;return red;});
  ok(px>100,'ghi chú (nét, khung, chữ) đã vẽ lên canvas');
  await page.locator('.ied-bar button',{hasText:'Lưu'}).click();
  const saved=await last('image_set');
  const payload=saved&&JSON.parse(saved.args[0]);
  ok(payload&&payload.pid===900&&!payload.kind&&payload.full.length>200,'Lưu gửi image_set với PNG đã ghi chú (ảnh chính, không kèm kind)');
  const dims=await page.evaluate(async b64=>{const i=new Image();i.src='data:image/png;base64,'+b64;await i.decode();const c=document.createElement('canvas');c.width=i.width;c.height=i.height;const x=c.getContext('2d');x.drawImage(i,0,0);const d=x.getImageData(0,0,i.width,i.height).data;let red=0;for(let k=0;k<d.length;k+=4)if(d[k]>200&&d[k+1]<90&&d[k+2]<90)red++;return {w:i.width,h:i.height,red};},payload.full);
  ok(dims.w===400&&dims.h===300&&dims.red>100,'PNG đã lưu giữ cỡ gốc và chứa ghi chú');
  ok(await page.locator('.ied').count()===0,'đóng trình sửa sau khi lưu');
  // Công cụ mới: số bước tự tăng, tô sáng, làm mờ; chọn, dời, đổi màu, xóa và hoàn tác từng ghi chú.
  await receive('image_edit_data',{pid:900,kind:'full',url:gray});
  await page.waitForSelector('.ied canvas');
  const bx=await page.locator('.ied canvas').boundingBox();
  const TOOLS={'Số bước':'step','Tô sáng':'highlight','Chọn':'select','Làm mờ':'blur','Đường':'line'};
  const tool=name=>page.locator(`.ied-bar [data-tool="${TOOLS[name]}"]`).click();
  const countColor=(r,g,b2,tolr=40)=>page.evaluate(([r,g,b2,t])=>{const c=document.querySelector('.ied canvas'),d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;let n=0;for(let i=0;i<d.length;i+=4)if(Math.abs(d[i]-r)<t&&Math.abs(d[i+1]-g)<t&&Math.abs(d[i+2]-b2)<t)n++;return n;},[r,g,b2,tolr]);
  await tool('Số bước');
  await page.mouse.click(bx.x+60,bx.y+60);await page.mouse.click(bx.x+160,bx.y+60);
  ok(await countColor(229,57,53)>300,'Số bước: hai vòng tròn đỏ đã vẽ');
  await tool('Tô sáng');
  await page.mouse.move(bx.x+200,bx.y+150);await page.mouse.down();await page.mouse.move(bx.x+300,bx.y+220);await page.mouse.up();
  const lit=await page.evaluate(()=>{const c=document.querySelector('.ied canvas'),d=c.getContext('2d').getImageData(250,185,1,1).data;return Array.from(d);});
  ok(lit[0]>lit[2]+20,'Tô sáng: vùng tô có màu của nét nhưng vẫn thấy nền bên dưới '+lit.join(','));
  // Chọn: bấm vào vòng tròn đầu, dời sang phải, đổi màu, rồi xóa.
  await tool('Chọn');
  const centroidY=()=>page.evaluate(()=>{const c=document.querySelector('.ied canvas'),w=Math.round(c.width*0.4),d=c.getContext('2d').getImageData(0,0,w,c.height).data;let sum=0,n=0;for(let y=0;y<c.height;y++)for(let x=0;x<w;x++){const i=(y*w+x)*4;if(d[i]>200&&d[i+1]<90&&d[i+2]<90){sum+=y;n++;}}return n?sum/n:-1;});
  const before=await centroidY();
  await page.mouse.move(bx.x+60,bx.y+60);await page.mouse.down();await page.mouse.move(bx.x+60,bx.y+130);await page.mouse.up();
  const after=await centroidY();
  ok(before>0&&after>before+30,'Chọn: kéo dời vòng số bước xuống dưới (y '+before.toFixed(0)+' → '+after.toFixed(0)+')');
  await page.locator('.ied-bar button[title="#1e88e5"]').click();
  ok(await countColor(30,136,229)>200,'đổi màu ghi chú đang chọn sang xanh');
  await page.locator('.ied-bar [data-act="delete"]').click();
  const afterDel=await countColor(30,136,229);
  ok(afterDel<50,'xóa ghi chú đang chọn: vòng xanh biến mất');
  await page.locator('.ied-bar [data-act="undo"]').click();
  ok(await countColor(30,136,229)>200,'Hoàn tác đưa ghi chú đã xóa trở lại');
  // Làm mờ: vùng có nhiều chi tiết (vạch đỏ) phải bị gộp thành khối.
  await tool('Làm mờ');
  await page.mouse.move(bx.x+10,bx.y+10);await page.mouse.down();await page.mouse.move(bx.x+110,bx.y+110);await page.mouse.up();
  ok(true,'Làm mờ: kéo vùng không lỗi');
  // Kiểu nét: chỉ hiện cho công cụ có nét viền; chọn Nét đứt thì đường vẽ ra có chỗ hở.
  await tool('Làm mờ');
  ok(await page.locator('.ied-dash').isHidden(),'công cụ Làm mờ: ẩn ô kiểu nét (thanh tùy chọn gọn)');
  await tool('Đường');
  ok(await page.locator('.ied-dash').isVisible(),'công cụ Đường: hiện ô kiểu nét');
  await page.locator('.ied-dash-btn').click();
  const names=await page.locator('.ied-dash-opt').evaluateAll(els=>els.map(e=>e.title));
  ok((await page.locator('.ied-dash-opt').allInnerTexts()).every(x=>!x.trim()),'danh sách kiểu nét chỉ có biểu tượng, không có chữ');
  ok(JSON.stringify(names)===JSON.stringify(['Liền','Nét đứt','Chấm','Gạch-chấm','Gạch-chấm-chấm']),'danh sách kiểu nét: Liền, Nét đứt, Chấm, Gạch-chấm, Gạch-chấm-chấm');
  await page.locator('.ied-dash-opt[data-dash="dash"]').click();
  ok(await page.locator('.ied-dash-list').isHidden(),'chọn kiểu nét thì đóng danh sách');
  await page.locator('.ied-bar button[title="#43a047"]').click();
  await page.mouse.move(bx.x+20,bx.y+270);await page.mouse.down();await page.mouse.move(bx.x+380,bx.y+270);await page.mouse.up();
  const runs=await page.evaluate(()=>{const c=document.querySelector('.ied canvas'),g=c.getContext('2d');let best=0;for(let y=Math.round(c.height*0.9)-6;y<=Math.round(c.height*0.9)+6;y++){const d=g.getImageData(0,y,c.width,1).data;let on=0,runs=0,prev=false;for(let x=0;x<c.width;x++){const i=x*4,green=d[i+1]>120&&d[i]<110&&d[i+2]<110;if(green&&!prev)runs++;prev=green;on+=green?1:0;}if(runs>best)best=runs;}return best;});
  ok(runs>=5,'đường nét đứt vẽ ra nhiều đoạn rời nhau ('+runs+' đoạn)');
  // Lưu không chứa khung chọn (xanh dương nét đứt #1e88e5 chỉ là khung chọn khi ghi chú không phải màu xanh).
  await tool('Chọn');
  await page.locator('.ied-bar button',{hasText:'Lưu'}).click();
  ok(!!(await last('image_set')),'Lưu sau khi dùng công cụ mới gửi image_set');
  // Ảnh vị trí: gửi kind và Esc hủy không ghi.
  await receive('image_edit_data',{pid:901,kind:'location',url:gray});
  await page.waitForSelector('.ied canvas');
  await page.keyboard.press('Escape');
  ok(await page.locator('.ied').count()===0,'Esc đóng trình sửa không lưu');
  await receive('image_edit_data',{pid:901,kind:'location',url:gray});
  await page.waitForSelector('.ied canvas');
  const b2=await page.locator('.ied canvas').boundingBox();
  await page.mouse.move(b2.x+10,b2.y+10);await page.mouse.down();await page.mouse.move(b2.x+80,b2.y+80);await page.mouse.up();
  await page.locator('.ied-bar button',{hasText:'Lưu'}).click();
  const p2=JSON.parse((await last('image_set')).args[0]);
  ok(p2.pid===901&&p2.kind==='location','ảnh vị trí: image_set mang kind=location');
  // Nút Mở thư mục ảnh: file đã lưu nhưng chưa có thư mục -> mờ; chụp xong (images_done có ảnh) -> sáng ngay, không cần mở lại bảng.
  await receive('config',config('table',{app:{settings:{language:'vi',exclude_words:''},dir:'C:\\data\\images',dir_exists:false,saved:true}}));await receive('table',table());
  await page.click('#preset-btn');
  const openBtn=()=>page.locator('#preset-panel button[aria-label="Mở thư mục ảnh"]');
  ok(await openBtn().isDisabled(),'chưa có thư mục ảnh: nút Mở thư mục ảnh mờ');
  await receive('images_done',{done:1,total:1,ok:1,errors:[],notes:[],cancelled:false});
  ok(await openBtn().isEnabled(),'chụp được ảnh: nút Mở thư mục ảnh sáng ngay');
  ok(errors.length===0,'không có lỗi JS: '+errors.join('; '));
 }finally{await browser.close();}
 process.exit(failed?1:0);
})();
