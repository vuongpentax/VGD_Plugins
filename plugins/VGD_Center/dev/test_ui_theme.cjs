// Kiểm tra giao diện Center theo chuẩn theme chung (shared/HUONG_DAN_THEME.md mục 9): nút gạt 40 x 22, ô tick, thanh cuộn dọc, màu.
// Chạy từ plugins/VGD_Center: node dev/test_ui_theme.cjs   (cần Playwright; đặt VGD_PLAYWRIGHT_MODULE=<đường dẫn> nếu cần).
// Mở bằng file:// trong Chromium, không phải SketchUp: độ mượt thật trong HtmlDialog chưa xác minh.
const fs = require('fs'), path = require('path'), assert = require('assert'), { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const root = path.resolve(__dirname, '../vgd_center');
(async () => {
  const hex = ['dialog.html', 'manager/manager.css'].flatMap(name => (fs.readFileSync(path.join(root, name), 'utf8').match(/#[0-9A-Fa-f]{3,8}\b(?![^<]*<\/(?:path|svg))/g) || []));
  const allowed = new Set(['#f0ede8', '#a67c58', '#f7f7f5', '#a47d5c', '#242220', '#1e1e1e', '#c8a98a', '#FFFFFF']);
  const stray = hex.filter(h => !allowed.has(h) && !allowed.has(h.toLowerCase()));
  assert.deepStrictEqual(stray, [], 'Màu cứng ngoài các token riêng theo theme: ' + stray.join(','));
  const browser = await chromium.launch({ headless: true, ignoreDefaultArgs: ['--hide-scrollbars'] });
  try {
    const page = await browser.newPage({ colorScheme: 'light', viewport: { width: 1100, height: 700 } }), errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.addInitScript(() => { window.calls = []; window.sketchup = new Proxy({}, { get: (_t, name) => (...args) => window.calls.push({ name: String(name), args }) }); });
    await page.goto(pathToFileURL(path.join(root, 'dialog.html')).href);
    await page.waitForTimeout(300);
    await page.click('.nav [data-page="settings"]');
    await page.waitForTimeout(300);
    const measure = () => page.evaluate(() => { const e = document.getElementById('autoUpdateToggle'), r = e.getBoundingClientRect(), main = document.querySelector('main'), c = getComputedStyle(main);
      return { vgdUi: document.body.classList.contains('vgd-ui'), cls: e.className, w: r.width, h: r.height, dur: getComputedStyle(e).transitionDuration, left: parseFloat(getComputedStyle(e, '::after').left), checked: e.getAttribute('aria-checked'),
        bar: main.offsetWidth - main.clientWidth - parseFloat(c.borderLeftWidth) - parseFloat(c.borderRightWidth), h1: getComputedStyle(document.querySelector('.page.active h1')).fontSize, h1w: getComputedStyle(document.querySelector('.page.active h1')).fontWeight }; });
    const on = await measure();
    assert(on.vgdUi && on.cls === 'vgd-switch' && Math.abs(on.w - 40) < .5 && Math.abs(on.h - 22) < .5, 'Nút gạt tự cập nhật phải là .vgd-switch 40x22: ' + JSON.stringify(on));
    assert(on.checked === 'true' && on.left === 20 && /^0\.18s(, 0\.18s)*$/.test(on.dur), 'Bật: đầu gạt ở 20px, hiệu ứng 180 ms: ' + JSON.stringify(on));
    assert(on.bar === 0 && on.h1 === '22px' && on.h1w === '700', 'Không thanh cuộn dọc, tiêu đề giữ cỡ 22px/700: ' + JSON.stringify(on));
    await page.click('#autoUpdateToggle');
    const call = await page.evaluate(() => calls.filter(c => c.name === 'set_auto_update').at(-1));
    assert(call && call.args[0] === false, 'Bấm khi đang bật phải gửi set_auto_update(false): ' + JSON.stringify(call));
    await page.click('#autoUpdatePluginsToggle');
    const plugins = await page.evaluate(() => { const e = document.getElementById('autoUpdatePluginsToggle'), r = e.getBoundingClientRect(); return { cls: e.className, w: r.width, h: r.height, args: calls.filter(c => c.name === 'set_auto_update_plugins').map(c => c.args[0]) }; });
    assert(plugins.cls === 'vgd-switch' && Math.abs(plugins.w - 40) < .5 && Math.abs(plugins.h - 22) < .5 && plugins.args.length === 1 && plugins.args[0] === false, 'Nút gạt tự cập nhật plugin: 40x22, bấm khi đang bật gửi false: ' + JSON.stringify(plugins));
    const shown = await page.evaluate(() => { const state = lang => ({ version: '1', sketchup: '24', products: [], settings: { language: lang, auto_update: true, auto_update_plugins: false } }); window.VGD.receiveState(state('en')); const row = document.getElementById('autoUpdatePluginsToggle').closest('.setting-row'); const en = [row.querySelector('strong').textContent, row.querySelector('span').textContent, document.getElementById('autoUpdatePluginsToggle').getAttribute('aria-checked')]; window.VGD.receiveState(state('vi')); return en; });
    assert(shown[0] === 'Automatically update VGD plugins' && /^Install new versions/.test(shown[1]) && shown[2] === 'false', 'Có tiếng Anh và nhận trạng thái tắt từ Ruby: ' + JSON.stringify(shown));
    await page.evaluate(() => document.getElementById('autoUpdateToggle').setAttribute('aria-checked', 'false'));
    await page.waitForTimeout(300);
    const off = await measure();
    assert(off.left === 2, 'Tắt: đầu gạt về 2px: ' + JSON.stringify(off));
    await page.click('.nav [data-page="manager"]');
    await page.waitForTimeout(300);
    await page.click('#mgr-tab-migrate'); await page.waitForTimeout(200);
    const mgr = await page.evaluate(() => { const e = document.getElementById('mgrOverwrite'), r = e.getBoundingClientRect(); return { cls: e.className, w: r.width, h: r.height }; });
    assert(mgr.cls === 'vgd-switch-input' && Math.abs(mgr.w - 40) < .5 && Math.abs(mgr.h - 22) < .5, 'Tùy chọn Ghi đè phải là nút gạt 40x22: ' + JSON.stringify(mgr));
    assert.deepStrictEqual(errors, [], 'Lỗi JS: ' + errors.join(' | '));
    console.log('PASS Center: nút gạt 40x22 (.vgd-switch, .vgd-switch-input), đầu gạt 2 ↔ 20px, 180 ms, không thanh cuộn dọc, tiêu đề giữ cỡ, màu cứng chỉ còn token riêng theo theme');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
