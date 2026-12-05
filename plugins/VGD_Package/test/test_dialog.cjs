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
  check('có nút Collect', (await page.locator('.action-button strong', { hasText: 'Collect' }).count()) === 1);
  check('công tắc zip mặc định tắt', (await page.getAttribute('#zipSwitch', 'aria-checked')) === 'false');
  const sw = await page.locator('#zipSwitch').boundingBox();
  check('công tắc cỡ chuẩn 40 x 22', Math.round(sw.width) === 40 && Math.round(sw.height) === 22);
  await page.locator('.action-button', { hasText: 'Collect' }).click();
  check('công tắc đổi đường dẫn mặc định bật', (await page.getAttribute('#relinkSwitch', 'aria-checked')) === 'true');
  check('Collect (zip tắt, đổi đường dẫn bật) gửi false, true', JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === '["collect","false","true","false","false"]');
  await page.locator('.action-button', { hasText: 'Tìm & nối lại' }).click();
  check('Tìm & nối lại gửi resolve với "thư mục con" mặc định bật', JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === '["resolve","true"]');
  await page.click('#selSwitch'); await page.click('#skpSwitch');
  await page.locator('.action-button', { hasText: 'Collect' }).click();
  check('công tắc chọn / .skp truyền đúng', JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === '["collect","false","true","true","true"]');
  await page.click('#selSwitch'); await page.click('#skpSwitch');
  await page.click('#zipSwitch');
  check('bấm công tắc → bật', (await page.getAttribute('#zipSwitch', 'aria-checked')) === 'true');
  await page.locator('.action-button', { hasText: 'Collect' }).click();
  check('Collect (zip bật) gửi true, true', JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === '["collect","true","true","false","false"]');
  await page.locator('.action-button', { hasText: 'Nhật ký' }).click();
  check('nút Nhật ký gọi openLog', JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === '["openLog"]');
  await page.evaluate(() => window.VGDPack.showCollect({ copied: 5, missing: 2, maps_dir: 'D:/p/maps', zip: 'D:/p/maps.zip' }));
  const msg = await page.textContent('#message');
  check('hiện kết quả gom', msg.includes('5 file') && msg.includes('D:/p/maps') && msg.includes('2 file thiếu') && msg.includes('maps.zip'));
  await page.evaluate(() => window.VGDPack.showMessage('Không có texture nào để gom.'));
  check('hiện thông báo thường', (await page.textContent('#message')).startsWith('Không có texture'));
  const assets = Array.from({ length: 40 }, (_, i) => ({ material_name: `M${i}`, channel: 'diffuse', source_type: 'sketchup', status: 'OK', current_path: `C:/t/${i}.jpg` }));
  await page.evaluate((a) => window.VGDPack.showScan({ capabilities: {}, summary: { OK: 40 }, assets: a, model: '' }), assets);
  await page.evaluate((a) => window.VGDPack.showScan({ capabilities: {}, summary: {}, model: '', assets: a.map((x, i) => ({ ...x, status: i < 10 ? 'MISSING' : 'OK' })) }), assets);
  await page.click('.chip[data-filter="MISSING"]');
  check('lọc "Thiếu" chỉ còn dòng thiếu', (await page.locator('#assets tr').count()) === 10 && (await page.getAttribute('.chip[data-filter="MISSING"]', 'aria-pressed')) === 'true');
  await page.click('.chip[data-filter=""]');
  check('lọc "Tất cả" hiện lại 40 dòng', (await page.locator('#assets tr').count()) === 40);
  await page.click('.chip:has-text("Xuất danh sách")');
  check('nút xuất CSV gọi exportList', JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === '["exportList"]');
  check('mục Nâng cao đóng sẵn', !(await page.locator('details.advanced').evaluate((d) => d.open)));
  await page.click('details.advanced summary');
  for (const mode of ['set_path', 'strip', 'delete_missing']) {
    await page.click(`details.advanced button[onclick*="${mode}"]`);
    check(`nút ${mode} gọi bulk`, JSON.stringify(await page.evaluate(() => window.calls.at(-1))) === `["bulk","${mode}"]`);
  }
  const wrap = await page.evaluate(() => { const w = document.querySelector('.table-wrap'); return { scrolls: w.scrollHeight > w.clientHeight, bar: w.offsetWidth - w.clientWidth - 2 * w.clientLeft }; });
  check('bảng dài cuộn được nhưng không hiện thanh cuộn dọc', wrap.scrolls && wrap.bar === 0);
  check('không lỗi JavaScript sau khi thao tác', errors.length === 0);
  await browser.close();
  console.log(fail.length ? `CÓ ${fail.length} LỖI: ${fail.join('; ')}` : `TẤT CẢ ĐẠT (${pass})`);
  process.exit(fail.length ? 1 : 0);
})();
