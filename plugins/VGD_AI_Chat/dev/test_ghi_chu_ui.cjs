// Test ghi chú đánh số trên ảnh (ui/notes.js): chụp khung nhìn, chấm, dời, bỏ, gửi, và đánh dấu xong trong đoạn chat.
// Chạy: node dev/test_ghi_chu_ui.cjs. Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
const failures = [];
const check = (name, ok, detail) => {
  console.log((ok ? 'OK   ' : 'FAIL ') + name + (ok || detail === undefined ? '' : ' ' + JSON.stringify(detail).slice(0, 900)));
  if (!ok) failures.push(name);
};

(async () => {
  const browser = await chromium.launch(), problems = [];
  const page = await browser.newPage({ viewport: { width: 428, height: 714 }, deviceScaleFactor: 1.5 });
  page.on('pageerror', e => problems.push(e.stack));
  await page.addInitScript(() => {
    window.calls = [];
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); } });
  });
  await page.goto(pathToFileURL(PAGE).href);
  const receive = e => page.evaluate(x => window.receive(x), e);
  const last = name => page.evaluate(n => window.calls.filter(c => c[0] === n).pop() || null, name);
  const count = name => page.evaluate(n => window.calls.filter(c => c[0] === n).length, name);
  const shot = async name => { if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.waitForTimeout(300); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') }); } };
  const state = more => receive({ type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [], old: [], running: false, ...more });
  const programs = (...rows) => receive({ type: 'programs', folder: 'D:/', list: rows.map(([id, name, ...files]) => ({ id, name, state: files.length ? 'mo' : 'dong', file: files[0] || null, path: '', count: files.length, unsaved: [], windows: files.map((one, i) => ({ pid: 100 + i, name: one })) })) });
  // Cảnh giả: một phòng vẽ đơn giản, đủ để nhìn ra chỗ chấm
  const view = await page.evaluate(() => {
    const c = document.createElement('canvas'); c.width = 1200; c.height = 800; const pen = c.getContext('2d');
    const box = (color, x, y, w, h) => { pen.fillStyle = color; pen.fillRect(x, y, w, h); };
    box('rgb(226,230,232)', 0, 0, 1200, 800); box('rgb(196,178,152)', 0, 560, 1200, 240); box('rgb(150,110,74)', 120, 150, 330, 430); box('rgb(120,86,56)', 283, 150, 4, 430);
    box('rgb(238,238,236)', 560, 400, 520, 190); box('rgb(90,96,102)', 550, 385, 540, 18); box('rgb(180,205,222)', 640, 130, 320, 190);
    return c.toDataURL('image/png');
  });
  await receive({ type: 'setup', state: 'ready' });

  await state({ app: 'su' });
  check('khung riêng trong SketchUp: không có nút Ghi chú ở ô nhắn, vì có comment lên model', !(await page.isVisible('#note')));
  await state();
  await programs(['su', 'SketchUp'], ['max', '3ds Max'], ['cad', 'AutoCAD']);
  await page.click('#note');
  check('chưa mở phần mềm nào, chưa có ảnh thì nói cần làm chi', (await page.textContent('#menu')).startsWith('Chưa mở phần mềm nào'));
  await page.keyboard.press('Escape');
  await programs(['su', 'SketchUp', 'Bep.skp'], ['max', '3ds Max'], ['cad', 'AutoCAD', 'Mat bang.dwg', 'Chi tiet.dwg']);
  await page.click('#note');
  check('mở nhiều cửa sổ thì chọn', JSON.stringify(await page.evaluate(() => [...document.querySelectorAll('#menu button')].map(b => b.firstChild.textContent))) === JSON.stringify(['SketchUp: Bep.skp', 'AutoCAD: Mat bang.dwg', 'AutoCAD: Chi tiet.dwg']), await page.textContent('#menu'));
  await shot('ghi_1_chon');
  await page.click('#menu button >> nth=2');
  check('chọn cửa sổ nào chụp đúng cửa sổ đó', JSON.stringify(await last('note_view')) === '["note_view","cad",101]' && (await page.textContent('#viewer-stage')) === 'Đang chụp AutoCAD: Chi tiet.dwg…', await last('note_view'));
  await receive({ type: 'note_view', app: 'cad', pid: 101, error: 'AutoCAD đang bận.' });
  check('chụp không được thì nói lý do', (await page.textContent('#viewer-stage')) === 'AutoCAD đang bận.');
  await page.keyboard.press('Escape');
  await receive({ type: 'note_view', app: 'cad', pid: 101, id: 'v0', ten: 'x', src: view });
  check('đóng rồi ảnh mới tới thì thôi', !(await page.isVisible('#viewer')) && await page.evaluate(() => images.length === 0));

  await programs(['su', 'SketchUp', 'Bep.skp'], ['max', '3ds Max'], ['cad', 'AutoCAD']);
  await page.click('#note');
  check('chỉ mở một cửa sổ thì chụp luôn, khỏi chọn', JSON.stringify(await last('note_view')) === '["note_view","su",100]');
  await page.setViewportSize({ width: 900, height: 700 });
  await receive({ type: 'note_view', app: 'su', pid: 100, id: 'v1', ten: 'Khung nhìn SketchUp, Bep.skp', src: view });
  await page.waitForFunction(() => picture && picture.whole && noting);
  check('hiện ảnh, sẵn sàng chấm', (await page.getAttribute('#viewer-note', 'aria-pressed')) === 'true' && (await page.textContent('#viewer-hint')).startsWith('Bấm vào chỗ cần sửa'));
  // Chấm tại một chỗ của ảnh, tính từ 0 tới 1
  const spot = (x, y) => page.evaluate(([x, y]) => { const b = document.querySelector('.look-image').getBoundingClientRect(); return [b.x + b.width * x, b.y + b.height * y]; }, [x, y]);
  const dots = () => page.evaluate(() => { const b = document.querySelector('.look-image').getBoundingClientRect(); return [...document.querySelectorAll('.mark')].map(m => { const r = m.getBoundingClientRect(); return [m.textContent, Math.round((r.x + r.width / 2 - b.x) / b.width * 100), Math.round((r.y + r.height / 2 - b.y) / b.height * 100)]; }); });
  await page.mouse.click(...await spot(0.2, 0.5));
  const asked = await last('note_spot');
  check('bấm một cái là có số 1 đúng chỗ, con trỏ vào ô chữ, và hỏi món dưới đó', JSON.stringify(await dots()) === '[["1",20,50]]' && await page.evaluate(() => document.activeElement.tagName === 'TEXTAREA') && asked[1] === 'v1' && Math.abs(asked[3] - 0.2) < 0.01 && Math.abs(asked[4] - 0.5) < 0.01, [await dots(), asked]);
  await page.keyboard.type('Đổi cánh tủ qua gỗ sồi, tay nắm âm');
  await receive({ type: 'note_spot', key: asked[2], cho: 'Tủ áo › Cánh phải', tai: 'SketchUp, món Cánh phải' });
  check('gõ xong chữ còn nguyên khi tên món tới', (await page.inputValue('.row-note textarea')) === 'Đổi cánh tủ qua gỗ sồi, tay nắm âm' && (await page.textContent('.row-note .spot')) === 'Tủ áo › Cánh phải' && await page.evaluate(() => document.activeElement.tagName === 'TEXTAREA'));
  await page.mouse.click(...await spot(0.7, 0.62));
  await page.keyboard.type('Quầy cao lên 900');
  await page.keyboard.press('ArrowLeft');
  check('đang gõ thì phím mũi tên là của ô chữ', await page.isVisible('#viewer') && (await dots()).length === 2);
  await page.mouse.click(...await spot(0.66, 0.28));
  check('chấm liên tiếp ra 1, 2, 3', (await dots()).map(d => d[0]).join() === '1,2,3', await dots());
  await shot('ghi_2_cham');
  // Phóng to, kéo: số vẫn dính đúng chỗ; kéo nền thì không thêm số
  await page.mouse.move(...await spot(0.5, 0.5)); for (let i = 0; i < 4; i++) await page.mouse.wheel(0, -100);
  const from = await spot(0.5, 0.45);
  await page.mouse.move(...from); await page.mouse.down(); await page.mouse.move(from[0] - 60, from[1] - 40, { steps: 4 }); await page.mouse.up();
  check('phóng to và kéo ảnh thì số vẫn đúng chỗ, không thêm số', JSON.stringify((await dots()).map(d => d.slice(1))) === '[[20,50],[70,62],[66,28]]', await dots());
  await page.click('#viewer-size');
  const [mx, my] = await spot(0.66, 0.28), to = await spot(0.75, 0.2);
  const before = await count('note_spot');
  await page.mouse.move(mx, my); await page.mouse.down(); await page.mouse.move(...to, { steps: 5 }); await page.mouse.up();
  check('kéo số thì dời, và hỏi lại món ở chỗ mới', JSON.stringify((await dots())[2]) === '["3",75,20]' && (await count('note_spot')) === before + 1 && (await dots()).length === 3, await dots());
  await page.click('.row-note >> nth=0 >> button');
  check('bỏ số 1 thì các số sau dồn lên', (await dots()).map(d => d[0]).join() === '1,2' && (await page.inputValue('.row-note textarea >> nth=0')) === 'Quầy cao lên 900', await dots());
  await page.mouse.dblclick(...await spot(0.3, 0.9));
  check('đang ghi chú thì bấm đúp không phóng ảnh', (await page.evaluate(() => picture.whole)));
  await page.evaluate(() => { pinsOf(images[0]).splice(2); showNotes(); showImages(); });
  await page.keyboard.press('Escape'); if (await page.isVisible('#viewer') && await page.evaluate(() => document.activeElement.tagName !== 'BODY')) await page.keyboard.press('Escape');
  await page.evaluate(() => closeViewer());
  await page.setViewportSize({ width: 428, height: 714 });
  await page.waitForTimeout(350);
  check('ảnh trong ô nhắn ghi rõ mấy ghi chú', (await page.textContent('#images .count')) === '2 ghi chú');
  const draft = await last('draft');
  check('nháp giữ cả ghi chú', draft[6][0].pins.length === 2 && draft[6][0].nhin === 'v1' && draft[6][0].pins[0].chu === 'Quầy cao lên 900', draft && draft[6]);
  await shot('ghi_3_o_nhan');

  // Ảnh thứ hai: ảnh dán, số đếm tiếp
  await page.evaluate(src => { images.push(src.replace('png', 'png') + ''); }, await page.evaluate(() => { const c = document.createElement('canvas'); c.width = 400; c.height = 300; return c.toDataURL('image/png'); }));
  await page.evaluate(() => showImages());
  await page.click('#images .thumb >> nth=1');
  await page.waitForFunction(() => picture);
  check('ảnh chưa có ghi chú thì mở ra chỉ để xem', !(await page.isVisible('#viewer-side')) && await page.isVisible('#viewer-note'));
  await page.mouse.click(...await spot(0.5, 0.5));
  check('chưa bật ghi chú thì bấm không ra số', (await dots()).length === 0);
  await page.click('#viewer-note');
  await page.mouse.click(...await spot(0.5, 0.4));
  check('ảnh sau đánh số tiếp theo ảnh trước, danh sách nằm dưới khi khung hẹp', (await dots())[0][0] === '3' && await page.evaluate(() => $('viewer-side').getBoundingClientRect().top >= $('viewer-space').getBoundingClientRect().bottom - 1), await dots());
  await page.keyboard.type('Giống màu ni');
  await shot('ghi_4_hep');
  await page.click('#viewer-send');
  const sent = await last('send');
  check('bấm Gửi cho bot thì đóng khung xem và gửi luôn', !(await page.isVisible('#viewer')) && sent[2].length === 2 && sent[7].map(n => n.pins.length).join() === '2,1' && sent[8].every(d => d.startsWith('data:image/jpeg')) && sent[6].every(Boolean), sent.map(x => JSON.stringify(x).slice(0, 200)));
  check('gửi xong ô nhắn sạch ghi chú', await page.evaluate(() => marks.size === 0 && images.length === 0));
  const red = await page.evaluate(async ([src, x, y]) => { const i = new Image(); i.src = src; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const pen = c.getContext('2d'); pen.drawImage(i, 0, 0); return [i.width, ...pen.getImageData(Math.round(i.width * x) - 11, Math.round(i.height * y), 1, 1).data]; }, [sent[8][0], sent[7][0].pins[0].x, sent[7][0].pins[0].y]);
  check('ảnh gửi bot có số vẽ sẵn, giữ nguyên cỡ', red[0] === 1200 && red[1] > 170 && red[2] < 90 && red[3] < 90, red);

  // Trong đoạn chat
  const pin = (n, chu, more) => ({ n, x: 0.2 * n, y: 0.5, chu, cho: n === 1 ? 'Quầy › Mặt đá' : '', tai: '', ...more });
  const gui = [{ id: 'a'.repeat(16), ten: 'Ảnh 1.png', loai: 'anh', nho: sent[6][0], ghi: { nguon: 'Khung nhìn SketchUp, Bep.skp', pins: [pin(1, 'Quầy cao lên 900'), pin(2, '')] } }, { id: 'b'.repeat(16), ten: 'Ảnh 2.png', loai: 'anh', nho: sent[6][1], ghi: { nguon: '', pins: [pin(3, 'Giống <b>màu</b> ni')] } }];
  await receive({ type: 'message', role: 'user', text: 'sửa giúp\n1. Quầy cao lên 900\n2. chỗ đã đánh dấu\n3. Giống màu ni\n[2 ảnh]', loi: 'sửa giúp', gc: 'g1', gui });
  const sheet = () => page.evaluate(() => { const box = document.querySelector('.noted'); return [box.querySelector('strong').textContent, ...[...box.querySelectorAll('.row-note')].map(r => `${r.querySelector('.num').textContent}|${r.querySelector('input').checked}|${r.querySelector('.body').innerText.replace(/\n/g, '/')}`)]; });
  check('tin đã gửi kê từng số, không lặp phần kê bằng chữ, không thành thẻ HTML', JSON.stringify(await sheet()) === JSON.stringify(['0/3 ghi chú đã xong', '1|false|Quầy cao lên 900/Quầy › Mặt đá', '2|false|Chỗ đã đánh dấu', '3|false|Giống <b>màu</b> ni']) && (await page.evaluate(() => [...document.querySelectorAll('#messages .user')].pop().children[1].textContent)) === 'sửa giúp', await sheet());
  await receive({ type: 'note_state', gc: 'g1', n: 1, xong: true, dap: 'Đã nâng lên 900.' });
  await receive({ type: 'note_state', gc: 'g1', n: 2, xong: false, dap: 'Chỗ ni muốn sửa chi?' });
  check('bot xong số nào đánh dấu số đó, số chưa rõ thì hỏi', JSON.stringify((await sheet()).slice(0, 3)) === JSON.stringify(['1/3 ghi chú đã xong', '1|true|Quầy cao lên 900/Quầy › Mặt đá/Bot: Đã nâng lên 900.', '2|false|Chỗ đã đánh dấu/Chưa xong: Chỗ ni muốn sửa chi?']), await sheet());
  await shot('ghi_5_doan_chat');
  await page.click('.noted input >> nth=2');
  check('tự đánh dấu được', JSON.stringify(await last('note_check')) === '["note_check","g1",3,true]');
  await page.click('.noted .row-note >> nth=1 >> .body');
  check('bấm một ghi chú thì mở đúng ảnh đó', (await last('look'))[1] === gui[0].id);
  await receive({ type: 'look', id: gui[0].id, ten: 'Ảnh 1.png', loai: 'anh', mo: true, phan: [] });
  await receive({ type: 'look_data', id: gui[0].id, data: view.split(',')[1], last: true });
  await page.waitForFunction(() => picture);
  await page.setViewportSize({ width: 900, height: 700 }); await page.waitForTimeout(100);
  check('ảnh đã gửi: thấy số, số đang xem sáng lên, chỉ đọc', (await dots()).map(d => d[0]).join() === '1,2' && (await page.textContent('.mark.light')) === '2' && !(await page.locator('#viewer-list textarea').count()) && await page.evaluate(() => document.querySelector('.mark').classList.contains('done')));
  await shot('ghi_6_xem_lai');
  await page.click('#viewer-note');
  await page.waitForFunction(() => noting && picture && looking.list[looking.at].src);
  check('ghi chú lên ảnh đã gửi thì chép qua ô nhắn, không đụng tin cũ', await page.evaluate(() => images.length === 1 && pinsOf(images[0]).length === 0) && sentLength(gui) === 3);
  await page.evaluate(() => closeViewer());
  await page.evaluate(() => { images = []; marks.clear(); showImages(); });

  // Mở lại: đoạn chat và nháp có ghi chú
  await state({ log: [{ role: 'user', text: 'a\n1. b\n[1 ảnh]', loi: 'a', gc: 'g2', gui: [gui[0]] }], draft: { text: 'đang soạn', images: [view], files: [], spoken: false, notes: [{ nguon: 'Khung nhìn 3ds Max, Phong.max', app: 'max', nhin: 'v9', pins: [{ x: 0.1, y: 0.1, chu: 'dời đèn', cho: 'Đèn', tai: 'món Đèn' }] }] } });
  check('mở lại khung: tin cũ còn đánh dấu, nháp còn ghi chú', (await sheet())[0] === '0/2 ghi chú đã xong' && (await page.textContent('#images .count')) === '1 ghi chú', await sheet());
  await page.click('#images .thumb'); await page.waitForFunction(() => picture);
  check('mở ảnh nháp có ghi chú thì ghi tiếp được ngay', (await page.inputValue('.row-note textarea')) === 'dời đèn' && (await page.textContent('#viewer-name')) === 'Khung nhìn 3ds Max, Phong.max');
  await page.focus('.mark'); await page.keyboard.press('Delete');
  check('phím Delete bỏ số đang chọn', (await dots()).length === 0);
  await page.evaluate(() => closeViewer());
  await page.click('#images .remove');
  check('bỏ ảnh thì bỏ luôn ghi chú', await page.evaluate(() => marks.size === 0));
  check('không lỗi JavaScript', !problems.length, problems);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : 'TẤT CẢ ĐẠT');
  process.exit(failures.length ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });

const sentLength = gui => gui.reduce((n, one) => n + one.ghi.pins.length, 0);
