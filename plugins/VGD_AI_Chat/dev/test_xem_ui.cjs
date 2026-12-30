// Test xem lại ảnh, tệp (ui/viewer.js), ba ô phần mềm có đèn báo, và hình cắt của bong bóng: không gì trang vẽ bị cắt mẻ.
// Chạy: node dev/test_xem_ui.cjs. Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local. Cần Ruby, để lấy đúng hình cắt từ bubble.rb.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
const failures = [];
const check = (name, ok, detail) => {
  console.log((ok ? 'OK   ' : 'FAIL ') + name + (ok || detail === undefined ? '' : ' ' + JSON.stringify(detail).slice(0, 700)));
  if (!ok) failures.push(name);
};

async function openPage(browser, options) {
  const page = await browser.newPage(options);
  page.problems = [];
  page.on('pageerror', e => page.problems.push(e.message));
  await page.addInitScript(() => {
    window.calls = []; window.told = [];
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); } });
    // Cửa sổ riêng của bong bóng chung (Khung.cs)
    window.chrome = window.chrome || {};
    window.chrome.webview = { listeners: [], postMessage(said) { window.told.push(said); }, addEventListener(_, f) { this.listeners.push(f); } };
    window.fromWindow = data => window.chrome.webview.listeners.forEach(f => f({ data }));
  });
  await page.goto(pathToFileURL(PAGE).href);
  page.receive = e => page.evaluate(x => window.receive(x), e);
  page.last = name => page.evaluate(n => window.calls.filter(c => c[0] === n).pop() || null, name);
  await page.receive({ type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [], old: [], running: false });
  await page.receive({ type: 'setup', state: 'ready' });
  return page;
}

// ---- hình cắt: mọi điểm trang vẽ ra phải nằm trong hình được lộ
async function cuts(browser) {
  const file = path.join(os.tmpdir(), `vgd_hinh_${process.pid}.json`);
  execFileSync('ruby', [path.join(__dirname, 'test_dock.rb')], { env: { ...process.env, VGD_HINH: file } });
  const all = JSON.parse(fs.readFileSync(file, 'utf8'));
  fs.unlinkSync(file);
  // Đủ bốn góc ở ba tỉ lệ, hai tỉ lệ còn lại chỉ góc thường dùng
  const wanted = all.filter(c => [1, 1.5, 2].includes(c.ti_le) || c.goc === 'br');
  const bad = [];
  let looked = 0;
  await Promise.all([...new Set(wanted.map(c => c.ti_le))].map(async scale => {
    const eye = await browser.newPage();
    const [wide, tall] = wanted.find(c => c.ti_le === scale).cua_so;
    const page = await openPage(browser, { viewport: { width: Math.round(wide / scale), height: Math.round(tall / scale) }, deviceScaleFactor: scale });
    const soak = async (cut, name) => {
      const shot = (await page.screenshot({ omitBackground: true })).toString('base64');
      looked += 1;
      const out = await eye.evaluate(async ([data, shapes]) => {
        const img = new Image(); img.src = 'data:image/png;base64,' + data; await img.decode();
        const c = document.createElement('canvas'); c.width = img.width; c.height = img.height;
        const pen = c.getContext('2d'); pen.drawImage(img, 0, 0);
        const all = pen.getImageData(0, 0, c.width, c.height).data;
        const inside = (x, y) => shapes.some(([l, t, r, b, round]) => {
          if (x < l || x >= r || y < t || y >= b) return false;
          const dx = Math.max(l + round - x - 0.5, x + 0.5 - (r - round), 0), dy = Math.max(t + round - y - 0.5, y + 0.5 - (b - round), 0);
          return dx * dx + dy * dy <= round * round;
        });
        let lost = 0, worst = 0, at = null, seen = 0;
        for (let y = 0; y < c.height; y++) for (let x = 0; x < c.width; x++) {
          const alpha = all[(y * c.width + x) * 4 + 3];
          if (alpha > 200) seen++;
          // Bóng đổ nhạt cỡ này thì mắt không thấy chỗ cắt
          if (alpha > 12 && !inside(x, y)) { lost++; if (alpha > worst) { worst = alpha; at = [x, y]; } }
        }
        return { lost, worst, at, seen };
      }, [shot, cut.hinh]);
      if (out.lost || out.seen < 500) bad.push([scale, cut.goc, cut.luc, name, out]);
    };
    for (const cut of wanted.filter(c => c.ti_le === scale)) {
      await page.evaluate(() => { document.documentElement.classList.remove('clear'); document.body.classList.remove('dragging'); askQuit(false); showNote(''); $('bubble').className = ''; });
      await page.receive({ type: 'tray', able: true, side: 'bubble', folded: cut.luc !== 'bung', corner: cut.goc, bubble: true, soft: true });
      await page.mouse.move(wide / scale / 2, tall / scale / 2);
      if (cut.luc === 'thu') {
        await page.waitForTimeout(450);
        await soak(cut, 'thường');
        const at = await page.evaluate(() => { const b = $('bubble').getBoundingClientRect(); return [b.x + b.width / 2, b.y + b.height / 2]; });
        await page.mouse.move(...at); await page.waitForTimeout(450);
        if (!(await page.evaluate(() => getComputedStyle($('quit')).opacity === '1'))) bad.push([scale, cut.goc, 'dấu x không hiện']);
        await soak(cut, 'rê chuột');
        await page.hover('#quit'); await page.waitForTimeout(250); await soak(cut, 'rê vào dấu x');
        await page.mouse.move(...at);
        await page.evaluate(() => document.body.classList.add('dragging')); await page.waitForTimeout(250); await soak(cut, 'đang kéo');
        await page.evaluate(() => { document.body.classList.remove('dragging'); $('bubble').className = 'done'; }); await page.waitForTimeout(250); await soak(cut, 'chấm báo xong');
        await page.evaluate(() => { $('bubble').className = 'work'; }); await soak(cut, 'đang làm');
        await page.evaluate(() => { $('bubble').className = 'ask'; }); await page.waitForTimeout(500); await soak(cut, 'vòng sáng');
      } else {
        if (cut.luc === 'loi_nhan') await page.evaluate(() => showNote('AutoCAD chờ cho phép'));
        if (cut.luc === 'hoi_tat') await page.evaluate(() => { askQuit(true); $('quit-card').style.height = '150px'; });
        await page.waitForTimeout(650);
        await soak(cut, 'thường');
      }
    }
    if (page.problems.length) bad.push(page.problems);
    await page.close(); await eye.close();
  }));
  check(`bong bóng không bị cắt mẻ chỗ nào: ${looked} ảnh, 5 tỉ lệ màn hình, 4 góc, mọi trạng thái`, looked > 100 && !bad.length, bad.slice(0, 6));
}

