// Test bảng chia việc của bot điều phối (ui/jobs.js): nút Điều phối, bảng chờ duyệt, đang chạy, hỏi, hỏng, xong; khung hẹp, nền tối.
// Chạy: node dev/test_dieu_phoi_ui.cjs (từ plugins/VGD_AI_Chat). Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
// Phần chạy thật: mcp/VGD_AI_Chat_Panel/dev/test_dieu_phoi.py. Trên GitHub thì in ảnh nhỏ vào nhật ký, dòng "ANH ...".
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
  const last = name => page.evaluate(n => window.calls.filter(c => c[0] === n).pop() || null, name);
  const same = (one, other) => JSON.stringify(one) === JSON.stringify(other);
  const inside = () => page.evaluate(() => {
    const row = document.querySelector('#composer .row'), fits = [...document.querySelectorAll('#board *, #composer .row > *')].filter(e => e.offsetParent).every(e => { const box = e.getBoundingClientRect(); return box.left >= 0 && box.right <= innerWidth + 0.5; });
    return document.documentElement.scrollWidth <= innerWidth && fits && row.scrollWidth <= row.clientWidth && document.getElementById('composer').getBoundingClientRect().bottom <= innerHeight;
  });
  const shot = async name => {
    await page.waitForTimeout(300);
    if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') }); }
    if (process.env.GITHUB_ACTIONS === 'true') console.log(`ANH ${name} ${(await page.screenshot({ type: 'jpeg', quality: 60 })).toString('base64')}`);
  };
  const LOG = [{ role: 'user', text: 'Làm cả bếp: dựng tủ, trải mặt bằng, lập bảng vật tư, đưa qua 3ds Max' }, { role: 'assistant', text: 'Em chia thành 4 việc, anh xem rồi bấm Chạy. Độ dày ván 18 mm là em tự chọn.' }, { role: 'board', text: 'Bảng chia việc' }];
  const state = more => receive({ type: 'state', app: 'chung', tab: 't1', file: 'Bong bóng chung', folder: 'C:/duan', running: false, old: [], log: LOG, ...more });
  const job = (so, ten, app, file, stateName, said, more = {}) => ({ so, ten, app, file, state: stateName, said, lam: 'Dựng tủ dưới dài 2400, sâu 600, cao 850.\nXong thì đo lại.', cho: [], giao: [], phieu: [], tep: [], tom_tat: '', chat: false, ...more });
  const board = (list, more = {}) => receive({ type: 'board', able: true, on: true, running: false, moving: false, draft: false, over: false, can: false, dau: 'ab12', list, ...more });

  // ---- nơi không có bot điều phối thì như trước
  await state({ app: 'su', log: [] });
  check('không có bot điều phối thì không hiện nút, không có bảng', await page.isHidden('#boss') && await page.evaluate(() => !document.getElementById('board')));
  await state({ log: [] });
  await receive({ type: 'queue', why: null, list: [] });
  await receive({ type: 'programs', folder: 'C:/duan', list: ['su', 'max', 'cad'].map(id => ({ id, name: id, state: 'mo', file: 'bep.skp', path: '', count: 1, windows: [{ pid: 1, name: 'bep.skp' }], unsaved: [] })) });
  await board([], { on: false });
  check('bong bóng chung có nút Điều phối, đang tắt', await page.isVisible('#boss') && (await page.getAttribute('#boss', 'aria-pressed')) === 'false' && await page.isVisible('#welcome'));
  // Bong bóng thật còn có nút Chụp vùng, và rộng 400
  await page.evaluate(() => { document.getElementById('snip').hidden = false; document.getElementById('note').hidden = false; });
  await page.setViewportSize({ width: 400, height: 620 });
  check('hàng nút dưới ô nhắn không tràn, thấy chữ Điều phối', await inside() && await page.isVisible('#boss span'));
  await receive({ type: 'running', value: true });
  await page.fill('#text', 'nhắn thêm');
  check('đang làm mà nhắn thêm: đủ cả nút Dừng, Gửi, không tràn', await inside() && await page.isVisible('#stop') && await page.isVisible('#send'));
  await page.fill('#text', '');
  await receive({ type: 'running', value: false });
  await page.click('#boss');
  check('bấm thì xin bật', same(await last('boss'), ['boss', true]));
  await board([]);
  check('đang bật: nút sáng, chữ mờ nói nhắn cả công trình', (await page.getAttribute('#boss', 'aria-pressed')) === 'true' && (await page.getAttribute('#text', 'placeholder')).startsWith('Nhắn cả công trình'));
  await shot('dieu_phoi_1_bat');
  await page.click('#boss');
  check('bấm nữa thì xin tắt', same(await last('boss'), ['boss', false]));

  // ---- bảng chờ duyệt
  await state();
  const LIST = [job(1, 'Dựng tủ bếp', 'SketchUp', 'bep.skp', 'moi', 'chờ anh/chị bấm Chạy', { giao: ['Dài tủ dưới (mm)', 'Số cánh (không)'] }), job(2, 'Trải mặt bằng, kích thước', 'AutoCAD', 'mat_bang.dwg', 'moi', 'chờ anh/chị bấm Chạy', { cho: [1] }),
    job(3, 'Bảng vật tư', 'Excel', '', 'moi', 'chờ anh/chị bấm Chạy', { cho: [1] }), job(4, 'Gán vật liệu, đèn', '3ds Max', 'phoi_canh_bep.max', 'moi', 'chờ anh/chị bấm Chạy', { cho: [1] })];
  await board(LIST, { draft: true });
  const rows = () => page.evaluate(() => [...document.querySelectorAll('#board .job')].map(r => r.querySelector('summary').innerText.replace(/\s*\n\s*/g, ' | ')));
  check('bảng nằm cuối đoạn chat, đủ bốn dòng', (await rows()).length === 4 && await page.evaluate(() => document.getElementById('messages').lastElementChild.id === 'board'), await rows());
  check('mỗi dòng có số, tên, phần mềm, file, tình trạng', (await rows())[1].includes('2. Trải mặt bằng, kích thước') && (await rows())[1].includes('AutoCAD, mat_bang.dwg') && (await rows())[1].includes('chờ anh/chị bấm Chạy'), await rows());
  check('nói rõ xoá, lưu đè vẫn hỏi riêng', (await page.textContent('#board')).includes('Xoá, đổi tên, lưu đè file thì từng bot vẫn hỏi riêng'));
  check('không tràn khung', await inside());
  await shot('dieu_phoi_2_cho_duyet');
  await page.click('#board [data-job="1"] summary');
  check('bấm dòng thì xổ lời giao, số phải giao', await page.isVisible('#board [data-job="1"] .more') && (await page.textContent('#board [data-job="1"] .more')).includes('Dài tủ dưới (mm)'));
  await board(LIST, { draft: true });
  check('bảng vẽ lại thì dòng đang xổ vẫn xổ', await page.evaluate(() => [1, 2].map(so => document.querySelector(`#board [data-job="${so}"] details`).open).join()) === 'true,false');
  await page.click('#board > .row [data-do=go]');
  check('bấm Chạy', same(await last('board_go'), ['board_go', 'ab12']));

  // ---- đang chạy: xong, đang làm, xin phép, chờ
  const sheet = [{ ten: 'Dài tủ dưới', gia_tri: '2400', don_vi: 'mm', tep: 'bep.skp', mon: 'Tủ dưới' }, { ten: 'Số cánh', gia_tri: '6', don_vi: 'không', tep: 'bep.skp', mon: '' }];
  const RUN = [{ ...LIST[0], state: 'xong', said: 'xong', phieu: sheet, tep: ['C:/duan/tu_bep.dxf'], tom_tat: 'Đã dựng 7 khối, không chồng nhau.', chat: true }, { ...LIST[1], state: 'lam', said: 'đang làm', chat: true },
    { ...LIST[2], state: 'phep', said: 'chờ anh/chị cho phép, bấm để xem', chat: true }, { ...LIST[3], state: 'cho', said: 'tới lượt là làm' }];
  await board(RUN, { running: true, moving: true });
  check('đang chạy: có Dừng hết, không còn nút Chạy', await page.isVisible('#board > .row [data-do=stop]') && await page.evaluate(() => !document.querySelector('#board > .row [data-do=go]')) && (await page.textContent('#board > p')).includes('xong 1 trên 4'));
  const more = await page.innerText('#board [data-job="1"] .more');
  check('việc xong: xem được phiếu, file, đã làm gì', more.includes('2400 mm') && /Số cánh\s+6\s/.test(more + ' ') && !more.includes('6 không') && more.includes('C:/duan/tu_bep.dxf') && !more.includes('`') && more.includes('Đã dựng 7 khối'), more);
  check('không tràn khung lúc đang chạy', await inside());
  await shot('dieu_phoi_3_dang_chay');
  await page.click('#board [data-job="3"] [data-do=see]');
  check('việc đang xin phép thì bấm một cái là tới câu hỏi', same(await last('board_open'), ['board_open', 3]));
  // Nút xem đoạn chat nằm ngay trên dòng: việc đang làm chưa xổ ra cũng bấm được, bấm không làm dòng xổ ra
  const seen = await page.evaluate(() => [...document.querySelectorAll('#board .job')].map(r => { const b = r.querySelector('[data-do=open]'); return b ? !b.closest('details') && b.offsetHeight > 20 && b.getBoundingClientRect().top - r.getBoundingClientRect().top < 16 : null; }));
  check('mỗi việc đã có đoạn chat đều có nút Chat ngay trên dòng, việc chưa làm thì không', same(seen, [true, true, true, null]), seen);
  await page.click('#board [data-job="2"] [data-do=open]');
  check('bấm Chat lúc dòng đang thu gọn: tới đúng đoạn, dòng vẫn thu gọn', same(await last('board_open'), ['board_open', 2]) && await page.evaluate(() => !document.querySelector('#board [data-job="2"] details').open));
  await page.click('#board [data-job="1"] [data-do=open]');
  check('xem được đoạn chat của việc đã xong', same(await last('board_open'), ['board_open', 1]));
  check('chữ trên dòng không chui dưới nút Chat', await page.evaluate(() => [...document.querySelectorAll('#board .talks')].every(r => { const b = r.querySelector('.chat').getBoundingClientRect(); return [...r.querySelectorAll('summary b, summary small')].every(t => { const range = document.createRange(); range.selectNodeContents(t); return [...range.getClientRects()].every(c => c.right <= b.left || c.top >= b.bottom || c.bottom <= b.top); }); })));
  await page.click('#board > .row [data-do=stop]');
  check('Dừng hết', same(await last('board_stop'), ['board_stop']));

  // ---- tin mới tới thì bảng dời xuống cuối, không có hai bảng
  await receive({ type: 'message', role: 'assistant', text: 'Việc 1 dài 2400.' });
  await receive({ type: 'message', role: 'board', text: '' });
  check('bảng dời xuống cuối, chỉ một bảng', await page.evaluate(() => document.querySelectorAll('#board').length === 1 && document.getElementById('messages').lastElementChild.id === 'board') && (await rows()).length === 4);

  // ---- hỏng, đang dừng
  await board([{ ...RUN[0] }, { ...RUN[1], state: 'hong', said: 'hỏng: bản vẽ đang mở chỉ đọc' }, { ...RUN[2], state: 'hoi', said: 'chờ anh/chị trả lời: Ván dày 17 hay 18 mm?' }, { ...RUN[3], state: 'dung', said: 'đã dừng' }], { can: true });
  await page.focus('#board [data-job="2"] [data-do=again]');
  await shot('dieu_phoi_4_hong');
  await page.click('#board [data-job="2"] [data-do=again]');
  check('Làm lại đúng việc', same(await last('board_again'), ['board_again', 2]));
  await page.click('#board [data-job="4"] [data-do=skip]');
  check('Bỏ phải bấm hai lần', (await last('board_skip')) === null && (await page.textContent('#board [data-job="4"] [data-do=skip]')) === 'Bỏ thật?');
  await page.click('#board [data-job="4"] [data-do=skip]');
  check('bấm lần hai mới bỏ', same(await last('board_skip'), ['board_skip', 4]));
  check('việc chưa tới lượt thì nút Bỏ nằm trong phần xổ ra', await page.evaluate(() => !document.querySelector('#board [data-job="2"] > details [data-do=skip]') && !!document.querySelector('#board [data-job="2"] > .row [data-do=skip]')));
  check('đang dừng thì có Chạy tiếp', (await page.textContent('#board > .row [data-do=go]')) === 'Chạy tiếp');
  check('việc bot hỏi thì có nút Trả lời', (await page.textContent('#board [data-job="3"] [data-do=see]')) === 'Trả lời');

  // ---- qua đoạn của một việc: tin đầu ghi là từ bot điều phối, không có bảng, không có nút Điều phối
  await receive({ type: 'state', app: 'chung', tab: 't2', file: 'x', folder: 'C:/duan', running: true, old: [], log: [{ role: 'user', text: 'Việc 2: Trải mặt bằng', app: 'chung', dp: true }] });
  await receive({ type: 'board', able: false, on: false, list: [] });
  check('đoạn của một việc', await page.isHidden('#boss') && await page.evaluate(() => !document.getElementById('board')) && (await page.textContent('#messages')).includes('Từ bot điều phối'));
  await state();
  await board(RUN, { running: true });
  check('về lại đoạn điều phối thì còn đủ bảng', (await rows()).length === 4);

  // ---- đang thu gọn: bot điều phối rảnh mà bảng còn chạy thì vẫn báo đang làm, có việc hỏi thì báo hỏi, xong thì báo xong
  const strip = () => page.evaluate(() => document.getElementById('strip').className + '|' + document.querySelector('#strip em').textContent);
  await receive({ type: 'tray', able: true, side: 'right', folded: true });
  await board([RUN[0], RUN[1]], { running: true, moving: true });
  check('thu gọn mà bảng còn chạy', (await strip()).includes('work|Đang chạy bảng việc'), await strip());
  await board(RUN, { running: true, moving: true });
  check('thu gọn mà có việc đang hỏi', (await strip()).includes('ask|Việc 3 chờ cho phép'), await strip());
  await board([{ ...RUN[0] }], { over: true });
  check('cả bảng xong thì báo xong', (await strip()).includes('done|'), await strip());
  await receive({ type: 'tray', able: true, side: 'right', folded: false });

  // ---- khung hẹp, nền tối, tên dài
  await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; });
  await page.setViewportSize({ width: 320, height: 560 });
  await board([{ ...RUN[0], ten: 'Dựng tủ bếp dưới, tủ bếp trên, tủ lạnh âm và quầy bar theo bản vẽ mới nhất', file: 'mat_bang_can_ho_mau_ban_cuoi_cung_da_duyet_lan_3.skp' }, ...RUN.slice(1)], { running: true });
  check('khung hẹp: không tràn, vẫn thấy ô nhắn', await inside());
  await shot('dieu_phoi_5_hep');

  check('không có lỗi JavaScript', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : `TẤT CẢ ĐẠT (${passed})`);
  process.exit(failures.length ? 1 : 0);
})();
