// Test phần rút gọn đoạn chat (ui/brief.js): phiếu tóm tắt trong đoạn chat, sửa, nối lại, nút và ô tự rút gọn, lời nhắc chat dài.
// Chạy: node dev/test_rut_gon_ui.cjs (từ plugins/VGD_AI_Chat). Đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local.
// Phần chạy thật: mcp/VGD_AI_Chat_Panel/dev/test_rut_gon.py. Trên GitHub thì in ảnh nhỏ vào nhật ký, dòng "ANH ...".
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const PAGE = path.resolve(__dirname, '../runtime/vgd_ai_chat/ui/index.html');
const TEXT = '## Đang làm\nTủ bếp căn mẫu, đang tới tủ trên.\n## Số đo\n- Tủ dưới: dài 2400 mm, sâu 600 mm (đo ở món Tủ dưới)\n- Hông: 18 mm (người dùng nói)\n## Còn dở\nChờ chốt chiều cao len chân tủ. <img src=x onerror="window.hacked=1">';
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
  const shot = async name => {
    await page.waitForTimeout(300);
    if (process.env.VGD_SHOTS) { fs.mkdirSync(process.env.VGD_SHOTS, { recursive: true }); await page.screenshot({ path: path.join(process.env.VGD_SHOTS, name + '.png') }); }
    if (process.env.GITHUB_ACTIONS === 'true') console.log(`ANH ${name} ${(await page.screenshot({ type: 'jpeg', quality: 60 })).toString('base64')}`);
  };
  const LOG = [{ role: 'user', text: 'Dựng tủ bếp dưới dài 2400' }, { role: 'assistant', text: 'Xong tủ dưới, dài 2400 mm.' }, { role: 'phieu', text: 'phiếu cũ, đã thay bằng phiếu sau', ma: 'cu' }, { role: 'user', text: 'Thêm tủ trên' }, { role: 'assistant', text: 'Xong tủ trên, cao 700 mm. Len chân tủ cao bao nhiêu anh?' },
    { role: 'phieu', text: TEXT, ma: 'moi', dai: 41800, ton: { new: 900, cached: 41000, out: 1300 } }];
  const state = (log = LOG) => receive({ type: 'state', app: 'chung', tab: 't1', file: 'Bong bóng chung', folder: 'C:/duan', running: false, old: [], log });
  const brief = more => receive({ type: 'brief', writing: false, auto: true, can: true, ma: 'moi', text: TEXT, back: true, ...more });
  const usage = context => receive({ type: 'usage', value: { new: 900, cached: 40000, out: 100, work: 5, engine: 'claude', context } });
  const card = page.locator('.msg.phieu').last();

  // ---- khung không có phần này thì như trước: chỉ nhắc mở chat mới
  await state(LOG.slice(0, 2));
  await usage(90000);
  check('nơi không rút gọn được: vẫn nhắc mở chat mới', await page.isVisible('#long') && (await page.textContent('#long span')).includes('Chat mới') && await page.isHidden('#long-brief') && await page.isHidden('#briefing'));

  await state();
  await brief();
  check('đang tự rút gọn: không nhắc chat dài', await page.isHidden('#long'));
  check('phiếu nằm đúng chỗ, gấp lại, phần chat phía trên còn nguyên', (await page.$$eval('#messages > *', all => all.map(el => el.className.replace('msg ', '').trim()))).join().includes('phieu,') && !(await card.getAttribute('open')) && (await page.textContent('#messages')).includes('Dựng tủ bếp dưới dài 2400'));
  check('dòng gấp nói rõ đã rút gọn bao nhiêu', (await card.locator('summary').textContent()).includes('41,8k token'), await card.locator('summary').textContent());
  await shot('rut_gon_1_gap');
  await card.locator('summary').click();
  check('xổ ra thấy phiếu và số token đã tốn', (await card.textContent()).includes('Hông: 18 mm') && (await card.textContent()).includes('đọc lại 41,0k') && await card.locator('[data-do=edit]').isVisible(), await card.textContent());
  check('chữ trong phiếu không thành mã chạy được', await page.evaluate(() => window.hacked === undefined && !document.querySelector('.phieu .body img')));
  await shot('rut_gon_2_mo');
  const first = page.locator('.msg.phieu').first();
  await first.locator('summary').click();
  check('phiếu cũ chỉ xem, không sửa', (await first.locator('button').count()) === 0);
  await first.locator('summary').click();

  // ---- sửa
  await card.locator('[data-do=edit]').click();
  await card.locator('textarea').fill(TEXT + '\nHông 25');
  await brief();
  await state();
  await brief();
  check('vẽ lại đoạn chat không mất chữ đang sửa', (await card.locator('textarea').inputValue()).endsWith('Hông 25') && await card.locator('textarea').isVisible());
  await shot('rut_gon_3_sua');
  await card.locator('[data-do=cancel]').click();
  check('Thôi thì về phiếu cũ, không gửi gì', !(await card.textContent()).includes('Hông 25') && (await last('brief_save')) === null);
  await card.locator('[data-do=edit]').click();
  await card.locator('textarea').fill(TEXT + '\nHông 25');
  await card.locator('[data-do=save]').click();
  check('Lưu thì gửi đúng phiếu', JSON.stringify(await last('brief_save')) === JSON.stringify(['brief_save', 'moi', TEXT + '\nHông 25']));
  await brief({ text: TEXT + '\nHông 25' });
  check('lưu xong hiện bản mới, phiếu vẫn mở', (await card.textContent()).includes('Hông 25') && await card.locator('.body').isVisible());
  await card.locator('[data-do=back]').click();
  check('nối lại đoạn đầy đủ', JSON.stringify(await last('brief_back')) === '["brief_back","moi"]');
  await brief({ back: false });
  check('đã nhắn tiếp thì hết nối lại, còn sửa được', (await card.locator('[data-do=back]').count()) === 0 && (await card.locator('[data-do=edit]').count()) === 1);

  // ---- đang lập phiếu
  await brief({ writing: true });
  check('đang lập phiếu: có dòng báo, vẫn gõ và gửi được', await page.isVisible('#briefing') && await page.isDisabled('#brief-now'));
  await page.fill('#text', 'tiếp đi em');
  await page.press('#text', 'Enter');
  check('nhắn lúc đang lập phiếu vẫn gửi', (await last('send'))[1] === 'tiếp đi em');
  await shot('rut_gon_4_dang');
  await brief();

  // ---- công tắc và nút
  await page.click('#limits summary');
  check('công tắc nằm trong phần hạn mức, đang bật', await page.isVisible('#brief-auto') && await page.isChecked('#brief-auto'));
  await shot('rut_gon_5_cong_tac');
  await page.click('#brief-auto');
  check('tắt tự rút gọn', JSON.stringify(await last('brief_auto')) === '["brief_auto",false]');
  await brief({ auto: false });
  await usage(90000);
  check('tắt rồi thì nhắc, kèm nút Rút gọn', await page.isVisible('#long') && await page.isVisible('#long-brief') && (await page.textContent('#long span')).includes('phiếu tóm tắt'));
  await page.click('#limits summary');
  await page.click('#long-brief');
  check('bấm Rút gọn ở lời nhắc', (await last('brief_write')) !== null);
  await page.click('#long-close');
  check('Để sau thì thôi nhắc', await page.isHidden('#long'));
  await page.setViewportSize({ width: 320, height: 420 });
  check('khung hẹp không tràn ngang', await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
  check('không có lỗi trong trang', errors.length === 0, errors);
  await browser.close();
  console.log(failures.length ? `CÓ ${failures.length} LỖI: ${failures.join('; ')}` : `TẤT CẢ ĐẠT (${passed})`);
  process.exit(failures.length ? 1 : 0);
})();
