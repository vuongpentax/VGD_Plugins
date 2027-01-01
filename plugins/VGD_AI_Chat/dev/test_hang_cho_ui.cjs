// Test hàng chờ (ui/queue.js): gửi thêm lúc bot đang làm, sửa, bỏ, giữ lại sau khi dừng, câu xin phép, dải mỏng không báo xong sớm.
// Chạy: node dev/test_hang_cho_ui.cjs (từ plugins/VGD_AI_Chat). Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
// Phần chạy thật của hàng chờ: mcp/VGD_AI_Chat_Panel/dev/test_hang_cho.py. Trên GitHub thì in ảnh nhỏ vào nhật ký, dòng "ANH ...".
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
const PNG = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
const failures = [];
let passed = 0;
const check = (name, ok, detail) => {
  console.log((ok ? 'OK   ' : 'FAIL ') + name + (ok || detail === undefined ? '' : ' ' + JSON.stringify(detail)));
  if (ok) passed += 1; else failures.push(name);
};

(async () => {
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
  const calls = name => page.evaluate(n => window.calls.filter(c => c[0] === n), name);
  const last = async name => (await calls(name)).pop() || null;
  const inside = () => page.evaluate(() => { const box = document.getElementById('queue').getBoundingClientRect(); return document.documentElement.scrollWidth <= innerWidth && box.left >= 0 && box.right <= innerWidth && document.getElementById('composer').getBoundingClientRect().bottom <= innerHeight; });
  const shot = async name => {
    await page.waitForTimeout(300);
    if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') }); }
    if (process.env.GITHUB_ACTIONS === 'true') console.log(`ANH ${name} ${(await page.screenshot({ type: 'jpeg', quality: 60 })).toString('base64')}`);
  };
  const state = more => receive({ type: 'state', app: 'chung', tab: 't1', file: 'Bong bóng chung', folder: 'C:/duan', running: false, old: [], log: [{ role: 'user', text: 'Vẽ tủ bếp chữ L theo bản vẽ đính kèm' }, { role: 'assistant', text: 'Đang dựng thùng dưới, xong sẽ tới thùng trên.' }], ...more });
  const queue = (list, why = null) => receive({ type: 'queue', why, list: list.map(([id, text, more = '', held = false]) => ({ id, text, more, held })) });

  // ---- nơi không có hàng chờ thì như trước: đang làm là chưa gửi thêm được
  await state({ app: 'su' });
  await receive({ type: 'running', value: true });
  await page.fill('#text', 'gửi thêm');
  await page.press('#text', 'Enter');
  check('không có hàng chờ: đang làm thì nút Gửi ẩn, Enter không gửi', !(await page.isVisible('#send')) && (await last('send')) === null && (await page.inputValue('#text')) === 'gửi thêm');
  await page.fill('#text', '');

  // ---- bong bóng chung
  await state({ running: true });
  await queue([]);
  check('đang làm, ô nhắn trống: chỉ có nút Dừng, chữ mờ nói nhắn thêm được', await page.isVisible('#stop') && !(await page.isVisible('#send')) && (await page.getAttribute('#text', 'placeholder')).startsWith('Nhắn thêm') && await page.isHidden('#queue'));
  const stopAt = (await page.locator('#stop').boundingBox()).x;
  await page.fill('#text', 'đổi mặt bếp sang đá trắng');
  const [stop, send] = [await page.locator('#stop').boundingBox(), await page.locator('#send').boundingBox()];
  check('gõ chữ thì có thêm nút Gửi, nằm đúng chỗ quen tay, nút Dừng dời qua trái', send && send.x === stopAt && stop.x < send.x && await page.isEnabled('#send'), [stopAt, stop, send]);
  await page.press('#text', 'Enter');
  check('Enter thì gửi, ô nhắn trống lại', (await last('send'))[1] === 'đổi mặt bếp sang đá trắng' && (await page.inputValue('#text')) === '' && !(await page.isVisible('#send')));
  await page.evaluate(src => { images = [src]; showImages(); }, PNG);
  check('chỉ có ảnh cũng gửi được', await page.isVisible('#send'));
  await page.click('#send');
  check('ảnh đi theo tin', (await last('send'))[2].length === 1);

  await queue([['a', 'đổi mặt bếp sang đá trắng'], ['b', 'thêm đèn led dưới tủ trên, ánh sáng vàng, chạy hết chiều dài mặt bếp <b>', '1 ảnh, từ điện thoại']]);
  const rows = () => page.evaluate(() => [...document.querySelectorAll('#queue [data-queued]')].map(r => r.innerText));
  check('hiện từng tin chờ, chữ của tin không thành thẻ HTML', (await page.textContent('#queue-title')) === '2 tin chờ, bot xong việc này sẽ làm tới.' && (await rows()).length === 2 && (await rows())[1].includes('1 ảnh, từ điện thoại') && await page.evaluate(() => !document.querySelector('#queue b')), await rows());
  check('không tràn khung', await inside());
  await receive({ type: 'question', id: 5, title: 'Cho phép sửa trong 3ds Max?', files: [], detail: 'x', permanent: false, again: true });
  check('đang xin phép thì nói tin chờ không tính là trả lời', (await page.textContent('#queue-title')).includes('không tính là trả lời'));
  await shot('hang_cho_1_dang_hoi');
  await page.click('#q5 .main');
  check('trả lời xong thì hết câu đó', !(await page.textContent('#queue-title')).includes('không tính') && JSON.stringify(await last('answer')) === JSON.stringify(['answer', 5, true, false]));

  // ---- sửa, bỏ
  await page.click('#queue [data-queued=a] [data-do=drop]');
  check('bấm Bỏ thì báo đúng tin', JSON.stringify(await last('queue_drop')) === JSON.stringify(['queue_drop', 'a']));
  await page.fill('#text', 'đang gõ dở');
  await page.click('#queue [data-queued=b] [data-do=edit]');
  check('ô nhắn đang có chữ thì chưa sửa, không đè mất chữ', (await last('queue_edit')) === null && (await page.inputValue('#text')) === 'đang gõ dở');
  await page.fill('#text', '');
  await page.click('#queue [data-queued=b] [data-do=edit]');
  check('ô trống thì xin tin đó về', JSON.stringify(await last('queue_edit')) === JSON.stringify(['queue_edit', 'b']));
  await receive({ type: 'take_back', value: { text: 'thêm đèn led', images: [PNG], files: [], spoken: true } });
  check('tin về ô nhắn, đủ chữ và ảnh', (await page.inputValue('#text')) === 'thêm đèn led' && await page.evaluate(() => images.length === 1 && document.querySelectorAll('#images img').length === 1));
  await page.press('#text', 'Enter');
  check('tin nhắn bằng giọng nói sửa rồi gửi lại vẫn tính là giọng nói', (await last('send'))[3] === true);

  // Danh sách vẽ lại thì con trỏ còn ở nút đang bấm dở
  await queue([['a', 'một'], ['b', 'hai']]);
  await page.focus('#queue [data-queued=b] [data-do=drop]');
  await queue([['b', 'hai']]);
  check('danh sách đổi thì con trỏ bàn phím không rơi mất', await page.evaluate(() => document.activeElement.dataset.do === 'drop' && document.activeElement.closest('[data-queued]').dataset.queued === 'b'));

  // ---- dải mỏng, bong bóng: giữa hai tin thì chưa phải là xong
  const strip = () => page.evaluate(() => document.getElementById('strip').className);
  await receive({ type: 'tray', able: true, side: 'right', folded: true });
  await receive({ type: 'running', value: false });
  check('còn tin chờ thì thu gọn vẫn báo đang làm', (await strip()).includes('work'), await strip());
  await receive({ type: 'running', value: true }); await queue([]); await receive({ type: 'running', value: false });
  check('hết tin chờ mới báo xong', (await strip()).includes('done'), await strip());
  await receive({ type: 'tray', able: true, side: 'right', folded: false });

  // ---- dừng thì giữ lại
  await queue([['a', 'đổi mặt bếp sang đá trắng', '', true], ['b', 'thêm đèn led dưới tủ trên', '1 ảnh', true], ['c', 'tin mới gửi']], 'dung');
  const words = () => page.evaluate(() => [...document.querySelectorAll('#queue p')].map(p => p.textContent));
  check('tin bị giữ nằm riêng, có Làm tiếp và Bỏ hết', JSON.stringify(await words()) === JSON.stringify(['1 tin chờ, bot xong việc này sẽ làm tới.', 'Đã dừng, còn giữ 2 tin chưa làm.']), await words());
  await shot('hang_cho_2_giu_lai');
  await page.click('#queue [data-do=clear]');
  check('Bỏ hết phải bấm hai lần', (await last('queue_clear')) === null && (await page.textContent('#queue [data-do=clear]')) === 'Bỏ thật?');
  await page.click('#queue [data-do=clear]');
  check('bấm lần hai mới bỏ', (await last('queue_clear')) !== null);
  await page.click('#queue [data-do=go]');
  check('Làm tiếp', (await last('queue_go')) !== null);
  await queue([['a', 'x', '', true]], 'loi');
  check('giữ vì lỗi thì nói là lỗi', (await words())[0].startsWith('Lượt vừa rồi bị lỗi'));

  // ---- khung hẹp, nhiều tin dài
  await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; });
  await page.setViewportSize({ width: 320, height: 560 });
  await receive({ type: 'running', value: true });
  await queue(Array.from({ length: 10 }, (_, i) => ['r' + i, `tin số ${i} khá dài để coi nó có tràn ra ngoài khung hay không`, i % 3 ? '' : 'Báo giá nội thất căn hộ mẫu lần thứ ba.xlsx']));
  check('khung hẹp, mười tin: vẫn thấy ô nhắn, danh sách tự cuộn', await inside() && await page.evaluate(() => { const q = document.getElementById('queue'); return q.scrollHeight > q.clientHeight && document.getElementById('log').clientHeight > 60; }));
  await shot('hang_cho_3_hep');

  check('không có lỗi JavaScript', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : `TẤT CẢ ĐẠT (${passed})`);
  process.exit(failures.length ? 1 : 0);
})();
