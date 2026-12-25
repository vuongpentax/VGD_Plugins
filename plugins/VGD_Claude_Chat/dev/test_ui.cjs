// Test giao diện VGD Claude Chat (ui/index.html): theme chung, thanh cuộn, ô tick, gửi tin, tin nháp, cấp độ quyền, token, hỏi cho phép, cài đặt.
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
  await receive({ type: 'state', tab: 't1', file: 'tu.skp', folder: 'C:/duan', model: 'claude:', running: false,
    log: Array.from({ length: 60 }, (_, i) => ({ role: 'assistant', text: 'Dòng ' + i })),
    old: [], models: [{ label: 'Claude', models: [['claude:', 'Mặc định']] }] });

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
  check('Enter gửi tin nhắn', JSON.stringify(await lastCall('send')) === JSON.stringify(['send', 'vẽ tủ', [], true, 't1']), await lastCall('send'));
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
  check('đang gõ thì cất tin nháp', JSON.stringify(await lastCall('draft')) === JSON.stringify(['draft', 'đang gõ dở', [], true, 't1']), await lastCall('draft'));
  await page.fill('#text', '');

  // ---- cấp độ quyền
  const modes = [['default', 'Manual', 'Hỏi trước.'], ['acceptEdits', 'Accept edits', 'Tự sửa.'], ['plan', 'Plan', 'Chỉ xem.'], ['auto', 'Auto', 'Tự làm.'], ['bypassPermissions', 'Bypass permissions', 'Không hỏi.']];
  await receive({ type: 'mode', value: 'acceptEdits', modes, planned: false });
  check('đủ năm cấp, đúng thứ tự', (await page.locator('#mode option').allTextContents()).join() === modes.map(m => m[1]).join());
  check('hiện cấp đang dùng và lời giải thích', (await page.inputValue('#mode')) === 'acceptEdits' && (await page.textContent('#mode-note')).startsWith('Tự sửa.'));
  await page.selectOption('#mode', 'plan');
  check('chọn cấp khác thì báo cho plugin', JSON.stringify(await lastCall('pick_mode')) === JSON.stringify(['pick_mode', 'plan']));
  await receive({ type: 'mode', value: 'bypassPermissions', modes, planned: false });
  check('Bypass có chữ cảnh báo', await page.evaluate(() => document.getElementById('mode-note').classList.contains('risky')));
  await page.setViewportSize({ width: 340, height: 640 });
  check('khung hẹp vẫn đủ ô chọn và nút, không tràn', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.getElementById('send').getBoundingClientRect().right <= innerWidth));
  await page.setViewportSize({ width: 420, height: 720 });
  await page.keyboard.press('Control+Shift+M');
  check('Ctrl+Shift+M tới ô chọn cấp', await page.evaluate(() => document.activeElement.id === 'mode'));
  check('chưa có kế hoạch thì không hiện nút làm luôn', !(await page.isVisible('#plan')));
  await receive({ type: 'mode', value: 'plan', modes, planned: true });
  await page.click('#plan button:text-is("Làm, hỏi từng bước (Manual)")');
  check('bấm làm theo kế hoạch', JSON.stringify(await lastCall('go')) === JSON.stringify(['go', 'default']) && !(await page.isVisible('#plan')));
  await receive({ type: 'running', value: true });
  check('đang chạy thì khoá ô chọn cấp', await page.isDisabled('#mode'));
  await receive({ type: 'running', value: false });

  // ---- token và nhắc mở chat mới
  const usage = value => receive({ type: 'usage', value });
  check('chưa có số thì không hiện dòng token', !(await page.isVisible('#usage')) && !(await page.isVisible('#long')));
  await usage({ new: 530, cached: 21000, out: 1090, context: 12345 });
  const line = await page.textContent('#usage');
  check('hiện token của lượt và độ dài chat', line === 'Token lượt này: gửi mới 530, đọc lại 21,0k, trả lời 1,1k. Chat đang dài 12,3k.', line);
  check('chat còn ngắn thì không nhắc', !(await page.isVisible('#long')));
  await usage({ new: 10418, out: 589 });
  check('không báo phần đọc lại thì không ghi', (await page.textContent('#usage')) === 'Token lượt này: gửi 10,4k, trả lời 589.', await page.textContent('#usage'));
  await usage({ new: 5, out: 2, work: 72.4, wait: 20 });
  check('hiện thời gian làm, tách lúc chờ bấm', (await page.textContent('#usage')) === 'Làm trong 1 phút 12 giây (chờ anh/chị bấm 20 giây). Token lượt này: gửi 5, trả lời 2.', await page.textContent('#usage'));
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
  const short = () => page.textContent('#limits summary');
  const later = Math.floor(Date.now() / 1000) + 3 * 86400;
  await limits({});
  check('chưa có số hạn mức thì nói rõ', (await short()) === 'Hạn mức Claude: chưa có số' && !(await page.isVisible('#limits-note')), await short());
  await limits({ at: later - 3 * 86400, windows: [{ minutes: 300, used: 42, resets: later }, { minutes: 10080, used: 17, resets: later }] });
  check('hiện cả hai mức và giờ mở lại', /^Hạn mức Claude: đã dùng 5 giờ 42% \(mở lại \d\d:\d\d ngày \d+\/\d+\), tuần 17% \(mở lại .+\)$/.test(await short()), await short());
  await page.click('#limits summary');
  check('bấm thì mở ra thanh mức dùng, nằm gọn trong khung', (await page.locator('#limits .limit').count()) === 2 && await page.isVisible('#limits-page') && !(await page.isVisible('#limits-read')) && await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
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
  check('hãng không báo số thì ẩn hết', !(await page.isVisible('#usage')) && !(await page.isVisible('#long')));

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
  const pins = more => receive({ type: 'pins', tool: false, draft: null, unsaved: false, always: true, list: [], ...more });
  const last = async (name, args) => JSON.stringify(await lastCall(name)) === JSON.stringify([name, ...args]);
  await pins({});
  await page.click('#pins-open');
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
  check('nút Comment ghi số chưa xong, cái xong nằm cuối', (await page.textContent('#pins-open')) === 'Comment (3)' && (await page.evaluate(() => [...document.querySelectorAll('.pin')].map(p => p.id).join())) === 'pin-aa2,pin-aa3,pin-aa4,pin-aa1');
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
  check('khung hẹp: ngăn Comment và hàng nút trên không tràn', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.getElementById('theme').getBoundingClientRect().right <= innerWidth), await page.evaluate(() => [document.documentElement.scrollWidth, document.getElementById('theme').getBoundingClientRect().right]));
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
    const allowed = ['P', 'DIV', 'TABLE', 'THEAD', 'TBODY', 'TR', 'TH', 'TD', 'BUTTON', 'SMALL', 'B', 'CODE', 'PRE', 'UL', 'OL', 'LI'];
    const all = [...document.querySelectorAll('#messages .assistant *')];
    return !window.hong && all.every(e => allowed.includes(e.tagName)) && all.every(e => [...e.attributes].every(a => ['class', 'type', 'title', 'data-link', 'value'].includes(a.name)));
  }));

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
  check('đang có chat thì không hiện đoạn cũ', !(await page.isVisible('#old')));
  const empty = { type: 'state', tab: 't1', file: 'tu.skp', folder: 'C:/duan', model: 'claude:', running: false, log: [], models: [{ label: 'Claude', models: [['claude:', 'Mặc định']] }] };
  await receive({ ...empty, old: [{ title: 'vẽ <i>tủ', at: '25/12/2026 07:00' }, { title: 'sửa kệ', at: '24/12/2026 21:00' }] });
  check('đoạn đang mở trống thì hiện các đoạn cũ', await page.isVisible('#old') && (await page.textContent('#old-list')).includes('vẽ <i>tủ'));
  await page.locator('#old-list button:text-is("Mở lại")').nth(1).click();
  check('bấm Mở lại gửi đúng đoạn', JSON.stringify(await lastCall('open_old')) === JSON.stringify(['open_old', 1]));
  await page.locator('#old-list button:text-is("Xoá hẳn")').first().click();
  check('bấm Xoá hẳn gửi đúng đoạn', JSON.stringify(await lastCall('delete_old')) === JSON.stringify(['delete_old', 0]));
  await receive({ type: 'message', role: 'user', text: 'a' });
  check('gửi tin mới thì ẩn đoạn cũ', !(await page.isVisible('#old')));

  // ---- giọng nói. page.fill và keyboard.insertText đưa chữ vào không qua phím, giống bảng micro của Windows và bộ gõ tiếng Việt
  const sent = async () => { await page.press('#text', 'Enter'); return (await lastCall('send')).slice(1); };
  const typed = text => page.locator('#text').pressSequentially(text);
  const put = text => page.keyboard.insertText(text);
  // Trả lại sau khi các tin gửi bằng fill ở trên làm khung nghĩ vừa có tin nói
  await typed('a b'); await sent();
  await typed('xoa tu.skp nghe');
  check('gõ bằng phím thì không phải chữ nói', JSON.stringify(await sent()) === JSON.stringify(['xoa tu.skp nghe', [], false, 't1']), await lastCall('send'));
  await typed('xoa'); await page.press('#text', 'Backspace'); await put('á'); await typed(' tu.skp');
  check('bộ gõ tiếng Việt sửa dấu trong từ thì vẫn là chữ gõ', JSON.stringify(await sent()) === JSON.stringify(['xoá tu.skp', [], false, 't1']), await lastCall('send'));
  await page.evaluate(() => {
    const t = document.getElementById('text');
    const key = (name, code) => t.dispatchEvent(new KeyboardEvent('keydown', { key: name, code, bubbles: true }));
    const put = (data, inputType) => { t.value += data; t.dispatchEvent(new InputEvent('input', { inputType, data, bubbles: true })); };
    key('Process', 'KeyX'); put('xoá', 'insertCompositionText'); key(' ', 'Space'); put('xoá', 'insertCompositionText'); put(' ', 'insertText');
    t.value = 'xoá ';
  });
  await typed('tu.skp');
  check('bộ gõ Telex có sẵn của Windows cũng là chữ gõ', JSON.stringify(await sent()) === JSON.stringify(['xoá tu.skp', [], false, 't1']), await lastCall('send'));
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
  check('khung hẹp nhất: nút micro không đè chữ, không tràn', await page.evaluate(() => {
    const t = document.getElementById('text').getBoundingClientRect(), m = document.querySelector('.mic[data-for=text]').getBoundingClientRect();
    return m.right <= t.right && m.left >= t.right - parseFloat(getComputedStyle(document.getElementById('text')).paddingRight) && document.documentElement.scrollWidth <= 320;
  }));
  await page.setViewportSize({ width: 420, height: 720 });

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
  await receive({ type: 'setup', state: 'installing', busy: true, name: 'Claude', site: 'claude.ai' });
  check('đang cài thì khoá ô chọn model', await page.isDisabled('#model'));
  await receive({ type: 'setup', state: 'ready', name: 'Claude', site: 'claude.ai' });
  check('cài và đăng nhập xong thì ẩn hướng dẫn, mở ô nhập', !(await page.isVisible('#setup')) && !(await page.isDisabled('#text')) && !(await page.isDisabled('#model')));
  await receive({ ...empty, old: [], draft: { text: 'tin nháp', images: [] } });
  check('mở lại khung thì tin nháp hiện lại', (await page.inputValue('#text')) === 'tin nháp');

  // ---- nhiều tab trong SketchUp 2027
  await page.fill('#text', 'dở ở tab một');
  await receive({ ...empty, tab: 't2', file: 'hai.skp', old: [], draft: { text: '', images: [] } });
  check('đổi tab thì chữ gõ dở được cất cho đúng tab cũ, ô nhắn trống', JSON.stringify((await lastCall('draft')).filter((_, i) => i !== 3)) === JSON.stringify(['draft', 'dở ở tab một', [], 't1']) && (await page.inputValue('#text')) === '', await lastCall('draft'));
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

  check('không có lỗi JavaScript', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : `TẤT CẢ ĐẠT (${passed})`);
  process.exit(failures.length ? 1 : 0);
})();
