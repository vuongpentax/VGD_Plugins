// Test mục Điện thoại (ui/phone.js): các bước ghép, mã QR đọc lại được bằng bộ đọc khác, bật tắt, ngắt phải bấm hai lần, mã bot không nằm lại trên trang.
// Chạy: node dev/test_dien_thoai_ui.cjs. Đặt VGD_PLAYWRIGHT_MODULE, VGD_JSQR_MODULE nếu hai gói đó không cài local.
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');
const jsQR = require(process.env.VGD_JSQR_MODULE || 'jsqr');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
const TOKEN = '123456789:AAGiaTokenChiDeTestKhongDungDuocODau';
const failures = [];
const check = (name, ok, detail) => {
  console.log((ok ? 'OK   ' : 'FAIL ') + name + (ok || detail === undefined ? '' : ' ' + JSON.stringify(detail).slice(0, 900)));
  if (!ok) failures.push(name);
};

(async () => {
  const browser = await chromium.launch(), problems = [];
  const page = await browser.newPage({ viewport: { width: 428, height: 714 } });
  page.on('pageerror', e => problems.push(e.stack));
  await page.addInitScript(() => {
    window.calls = [];
    // Cửa sổ riêng của bong bóng (Khung.cs)
    window.told = []; window.hear = [];
    window.chrome = { webview: { postMessage: said => window.told.push(said), addEventListener: (_, run) => window.hear.push(run) } };
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); } });
  });
  await page.goto(pathToFileURL(PAGE).href);
  const receive = e => page.evaluate(x => window.receive(x), e);
  const last = name => page.evaluate(n => window.calls.filter(c => c[0] === n).pop() || null, name);
  const seen = async () => { const found = []; for (const id of ['phone-new', 'phone-pair', 'phone-who', 'phone-linked']) if (await page.isVisible('#' + id)) found.push(id); return found.join(); };
  const phone = more => receive({ type: 'phone', stage: 'chua', bot: null, net: null, error: null, who: null, ...more });
  const shot = async name => {
    await page.waitForTimeout(300);
    const wide = await page.evaluate(() => [...document.querySelectorAll('#phone *')].filter(el => el.offsetParent && el.getBoundingClientRect().right > innerWidth + 0.5).map(el => el.id || el.tagName));
    check('không gì tràn khung: ' + name, wide.length === 0, wide);
    if (!process.env.VGD_SHOTS) return;
    fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true });
    await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') });
    // Xem được ngay trong nhật ký, khỏi tải tệp
    if (process.env.GITHUB_ACTIONS) console.log('ANH ' + name + ' ' + (await page.screenshot({ type: 'jpeg', quality: 55 })).toString('base64'));
  };

  await receive({ type: 'setup', state: 'ready' });
  await receive({ type: 'state', tab: 't1', app: 'su', file: 'a.skp', folder: 'D:/', log: [], old: [], running: false });
  check('khung riêng trong SketchUp không có mục này', !(await page.evaluate(() => !document.getElementById('phone-item').hidden)));
  check('khung riêng trong SketchUp không có nhật ký', await page.evaluate(() => document.getElementById('diary-open').hidden));
  await receive({ type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [], old: [], running: false });
  // Nhật ký màn hình: chỉ bong bóng chung có, mở mục khác thì mục này đóng
  await page.click('#drawer-open');
  await page.click('#diary-open');
  await receive({ type: 'diary', on: false, total: '0 KB', most: '1 GB', said: null, list: [] });
  check('mở mục Nhật ký thì hỏi danh sách, đang tắt', (await last('diary')) !== null && await page.isVisible('#diary') && !(await page.isChecked('#diary-on')));
  await page.locator('#diary-on').click();
  check('gạt bật nhật ký', JSON.stringify(await last('diary_on')) === JSON.stringify(['diary_on', true]));
  await receive({ type: 'diary', on: true, total: '30 MB', most: '1 GB', said: null, list: [
    { ma: 'a1', luc: '31/12/2026 02:10', ten: 'Tủ <b>bếp</b>', buoc: 2, app: ['SketchUp', '3ds Max'], co: '3 MB', phim: true, dang: false, loi: null, dong: ['02:10:05 · SketchUp · Dựng hình: Tủ dưới · tu_bep.skp', '02:10:09 · 3ds Max · Chạy lệnh: gán vật liệu · bep.max'] },
    { ma: 'a2', luc: '31/12/2026 02:00', ten: 'Cuốn hai', buoc: 1, app: ['AutoCAD'], co: '1 MB', phim: false, dang: false, loi: 'Máy này thiếu bộ làm video của Windows (Media Foundation)', dong: ['x'] },
    { ma: 'a3', luc: '31/12/2026 01:00', ten: 'Cuốn ba', buoc: 1, app: ['AutoCAD'], co: '1 MB', phim: false, dang: true, loi: null, dong: ['x'] }] });
  const books = await page.evaluate(() => [...document.querySelectorAll('#diary-list .rule')].map(r => [r.querySelector('b').textContent, [...r.querySelectorAll('button')].map(b => b.textContent).join()]));
  check('mỗi cuốn một dòng, nút đúng tình trạng', JSON.stringify(books) === JSON.stringify([['Tủ <b>bếp</b>', 'Xem video'], ['Cuốn hai', 'Xem ảnh'], ['Cuốn ba', '']]), books);
  await page.click('#diary-list summary');
  check('mở ra thấy từng bước', (await page.innerText('#diary-list details[open] li:first-child')).includes('Dựng hình: Tủ dưới'));
  if (process.env.VGD_SHOTS) await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'nhat_ky.png') });
  if (process.env.GITHUB_ACTIONS) console.log('ANH nhat_ky ' + (await page.screenshot({ type: 'jpeg', quality: 55 })).toString('base64'));
  const wide = await page.evaluate(() => [...document.querySelectorAll('#diary *')].filter(el => el.offsetParent && el.getBoundingClientRect().right > innerWidth + 0.5).map(el => el.id || el.tagName));
  check('nhật ký không tràn khung', wide.length === 0, wide);
  await page.click('#diary-list button');
  check('bấm Xem video thì gửi đúng mã', JSON.stringify(await last('diary_show')) === JSON.stringify(['diary_show', 'a1']));
  await page.click('#diary-close');
  check('đóng được mục Nhật ký', !(await page.isVisible('#diary')));
  await phone();
  check('chưa nối thì trên đầu khung không có nút điện thoại', !(await page.isVisible('#phone-top')));
  await page.click('#drawer-open');
  // Nút gạt Mở cùng Windows: theo đúng tình trạng cửa sổ báo, bấm thì nhờ cửa sổ làm
  const windowSays = on => page.evaluate(bat => window.hear.forEach(run => run({ data: { loai: 'cung_windows', bat } })), on);
  const boot = page.locator('.item [data-boot]');
  check('mở ngăn thì hỏi lại tình trạng mở cùng Windows', (await page.evaluate(() => window.told.filter(said => said === 'cung_windows').length)) >= 2 && !(await boot.isChecked()));
  await page.waitForTimeout(300);
  if (process.env.VGD_SHOTS) {
    await page.screenshot({ path: path.join(process.env.VGD_SHOTS, 'mo_cung_windows.png') });
    if (process.env.GITHUB_ACTIONS) console.log('ANH mo_cung_windows ' + (await page.screenshot({ type: 'jpeg', quality: 55 })).toString('base64'));
  }
  await boot.click();
  check('gạt bật', (await page.evaluate(() => window.told[window.told.length - 1])) === 'cung_windows 1');
  await windowSays(false);
  check('Windows không cho thì nút gạt về lại chỗ cũ', !(await boot.isChecked()));
  await windowSays(true);
  check('hai nút gạt cùng một tình trạng', await page.evaluate(() => [...document.querySelectorAll('[data-boot]')].length === 2 && [...document.querySelectorAll('[data-boot]')].every(box => box.checked)));
  await boot.click();
  check('gạt tắt', (await page.evaluate(() => window.told[window.told.length - 1])) === 'cung_windows 0');
  await page.waitForTimeout(300);
  await page.click('#phone-item');
  await page.waitForTimeout(300);
  check('mở mục thì hỏi tình hình, hiện các bước', (await last('phone')) !== null && (await seen()) === 'phone-new', await seen());
  await page.click('[data-phone-open=cha]');
  check('nút mở BotFather chỉ gửi tên nút, không gửi địa chỉ', JSON.stringify(await last('phone_open')) === '["phone_open","cha"]');
  await shot('dien_thoai_1_cac_buoc');
  check('ô dán mã che chữ', (await page.getAttribute('#phone-token', 'type')) === 'password');
  await page.fill('#phone-token', TOKEN);
  await page.click('#phone-go');
  check('bấm Nối thì gửi mã sang', JSON.stringify(await last('phone_link')) === JSON.stringify(['phone_link', TOKEN]));
  await phone({ stage: 'kiem' });
  check('đang hỏi Telegram thì khoá nút', await page.isDisabled('#phone-go'));
  await phone({ error: 'Telegram không nhận mã này.' });
  check('mã sai thì báo, chữ đã dán còn đó để sửa', (await page.textContent('#phone-error')) === 'Telegram không nhận mã này.' && (await page.inputValue('#phone-token')) === TOKEN);

  const link = 'https://t.me/vgd_thu_bot?start=12345678';
  await phone({ stage: 'ghep', bot: 'vgd_thu_bot', code: '12345678', link, left: 600 });
  check('tới bước ghép thì mã bot không còn trên trang', (await seen()) === 'phone-pair' && !(await page.evaluate(t => document.documentElement.outerHTML.includes(t) || document.getElementById('phone-token').value !== '', TOKEN)));
  check('hiện tên bot, 8 số, giờ còn lại', /@vgd_thu_bot/.test(await page.textContent('#phone-pair')) && (await page.textContent('#phone-code')) === '1234 5678' && /(10:00|9:59)/.test(await page.textContent('#phone-left')));
  const read = async text => {
    const got = await page.evaluate(async t => {
      const img = new Image();
      img.src = 'data:image/svg+xml,' + encodeURIComponent(drawQr(t).replace('<svg ', '<svg xmlns="http://www.w3.org/2000/svg" width="296" height="296" '));
      await img.decode();
      const c = document.createElement('canvas'); c.width = c.height = 296;
      const pen = c.getContext('2d'); pen.drawImage(img, 0, 0, 296, 296);
      return [...pen.getImageData(0, 0, 296, 296).data];
    }, text);
    const found = jsQR(Uint8ClampedArray.from(got), 296, 296);
    return found && found.data;
  };
  const wrong = [];
  for (const text of [link, 'https://t.me/abot?start=00000000', 'https://t.me/' + 'ten_dai_nhat_ba_muoi_hai_ky_bot_' + '?start=98765432']) if ((await read(text)) !== text) wrong.push(text);
  check('mã QR đọc lại đúng địa chỉ', wrong.length === 0, wrong);
  await shot('dien_thoai_2_ghep');
  await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; });
  await page.click('#phone-again');
  check('xin mã mới', (await last('phone_code')) !== null);
  await phone({ stage: 'ghep', bot: 'vgd_thu_bot', error: 'Mã hết hạn. Bấm Mã mới để lấy mã khác.' });
  check('hết hạn thì cất mã QR, báo rõ', !(await page.isVisible('#phone-qr')) && await page.isVisible('#phone-error') && await page.isVisible('#phone-again'));

  await phone({ stage: 'xac', bot: 'vgd_thu_bot', who: '<b>Nam</b> (@nam)' });
  check('tên tài khoản là chữ trơn', (await page.textContent('#phone-name')) === '<b>Nam</b> (@nam)');
  await shot('dien_thoai_3_xac_nhan');
  await page.click('#phone-yes');
  check('xác nhận', JSON.stringify(await last('phone_sure')) === '["phone_sure",true]');

  await phone({ stage: 'bat', bot: 'vgd_thu_bot', who: 'Nam (@nam)' });
  check('nối rồi thì đầu khung có nút, công tắc đang bật', await page.isVisible('#phone-top') && await page.isChecked('#phone-on') && (await seen()) === 'phone-linked');
  check('nói rõ lúc nào hỏi qua điện thoại', /1 phút không ai đụng máy thì hỏi qua điện thoại/.test(await page.textContent('#phone-linked')));
  check('chưa thấy Drive thì nói cần chỉ chỗ', /chưa thấy, bấm nút dưới/.test(await page.textContent('#phone-folder')));
  await phone({ stage: 'bat', bot: 'vgd_thu_bot', who: 'Nam (@nam)', thu_muc: 'G:/My Drive/GUI KHACH' });
  check('ghi rõ file nặng chép vào đâu', (await page.textContent('#phone-folder')) === 'G:/My Drive/GUI KHACH');
  await page.click('#phone-pick');
  check('nút chọn thư mục Drive', JSON.stringify(await last('phone_folder')) === '["phone_folder"]');
  await shot('dien_thoai_4_da_noi');
  await page.click('#phone-unpair');
  check('ngắt phải bấm hai lần', (await last('phone_unpair')) === null && (await page.textContent('#phone-unpair')) === 'Bấm lần nữa để ngắt');
  await page.click('#phone-unpair');
  check('bấm lần hai mới ngắt', (await last('phone_unpair')) !== null);
  await phone({ stage: 'bat', bot: 'vgd_thu_bot', who: 'Nam (@nam)', net: 'mat_mang' });
  check('mất mạng thì báo', /Chưa tới được Telegram/.test(await page.textContent('#phone-error')));
  await page.evaluate(() => { document.getElementById('phone-on').click(); });
  check('tắt nghe', JSON.stringify(await last('phone_on')) === '["phone_on",false]');
  await phone({ stage: 'tat', bot: 'vgd_thu_bot', who: 'Nam (@nam)' });
  check('tắt rồi thì đầu khung hết nút', !(await page.isVisible('#phone-top')));
  await page.click('#phone-close');
  await receive({ type: 'message', role: 'user', text: 'Dựng tủ', dt: true });
  check('tin từ điện thoại có ghi chỗ nhắn', /Nhắn từ điện thoại/.test(await page.textContent('#messages')));
  check('trang không có lỗi', problems.length === 0, problems);
  await browser.close();
  console.log(failures.length ? `HỎNG ${failures.length}: ${failures.join('; ')}` : 'TẤT CẢ ĐẠT');
  process.exit(failures.length ? 1 : 0);
})();