// Ảnh thử có một góc đỏ, để biết đang nhìn vào đâu
const picture = (page, wide, tall) => page.evaluate(([w, h]) => {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const pen = c.getContext('2d');
  pen.fillStyle = 'rgb(200,220,235)'; pen.fillRect(0, 0, w, h); pen.fillStyle = 'rgb(200,30,30)'; pen.fillRect(0, 0, w / 4, h / 4);
  return c.toDataURL('image/png');
}, [wide, tall]);

async function viewer(browser) {
  const page = await openPage(browser, { viewport: { width: 428, height: 714 } });
  const shot = async name => { if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.waitForTimeout(300); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') }); } };
  const big = await picture(page, 1600, 900), small = await picture(page, 120, 90);
  await page.evaluate(list => { images = list; showImages(); }, [big, small]);
  await page.waitForFunction(() => [...document.querySelectorAll('#images img')].every(i => i.naturalWidth));
  await shot('xem_1_o_nhan');
  await page.click('#images .thumb >> nth=0');
  await page.waitForFunction(() => picture);
  const scale = () => page.evaluate(() => picture && picture.scale), name = () => page.textContent('#viewer-name');
  const fit = await scale();
  check('ảnh dán chưa gửi: bấm thì hiện vừa khung, khung chat rộng ra', Math.abs(fit - 428 / 1600) < 0.01 && (await page.last('widen'))[1] === true && (await page.textContent('#viewer-count')) === '1/2', fit);
  check('ảnh chưa gửi thì không có nút mở bằng phần mềm của máy', !(await page.isVisible('#viewer-open')));
  await page.setViewportSize({ width: 900, height: 700 }); await page.waitForTimeout(80);
  check('khung rộng ra thì ảnh lớn theo', Math.abs(await scale() - 900 / 1600) < 0.01, await scale());
  // Chỗ dưới con trỏ phải đứng yên khi lăn chuột
  const under = at => page.evaluate(([x, y]) => { const b = document.querySelector('.look-image').getBoundingClientRect(); return [(x - b.x) / b.width, (y - b.y) / b.height]; }, at);
  const point = [300, 300], before = await under(point);
  await page.mouse.move(...point); for (let i = 0; i < 5; i++) await page.mouse.wheel(0, -100);
  await page.waitForTimeout(50);
  const after = await under(point);
  check('lăn chuột thì phóng to, chỗ dưới con trỏ đứng yên', (await scale()) > 1.2 && Math.abs(after[0] - before[0]) < 0.01 && Math.abs(after[1] - before[1]) < 0.02, [before, after, await scale()]);
  await page.mouse.down(); await page.mouse.move(400, 340, { steps: 4 }); await page.mouse.up();
  const moved = await under([400, 340]);
  check('kéo thì ảnh chạy theo chuột', Math.abs(moved[0] - after[0]) < 0.01 && Math.abs(moved[1] - after[1]) < 0.02, [after, moved]);
  await page.mouse.down(); await page.mouse.move(3000, 3000, { steps: 3 }); await page.mouse.up();
  const edge = await page.evaluate(() => { const b = document.querySelector('.look-image').getBoundingClientRect(), s = $('viewer-stage').getBoundingClientRect(); return [Math.round(b.left - s.left), Math.round(b.top - s.top)]; });
  check('không kéo mất ảnh ra ngoài khung', edge.join() === '0,0', edge);
  await shot('xem_2_phong_to');
  await page.click('#viewer-size');
  check('bấm số phần trăm thì về vừa khung', Math.abs(await scale() - 900 / 1600) < 0.01);
  await page.keyboard.press('ArrowRight'); await page.waitForFunction(() => picture && picture.wide === 120);
  check('mũi tên qua ảnh sau, ảnh nhỏ không bị phóng bể', (await name()) === 'Ảnh 2' && (await scale()) === 1 && await page.isDisabled('#viewer-next'));
  await page.keyboard.press('Escape');
  check('Esc thì đóng, khung về cỡ cũ, con trỏ về chỗ vừa bấm', !(await page.isVisible('#viewer')) && (await page.last('widen'))[1] === false && await page.evaluate(() => document.activeElement.className === 'thumb'));

  // Màn hình thấp, vừa dán ảnh thì bot đề xuất kinh nghiệm: hàng dưới cùng không bị đẩy ra ngoài
  await page.setViewportSize({ width: 428, height: 516 });
  await page.receive({ type: 'tray', able: true, side: 'bubble', folded: false, corner: 'br', bubble: true, soft: true });
  await page.receive({ type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [{ role: 'user', text: 'a' }, { role: 'assistant', text: 'b' }], old: [], running: false });
  await page.receive({ type: 'programs', folder: 'D:/', list: ['su', 'max', 'cad'].map(id => ({ id, name: id, state: 'dong', file: null, path: '', count: 0, unsaved: [] })) });
  await page.receive({ type: 'notes', list: [], size: 0, all: true, offering: true, error: null, offers: [{ id: 'o', topic: 'Tủ bếp', text: 'Tủ âm tường phải trừ mỗi bên 20 mm để lắp, và kiểm lại chiều cao trần thật trong model trước khi dựng, vì bản vẽ hay ghi cao độ chưa trừ lớp hoàn thiện. Dựng xong thì đo lại khoảng hở hai bên rồi mới báo xong.' }] });
  const low = await page.evaluate(() => [$('offer').offsetHeight > 0, $('limits').getBoundingClientRect().bottom <= $('main').getBoundingClientRect().bottom, $('log').clientHeight, $('offer').title.length > 100]);
  await shot('xem_2b_khung_thap');
  check('khung thấp có lời báo dài và ảnh dán: hàng cấp quyền, model vẫn thấy đủ', low[0] && low[1] && low[3], low);
  await page.receive({ type: 'notes', list: [], offers: [], size: 0, all: true, offering: true, error: null });
  await page.receive({ type: 'tray', able: true, side: 'free', folded: false, corner: 'br', bubble: false, soft: false });

  // Gửi đi: kèm hình nhỏ, rồi xem lại trong đoạn chat
  await page.fill('#text', 'sửa giống hình'); await page.keyboard.press('Enter');
  const sent = await page.last('send');
  check('gửi kèm hình nhỏ để hiện trong đoạn chat', sent[6].length === 2 && sent[6].every(s => /^data:image\/jpeg;base64,/.test(s) && s.length < 60000), sent[6].map(s => s.slice(0, 40)));
  const things = [{ id: 'a'.repeat(16), ten: 'Ảnh 1.png', loai: 'anh', nho: sent[6][0] }, { id: 'b'.repeat(16), ten: 'bao_gia.xlsx', loai: 'xlsx' }, { id: 'c'.repeat(16), ten: 'ban_ve.pdf', loai: 'pdf' }, { id: 'd'.repeat(16), ten: 'mat_bang.dwg', loai: 'su' }];
  await page.receive({ type: 'message', role: 'user', text: 'sửa giống hình\n[1 ảnh, bao_gia.xlsx, ban_ve.pdf, mat_bang.dwg]', gui: things });
  const user = () => page.evaluate(() => { const m = [...document.querySelectorAll('#messages .user')].pop(); return [m.querySelectorAll('.thumb').length, m.querySelectorAll('.chip').length, m.lastChild.textContent]; });
  check('tin đã gửi hiện hình nhỏ và tên tệp, khỏi lặp dòng kể tên', JSON.stringify(await user()) === JSON.stringify([1, 3, 'sửa giống hình']), await user());
  await page.receive({ type: 'message', role: 'user', text: 'tin của bản cũ\n[2 ảnh]' });
  check('tin của bản trước vẫn hiện như cũ', (await page.evaluate(() => [...document.querySelectorAll('#messages .user')].pop().textContent)) === 'tin của bản cũ\n[2 ảnh]');
  await page.setViewportSize({ width: 428, height: 714 }); await shot('xem_3_doan_chat');
  await page.setViewportSize({ width: 900, height: 700 });
  await page.click('.sent .thumb');
  check('bấm ảnh đã gửi thì xin đúng ảnh đó', (await page.last('look'))[1] === things[0].id);
  await page.receive({ type: 'look', id: things[0].id, ten: 'Ảnh 1.png', loai: 'anh', mo: true, phan: [] });
  const raw = big.split(',')[1];
  await page.receive({ type: 'look_data', id: things[0].id, data: raw.slice(0, 1000), last: false });
  await page.receive({ type: 'look_data', id: things[0].id, data: raw.slice(1000), last: true });
  await page.waitForFunction(() => picture && picture.wide === 1600);
  await page.click('#viewer-open');
  check('mở được bằng phần mềm của máy', (await page.last('look_open'))[1] === things[0].id);
  await page.keyboard.press('ArrowRight');
  await page.receive({ type: 'look', id: things[1].id, ten: 'bao_gia.xlsx', loai: 'xlsx', mo: true, phan: [{ ten: 'Tủ bếp', chu: 'Hông <b>trái</b> | 810' }, { ten: 'Tủ áo', chu: 'Cánh | 2200' }] });
  check('Excel thì hiện chữ theo từng sheet, không thành thẻ HTML', (await page.textContent('.look-text')) === 'Tủ bếpHông <b>trái</b> | 810Tủ áoCánh | 2200' && !(await page.isVisible('#viewer-zoom')), await page.textContent('#viewer-stage'));
  await shot('xem_4_excel');
  await page.keyboard.press('ArrowRight');
  await page.receive({ type: 'look', id: things[2].id, ten: 'ban_ve.pdf', loai: 'pdf', mo: true, phan: [] });
  await page.receive({ type: 'look_data', id: things[2].id, data: fs.readFileSync(path.join(__dirname, 'mau_tep/ban_ve.pdf')).toString('base64'), last: true });
  await page.waitForFunction(() => picture && $('viewer-page').textContent === 'Trang 1/2', undefined, { timeout: 15000 });
  await shot('xem_5_pdf');
  await page.click('#viewer-down'); await page.waitForFunction(() => picture && $('viewer-page').textContent === 'Trang 2/2');
  check('PDF thì lật được từng trang', await page.isDisabled('#viewer-down') && !(await page.isDisabled('#viewer-up')));
  await page.keyboard.press('ArrowRight');
  await page.receive({ type: 'look', id: things[3].id, ten: 'mat_bang.dwg', loai: 'su', mo: true, phan: [] });
  check('loại không hiện được thì nói rõ và chỉ nút mở', (await page.textContent('#viewer-stage')).includes('Bấm Mở bằng phần mềm') && await page.isVisible('#viewer-open') && !(await page.isVisible('#viewer-pages')));
  await page.keyboard.press('ArrowLeft'); await page.waitForFunction(() => picture);
  const asked = await page.evaluate(() => window.calls.filter(c => c[0] === 'look').length);
  check('món vừa xem thì khỏi tải lại', asked === 4, asked);
  await page.click('#viewer-close');
  await page.click('.sent .thumb'); await page.evaluate(() => looked.clear());
  await page.evaluate(() => closeViewer());
  await page.click('.sent .thumb');
  await page.receive({ type: 'look', id: things[0].id, gone: true });
  check('tệp đã dọn thì nói không còn', (await page.textContent('#viewer-stage')) === 'Không còn tệp này trên máy.');
  for (let i = 0; i < 12; i++) await page.keyboard.press('Tab');
  check('phím Tab không lọt ra sau khung xem', await page.evaluate(() => $('viewer').contains(document.activeElement)));
  await page.keyboard.press('Escape');
  await page.evaluate(() => { files = [{ id: '1', ten: 'bao_gia.xlsx', loai: 'xlsx', tep: 'tep_1.xlsx', note: 'Excel, 2 sheet' }, { id: '2', ten: 'loi.zip', error: 'Giải nén rồi thêm từng tệp.' }]; showFiles(); });
  await page.click('.file .look');
  check('tệp chưa gửi: bấm tên thì xem, tệp lỗi thì không có gì để xem', (await page.last('look'))[1] === 'tep_1.xlsx' && (await page.locator('.file .look').count()) === 1);
  await page.keyboard.press('Escape');
  await page.click('.file .icon >> nth=0');
  check('dấu X thì bỏ tệp', (await page.locator('.file').count()) === 1);
  check('không lỗi JavaScript khi xem', !page.problems.length, page.problems);
  await page.close();
}

async function tiles(browser) {
  const page = await openPage(browser, { viewport: { width: 428, height: 714 }, deviceScaleFactor: 2 });
  check('mở trang thì hỏi máy có phần mềm nào', await page.evaluate(() => window.told.includes('phan_mem')));
  const show = (...rows) => page.receive({ type: 'programs', folder: 'D:/', list: rows.map(([id, name, state, file, unsaved = [], count = file ? 1 : 0]) => ({ id, name, state, file, path: file ? 'D:/' + file : '', count, unsaved })) });
  const machine = (...rows) => page.evaluate(list => window.fromWindow({ loai: 'phan_mem', list }), rows.map(([id, ban, chay = false, cho = false]) => ({ id, chay, cho, icon: null, dung: ban.length ? 0 : -1, ban: ban.map((ten, i) => ({ ten, chay: chay && !i })) })));
  const row = () => page.evaluate(() => [...document.querySelectorAll('#programs > button')].map(b => [b.querySelector('.led').className, b.querySelector('span').textContent, b.disabled].join('|')));
  await show(['su', 'SketchUp', 'dung', 'Bep.skp', ['Bep.skp']], ['max', '3ds Max', 'mo', 'Phong.max'], ['cad', 'AutoCAD', 'dong', null]);
  await machine(['su', ['SketchUp 2027', 'SketchUp 2024'], true], ['max', ['3ds Max 2025'], true], ['cad', ['AutoCAD 2024', 'AutoCAD 2022']]);
  check('đèn vàng là chưa lưu, xanh là đang mở, đỏ là chưa mở', JSON.stringify(await row()) === JSON.stringify(['led unsaved|Bep.skp|false', 'led on|Phong.max|false', 'led |chưa mở|false'].map(s => s.replace('led |', 'led|'))), await row());
  const title = id => page.getAttribute(`[data-program=${id}]`, 'title');
  check('rê chuột thì có chữ, không chỉ có màu', (await title('su')).includes('Chưa lưu: Bep.skp') && (await title('cad')) === 'AutoCAD: chưa mở. Bấm để mở AutoCAD 2024, chuột phải để chọn bản khác', [await title('su'), await title('cad')]);
  await page.click('[data-program=cad]');
  check('bấm ô thì nhờ mở, hoặc đưa ra trước', (await page.evaluate(() => window.told.pop())) === 'mo cad -1');
  await page.click('[data-program=cad]', { button: 'right' });
  const menu = await page.evaluate(() => { const m = $('menu').getBoundingClientRect(), b = document.querySelector('[data-program=cad]').getBoundingClientRect(); return [$('menu').innerText.replace(/\n/g, '/'), m.top >= b.bottom, m.right <= innerWidth && m.bottom <= innerHeight]; });
  check('chuột phải thì chọn được bản khác, bảng xổ xuống dưới ô', menu[0] === 'AutoCAD 2024/Bản dùng gần nhất/AutoCAD 2022' && menu[1] && menu[2], menu);
  await machine(['su', []], ['max', []], ['cad', ['AutoCAD 2024', 'AutoCAD 2022'], false, true]);
  check('đang chọn bản thì bảng không tự mất', await page.isVisible('#menu'));
  await page.click('#menu button >> nth=1');
  check('chọn bản nào mở đúng bản đó', (await page.evaluate(() => window.told.pop())) === 'mo cad 1' && !(await page.isVisible('#menu')));
  await show(['su', 'SketchUp', 'dong', null], ['max', '3ds Max', 'lam', 'Phong.max'], ['cad', 'AutoCAD', 'dong', null]);
  check('chưa cài thì mờ và không bấm được; đang khởi động, bot đang làm thì đèn nhấp nháy', JSON.stringify(await row()) === JSON.stringify(['led none|chưa cài|true', 'led on busy|Phong.max|false', 'led on busy|đang khởi động|false']), await row());
  await machine(['su', ['SketchUp 2027'], true], ['max', ['3ds Max 2025'], true], ['cad', ['AutoCAD 2024']]);
  check('mở rồi mà chưa nối thì nói rõ', (await row())[0] === 'led on|đang mở, chưa nối|false', await row());
  await page.evaluate(() => window.fromWindow({ loai: 'loi', chu: 'Không mở được AutoCAD 2024: hỏng' }));
  check('mở không được thì báo lý do', (await page.textContent('#messages')).includes('Không mở được AutoCAD 2024: hỏng'));
  await page.receive({ type: 'tray', able: true, side: 'bubble', folded: true, corner: 'br', bubble: true, soft: true });
  await page.evaluate(() => window.fromWindow({ loai: 'mo_doan', doan: 'd2' }));
  check('bấm thông báo của Windows thì mở đúng đoạn chat', await page.evaluate(() => JSON.stringify(window.calls.filter(c => c[0] === 'room').pop()) === JSON.stringify(['room', 'd2'])));
  await page.evaluate(() => window.fromWindow('bung'));
  check('bấm biểu tượng ngoài màn hình lúc đang thu thì bung ra', JSON.stringify(await page.last('fold')) === '["fold",false,2]');
  check('không lỗi JavaScript ở ba ô', !page.problems.length, page.problems);
  await page.close();
}

// App Craft: có trên máy mới có nút, tắt sẵn, bật từng app
async function crafts(browser) {
  const page = await openPage(browser, { viewport: { width: 428, height: 714 }, deviceScaleFactor: 2 });
  await page.receive({ type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [], old: [], running: false });
  const programs = () => page.receive({ type: 'programs', folder: 'D:/', list: [['su', 'SketchUp', 'dung', 'Tủ bếp.skp'], ['max', '3ds Max', 'mo', 'Phòng khách.max'], ['cad', 'AutoCAD', 'dong', null]].map(([id, name, state, file]) => ({ id, name, state, file, path: file || '', count: file ? 1 : 0, unsaved: [] })) });
  const send = (folder, grid, pdf, working = null, office = []) => page.receive({ type: 'craft', folder, working, office, list: [['grid', 'GridCraft', grid], ['pdf', 'PdfCraft', pdf]].filter(one => one[2]).map(([id, name, [on, problem]]) => ({ id, name, on, problem, about: { grid: 'bảng tính', pdf: 'PDF' }[id] })) });
  await programs();
  await send('', null, null);
  check('không có app Craft thì vẫn ba ô như cũ', (await page.locator('#programs > button').count()) === 3);
  await page.click('#drawer-open'); await page.click('#craft-item');
  check('mục App Craft nói cách cài khi chưa có app', (await page.textContent('#craft-about')).includes('Cài bằng ArtCraft Launcher') && !(await page.isVisible('#craft-pick')));
  await send('', [false, 'chưa chọn thư mục, bấm Chọn thư mục'], [false, 'chưa chọn thư mục, bấm Chọn thư mục']);
  check('có app thì có thêm một nút, ba ô giữ nguyên', (await page.locator('#programs > button').count()) === 4 && (await page.textContent('#craft-open')) === 'App', await page.textContent('#programs'));
  check('tắt sẵn, mỗi app một công tắc', JSON.stringify(await page.evaluate(() => [...document.querySelectorAll('#craft-list input')].map(i => i.checked))) === '[false,false]');
  await page.waitForTimeout(400);
  const sizes = await page.evaluate(() => [...document.querySelectorAll('#programs > button')].map(b => { const r = b.getBoundingClientRect(); return [Math.round(r.width), r.right <= innerWidth, b.scrollWidth <= b.clientWidth + 1]; }));
  check('bốn nút nằm gọn một hàng', sizes.every(s => s[1] && s[2]) && sizes[3][0] < sizes[0][0], sizes);
  await page.click('#craft-list label >> nth=0');
  check('gạt công tắc nào thì bật app đó', JSON.stringify(await page.last('craft_on')) === '["craft_on","grid",true]');
  await send('D:/Hồ sơ/Nhà mẫu', [true, null], [false, null]);
  check('bật rồi thì nút ghi số app, mỗi app nói dùng làm gì', (await page.textContent('#craft-open')) === 'App 1' && (await page.textContent('#craft-list')).includes('GridCraftBảng tính') && (await page.textContent('#craft-folder')) === 'Thư mục: D:/Hồ sơ/Nhà mẫu');
  if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.waitForTimeout(300); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'craft.png') }); }
  await page.click('#craft-pick');
  check('đổi được thư mục', (await page.last('craft_folder'))[0] === 'craft_folder');
  await send('D:/Hồ sơ/Nhà mẫu', [true, null], [true, 'thư mục không còn, bấm Chọn thư mục'], 'grid');
  check('app chưa dùng được thì không tính, bot đang làm thì nút sáng', (await page.textContent('#craft-open')) === 'App 1' && (await page.getAttribute('#craft-open', 'class')) === 'work' && (await page.textContent('#craft-list')).includes('Chưa dùng được: thư mục không còn'));
  await programs();
  check('vẽ lại ba ô thì nút App vẫn còn, đứng cuối', (await page.getAttribute('#programs > button:last-child', 'id')) === 'craft-open');
  const ten = [['grid', 'GridCraft', 'bảng tính'], ['pdf', 'PdfCraft', 'PDF'], ['cadcraft', 'CADCraft', 'bản vẽ 2D'], ['deckcraft', 'DeckCraft', 'trình chiếu'], ['filmcraft', 'FilmCraft', 'dựng phim'], ['lightcraft', 'LightCraft', 'chỉnh ảnh chụp'],
    ['photocraft', 'PhotoCraft', 'ghép, sửa ảnh'], ['soundcraft', 'SoundCraft', 'âm thanh'], ['vectorcraft', 'VectorCraft', 'vẽ vector'], ['wordcraft', 'WordCraft', 'văn bản']];
  await page.receive({ type: 'craft', folder: 'D:/Hồ sơ/Nhà mẫu', working: null, list: ten.map(([id, name, about], i) => ({ id, name, about, on: i < 4, problem: null })) });
  const many = await page.evaluate(() => { const box = document.getElementById('craft').getBoundingClientRect(); return { rows: new Set([...document.querySelectorAll('#craft-list label')].map(l => Math.round(l.getBoundingClientRect().top))).size, tall: box.height, wide: [...document.querySelectorAll('#craft-list label')].every(l => l.getBoundingClientRect().right <= box.right), three: document.querySelectorAll('#programs > button').length }; });
  check('đủ mười app thì xếp hai cột, vẫn một nút App', many.rows === 5 && many.wide && many.tall < 480 && many.three === 4 && (await page.textContent('#craft-open')) === 'App 4', many);
  if (process.env.VGD_SHOTS) { await page.waitForTimeout(300); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'craft10.png') }); }
  const office = on => [['excel', 'Excel', 'bảng tính đang mở'], ['word', 'Word', 'văn bản đang mở'], ['ppt', 'PowerPoint', 'trình chiếu đang mở']].map(([id, name, about], i) => ({ id, name, about, on: i < on, problem: null }));
  check('máy không có Office thì không hiện mục Office', !(await page.isVisible('#office')));
  await send('', null, null, null, office(0));
  check('máy chỉ có Office thì vẫn có nút, ba công tắc đều tắt', (await page.textContent('#craft-open')) === 'App' && await page.isVisible('#office') && JSON.stringify(await page.evaluate(() => [...document.querySelectorAll('#office-list input')].map(i => i.checked))) === '[false,false,false]');
  await page.click('#office-list label >> nth=1');
  check('gạt công tắc Word', JSON.stringify(await page.last('craft_on')) === '["craft_on","word",true]');
  await page.receive({ type: 'craft', folder: 'D:/Hồ sơ/Nhà mẫu', working: 'excel', office: office(2), list: ten.map(([id, name, about], i) => ({ id, name, about, on: i < 4, problem: null })) });
  check('Office và Craft đếm chung một nút, bot đang làm thì nút sáng', (await page.textContent('#craft-open')) === 'App 6' && (await page.getAttribute('#craft-open', 'class')) === 'work' && (await page.locator('#programs > button').count()) === 4);
  if (process.env.VGD_SHOTS) { await page.waitForTimeout(300); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'office.png') }); }
  check('máy không có phần mềm thiết kế thì không hiện mục đó', !(await page.isVisible('#design')));
  await page.receive({ type: 'craft', folder: '', working: null, list: [], office: office(1), design: [{ id: 'corel', name: 'CorelDRAW', about: 'bản vẽ, bảng hiệu đang mở', on: false, problem: null }] });
  await page.click('#design-list label');
  check('có CorelDRAW thì có công tắc riêng, tắt sẵn, gạt là bật', JSON.stringify(await page.last('craft_on')) === '["craft_on","corel",true]' && (await page.textContent('#design-list')) === 'CorelDRAWBản vẽ, bảng hiệu đang mở' && (await page.getAttribute('#craft-open', 'title')).startsWith('Phần mềm thiết kế, Office, app Craft: đang bật Excel'), await page.textContent('#design-list'));
  if (process.env.VGD_SHOTS) { await page.waitForTimeout(300); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'thiet_ke.png') }); }
  await page.click('#craft-open');
  check('bấm nút lần nữa thì đóng mục', !(await page.isVisible('#craft')));
  await page.click('#craft-open'); await page.click('#drawer-open'); await page.click('#rules-open');
  check('mở mục khác thì mục này đóng', !(await page.isVisible('#craft')) && await page.isVisible('#rules'));
  await page.receive({ type: 'question', id: 9, title: 'Cho phép sửa bảng tính trong GridCraft?', place: { app: 'GridCraft', file: '' }, files: [], detail: 'write_range', permanent: false, again: true });
  check('câu hỏi không kèm file thì chỉ ghi tên app', (await page.textContent('.question .where')) === 'Trong GridCraft');
  check('không lỗi JavaScript ở mục Craft', !page.problems.length, page.problems);
  await page.close();
}

