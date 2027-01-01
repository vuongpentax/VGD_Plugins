// Kiểm tra hộp thoại VGD Package trong Chromium (không có SketchUp): nút Collect gọi đúng hành động,
// công tắc zip đổi trạng thái và truyền đúng giá trị, kết quả hiện đúng, không hiện thanh cuộn dọc ở bảng.
// Chạy từ plugins/VGD_Package: node test/test_dialog.cjs   (VGD_PLAYWRIGHT_MODULE=<đường dẫn> nếu cần)
// Không thay cho thử trong SketchUp thật.
const path = require('path');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const page_url = 'file://' + path.resolve(__dirname, '../vgd_package/ui/dialog.html');
let pass = 0; const fail = [];
const check = (name, ok) => { ok ? pass++ : fail.push(name); console.log(`${ok ? 'OK  ' : 'FAIL'} ${name}`); };

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 900, height: 640 } });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.addInitScript(() => {
    window.calls = [];
    window.sketchup = new Proxy({}, { get: (_t, name) => (...args) => window.calls.push([name, ...args]) });
  });
  await page.goto(page_url);
  check('không lỗi JavaScript khi mở', errors.length === 0);
  const btn = (text) => page.locator('.btn', { hasText: new RegExp(`^\\s*${text}\\s*$`) });
  const last = async () => JSON.stringify(await page.evaluate(() => window.calls.at(-1)));
  check('có nút Collect và Tạo zip', (await btn('Collect').count()) === 1 && (await btn('Tạo zip').count()) === 1);
  check('công tắc đổi đường dẫn mặc định bật, các công tắc khác tắt', (await page.getAttribute('#relinkSwitch', 'aria-checked')) === 'true' && (await page.getAttribute('#selSwitch', 'aria-checked')) === 'false' && (await page.getAttribute('#skpSwitch', 'aria-checked')) === 'false');
  const sw = await page.locator('#relinkSwitch').boundingBox();
  check('công tắc cỡ chuẩn 40 x 22', Math.round(sw.width) === 40 && Math.round(sw.height) === 22);
  await btn('Collect').click();
  check('Collect gửi (zip false, relink true, chọn false, skp false)', (await last()) === '["collect","false","true","false","false"]');
  await btn('Tạo zip').click();
  check('Tạo zip gửi zip true', (await last()) === '["collect","true","true","false","false"]');
  await btn('Tìm & nối lại').click();
  check('Tìm & nối lại gửi resolve với "thư mục con" mặc định bật', (await last()) === '["resolve","true"]');
  await page.click('#selSwitch'); await page.click('.vgd-switch-label:has-text("Copy file .skp")');
  check('bấm công tắc và bấm chữ bên cạnh đều bật (không bật đôi)', (await page.getAttribute('#selSwitch', 'aria-checked')) === 'true' && (await page.getAttribute('#skpSwitch', 'aria-checked')) === 'true');
  await btn('Collect').click();
  check('công tắc chọn / .skp truyền đúng', (await last()) === '["collect","false","true","true","true"]');
  await page.reload();
  check('công tắc được nhớ sau khi mở lại', (await page.getAttribute('#selSwitch', 'aria-checked')) === 'true' && (await page.getAttribute('#skpSwitch', 'aria-checked')) === 'true');
  await page.click('#selSwitch'); await page.click('#skpSwitch');
  await page.locator('.btn', { hasText: 'Nhật ký' }).click();
  check('nút Nhật ký gọi openLog', (await last()) === '["openLog"]');
  await page.evaluate(() => window.VGDPack.showCollect({ copied: 5, missing: 2, maps_dir: 'D:/p/maps', zip: 'D:/p/maps.zip' }));
  const msg = await page.textContent('#message');
  check('hiện kết quả gom (kèm gợi ý đầy đủ khi rê chuột)', msg.includes('5 file') && msg.includes('D:/p/maps') && msg.includes('2 file thiếu') && msg.includes('maps.zip') && (await page.getAttribute('#message', 'title')) === msg);
  await page.evaluate(() => window.VGDPack.showMessage('Không có texture nào để gom.'));
  check('hiện thông báo thường', (await page.textContent('#message')).startsWith('Không có texture'));
  const assets = Array.from({ length: 40 }, (_, i) => ({ material_name: `M${i}`, channel: 'diffuse', source_type: 'sketchup', status: i < 10 ? 'MISSING' : 'OK', current_path: `C:/t/${i}.jpg` }));
  await page.evaluate((a) => window.VGDPack.showScan({ capabilities: {}, summary: { OK: 30, MISSING: 10 }, assets: a, model: '' }), assets);
  await page.click('.chip[data-filter="MISSING"]');
  check('lọc "Thiếu" chỉ còn dòng thiếu', (await page.locator('#assets tr').count()) === 10 && (await page.getAttribute('.chip[data-filter="MISSING"]', 'aria-pressed')) === 'true');
  await page.click('.chip[data-filter=""]');
  check('lọc "Tất cả" hiện lại 40 dòng', (await page.locator('#assets tr').count()) === 40);
  await page.click('.chip:has-text("Xuất CSV")');
  check('nút xuất CSV gọi exportList', (await last()) === '["exportList"]');
  check('mục Nâng cao đóng sẵn', !(await page.locator('details.advanced').evaluate((d) => d.open)));
  await page.click('details.advanced summary');
  for (const [label, mode] of [['Set path', 'set_path'], ['Strip paths', 'strip'], ['Del missing', 'delete_missing']]) {
    await btn(label).click();
    check(`nút ${label} gọi bulk`, (await last()) === `["bulk","${mode}"]`);
  }
  const noOverflow = await page.evaluate(() => document.documentElement.scrollHeight <= window.innerHeight + 1 && document.documentElement.scrollWidth <= window.innerWidth + 1);
  check('không tràn trang ở cỡ 900 x 640 (chỉ bảng và cột trái tự cuộn)', noOverflow);
  await page.setViewportSize({ width: 720, height: 480 });
  check('không tràn ngang ở cỡ nhỏ nhất 720 x 480', await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1));
  await page.setViewportSize({ width: 900, height: 640 });
  const wrap = await page.evaluate(() => { const w = document.querySelector('.table-wrap'); return { scrolls: w.scrollHeight > w.clientHeight, bar: w.offsetWidth - w.clientWidth - 2 * w.clientLeft }; });
  check('bảng dài cuộn được nhưng không hiện thanh cuộn dọc', wrap.scrolls && wrap.bar === 0);
  check('không lỗi JavaScript sau khi thao tác', errors.length === 0);
  await browser.close();
  console.log(fail.length ? `CÓ ${fail.length} LỖI: ${fail.join('; ')}` : `TẤT CẢ ĐẠT (${pass})`);
  process.exit(fail.length ? 1 : 0);
})();
