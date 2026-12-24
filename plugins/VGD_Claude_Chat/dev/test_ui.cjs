// Test giao diện VGD Claude Chat (ui/index.html): theme chung, thanh cuộn, ô tick, gửi tin, token, hỏi cho phép, cài đặt.
// Chạy: node dev/test_ui.cjs (từ plugins/VGD_Claude_Chat). Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
// Chỉ kiểm hành vi của trang bằng Chromium, không thay cho thử trong SketchUp thật.
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_claude_chat/ui/index.html');
const failures = [];
let passed = 0;
const check = (name, ok, detail) => {
  console.log((ok ? 'OK   ' : 'FAIL ') + name + (ok || detail === undefined ? '' : ' ' + JSON.stringify(detail)));
  if (ok) passed += 1; else failures.push(name);
};

(async () => {
  const html = fs.readFileSync(PAGE, 'utf8');
  check('không có mã màu hex trong trang', !/#[0-9a-f]{6}\b|#[0-9a-f]{3}\b(?=[;\s}])/i.test(html));

  const browser = await chromium.launch({ ignoreDefaultArgs: ['--hide-scrollbars'] });
  const page = await browser.newPage({ viewport: { width: 420, height: 720 } });
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  await page.addInitScript(() => {
    window.calls = [];
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); } });
  });
  await page.goto(pathToFileURL(PAGE).href);
  const receive = event => page.evaluate(e => window.receive(e), event);
  const lastCall = name => page.evaluate(n => window.calls.filter(c => c[0] === n).pop() || null, name);
  const css = (selector, name) => page.evaluate(([s, n]) => getComputedStyle(document.querySelector(s))[n], [selector, name]);

  check('mở trang thì báo ready', (await lastCall('ready')) !== null);
  await receive({ type: 'state', file: 'tu.skp', folder: 'C:/duan', model: 'claude:', running: false,
    log: Array.from({ length: 60 }, (_, i) => ({ role: 'assistant', text: 'Dòng ' + i })),
    models: [{ label: 'Claude', models: [['claude:', 'Mặc định']] }] });

  // ---- theme chung và chuẩn điều khiển
  check('thân trang dùng vgd-ui', await page.evaluate(() => document.body.classList.contains('vgd-ui')));
  check('không hiện thanh cuộn dọc', await page.evaluate(() => {
    const log = document.getElementById('log');
    return log.scrollHeight > log.clientHeight && log.offsetWidth === log.clientWidth;
  }));
  const seen = [];
  for (let i = 0; i < 2; i += 1) {
    await page.click('#theme');
    const theme = await page.evaluate(() => window.VGDTheme.current());
    seen.push(theme);
    check(`theme ${theme}: nền theo token`, (await css('body', 'backgroundColor')) === (theme === 'dark' ? 'rgb(18, 18, 18)' : 'rgb(247, 247, 245)'));
    check(`theme ${theme}: nút Gửi dùng màu nhấn`, (await css('#send', 'backgroundColor')) === 'rgb(180, 137, 99)');
    check(`theme ${theme}: nhớ lựa chọn theo khóa của plugin`, (await page.evaluate(() => localStorage.getItem('vgd.claude_chat.theme'))) === theme);
  }
  check('nút theme đổi qua lại sáng và tối', seen.slice().sort().join() === 'dark,light', seen);

  // ---- gửi tin nhắn
  await page.fill('#text', 'vẽ tủ');
  await page.press('#text', 'Shift+Enter');
  check('Shift+Enter chỉ xuống dòng', (await lastCall('send')) === null);
  await page.fill('#text', 'vẽ tủ');
  await page.press('#text', 'Enter');
  check('Enter gửi tin nhắn', JSON.stringify(await lastCall('send')) === JSON.stringify(['send', 'vẽ tủ', []]), await lastCall('send'));
  await receive({ type: 'message', role: 'assistant', text: '<img src=x onerror="window.hong=1"> **đậm**' });
  check('chữ từ model không thành thẻ HTML', await page.evaluate(() => !document.querySelector('#messages img') && !window.hong));

  // ---- token và nhắc mở chat mới
  const usage = value => receive({ type: 'usage', value });
  check('chưa có số thì không hiện dòng token', !(await page.isVisible('#usage')) && !(await page.isVisible('#long')));
  await usage({ new: 530, cached: 21000, out: 1090, context: 12345 });
  const line = await page.textContent('#usage');
  check('hiện token của lượt và độ dài chat', line === 'Token lượt này: gửi mới 530, đọc lại 21,0k, trả lời 1,1k. Chat đang dài 12,3k.', line);
  check('chat còn ngắn thì không nhắc', !(await page.isVisible('#long')));
  await usage({ new: 10418, out: 589 });
  check('không báo phần đọc lại thì không ghi', (await page.textContent('#usage')) === 'Token lượt này: gửi 10,4k, trả lời 589.', await page.textContent('#usage'));
  await usage({ new: 1, cached: 81000, out: 1, context: 82000 });
  check('chat dài thì nhắc', await page.isVisible('#long') && (await page.textContent('#long')).includes('82,0k'));
  check('dòng nhắc nằm gọn trong khung', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
  await page.click('#long-close');
  check('bấm Để sau thì ẩn, không tự xoá chat', !(await page.isVisible('#long')) && (await lastCall('new_chat')) === null);
  await usage({ new: 1, cached: 99000, out: 1, context: 100000 });
  check('vừa hoãn thì chưa nhắc lại', !(await page.isVisible('#long')));
  await usage({ new: 1, cached: 139000, out: 1, context: 140000 });
  check('dài thêm nhiều thì nhắc lại', await page.isVisible('#long'));
  await usage(null);
  check('hãng không báo số thì ẩn hết', !(await page.isVisible('#usage')) && !(await page.isVisible('#long')));

  // ---- hỏi cho phép
  for (const [label, allowed, id] of [['Cho phép', true, 1], ['Không', false, 2]]) {
    await receive({ type: 'question', id, title: 'Xoá file?', detail: 'File.delete("a")' });
    await page.click(`#q${id} button:text-is("${label}")`);
    check(`bấm "${label}" gửi đúng câu trả lời`, JSON.stringify(await lastCall('answer')) === JSON.stringify(['answer', id, allowed]));
  }

  // ---- kỹ năng
  await page.click('#skills-open');
  await receive({ type: 'skills', list: [{ name: 'tu-bep', description: 'Vẽ tủ bếp', on: true }] });
  const box = await page.locator('#skill-list input').boundingBox();
  check('ô tick kỹ năng 15 x 15', box.width === 15 && box.height === 15, box);
  await page.click('#skill-list input');
  check('bỏ tick thì tắt kỹ năng', JSON.stringify(await lastCall('toggle_skill')) === JSON.stringify(['toggle_skill', 'tu-bep', false]));

  // ---- cài đặt và đăng nhập
  await receive({ type: 'setup', state: 'missing', name: 'Claude', site: 'claude.ai' });
  check('chưa cài thì khóa ô nhập', await page.isDisabled('#text'));
  await page.click('#setup-go');
  check('bấm Cài đặt gửi install', (await lastCall('install')) !== null);
  await receive({ type: 'setup', state: 'ready', name: 'Claude', site: 'claude.ai' });
  check('cài và đăng nhập xong thì ẩn hướng dẫn, mở ô nhập', !(await page.isVisible('#setup')) && !(await page.isDisabled('#text')));

  check('không có lỗi JavaScript', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : `TẤT CẢ ĐẠT (${passed})`);
  process.exit(failures.length ? 1 : 0);
})();
