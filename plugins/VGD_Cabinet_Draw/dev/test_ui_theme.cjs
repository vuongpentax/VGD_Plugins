// Kiểm tra hộp thoại Cabinet Draw theo chuẩn theme chung (shared/HUONG_DAN_THEME.md mục 9): nút gạt 40 x 22, ô tick 15 x 15, không thanh cuộn dọc, cỡ chữ cũ.
// Chạy từ plugins/VGD_Cabinet_Draw: node dev/test_ui_theme.cjs   (cần Playwright; đặt VGD_PLAYWRIGHT_MODULE=<đường dẫn> nếu cần).
// Mở bằng file:// trong Chromium, không phải SketchUp: độ mượt thật trong HtmlDialog chưa xác minh.
const path = require('path'), assert = require('assert'), { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
(async () => {
  const browser = await chromium.launch({ headless: true, ignoreDefaultArgs: ['--hide-scrollbars'] });
  try {
    const page = await browser.newPage({ colorScheme: 'light', viewport: { width: 900, height: 700 } }), errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.addInitScript(() => { window.sketchup = new Proxy({}, { get: () => () => {} }); });
    await page.goto(pathToFileURL(path.resolve(__dirname, '../runtime/vgd_cabinet_draw/dialog.html')).href);
    await page.waitForTimeout(400);
    const m = await page.evaluate(() => { const box = e => { const r = e.getBoundingClientRect(); return [r.width, r.height]; }, sw = document.querySelector('label.switch input'), tick = document.querySelector('[data-key="panels.top.enabled"]'), h2 = document.querySelector('h2.sub'), el = document.documentElement;
      return { vgdUi: document.body.classList.contains('vgd-ui'), sw: box(sw), swCls: sw.className, tick: box(tick), tickCls: tick.className, dur: getComputedStyle(sw).transitionDuration, on: sw.checked ? parseFloat(getComputedStyle(sw, '::after').left) : null,
        scrollable: el.scrollHeight > el.clientHeight, bar: window.innerWidth - el.clientWidth, h2: getComputedStyle(h2).fontSize, h2w: getComputedStyle(h2).fontWeight, lh: getComputedStyle(document.body).lineHeight, fs: getComputedStyle(document.body).fontSize }; });
    assert(m.vgdUi && m.swCls === 'vgd-switch-input' && Math.abs(m.sw[0] - 40) < .5 && Math.abs(m.sw[1] - 22) < .5, 'Tùy chọn phải là nút gạt 40x22: ' + JSON.stringify(m));
    assert(m.tickCls === 'vgd-checkbox' && Math.abs(m.tick[0] - 15) < .5 && Math.abs(m.tick[1] - 15) < .5, 'Ô bật/tắt từng ván phải là ô tick 15x15: ' + JSON.stringify(m));
    assert(/^0\.18s(, 0\.18s)*$/.test(m.dur), 'Hiệu ứng nút gạt 180 ms: ' + JSON.stringify(m));
    assert(m.scrollable && m.bar === 0, 'Trang cuộn được nhưng không hiện thanh cuộn dọc: ' + JSON.stringify(m));
    assert(m.h2 === '19.5px' && m.h2w === '650' && m.lh === 'normal' && m.fs === '13px', 'Giữ cỡ chữ và khoảng cách cũ: ' + JSON.stringify(m));
    // Bật một nút gạt: đầu gạt trượt tới 20px, và vẫn là checkbox đọc được .checked.
    const left = await page.evaluate(async () => { const e = document.querySelector('[data-key="keep_source"]'); const before = e.checked; e.click(); await new Promise(r => setTimeout(r, 300)); return { before, after: e.checked, left: parseFloat(getComputedStyle(e, '::after').left) }; });
    assert(left.before === false && left.after === true && left.left === 20, 'Bật nút gạt: .checked đổi và đầu gạt ở 20px: ' + JSON.stringify(left));
    assert.deepStrictEqual(errors, [], 'Lỗi JS: ' + errors.join(' | '));
    console.log('PASS Cabinet Draw: nút gạt 40x22, ô tick 15x15, 180 ms, không thanh cuộn dọc, cỡ chữ và tiêu đề giữ nguyên');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
