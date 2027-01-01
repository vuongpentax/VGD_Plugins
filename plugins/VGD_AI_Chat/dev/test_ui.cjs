// Test giao diện VGD AI Chat (ui/index.html): theme chung, thanh cuộn, ô tick, gửi tin, tin nháp, cấp độ quyền, token, hỏi cho phép, cài đặt.
// Chạy: node dev/test_ui.cjs (từ plugins/VGD_AI_Chat). Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
// Chỉ kiểm hành vi của trang bằng Chromium, không thay cho thử trong SketchUp thật.
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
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
  // Chụp ảnh giao diện để xem lại, chỉ khi có đặt VGD_SHOTS
  const shot = async name => { await page.waitForTimeout(300); await audit(name); if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') }); } };
  // Soát một màn hình: không gì tràn khung, chữ không bị cắt mà thiếu dấu ba chấm, nút đủ lớn, chữ đủ tương phản với nền
  const audit = async name => {
    const bad = await page.evaluate(() => {
      const lum = c => { const v = c.map(x => { x /= 255; return x <= 0.03928 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4; }); return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; };
      const rgb = s => s.match(/[\d.]+/g).map(Number);
      const back = el => { for (let e = el; e; e = e.parentElement) { const c = rgb(getComputedStyle(e).backgroundColor); if (c.length === 3 || c[3] > 0.5) return c.slice(0, 3); } return [255, 255, 255]; };
      const accent = back(document.querySelector('#send')).join(), out = [], menu = document.getElementById('menu');
      const open = document.getElementById('drawer').classList.contains('open');
      document.querySelectorAll('body *').forEach(el => {
        if (['STYLE', 'SCRIPT', 'OPTION'].includes(el.tagName) || el.closest('svg') || (el.closest('details:not([open])') && !el.closest('summary') && el.tagName !== 'DETAILS') || !el.offsetParent && getComputedStyle(el).position !== 'fixed') return;
        const r = el.getBoundingClientRect(), css = getComputedStyle(el), label = `${el.tagName}#${el.id || (el.closest('[id]') || el).id + ' ' + el.className}`;
        if (!r.width || !r.height) return;
        const inLog = el.closest('#log'), scrolls = el.closest('pre, .table');
        if (!open && !scrolls && (r.left < -0.5 || r.right > innerWidth + 0.5)) out.push('tràn ngang ' + label);
        if (!inLog && !el.closest('#pins, #drawer') && (!menu.contains(el) || el === menu) && (r.top < -0.5 || r.bottom > innerHeight + 0.5)) out.push('tràn dọc ' + label);
        if (el.tagName === 'BUTTON' && !el.classList.contains('link') && el.id !== 'folder' && (r.height < 22 || r.width < 22)) out.push(`nút nhỏ ${label} ${r.width}x${r.height}`);
        const own = [...el.childNodes].some(n => n.nodeType === 3 && n.textContent.trim());
        if (!own || el.disabled) return;
        if (el.scrollWidth > el.clientWidth + 1 && css.overflow === 'hidden' && css.textOverflow !== 'ellipsis') out.push('chữ bị cắt ' + label);
        const bg = back(el), a = lum(rgb(css.color).slice(0, 3)), b = lum(bg), ratio = (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
        if (bg.join() !== accent && ratio < 4.5) out.push(`chữ mờ ${label} ${ratio.toFixed(2)}`);
      });
      const box = id => { const e = document.getElementById(id), r = e.getBoundingClientRect(); return r.height ? [id, Math.round(r.left), Math.round(r.top), Math.round(r.right), Math.round(r.bottom)] : null; };
      return { out: [...new Set(out)], boxes: ['file', 'folder', 'log', 'welcome', 'composer', 'text', 'add', 'send', 'stop', 'mode', 'model', 'limits', 'menu', 'undo', 'doing'].map(box).filter(Boolean).map(b => b.join(' ')) };
    });
    check(`soát màn hình ${name}`, bad.out.length === 0, bad.out);
    console.log('     ' + bad.boxes.join(' | '));
  };
  const fits = () => page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.getElementById('main').getBoundingClientRect().left === 0);
  await receive({ type: 'state', tab: 't1', file: 'tu.skp', folder: 'C:/duan', running: false,
    log: Array.from({ length: 60 }, (_, i) => ({ role: 'assistant', text: 'Dòng ' + i })),
    old: [] });

  // ---- theme chung và chuẩn điều khiển
  check('thân trang dùng vgd-ui', await page.evaluate(() => document.body.classList.contains('vgd-ui')));
  check('không hiện thanh cuộn dọc', await page.evaluate(() => {
    const log = document.getElementById('log');
    return log.scrollHeight > log.clientHeight && log.offsetWidth === log.clientWidth;
  }));
  const drawerWidth = () => page.evaluate(() => document.getElementById('drawer').getBoundingClientRect().width);
  check('ngăn bên trái đóng sẵn, phím Tab không đi vào được', (await drawerWidth()) === 0 && !(await page.isVisible('#theme')));
  const wide = await page.evaluate(() => document.getElementById('main').getBoundingClientRect().width);
  await page.click('#drawer-open');
  await page.waitForTimeout(90);
  const half = await drawerWidth();
  check('ngăn trượt ra từ từ', half > 0 && half < 250, half);
  await page.waitForTimeout(300);
  check('ngăn mở thì đẩy khung chat sang phải, không đè, không xếp lại chữ', await page.evaluate(w => { const m = document.getElementById('main').getBoundingClientRect(); return m.left === 250 && m.width === w; }, wide));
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
  await page.mouse.click(400, 300);
  await page.waitForTimeout(300);
  check('bấm vào khung chat thì ngăn đóng lại', (await drawerWidth()) === 0 && await page.isHidden('#theme') && await fits());

  // ---- gửi tin nhắn
  await page.fill('#text', 'vẽ tủ');
  await page.press('#text', 'Shift+Enter');
  check('Shift+Enter chỉ xuống dòng', (await lastCall('send')) === null);
  await page.fill('#text', 'vẽ tủ');
  await page.press('#text', 'Enter');
  check('Enter gửi tin nhắn', JSON.stringify(await lastCall('send')) === JSON.stringify(['send', 'vẽ tủ', [], true, 't1', [], [], [], []]), await lastCall('send'));
  await receive({ type: 'message', role: 'assistant', text: '<img src=x onerror="window.hong=1"> **đậm**' });
  check('chữ từ model không thành thẻ HTML', await page.evaluate(() => !document.querySelector('#messages img') && !window.hong));

  // ---- đang đọc phần trên thì không bị giật xuống
  const scroll = () => page.evaluate(() => { const l = document.getElementById('log'); return [l.scrollTop, l.scrollHeight - l.clientHeight - l.scrollTop]; });
  check('chữ mới thì tự cuộn xuống khi đang ở cuối', (await scroll())[1] < 5, await scroll());
  await page.evaluate(() => { document.getElementById('log').scrollTop = 100; });
  await receive({ type: 'delta', text: 'đang viết' });
  await receive({ type: 'message', role: 'assistant', text: 'Viết xong' });
  check('đang kéo lên đọc thì giữ nguyên chỗ', (await scroll())[0] === 100, await scroll());
  await receive({ type: 'message', role: 'user', text: 'câu mới' });
  check('mình gửi tin thì về cuối', (await scroll())[1] < 5, await scroll());

  // ---- tin nháp
  await page.fill('#text', 'đang gõ dở');
  await page.waitForTimeout(350);
  check('đang gõ thì cất tin nháp', JSON.stringify(await lastCall('draft')) === JSON.stringify(['draft', 'đang gõ dở', [], true, 't1', [], []]), await lastCall('draft'));
  await page.fill('#text', '');

  // ---- cấp độ quyền
  const modes = [['default', 'Manual', 'Hỏi trước.'], ['acceptEdits', 'Accept edits', 'Tự sửa.'], ['plan', 'Plan', 'Chỉ xem.'], ['auto', 'Auto', 'Tự làm.'], ['bypassPermissions', 'Bypass permissions', 'Không hỏi.']];
  await receive({ type: 'mode', value: 'acceptEdits', modes, planned: false });
  const items = () => page.evaluate(() => [...document.querySelectorAll('#menu button')].map(b => [b.firstChild.textContent, b.lastElementChild && b.lastElementChild.textContent, b.getAttribute('aria-checked')]));
  check('nút ghi cấp đang dùng', (await page.textContent('#mode')) === 'Accept edits' && !(await page.isVisible('#mode-note')));
  await page.click('#mode');
  check('đủ năm cấp, đúng thứ tự, có lời giải thích, đánh dấu cấp đang dùng', JSON.stringify((await items()).slice(0, 5)) === JSON.stringify(modes.map(m => [m[1], m[2], String(m[0] === 'acceptEdits')])), await items());
  check('nói rõ cấp nào cũng hỏi khi xoá, lưu đè', (await page.textContent('#menu p')).includes('xoá file, lưu đè cũng hỏi'));
  const saving = (await items())[5];
  check('ô lưu file đang mở nằm dưới các cấp, mặc định tắt, nói rõ việc gì vẫn hỏi', saving[0] === 'Được lưu file đang mở' && saving[2] === 'false' && saving[1].startsWith('Đang tắt') && saving[1].includes('lưu tên khác'), saving);
  await page.click('#menu [role=menuitemcheckbox]');
  check('bấm ô thì báo cho plugin là bật', JSON.stringify(await lastCall('save_open')) === JSON.stringify(['save_open', true]), await lastCall('save_open'));
  await receive({ type: 'mode', value: 'acceptEdits', modes, planned: false, save_open: true });
  await page.click('#mode');
  check('đang bật thì đánh dấu, bấm lần nữa là tắt, con trỏ vẫn ở cấp đang dùng', (await items())[5][2] === 'true' && await page.evaluate(() => document.activeElement.firstChild.textContent === 'Accept edits'));
  await page.click('#menu [role=menuitemcheckbox]');
  check('bấm lần nữa thì báo tắt', JSON.stringify(await lastCall('save_open')) === JSON.stringify(['save_open', false]));
  await receive({ type: 'mode', value: 'acceptEdits', modes, planned: false });
  await page.click('#mode');
  await page.keyboard.press('ArrowDown'); await page.keyboard.press('Enter');
  check('chọn cấp khác bằng phím thì báo cho plugin', JSON.stringify(await lastCall('pick_mode')) === JSON.stringify(['pick_mode', 'plan']) && !(await page.isVisible('#menu')), await lastCall('pick_mode'));
  await receive({ type: 'mode', value: 'bypassPermissions', modes, planned: false });
  check('Bypass có chữ cảnh báo luôn hiện', await page.isVisible('#mode-note') && (await page.innerText('#mode-note')).trim() === 'Không hỏi.');
  const six = [...modes, ['toanQuyen', 'Toàn quyền', 'Không hỏi câu nào.']], shadow = () => page.evaluate(() => document.body.classList.contains('full'));
  await receive({ type: 'mode', value: 'toanQuyen', modes: six, planned: false });
  check('Toàn quyền luôn hiện chữ đang bật và nút tắt', (await page.innerText('#mode-note')).includes('Đang bật Toàn quyền: không hỏi câu nào.') && await page.isVisible('#full-off') && await shadow(), await page.innerText('#mode-note'));
  if (process.env.VGD_SHOTS) await page.screenshot({ path: process.env.VGD_SHOTS + '/toan_quyen.png' });
  await page.click('#full-off');
  check('bấm Tắt là về Accept edits', JSON.stringify(await lastCall('pick_mode')) === JSON.stringify(['pick_mode', 'acceptEdits']));
  await receive({ type: 'mode', value: 'bypassPermissions', modes: six, planned: false });
  check('đổi cấp khác thì hết dấu Toàn quyền', !(await shadow()) && !(await page.isVisible('#full-off')));
  // ---- Bản cũ
  await page.evaluate(() => document.getElementById('kept-open').click());
  check('mở mục Bản cũ thì hỏi danh sách', await page.isVisible('#kept') && (await lastCall('kept')) !== null);
  await receive({ type: 'kept', total: '12 MB', said: null, bad: false, list: [{ id: 'k1', luc: '31/12/2026 02:10:00', viec: 'write', goc: 'D:/du an/<b>tu.skp', co: '12 MB', ban: true }, { id: 'k2', luc: '31/12/2026 02:11:00', viec: 'bo_qua', goc: 'C:/Windows/a.ini', vi: 'chỗ của Windows', co: null, ban: false }] });
  const rows = await page.evaluate(() => [...document.querySelectorAll('#kept-list .rule')].map(r => [r.querySelector('b').textContent, r.textContent.includes('chỗ của Windows'), r.querySelectorAll('button').length]));
  check('mỗi bản một dòng, có bản cũ mới có nút Lấy lại', JSON.stringify(rows) === JSON.stringify([['<b>tu.skp', false, 1], ['a.ini', true, 0]]) && (await page.innerText('#kept-about')).includes('12 MB') && await fits(), rows);
  if (process.env.VGD_SHOTS) await page.screenshot({ path: process.env.VGD_SHOTS + '/ban_cu.png' });
  await page.click('#kept-list button');
  check('bấm Lấy lại thì gửi đúng mã', JSON.stringify(await lastCall('kept_back')) === JSON.stringify(['kept_back', 'k1']));
  await receive({ type: 'kept', total: '12 MB', said: 'Đã lấy lại D:/du an/tu.skp.', bad: false, list: [] });
  check('báo kết quả ngay trong mục', (await page.innerText('#kept-said')).includes('Đã lấy lại'));
  await page.click('#kept-close');
  check('đóng được mục Bản cũ', !(await page.isVisible('#kept')));
  await page.setViewportSize({ width: 340, height: 640 });
  check('khung hẹp vẫn đủ nút, không tràn', await fits() && await page.evaluate(() => ['send', 'model', 'mode'].every(id => { const r = document.getElementById(id).getBoundingClientRect(); return r.width > 20 && r.left >= 0 && r.right <= innerWidth; })));
  await page.setViewportSize({ width: 420, height: 720 });
  await page.keyboard.press('Control+Shift+M');
  check('Ctrl+Shift+M mở bảng chọn cấp', await page.isVisible('#menu') && await page.evaluate(() => document.activeElement.getAttribute('aria-checked') === 'true'));
  await page.keyboard.press('Escape');
  check('Esc đóng bảng, con trỏ về nút', !(await page.isVisible('#menu')) && await page.evaluate(() => document.activeElement.id === 'mode'));

  // ---- model: tên và số phiên bản lấy từ công cụ của hãng
  const claude = { id: 'claude', label: 'Claude', listed: true, reports: true, models: [['claude:', 'Opus 5.6', 'claude-opus-5-6'], ['claude:fable', 'Fable 5.2', 'claude-fable-5-2'], ['claude:haiku', 'Haiku 5.5', 'claude-haiku-5-5']] };
  const gpt = { id: 'openai', label: 'ChatGPT', listed: false, reports: false, models: [['openai:', 'Mặc định', null]] };
  const models = more => receive({ type: 'models', value: 'claude:', groups: [claude, gpt], busy: false, ready: true, ...more });
  await models({});
  check('nút model ghi đúng phiên bản, không ghi "Mặc định"', (await page.textContent('#model')) === 'Opus 5.6' && (await page.getAttribute('#model', 'title')).includes('claude-opus-5-6'));
  await page.click('#model');
  check('bảng model: hãng đang dùng mở sẵn, mỗi dòng có mã model thật', JSON.stringify((await items()).slice(1, 4)) === JSON.stringify([['Mặc định', 'Hiện là Opus 5.6 (claude-opus-5-6)', 'true'], ['Fable 5.2', 'claude-fable-5-2', 'false'], ['Haiku 5.5', 'claude-haiku-5-5', 'false']]), await items());
  await page.click('#menu .group:has-text("ChatGPT")');
  check('bấm tên hãng khác thì xổ ra, nói rõ khi chưa biết phiên bản và khi hãng không báo lại', (await items()).some(i => i[0] === 'Mặc định' && i[1] === 'Chưa biết là bản nào') && (await page.textContent('#menu p')).startsWith('ChatGPT không báo lại'));
  await page.click('#menu .group:has-text("Claude")');
  await page.click('#menu button:has-text("Fable 5.2")');
  check('chọn model', JSON.stringify(await lastCall('pick_model')) === JSON.stringify(['pick_model', 'claude:fable']));
  await page.click('#model');
  await page.click('#menu button:has-text("Cập nhật danh sách")');
  check('nút cập nhật danh sách model', (await lastCall('read_models')) !== null);
  await models({ value: 'openai:' });
  check('chưa hỏi được thì ghi rõ là mặc định của hãng', (await page.textContent('#model')) === 'ChatGPT mặc định');
  await models({});
  const signed = async by => { await receive({ type: 'message', role: 'user', text: 'x' }); await receive({ type: 'message', role: 'assistant', text: 'xong' }); await receive({ type: 'by', value: { engine: 'Claude', asked: 'Opus 5.6', answered: [], ids: [], reports: true, ...by } }); return page.textContent('#messages .by:last-child'); };
  const line1 = await signed({ answered: ['Opus 5.6'], ids: ['claude-opus-5-6'], work: 72.4, new: 530, cached: 21000, out: 1090 });
  check('dưới câu trả lời ghi model đã trả lời, thời gian, token', line1 === 'Opus 5.6 · 1 phút 12 giây · gửi 21,5k, trả lời 1,1k', line1);
  check('công cụ tự đổi model thì ghi rõ cả hai', (await signed({ asked: 'Fable 5.2', answered: ['Fable 5.2', 'Opus 5'], ids: ['a', 'b'] })) === 'Fable 5.2, Opus 5' && (await signed({ asked: 'Fable 5.2', answered: ['Opus 5'], ids: ['b'] })) === 'Opus 5 (đã chọn Fable 5.2)');
  check('hãng không báo thì chỉ nói là model đã chọn', (await signed({ engine: 'ChatGPT', asked: 'GPT-6.3-Astra', ids: ['gpt-6.3-astra'], reports: false })) === 'Đã chọn GPT-6.3-Astra' && (await page.getAttribute('#messages .by:last-child', 'title')).includes('không báo lại'));
  check('không biết model thì nói không biết', (await signed({ engine: 'ChatGPT', asked: null, reports: false })) === 'ChatGPT, chưa rõ model');

  // ---- các bước bot đã làm
  await receive({ type: 'message', role: 'steps', text: 'Đang xem model\nĐang dựng hình\nĐang dựng hình\nĐang dùng <b>x' });
  check('các bước được thu gọn', (await page.textContent('#messages .steps:last-child summary')) === 'Đã làm 4 bước' && !(await page.isVisible('#messages .steps:last-child li >> nth=0')));
  await page.click('#messages .steps:last-child summary');
  check('bấm thì xổ ra, gộp việc lặp, chữ không thành thẻ HTML', (await page.locator('#messages .steps:last-child li').allTextContents()).join('|') === 'Xem model|Dựng hình (2 lần)|Dùng <b>x');

  // ---- nút thêm, ô nhắn, nút xuống cuối
  await page.click('#add');
  check('nút thêm có tệp, dạy bot; chưa mở SketchUp thì không có comment', (await items()).map(i => i[0]).join() === 'Thêm tệp từ máy,Dạy bot');
  const [chooser] = await Promise.all([page.waitForEvent('filechooser'), page.click('#menu button:has-text("Thêm tệp")')]);
  await chooser.setFiles({ name: 'a.png', mimeType: 'image/png', buffer: Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64') });
  await page.waitForSelector('#images img');
  check('ảnh từ máy hiện trong ô nhắn', (await page.getAttribute('#images img', 'src')).startsWith('data:image/png;base64,'));
  await page.click('#images .thumb');
  check('bấm ảnh sắp gửi thì xem, không mất ảnh', await page.isVisible('#viewer') && (await page.locator('#images img').count()) === 1);
  await page.keyboard.press('Escape');
  await page.click('#images .remove');
  check('dấu X trên ảnh thì bỏ ảnh', !(await page.isVisible('#viewer')) && (await page.locator('#images img').count()) === 0);
  const tall = () => page.evaluate(() => document.getElementById('text').offsetHeight);
  const low = await tall();
  await page.fill('#text', 'a\nb\nc\nd\ne');
  check('ô nhắn cao dần theo chữ', (await tall()) > low + 30);
  await page.fill('#text', '');
  check('xoá chữ thì ô thấp lại', (await tall()) === low);
  await page.evaluate(() => { document.getElementById('log').scrollTop = 0; });
  await page.waitForTimeout(60);
  await page.click('#down');
  await page.waitForTimeout(60);
  check('nút xuống cuối chỉ hiện khi đang đọc phần trên', (await scroll())[1] < 5 && !(await page.isVisible('#down')));
  check('chưa có kế hoạch thì không hiện nút làm luôn', !(await page.isVisible('#plan')));
  await receive({ type: 'mode', value: 'plan', modes, planned: true });
  await page.click('#plan button:text-is("Làm, hỏi từng bước (Manual)")');
  check('bấm làm theo kế hoạch', JSON.stringify(await lastCall('go')) === JSON.stringify(['go', 'default']) && !(await page.isVisible('#plan')));
  await receive({ type: 'running', value: true });
  check('đang chạy thì khoá nút chọn cấp, nút Gửi đổi thành nút Dừng', await page.isDisabled('#mode') && await page.isVisible('#stop') && !(await page.isVisible('#send')));
  await receive({ type: 'running', value: false });

  // ---- token và nhắc mở chat mới
  const usage = value => receive({ type: 'usage', value });
  check('chưa có số thì không hiện độ dài chat', !(await page.textContent('#limits summary')).includes('Chat') && !(await page.isVisible('#long')));
  await usage({ new: 530, cached: 21000, out: 1090, context: 12345 });
  const line = await page.textContent('#usage');
  check('hiện token của lượt và độ dài chat', line === 'Token lượt này: gửi mới 530, đọc lại 21,0k, trả lời 1,1k. Chat đang dài 12,3k.', line);
  check('độ dài chat luôn hiện ở dòng cuối', (await page.textContent('#limits summary')).trim().startsWith('Chat 12,3k token · '), await page.textContent('#limits summary'));
  check('chat còn ngắn thì không nhắc', !(await page.isVisible('#long')));
  await usage({ new: 10418, out: 589 });
  check('không báo phần đọc lại thì không ghi', (await page.textContent('#usage')) === 'Token lượt này: gửi 10,4k (tính cả phần đọc lại), trả lời 589.', await page.textContent('#usage'));
  await usage({ new: 5, out: 2, work: 72.4, wait: 20 });
  check('hiện thời gian làm, tách lúc chờ bấm', (await page.textContent('#usage')) === 'Làm trong 1 phút 12 giây (chờ anh/chị bấm 20 giây). Token lượt này: gửi 5 (tính cả phần đọc lại), trả lời 2.', await page.textContent('#usage'));
  await usage({ work: 3605, wait: 0 });
  check('hãng không báo token thì nói rõ, không hiện số 0', (await page.textContent('#usage')) === 'Làm trong 1 giờ. Lượt này công cụ không báo số token.', await page.textContent('#usage'));

  // ---- đồng hồ lúc đang làm
  const clock = () => page.textContent('#clock');
  await receive({ type: 'running', value: true });
  await receive({ type: 'clock', seconds: 64, ticking: true });
  check('đồng hồ hiện phút và giây', (await clock()) === '1:04' && await page.isVisible('#clock'), await clock());
  await page.waitForTimeout(1300);
  check('đồng hồ tự chạy', ['1:05', '1:06'].includes(await clock()), await clock());
  await receive({ type: 'question', id: 90, title: 'Cho phép?', files: [], detail: 'x', permanent: false, again: false });
  await receive({ type: 'clock', seconds: 66, ticking: false });
  await page.waitForTimeout(1300);
  check('chờ bấm thì đồng hồ đứng', (await clock()) === '1:06' && (await page.textContent('#activity')).startsWith('Đang chờ'), await clock());
  await receive({ type: 'clock', seconds: 66, ticking: true });
  check('bấm xong thì báo làm tiếp', (await page.textContent('#activity')) === 'Đang làm tiếp…');
  await receive({ type: 'running', value: false });
  check('xong thì ẩn đồng hồ', !(await page.isVisible('#clock')));

  // ---- hạn mức 5 giờ và tuần
  const limits = value => receive({ type: 'limits', name: 'Claude', can_read: false, busy: false, failed: false, ...value });
  const short = async () => (await page.textContent('#limits summary')).trim();
  await usage(null);
  const later = Math.floor(Date.now() / 1000) + 3 * 86400;
  await limits({});
  check('chưa có số hạn mức thì nói rõ', (await short()) === 'Hạn mức Claude: chưa có số' && !(await page.isVisible('#limits-note')), await short());
  await limits({ at: later - 3 * 86400, windows: [{ minutes: 300, used: 42, resets: later }, { minutes: 10080, used: 17, resets: later }] });
  check('hiện cả hai mức', (await short()) === '5 giờ 42% · tuần 17%', await short());
  await page.click('#limits summary');
  check('bấm thì mở ra thanh mức dùng và giờ mở lại, nằm gọn trong khung', /42%, mở lại \d\d:\d\d ngày \d+\/\d+/.test(await page.textContent('#limits-bars')) && (await page.locator('#limits .limit').count()) === 2 && await page.isVisible('#limits-page') && !(await page.isVisible('#limits-read')) && await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
  await page.click('#limits-page');
  check('nút mở trang hạn mức', (await lastCall('open_limits')) !== null);
  await limits({ windows: [{ minutes: 300, used: 95, resets: later }, { minutes: 10080, used: 17, resets: 5 }] });
  check('gần hết thì đổi màu, mức đã qua giờ mở lại thì bỏ', !(await short()).includes('tuần') && await page.evaluate(() => document.getElementById('limits').classList.contains('high')), await short());
  await limits({ name: 'Gemini', can_read: true, at: 1, text: '<b>60% left' });
  check('chữ hãng in ra không thành thẻ HTML', (await page.textContent('#limits-text')) === '<b>60% left' && await page.isVisible('#limits-text'));
  await page.click('#limits-read');
  check('nút Cập nhật', (await lastCall('read_limits')) !== null);
  await limits({ name: 'Gemini', can_read: true, busy: true });
  check('đang hỏi thì khoá nút', await page.isDisabled('#limits-read') && (await short()).endsWith('đang hỏi…'));
  await limits({ name: 'Gemini', can_read: true, failed: true });
  check('hỏi không được thì báo', (await page.textContent('#limits-note')).startsWith('Chưa hỏi được hạn mức Gemini'));
  await page.click('#limits summary');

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
  check('hãng không báo số thì ẩn hết', await page.evaluate(() => document.getElementById('usage').hidden) && !(await short()).includes('Chat') && !(await page.isVisible('#long')));

  // ---- hỏi cho phép
  for (const [label, allowed, again, id] of [['Cho phép', true, false, 1], ['Không', false, false, 2], ['Cho phép hết lượt này', true, true, 3]]) {
    await receive({ type: 'question', id, title: 'Cho phép lưu hoặc xuất file?', files: ['<b>a.pdf'], detail: 'doc.export("a.pdf")\n'.repeat(id === 1 ? 20 : 1), permanent: true, again: true });
    if (id === 1) {
      const text = await page.textContent('#q1');
      check('câu hỏi có tên file và lời nhắc, chữ không thành thẻ HTML', text.includes('File: <b>a.pdf') && text.includes('Ctrl+Z không lấy lại được'));
      check('lệnh dài được thu gọn, bấm mới hiện', !(await page.isVisible('#q1 pre')));
      await page.click('#q1 summary');
      check('bấm Xem lệnh thì hiện lệnh', await page.isVisible('#q1 pre'));
      check('khung hỏi nằm gọn trong khung chat', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    }
    await page.click(`#q${id} button:text-is("${label}")`);
    check(`bấm "${label}" gửi đúng câu trả lời`, JSON.stringify(await lastCall('answer')) === JSON.stringify(['answer', id, allowed, again]));
  }
  await receive({ type: 'question', id: 4, title: 'Cho phép xoá file?', files: [], detail: 'x', permanent: true, again: false });
  check('lệnh ngắn thì hiện sẵn', await page.isVisible('#q4 pre'));
  check('việc xoá file không có nút cho phép hết lượt', (await page.locator('#q4 button').count()) === 2);
  await receive({ type: 'running', value: false });

  await receive({ type: 'question', id: 5, title: 'Cho phép làm theo comment của người khác?', files: [], detail: 'Comment 2 (Hà): <img src=x>' + ' dài'.repeat(80), permanent: false, again: false, comment: true });
  check('comment của người khác: hiện sẵn nội dung, chữ không thành thẻ HTML', await page.isVisible('#q5 .strange') && (await page.textContent('#q5')).includes('Comment 2 (Hà): <img src=x>') && (await page.locator('#q5 details, #q5 img').count()) === 0);
  await receive({ type: 'running', value: false });

  // ---- comment ghim trên model
  const pin = (n, more) => ({ uid: 'aa' + n, n, text: 'sửa <b>' + n, by: 'Hà', at: '25/12/2026 09:00', done: null, mine: true, allowed: true, lost: false, place: 'Tủ › Hộc', replies: [], ...more });
  const pins = more => receive({ type: 'pins', tool: false, draft: null, unsaved: false, always: true, list: [], file: 'tu.skp', known: true, waiting: ((more && more.list) || []).filter(p => !p.done).length, ...more });
  const last = async (name, args) => JSON.stringify(await lastCall(name)) === JSON.stringify([name, ...args]);
  await receive({ type: 'programs', folder: '', list: [{ id: 'su', name: 'SketchUp', state: 'dong', file: null, path: '', count: 0 }] });
  check('chưa mở SketchUp thì không có nút Comment', !(await page.isVisible('#pins-open')));
  await receive({ type: 'programs', folder: '', list: [{ id: 'su', name: 'SketchUp', state: 'mo', file: 'tu.skp', path: 'C:/duan/tu.skp', count: 1 }] });
  await page.click('#add');
  check('mở SketchUp thì nút thêm có comment', (await items()).map(i => i[0]).join() === 'Thêm tệp từ máy,Đặt comment lên model SketchUp,Dạy bot');
  await page.click('#add');
  await pins({ known: false, waiting: 2 });
  check('chưa mở ngăn vẫn biết còn mấy comment', (await page.textContent('#pins-count')) === '2');
  await page.click('#pins-open');
  check('chưa có trả lời của SketchUp thì nói đang hỏi, ghi rõ file nào', (await page.textContent('#pin-note')) === 'Đang hỏi SketchUp…' && (await page.textContent('#pin-file')) === 'Comment trên tu.skp');
  await pins({});
  check('bấm Comment thì mở ngăn và bật công cụ đặt', await page.isVisible('#pins') && await last('pins_open', [true]));
  await pins({ tool: true, draft: { place: 'Tủ <i>› Hộc' } });
  check('bấm vào món thì có ô gõ, con trỏ nằm sẵn', await page.evaluate(() => document.activeElement.id === 'pin-text') && (await page.textContent('#pin-draft strong')) === 'Comment cho: Tủ <i>› Hộc');
  await page.press('#pin-text', 'Enter');
  check('gõ trống thì không lưu', (await lastCall('pin_add')) === null);
  await page.click('.mic[data-for=pin-text]');
  await receive({ type: 'voice', state: 'on', language: 'vi' });
  check('ô comment cũng nói được, lời dẫn nằm ngay dưới ô đó', await page.evaluate(() => document.activeElement.id === 'pin-text' && document.getElementById('voice').parentElement.id === 'pin-draft'));
  await page.fill('#pin-text', 'cao thêm 50');
  await pins({ tool: true, draft: { place: 'Tủ' } });
  check('danh sách vẽ lại thì giữ chữ đang gõ', (await page.inputValue('#pin-text')) === 'cao thêm 50');
  await page.press('#pin-text', 'Enter');
  check('Enter lưu comment', await last('pin_add', ['cao thêm 50']));
  await pins({ unsaved: true, list: [pin(1, { done: '25/12/2026 10:00' }), pin(2, { replies: [{ at: '', text: 'Đã <u>xong' }] }), pin(3, { mine: false, allowed: false }), pin(4, { lost: true })] });
  check('nút Comment ghi số chưa xong, cái xong nằm cuối', (await page.textContent('#pins-count')) === '3' && (await page.getAttribute('#pins-open', 'aria-label')) === 'Comment, 3 chưa xong' && (await page.evaluate(() => [...document.querySelectorAll('.pin')].map(p => p.id).join())) === 'pin-aa2,pin-aa3,pin-aa4,pin-aa1');
  check('chữ và câu trả lời không thành thẻ HTML', (await page.textContent('#pin-aa2')).includes('sửa <b>2') && (await page.textContent('#pin-aa2 .reply')) === 'Đã <u>xong');
  check('nhắc lưu file, báo món bị mất', (await page.textContent('#pin-note')).includes('nhớ lưu') && (await page.textContent('#pin-aa4')).includes('Món đã bị xoá'));
  check('comment người khác: ghi tên, không sửa được chữ', (await page.textContent('#pin-aa3')).includes('Người khác viết: Hà') && (await page.locator('#pin-aa3 button:text-is("Sửa")').count()) === 0);
  await page.click('#pin-aa3 button:text-is("Cho làm theo")');
  check('bấm Cho làm theo', await last('pin_allow', ['aa3']));
  await page.click('#pin-aa2 input');
  check('chỉ người dùng tick Xong', await last('pin_done', ['aa2', true]));
  await page.click('#pin-aa2 button:text-is("Tới chỗ")');
  check('bấm Tới chỗ', await last('pin_show', ['aa2']));
  await page.click('#pin-aa2 button:text-is("Sửa")');
  await page.fill('#pin-aa2 textarea', 'chữ mới');
  await pins({ list: [pin(2)] });
  check('đang sửa thì danh sách vẽ lại không làm mất chữ', (await page.inputValue('#pin-aa2 textarea')) === 'chữ mới');
  await page.click('#pin-aa2 button:text-is("Lưu")');
  check('lưu chữ đã sửa', await last('pin_edit', ['aa2', 'chữ mới']) && (await page.locator('.pin').count()) === 1);
  await page.click('#pin-aa2 button:text-is("Xoá")');
  check('bấm Xoá', await last('pin_delete', ['aa2']));
  await page.click('#pins-open');
  check('bấm lần nữa thì đóng ngăn, tắt công cụ', !(await page.isVisible('#pins')) && await last('pins_open', [false]));
  await receive({ type: 'pin_focus', uid: 'aa2' });
  check('bấm số trên model thì mở ngăn và tô đúng comment', await page.isVisible('#pins') && await page.evaluate(() => document.getElementById('pin-aa2').classList.contains('found')));
  await page.setViewportSize({ width: 340, height: 640 });
  check('khung hẹp: ngăn Comment và hàng nút trên không tràn', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.getElementById('new').getBoundingClientRect().right <= innerWidth));
  await page.setViewportSize({ width: 420, height: 720 });
  await pins({ always: false });
  check('SketchUp 2022: nói rõ khi nào mới thấy số', (await page.textContent('#pin-note')).includes('SketchUp 2022'));
  await page.click('#pins-open');

  // ---- danh sách đánh số
  await receive({ type: 'message', role: 'assistant', text: '1. Một\n   - con\n2. Hai\n\nxen giữa\n3. Ba' });
  const numbers = await page.evaluate(() => [...document.querySelectorAll('#messages .msg:last-child ol > li')].map(li => li.value));
  check('danh sách giữ đúng số khi có dòng chen giữa', numbers.join() === '1,2,3', numbers);

  // ---- bảng và link
  const say = text => receive({ type: 'message', role: 'assistant', text });
  const lastHtml = () => page.evaluate(() => document.querySelector('#messages .msg:last-child').innerHTML);
  await say('Kích thước:\n| Món | Cỡ |\n|---|--:|\n| Hông **trái** | 600 |\n| <b>Nóc | 1200 |\nxong');
  check('bảng hiện thành bảng, số canh phải', (await page.locator('#messages .msg:last-child td').allTextContents()).join() === 'Hông trái,600,<b>Nóc,1200' && (await css('#messages .msg:last-child td.right', 'textAlign')) === 'right');
  await say('| ' + Array.from({ length: 14 }, (_, i) => 'Cột dài số ' + i).join(' | ') + ' |\n|' + '---|'.repeat(14) + '\n| 1 |');
  check('bảng rộng thì kéo ngang trong khung, không làm tràn khung chat', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.getElementById('log').scrollWidth <= document.getElementById('log').clientWidth));
  await say('a | b không phải bảng');
  check('dấu gạch đứng thường thì giữ nguyên', (await lastHtml()) === '<p>a | b không phải bảng</p>');
  await say('Xem [trang giá](https://a.com/x?a=1&b=2), **https://b.vn/y**.');
  await page.click('#messages .msg:last-child .link >> nth=0');
  check('bấm link thì nhờ SketchUp mở trình duyệt, khung chat không đổi trang', JSON.stringify(await lastCall('open_link')) === JSON.stringify(['open_link', 'https://a.com/x?a=1&b=2']) && page.url().startsWith('file:'));
  check('link có tên khác địa chỉ thì hiện tên trang thật, địa chỉ trần không dính dấu chấm', (await page.textContent('#messages .msg:last-child')) === 'Xem trang giá (a.com), https://b.vn/y.' && await page.evaluate(() => [...document.querySelectorAll('#messages .msg:last-child .link')].pop().dataset.link === 'https://b.vn/y'));
  const nasty = ['[<img src=x onerror=hong=1>](https://a.com/"onmouseover="hong=1)', '[x](javascript:hong=1)', '| <img src=x onerror=hong=1> |\n|---|\n| <script>hong=1</script> |', 'https://a.com/"onclick="hong=1', '[a](https://a.com/x) <a href="javascript:hong=1">b</a>', "[a](https://a.com/'onclick='hong=1)"];
  for (const text of nasty) await say(text);
  check('chữ từ bot không thành thẻ HTML, không chạy được lệnh, kể cả trong bảng và link', await page.evaluate(() => {
    document.querySelectorAll('#messages .link').forEach(l => l.dispatchEvent(new MouseEvent('mouseover', { bubbles: true })));
    const allowed = ['P', 'DIV', 'TABLE', 'THEAD', 'TBODY', 'TR', 'TH', 'TD', 'BUTTON', 'SMALL', 'SPAN', 'B', 'CODE', 'PRE', 'UL', 'OL', 'LI'];
    const all = [...document.querySelectorAll('#messages .assistant *')];
    return !window.hong && all.every(e => allowed.includes(e.tagName)) && all.every(e => [...e.attributes].every(a => ['class', 'type', 'title', 'data-link', 'data-path', 'value'].includes(a.name)));
  }));

  // ---- file, thư mục bot nhắc tới: có thật thì thành nút, không thì để chữ thường
  const spots = () => page.evaluate(() => [...document.querySelectorAll('#messages .msg:last-child .spot')].map(s => s.dataset.path));
  const PDF = 'file:///D:/D A N  M A U/2026.01.02 bo cua/Mat bang (tang 1).pdf';
  await say(`Đã xuất [Mat bang.pdf](<${PDF}>) và [Bang ke](file:///D:/a%20b/ke.xlsx).`);
  check('link file bot viết: không hiện nguyên chữ [..](<file:///..>), đường dẫn có dấu cách, dấu ngoặc vẫn đủ', JSON.stringify(await spots()) === JSON.stringify([PDF, 'file:///D:/a%20b/ke.xlsx']) && !(await page.textContent('#messages .msg:last-child')).includes('](') , [await spots(), await page.textContent('#messages .msg:last-child')]);
  await page.waitForTimeout(450);
  const wondered = await lastCall('places');
  check('hỏi máy xem có thật không', wondered !== null && wondered[1].includes(PDF), wondered);
  await receive({ type: 'places', list: { [PDF]: { path: 'D:/D A N  M A U/2026.01.02 bo cua/Mat bang (tang 1).pdf', folder: false, opens: true } } });
  check('có thật thì thành nút, chưa thấy thì vẫn là chữ kèm đường dẫn', (await page.textContent('#messages .msg:last-child')).trim() === 'Đã xuất Mat bang.pdf và Bang ke (file:///D:/a%20b/ke.xlsx).' && await page.locator('#messages .msg:last-child .spot button').count() === 2, await page.textContent('#messages .msg:last-child'));
  await page.click('#messages .msg:last-child .spot .link');
  check('bấm tên thì mở file', JSON.stringify(await lastCall('open_place')) === JSON.stringify(['open_place', 'D:/D A N  M A U/2026.01.02 bo cua/Mat bang (tang 1).pdf', false]), await lastCall('open_place'));
  await page.click('#messages .msg:last-child .beside');
  check('nút bên cạnh thì mở thư mục', (await lastCall('open_place'))[2] === true);
  await shot('light_file_bam_duoc');
  for (const [text, wanted] of [
    ['Lưu ở `D:\\Du an\\Tủ bếp.skp`, xong.', ['D:\\Du an\\Tủ bếp.skp']], ['File D:/Du an A/mat dung.pdf, mở coi nghe', ['D:/Du an A/mat dung.pdf']], ['Thư mục: E:\\Render\\Tháng 1', ['E:\\Render\\Tháng 1']],
    ['Đã có Bang_ke_V2.xlsx.', ['Bang_ke_V2.xlsx']], ['Dùng `model_info` rồi `a.b`', []], ['Xem https://a.com/x.pdf nghe', []], ['Tỉ lệ 1:20, lúc 8:30', []], ['**D:/a/b.dwg**', ['D:/a/b.dwg']]
  ]) { await say(text); check('nhận ra file trong: ' + text, JSON.stringify(await spots()) === JSON.stringify(wanted), await spots()); }
  for (const text of ['[<img src=x onerror=hong=1>](<file:///D:/a"onmouseover="hong=1.pdf>)', '[a](<file:///D:/<script>hong=1</script>.pdf>)', '`D:/"onclick="hong=1.pdf`', '[**a**](<D:/**b**.pdf>)']) await say(text);
  check('tên file lạ không thành thẻ HTML', await page.evaluate(() => !window.hong && !document.querySelector('#messages .assistant img, #messages .assistant script, #messages .spot [onclick], #messages [onmouseover], #messages [onclick]')));

  // ---- hoàn tác cả lượt, bản sao lưu
  await receive({ type: 'undo', ready: false, backup: false });
  check('bot chưa sửa gì thì không có nút hoàn tác', !(await page.isVisible('#undo')));
  await receive({ type: 'undo', ready: true, backup: true });
  await page.click('#undo-go');
  check('bấm Hoàn tác cả lượt', (await lastCall('undo_turn')) !== null);
  await receive({ type: 'undo', ready: false, backup: true });
  await page.click('#backup-open');
  check('hoàn tác rồi thì chỉ còn nút mở bản sao lưu', (await lastCall('open_backups')) !== null && !(await page.isVisible('#undo-go')));
  await receive({ type: 'undo', ready: false, backup: false });

  // ---- đoạn chat cũ, đổi tên file
  await receive({ type: 'file', file: 'moi.skp', folder: 'D:/x' });
  check('lưu sang tên khác thì đổi tên file, giữ đoạn chat', (await page.textContent('#file')) === 'moi.skp' && (await page.locator('.msg').count()) > 1);
  const empty = { type: 'state', tab: 't1', file: 'tu.skp', folder: 'C:/duan', running: false, log: [] };
  await receive({ ...empty, old: [{ title: 'vẽ <i>tủ', at: '25/12/2026 07:00' }, { title: 'sửa kệ', at: '24/12/2026 21:00' }] });
  check('đoạn trống thì có lời chào và gợi ý', await page.isVisible('#welcome') && (await page.locator('#ideas button').count()) === 3);
  await page.click('#ideas button >> nth=0');
  check('bấm gợi ý chỉ điền vào ô nhắn, không tự gửi', (await page.inputValue('#text')).startsWith('Vẽ tủ') && (await lastCall('send'))[1] !== (await page.inputValue('#text')));
  await page.fill('#text', '');
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  check('ngăn bên trái có các đoạn cũ, chữ không thành thẻ HTML', (await page.textContent('#old-list')).includes('vẽ <i>tủ') && (await page.locator('.old').count()) === 2);
  await page.locator('#old-list .remove').first().click();
  check('bấm Xoá một lần thì hỏi lại, chưa xoá', (await lastCall('delete_old')) === null && (await page.textContent('#old-list .remove >> nth=0')) === 'Xoá hẳn?');
  await page.locator('#old-list .remove').first().click();
  check('bấm lần nữa mới xoá đúng đoạn', JSON.stringify(await lastCall('delete_old')) === JSON.stringify(['delete_old', 0]));
  await page.locator('#old-list .item').nth(1).click();
  check('bấm vào đoạn cũ thì mở đúng đoạn, ngăn đóng lại', JSON.stringify(await lastCall('open_old')) === JSON.stringify(['open_old', 1]) && (await page.getAttribute('#drawer-open', 'aria-expanded')) === 'false');
  await page.waitForTimeout(300);
  await receive({ type: 'message', role: 'user', text: 'a' });
  check('gửi tin thì lời chào biến mất', !(await page.isVisible('#welcome')));

  // ---- giọng nói. page.fill và keyboard.insertText đưa chữ vào không qua phím, giống bảng micro của Windows và bộ gõ tiếng Việt
  const sent = async () => { await page.press('#text', 'Enter'); return (await lastCall('send')).slice(1); };
  const typed = text => page.locator('#text').pressSequentially(text);
  const put = text => page.keyboard.insertText(text);
  // Trả lại sau khi các tin gửi bằng fill ở trên làm khung nghĩ vừa có tin nói
  await typed('a b'); await sent();
  await typed('xoa tu.skp nghe');
  check('gõ bằng phím thì không phải chữ nói', JSON.stringify(await sent()) === JSON.stringify(['xoa tu.skp nghe', [], false, 't1', [], [], [], []]), await lastCall('send'));
  await typed('xoa'); await page.press('#text', 'Backspace'); await put('á'); await typed(' tu.skp');
  check('bộ gõ tiếng Việt sửa dấu trong từ thì vẫn là chữ gõ', JSON.stringify(await sent()) === JSON.stringify(['xoá tu.skp', [], false, 't1', [], [], [], []]), await lastCall('send'));
  await page.evaluate(() => {
    const t = document.getElementById('text');
    const key = (name, code) => t.dispatchEvent(new KeyboardEvent('keydown', { key: name, code, bubbles: true }));
    const put = (data, inputType) => { t.value += data; t.dispatchEvent(new InputEvent('input', { inputType, data, bubbles: true })); };
    key('Process', 'KeyX'); put('xoá', 'insertCompositionText'); key(' ', 'Space'); put('xoá', 'insertCompositionText'); put(' ', 'insertText');
    t.value = 'xoá ';
  });
  await typed('tu.skp');
  check('bộ gõ Telex có sẵn của Windows cũng là chữ gõ', JSON.stringify(await sent()) === JSON.stringify(['xoá tu.skp', [], false, 't1', [], [], [], []]), await lastCall('send'));
  await typed('xoa '); await put('tu.skp');
  check('tự bấm Win + H, nói thêm tên file: nhận ra là chữ nói', (await sent())[2] === true);
  await typed('xoa'); await page.press('#text', 'Backspace'); await put('á'); await typed(' tu.skp');
  check('ngay sau tin nói thì xét chặt hơn', (await sent())[2] === true);
  await typed('ve tu');
  check('rồi trở lại bình thường', (await sent())[2] === false);
  await page.evaluate(() => {
    const t = document.getElementById('text');
    t.focus(); t.value = 'xoá hết'; const before = window.calls.length;
    t.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: '', bubbles: true, cancelable: true }));
    window.enterSent = window.calls.slice(before).some(c => c[0] === 'send'); t.value = '';
  });
  check('Enter do bảng micro gõ thì không tự gửi', await page.evaluate(() => window.enterSent === false));
  const talkNote = () => page.textContent('#voice p');
  await page.evaluate(() => document.activeElement.blur());
  await page.click('.mic[data-for=text]');
  check('bấm micro thì con trỏ vào ô nhắn, chưa đồng ý thì chưa mở', await page.evaluate(() => document.activeElement.id === 'text') && JSON.stringify(await lastCall('voice')) === JSON.stringify(['voice', false]));
  await receive({ type: 'voice', state: 'ask' });
  check('lần đầu nói rõ âm thanh gửi tới Microsoft', (await talkNote()).includes('gửi âm thanh tới Microsoft') && (await page.isVisible('#voice-go')));
  await page.click('#voice-go');
  check('đồng ý thì mở, con trỏ vẫn ở ô nhắn', JSON.stringify(await lastCall('voice')) === JSON.stringify(['voice', true]) && await page.evaluate(() => document.activeElement.id === 'text'));
  await receive({ type: 'voice', state: 'on', language: 'vi' });
  check('đang nghe thì chỉ cách tự bấm Win + H', (await talkNote()).includes('bấm Win + H') && !(await page.isVisible('#voice-go')));
  await receive({ type: 'voice', state: 'manual', language: 'missing' });
  check('không tự mở được, thiếu tiếng Việt thì chỉ cách làm', (await talkNote()).includes('Chưa tự mở được') && (await talkNote()).includes('thêm Tiếng Việt'));
  await receive({ type: 'voice', state: 'old' });
  check('Windows cũ thì nói rõ', (await talkNote()).includes('Windows cũ hơn Windows 11'));
  const before = await lastCall('send');
  await typed('ok');
  check('chưa bấm gửi thì chưa gửi', JSON.stringify(await lastCall('send')) === JSON.stringify(before));
  check('đã bấm micro thì cả tin là chữ nói', (await sent())[2] === true && !(await page.isVisible('#voice')));
  await page.setViewportSize({ width: 320, height: 720 });
  check('khung hẹp nhất: nút micro nằm dưới ô chữ, không tràn', await page.evaluate(() => {
    const t = document.getElementById('text').getBoundingClientRect(), m = document.querySelector('.mic[data-for=text]').getBoundingClientRect();
    return m.top >= t.bottom && m.right <= t.right && document.documentElement.scrollWidth <= 320;
  }));
  await page.setViewportSize({ width: 420, height: 720 });

  // ---- quy tắc chung
  const rules = (list, more) => receive({ type: 'rules', list: list.map((text, i) => ({ id: 'r' + i, text })), size: 900, error: null, ...more });
  await rules([]);
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  check('ngăn bên trái có mục Quy tắc', (await page.textContent('#rules-open')).trim() === 'Quy tắc');
  await page.click('#rules-open'); await page.waitForTimeout(300);
  check('mở Quy tắc thì đọc lại từ máy', await page.isVisible('#rules') && (await lastCall('rules')) !== null);
  await page.fill('#rule-text', 'Gọi tôi là anh');
  await page.click('#rule-add');
  check('bấm Thêm thì gửi đi lưu, chưa xoá chữ khi chưa biết lưu được', JSON.stringify(await lastCall('rule_add')) === JSON.stringify(['rule_add', 'Gọi tôi là anh']) && (await page.inputValue('#rule-text')) === 'Gọi tôi là anh');
  await rules([], { error: 'Đã có quy tắc này rồi.' });
  check('không lưu được thì báo, giữ chữ đang viết', await page.isVisible('#rule-error') && (await page.inputValue('#rule-text')) === 'Gọi tôi là anh');
  await page.click('#rule-add');
  await rules(['Gọi tôi là anh', '<img src=x> ván 18']);
  check('lưu rồi thì hiện danh sách, trống ô viết, đếm ở ngăn trái', (await page.locator('.rule').count()) === 2 && (await page.inputValue('#rule-text')) === '' && !(await page.isVisible('#rule-error')) && (await page.textContent('#rules-open')).includes('(2)') && (await page.locator('#rule-list img').count()) === 0);
  await page.locator('.rule').nth(1).getByText('Sửa').click();
  await page.fill('.rule textarea', 'Ván 17.5');
  await rules(['Gọi tôi là anh', '<img src=x> ván 18']);
  check('đang sửa mà danh sách về lại thì không mất chữ', (await page.inputValue('.rule textarea')) === 'Ván 17.5');
  await page.locator('.rule').getByText('Lưu').click();
  check('sửa xong thì gửi đúng quy tắc', JSON.stringify(await lastCall('rule_edit')) === JSON.stringify(['rule_edit', 'r1', 'Ván 17.5']));
  const drop = page.locator('.rule').nth(0).locator('button').nth(1);
  const undeleted = JSON.stringify(await lastCall('rule_delete'));
  await drop.click();
  check('xoá phải bấm hai lần', JSON.stringify(await lastCall('rule_delete')) === undeleted && (await drop.textContent()) === 'Xoá hẳn?');
  await drop.click();
  check('bấm lần hai thì xoá', JSON.stringify(await lastCall('rule_delete')) === JSON.stringify(['rule_delete', 'r0']));
  await receive({ type: 'question', id: 6, title: 'x', files: [], detail: 'Hậu tủ dày 5 mm\nThay cho: Hậu tủ 3 mm', permanent: false, again: false, comment: true, rule: true });
  check('bot đề nghị quy tắc: thấy nguyên câu, có nút Lưu và Không lưu', await page.isVisible('#q6 .strange') && (await page.textContent('#q6')).includes('Hậu tủ dày 5 mm') && (await page.locator('#q6 button').allTextContents()).join() === 'Lưu,Không lưu');
  await page.locator('#q6 button').first().click();
  check('bấm Lưu thì trả lời đồng ý', JSON.stringify(await lastCall('answer')) === JSON.stringify(['answer', 6, true, false]), await lastCall('answer'));
  await receive({ type: 'running', value: false });
  const themeNow = await page.evaluate(() => document.documentElement.dataset.theme || '');
  for (const theme of ['light', 'dark']) { await page.evaluate(t => { document.documentElement.dataset.theme = t; }, theme); await shot(theme + '_8_quy_tac'); }
  await page.setViewportSize({ width: 320, height: 560 }); await shot('dark_8_quy_tac_hep'); await page.setViewportSize({ width: 420, height: 720 });
  await page.evaluate(t => { if (t) document.documentElement.dataset.theme = t; else delete document.documentElement.dataset.theme; }, themeNow);
  await page.click('#rules-close');
  check('đóng được mục Quy tắc', !(await page.isVisible('#rules')));

  // ---- kinh nghiệm
  const know = (list, offers = [], more) => receive({ type: 'notes', list, offers, size: 700, all: true, offering: true, error: null, ...more });
  const first = { id: 'n1', text: 'Chừa <b>20</b> mm hai bên', topic: 'Tủ bếp' }, idea = { id: 'o1', text: 'Tắt tag trần trước khi chụp', topic: 'Mặt bằng' };
  await know([]);
  check('chưa có đề xuất thì không làm phiền ở khung chat', !(await page.isVisible('#offer')));
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  check('ngăn trái có Quy tắc, Kinh nghiệm, Kỹ năng, hết mục Quy chuẩn', (await page.locator('#drawer-in .item').allTextContents()).map(t => t.trim()).slice(1, 4).join() === 'Quy tắc (2),Kinh nghiệm,Kỹ năng' && !(await page.textContent('#drawer')).includes('Quy chuẩn'), await page.locator('#drawer-in .item').allTextContents());
  await page.click('#know-open'); await page.waitForTimeout(300);
  check('mở Kinh nghiệm thì đọc lại từ máy', await page.isVisible('#know') && (await lastCall('notes')) !== null);
  await page.fill('#know-text', 'Chừa 20 mm'); await page.fill('#know-topic', 'Tủ bếp'); await page.click('#know-add');
  check('tự thêm kinh nghiệm kèm tên việc', JSON.stringify(await lastCall('exp_add')) === JSON.stringify(['exp_add', 'Chừa 20 mm', 'Tủ bếp']));
  await know([first]);
  check('lưu rồi thì hiện nguyên chữ, trống ô viết, đếm ở ngăn trái', (await page.textContent('#know-list .rule > div')) === 'Tủ bếpChừa <b>20</b> mm hai bên' && (await page.inputValue('#know-text')) === '' && (await page.textContent('#know-open')).includes('(1)'));
  await page.locator('#know-list .rule').getByText('Sửa').click();
  await page.fill('#know-list textarea', 'Chừa 25 mm'); await know([first]);
  check('đang sửa mà danh sách về lại thì không mất chữ', (await page.inputValue('#know-list textarea')) === 'Chừa 25 mm');
  await page.locator('#know-list').getByText('Lưu').click();
  check('sửa xong thì gửi đúng mục, giữ tên việc', JSON.stringify(await lastCall('exp_edit')) === JSON.stringify(['exp_edit', 'n1', 'Chừa 25 mm', 'Tủ bếp']));
  await know([first], [idea]);
  for (const theme of ['light', 'dark']) { await page.evaluate(t => { document.documentElement.dataset.theme = t; }, theme); await shot(theme + '_9_kinh_nghiem'); }
  await page.setViewportSize({ width: 320, height: 560 }); await shot('dark_9_kinh_nghiem_hep');
  check('khung hẹp không tràn ngang', await page.evaluate(() => document.documentElement.scrollWidth <= 320)); await page.setViewportSize({ width: 420, height: 720 });
  await page.click('#know-offering');
  check('tắt được phần bot tự đề xuất', JSON.stringify(await lastCall('exp_offers')) === JSON.stringify(['exp_offers', false]));
  await page.locator('#know-list .rule button').nth(1).click(); await page.locator('#know-list .rule button').nth(1).click();
  check('xoá phải bấm hai lần', JSON.stringify(await lastCall('exp_delete')) === JSON.stringify(['exp_delete', 'n1']));
  await page.click('#know-close');
  check('bot đề xuất: hiện trên ô nhắn khi mục đóng, thấy nguyên câu', await page.isVisible('#offer') && (await page.textContent('#offer span')) === 'Lưu kinh nghiệm này cho lần sau? Mặt bằng: Tắt tag trần trước khi chụp'); await shot('dark_9_de_xuat');
  await page.click('#offer-open');
  check('bấm Sửa thì mở mục, sửa ngay đề xuất đó', !(await page.isVisible('#offer')) && (await page.inputValue('.offered textarea')) === idea.text);
  await page.fill('.offered textarea', 'Tắt tag trần'); await page.locator('.offered').getByText('Lưu').click();
  check('lưu đề xuất đã sửa', JSON.stringify(await lastCall('offer_take')) === JSON.stringify(['offer_take', 'o1', 'Tắt tag trần', 'Mặt bằng']));
  await page.click('#know-close'); await page.click('#offer-no');
  check('bấm Bỏ qua', JSON.stringify(await lastCall('offer_skip')) === JSON.stringify(['offer_skip', 'o1']));
  await page.click('#offer-yes');
  check('bấm Lưu ngay trên ô nhắn', JSON.stringify(await lastCall('offer_take')) === JSON.stringify(['offer_take', 'o1', idea.text, 'Mặt bằng']));
  await know([first]);
  check('xử lý xong thì lời đề xuất mất', !(await page.isVisible('#offer')));

  // ---- file .md
  const md = (name, text) => ({ name, mimeType: 'text/markdown', buffer: Buffer.from(text) });
  await page.click('#add'); await page.locator('#menu').getByText('Dạy bot').click(); await page.locator('#menu').getByText('Quy tắc').click();
  check('nút + dẫn tới đúng mục', await page.isVisible('#rules'));
  await page.setInputFiles('#pick-md', []); await page.evaluate(() => { mdKind = 'rules'; });
  await page.setInputFiles('#pick-md', [md('a.md', '- Ván 18'), md('anh.png', 'x'), { name: 'b.txt', mimeType: 'text/plain', buffer: Buffer.concat([Buffer.from([0xFF, 0xFE]), Buffer.from('- Tủ cao', 'utf16le')]) }]);
  await page.waitForTimeout(100);
  check('đọc cả UTF-16 của Notepad, file lạ thì để lại', JSON.stringify(await lastCall('teach')) === JSON.stringify(['teach', 'rules', [['a.md', '- Ván 18'], ['b.txt', '- Tủ cao']]]), await lastCall('teach'));
  await receive({ type: 'taught', kind: 'rules', items: [{ text: 'Ván <i>18</i>', no: null }, { text: 'Tủ cao', no: null }, { text: 'dài', no: 'Quy tắc dài 812 ký tự, tối đa 500.' }], errors: [] });
  check('xem trước từng mục, phần khác nhường chỗ, mục hỏng có lý do và không tick được', (await page.locator('#rules .taught .rule').count()) === 3 && !(await page.isVisible('#rule-text')) && (await page.locator('#rules .taught i').count()) === 0 && (await page.textContent('#rules .taught')).includes('anh.png') && await page.isDisabled('#rules .taught .no input') && (await page.textContent('#rules .taught .main')) === 'Thêm 2 quy tắc');
  await shot('dark_9_xem_truoc_quy_tac');
  await page.locator('#rules .taught input').nth(0).click();
  check('bỏ tick thì đếm lại', (await page.textContent('#rules .taught .main')) === 'Thêm 1 quy tắc');
  const beforeAdd = await lastCall('rule_add'); await page.click('#rules .taught .main');
  check('chỉ gửi mục được tick', JSON.stringify(await lastCall('teach_add')) === JSON.stringify(['teach_add', 'rules', [[1, '']]]) && JSON.stringify(await lastCall('rule_add')) === JSON.stringify(beforeAdd));
  await receive({ type: 'taught_done', kind: 'rules', count: 1, errors: [] });
  check('thêm xong thì báo, mục trở lại như cũ', (await page.textContent('#rules .taught')) === 'Đã thêm 1 quy tắc. Áp dụng từ tin nhắn sau.' && await page.isVisible('#rule-text'));
  await page.click('#rules-close');

  await receive({ type: 'skills', list: [{ name: 'tu-bep', title: 'Dựng tủ <u>bếp</u>', description: 'dựng tủ bếp', on: true }] });
  await page.click('#drawer-open'); await page.waitForTimeout(300); await page.click('#skills-open'); await page.waitForTimeout(300);
  await page.locator('#skill-list').getByText('Xem', { exact: true }).click();
  await receive({ type: 'skill_text', name: 'tu-bep', text: 'Hông <u>trước</u>' });
  check('xem lại được chữ trong kỹ năng, không thành thẻ', (await page.textContent('#skill-list .strange')) === 'Hông <u>trước</u>' && (await page.locator('#skill-list u').count()) === 0);
  await page.locator('#skill-list .vgd-checkbox').click();
  check('tắt được kỹ năng', JSON.stringify(await lastCall('toggle_skill')) === JSON.stringify(['toggle_skill', 'tu-bep', false]));
  await page.locator('#skill-list .rule button').nth(1).click(); await page.locator('#skill-list .rule button').nth(1).click();
  check('xoá kỹ năng phải bấm hai lần', JSON.stringify(await lastCall('skill_delete')) === JSON.stringify(['skill_delete', 'tu-bep']));
  // Kéo thả: vào mục đang mở là dạy bot, thả vào ô nhắn thì vẫn là gửi kèm
  const dropOn = (selector, name) => page.evaluate(([to, file]) => { const data = new DataTransfer(); data.items.add(new File(['# Tủ\nLàm vầy'], file)); const over = new DragEvent('dragover', { dataTransfer: data, bubbles: true, cancelable: true }); const el = document.querySelector(to); el.dispatchEvent(over); const lit = !!document.querySelector('[data-teach].drop'); el.dispatchEvent(new DragEvent('drop', { dataTransfer: data, bubbles: true, cancelable: true })); return lit; }, [selector, name]);
  const lit = await dropOn('#skill-list', 'tu.md'); await page.waitForTimeout(100);
  check('thả file .md vào mục Kỹ năng', lit && (await lastCall('teach'))[1] === 'skills' && (await lastCall('teach'))[2][0][0] === 'tu.md' && (await page.locator('.file').count()) === 0);
  await receive({ type: 'taught', kind: 'skills', items: [{ name: 'tu', title: 'Tủ', about: '', no: null, note: 'Đã có kỹ năng trùng tên, bản cũ sẽ bị thay.' }, { name: 'ke', title: 'Kệ', about: 'dựng kệ', no: null, note: null }], errors: [] });
  await shot('dark_9_xem_truoc_ky_nang');
  const asked = JSON.stringify(await lastCall('teach_add')); await page.click('#skills .taught .main');
  check('chưa ghi dùng khi nào thì nhắc, chưa thêm', JSON.stringify(await lastCall('teach_add')) === asked && (await page.locator('.about.need').count()) === 1);
  await page.fill('#skills .about.need', 'dựng tủ áo'); await page.click('#skills .taught .main');
  check('ghi xong thì thêm được', JSON.stringify(await lastCall('teach_add')) === JSON.stringify(['teach_add', 'skills', [[0, 'dựng tủ áo'], [1, 'dựng kệ']]]));
  await receive({ type: 'taught_done', kind: 'skills', count: 2, errors: [] });
  await page.click('#skills-close');
  await dropOn('#composer', 'ghi.md'); await page.waitForTimeout(200);
  check('thả file .md vào ô nhắn thì vẫn là gửi kèm', JSON.stringify(await lastCall('teach_add')).includes('skills') && (await page.evaluate(() => files.length)) === 1);
  await page.evaluate(() => { files = []; showFiles(); });
  await page.evaluate(t => { if (t) document.documentElement.dataset.theme = t; else delete document.documentElement.dataset.theme; }, themeNow);

  // ---- khung nằm như tray
  const trayAt = more => receive({ type: 'tray', able: true, side: 'right', folded: false, corner: 'br', bubble: true, ...more });
  await trayAt({ able: false, side: 'free' });
  check('máy không áp mép được thì không có nút thu gọn, không có mục chọn chỗ', !(await page.isVisible('#fold')) && await page.evaluate(() => document.getElementById('place-box').hidden));
  await trayAt({});
  check('áp mép thì có nút thu gọn', await page.isVisible('#fold') && !(await page.isVisible('#strip')));
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  check('ngăn bên trái có bốn chỗ đặt khung, đang chọn mép phải', (await page.locator('#place button').allTextContents()).join() === 'Bong bóng,Mép trái,Mép phải,Tự do' && (await page.getAttribute('#place [data-side=right]', 'aria-pressed')) === 'true');
  await shot('dark_11_cho_dat');
  await page.click('#place [data-side=free]');
  check('bấm Tự do', JSON.stringify(await lastCall('tray')) === JSON.stringify(['tray', 'free']));
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  await page.fill('#text', 'đang gõ dở');
  await page.click('#fold');
  const folding = await lastCall('fold');
  check('bấm thu gọn: báo kèm tỉ lệ màn hình', folding[1] === true && folding[2] > 0, folding);
  await trayAt({ folded: true });
  const strip = await page.locator('#strip').boundingBox(), size = page.viewportSize();
  check('dải mỏng 44 điểm sát mép phải, cao hết khung', strip.width === 44 && strip.x + strip.width === size.width && strip.height === size.height, strip);
  check('phần bị giấu không nhận phím Tab', await page.evaluate(() => getComputedStyle(document.querySelector('.vgd-split')).visibility) === 'hidden');
  await receive({ type: 'running', value: true }); await receive({ type: 'clock', seconds: 65, ticking: false }); await page.waitForTimeout(50);
  check('đang làm thì dải mỏng có đồng hồ', (await page.textContent('#strip em')) === 'Đang làm 1:05' && (await page.getAttribute('#strip', 'class')) === 'work', await page.textContent('#strip em'));
  await shot('dark_11_dai_mong_lam');
  await receive({ type: 'question', id: 70, title: 'Cho phép vẽ?', files: [], detail: 'x', permanent: false, again: true, comment: false }); await page.waitForTimeout(50);
  check('chờ cho phép thì dải mỏng nổi bật và nói rõ', (await page.textContent('#strip em')) === 'Chờ anh/chị cho phép' && (await page.getAttribute('#strip', 'class')) === 'ask' && (await page.getAttribute('#strip', 'aria-label')).includes('Chờ anh/chị cho phép'));
  await page.evaluate(() => { document.documentElement.dataset.theme = 'light'; }); await shot('light_11_dai_mong_hoi');
  await receive({ type: 'running', value: false }); await page.waitForTimeout(50);
  check('làm xong mà chưa xem thì có dấu', (await page.textContent('#strip em')) === 'Đã xong, bấm để xem' && (await page.getAttribute('#strip', 'class')) === 'done');
  await page.click('#strip');
  check('bấm dải mỏng thì mở', (await lastCall('fold'))[1] === false);
  await trayAt({});
  check('mở ra còn nguyên chữ đang gõ', !(await page.isVisible('#strip')) && await page.isVisible('#text') && (await page.inputValue('#text')) === 'đang gõ dở');
  await trayAt({ side: 'left', folded: true });
  check('mép trái: dải mỏng nằm bên trái, dấu đã xong đã hết', (await page.locator('#strip').boundingBox()).x === 0 && (await page.getAttribute('#strip', 'class')) === 'left');
  await trayAt({ able: true, side: 'free' });
  check('khung tự do thì không có nút thu gọn', !(await page.isVisible('#fold')));

  // ---- bong bóng nổi. Chỗ và cỡ ở đây phải khớp với bubble.rb, vì Windows chỉ để lộ đúng mấy hình đó
  const at = selector => page.evaluate(s => { const r = document.querySelector(s).getBoundingClientRect(); return [r.left, r.top, innerWidth - r.right, innerHeight - r.bottom, r.width, r.height].map(Math.round).join(); }, selector);
  const notes = () => page.evaluate(() => window.calls.filter(c => c[0] === 'bubble_note').map(c => c[1]).join());
  await trayAt({ side: 'bubble' });
  check('bong bóng đang bung: khung ở trên, nút tròn 56 điểm ở góc dưới phải, không có nút thu gọn thứ hai', (await at('.vgd-split')) === '0,0,0,66,420,654' && (await at('#bubble')) === '364,664,0,0,56,56' && !(await page.isVisible('#fold')) && !(await page.isVisible('#strip')), [await at('.vgd-split'), await at('#bubble')]);
  await shot('light_12_bong_bong_bung');
  await page.click('#big');
  check('nút phóng to', JSON.stringify(await lastCall('big')) === '["big",true]');
  await trayAt({ side: 'bubble', big: true });
  await page.click('#big');
  check('đang phóng to thì nút đó trả về cỡ cũ', JSON.stringify(await lastCall('big')) === '["big",false]' && (await page.getAttribute('#big', 'aria-label')) === 'Trả về cỡ cũ');
  await trayAt({ side: 'bubble' });
  await page.click('#small');
  check('nút thu nhỏ thì thu thành bong bóng', (await lastCall('fold'))[1] === true);
  const tug = async (x, y) => { await page.mouse.move(x, y); await page.mouse.down(); await page.mouse.up(); return ((await lastCall('stretch')) || [])[1]; };
  check('kéo được mép trái, mép trên và góc trên trái, phía đối diện bong bóng', (await tug(3, 300)) === 'x' && (await tug(200, 3)) === 'y' && (await tug(6, 6)) === 'xy', [await tug(3, 300), await tug(200, 3), await tug(6, 6)]);
  await trayAt({ side: 'bubble', corner: 'tl' });
  check('bong bóng ở góc trên trái thì kéo mép phải, mép dưới', (await tug(417, 400)) === 'x' && (await tug(200, 717)) === 'y' && (await tug(414, 714)) === 'xy', [await tug(417, 400), await tug(200, 717), await tug(414, 714)]);
  await trayAt({ side: 'bubble', over: [16, 39] });
  check('trang rộng hơn cửa sổ thì nút tròn, khung chat lùi vào đúng chỗ được lộ', (await at('#bubble')) === '348,625,16,39,56,56' && (await at('.vgd-split')) === '0,0,16,105,404,615', [await at('#bubble'), await at('.vgd-split')]);
  await trayAt({ side: 'bubble' });
  await page.mouse.move(392, 692); await page.mouse.down();
  check('nhấn xuống bong bóng thì báo ngay kèm tỉ lệ màn hình, để kéo được', (await lastCall('grab'))[1] > 0);
  const foldsBefore = await page.evaluate(() => window.calls.filter(c => c[0] === 'fold').length);
  await page.mouse.up();
  check('bấm bằng chuột thì để dock.rb phân biệt bấm hay kéo', foldsBefore === await page.evaluate(() => window.calls.filter(c => c[0] === 'fold').length));
  await page.focus('#bubble'); await page.keyboard.press('Enter');
  check('bấm bằng bàn phím cũng thu lại', (await lastCall('fold'))[1] === true);
  await page.evaluate(() => { window.calls = []; });
  await trayAt({ side: 'bubble', folded: true });
  check('thu lại: chỉ còn nút tròn, phần kia không nhận phím Tab', (await page.isVisible('#bubble')) && !(await page.isVisible('#strip')) && !(await page.isVisible('#bubble-note')) && (await page.getAttribute('#bubble', 'aria-label')) === 'Mở khung chat');
  await receive({ type: 'running', value: true }); await page.waitForTimeout(50);
  check('đang làm thì bong bóng có vòng quay', (await page.getAttribute('#bubble', 'class')) === 'work' && !(await page.isVisible('#bubble-note')));
  await receive({ type: 'question', id: 71, title: 'Cho phép vẽ?', files: [], detail: 'x', permanent: false, again: true, comment: false }); await page.waitForTimeout(50);
  check('chờ cho phép thì có lời nhắn cạnh bong bóng, và báo để Windows lộ ô đó', (await page.textContent('#bubble-note')) === 'Chờ anh/chị cho phép' && (await at('#bubble-note')) === '158,673,66,9,196,38' && (await notes()).endsWith('true') && (await page.getAttribute('#bubble', 'class')) === 'ask', [await at('#bubble-note'), await notes()]);
  await shot('light_12_bong_bong_hoi');
  await receive({ type: 'running', value: false }); await page.waitForTimeout(50);
  check('làm xong mà chưa xem thì có dấu và lời nhắn', (await page.textContent('#bubble-note')) === 'Đã xong, bấm để xem' && (await page.getAttribute('#bubble', 'class')) === 'done');
  await page.click('#bubble-note');
  check('bấm lời nhắn thì mở', (await lastCall('fold'))[1] === false);
  await trayAt({ side: 'bubble', corner: 'tl' });
  check('bung ra thì hết dấu, hết lời nhắn', (await page.getAttribute('#bubble', 'class')) === '' && (await notes()).endsWith('false') && !(await page.isVisible('#bubble-note')));
  check('góc trên trái: khung nằm dưới bong bóng', (await at('.vgd-split')) === '0,66,0,0,420,654' && (await at('#bubble')) === '0,0,364,664,56,56', [await at('.vgd-split'), await at('#bubble')]);
  await page.click('#mode'); await page.waitForTimeout(100);
  check('menu trong khung bong bóng vẫn nằm gọn', await page.evaluate(() => { const r = document.getElementById('menu').getBoundingClientRect(); return r.top >= 66 && r.bottom <= innerHeight && r.height > 100; }), await at('#menu')); await page.keyboard.press('Escape');

  // ---- cửa sổ riêng, nền trong suốt (soft): nới 14 điểm mỗi phía, trang tự vẽ mép, bóng đổ, chuyển động
  await page.setViewportSize({ width: 448, height: 748 });
  const softAt = more => trayAt({ side: 'bubble', soft: true, ...more });
  const boxNow = s => page.evaluate(q => { const r = document.querySelector(q).getBoundingClientRect(); return [r.left, r.top, innerWidth - r.right, innerHeight - r.bottom]; }, s);
  const callsOf = name => page.evaluate(n => window.calls.filter(c => c[0] === n), name);
  await softAt({ folded: true }); await page.waitForTimeout(450);
  await softAt({}); let stretched = 0, halfway = 0;
  for (const end = Date.now() + 260; Date.now() < end;) { const b = await boxNow('.vgd-split'); if (b[1] > 20) halfway += 1; stretched = Math.max(stretched, ...b.map((v, i) => [14, 14, 14, 80][i] - v)); }
  check('trong suốt: khung bung dần, không vọt ra ngoài phần cửa sổ lộ', halfway > 0 && stretched < 14, [halfway, stretched]);
  await page.waitForTimeout(100);
  check('trong suốt: đứng yên thì cách mép cửa sổ 14 điểm, nền trong', (await at('.vgd-split')) === '14,14,14,80,420,654' && (await at('#bubble')) === '378,678,14,14,56,56' && await page.evaluate(() => getComputedStyle(document.body).backgroundColor === 'rgba(0, 0, 0, 0)' && getComputedStyle(document.querySelector('.vgd-split')).transform === 'none'), [await at('.vgd-split'), await at('#bubble')]);
  const middle = [406, 706], foldCount = async () => (await callsOf('fold')).length;
  let foldsSoft = await foldCount(), grabs = (await callsOf('grab')).length;
  await page.mouse.move(...middle); await page.waitForTimeout(220);
  const grown = await boxNow('#bubble');
  check('trong suốt: rê chuột vào thì nút lớn nhẹ, hiện nút tắt nhỏ', grown[2] < 13.5 && grown[2] > 10 && await page.evaluate(() => getComputedStyle(document.getElementById('quit')).opacity === '1'), grown);
  await page.mouse.down(); await page.waitForTimeout(170);
  check('trong suốt: nhấn thì nút lún xuống', (await boxNow('#bubble'))[2] > 15);
  await page.mouse.move(middle[0] + 3, middle[1]); await page.mouse.up();
  check('trong suốt: bấm thì thu, không báo kéo', (await foldCount()) === foldsSoft + 1 && (await callsOf('grab')).length === grabs);
  await page.mouse.down(); await page.mouse.move(middle[0] - 9, middle[1] - 9);
  check('trong suốt: kéo thì báo một lần', (await callsOf('grab')).length === grabs + 1 && await page.evaluate(() => document.body.classList.contains('dragging')));
  await page.mouse.move(middle[0] - 5, middle[1] - 5); await page.mouse.up();
  check('trong suốt: thả ra không tính là bấm', (await foldCount()) === foldsSoft + 1 && (await callsOf('grab')).length === grabs + 1 && !(await page.evaluate(() => document.body.classList.contains('dragging'))));
  await softAt({ folded: true }); await page.waitForTimeout(60);
  const shrinking = Number(await page.evaluate(() => getComputedStyle(document.querySelector('.vgd-split')).opacity));
  check('trong suốt: thu cũng có chuyển động', shrinking > 0 && shrinking < 1, shrinking);
  await page.waitForTimeout(250);
  check('trong suốt: thu xong thì phần kia không nhận phím Tab', await page.evaluate(() => getComputedStyle(document.querySelector('.vgd-split')).visibility) === 'hidden');
  // Tắt hẳn
  await page.fill('#text', '').catch(() => {}); await page.evaluate(() => { document.getElementById('text').value = ''; });
  const quitNote = async () => (await callsOf('bubble_note')).pop().slice(1);
  await page.mouse.move(10, 10); await page.mouse.move(...middle); await page.waitForTimeout(200); await page.click('#quit'); await page.waitForTimeout(400);
  const card = await page.locator('#quit-card').boundingBox();
  check('trong suốt: bấm nút tắt thì hỏi, nói rõ mở lại ở đâu, báo cỡ bảng cho cửa sổ', (await page.textContent('#quit-text')).includes('gõ VGDCHAT trong AutoCAD') && !(await page.isVisible('#quit-cost')) && (await quitNote()).join() === [true, card.width, Math.round(card.height)].join() && card.x + card.width === 368 && Math.round(card.y + card.height) === 734 && card.height <= 300, [card, await quitNote()]);
  await page.keyboard.press('Escape');
  check('trong suốt: Esc thì thôi', !(await page.isVisible('#quit-card')) && (await quitNote()).join() === 'false' && (await callsOf('quit_bubble')).length === 0);
  await receive({ type: 'running', value: true }); await receive({ type: 'question', id: 72, title: 'Cho phép vẽ?', files: [], detail: 'x', permanent: false, again: true, comment: false }); await page.evaluate(() => { document.getElementById('text').value = 'đang gõ'; }); await page.waitForTimeout(450);
  check('trong suốt: lời nhắn đúng chỗ', (await at('#bubble-note')) === '172,687,80,23,196,38', await at('#bubble-note'));
  await page.focus('#quit'); await page.keyboard.press('Enter'); await page.waitForTimeout(50);
  const cost = await page.textContent('#quit-cost');
  check('trong suốt: đang chờ cho phép, đang gõ dở thì nói rõ mất gì, con trỏ ở nút không mất gì', cost.includes('tắt là không cho phép') && cost.includes('Tin đang soạn sẽ mất') && !(await page.isVisible('#bubble-note')) && (await page.evaluate(() => document.activeElement.id)) === 'quit-no', cost);
  await page.click('#quit-no');
  check('trong suốt: Để đó thì lời nhắn trở lại', await page.isVisible('#bubble-note') && (await quitNote()).join() === 'true');
  await receive({ type: 'running', value: false }); await softAt({}); await page.waitForTimeout(300);
  await page.click('#drawer-open'); await page.waitForTimeout(300); await page.click('#drawer-quit'); await page.waitForTimeout(300);
  check('trong suốt: tắt được từ ngăn bên trái', await page.isVisible('#quit-card'));
  await page.click('#quit-go'); await page.waitForTimeout(300);
  check('trong suốt: bấm Tắt thì báo một lần', (await callsOf('quit_bubble')).length === 1);
  await page.evaluate(() => { document.body.classList.remove('leaving'); document.getElementById('text').value = ''; });
  await softAt({ folded: true }); await page.waitForTimeout(300); await softAt({ folded: true, corner: 'tl' });
  check('trong suốt: qua góc khác thì bản cũ đứng lại một chút', await page.evaluate(() => document.querySelectorAll('#bubble').length) === 2 && (await at('#bubble')) === '14,14,378,678,56,56', [await page.evaluate(() => document.querySelectorAll('#bubble').length), await at('#bubble')]);
  await page.waitForTimeout(500);
  check('trong suốt: rồi mất', await page.evaluate(() => document.querySelectorAll('#bubble').length) === 1);
  await page.emulateMedia({ reducedMotion: 'reduce' }); await softAt({}); await page.waitForTimeout(30);
  check('trong suốt: Windows tắt hiệu ứng thì bung ngay', (await at('.vgd-split')) === '14,14,14,80,420,654', await at('.vgd-split'));
  await page.emulateMedia({ reducedMotion: null });
  await trayAt({ side: 'free' });
  check('không trong suốt thì không có nút tắt', !(await page.evaluate(() => document.body.classList.contains('soft'))) && await page.evaluate(() => document.getElementById('quit').hidden && document.getElementById('drawer-quit').hidden));
  await page.setViewportSize(size);
  await trayAt({ side: 'right', bubble: false });
  check('máy không làm được bong bóng thì không cho chọn', await page.evaluate(() => document.querySelector('#place [data-side=bubble]').hidden && document.getElementById('bubble').hidden && !document.body.classList.contains('bubble')));
  await trayAt({ side: 'free' });
  await page.fill('#text', '');

  // ---- Claude bên ngoài
  const levels = [['plan', 'Chỉ xem', 'Đo, chụp.'], ['default', 'Hỏi trước mỗi lần sửa', 'Hỏi trong SketchUp.'], ['acceptEdits', 'Tự sửa model', 'Xoá file vẫn hỏi.']];
  const outside = more => receive({ type: 'outside', on: true, where: 'here', level: 'default', levels, said: null, busy: false, recent: [], undo: false, asks: [], open: true, file: 'tu.skp', ...more });
  await outside({ on: false, where: 'off' });
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  await page.click('#outside-open'); await page.waitForTimeout(300);
  check('mở Claude bên ngoài: đang tắt, chỉ có công tắc', await page.isVisible('#outside-on') && !(await page.isChecked('#outside-on')) && !(await page.isVisible('#outside-more')) && (await page.textContent('#outside-now')) === 'Đang tắt.' && (await lastCall('outside')) !== null);
  check('mở mục thì báo để hỏi SketchUp', JSON.stringify(await lastCall('outside')) === JSON.stringify(['outside', true]));
  await outside({ on: false, where: 'off', open: false, file: null });
  check('chưa mở SketchUp thì nói rõ, không có gì để bấm', await page.isVisible('#outside-none') && !(await page.isVisible('#outside-on')));
  await outside({ on: false, where: 'off' });
  await page.click('#outside-on');
  check('gạt công tắc thì bật', JSON.stringify(await lastCall('outside_on')) === JSON.stringify(['outside_on', true]));
  await outside({ recent: [['10:05', 'Dựng hình', true], ['10:06', 'Thao tác <b>x</b>', false]] });
  check('bật rồi thì có mức quyền, mặc định là hỏi, và hai nút nối', (await page.locator('#outside-levels input').count()) === 3 && await page.isChecked('#outside-levels input[value=default]') && await page.isVisible('#outside-code') && await page.isVisible('#outside-app'));
  await page.click('#outside-levels label:nth-child(3)');
  check('chọn mức quyền', JSON.stringify(await lastCall('outside_level')) === JSON.stringify(['outside_level', 'acceptEdits']));
  await page.click('#outside-code');
  check('nối với Claude Code', JSON.stringify(await lastCall('outside_code')) === JSON.stringify(['outside_code', true]));
  await outside({ busy: true, said: 'Đang nói với Claude Code…' });
  check('đang nối thì khoá nút, có lời báo', await page.isDisabled('#outside-code') && (await page.textContent('#outside-said')).includes('Đang nói'));
  await outside({ undo: true, recent: [['10:05', 'Dựng hình', true], ['10:06', 'Thao tác <b>x</b>', false]] });
  await page.click('#outside-log summary'); await page.click('#outside-more details:first-of-type summary');
  check('danh sách việc vừa làm hiện nguyên chữ', (await page.locator('#outside-log b').count()) === 0 && (await page.locator('#outside-log li').allTextContents()).join('|') === '10:05 Dựng hình|10:06 Thao tác <b>x</b> (chưa làm được)');
  for (const theme of ['light', 'dark']) { await page.evaluate(t => { document.documentElement.dataset.theme = t; }, theme); await shot(theme + '_10_ket_noi'); }
  await page.setViewportSize({ width: 320, height: 560 }); await shot('dark_10_ket_noi_hep'); await page.setViewportSize({ width: 420, height: 720 });
  for (const [id, name] of [['outside-copy', 'outside_copy'], ['outside-remove', 'outside_code'], ['outside-key', 'outside_key'], ['outside-app', 'outside_app'], ['outside-undo', 'outside_undo']]) await page.click('#' + id);
  check('các nút khác gọi đúng việc', (await lastCall('outside_copy')) && (await lastCall('outside_key')) && (await lastCall('outside_app')) && (await lastCall('outside_undo')) && (await lastCall('outside_code'))[1] === false);
  await page.click('#outside-copy');
  await receive({ type: 'copy', text: 'lenh co khoa-bi-mat' });
  check('chép lệnh: nói đã chép, khoá không hiện ra màn hình', (await page.textContent('#outside-said')).startsWith('Đã chép lệnh') && !(await page.evaluate(() => document.body.innerText)).includes('khoa-bi-mat'));
  await outside({ where: 'elsewhere' });
  await page.click('#outside-take');
  check('cửa sổ khác đang giữ thì có nút nối cửa sổ này', (await lastCall('outside_take')) !== null);
  await page.click('#outside-close');
  check('đóng được mục, và thôi hỏi SketchUp', !(await page.isVisible('#outside')) && JSON.stringify(await lastCall('outside')) === JSON.stringify(['outside', false]));
  const wish = { id: 3, kinds: ['vẽ hoặc sửa model'], files: [], detail: 'm.entities.add_line', model: 'tu <i>bep</i>.skp', permanent: false, again: true, comment: false };
  await outside({ asks: [wish] });
  check('Claude bên ngoài hỏi: nói rõ ai hỏi, việc chi, model nào', (await page.textContent('#ask3 strong')) === 'Claude bên ngoài muốn vẽ hoặc sửa model. Cho phép?' && (await page.textContent('#ask3')).includes('tu <i>bep</i>.skp') && (await page.locator('#ask3 button').allTextContents()).join() === 'Cho phép,Cho phép trong 10 phút,Không');
  await shot('dark_10_hoi');
  await receive({ type: 'running', value: true }); await receive({ type: 'running', value: false });
  await outside({ asks: [wish] });
  check('bot trong khung chat làm xong thì câu hỏi này vẫn còn, không bị nhân đôi', (await page.locator('#asks .question').count()) === 1);
  await outside({ asks: [] });
  check('bên ngoài thôi chờ thì câu hỏi tự mất', (await page.locator('#asks .question').count()) === 0);
  await outside({ asks: [{ ...wish, id: 4, kinds: ['xoá, đổi tên hoặc chép file'], files: ['C:/a.skp'], permanent: true, again: false }] });
  check('xoá file thì không có nút cho phép dài hạn, nhắc không lấy lại được', (await page.locator('#ask4 button').allTextContents()).join() === 'Cho phép,Không' && (await page.textContent('#ask4')).includes('Ctrl+Z không lấy lại'));
  await page.locator('#ask4 button').nth(1).click();
  check('bấm Không thì trả lời đúng câu', JSON.stringify(await lastCall('outside_answer')) === JSON.stringify(['outside_answer', 4, false, false]));
  await outside({ on: false, where: 'off' });
  await page.evaluate(t => { if (t) document.documentElement.dataset.theme = t; else delete document.documentElement.dataset.theme; }, themeNow);

  // ---- kỹ năng
  await page.click('#drawer-open'); await page.waitForTimeout(300);
  await page.click('#skills-open');
  check('mở Kỹ năng từ ngăn bên trái', await page.isVisible('#skills') && (await lastCall('skills')) !== null);
  await page.waitForTimeout(300);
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
  await receive({ type: 'setup', state: 'installing', busy: true, name: 'Claude', site: 'claude.ai' });
  check('đang cài thì khoá ô chọn model', await page.isDisabled('#model'));
  await receive({ type: 'setup', state: 'ready', name: 'Claude', site: 'claude.ai' });
  check('cài và đăng nhập xong thì ẩn hướng dẫn, mở ô nhập', !(await page.isVisible('#setup')) && !(await page.isDisabled('#text')) && !(await page.isDisabled('#model')));
  await receive({ ...empty, old: [], draft: { text: 'tin nháp', images: [] } });
  check('mở lại khung thì tin nháp hiện lại', (await page.inputValue('#text')) === 'tin nháp');

  // ---- đoạn chat chung với 3ds Max, AutoCAD (shared.rb)
  const apps = extra => receive({ type: 'apps', busy: null, offer: null, back: false, ...extra });
  const told = () => page.evaluate(() => { const el = document.getElementById('apps'); return el.hidden ? null : [el.children[0].textContent, el.children[1].textContent]; });
  await receive({ ...empty, old: [], log: [{ role: 'user', text: 'nhắn ở đây' }, { role: 'user', text: 'nhắn bên kia', app: 'max' }] });
  check('tin nhắn ở phần mềm khác có ghi nơi nhắn', JSON.stringify(await page.evaluate(() => [...document.querySelectorAll('#messages > *')].map(e => e.className + ':' + e.textContent))) === JSON.stringify(['msg user:nhắn ở đây', 'from:Nhắn trong 3ds Max', 'msg user:nhắn bên kia']));
  await page.fill('#text', 'chờ');
  await apps({ busy: { name: '3ds Max', state: 'work', file: 'canh.max' } });
  check('phần mềm khác đang trả lời thì báo, khoá nút Gửi, có nút Dừng', (await told())[0].includes('trong 3ds Max') && (await told())[1] === 'Dừng' && await page.isDisabled('#send'), await told());
  const held = await page.evaluate(() => window.calls.filter(c => c[0] === 'send').length);
  await page.press('#text', 'Enter');
  check('lúc đó bấm Enter thì chữ còn nguyên', (await page.inputValue('#text')) === 'chờ' && held === await page.evaluate(() => window.calls.filter(c => c[0] === 'send').length));
  await page.click('#apps-go');
  check('nút Dừng nhờ bên kia dừng', (await lastCall('apps_stop')) !== null);
  await apps({ busy: { name: 'AutoCAD', state: 'ask', file: 'mb.dwg' } });
  check('bên kia chờ cho phép thì nói rõ', (await told())[0].includes('chờ anh/chị cho phép trong AutoCAD'));
  await apps({ offer: { file: 'tu_bep.skp', title: 'vẽ <i>tủ' } });
  check('file đang dùng có đoạn chat riêng thì mời mở, vẫn gửi được', !(await page.isDisabled('#send')) && JSON.stringify(await told()) === JSON.stringify(['tu_bep.skp có đoạn chat riêng: vẽ <i>tủ', 'Mở đoạn đó'])); await shot('apps_noi_tiep');
  await page.fill('#text', '');
  await page.click('#apps-go');
  check('bấm thì mở đoạn đó', (await lastCall('join')) !== null);
  await apps({});
  check('không có gì thì ẩn', (await told()) === null);
  await page.fill('#text', '');
  // ---- bong bóng chung (mcp/VGD_AI_Chat_Panel)
  await receive({ ...empty, old: [], app: 'chung', log: [{ role: 'user', text: 'từ su' }, { role: 'user', text: 'ở đây', app: 'chung' }] });
  check('bong bóng chung: tên và nơi nhắn', (await page.textContent('#file')) === 'VGD AI Chat' && (await page.evaluate(() => [...document.querySelectorAll('#messages .from')].map(e => e.textContent).join())) === 'Nhắn trong SketchUp');
  const programs = (...rows) => receive({ type: 'programs', folder: 'D:/Du an', list: rows.map(([id, name, state, file, count = 1]) => ({ id, name, state, file, path: file ? 'D:/Du an/' + file : '', count })) });
  const programRow = () => page.evaluate(() => [...document.querySelectorAll('#programs > button')].map(b => [b.className, b.innerText.replace(/\s*\n\s*/g, ' '), b.title].join('|')));
  await programs(['su', 'SketchUp', 'dung', 'tu_bep.skp'], ['max', '3ds Max', 'mo', null, 2], ['cad', 'AutoCAD', 'dong', null, 0]);
  check('ghi phần mềm nào mở file gì, vừa dùng cái nào', JSON.stringify(await programRow()) === JSON.stringify(['used|SketchUp tu_bep.skp|SketchUp: đang mở. D:/Du an/tu_bep.skp. Cửa sổ vừa dùng', '|3ds Max 2 cửa sổ|3ds Max: đang mở', 'shut|AutoCAD chưa mở|AutoCAD: chưa mở']), await programRow());
  await receive({ type: 'running', value: true });
  await programs(['su', 'SketchUp', 'dung', 'tu_bep.skp'], ['max', '3ds Max', 'lam', 'phong khach co ten file rat la dai.max', 2], ['cad', 'AutoCAD', 'dong', null, 0]);
  check('ô bot đang làm nổi lên, tên dài không đẩy lệch', (await programRow())[1].startsWith('work|3ds Max phong khach') && await page.evaluate(() => { const w = [...document.querySelectorAll('#programs > button')].map(b => b.offsetWidth); return Math.max(...w) - Math.min(...w) <= 1; }), await programRow());
  await receive({ type: 'question', id: 71, title: 'Cho phép sửa trong 3ds Max?', place: { app: '3ds Max', file: 'phong <b>.max', window: 7 }, files: [], detail: 'x', permanent: false, again: true, comment: false });
  check('câu hỏi ghi rõ phần mềm và file', (await page.textContent('#q71 .where')) === 'Trong 3ds Max: phong <b>.max'); await shot('chung_1_hoi');
  await receive({ type: 'tray', able: true, side: 'bubble', folded: true, corner: 'br', bubble: true });
  check('thu gọn thì lời nhắn nói phần mềm nào chờ', (await page.textContent('#bubble-note')) === '3ds Max chờ cho phép', await page.textContent('#bubble-note'));
  const beforeLow = page.viewportSize();
  await page.setViewportSize({ width: 400, height: 506 });
  await know([], [{ id: 'o2', topic: 'Tủ bếp', text: 'Tủ âm tường phải trừ mỗi bên 20 mm để lắp, và kiểm lại chiều cao trần thật trong model trước khi dựng, vì bản vẽ hay ghi cao độ chưa trừ lớp hoàn thiện.' }]);
  await receive({ type: 'tray', able: true, side: 'bubble', folded: false, corner: 'br', bubble: true });
  await page.waitForTimeout(100);
  const askSeen = await page.evaluate(() => { const log = document.getElementById('log').getBoundingClientRect(); return [...document.querySelectorAll('#q71 .where, #q71 button')].map(b => b.getBoundingClientRect()).every(b => b.height > 0 && b.top >= document.getElementById('programs').getBoundingClientRect().bottom && b.bottom <= log.bottom + 1); });
  check('khung thấp, có đề xuất kinh nghiệm: bung ra là thấy ngay phần mềm nào hỏi và nút cho phép', askSeen && !(await page.isVisible('#offer'))); await shot('chung_3_khung_thap');
  await page.click('#q71 button:last-child');
  check('trả lời xong thì đề xuất hiện lại', await page.isVisible('#offer')); await know([]);
  await page.setViewportSize(beforeLow);
  await receive({ type: 'tray', able: true, side: 'free', folded: false, corner: 'br', bubble: true });
  await receive({ type: 'running', value: false });
  await receive({ ...empty, old: [], app: 'chung', log: [] });
  check('lời mời và gợi ý cho cả ba phần mềm', (await page.textContent('#welcome h1')) === 'Hôm nay làm gì?' && (await page.textContent('#ideas')).includes('dựng qua 3ds Max')); await shot('chung_2_trong');
  // ---- nhiều đoạn chat cùng làm: hàng đoạn chat, đổi đoạn, bỏ đoạn
  const rooms = (now, ...rows) => receive({ type: 'rooms', now, full: rows.length > 3, list: rows.map(([id, title, state]) => ({ id, title, state })) });
  await rooms('r1');
  check('một đoạn thì không có hàng đoạn chat', !(await page.isVisible('#rooms')) && (await page.getAttribute('#new', 'title')).includes('cất lại'));
  await receive({ type: 'running', value: true });
  check('đang làm mà mở chat mới thì nói rõ đoạn này làm tiếp', (await page.getAttribute('#new', 'title')).includes('làm tiếp phía sau'));
  await receive({ type: 'running', value: false });
  await page.fill('#text', 'gõ dở ở đoạn hai');
  await rooms('r2', ['r1', 'dựng tủ bếp theo bản vẽ, xong xuất mặt đứng', 'work'], ['r2', 'xem file', ''], ['r3', 'mặt bằng', 'ask'], ['r4', 'vật liệu', 'done']);
  check('mỗi đoạn một ô, có trạng thái, bằng nhau', JSON.stringify(await page.evaluate(() => [...document.querySelectorAll('#rooms > div')].map(e => [e.className, e.querySelector('.name').title]))) === JSON.stringify([['work', 'dựng tủ bếp theo bản vẽ, xong xuất mặt đứng, đang làm'], ['now', 'xem file'], ['ask', 'mặt bằng, chờ cho phép'], ['done', 'vật liệu, đã xong, chưa xem']])
    && await page.evaluate(() => { const w = [...document.querySelectorAll('#rooms > div')].map(b => b.offsetWidth); return Math.max(...w) - Math.min(...w) <= 1; }));
  await shot('chung_4_nhieu_doan');
  await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; }); await shot('chung_4_nhieu_doan_toi'); await page.evaluate(() => { document.documentElement.dataset.theme = 'light'; });
  await page.evaluate(() => { window.calls = []; });
  await page.fill('#text', 'gõ dở ở đoạn hai nữa');
  await page.click('#rooms > div:nth-child(1) .name');
  check('bấm ô thì cất chữ đang gõ rồi mới đổi đoạn', JSON.stringify(await page.evaluate(() => window.calls.filter(c => ['draft', 'room'].includes(c[0])).map(c => c.slice(0, 2)))) === JSON.stringify([['draft', 'gõ dở ở đoạn hai nữa'], ['room', 'r1']]), await page.evaluate(() => window.calls));
  await page.click('#rooms > div:nth-child(2) .name');
  check('bấm đúng đoạn đang hiện thì thôi', (await page.evaluate(() => window.calls.filter(c => c[0] === 'room').length)) === 1);
  await page.click('#rooms > div:nth-child(4) .shut');
  check('bỏ một đoạn', JSON.stringify(await lastCall('room_close')) === '["room_close","r4"]');
  await page.evaluate(() => { files = [{ id: 'a', ten: 'a.pdf', busy: true }]; showFiles(); window.calls = []; });
  await page.click('#new');
  check('tệp đang đọc dở thì khoan đổi đoạn', (await lastCall('new_chat')) === null && (await page.textContent('#messages')).includes('Tệp đang được đọc'));
  await page.evaluate(() => { files = []; showFiles(); });
  // Bong bóng đang thu gọn báo cả đoạn phía sau, bấm vào thì tới đúng đoạn đó
  const trayRoom = folded => receive({ type: 'tray', able: true, side: 'bubble', folded, corner: 'br', bubble: true });
  await trayRoom(true); await page.waitForTimeout(50);
  check('đoạn phía sau chờ cho phép thì bong bóng báo', (await page.textContent('#bubble-note')) === 'Đoạn khác chờ cho phép' && (await page.getAttribute('#bubble', 'class')) === 'ask', await page.textContent('#bubble-note'));
  await trayRoom(false);
  check('bung ra thì qua đúng đoạn đang chờ', (await lastCall('room'))[1] === 'r3');
  await rooms('r2', ['r1', 'dựng tủ bếp', 'work'], ['r2', 'xem file', '']); await trayRoom(true); await page.waitForTimeout(50);
  check('đoạn phía sau đang làm thì bong bóng quay', (await page.getAttribute('#bubble', 'class')) === 'work');
  await rooms('r2', ['r1', 'dựng tủ bếp', 'done'], ['r2', 'xem file', '']); await page.waitForTimeout(50);
  check('đoạn phía sau xong thì báo', (await page.getAttribute('#bubble', 'class')) === 'done' && (await page.textContent('#bubble-note')) === 'Đã xong, bấm để xem');
  await trayRoom(false);
  check('bung ra thì qua đoạn vừa xong', (await lastCall('room'))[1] === 'r1');
  await rooms('r2'); await receive({ type: 'tray', able: true, side: 'free', folded: false, corner: 'br', bubble: true });
  await page.fill('#text', '');
  await page.click('#add');
  check('nút + có mục đặt comment vì SketchUp đang mở', (await page.textContent('#menu')).includes('comment')); await page.keyboard.press('Escape');
  await page.click('#drawer-open');
  check('có mục Claude bên ngoài', await page.isVisible('#outside-open')); await page.click('#drawer-open');
  await receive({ ...empty, old: [] });

  // ---- nhiều tab trong SketchUp 2027
  await page.fill('#text', 'dở ở tab một');
  await receive({ ...empty, tab: 't2', file: 'hai.skp', old: [], draft: { text: '', images: [] } });
  check('đổi tab thì chữ gõ dở được cất cho đúng tab cũ, ô nhắn trống', JSON.stringify((await lastCall('draft')).filter((_, i) => i !== 3)) === JSON.stringify(['draft', 'dở ở tab một', [], 't1', [], []]) && (await page.inputValue('#text')) === '', await lastCall('draft'));
  await receive({ type: 'elsewhere', state: 'wait', file: 'mot.skp' });
  check('bot chờ ở tab khác thì báo rõ tab nào, khoá nút Gửi, có nút Dừng', (await page.textContent('#elsewhere span')).includes('quay lại tab mot.skp') && await page.isDisabled('#send') && await page.isVisible('#elsewhere-stop'));
  const sends = await page.evaluate(() => window.calls.filter(c => c[0] === 'send').length);
  await page.fill('#text', 'nhắn ở tab hai'); await page.press('#text', 'Enter');
  check('lúc đó bấm Enter thì chữ vẫn còn, chưa gửi', (await page.inputValue('#text')) === 'nhắn ở tab hai' && sends === await page.evaluate(() => window.calls.filter(c => c[0] === 'send').length));
  await page.click('#elsewhere-stop');
  check('nút Dừng ở tab này dừng được bot', (await lastCall('stop')) !== null);
  await receive({ type: 'elsewhere', state: 'closed', file: 'mot.skp' });
  check('tab kia đóng thì báo, gửi lại được', (await page.textContent('#elsewhere span')).includes('đã đóng') && !(await page.isDisabled('#send')) && !(await page.isVisible('#elsewhere-stop')));
  await page.press('#text', 'Enter');
  check('tin gửi kèm đúng mã tab', (await lastCall('send'))[4] === 't2' && !(await page.isVisible('#elsewhere')));
  await receive({ ...empty, tab: 't1', old: [], draft: { text: 'dở ở tab một', images: [] } });
  check('về tab cũ thì chữ gõ dở hiện lại', (await page.inputValue('#text')) === 'dở ở tab một');
  await receive({ type: 'elsewhere', state: null, file: null });
  await receive({ ...empty, tab: 't1', old: [], draft: { text: 'khác', images: [] } });
  check('cùng tab thì không ghi đè chữ đang gõ', (await page.inputValue('#text')) === 'dở ở tab một');

  // ---- ảnh giao diện
  const scene = [['user', 'Vẽ tủ 1200 x 600 x 2200, chia 3 đợt, hai cánh mở'], ['steps', 'Đang xem model\nĐang dựng hình\nĐang dựng hình\nĐang đo và kiểm khối'],
    ['assistant', '## Đã dựng xong tủ\nTủ **1200 x 600 x 2200 mm**, gồm 9 tấm, không có khối nào chồng nhau.\n\n| Chi tiết | Cỡ (mm) | Số lượng |\n|---|---|--:|\n| Hông | 600 x 2200 x 18 | 2 |\n| Đợt | 1164 x 580 x 18 | 3 |\n| Cánh | 597 x 2194 x 18 | 2 |\n\nMuốn đổi khoảng cách đợt thì nhắn số cụ thể.']];
  const by = { engine: 'Claude', asked: 'Opus 5.6', answered: ['Opus 5.6'], ids: ['claude-opus-5-6'], reports: true, work: 72, new: 1530, cached: 21000, out: 1090 };
  await page.fill('#text', ''); await page.evaluate(() => { document.getElementById('skills').hidden = true; });
  await receive({ ...empty, file: 'Tủ áo phòng ngủ.skp', folder: 'D:/Du an/Can ho', old: [{ title: 'Đo lại vách bếp', at: '24/12/2026 21:00' }, { title: 'Kệ sách phòng làm việc, 5 tầng', at: '23/12/2026 09:12' }] });
  await receive({ type: 'mode', value: 'acceptEdits', modes, planned: false }); await models({ groups: [claude, { ...gpt, listed: true, models: [['openai:', 'GPT-6.3-Astra', 'gpt-6.3-astra']] }] });
  await limits({ at: later, windows: [{ minutes: 300, used: 42, resets: later }, { minutes: 10080, used: 17, resets: later }] }); await usage({ new: 1530, cached: 21000, out: 1090, context: 22530, work: 72 });
  for (const theme of ['light', 'dark']) {
    await page.evaluate(t => { document.documentElement.dataset.theme = t; }, theme);
    await receive({ ...empty, file: 'Tủ áo phòng ngủ.skp', folder: 'D:/Du an/Can ho', old: [{ title: 'Đo lại vách bếp', at: '24/12/2026 21:00' }, { title: 'Kệ sách phòng làm việc, 5 tầng', at: '23/12/2026 09:12' }] });
    await shot(theme + '_1_trong');
    await page.click('#drawer-open'); await shot(theme + '_2_ngan'); await page.click('#drawer-open'); await page.waitForTimeout(300);
    for (const [role, text] of scene) await receive({ type: 'message', role, text });
    await receive({ type: 'by', value: by }); await receive({ type: 'undo', ready: true, backup: true });
    await shot(theme + '_3_chat');
    await page.click('#model'); await shot(theme + '_4_model'); await page.keyboard.press('Escape');
    await page.click('#mode'); await shot(theme + '_5_quyen'); await page.keyboard.press('Escape');
    await receive({ type: 'undo', ready: false, backup: false });
    await receive({ type: 'running', value: true }); await receive({ type: 'clock', seconds: 64, ticking: true });
    await receive({ type: 'question', id: 99, title: 'Cho phép lưu hoặc xuất file?', files: ['tu_ao.pdf'], detail: 'Sketchup.active_model.export("D:/Du an/Can ho/tu_ao.pdf")', permanent: true, again: true });
    await shot(theme + '_6_hoi'); await receive({ type: 'running', value: false });
    await page.evaluate(() => { files = [{ id: 'a', ten: 'Báo giá nội thất căn hộ mẫu lần thứ ba đã chỉnh sửa.xlsx', note: 'Excel, 4 sheet, 92.000 ký tự', tep: 'x', long: true, dai: 92000 }, { id: 'b', ten: 'cũ.xls', error: 'Excel bản cũ, mở ra rồi lưu lại thành .xlsx.' }]; showFiles(); }); await shot(theme + '_9_tep');
    await page.evaluate(() => { files = []; showFiles(); });
  }
  await page.setViewportSize({ width: 320, height: 560 }); await shot('dark_7_hep');
  await page.setViewportSize({ width: 420, height: 720 });

  check('không có lỗi JavaScript', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : `TẤT CẢ ĐẠT (${passed})`);
  process.exit(failures.length ? 1 : 0);
})();
