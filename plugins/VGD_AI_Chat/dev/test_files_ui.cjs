// Test thêm tệp trong ô nhắn (ui/files.js): PDF, Office, chữ, ảnh, tệp không nhận, kéo thả, dán, vẽ trang PDF.
// Chỉ dùng những lệnh Playwright có từ bản cũ, để chạy được cả với Chromium 88 (trình duyệt trong SketchUp 2022).
// Chạy: node dev/test_files_ui.cjs. Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
const SAMPLE = name => path.resolve(__dirname, 'mau_tep', name);
const failures = [];
const check = (name, ok, detail) => {
  console.log((ok ? 'OK   ' : 'FAIL ') + name + (ok || detail === undefined ? '' : ' ' + JSON.stringify(detail).slice(0, 600)));
  if (!ok) failures.push(name);
};

(async () => {
  const browser = await chromium.launch();
  console.log('Chromium ' + browser.version());
  const page = await browser.newPage({ viewport: { width: 420, height: 720 } });
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  // Đóng vai SketchUp: nhận từng khúc, báo nhận xong, rồi trả thông tin tệp
  await page.addInitScript(() => {
    window.calls = []; window.got = {}; window.hold = false;
    const answer = {
      file_part(id, slot, data) { const g = window.got[id] = window.got[id] || { tep: [], chu: [] }; g[slot].push(data); if (!window.hold) setTimeout(() => receive({ type: 'file_next', id })); },
      file_done(id, name, kind, total) {
        const g = window.got[id] || { chu: [] };
        g.name = name; g.kind = kind; g.total = total; window.lastFile = id;
        setTimeout(() => receive({ type: 'file_result', id, value: { tep: 'tep_' + name, ten: name, loai: kind, dai: 70000, long: name.includes('dài'), note: 'đã đọc' } }));
      }
    };
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); if (answer[name]) answer[name](...args); } });
  });
  await page.goto(pathToFileURL(PAGE).href);
  const receive = e => page.evaluate(x => window.receive(x), e);
  const last = name => page.evaluate(n => window.calls.filter(c => c[0] === n).pop() || null, name);
  const add = async files => { await page.setInputFiles('#pick-file', files); await page.waitForTimeout(150); };
  const settled = () => page.waitForFunction(() => !filesBusy(), undefined, { timeout: 15000 }).catch(e => { console.log('Lỗi trong trang:', errors); throw e; });
  const chips = () => page.evaluate(() => [...document.querySelectorAll('.file')].map(f => f.textContent.replace('×', '')));
  // Tệp vừa gửi sang: loại, chữ đã lấy, và các byte gốc
  const sent = () => page.evaluate(() => {
    if (!window.lastFile) return { kind: 'chưa nhận được tệp nào', pages: [{ chu: '' }], files };
    const g = window.got[window.lastFile], join = parts => Uint8Array.from(parts.map(atob).join(''), c => c.charCodeAt(0));
    return { kind: g.kind, total: g.total, size: join(g.tep || []).length, pages: g.chu.length ? JSON.parse(new TextDecoder().decode(join(g.chu))) : null };
  });
  const clear = () => page.evaluate(() => { files = []; images = []; showFiles(); showImages(); });
  await receive({ type: 'state', tab: 't1', file: 'a.skp', folder: 'D:/', log: [], old: [], running: false, draft: { text: '', images: [], files: [], spoken: false } });
  await receive({ type: 'setup', state: 'ready' }).catch(() => null);

  await add(SAMPLE('ban_ve.pdf')); await settled();
  const pdf = await sent();
  check('PDF: lấy được chữ tiếng Việt từng trang', pdf.kind === 'pdf' && pdf.total === 2 && pdf.pages[0].chu.includes('Mặt đứng tủ bếp, tỉ lệ 1:20'), pdf);
  check('PDF: bảng ra đúng hàng, cột', pdf.pages[0].chu.includes('Hông trái | 810 | 580'), pdf.pages[0]);
  check('PDF: gửi nguyên tệp gốc', pdf.size === fs.statSync(SAMPLE('ban_ve.pdf')).size);
  check('tệp hiện tên và lời ghi trong ô nhắn', (await chips()).join() === 'ban_ve.pdfđã đọc', await chips());

  // Vẽ trang thành ảnh
  const draw = async (tep, number, area) => {
    await receive({ type: 'draw_page', id: 'p' + number + area.join(''), tep, page: number, width: 1400, area });
    await page.waitForFunction(id => window.calls.some(c => c[0] === 'page_drawn' && c[1] === id), 'p' + number + area.join(''));
    const [, , data, reason] = await last('page_drawn');
    if (!data) return { reason };
    return page.evaluate(async d => {
      const img = new Image(); img.src = 'data:image/jpeg;base64,' + d; await img.decode();
      const c = document.createElement('canvas'); c.width = img.width; c.height = img.height; const pen = c.getContext('2d'); pen.drawImage(img, 0, 0);
      const all = pen.getImageData(0, 0, c.width, c.height).data; let dark = 0;
      for (let i = 0; i < all.length; i += 4) if (all[i] < 100 && all[i + 1] < 100) dark++;
      return { width: img.width, height: img.height, dark, corner: [...pen.getImageData(5, c.height - 5, 1, 1).data] };
    }, data);
  };
  const whole = await draw('tep_ban_ve.pdf', 1, [0, 0, 1, 1]);
  check('vẽ trang PDF thành ảnh, có nét và chữ', whole.width === 1400 && whole.height > 900 && whole.dark > 2000, whole);
  const second = await draw('tep_ban_ve.pdf', 2, [0, 0, 1, 1]);
  check('đúng trang hai, đúng màu', second.corner && second.corner[0] > 240 && second.corner[1] < 20, second);
  const blank = await draw('tep_ban_ve.pdf', 1, [0.7, 0.7, 1, 1]), corner = await draw('tep_ban_ve.pdf', 1, [0, 0, 0.5, 0.5]);
  check('phóng to đúng vùng: góc trống thì trắng, góc có hình thì có nét', blank.dark === 0 && corner.dark > 1000 && corner.width === 1400, { blank, corner });
  check('khung mở lại, không còn giữ tệp thì xin lại', (await draw('tep_9.pdf', 1, [0, 0, 1, 1])).reason === 'missing');
  const raw = fs.readFileSync(SAMPLE('ban_ve.pdf')).toString('base64'), half = Math.floor(raw.length / 2);
  await receive({ type: 'pdf_data', tep: 'tep_9.pdf', data: raw.slice(0, half), first: true });
  await receive({ type: 'pdf_data', tep: 'tep_9.pdf', data: raw.slice(half), first: false });
  check('nhận lại tệp thì vẽ được', (await draw('tep_9.pdf', 1, [0, 0, 1, 0.5])).dark > 1000);
  check('trang không có thì báo, không treo', !!(await draw('tep_9.pdf', 50, [0, 0, 1, 1])).reason);
  await page.click('.file button.icon');
  check('bấm dấu nhân thì bỏ tệp', (await chips()).length === 0);

  // Office và tệp chữ
  for (const [name, kind] of [['bao_gia.xlsx', 'xlsx'], ['thuyet_minh.docx', 'docx'], ['trinh_bay.pptx', 'pptx']]) {
    await add(SAMPLE(name)); await settled();
    const office = await sent();
    check(`${name}: gửi nguyên tệp cho SketchUp đọc`, office.kind === kind && office.size === fs.statSync(SAMPLE(name)).size && !office.pages, office);
  }
  await clear();
  await add(SAMPLE('ban_ve_cu.dxf')); await settled();
  const dxf = await sent();
  check('DXF bản cũ, bảng mã Windows tiếng Việt: đọc đúng chữ', dxf.kind === 'dxf' && dxf.size > 0 && dxf.pages[0].chu.includes('T\\U+1ee7 b\\U+1ebfp dư'), dxf.pages && dxf.pages[0].chu.match(/T.{0,9} b.{0,9}p d.{0,9}/));
  const buffer = (name, data, mimeType = '') => ({ name, mimeType, buffer: Buffer.from(data) });
  await add(buffer('ds.csv', '\ufeffTấm,Dài\nHông,810', 'text/csv')); await settled();
  const csv = await sent();
  check('CSV: chữ gửi thẳng, không cần tệp gốc', csv.kind === 'chu' && csv.size === 0 && csv.pages[0].chu === 'Tấm,Dài\nHông,810', csv);
  await add({ name: 'cu.csv', mimeType: 'text/csv', buffer: Buffer.from([0x54, 0x75, 0xD2, 0x20, 0xE1, 0x6F, 0x2C, 0x64, 0xFD, 0xF0]) }); await settled();
  check('CSV bảng mã Windows tiếng Việt: ghép đúng dấu', (await sent()).pages[0].chu === 'Tủ áo,dưđ', await sent());
  await add({ name: 'utf16.txt', mimeType: 'text/plain', buffer: Buffer.from('\ufeffVán ép', 'utf16le') }); await settled();
  check('chữ UTF-16', (await sent()).pages[0].chu === 'Ván ép', await sent());
  await add(buffer('nha.skp', '\xff\xfe\xff\x0eS\x00k')); await settled();
  check('tệp SketchUp: chuyển cho bot nhập', (await sent()).kind === 'su');
  await add(buffer('dài.txt', 'x')); await settled();
  check('tệp dài thì nhắc tốn token trước khi gửi', await page.evaluate(() => !!$('files-long').offsetParent) && (await page.textContent('#files-long')).includes('70.000 ký tự'), await page.textContent('#files-long'));
  await clear();

  // Không nhận được thì nói rõ
  await add([buffer('cu.xls', 'x'), buffer('phim.mp4', 'x', 'video/mp4'), buffer('trong.txt', ''), buffer('la.bin', '\x00\x01\x02'), buffer('hong.pdf', '%PDF-1.4 hỏng'), buffer('hong.bmp', 'x', 'image/bmp')]); await settled();
  const refused = await page.evaluate(() => files.map(f => [f.ten, f.error]));
  check('tệp không đọc được thì tệp nào cũng có lý do', refused.length === 6 && refused.every(f => f[1]) && refused[0][1].includes('.xlsx') && refused[4][1].includes('hỏng'), refused);
  await page.fill('#text', '');
  const before = await page.evaluate(() => window.calls.filter(c => c[0] === 'send').length);
  await page.press('#text', 'Enter');
  check('chỉ có tệp hỏng thì không gửi', before === await page.evaluate(() => window.calls.filter(c => c[0] === 'send').length));
  await clear();
  await add(Array.from({ length: 12 }, (_, i) => buffer(`t${i}.txt`, 'x'))); await settled();
  check('quá 10 tệp thì nói rõ tệp nào chưa thêm', (await chips()).length === 10 && (await page.textContent('#messages')).includes('t11.txt'));
  await clear();

  // Ảnh lạ đổi thành PNG
  await add(buffer('hinh.svg', '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="20"><rect width="40" height="20" fill="red"/></svg>', 'image/svg+xml'));
  await page.waitForFunction(() => images.length === 1);
  check('SVG, BMP thành ảnh PNG như ảnh thường', (await page.evaluate(() => images[0])).startsWith('data:image/png') && (await chips()).length === 0);
  await clear();

  // Kéo thả, dán, gửi
  await page.evaluate(() => {
    const data = new DataTransfer();
    data.items.add(new File(['ghi chú'], 'keo.txt', { type: 'text/plain' }));
    window.stopped = !document.getElementById('log').dispatchEvent(new DragEvent('dragover', { dataTransfer: data, bubbles: true, cancelable: true }));
    document.getElementById('log').dispatchEvent(new DragEvent('drop', { dataTransfer: data, bubbles: true, cancelable: true }));
  });
  await settled();
  check('kéo thả tệp vào khung, trang không bị thay', await page.evaluate(() => window.stopped) && (await chips()).join().includes('keo.txt'));
  await page.evaluate(() => {
    const data = new DataTransfer();
    data.items.add(new File([new Uint8Array([137, 80, 78, 71])], 'image.png', { type: 'image/png' }));
    document.getElementById('text').dispatchEvent(new ClipboardEvent('paste', { clipboardData: data, bubbles: true, cancelable: true }));
  });
  await page.waitForFunction(() => images.length === 1);
  check('dán ảnh như cũ vẫn chạy', (await chips()).length === 1);
  await page.waitForTimeout(400);
  check('tin nháp nhớ tệp', (await last('draft'))[5][0].tep === 'tep_keo.txt', await last('draft'));
  await page.fill('#text', 'đọc giúp');
  await page.press('#text', 'Enter');
  const message = await last('send');
  check('gửi tin kèm tệp và ảnh, xong ô nhắn trống', message[1] === 'đọc giúp' && message[2].length === 1 && message[5][0].tep === 'tep_keo.txt' && (await chips()).length === 0, message);

  // Đang đọc dở
  await page.evaluate(() => { window.hold = true; });
  await add(buffer('cham.txt', 'x'));
  await page.waitForFunction(() => window.calls.some(c => c[0] === 'file_part'));
  await page.fill('#text', 'gửi sớm'); await page.press('#text', 'Enter');
  check('tệp chưa đọc xong thì chưa gửi, chữ còn nguyên', (await page.inputValue ? await page.inputValue('#text') : await page.evaluate(() => $('text').value)) === 'gửi sớm' && await page.evaluate(() => $('send').disabled));
  await receive({ type: 'state', tab: 't2', file: 'b.skp', folder: 'D:/', log: [], old: [], running: false, draft: { text: '', images: [], files: [], spoken: false } });
  const kept = await last('draft');
  check('đổi tab lúc đang đọc: tab cũ nhớ tệp chưa xong và nói rõ', kept[4] === 't1' && kept[5][0].error.includes('thêm lại') && (await chips()).length === 0, kept);
  check('không có lỗi JavaScript', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : 'TẤT CẢ ĐẠT');
  process.exit(failures.length ? 1 : 0);
})().catch(e => { console.log('FAIL ' + (e.stack || e)); process.exit(1); });