// ---- chụp vùng: trang nhờ cửa sổ chụp (ChupVung.cs), ảnh về nằm trong ô nhắn
async function snips(browser) {
  const page = await openPage(browser, { viewport: { width: 428, height: 554 } });
  await page.receive({ type: 'tray', able: true, side: 'bubble', folded: false, corner: 'br', bubble: true, soft: true });
  await page.waitForTimeout(400);
  const spot = await page.evaluate(() => { const r = document.getElementById('snip').getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2 - document.getElementById('note').getBoundingClientRect().top - document.getElementById('note').offsetHeight / 2]; });
  // test_cua_so.py bấm đúng chỗ này bằng chuột thật
  check('nút Chụp vùng nằm cạnh nút Ghi chú', Math.abs(spot[0] - 178) < 6 && Math.abs(spot[1]) < 3, spot);
  if (process.env.VGD_SHOTS) await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'chup_vung.png') });
  await page.click('#snip');
  check('bấm Chụp vùng thì nhờ cửa sổ', await page.evaluate(() => window.told.includes('chup')));
  await page.evaluate(() => window.fromWindow({ loai: 'anh_chup', anh: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==' }));
  await page.waitForTimeout(200);
  check('ảnh chụp vào ô nhắn, chữ gõ tiếp được', (await page.locator('#images .thumb').count()) === 1 && await page.evaluate(() => images[0].startsWith('data:image/png;base64,iVBOR') && document.activeElement.id === 'text'));
  check('không lỗi JavaScript khi chụp vùng', !page.problems.length, page.problems);
  await page.close();
}

(async () => {
  const browser = await chromium.launch();
  await Promise.all([cuts(browser), viewer(browser), tiles(browser), crafts(browser), snips(browser)]);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI` : 'TẤT CẢ ĐẠT');
  process.exit(failures.length ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
