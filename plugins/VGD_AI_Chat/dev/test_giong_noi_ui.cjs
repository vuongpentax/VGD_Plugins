// Test nói vào micro (ui/voice.js), bot đọc trả lời (ui/read.js) và nút xoá tất cả đoạn chat cũ. Micro là micro giả của Chromium (kêu bíp).
// Chạy: node dev/test_giong_noi_ui.cjs. Đặt VGD_PLAYWRIGHT_MODULE nếu không cài Playwright local.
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
// Tệp WAV im lặng, 48 kHz như VGD_doc.exe ghi ra
const wav = seconds => {
  const data = 48000 * 2 * seconds, b = Buffer.alloc(44 + data);
  b.write('RIFF', 0); b.writeUInt32LE(36 + data, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(48000, 24); b.writeUInt32LE(96000, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(data, 40);
  return b.toString('base64');
};

(async () => {
  const browser = await chromium.launch({ args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream'] }), problems = [];
  const page = await browser.newPage({ viewport: { width: 428, height: 714 } });
  page.on('pageerror', e => problems.push(e.stack));
  page.on('console', m => { if (m.type() === 'error') problems.push(m.text()); });
  await page.addInitScript(() => {
    window.calls = [];
    window.chrome = { webview: { postMessage: () => {}, addEventListener: () => {} } };
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); } });
  });
  await page.goto(pathToFileURL(PAGE).href);
  const receive = e => page.evaluate(x => { window.receive(x); }, e);
  const calls = name => page.evaluate(n => window.calls.filter(c => c[0] === n).map(c => c.slice(1)), name);
  const text = box => page.evaluate(b => { const e = document.querySelector(b); return e.offsetParent ? e.textContent : ''; }, box);
  const buttons = box => page.evaluate(b => [...document.querySelectorAll(b + ' button')].filter(x => x.offsetParent).map(x => x.textContent), box);
  const until = async (name, test) => { try { await page.waitForFunction(test, null, { timeout: 8000 }); check(name, true); } catch (e) { check(name, false, e.message); } };
  const shot = async name => {
    await page.waitForTimeout(300);
    // Ngăn trái đẩy phần chat ra ngoài khung, nên khi nó mở thì chỉ xét trong ngăn
    const wide = await page.evaluate(() => [...document.querySelectorAll(document.getElementById('old-sure').offsetParent ? '#old-sure *' : '#voice *, #read-bar *, #composer *')].filter(el => el.offsetParent && el.getBoundingClientRect().right > innerWidth + 0.5).map(el => el.id || el.tagName));
    check('không gì tràn khung: ' + name, wide.length === 0, wide);
    if (!process.env.VGD_SHOTS) return;
    fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true });
    await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') });
    // Xem được ngay trong nhật ký, khỏi tải tệp
    if (process.env.GITHUB_ACTIONS) console.log('ANH ' + name + ' ' + (await page.screenshot({ type: 'jpeg', quality: 55 })).toString('base64'));
  };
  const state = { type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [], old: [], running: false };

  await receive({ type: 'setup', state: 'ready' });
  await receive(state);
  check('chưa có phần đọc thì không có nút loa', !(await page.isVisible('#read')));

  // ---- nói vào micro
  const mic = '.mic[data-for="text"]';
  await page.click(mic);
  check('bấm micro thì hỏi Ruby trước', JSON.stringify(await calls('voice')) === '[[false]]', await calls('voice'));
  await receive({ type: 'voice', state: 'xin', mb: 39 });
  check('lần đầu xin tải gói', /39 MB/.test(await text('#voice')) && (await buttons('#voice')).join() === 'Tải rồi mở micro,Thôi', await buttons('#voice'));
  await shot('giong_noi_1_xin_tai');
  await page.click('#voice-go');
  check('đồng ý tải', JSON.stringify((await calls('voice')).pop()) === '[true]');
  await receive({ type: 'voice', state: 'tai', mb: 39 });
  await receive({ type: 'voice', state: 'thu', giay: 120 });
  await until('đang nghe, có vạch tiếng', () => /Đang nghe 0:0[1-9]/.test(document.getElementById('voice').textContent) && parseInt(document.querySelector('#voice-bar i').style.width) > 0);
  check('nút micro báo đang thu', (await page.getAttribute(mic, 'aria-pressed')) === 'true');
  await shot('giong_noi_2_dang_nghe');
  await page.click('#voice-go');
  const [[id, sound]] = await calls('voice_sound');
  const heard = Buffer.from(sound, 'base64');
  check('gửi tiếng thô 16 kHz, có tiếng thật', heard.length > 16000 && heard.length < 16000 * 2 * 20 && heard.some(b => b !== 0), heard.length);
  await receive({ type: 'voice', state: 'xong', id: 'cũ', chu: 'chữ của lần trước', so: [] });
  check('chữ của lần khác thì bỏ', (await page.inputValue('#text')) === '');
  await receive({ type: 'voice', state: 'xong', id, chu: 'Tủ cao 2400 <b>sâu 600', so: ['2400', '600'] });
  check('chữ vào ô, không tự gửi', (await page.inputValue('#text')) === 'Tủ cao 2400 <b>sâu 600' && (await calls('send')).length === 0);
  check('nêu số để soi lại', /Soi lại số trước khi gửi: 2400, 600/.test(await text('#voice')), await text('#voice'));
  await shot('giong_noi_3_soi_so');
  await page.focus('#text');
  await page.keyboard.press('Enter');
  check('gửi thì ghi là tin nói', (await calls('send')).length === 1 && (await calls('send'))[0][2] === true);
  await page.click(mic);
  await receive({ type: 'voice', state: 'thu', giay: 120 });
  await until('thu lại', () => /Đang nghe/.test(document.getElementById('voice').textContent));
  await page.focus('#text');
  await page.keyboard.press('Escape');
  check('Esc thì bỏ, không gửi tiếng', !(await page.isVisible('#voice')) && (await calls('voice_sound')).length === 1);
  await page.click(mic);
  await receive({ type: 'voice', state: 'tai', mb: 39 });
  await page.click('#voice-close');
  await receive({ type: 'voice', state: 'thu', giay: 120 });
  await page.waitForTimeout(300);
  check('đã ẩn dải chờ thì micro không tự mở', !(await page.evaluate(() => recording())));

  // ---- bot đọc trả lời
  const voices = [['Ngọc Trân', 'Giọng nữ miền Trung'], ['Quang Sơn', 'Giọng nam miền Trung']];
  const set = more => receive({ type: 'read_set', able: true, on: false, stage: 'chua', mb: 97, voices, voice: 'Ngọc Trân', error: null, ...more });
  await set();
  // Bong bóng thật có thêm ba nút này: hàng dưới ô nhắn không được xuống dòng
  const row = await page.evaluate(() => { const ids = ['note', 'boss', 'snip'].filter(id => document.getElementById(id).hidden); ids.forEach(id => { document.getElementById(id).hidden = false; }); const high = Math.max(...['note', 'boss'].map(id => document.getElementById(id).offsetHeight)); ids.forEach(id => { document.getElementById(id).hidden = true; }); return high; });
  check('hàng nút dưới ô nhắn vẫn một dòng', row < 36, row);
  check('có nút loa, đang tắt', await page.isVisible('#read') && (await page.getAttribute('#read', 'aria-pressed')) === 'false');
  await page.click('#read');
  check('lần đầu nói rõ phải tải bao nhiêu, chưa tải', /97 MB/.test(await text('#read-bar')) && (await calls('read_on')).length === 0);
  await shot('giong_noi_4_xin_tai_giong');
  await page.click('#read-go');
  check('đồng ý mới tải', JSON.stringify(await calls('read_on')) === '[[true,true]]', await calls('read_on'));
  await set({ stage: 'tai' });
  await set({ stage: 'tai', error: 'Chưa tải được giọng đọc. Mất mạng.' });
  check('tải hỏng thì báo, thử lại được', /Mất mạng/.test(await text('#read-bar')) && (await buttons('#read-bar')).join() === 'Thử lại,Thôi');
  await set({ stage: 'tai' });
  await set({ stage: 'san', on: true });
  check('tải xong thì cho chọn giọng', (await page.evaluate(() => [...document.querySelectorAll('#read-bar option')].map(o => o.textContent).join())) === 'Giọng nữ miền Trung,Giọng nam miền Trung');
  await shot('giong_noi_5_chon_giong');
  await page.selectOption('#read-bar select', 'Quang Sơn');
  check('đổi giọng', JSON.stringify(await calls('read_voice')) === '[["Quang Sơn"]]');
  await page.click('#read-close');
  const said = first => receive({ type: 'read', first, sound: wav(3) });
  await said(true); await said(false);
  await until('hai đoạn phát nối nhau', () => playing.length === 2 && playEnd - speaker.currentTime > 4 && document.getElementById('read').classList.contains('on'));
  await shot('giong_noi_6_dang_doc');
  await page.click(mic);
  check('bấm micro thì bot im ngay', (await page.evaluate(() => playing.length)) === 0 && (await calls('read_stop')).length > 0);
  await receive({ type: 'voice', state: 'thu', giay: 120 });
  await said(true);
  await page.waitForTimeout(400);
  check('đang nói vào micro thì không phát', (await page.evaluate(() => playing.length)) === 0);
  await page.click('#voice-close');
  await said(true);
  await until('đọc lại được', () => playing.length === 1);
  await page.click('#read');
  check('tắt tiếng thì im ngay', (await page.evaluate(() => playing.length)) === 0 && JSON.stringify((await calls('read_on')).pop()) === '[false]');
  await set({ stage: 'san', on: false });
  await said(true);
  await page.waitForTimeout(300);
  check('đang tắt thì không phát', (await page.evaluate(() => playing.length)) === 0);

  // ---- xoá tất cả đoạn chat cũ
  await page.click('#drawer-open');
  check('không có đoạn cũ thì không có nút', !(await page.isVisible('#old-clear')));
  await receive({ ...state, old: [{ title: 'Tủ áo', at: '25/12/2026 07:00' }, { title: 'Kệ bếp', at: '24/12/2026 21:00' }] });
  await page.click('#old-clear');
  check('bấm thì chỉ hỏi số đoạn', JSON.stringify(await calls('clear_old')) === '[[false]]');
  await receive({ type: 'clear_old', count: 12, busy: 1 });
  check('hỏi một lần, có số đoạn, nói giữ cái gì', /Xoá hẳn 12 đoạn/.test(await text('#old-sure')) && /1 đoạn đang làm dở/.test(await text('#old-sure')) && /File thiết kế/.test(await text('#old-sure')));
  await shot('giong_noi_7_xoa_tat_ca');
  await page.click('#old-no');
  check('Thôi thì không xoá', (await calls('clear_old')).length === 1 && await page.isVisible('#old-clear'));
  await page.click('#old-clear');
  await receive({ type: 'clear_old', count: 12, busy: 0 });
  await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; });
  await shot('giong_noi_8_xoa_nen_toi');
  await page.click('#old-go');
  check('đồng ý thì xoá', JSON.stringify((await calls('clear_old')).pop()) === '[true]');
  await receive({ ...state, app: 'su', old: [{ title: 'Tủ áo', at: '25/12/2026 07:00' }] });
  check('khung trong SketchUp không có nút này', !(await page.isVisible('#old-clear')));
  check('trang không có lỗi', problems.length === 0, problems);
  await browser.close();
  console.log(failures.length ? `HỎNG ${failures.length}: ${failures.join('; ')}` : 'TẤT CẢ ĐẠT');
  process.exit(failures.length ? 1 : 0);
})();
