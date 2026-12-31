// Test mục Cập nhật (ui/update.js): nút trong ngăn trái, dòng nhắc trên ô nhắn, lời phát hành chỉ là chữ, lúc đang tải, chờ, cài, và kết quả.
// Chạy: node dev/test_cap_nhat_ui.cjs. Đặt VGD_PLAYWRIGHT_MODULE nếu không cài Playwright local.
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
  const page = await browser.newPage({ viewport: { width: 428, height: 714 } });
  page.on('pageerror', e => problems.push(e.stack));
  await page.addInitScript(() => {
    window.calls = [];
    window.chrome = { webview: { postMessage: () => {}, addEventListener: () => {} } };
    window.sketchup = new Proxy({}, { get: (_, name) => (...args) => { window.calls.push([name, ...args]); } });
  });
  await page.goto(pathToFileURL(PAGE).href);
  const receive = e => page.evaluate(x => window.receive(x), e);
  const count = name => page.evaluate(n => window.calls.filter(c => c[0] === n).length, name);
  const release = { version: '0.6.0-beta.11', notes: ['Thêm nhật ký <img src=x onerror=alert(1)>', 'Sửa lỗi'], trial: true, size: 5510000 };
  const send = more => receive({ type: 'update', stage: 'moi', now: '0.6.0-beta.10', trial: true, error: null, new: null, quiet: false, done: null, waiting: [], open: [], ...more });
  const bar = async () => ((await page.isVisible('#update-bar')) ? page.textContent('#update-bar span') : '');
  const buttons = box => page.evaluate(b => [...document.querySelectorAll(b + ' button')].filter(x => x.offsetParent).map(x => x.textContent), box);
  const shot = async name => {
    await page.waitForTimeout(300);
    const wide = await page.evaluate(() => [...document.querySelectorAll('#update *, #update-bar *')].filter(el => el.offsetParent && el.getBoundingClientRect().right > innerWidth + 0.5).map(el => el.id || el.tagName));
    check('không gì tràn khung: ' + name, wide.length === 0, wide);
    if (!process.env.VGD_SHOTS) return;
    fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true });
    await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') });
    // Xem được ngay trong nhật ký, khỏi tải tệp
    if (process.env.GITHUB_ACTIONS) console.log('ANH ' + name + ' ' + (await page.screenshot({ type: 'jpeg', quality: 55 })).toString('base64'));
  };

  await receive({ type: 'setup', state: 'ready' });
  await receive({ type: 'state', tab: 't1', app: 'chung', file: null, folder: 'D:/', log: [], old: [], running: false });
  check('chỗ không cập nhật được thì không có mục này', !(await page.evaluate(() => !document.getElementById('update-item').hidden)));
  await send({ stage: 'cho' });
  check('trang chạy được thì báo lại một lần', (await count('update_page')) === 1);
  await send();
  check('không báo lại lần nữa', (await count('update_page')) === 1);
  check('không có gì mới thì không nhắc', (await bar()) === '');

  await page.click('#drawer-open');
  await page.waitForTimeout(300);
  await shot('cap_nhat_1_ngan_trai');
  await page.click('#update-item');
  check('bấm Kiểm tra cập nhật thì dò ngay', (await count('update_check')) === 1 && await page.isVisible('#update'));
  check('đang là bản mới nhất', /mới nhất, 0\.6\.0-beta\.10/.test(await page.textContent('#update-now')) && (await buttons('#update')).join() === 'Kiểm tra lại,Đóng', await buttons('#update'));
  await send({ stage: 'do' });
  check('đang dò thì khoá nút', await page.isDisabled('#update-check'));
  await send({ stage: 'cho', error: 'Chưa tới được GitHub.' });
  check('mất mạng thì báo', (await page.textContent('#update-error')) === 'Chưa tới được GitHub.');

  await send({ stage: 'co', new: release });
  check('có bản mới: số bản, cỡ, nút Cập nhật', /0\.6\.0-beta\.11 \(bản thử\), 5,5 MB/.test(await page.textContent('#update-now')) && (await buttons('#update')).join() === 'Cập nhật,Đóng', await page.textContent('#update-now'));
  check('lời phát hành chỉ là chữ', (await page.evaluate(() => document.querySelectorAll('#update-notes img').length)) === 0 && /<img src=x/.test(await page.textContent('#update-notes')));
  check('đang mở mục này thì khỏi nhắc thêm', (await bar()) === '');
  await shot('cap_nhat_2_co_ban_moi');
  await page.click('#update-close');
  check('đóng mục thì dòng nhắc còn đó', (await bar()) === 'Có bản mới 0.6.0-beta.11' && (await buttons('#update-bar')).join() === 'Cập nhật,Xem,Để sau', await buttons('#update-bar'));
  await shot('cap_nhat_3_dong_nhac');
  check('chưa ai bấm thì chưa cập nhật', (await count('update_go')) === 0);
  await page.click('#bar-later');
  check('Để sau', (await count('update_later')) === 1);
  await send({ stage: 'co', new: release, quiet: true });
  check('đã bấm Để sau thì thôi nhắc', (await bar()) === '');
  await send({ stage: 'co', new: release });
  await page.click('#bar-go');
  check('Cập nhật', (await count('update_go')) === 1);

  await send({ stage: 'tai', new: release });
  check('đang tải, bỏ được', /Đang tải bản 0\.6\.0-beta\.11/.test(await bar()) && (await buttons('#update-bar')).join() === 'Thôi');
  await send({ stage: 'hen', new: release });
  check('chờ bot xong, bỏ được', /Bot làm xong việc đang dở/.test(await bar()) && (await buttons('#update-bar')).join() === 'Thôi');
  await page.click('#bar-cancel');
  check('bỏ', (await count('update_cancel')) === 1);
  await send({ stage: 'cai', new: release });
  check('đang cài thì hết nút', /tự mở lại/.test(await bar()) && (await buttons('#update-bar')).length === 0);
  await page.evaluate(() => { document.documentElement.dataset.theme = 'dark'; });
  await send({ now: '0.6.0-beta.11', waiting: ['SketchUp'], done: { ok: true, text: 'Đã cập nhật lên 0.6.0-beta.11. SketchUp đang mở nên phần trong đó còn bản cũ: lưu bài, đóng rồi mở lại là xong.' } });
  check('xong thì báo, còn phần nào chờ', /Đã cập nhật lên/.test(await bar()) && (await buttons('#update-bar')).join() === 'Đóng');
  await shot('cap_nhat_4_xong');
  await page.click('#bar-seen');
  check('đọc rồi', (await count('update_seen')) === 1);
  await send({ stage: 'co', new: release, done: { ok: true, text: 'SketchUp cũng lên bản mới rồi.' } });
  check('chưa bấm Đóng mà có bản mới hơn thì nhắc bản mới', /^Có bản mới/.test(await bar()) && (await buttons('#update-bar')).join() === 'Cập nhật,Xem,Để sau');
  await send({ stage: 'co', new: release, done: { ok: false, text: 'Chưa cập nhật được' } });
  check('báo hỏng thì không bị che', /^Chưa cập nhật được/.test(await bar()));
  await send({ done: { ok: false, text: 'Chưa cập nhật được: bộ cài báo lỗi. Đang dùng lại bản 0.6.0-beta.10.' } });
  check('hỏng thì báo khác màu', await page.evaluate(() => document.getElementById('update-bar').classList.contains('bad')));

  await page.evaluate(() => openUpdate(true));
  await page.click('#update-trial');
  check('tắt nhận bản thử', JSON.stringify(await page.evaluate(() => window.calls.filter(c => c[0] === 'update_trial').pop())) === '["update_trial",false]');
  await page.evaluate(() => document.getElementById('phone-item').onclick());
  check('mở mục khác thì mục này đóng', !(await page.isVisible('#update')) && await page.isVisible('#phone'));
  await page.evaluate(() => document.getElementById('rules-open').onclick());
  await page.evaluate(() => openUpdate(true));
  check('mở mục này thì mục khác đóng', await page.isVisible('#update') && !(await page.isVisible('#rules')));
  await page.evaluate(() => openTeach('rules', 'rules-open', true, () => {}));
  check('mở Quy tắc thì mục này đóng', !(await page.isVisible('#update')));
  check('trang không có lỗi', problems.length === 0, problems);
  await browser.close();
  console.log(failures.length ? `HỎNG ${failures.length}: ${failures.join('; ')}` : 'TẤT CẢ ĐẠT');
  process.exit(failures.length ? 1 : 0);
})();
