// Kiểm tra giao diện Cabinet theo chuẩn theme chung (shared/HUONG_DAN_THEME.md mục 3, 9, 10), trên HTML do UIRenderer (Ruby) dựng thật.
// Chạy từ plugins/VGD_Cabinet: node dev/test_theme.cjs   (cần ruby và Playwright). Chạy bằng Chromium, không phải SketchUp: độ mượt thật trong HtmlDialog chưa xác minh.
const fs=require('fs'),assert=require('assert'),{execFileSync}=require('child_process');
const {chromium}=require('playwright');
const {inlineTheme}=require('./ui_template.cjs');

const rubyRender=`require 'json'
module VGD_Cabinet; end
load 'runtime/vgd_cabinet/ui_renderer.rb'
defaults=JSON.parse(File.read('dev/defaults.json'))
presets=JSON.parse(File.read('dev/presets.json'))
print VGD_Cabinet::UIRenderer.render(defaults, presets, defaults)`;
const html=execFileSync('ruby',['-e',rubyRender],{encoding:'utf8',env:{...process.env,LC_ALL:'C.UTF-8',LANG:'C.UTF-8',RUBYOPT:'-Eutf-8'},maxBuffer:64*1024*1024});

(async()=>{
  // 1. UIRenderer nhúng đủ bộ theme, không sót placeholder, và khớp bản nhúng bằng JS mà các test khác dùng.
  assert(!/#\{(vgd_|presets_json|default_json|initial_json)/.test(html),'placeholder chưa thay');
  assert(!html.includes('url("fonts/'),'phông chữ chưa nhúng');
  assert((html.match(/url\("data:font\/woff2;base64,/g)||[]).length===2,'cần 2 phông Manrope nhúng');
  for(const part of ['#{vgd_theme_css}','#{vgd_controls_css}','#{vgd_theme_js}'])assert(html.includes(inlineTheme(part)),'UIRenderer lệch ui_template.cjs: '+part);
  assert(!html.includes('Không thể nạp giao diện'),'UIRenderer trả trang lỗi');
  assert(!/<link[^>]+vgd-theme|<script[^>]+src=/.test(html),'không được tham chiếu file ngoài (set_html không có thư mục gốc)');
  console.log('PASS UIRenderer: theme, controls, JS và phông nhúng đủ, khớp ui_template.cjs');

  const browser=await chromium.launch({headless:true,ignoreDefaultArgs:['--hide-scrollbars'],...(process.env.VGD_BROWSER_PATH?{executablePath:process.env.VGD_BROWSER_PATH}:{})});
  try{
    const open=async(options={})=>{
      const page=await browser.newPage({viewport:{width:560,height:480},...options});
      const errors=[];page.on('pageerror',e=>errors.push(e.message));
      await page.route('http://vgd.test/',route=>route.fulfill({body:html,contentType:'text/html'}));
      await page.addInitScript(()=>{window.calls=[];window.sketchup=new Proxy({},{get:(_,key)=>data=>calls.push({action:key,data})});});
      await page.goto('http://vgd.test/');await page.waitForTimeout(500);
      return {page,errors};
    };

    // 2. Hai theme: token theo Windows lúc đầu, nút đổi lưu theo khóa riêng, Windows đổi thì đi theo khi chưa chọn.
    for(const [scheme,bg,accentText] of [['dark','rgb(18, 18, 18)','☀'],['light','rgb(247, 247, 245)','☾']]){
      const {page,errors}=await open({colorScheme:scheme});
      const state=await page.evaluate(()=>({attr:document.documentElement.getAttribute('data-theme'),bg:getComputedStyle(document.body).backgroundColor,symbol:document.getElementById('btn_theme').textContent,cls:document.getElementById('btn_theme').className,font:getComputedStyle(document.body).fontFamily,fontSize:getComputedStyle(document.body).fontSize}));
      assert.strictEqual(state.attr,null,scheme+': chưa chọn thì không đặt data-theme');
      assert.strictEqual(state.bg,bg,scheme+': nền theo Windows');
      assert.strictEqual(state.symbol,accentText,scheme+': ký hiệu nút theme');
      assert(state.cls.includes('vgd-theme-btn'),'nút theme dùng class chung');
      assert(/Manrope VGD/.test(state.font),'phông Manrope: '+state.font);
      assert.strictEqual(state.fontSize,'12px','Cabinet giữ cỡ chữ gọn 12px');
      assert(await page.evaluate(async()=>{await document.fonts.ready;return [...document.fonts].some(f=>/Manrope/.test(f.family)&&f.status==='loaded');}),scheme+': phông Manrope phải nạp được từ dữ liệu nhúng');
      const other=scheme==='dark'?'light':'dark';
      await page.emulateMedia({colorScheme:other});await page.waitForTimeout(350);
      assert.strictEqual(await page.evaluate(()=>getComputedStyle(document.body).backgroundColor),other==='dark'?'rgb(18, 18, 18)':'rgb(247, 247, 245)','đổi theme Windows thì giao diện đi theo khi chưa chọn');
      await page.locator('#btn_theme').click();await page.waitForTimeout(350);
      const picked=await page.evaluate(()=>({attr:document.documentElement.getAttribute('data-theme'),saved:localStorage.getItem('vgd_cabinet_theme')}));
      assert(picked.attr&&picked.saved===picked.attr,'bấm nút thì lưu lựa chọn: '+JSON.stringify(picked));
      await page.emulateMedia({colorScheme:scheme});await page.waitForTimeout(350);
      assert.strictEqual(await page.evaluate(()=>document.documentElement.getAttribute('data-theme')),picked.attr,'đã chọn thì không đi theo Windows nữa');
      assert.deepStrictEqual(errors,[],'lỗi JS');
      await page.close();
    }
    console.log('PASS theme: theo Windows lần đầu, đổi theo Windows khi chưa chọn, lưu lựa chọn, Manrope nạp từ dữ liệu nhúng');

    // 3. Nút gạt 40 x 22 (vẫn là checkbox), hiệu ứng 180 ms chạy trên cùng một phần tử, giảm chuyển động tắt hiệu ứng.
    {
      const {page,errors}=await open({colorScheme:'dark'});
      await page.locator('[data-page="doors"]').click();
      const box=await page.locator('#live_update').boundingBox();
      assert(Math.abs(box.width-40)<.5&&Math.abs(box.height-22)<.5,'nút gạt phải 40 x 22: '+JSON.stringify(box));
      const read=()=>page.evaluate(()=>{const e=document.getElementById('live_update');const after=getComputedStyle(e,'::after');return {checked:e.checked,left:parseFloat(after.left),w:after.width,bg:getComputedStyle(e).backgroundColor,dur:getComputedStyle(e).transitionDuration,tag:e.tagName+':'+e.type};});
      const before=await read();
      assert.strictEqual(before.tag,'INPUT:checkbox');assert.strictEqual(before.checked,false);assert.strictEqual(before.left,2);assert.strictEqual(before.w,'16px');assert(/^0\.18s(, 0\.18s)*$/.test(before.dur),'hiệu ứng nút gạt 180 ms: '+before.dur);
      const dom=await page.evaluate(()=>{const e=document.getElementById('live_update');window.__same=e;e.click();return new Promise(r=>setTimeout(()=>{const a=getComputedStyle(e,'::after');r(parseFloat(a.left));},60));});
      assert(dom>2&&dom<20,'sau 60 ms đầu gạt phải ở giữa 2 và 20 px, đo được '+dom);
      await page.waitForTimeout(300);
      const after=await read();
      assert(after.checked&&after.left===20&&after.bg==='rgb(180, 137, 99)','bật xong: đầu gạt 20 px, nền màu nhấn: '+JSON.stringify(after));
      assert(await page.evaluate(()=>window.__same===document.getElementById('live_update')),'hiệu ứng chạy trên cùng một phần tử');
      await page.emulateMedia({reducedMotion:'reduce'});
      assert(/^0s(, 0s)*$/.test((await read()).dur),'giảm chuyển động phải tắt hiệu ứng');
      await page.close();
      assert.deepStrictEqual(errors,[],'lỗi JS');
    }
    console.log('PASS nút gạt: 40x22, đầu gạt 16px chạy 2 → 20px, nền màu nhấn, cùng một phần tử, tôn trọng giảm chuyển động');

    // 4. Không thanh cuộn dọc (vẫn cuộn bằng con lăn), khóa chuột phải và khóa bôi chữ.
    {
      const {page}=await open({colorScheme:'dark'});
      await page.locator('[data-page="doors"]').click();
      const scroll=await page.evaluate(()=>{const bar=e=>{const c=getComputedStyle(e);return e.offsetWidth-e.clientWidth-parseFloat(c.borderLeftWidth)-parseFloat(c.borderRightWidth);};
        const e=document.getElementById('settings_content'),m=document.querySelector('.side-menu');return {scrollable:e.scrollHeight>e.clientHeight,barWidth:bar(e),menuBar:bar(m)};});
      assert(scroll.scrollable,'cần nội dung đủ dài để đo thanh cuộn');
      assert.strictEqual(scroll.barWidth,0,'khung cài đặt không được hiện thanh cuộn dọc');
      assert.strictEqual(scroll.menuBar,0,'menu bên không được hiện thanh cuộn dọc');
      const before=await page.evaluate(()=>document.getElementById('settings_content').scrollTop);
      await page.mouse.move(300,260);await page.mouse.wheel(0,400);await page.waitForTimeout(200);
      assert((await page.evaluate(()=>document.getElementById('settings_content').scrollTop))>before,'con lăn chuột vẫn cuộn được');
      const locks=await page.evaluate(()=>{const fire=el=>{const ev=new MouseEvent('contextmenu',{bubbles:true,cancelable:true});el.dispatchEvent(ev);return ev.defaultPrevented;};
        const input=document.querySelector('input[type="number"]');
        return {page:fire(document.body),input:fire(input),bodySelect:getComputedStyle(document.body).userSelect,inputSelect:getComputedStyle(input).userSelect};});
      assert.strictEqual(locks.page,true,'chuột phải trên nền phải bị chặn');
      assert.strictEqual(locks.input,false,'chuột phải trong ô nhập phải giữ (Sao chép / Dán)');
      assert.strictEqual(locks.bodySelect,'none');assert.strictEqual(locks.inputSelect,'text');
      await page.close();
    }
    console.log('PASS thanh cuộn dọc ẩn (con lăn vẫn cuộn), chuột phải bị khóa trên nền, giữ trong ô nhập, khóa bôi chữ');
  } finally { await browser.close(); }
})().catch(error=>{console.error(error);process.exitCode=1;});
