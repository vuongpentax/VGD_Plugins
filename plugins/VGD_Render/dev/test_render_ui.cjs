// Kiểm tra chế độ Render trong hộp thoại VGD Render (Chromium, không có SketchUp): chỉ tải render.js khi bật,
// nạp GLB mẫu như Ruby gửi (Dialog#send_render_model), instancing, UV, tone mapping, bật / tắt về sơ đồ, lỗi.
// WebGL chạy bằng swiftshader (phần mềm): số đo tốc độ ở đây KHÔNG phải tốc độ trên card đồ họa thật.
// Chạy từ plugins/VGD_Render: node dev/test_render_ui.cjs [thư mục lưu ảnh chụp]
// (đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local; cần ruby để dựng GLB mẫu)
const path = require('path');
const fs = require('fs');
const os = require('os');
const { execFileSync } = require('child_process');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const dialog = 'file://' + path.resolve(__dirname, '../runtime/vgd_render/ui/dialog.html');
const shots = process.argv[2] || null;
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'vgd-render-'));

let pass = 0;
const failed = [];
// Ảnh PNG RGB đặc w x h một màu (không cần thư viện): chữ ký, IHDR, IDAT (zlib), IEND.
function pngBuffer(w, h, rgb) {
  const zlib = require('zlib');
  const crcTable = [];
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    crcTable[n] = c >>> 0;
  }
  const crc = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => {
    const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
    const td = Buffer.concat([Buffer.from(type), data]);
    const c = Buffer.alloc(4); c.writeUInt32BE(crc(td));
    return Buffer.concat([len, td, c]);
  };
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
  const raw = Buffer.alloc((w * 3 + 1) * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) raw.set(rgb, y * (w * 3 + 1) + 1 + x * 3);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

function check(name, ok, detail) {
  ok ? pass++ : failed.push(name);
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${name}`);
  if (!ok && detail) console.log('  chẩn đoán: ' + detail);
}

// Dựng GLB mẫu bằng chính mã Ruby của plugin (model giả lập, dev/render_sample_model.rb).
function sample(name, chairs, strips, live) {
  const file = path.join(tmp, name + '.glb');
  execFileSync('ruby', [path.join(__dirname, 'render_sample_model.rb'), file, String(chairs), String(strips)].concat(live ? ['--live'] : []));
  const read = (f) => ({ b64: fs.readFileSync(f).toString('base64'), meta: JSON.parse(fs.readFileSync(f.replace(/\.glb$/, '.json'))) });
  const out = read(file);
  if (live) {
    out.same = read(file.replace(/\.glb$/, '_same.glb'));
    out.chair = read(file.replace(/\.glb$/, '_chair.glb'));
  }
  return out;
}

// Gửi model như Ruby: begin, nhiều đoạn base64 (dài bội số 4), end.
async function send(page, model, chunk) {
  const before = await page.evaluate(() => (VGD.__render().state ? VGD.__render().state.updates : 0));
  await page.evaluate(({ b64, meta, chunk }) => {
    VGD.onRenderBegin({ stats: meta.stats, camera: meta.camera, update: meta.update });
    for (let i = 0; i < b64.length; i += chunk) VGD.onRenderChunk(b64.slice(i, i + chunk));
    VGD.onRenderEnd({});
  }, { b64: model.b64, meta: model.meta, chunk: chunk });
  const started = Date.now();
  if (model.meta.update) await page.waitForFunction((n) => VGD.__render().state.updates > n, before, { timeout: 120000 });
  else await page.waitForFunction(() => { const s = VGD.__render().state; return s && s.loaded && !s.loading; }, null, { timeout: 120000 });
  return Date.now() - started;
}

const state = (page) => page.evaluate(() => VGD.__render().state);
const calls = (page, name) => page.evaluate((n) => window.__calls.filter((c) => c.name === n).length, name);

// Bố cục kiểu D5 (0.20.0-beta.26): nhiều nút nằm trong Menu, bảng nổi trên khung (Camera, Hiển thị, Điều hướng),
// thư viện (phím M), cột phải (Môi trường, Hiệu ứng, Thuộc tính) hay bảng xuất dưới khung (Ảnh, Video).
// Trước khi bấm / gõ: đóng bảng nổi khác, mở chỗ chứa phần tử như người dùng (bấm nút mở), rồi mới thao tác.
async function reveal(page, sel) {
  const steps = await page.evaluate((s) => {
    const node = document.querySelector(s);
    if (!node) return [];
    const out = [];
    const pop = node.closest('.rd-pop');
    document.querySelectorAll('.rd-pop').forEach((p) => {
      if (!p.hidden && p !== pop) document.body.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }));
    });
    if (pop && pop.hidden) out.push(pop.id === 'rd-menu' ? '#rd-menu-btn' : '#' + pop.id + '-btn');
    const libPane = node.closest('[id^="rd-libpane-"]');
    const lib = document.getElementById('rd-lib');
    if (libPane && (lib.hidden || libPane.hidden)) {
      if (lib.hidden) out.push('#rd-lib-btn');
      out.push('#rd-libcat-' + libPane.id.slice('rd-libpane-'.length));
    }
    const outBox = node.closest('#rd-out');
    if (outBox) { // thẻ cỡ ảnh dùng chung cho Ảnh và Video; thẻ riêng ẩn thì đổi chế độ
      // Từ 0.20.0-beta.55 bảng xuất là tab Xuất ở cột phải: đang đúng chế độ mà xem tab khác thì bấm tab Xuất.
      // Từ 0.20.0-beta.57 có chế độ 360° riêng: thẻ 360° ở đó, các hàng chỉ của ảnh thường (rd-not-pano) ẩn trong chế độ 360°.
      const part = node.closest('.rd-out-cards > *');
      const mode = ['image', 'pano', 'video'].find((m) => document.getElementById('rd-mode-' + m).getAttribute('aria-pressed') === 'true') || null;
      const want = node.closest('#rd-out-card-video') ? 'video' : node.closest('#rd-out-card-pano') ? 'pano' :
        (node.closest('.rd-not-pano') && mode === 'pano') || (part && part.hidden) ? 'image' : null;
      if (!mode || (want && want !== mode)) out.push('#rd-mode-' + (want || 'image'));
      else if (outBox.hidden) out.push('#rd-tab-out');
    }
    if (node.closest('#rd-out-strip') && node.closest('#rd-out-strip').hidden) out.push('#rd-mode-video');
    const pane = node.closest('#rd-pane-env, #rd-pane-post, #rd-pane-props');
    if (pane && pane.hidden) out.push('#rd-tab-' + pane.id.slice('rd-pane-'.length));
    // Từ 0.20.0-beta.57: cột trái có tab Scene / Đối tượng, thẻ Thiết lập theo Scene mở bằng nút, nhóm Hiệu ứng gập được.
    const ltab = node.closest('#rd-pane-views, #rd-pane-objects');
    if (ltab && ltab.hidden) out.push('#rd-ltab-' + ltab.id.slice('rd-pane-'.length));
    const set = node.closest('#rd-scene-set');
    if (set && set.hidden) out.push('#rd-scene-set-btn');
    const fold = node.closest('.rd-fold-body');
    if (fold && fold.hidden) out.push('#rd-fold-' + fold.dataset.fold);
    return out;
  }, sel);
  for (const step of steps) await page.locator(step).click();
}

// page.locator có thao tác (click, fill...) thì tự mở chỗ chứa trước (reveal); kiểm tra hiện / ẩn thì không.
function revealing(page) {
  const raw = page.locator.bind(page);
  const ACT = ['click', 'fill', 'press', 'selectOption', 'setInputFiles'];
  const wrap = (loc, sel) => new Proxy(loc, { get(target, key) {
    const value = target[key];
    if (typeof value !== 'function') return value;
    if (ACT.indexOf(key) >= 0) return async (...args) => { await reveal(page, sel); return value.apply(target, args); };
    if (['first', 'nth', 'last', 'locator', 'filter'].indexOf(key) >= 0) return (...args) => wrap(value.apply(target, args), sel);
    return value.bind(target);
  } });
  page.locator = (sel, opts) => wrap(raw(sel, opts), sel);
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1200, height: 780 }, deviceScaleFactor: shots ? 2 : 1 });
  revealing(page);
  await page.addInitScript(() => {
    window.__calls = [];
    // __fake[tên]: giả Ruby trả lời ngay (xuất ảnh chờ Ruby trả lời từng đoạn).
    window.sketchup = new Proxy({}, { get: (_t, name) => (...args) => {
      window.__calls.push({ name, args });
      if (window.__fake && window.__fake[name]) window.__fake[name](...args);
    } });
  });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  await page.goto(dialog);
  // Cửa sổ mở lần đầu ở chế độ Render, chiếm cả cửa sổ như D5 (sơ đồ lắp ráp là chế độ riêng).
  await page.waitForFunction(() => VGD.__render().state !== null);
  check('mở lần đầu: chế độ Render, tải render_camera.js + render.js, sơ đồ lắp ráp ẩn',
        (await page.locator('#mode-render').getAttribute('aria-pressed')) === 'true' && await page.locator('#render-stage').isVisible() &&
        await page.locator('main.workspace').isHidden() && await page.locator('#timeline').isHidden() &&
        await page.evaluate(() => !!document.querySelector('script[src="render_camera.js"]')));
  check('mở lần đầu: xin Ruby đọc model một lần và hiện chờ', (await calls(page, 'render_model')) === 1 && await page.locator('#render-loading').isVisible());
  // ---- Màn chờ khi đọc model (0.20.0-beta.50): logo VGD, thanh tiến trình, thời gian, nút Hủy; Hủy rồi đọc lại.
  await page.evaluate(() => VGD.onRenderProgress({ stage: 'read', frac: 0.4, full: true, faces: 400, total: 1000, ms: 2000 }));
  const splash = await page.evaluate(() => {
    const bar = document.getElementById('render-loading-bar');
    return { bar: bar && !bar.hidden ? bar.value : -1, text: document.getElementById('render-loading-text').textContent,
             time: (document.getElementById('render-loading-time') || {}).textContent || '' };
  });
  check('đọc model: màn chờ có logo VGD (một logo theo giao diện sáng / tối), thanh tiến trình, phần trăm, thời gian, nút Hủy (' +
        splash.text + ' · ' + splash.time + ')',
        await page.locator('#render-loading').isVisible() && (await page.locator('#render-loading img.render-splash-logo').count()) === 2 &&
        (await page.locator('#render-loading img.render-splash-logo:visible').count()) === 1 &&
        splash.bar > 0.3 && splash.bar < 0.4 && /40%/.test(splash.text) && /giây/.test(splash.time) &&
        await page.locator('#render-loading-cancel').isVisible() && await page.locator('#render-reload').isHidden());
  await page.evaluate(() => VGD.onRenderProgress({ stage: 'read', frac: 0.6, full: true, faces: 600, total: 1000, ms: 3000 }));
  check('tiến trình tăng theo Ruby báo', (await page.evaluate(() => document.getElementById('render-loading-bar').value)) > splash.bar &&
        /60%/.test(await page.locator('#render-loading-text').textContent()));
  await page.locator('#render-loading-cancel').click();
  check('bấm Hủy: báo Ruby dừng đọc', (await calls(page, 'render_cancel')) === 1);
  await page.evaluate(() => VGD.onRenderCancelled({}));
  check('đã hủy lần đọc đầu (chưa có model): hiện "Đã hủy đọc model" và nút Đọc lại, không còn thanh tiến trình và nút Hủy',
        await page.locator('#render-loading').isVisible() && (await page.locator('#render-loading-text').textContent()).includes('Đã hủy đọc model') &&
        await page.locator('#render-reload').isVisible() && await page.locator('#render-loading-cancel').isHidden() &&
        await page.locator('#render-loading-bar').isHidden() && !(await state(page)).loaded);
  await page.locator('#render-reload').click();
  const reread = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_model').pop());
  check('bấm Đọc lại: xin Ruby đọc đủ model, màn chờ đọc lại', (await calls(page, 'render_model')) === 2 && JSON.parse(reread.args[0]).full === true &&
        (await page.locator('#render-loading-text').textContent()).startsWith('Đang đọc model') && await page.locator('#render-reload').isHidden());
  check('khung sơ đồ dùng three.js r187', (await page.evaluate(() => THREE.REVISION)) === '187');
  // Lỗi beta.26: trước khi Ruby trả thiết lập môi trường, các ô số ở tab Môi trường, Hiệu ứng và bảng Camera để trống.
  const envBlank = await page.evaluate(() => Array.from(document.querySelectorAll(
    '#rd-pane-env input[type="text"][data-env], #rd-pane-post input[type="text"][data-env], #rd-pop-camera input[type="text"][data-env]'))
    .filter((i) => i.value.trim() === '' || /NaN|undefined/.test(i.value)).map((i) => i.id));
  check('chưa có thiết lập môi trường từ Ruby: ô số vẫn hiện giá trị mặc định (lỗi beta.26: ô trống)' +
        (envBlank.length ? ' [trống: ' + envBlank.join(', ') + ']' : ''),
        envBlank.length === 0 && (await page.inputValue('#rd-sun-intensity-num')) === '1' && (await page.inputValue('#rd-sun-hour-num')) !== '');
  // Sơ đồ có sẵn một model nhỏ (để chắc chế độ Render không làm hỏng khung sơ đồ).
  await page.evaluate(() => {
    VGD.onTree({ nodes: [{ key: 1, name: 'Đáy', count: 1, ids: [1], order: 1, mixed: false, children: [] }] });
    VGD.onScene({ truncated: false, parts: [{ id: 1, name: 'Đáy', order: 1, positions: [0, 0, 0, 100, 0, 0, 0, 100, 0] }] });
  });
  const base = await state(page);
  check('khung render: tone mapping ACES, màu sRGB', base.toneMapping === 'aces' && base.outputColorSpace === 'srgb');

  const model = sample('mau', 12, 0);
  await send(page, model, 4000); // đoạn nhỏ để thử ghép nhiều đoạn
  const dbg = await state(page);
  check('nạp được model GLB gửi từng đoạn', dbg.loaded);
  check('12 ghế giống nhau gom thành MỘT nhóm vẽ chung 12 bản', JSON.stringify(dbg.instanced) === '[12]');
  check('vật vẽ chung đổ và nhận bóng (lỗi trước 0.20.0-beta.12)', dbg.env.instancedShadow === true);
  check('mọi mesh có UV', dbg.hasUv);
  const drawn = await page.evaluate(() => { VGDRender.colors(); return VGDRender.debug().calls; });
  check('số lần vẽ ít hơn số bản đặt (instancing có tác dụng)', drawn > 0 && drawn < dbg.stats.instances);
  check('dùng góc nhìn SketchUp: vị trí camera = mắt SketchUp đổi sang mét, Y lên',
        dbg.camera.position.map((v) => Math.round(v * 1000) / 1000).join() === [2.54, 1.524, 5.08].join() && dbg.camera.fov === 35);
  check('bảng thông số hiện số tam giác', /74/.test(await page.locator('#render-stats').textContent()));
  const nColors = await page.evaluate(() => VGDRender.colors());
  check('khung render có vẽ model (nhiều màu, không phải nền trơn): ' + nColors + ' màu (nền trơn chỉ 1-2 màu)', nColors > 5);

  const before = dbg.camera.position.join();
  await page.locator('#render-fit').click();
  check('nút Vừa khung đổi camera', (await state(page)).camera.position.join() !== before);
  if (shots) {
    fs.mkdirSync(shots, { recursive: true });
    await page.waitForTimeout(1200); // chờ bảng thông số có khung hình / giây
    for (const theme of ['light', 'dark']) {
      await page.evaluate((t) => { document.documentElement.setAttribute('data-theme', t); }, theme);
      await page.waitForTimeout(300);
      await page.screenshot({ path: path.join(shots, `render_${theme}.png`) });
    }
  }
  await page.locator('#render-sketchup').click();
  check('nút Góc SketchUp về đúng góc lúc làm mới', (await state(page)).camera.position.join() === before);

  // Sang Sơ đồ lắp ráp: ẩn Render, giữ model render (về lại không đọc lại).
  await page.locator('#mode-diagram').click();
  check('chọn Sơ đồ lắp ráp: ẩn khung render, hiện cây + timeline, khung sơ đồ còn nguyên',
        await page.locator('#render-stage').isHidden() && await page.locator('main.workspace').isVisible() &&
        await page.locator('#timeline').isVisible() && (await page.evaluate(() => VGD.__debug().parts)) === 1);
  check('nhớ chế độ cho lần mở sau', (await page.evaluate(() => localStorage.getItem('vgd.render.mode'))) === 'diagram');
  await page.locator('#mode-render').click();
  check('về Render: không xin Ruby đọc lại, không dựng lại khung', (await calls(page, 'render_model')) === 2 &&
        (await page.evaluate(() => document.querySelectorAll('#render-stage').length)) === 1 && (await state(page)).loaded);

  // ---- Điều hướng và bảng Camera kiểu D5 (render_camera.js).
  const view = await page.locator('#render-canvas').boundingBox();
  const cx = view.x + view.width / 2;
  const cy = view.y + view.height / 2;
  await page.evaluate(() => { window.__docKeys = []; document.addEventListener('keydown', (e) => window.__docKeys.push(e.key)); });
  let cam0 = (await state(page)).camera;
  await page.mouse.move(cx, cy);
  await page.keyboard.down('w');
  await page.waitForTimeout(400);
  await page.keyboard.up('w');
  let cam1 = (await state(page)).camera;
  const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
  const clickOutsidePop = async () => { // bấm chỗ trống trên thanh trên: đóng bảng nổi
    const bar = await page.locator('.rd-bar').boundingBox();
    const gap = await page.locator('.rd-bar .rd-spacer').boundingBox();
    await page.mouse.click(gap.x + gap.width / 2, bar.y + bar.height / 2);
  };
  check('phím W: camera tiến về phía trước', dist(cam1.position, cam0.position) > 0.05 &&
        dist(cam1.position, cam0.target) < dist(cam0.position, cam0.target));
  check('đang ở Render: phím không tới phím tắt của sơ đồ (Space phát, Ctrl+Z...)', (await page.evaluate(() => window.__docKeys.length)) === 0);
  cam0 = cam1;
  await page.mouse.wheel(0, -120);
  await page.waitForTimeout(50);
  cam1 = (await state(page)).camera;
  check('cuộn lên: tiến về phía con trỏ', dist(cam1.position, cam0.position) > 0.01);
  cam0 = cam1;
  // Chuột như D5 (từ 0.20.0-beta.46): chuột trái kéo xoay quanh điểm, giữ con lăn kéo dời, Alt + cuộn đổi góc mở.
  let nav0 = (await state(page)).nav;
  await page.mouse.move(cx, cy);
  await page.mouse.down();
  await page.mouse.move(cx + 120, cy + 30, { steps: 5 });
  await page.mouse.up();
  cam1 = (await state(page)).camera;
  let nav1 = (await state(page)).nav;
  check('kéo chuột trái: xoay quanh điểm (camera đổi chỗ, đổi hướng nhìn)', dist(cam1.position, cam0.position) > 0.05 &&
        Math.abs(nav1.yaw - nav0.yaw) > 0.05);
  cam0 = cam1;
  nav0 = nav1;
  await page.mouse.move(cx, cy);
  await page.mouse.down();
  await page.mouse.move(cx + 2, cy + 1);
  await page.mouse.up();
  check('chuột trái nhích dưới 5 điểm ảnh (bấm chọn): camera đứng yên', dist((await state(page)).camera.position, cam0.position) < 1e-9);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(cx + 120, cy + 30, { steps: 5 });
  await page.mouse.up({ button: 'middle' });
  cam1 = (await state(page)).camera;
  nav1 = (await state(page)).nav;
  check('giữ con lăn kéo: dời camera, không đổi hướng nhìn', dist(cam1.position, cam0.position) > 0.05 &&
        Math.abs(nav1.yaw - nav0.yaw) < 1e-9 && Math.abs(nav1.pitch - nav0.pitch) < 1e-9);
  cam0 = cam1;
  // Bỏ Alt + cuộn đổi góc mở (0.20.0-beta.47, anh chốt): Alt + cuộn như cuộn thường, góc mở chỉ đổi ở bảng Camera.
  await page.keyboard.down('Alt');
  await page.mouse.wheel(0, -120);
  await page.keyboard.up('Alt');
  await page.waitForTimeout(50);
  cam1 = (await state(page)).camera;
  check('Alt + cuộn: không đổi góc mở, như cuộn thường (tiến về con trỏ)', Math.abs(cam1.fov - cam0.fov) < 1e-9 && dist(cam1.position, cam0.position) > 1e-3);
  // Lăn chuột trong lúc giữ W A S D / Q / E: đổi tốc độ như D5, không tiến lùi, không đổi góc mở.
  await page.waitForTimeout(1000); // chờ dấu tốc độ (nếu có) tự ẩn
  await page.evaluate(() => {
    const badge = document.getElementById('rd-speed-badge');
    window.__moveBadge = false;
    new MutationObserver(() => { if (!badge.hidden) window.__moveBadge = true; }).observe(badge, { attributes: true });
  });
  const speedW = (await state(page)).nav.speed;
  const fovW = (await state(page)).camera.fov;
  await page.keyboard.down('w');
  await page.mouse.wheel(0, -120);
  await page.keyboard.up('w');
  await page.waitForTimeout(50);
  check('giữ W + lăn lên: tăng tốc độ, hiện số tốc độ, góc mở không đổi', (await state(page)).nav.speed > speedW &&
        (await page.evaluate(() => window.__moveBadge)) && Math.abs((await state(page)).camera.fov - fovW) < 1e-9);
  const speedQ = (await state(page)).nav.speed;
  await page.keyboard.down('q');
  await page.mouse.wheel(0, 120);
  await page.keyboard.up('q');
  await page.waitForTimeout(50);
  check('giữ Q + lăn xuống: giảm tốc độ', (await state(page)).nav.speed < speedQ);
  cam0 = (await state(page)).camera;
  const speed0 = (await state(page)).nav.speed;
  await page.waitForTimeout(1000); // dấu tốc độ của lần lăn trước tự ẩn, để thấy lần hiện mới
  // Dấu tốc độ tự ẩn sau 0,9 s; máy CI vẽ một khung có thể lâu hơn thế, nên ghi lại lúc dấu hiện thay vì đọc sau.
  await page.evaluate(() => {
    const badge = document.getElementById('rd-speed-badge');
    window.__badgeShown = false;
    new MutationObserver(() => { if (!badge.hidden) window.__badgeShown = true; }).observe(badge, { attributes: true });
  });
  await page.mouse.down({ button: 'right' });
  await page.mouse.wheel(0, -120);
  await page.mouse.up({ button: 'right' });
  check('giữ chuột phải + cuộn: tăng tốc độ, hiện số tốc độ giữa khung', (await state(page)).nav.speed > speed0 && (await page.evaluate(() => window.__badgeShown)) &&
        (await page.locator('#rd-speed-num').inputValue()) === String((await state(page)).nav.speed));
  let st;
  await page.keyboard.press('F8');
  check('F8: phối cảnh 2 điểm tụ (nút sáng)', (await state(page)).nav.twoPoint && (await page.locator('#rd-twopoint').getAttribute('aria-pressed')) === 'true');
  st = await state(page);
  check('2 điểm tụ: camera nhìn ngang (đường thẳng đứng không chụm), phần cúi / ngẩng thành dời ống kính',
        Math.abs(st.camera.lookY) < 1e-6 && Math.abs(st.nav.pitch) > 0.01 && st.camera.offset);
  await page.keyboard.press('p');
  check('P: về phối cảnh thường', !(await state(page)).nav.twoPoint && (await page.locator('#rd-persp').getAttribute('aria-pressed')) === 'true');
  // ---- Phím còn lại của đợt A (0.20.0-beta.56, theo D5 2.9): Shift nhanh gấp 4, Shift + Space gấp 2, Space chậm.
  await page.mouse.move(cx, cy);
  await page.keyboard.down('Shift');
  const fShift = (await state(page)).nav.factor;
  await page.keyboard.down(' ');
  const fBoth = (await state(page)).nav.factor;
  await page.keyboard.up('Shift');
  const fSpace = (await state(page)).nav.factor;
  await page.keyboard.up(' ');
  check('Shift nhanh gấp 4, Shift + Space gấp 2, Space chậm (gấp 0,25), nhả hết về 1',
        fShift === 4 && fBoth === 2 && fSpace === 0.25 && (await state(page)).nav.factor === 1, JSON.stringify([fShift, fBoth, fSpace]));
  // Alt + V đổi kiểu điều hướng Tự do / Đi bộ (D5: Alt + V).
  await page.keyboard.press('Alt+v');
  const altV1 = (await state(page)).nav.mode;
  await page.keyboard.press('Alt+v');
  check('Alt + V: đổi Tự do / Đi bộ, bấm lại thì về', altV1 === 'walk' && (await state(page)).nav.mode === 'free' &&
        (await page.locator('#rd-nav-free').getAttribute('aria-pressed')) === 'true', altV1);
  // Tiêu cự (mm, như máy ảnh full-frame 36 × 24 mm, cạnh FOV) và tầm mắt (độ cao máy ảnh so với chân model).
  await page.locator('#rd-pop-camera-btn').click();
  const fovNow = (await state(page)).camera.fov;
  const mmNow = Number((await page.locator('#rd-mm-num').inputValue()).replace(',', '.'));
  check('bảng Camera có Tiêu cự (mm) khớp góc nhìn: mm = 12 / tan(FOV / 2)',
        await page.locator('#rd-mm-num').isVisible() && Math.abs(mmNow - 12 / Math.tan(fovNow * Math.PI / 360)) < 0.6, String(mmNow) + ' / ' + fovNow);
  await page.locator('#rd-mm-num').fill('24');
  await page.locator('#rd-mm-num').press('Enter');
  check('nhập Tiêu cự 24 mm: góc nhìn thành 53,1° (2 atan(12 / 24)), ô FOV theo',
        Math.abs((await state(page)).camera.fov - 2 * Math.atan(12 / 24) * 180 / Math.PI) < 0.05 && (await page.locator('#rd-fov-num').inputValue()) === '53');
  await page.locator('#rd-mm-num').fill('5');
  await page.locator('#rd-mm-num').press('Enter');
  check('Tiêu cự quá ngắn: kẹp theo góc nhìn lớn nhất 120°', Math.abs((await state(page)).camera.fov - 120) < 1e-6);
  await page.locator('#rd-fov-num').fill('35');
  await page.locator('#rd-fov-num').press('Enter');
  check('đổi FOV 35°: ô Tiêu cự theo (38 mm)', Math.round(Number((await page.locator('#rd-mm-num').inputValue()).replace(',', '.'))) === 38);
  const camLvl0 = (await state(page)).camera;
  const nav0h = (await state(page)).nav;
  const lvl0 = (await state(page)).eyeLevel;
  await page.locator('#rd-level-num').fill(String(Math.round((lvl0 + 1.5) * 10) / 10).replace('.', ','));
  await page.locator('#rd-level-num').press('Enter');
  const camLvl1 = (await state(page)).camera;
  check('Tầm mắt: nhập cao thêm 1,5 m thì máy ảnh lên đúng chừng đó, giữ hướng nhìn và vị trí ngang',
        typeof lvl0 === 'number' && Math.abs(camLvl1.position[1] - camLvl0.position[1] - (Math.round((lvl0 + 1.5) * 10) / 10 - lvl0)) < 1e-6 &&
        Math.abs(camLvl1.position[0] - camLvl0.position[0]) < 1e-9 && Math.abs(camLvl1.position[2] - camLvl0.position[2]) < 1e-9 &&
        Math.abs((await state(page)).nav.yaw - nav0h.yaw) < 1e-9 && Math.abs((await state(page)).nav.pitch - nav0h.pitch) < 1e-9,
        JSON.stringify({ lvl0, y0: camLvl0.position[1], y1: camLvl1.position[1] }));
  await page.locator('#rd-level-num').fill('abc');
  await page.locator('#rd-level-num').press('Enter');
  check('Tầm mắt nhập chữ: bỏ qua', Math.abs((await state(page)).camera.position[1] - camLvl1.position[1]) < 1e-9);
  await clickOutsidePop();
  // Khóa điều hướng: chuột và phím không đổi góc; Về góc trước: trả góc trước lần nhảy (Vừa khung, Scene, phóng tới vật).
  await page.locator('#rd-pop-nav-btn').click();
  await page.locator('#rd-nav-lock').click();
  await clickOutsidePop();
  const camLock56 = (await state(page)).camera;
  await page.mouse.move(cx, cy);
  await page.mouse.down();
  await page.mouse.move(cx + 120, cy + 30, { steps: 5 });
  await page.mouse.up();
  await page.mouse.wheel(0, -120);
  await page.keyboard.down('w');
  await page.waitForTimeout(300);
  await page.keyboard.up('w');
  check('Khóa điều hướng: kéo chuột, cuộn, phím W không đổi góc nhìn', (await state(page)).nav.locked &&
        dist((await state(page)).camera.position, camLock56.position) < 1e-9 && (await page.locator('#rd-lock-badge').isVisible()));
  await page.locator('#rd-pop-nav-btn').click();
  await page.locator('#rd-nav-lock').click();
  check('mở khóa: nút tắt, hết dấu khóa', !(await state(page)).nav.locked && (await page.locator('#rd-nav-lock').getAttribute('aria-pressed')) === 'false' &&
        await page.locator('#rd-lock-badge').isHidden());
  const camBack56 = (await state(page)).camera;
  await page.locator('#render-fit').click();
  const camFit56 = (await state(page)).camera;
  await page.locator('#rd-nav-back').click();
  check('Về góc trước: sau Vừa khung bấm thì trở lại góc cũ', dist(camFit56.position, camBack56.position) > 1e-3 &&
        dist((await state(page)).camera.position, camBack56.position) < 1e-6 && dist((await state(page)).camera.target, camBack56.target) < 1e-6);
  for (let i = 0; i < 25 && await page.locator('#rd-nav-back').isEnabled(); i++) await page.locator('#rd-nav-back').click();
  check('lùi hết các góc đã giữ: nút Về góc trước mờ (tối đa 20 góc)', await page.locator('#rd-nav-back').isDisabled());
  await page.locator('#render-fit').click();
  await clickOutsidePop();
  const setNum = async (key, value) => { await page.locator('#rd-' + key + '-num').fill(value); await page.locator('#rd-' + key + '-num').press('Enter'); };
  await setNum('fov', '60');
  await setNum('exposure', '1');
  await setNum('clip', '0,5');
  st = await state(page);
  check('bảng Camera: FOV 60°, phơi sáng +1 EV (gấp đôi), mặt cắt gần 0,5 m',
        Math.round(st.camera.fov) === 60 && Math.abs(st.exposure - 2) < 1e-6 && Math.abs(st.camera.near - 0.5) < 1e-6);
  await setNum('fov', 'abc');
  check('nhập chữ vào ô số: bỏ qua, giữ giá trị cũ', (await page.locator('#rd-fov-num').inputValue()) === '60');
  await setNum('fov', '500');
  check('nhập quá giới hạn: kẹp về 120°', Math.round((await state(page)).camera.fov) === 120);
  await setNum('fov', '35');
  const saved = await page.evaluate(() => JSON.parse(localStorage.getItem('vgd.render.rendercam')));
  check('nhớ phơi sáng, mặt cắt, tốc độ cho lần mở sau (không nhớ góc nhìn)', saved.exposure === 1 && saved.clip === 0.5 && saved.speed === st.nav.speed && saved.fov === undefined);
  await page.locator('#rd-reset').click();
  st = await state(page);
  check('nút Mặc định: phơi sáng 0, mặt cắt tự động, tốc độ 30', st.exposure === 1 && st.nav.clip === 0 && st.nav.speed === 30 && st.camera.near < 0.5);
  await page.locator('#rd-nav-walk').click();
  check('Đi bộ: nút sáng, nhớ lựa chọn', (await state(page)).nav.mode === 'walk' && (await page.locator('#rd-nav-walk').getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-nav-free').click();
  await page.locator('#rd-stats-btn').click();
  await page.locator('#rd-side-btn').click();
  st = await state(page);
  check('nút Thông số / Bảng: ẩn bảng thông số và bảng bên phải, khung render rộng ra', !st.panels.stats && !st.panels.side &&
        await page.locator('#render-stats').isHidden() && await page.locator('#rd-side').isHidden());
  await page.locator('#rd-stats-btn').click();
  await page.locator('#rd-side-btn').click();
  await page.locator('#render-fit').click();

  // ---- Bố cục kiểu D5 (0.20.0-beta.26): thanh trên, nút trên khung, bảng nổi, phím tắt Shift+H và ~.
  // Bấm chỗ trống trên thanh trên (giữa các nút): ngoài mọi bảng nổi.
  const clickOutside = async () => {
    const bar = await page.locator('.rd-bar').boundingBox();
    const gap = await page.locator('.rd-bar .rd-spacer').boundingBox();
    await page.mouse.click(gap.x + gap.width / 2, bar.y + bar.height / 2);
  };
  const allVisible = async (sels) => { for (const sel of sels) if (!(await page.locator(sel).isVisible())) return false; return true; };
  check('thanh trên: Menu, Nhập model, Thư viện, Đèn, Rải; bên phải Ảnh, Video; cột trái và cột phải',
        await allVisible(['#rd-menu-btn', '#render-refresh', '#rd-lib-btn', '#rd-light-add', '#rd-scatter-add', '#rd-mode-image', '#rd-mode-pano', '#rd-mode-video', '#rd-left', '#rd-side']));
  const firstSceneSetHidden = await page.locator('#rd-scene-set').isHidden(); // beta.57: thẻ Thiết lập theo Scene đóng sẵn
  check('nút trên khung: trái Chọn vật liệu (đang chọn) / Chọn đối tượng, phải Camera, Hiển thị, Điều hướng',
        await allVisible(['#rd-pick-mat', '#rd-pick-model', '#rd-pop-camera-btn', '#rd-pop-display-btn', '#rd-pop-nav-btn']) &&
        (await page.locator('#rd-pick-mat').getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-pop-display-btn').click();
  check('bấm Hiển thị: bảng nổi có mức chất lượng Thấp / Vừa / Cao', (await state(page)).panels.pop === 'display' &&
        await page.locator('#rd-pop-display').isVisible() && (await page.locator('#rd-quality button').count()) === 3);
  await page.locator('#rd-pop-camera-btn').click();
  check('bấm Camera: một bảng nổi một lúc', (await state(page)).panels.pop === 'camera' && await page.locator('#rd-pop-camera').isVisible() &&
        await page.locator('#rd-pop-display').isHidden());
  await clickOutside();
  check('bấm ra ngoài: đóng bảng nổi', (await state(page)).panels.pop === null && await page.locator('#rd-pop-camera').isHidden());
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('Shift+H');
  check('Shift+H: ẩn nút trên khung', !(await state(page)).panels.ov && await page.locator('#rd-ov-right').isHidden() &&
        await page.locator('#rd-ov-left').isHidden());
  await page.keyboard.press('Shift+H');
  check('Shift+H lần nữa: hiện lại', (await state(page)).panels.ov && await page.locator('#rd-ov-right').isVisible());
  await page.keyboard.press('Backquote');
  check('phím ~: ẩn cột phải', !(await state(page)).panels.side && await page.locator('#rd-side').isHidden());
  await page.keyboard.press('Backquote');
  check('phím ~ lần nữa: hiện cột phải, giữ tab Môi trường', (await state(page)).panels.side && (await state(page)).panels.tab === 'env');
  await page.locator('#rd-menu-btn').click();
  check('Menu: theo góc SketchUp, thông số, ẩn / hiện cột', await allVisible(['#rd-menu', '#render-viewsync', '#rd-stats-btn', '#rd-left-btn', '#rd-side-btn', '#rd-ov-btn']));
  await page.locator('#rd-left-btn').click();
  check('Menu > Cột trái: ẩn cột trái', !(await state(page)).panels.left && await page.locator('#rd-left').isHidden());
  await page.locator('#rd-left-btn').click();
  await clickOutside();
  check('Menu > Cột trái lần nữa: hiện lại; bấm ra ngoài đóng menu', (await state(page)).panels.left && await page.locator('#rd-menu').isHidden());

  await page.locator('#render-refresh').click();
  check('nút Làm mới của Render xin Ruby đọc lại model', (await calls(page, 'render_model')) === 3);
  await page.evaluate(() => VGD.onRenderError({ message: 'Không đọc được model: NoMethodError: lỗi thử' }));
  check('lỗi từ Ruby: tắt chờ, hiện lỗi trong khung render',
        await page.locator('#render-loading').isHidden() && (await page.locator('#render-msg.error').textContent()).includes('lỗi thử'));

  // Dữ liệu hỏng: báo lỗi, giữ model cũ, không treo.
  await page.evaluate(() => { VGD.onRenderBegin({ stats: { bytes: 8 }, camera: null }); VGD.onRenderChunk('AAAAAAAAAAA='); VGD.onRenderEnd({}); });
  await page.waitForFunction(() => !VGD.__render().state.loading, null, { timeout: 10000 });
  check('GLB hỏng: báo "Không đọc được model" và giữ model đang xem',
        (await page.locator('#render-msg').textContent()).startsWith('Không đọc được model') && (await state(page)).loaded);

  await send(page, model, 2000000);
  await send(page, model, 2000000);
  check('nạp lại nhiều lần không cộng dồn mesh', (await state(page)).meshes === dbg.meshes);
  // Hủy khi Ruby đã gửi xong (khung đang nhận / dựng): bỏ model mới, giữ model đang xem, chỉ cách đọc lại.
  const loadsBefore = (await state(page)).loads;
  await page.evaluate(({ b64, meta }) => { VGD.onRenderBegin({ stats: meta.stats, camera: meta.camera }); VGD.onRenderChunk(b64); }, model);
  check('đang nhận model: màn chờ vẫn có thanh tiến trình và nút Hủy', await page.locator('#render-loading-cancel').isVisible() &&
        await page.locator('#render-loading-bar').isVisible() && (await page.evaluate(() => document.getElementById('render-loading-bar').value)) >= 0.85);
  await page.locator('#render-loading-cancel').click();
  await page.evaluate(() => VGD.onRenderEnd({}));
  await page.waitForTimeout(400);
  const kept = await state(page);
  check('Hủy lúc đang nhận model: không dựng model mới, giữ model đang xem, báo bấm Đồng bộ / Nhập model để đọc lại',
        kept.loaded && kept.loads === loadsBefore && !kept.loading && (await calls(page, 'render_cancel')) === 2 &&
        (await page.locator('#render-msg').textContent()).includes('Đã hủy đọc model'));
  await page.evaluate(() => VGD.onRenderCancelled({}));
  check('Ruby báo đã hủy khi đang có model: không che khung, giữ model', kept.loaded && await page.locator('#render-loading').isHidden());

  // ---- LiveSync: Ruby chỉ gửi mesh đã đổi, khung render dựng lại phần còn lại từ hình đã có.
  const live = sample('live', 12, 0, true);
  await send(page, live, 2000000);
  await page.locator('#render-fit').click();
  const full = await state(page);
  const callsBefore = await calls(page, 'render_model');
  await page.evaluate(({ b64, meta }) => { VGD.onRenderBegin({ stats: meta.stats, update: true }); VGD.onRenderChunk(b64); }, live.same);
  check('cập nhật LiveSync: không che khung bằng màn chờ, hiện "Đang cập nhật"',
        await page.locator('#render-loading').isHidden() && await page.locator('#render-sync').isVisible());
  await page.evaluate(() => VGD.onRenderEnd({}));
  await page.waitForFunction((n) => VGD.__render().state.updates > n, full.updates);
  const same = await state(page);
  check(`cập nhật không đổi gì (${live.same.meta.stats.bytes} byte, lần đầu ${live.meta.stats.bytes}): dựng đủ model từ hình đã có`,
        same.meshes === full.meshes && JSON.stringify(same.instanced) === '[12]' && same.cache === full.cache && same.missing === 0 &&
        live.same.meta.stats.bytes < live.meta.stats.bytes / 3);
  check('cập nhật LiveSync: giữ góc nhìn đang xem (không nhảy về góc SketchUp)', same.camera.position.join() === full.camera.position.join());
  check('cập nhật LiveSync: tắt chữ "Đang cập nhật", không xin Ruby gửi lại', await page.locator('#render-sync').isHidden() &&
        (await calls(page, 'render_model')) === callsBefore);
  await send(page, live.chair, 2000000);
  const moved = await state(page);
  check('sửa hình ghế và dời một ghế: nhận 2 mesh mới, ghế dời tới chỗ mới, vẫn 12 bản vẽ chung',
        moved.missing === 0 && moved.meshes === full.meshes && JSON.stringify(moved.instanced) === '[12]' &&
        moved.bounds[0][0] < full.bounds[0][0] - 1);
  await page.evaluate(() => VGDRender.forgetMeshes());
  await send(page, live.same, 2000000);
  const lastCall = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_model').pop());
  check('khung render thiếu hình Ruby tưởng đã có: tự xin gửi đủ', (await state(page)).missing > 0 &&
        (await calls(page, 'render_model')) === callsBefore + 1 && JSON.parse(lastCall.args[0]).full === true);
  await send(page, live, 2000000);
  check('gửi đủ lại: hết thiếu hình', (await state(page)).missing === 0);

  // Nút LiveSync / Theo góc SketchUp: trạng thái do Ruby giữ (nút toolbar SketchUp đổi cùng).
  await page.evaluate(() => VGD.onRenderLive({ live: false, view: true }));
  check('trạng thái từ Ruby: nút LiveSync tắt, nút Theo góc SketchUp bật',
        (await page.locator('#render-live').getAttribute('aria-pressed')) === 'false' &&
        (await page.locator('#render-viewsync').getAttribute('aria-pressed')) === 'true');
  await page.locator('#render-live').click();
  await page.locator('#render-viewsync').click();
  const liveCalls = await page.evaluate(() => window.__calls.filter((c) => /render_live|render_view_sync/.test(c.name)).map((c) => c.name + c.args[0]));
  check('bấm nút: gửi Ruby bật LiveSync, tắt Theo góc SketchUp', liveCalls.join() === 'render_live{"on":true},render_view_sync{"on":false}');
  await page.evaluate(() => VGD.onRenderLive({ live: true, view: false }));
  await page.evaluate(() => VGD.onRenderCamera({ eye: [1, 2, 3], target: [0, 0, 0], up: [0, 1, 0], fov: 50, perspective: true, fov_is_height: true }));
  const followed = await state(page);
  check('đồng bộ góc nhìn: camera theo SketchUp', followed.camera.position.map((v) => Math.round(v * 1000) / 1000).join() === '1,2,3' && followed.camera.fov === 50);
  const modes = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_mode').map((c) => JSON.parse(c.args[0]).on));
  check('đổi chế độ báo Ruby (render_mode) đúng thứ tự', modes.join() === 'true,false,true');
  await page.locator('#mode-diagram').click();
  await page.evaluate(() => VGD.onOpenRender());
  check('nút Đồng bộ trên toolbar SketchUp khi đang ở sơ đồ: vào thẳng Render',
        (await page.locator('#mode-render').getAttribute('aria-pressed')) === 'true' && await page.locator('#render-stage').isVisible());

  // ---- Tab Góc nhìn (0.20.0-beta.6): Scene SketchUp chỉ đọc, góc nhìn đã lưu gửi Ruby ghi vào model.
  const r3 = (v) => Math.round(v * 1000) / 1000;
  const lastSave = () => page.evaluate(() => {
    const c = window.__calls.filter((x) => x.name === 'render_views_save').pop();
    return c ? JSON.parse(c.args[0]).views : null;
  });
  check('Scene ở cột trái (kiểu D5): tab Scene mở sẵn, tab Đối tượng ẩn; đã xin Ruby danh sách một lần lúc mở',
        (await state(page)).panels.left && await page.locator('#rd-pane-views').isVisible() && (await state(page)).panels.ltab === 'views' &&
        await page.locator('#rd-pane-objects').isHidden() && (await calls(page, 'render_views')) === 1);
  await page.evaluate(() => VGD.onRenderViews({ saved: [], pages: [
    { id: 'su-0', name: 'Phòng khách', camera: { eye: [4, 1.5, 4], target: [0, 1, 0], up: [0, 1, 0], fov: 40, perspective: true, fov_is_height: true } },
    { id: 'su-1', name: 'Chỉ đổi tag', camera: null }] }));
  check('Scene SketchUp: 2 mục, Scene không lưu camera bị mờ', (await page.locator('#rd-pages .rd-item').count()) === 2 &&
        await page.locator('#rd-pages .rd-item-name').nth(1).isDisabled() && await page.locator('#rd-saved-empty').isVisible());
  check('bay chuyển cảnh khi đổi Scene (0.20.0-beta.51): mặc định bật như D5',
        (await page.locator('#rd-view-fly').getAttribute('aria-checked')) === 'true');
  await page.locator('#rd-view-fly').click(); // tắt: các bước dưới kiểm góc ngay sau khi bấm
  await page.locator('#rd-pages .rd-item-name').first().click();
  let sv = await state(page);
  check('bấm Scene: khung render nhảy tới góc của Scene', sv.camera.position.map(r3).join() === '4,1.5,4' && Math.round(sv.camera.fov) === 40);
  await page.locator('#rd-view-add').click();
  const added = await lastSave();
  check('Lưu góc nhìn hiện tại: gửi Ruby "Góc nhìn 1" đúng vị trí, khóa nút trong lúc chờ',
        added && added.length === 1 && added[0].name === 'Góc nhìn 1' && added[0].eye.map(r3).join() === '4,1.5,4' &&
        (await state(page)).views.pending && await page.locator('#rd-view-add').isDisabled());
  await page.evaluate((views) => VGD.onRenderViews({ pages: [], saved: views, message: 'Đã lưu 1 góc nhìn vào model.' }), added);
  check('Ruby gửi lại: hiện góc đã lưu, mở khóa, báo đã lưu', (await page.locator('#rd-saved .rd-item').count()) === 1 &&
        !(await state(page)).views.pending && (await page.locator('#render-msg').textContent()).includes('Đã lưu'));
  await page.locator('#render-fit').click();
  await page.locator('#rd-saved .rd-item-name').first().click();
  sv = await state(page);
  check('bấm góc đã lưu: quay lại đúng góc', sv.camera.position.map(r3).join() === '4,1.5,4');
  await page.locator('#rd-saved .rd-item-tools button', { hasText: 'Đổi tên' }).click();
  await page.locator('#rd-saved .rd-item-input').fill('  Bếp nhìn ra  ');
  await page.locator('#rd-saved .rd-item-input').press('Enter');
  const renamed = await lastSave();
  check('Đổi tên (Enter): gửi Ruby tên mới đã bỏ khoảng trắng, giữ id', renamed[0].name === 'Bếp nhìn ra' && renamed[0].id === added[0].id);
  await page.evaluate((views) => VGD.onRenderViews({ pages: [], saved: views }), renamed);
  await page.locator('#rd-saved .rd-item-del').click();
  check('Xóa: gửi Ruby danh sách rỗng', (await lastSave()).length === 0);
  await page.evaluate(() => VGD.onRenderViews({ pages: [], saved: [] }));

  // ---- Tab Vật liệu (0.20.0-beta.7): chọn vật liệu, mẫu (Kính...), thông số, lưu vào model qua Ruby (seq), về như SketchUp.
  const matKeys = Object.keys((await state(page)).materials.byKey);
  check('GLB mang khóa vật liệu SketchUp (extras.vgd) tới three.js', matKeys.length >= 3 && matKeys.every((k) => /^p\d+$/.test(k)));
  const matSave = () => page.evaluate(() => {
    const c = window.__calls.filter((x) => x.name === 'render_material_save').pop();
    return c ? JSON.parse(c.args[0]) : null;
  });
  const matList = matKeys.map((k, i) => ({ key: k, name: 'Vật liệu ' + i, color: '#808080', alpha: 1, texture: i === 0 }));
  const castBefore = (await state(page)).materials.byKey[matKeys[0]].castShadow;
  const typeBefore = (await state(page)).materials.byKey[matKeys[0]].type;
  // Từ 0.20.0-beta.57 (như D5) tab Thuộc tính chỉ có khi đang chọn: chưa chọn gì thì ẩn; bấm lên vật thể mới mở.
  check('chưa chọn gì: không có tab Thuộc tính (beta.57)', await page.locator('#rd-tab-props').isHidden() && !(await state(page)).panels.propsTab);
  const cbox0 = await page.locator('#render-canvas').boundingBox();
  const matSpot = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.first.length && info.first[0].key) return { x: x, y: y, key: info.first[0].key };
      }
    }
    return null;
  }, cbox0);
  if (matSpot) await page.mouse.click(matSpot.x, matSpot.y);
  check('bấm lên vật thể: hiện tab Thuộc tính, bảng vật liệu, xin Ruby danh sách', !!matSpot && (await state(page)).panels.tab === 'props' &&
        await page.locator('#rd-tab-props').isVisible() && await page.locator('#rd-props-mat').isVisible() && (await calls(page, 'render_materials')) === 1);
  await page.evaluate((list) => VGD.onRenderMaterials({ materials: list, settings: {} }), matList);
  check('danh sách vật liệu: đủ mục, vật liệu vừa bấm đang chọn',
        (await page.locator('#rd-mat-list .rd-item').count()) === matKeys.length && await page.locator('#rd-mat-edit').isVisible());
  await page.locator('#rd-mat-list .rd-item-name').first().click();
  check('chọn vật liệu: hiện bảng chỉnh, mẫu "Theo SketchUp"', await page.locator('#rd-mat-edit').isVisible() &&
        (await page.locator('#rd-mat-template').inputValue()) === '' && await page.locator('#rd-mat-reset').isDisabled());
  await page.locator('#rd-mat-template').selectOption('glass');
  let ms1 = await matSave();
  let mv = (await state(page)).materials;
  check('chọn mẫu Kính: gửi Ruby lưu (seq 1), khung đổi sang vật liệu vật lý trong suốt, không đổ bóng',
        ms1 && ms1.key === matKeys[0] && ms1.settings.template === 'glass' && ms1.seq === 1 &&
        mv.byKey[matKeys[0]].type === 'MeshPhysicalMaterial' && mv.byKey[matKeys[0]].transmission === 1 &&
        mv.byKey[matKeys[0]].castShadow === false && mv.local.length === 1);
  check('bảng Kính: thanh Độ nhám, Độ trong, Chiết suất', await page.locator('#rd-mat-fields input[data-field="roughness"]').isVisible() &&
        await page.locator('#rd-mat-fields input[data-field="transmission"]').isVisible() &&
        await page.locator('#rd-mat-fields input[data-field="ior"]').isVisible());
  const glassSaved = ms1.settings;
  await page.locator('#rd-mat-fields input[data-field="roughness"]').fill('0.4');
  const ms2 = await matSave();
  check('kéo Độ nhám: gửi Ruby lưu (seq 2), khung đổi theo', ms2.seq === 2 && ms2.settings.roughness === 0.4 &&
        (await state(page)).materials.byKey[matKeys[0]].roughness === 0.4);
  await page.evaluate(({ list, key, s }) => VGD.onRenderMaterials({ materials: list, settings: { [key]: s }, seq: 1 }),
                      { list: matList, key: matKeys[0], s: glassSaved });
  check('Ruby trả lời lần lưu cũ (seq 1): giữ lần sửa mới hơn', (await state(page)).materials.byKey[matKeys[0]].roughness === 0.4 &&
        (await page.locator('#rd-mat-fields input[data-field="roughness"]').inputValue()) === '0.4');
  await page.evaluate(({ list, key, s }) => VGD.onRenderMaterials({ materials: list, settings: { [key]: s }, seq: 2 }),
                      { list: matList, key: matKeys[0], s: ms2.settings });
  mv = (await state(page)).materials;
  check('Ruby xác nhận seq 2: hết bản tạm, danh sách ghi mẫu Kính', mv.local.length === 0 && mv.settings.length === 1 &&
        (await page.locator('#rd-mat-list .rd-mat-tag').first().textContent()) === 'Kính');
  await page.locator('#rd-mat-fields input[data-field="ior-num"]').fill('abc');
  await page.locator('#rd-mat-fields input[data-field="ior-num"]').press('Enter');
  check('gõ chiết suất sai: báo lỗi, không gửi Ruby, ô số trả về 1,5', (await matSave()).seq === 2 &&
        (await page.locator('#render-msg').getAttribute('class')).includes('error') &&
        (await page.locator('#render-msg').textContent()) === 'Giá trị không hợp lệ.' &&
        (await page.locator('#rd-mat-fields input[data-field="ior-num"]').inputValue()) === '1,5');
  await page.locator('#rd-mat-reset').click();
  const ms3 = await matSave();
  mv = (await state(page)).materials;
  check('Về như SketchUp: gửi Ruby xóa thiết lập, khung trả vật liệu gốc và bóng đổ', ms3.settings === null && ms3.seq === 3 &&
        mv.byKey[matKeys[0]].type === typeBefore && mv.byKey[matKeys[0]].castShadow === castBefore && mv.phys === 0);
  await page.evaluate((list) => VGD.onRenderMaterials({ materials: list, settings: {}, seq: 3 }), matList);
  await page.evaluate(({ list, key }) => VGD.onRenderMaterials({ materials: list, settings: {}, seq: 4, error: 'Không lưu được vật liệu: thử' }),
                      { list: matList, key: matKeys[0] });
  check('Ruby báo lỗi lưu: hiện lời báo', (await page.locator('#render-msg').textContent()).includes('Không lưu được vật liệu'));

  // ---- Ảnh PBR (0.20.0-beta.8): chọn bộ ảnh, tự nhận ô theo tên file, gửi ảnh từng đoạn rồi lưu, trải ảnh, ảnh từ model.
  await page.locator('#rd-mat-list .rd-item-name').nth(1).click();
  const pbrKey = matKeys[1];
  const imgFile = (name, rgb) => ({ name: name, mimeType: 'image/png', buffer: pngBuffer(8, 8, rgb) });
  await page.locator('#rd-mat-files').setInputFiles([imgFile('wood_diff_1k.png', [180, 120, 60]), imgFile('wood_nor_gl_1k.png', [128, 128, 255]),
                                                     imgFile('wood_arm_1k.png', [255, 200, 0]), imgFile('wood_disp_1k.png', [90, 90, 90])]);
  await page.waitForFunction(() => window.__calls.some((c) => c.name === 'render_material_save' && JSON.parse(c.args[0]).settings &&
                                                          JSON.parse(c.args[0]).settings.maps), null, { timeout: 10000 });
  const ms4 = await matSave();
  const parts = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_image_part').map((c) => JSON.parse(c.args[0])));
  const doneIds = parts.filter((p) => p.done).map((p) => p.id);
  const mapIds = ms4.settings.maps ? Object.values(ms4.settings.maps) : [];
  check('chọn bộ ảnh: nhận Màu, Normal, ARM (AO, nhám, kim loại), bỏ ảnh độ cao; mẫu Chung, thanh nhám và kim loại về 1',
        ms4.key === pbrKey && ms4.settings.template === 'generic' && ms4.settings.maps.color && ms4.settings.maps.normal &&
        ms4.settings.maps.ao === ms4.settings.maps.roughness && ms4.settings.maps.roughness === ms4.settings.maps.metalness &&
        ms4.settings.roughness === 1 && ms4.settings.metalness === 1 && !ms4.settings.normalDx);
  check('gửi ảnh cho Ruby trước khi lưu: đủ ảnh đang dùng, ảnh nền đặc thành JPEG', mapIds.every((id) => doneIds.indexOf(id) >= 0) &&
        new Set(doneIds).size === 3 && parts.filter((p) => p.id === ms4.settings.maps.color).map((p) => p.data).join('').startsWith('data:image/jpeg;base64,'));
  check('lời báo: ảnh đã gán và ảnh bỏ qua', (await page.locator('#render-msg').textContent()).includes('Đã gán ảnh') &&
        (await page.locator('#render-msg').textContent()).includes('wood_disp_1k.png'));
  await page.waitForFunction((k) => VGDRender.debug().materials.byKey[k].maps.length === 5, pbrKey, { timeout: 10000 });
  mv = (await state(page)).materials;
  check('khung vẽ đủ 5 ảnh, mặt không texture: 1 ô = 1 m (lặp 1)', ['map', 'normalMap', 'roughnessMap', 'metalnessMap', 'aoMap']
        .every((m) => mv.byKey[pbrKey].maps.indexOf(m) >= 0) && mv.byKey[pbrKey].repeat === 1);
  check('bảng ảnh: 5 ô có ảnh, ô Phát sáng và Độ đục chưa có, hiện Cỡ ô chiếu hộp',
        (await page.locator('ul.rd-maps li').count()) === 7 && await page.locator('#rd-mat-fields input[data-field="boxSize"]').isVisible());
  await page.locator('#rd-mat-fields input[data-field="uvScale-num"]').fill('2');
  await page.locator('#rd-mat-fields input[data-field="uvScale-num"]').press('Enter');
  check('Cỡ ảnh x2: lưu uvScale, ảnh lặp 0,5', (await matSave()).settings.uvScale === 2 && (await state(page)).materials.byKey[pbrKey].repeat === 0.5);
  await page.locator('ul.rd-maps li[data-slot="normal"] button', { hasText: 'Bỏ' }).click();
  const ms5 = await matSave();
  check('Bỏ ảnh Normal: lưu không còn ô normal, khung bỏ normalMap', !ms5.settings.maps.normal &&
        (await state(page)).materials.byKey[pbrKey].maps.indexOf('normalMap') < 0);
  // Mở lại cửa sổ: ảnh nằm trong model, giao diện xin Ruby gửi lại từng đoạn.
  const otherKey = matKeys[2];
  const urlRuby = 'data:image/png;base64,' + pngBuffer(4, 4, [20, 200, 20]).toString('base64');
  await page.evaluate(({ list, key, s }) => VGD.onRenderMaterials({ materials: list, settings: s, images: ['iruby1'] }),
                      { list: matList, key: otherKey, s: { [otherKey]: { template: 'generic', maps: { color: 'iruby1' } } } });
  const asked = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_images').map((c) => JSON.parse(c.args[0]).ids));
  check('ảnh có trong model mà giao diện chưa có: xin Ruby một lần', asked.length === 1 && asked[0].join() === 'iruby1');
  await page.evaluate((url) => { VGD.onRenderImage({ id: 'iruby1', data: url.slice(0, 20), done: false });
                                 VGD.onRenderImage({ id: 'iruby1', data: url.slice(20), done: true }); }, urlRuby);
  await page.waitForFunction((k) => VGDRender.debug().materials.byKey[k].maps.indexOf('map') >= 0, otherKey, { timeout: 10000 });
  check('nhận ảnh từ Ruby từng đoạn: ghép lại, khung vẽ ảnh màu', (await state(page)).materials.images.loaded.indexOf('iruby1') >= 0);
  // Ghi ngược vào vật liệu SketchUp (0.20.0-beta.9): chỉ khi thiết lập đã lưu và có màu đặt / ảnh màu.
  await page.locator('#rd-mat-list .rd-item-name').nth(1).click();
  check('vật liệu còn lần sửa chưa được Ruby xác nhận: nút Ghi tắt', await page.locator('#rd-mat-writeback').isDisabled());
  await page.locator('#rd-mat-list .rd-item-name').nth(2).click();
  check('nút Ghi vào vật liệu SketchUp: bật khi đã lưu và có ảnh màu', await page.locator('#rd-mat-writeback').isEnabled());
  await page.locator('#rd-mat-writeback').click();
  const wbCall = await page.evaluate(() => { const c = window.__calls.filter((x) => x.name === 'render_material_writeback').pop(); return c ? JSON.parse(c.args[0]) : null; });
  check('bấm Ghi: gửi Ruby khóa vật liệu và seq', wbCall && wbCall.key === otherKey && wbCall.seq > 0);
  await page.evaluate(({ list, key, seq }) => VGD.onRenderMaterials({ materials: list, settings: { [key]: { template: 'generic' } }, seq: seq,
                                                                      notice: 'Đã ghi vào vật liệu SketchUp "X".' }),
                      { list: matList, key: otherKey, seq: wbCall.seq });
  check('Ruby ghi xong: hiện lời báo, nút tắt (không còn màu / ảnh màu để ghi)',
        (await page.locator('#render-msg').textContent()).includes('Đã ghi vào vật liệu SketchUp') && await page.locator('#rd-mat-writeback').isDisabled());
  // Thư viện CC0 (0.20.0-beta.10): Ruby tìm và tải, giao diện hiện kết quả, ghép ảnh từng đoạn rồi gán như ảnh tự chọn.
  const libCall = (name) => page.evaluate((n) => { const c = window.__calls.filter((x) => x.name === n).pop(); return c ? JSON.parse(c.args[0]) : null; }, name);
  await page.locator('#rd-lib-q').fill('oak');
  await page.locator('#rd-lib-search').click();
  const ls = await libCall('render_library_search');
  check('thư viện: bấm Tìm gửi Ruby nguồn, từ khóa, trang, seq', ls && ls.source === 'polyhaven' && ls.query === 'oak' && ls.page === 0 && ls.seq > 0 &&
        await page.locator('#rd-lib-search').isDisabled());
  await page.evaluate((seq) => VGD.onRenderLibrary({ seq: seq - 1, items: [{ id: 'cu', name: 'Cũ', thumb: '' }], more: false }), ls.seq);
  await page.evaluate((seq) => VGD.onRenderLibrary({ seq: seq, items: [{ id: 'oak', name: 'Oak', thumb: '' }, { id: 'oak2', name: 'Oak 2', thumb: '' }], more: true }), ls.seq);
  check('thư viện: bỏ kết quả cũ (seq lệch), hiện 2 kết quả và nút Xem thêm', (await page.locator('#rd-lib-list li').count()) === 2 &&
        await page.locator('#rd-lib-more').isVisible() && (await page.locator('#rd-lib-status').textContent()).includes('2 kết quả'));
  await page.locator('#rd-lib-list li').first().locator('.rd-lib-use').click();
  const lg = await libCall('render_library_get');
  check('thư viện: bấm Gán gửi Ruby mã vật liệu, nút chờ tải', lg && lg.id === 'oak' && lg.source === 'polyhaven' && lg.seq > ls.seq &&
        (await page.locator('#rd-lib-list li').first().locator('.rd-lib-use').textContent()) === 'Đang tải...');
  const urlLib = 'data:image/png;base64,' + pngBuffer(4, 4, [150, 100, 60]).toString('base64');
  const urlNor = 'data:image/png;base64,' + pngBuffer(4, 4, [128, 128, 255]).toString('base64');
  const savesBefore = await calls(page, 'render_material_save');
  await page.evaluate(({ seq, a, b }) => {
    VGD.onRenderLibraryFile({ seq: seq, index: 0, count: 2, name: 'oak_diff_1k.jpg', data: a.slice(0, 30), done: false });
    VGD.onRenderLibraryFile({ seq: seq, index: 0, count: 2, name: 'oak_diff_1k.jpg', data: a.slice(30), done: true });
    VGD.onRenderLibraryFile({ seq: seq, index: 1, count: 2, name: 'oak_nor_gl_1k.png', data: b, done: true });
  }, { seq: lg.seq, a: urlLib, b: urlNor });
  await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_material_save').length > n, savesBefore, { timeout: 10000 });
  const lsave = await matSave();
  check('thư viện: đủ ảnh thì gán cho vật liệu đang chọn (Màu và Normal theo tên file), báo nguồn CC0',
        lsave.key === otherKey && lsave.settings.maps.color && lsave.settings.maps.normal &&
        (await page.locator('#render-msg').textContent()).includes('Poly Haven, CC0') &&
        (await page.locator('#rd-lib-list li').first().locator('.rd-lib-use').textContent()) === 'Gán');
  await page.locator('#rd-lib-list li').nth(1).locator('.rd-lib-use').click();
  const lg2 = await libCall('render_library_get');
  await page.evaluate((seq) => VGD.onRenderLibraryFile({ seq: seq, error: 'Không tải được vật liệu: HTTP 404.' }), lg2.seq);
  check('thư viện: tải lỗi thì báo lỗi, nút Gán bật lại', (await page.locator('#rd-lib-status').textContent()).includes('HTTP 404') &&
        await page.locator('#rd-lib-list li').nth(1).locator('.rd-lib-use').isEnabled());
  await page.evaluate((list) => VGD.onRenderMaterials({ materials: list, settings: {}, images: [], seq: 99 }), matList);
  mv = (await state(page)).materials;
  check('bỏ hết thiết lập: khung về vật liệu gốc, dọn ảnh không dùng', mv.phys === 0 && mv.images.loaded.length === 0);
  check('thư viện vật liệu mở, nổi trên khung render', await page.locator('#rd-lib').isVisible() &&
        (await page.locator('#rd-libcat-mats').getAttribute('aria-selected')) === 'true' && (await state(page)).panels.lib === 'mats');
  // Yêu thích (0.20.0-beta.35, như D5): đánh sao trong thư viện, lọc Yêu thích, lưu trên máy (Ruby giữ favorites.json).
  const favSave = () => libCall('render_favorites_save');
  const starOf = (list, i) => page.locator(list + ' li').nth(i).locator('.rd-lib-star');
  check('yêu thích: mở thư viện thì xin Ruby danh sách một lần, chưa nhận thì sao tắt',
        (await calls(page, 'render_favorites')) === 1 && await starOf('#rd-lib-list', 0).isDisabled());
  await page.evaluate(() => VGD.onRenderFavorites({ items: [
    { source: 'ambientcg', id: 'Bricks001', name: 'Bricks 001', thumb: '', zip: 'https://ambientcg.com/get?file=Bricks001_1K-JPG.zip' },
    { source: 'polyhaven_hdri', id: 'sky_fav', name: 'Sky Fav', thumb: '' }] }));
  check('yêu thích: nhận danh sách thì sao bật, Oak chưa có sao',
        await starOf('#rd-lib-list', 0).isEnabled() && (await starOf('#rd-lib-list', 0).getAttribute('aria-pressed')) === 'false');
  await starOf('#rd-lib-list', 0).click();
  let fsave = await favSave();
  check('bấm sao: lưu cả danh sách, thêm Oak (nguồn polyhaven), sao sáng',
        fsave && fsave.items.length === 3 && fsave.items.some((i) => i.source === 'polyhaven' && i.id === 'oak' && i.name === 'Oak') &&
        fsave.items.some((i) => i.id === 'Bricks001' && i.zip) && (await starOf('#rd-lib-list', 0).getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-lib-fav').click();
  check('lọc Yêu thích: chỉ hiện vật liệu đã đánh sao (cả nguồn khác), ẩn Xem thêm',
        (await page.locator('#rd-lib-list .rd-lib-name').allTextContents()).join('|') === 'Bricks 001|Oak' &&
        await page.locator('#rd-lib-more').isHidden() && (await page.locator('#rd-lib-fav').getAttribute('aria-pressed')) === 'true' &&
        (await page.locator('#rd-lib-status').textContent()).includes('2 mục yêu thích'));
  const nGet = await calls(page, 'render_library_get');
  await page.locator('#rd-lib-list li').first().locator('.rd-lib-use').click();
  const fget = await libCall('render_library_get');
  check('Gán từ Yêu thích: tải theo nguồn của mục (ambientCG, địa chỉ tải đã lưu)',
        (await calls(page, 'render_library_get')) === nGet + 1 && fget.source === 'ambientcg' && fget.id === 'Bricks001' && fget.zip.includes('Bricks001'));
  await page.evaluate((seq) => VGD.onRenderLibraryFile({ seq: seq, error: 'Không tải được vật liệu: thử.' }), fget.seq);
  await starOf('#rd-lib-list', 1).click();
  fsave = await favSave();
  check('bỏ sao trong Yêu thích: bỏ khỏi danh sách và lưu lại',
        fsave.items.length === 2 && !fsave.items.some((i) => i.id === 'oak') && (await page.locator('#rd-lib-list li').count()) === 1);
  await page.locator('#rd-lib-fav').click();
  check('tắt lọc: về kết quả tìm, Xem thêm hiện lại', (await page.locator('#rd-lib-list li').count()) === 2 && await page.locator('#rd-lib-more').isVisible());
  await page.locator('#rd-libcat-hdri').click();
  await page.locator('#rd-hdri-fav').click();
  check('HDRI: lọc Yêu thích chỉ hiện HDRI đã đánh sao',
        (await page.locator('#rd-hdri-list .rd-lib-name').allTextContents()).join('|') === 'Sky Fav' &&
        (await page.locator('#rd-hdri-list .rd-lib-star').first().getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-hdri-fav').click();
  await page.locator('#rd-libcat-assets').click();
  await page.locator('#rd-asset-fav').click();
  check('Mô hình: chưa đánh sao thì báo chưa có mục yêu thích', (await page.locator('#rd-asset-list li').count()) === 0 &&
        (await page.locator('#rd-asset-status').textContent()).includes('Chưa có mục yêu thích'));
  await page.locator('#rd-asset-fav').click();
  await page.locator('#rd-libcat-mats').click();
  await page.evaluate(() => VGD.onRenderFavorites({ error: 'Không lưu được mục yêu thích: đĩa đầy.' }));
  check('lưu lỗi: báo lỗi', (await page.locator('#render-msg').textContent()).includes('Không lưu được mục yêu thích'));
  await page.locator('#rd-lib-close').click();
  await page.locator('#rd-lib-btn').click();
  check('đóng mở lại thư viện: không xin lại danh sách', await page.locator('#rd-lib').isVisible() && (await calls(page, 'render_favorites')) === 1);
  // Lỗi beta.26: cửa sổ 1200 px mở đủ cột trái, thư viện, cột phải thì khung render chỉ còn khoảng 400 px.
  // Thư viện nổi trên khung (như D5), không chiếm chỗ của khung.
  const outWasOpen = await page.locator('#rd-out').isVisible();
  if (!outWasOpen) await page.locator('#rd-mode-image').click();
  const lay = await page.evaluate(() => {
    const box = (id) => document.getElementById(id).getBoundingClientRect();
    const pick = box('rd-pick-mat');
    const hit = document.elementFromPoint(pick.left + pick.width / 2, pick.top + pick.height / 2);
    const stats = box('render-stats');
    return { win: window.innerWidth, view: box('rd-view').width, viewLeft: box('rd-view').left, viewRight: box('rd-view').right,
      lib: box('rd-lib'), left: !document.getElementById('rd-left').hidden, side: !document.getElementById('rd-side').hidden,
      out: !document.getElementById('rd-out').hidden, pickFree: !!(hit && hit.closest('#rd-pick-mat')),
      statsFree: stats.width === 0 || stats.left >= box('rd-lib').right - 1 };
  });
  check('cửa sổ 1200 px, mở cột trái, thư viện, cột phải, bảng xuất: khung render rộng ít nhất 600 px (lỗi beta.26: ~400 px)' +
        ' [khung ' + Math.round(lay.view) + ' px]',
        lay.win === 1200 && lay.left && lay.side && lay.out && lay.view >= 600);
  check('thư viện nổi trên khung, không che nút Chọn vật liệu và bảng thông số',
        lay.lib.left >= lay.viewLeft - 1 && lay.lib.right <= lay.viewRight + 1 && lay.pickFree && lay.statsFree);
  if (!outWasOpen) await page.locator('#rd-mode-image').click();
  await page.locator('#rd-lib-close').click();
  check('đóng thư viện: ẩn cột thư viện', await page.locator('#rd-lib').isHidden() && (await state(page)).panels.lib === null);
  check('đóng hay mở thư viện, khung render rộng như nhau', Math.abs((await page.evaluate(() => document.getElementById('rd-view').getBoundingClientRect().width)) - lay.view) < 1);
  // ---- Bảng xuất như D5 2.9 (0.20.0-beta.55): bấm Ảnh / Video thì thiết lập xuất là tab Xuất ở cột phải, khung render không
  // bị đẩy lên; Video có dải góc nhìn ở dưới khung.
  const viewBox = () => page.evaluate(() => {
    const r = document.getElementById('rd-view').getBoundingClientRect();
    return { w: r.width, h: r.height, bottom: r.bottom };
  });
  const vb0 = await viewBox();
  await page.locator('#rd-mode-image').click();
  const vb1 = await viewBox();
  check('bấm Ảnh: thiết lập xuất ở tab Xuất ảnh của cột phải, khung render giữ nguyên cỡ',
        await page.locator('#rd-side #rd-out').isVisible() && (await page.locator('#rd-tab-out').textContent()).trim() === 'Xuất ảnh' &&
        (await page.locator('#rd-tab-out').getAttribute('aria-selected')) === 'true' && await page.locator('#rd-out-strip').isHidden() &&
        Math.abs(vb1.h - vb0.h) < 1 && Math.abs(vb1.w - vb0.w) < 1, JSON.stringify([vb0, vb1]));
  await page.locator('#rd-tab-env').click();
  check('đang ở chế độ Ảnh, bấm tab Môi trường: xem Môi trường, vẫn giữ chế độ Ảnh và tab Xuất ảnh',
        await page.locator('#rd-pane-env').isVisible() && await page.locator('#rd-out').isHidden() && (await state(page)).panels.out === 'image' &&
        await page.locator('#rd-tab-out').isVisible());
  await page.locator('#rd-mode-video').click();
  const vb2 = await viewBox();
  const stripBox = await page.locator('#rd-out-strip').boundingBox();
  check('bấm Video: tab Xuất video, dải góc nhìn dưới khung, khung chỉ thấp đi bằng dải',
        (await page.locator('#rd-tab-out').textContent()).trim() === 'Xuất video' && await page.locator('#rd-out').isVisible() &&
        await page.locator('#rd-out-card-video').isVisible() && stripBox && stripBox.y >= vb2.bottom - 1 &&
        vb0.h - vb2.h > 0 && vb0.h - vb2.h <= stripBox.height + 10 && Math.abs(vb2.w - vb0.w) < 1, JSON.stringify([vb0, vb2, stripBox]));
  await page.locator('#rd-mode-video').click();
  check('tắt Video: ẩn tab Xuất, về tab Môi trường, khung về cỡ cũ', await page.locator('#rd-tab-out').isHidden() &&
        (await state(page)).panels.out === null && (await state(page)).panels.tab === 'env' && Math.abs((await viewBox()).h - vb0.h) < 1);
  // ---- Giao diện theo D5 2.9 (0.20.0-beta.57, cách A): nút 360° riêng, cột trái chia tab Scene / Đối tượng, nút Thiết lập
  // theo Scene, tab Hiệu ứng xếp như D5 với nhóm gập được, dòng gợi ý phím dưới khung, tab Thuộc tính chỉ hiện khi đang chọn.
  const panelsSaved = () => page.evaluate(() => JSON.parse(localStorage.getItem('vgd.render.renderpanels')) || {});
  await page.locator('#rd-mode-pano').click();
  check('bấm 360°: tab Xuất 360°, có thẻ 360° và Cỡ ảnh, không có ảnh kênh, nút Xuất ảnh thường, khung chụp',
        (await page.locator('#rd-tab-out').textContent()).trim() === 'Xuất 360°' && (await state(page)).panels.out === 'pano' &&
        await page.locator('#rd-out-card-pano').isVisible() && await page.locator('#rd-out-size').isVisible() &&
        await page.locator('#rd-out-card-channels').isHidden() && await page.locator('#rd-out-image').isHidden() &&
        await page.locator('#rd-out-card-video').isHidden() && await page.locator('#rd-out-strip').isHidden() &&
        (await page.locator('#rd-mode-pano').getAttribute('aria-pressed')) === 'true' &&
        (await page.locator('#rd-mode-image').getAttribute('aria-pressed')) === 'false');
  await page.locator('#rd-mode-image').click();
  check('từ 360° bấm Ảnh: tab Xuất ảnh, thẻ 360° ẩn, nút Xuất ảnh hiện', (await page.locator('#rd-tab-out').textContent()).trim() === 'Xuất ảnh' &&
        await page.locator('#rd-out-card-pano').isHidden() && await page.locator('#rd-out-image').isVisible());
  await page.locator('#rd-mode-image').click();
  check('bấm Ảnh lần nữa: đóng tab Xuất', (await state(page)).panels.out === null && await page.locator('#rd-tab-out').isHidden());
  const tipImage = await page.locator('#rd-mode-image').getAttribute('title');
  check('chú thích nút Ảnh nói đúng chỗ (tab Xuất ảnh, cột phải), không còn "dưới khung"', tipImage.includes('cột phải') && !tipImage.includes('dưới khung'), tipImage);
  await page.locator('#rd-ltab-objects').click();
  check('cột trái: bấm tab Đối tượng thì hiện đèn, vùng rải; ẩn danh sách Scene; nhớ', await page.locator('#rd-pane-objects').isVisible() &&
        await page.locator('#rd-pane-views').isHidden() && (await state(page)).panels.ltab === 'objects' && (await panelsSaved()).ltab === 'objects');
  await page.locator('#rd-ltab-views').click();
  check('cột trái: bấm tab Scene thì về danh sách Scene, nhớ', await page.locator('#rd-pane-views').isVisible() &&
        (await state(page)).panels.ltab === 'views' && (await panelsSaved()).ltab === 'views');
  // Test ở trên đã bấm Bay giữa các Scene (reveal tự mở thẻ): thẻ đang mở thì bấm nút để đóng trước.
  check('lúc mở Render, thẻ Thiết lập theo Scene đóng sẵn', firstSceneSetHidden);
  if (await page.locator('#rd-scene-set').isVisible()) await page.locator('#rd-scene-set-btn').click();
  check('Thiết lập theo Scene gói trong nút: bấm nút khi đang mở thì đóng', await page.locator('#rd-scene-set').isHidden() &&
        (await page.locator('#rd-scene-set-btn').getAttribute('aria-expanded')) === 'false');
  await page.locator('#rd-scene-set-btn').click();
  check('bấm Thiết lập: mở hai nút gạt Lưu riêng từng Scene, Bay giữa các Scene', await page.locator('#rd-scene-set').isVisible() &&
        await page.locator('#rd-look-separate').isVisible() && await page.locator('#rd-view-fly').isVisible() &&
        (await page.locator('#rd-scene-set-btn').getAttribute('aria-expanded')) === 'true');
  await page.locator('#rd-scene-set-btn').click();
  check('bấm Thiết lập lần nữa: đóng', await page.locator('#rd-scene-set').isHidden());
  await page.locator('#rd-tab-post').click();
  const postOrder = await page.evaluate(() => Array.from(document.querySelectorAll('#rd-pane-post .rd-fold, #rd-pane-post .rd-post-adv'))
    .map((n) => (n.classList.contains('rd-post-adv') ? 'adv' : n.id.replace('rd-card-', ''))));
  check('tab Hiệu ứng xếp như D5: Phơi sáng, Chỉnh màu, Bloom, Lóa, Tối viền, Lệch màu, rồi nhóm Nâng cao (AO, ánh sáng dội, phản chiếu, SMAA)',
        postOrder.join() === 'exposure,grade,bloom,flare,vignette,chroma,adv,ao,bounce,ssr,smaa', postOrder.join());
  let fo = (await state(page)).panels.folds;
  check('nhóm có nút gạt đang tắt thì gập lại; nhóm không có nút gạt mở; nút gạt vẫn ở dòng tiêu đề',
        fo.exposure && fo.grade && !fo.bloom && !fo.ao && await page.locator('#rd-bloom-on').isVisible() &&
        await page.locator('#rd-fold-body-bloom').isHidden(), JSON.stringify(fo));
  await page.locator('#rd-fold-grade').click();
  fo = (await state(page)).panels.folds;
  check('bấm tiêu đề Chỉnh màu: gập lại, nhớ', !fo.grade && (await page.locator('#rd-fold-grade').getAttribute('aria-expanded')) === 'false' &&
        (await panelsSaved()).folds.grade === false);
  await page.locator('#rd-fold-bloom').click();
  check('bấm tiêu đề Bloom (đang tắt): mở ra xem thông số, nút gạt vẫn tắt', (await state(page)).panels.folds.bloom &&
        await page.locator('#rd-fold-body-bloom').isVisible() && (await page.locator('#rd-bloom-on').getAttribute('aria-checked')) === 'false');
  await page.locator('#rd-fold-grade').click();
  await page.locator('#rd-fold-bloom').click();
  check('bấm lại: Chỉnh màu mở, Bloom gập', (await state(page)).panels.folds.grade && !(await state(page)).panels.folds.bloom);
  await page.locator('#rd-tab-env').click();
  const hint0 = (await state(page)).panels.hint;
  check('dòng gợi ý phím dưới khung: mặc định hiện cách dùng chuột, phím bay', (hint0 || '').startsWith('Kéo trái: xoay') &&
        await page.locator('#rd-keyhint').isVisible(), hint0);
  await page.locator('#rd-nav-walk').click();
  await page.waitForTimeout(100);
  check('chế độ Đi bộ: gợi ý đổi theo (W A S D, Alt + V về Tự do)', ((await state(page)).panels.hint || '').startsWith('Đi bộ:'), (await state(page)).panels.hint);
  await page.locator('#rd-nav-free').click();
  await page.locator('#rd-hint-btn').click();
  await page.waitForTimeout(100);
  check('Menu > Gợi ý phím: tắt thì ẩn dòng gợi ý, nhớ', (await state(page)).panels.hint === null && await page.locator('#rd-keyhint').isHidden() &&
        (await page.locator('#rd-hint-btn').getAttribute('aria-pressed')) === 'false' && (await panelsSaved()).hint === false);
  await page.locator('#rd-hint-btn').click();
  await page.waitForTimeout(100);
  check('bật lại Gợi ý phím: hiện lại', ((await state(page)).panels.hint || '').startsWith('Kéo trái'));
  await page.evaluate(() => document.body.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true })));
  // ---- Kéo mép để đổi cỡ (0.20.0-beta.55, như thanh tray): cột trái, cột phải, thanh trên, dải video, thư viện; nhớ cho lần mở
  // sau; bấm đúp mép về cỡ mặc định.
  const sizes = async () => (await state(page)).panels.sizes;
  const savedSizes = () => page.evaluate(() => (JSON.parse(localStorage.getItem('vgd.render.renderpanels')) || {}).sizes || {});
  const drag = async (sel, dx, dy) => {
    const b = await page.locator(sel).boundingBox();
    const x = b.x + b.width / 2;
    const y = b.y + b.height / 2;
    await page.mouse.move(x, y);
    await page.mouse.down();
    await page.mouse.move(x + dx / 2, y + dy / 2);
    await page.mouse.move(x + dx, y + dy);
    await page.mouse.up();
  };
  const sz0 = await sizes();
  check('cỡ mặc định: cột trái 220, cột phải 260, thanh trên 36, dải video 104, thư viện 310', sz0 && sz0.left === 220 && sz0.side === 260 &&
        sz0.bar === 36 && sz0.strip === 104 && sz0.lib === 310, JSON.stringify(sz0));
  await drag('#rd-split-left', 80, 0);
  let sz1 = await sizes();
  check('kéo mép cột trái sang phải 80 px: cột rộng thêm 80, khung render hẹp đi 80, nhớ',
        Math.abs(sz1.left - sz0.left - 80) <= 2 && Math.abs((await viewBox()).w - (vb0.w - (sz1.left - sz0.left))) <= 2 &&
        (await savedSizes()).left === sz1.left, JSON.stringify([sz0, sz1]));
  await drag('#rd-split-side', -60, 0);
  sz1 = await sizes();
  check('kéo mép cột phải sang trái 60 px: cột phải rộng thêm 60, nhớ', Math.abs(sz1.side - sz0.side - 60) <= 2 && (await savedSizes()).side === sz1.side,
        JSON.stringify(sz1));
  await drag('#rd-split-left', 2000, 0);
  check('kéo quá xa: cột trái dừng ở cỡ lớn nhất (480), khung render còn ít nhất 320 px', (await sizes()).left <= 480 && (await viewBox()).w >= 320,
        JSON.stringify([await sizes(), await viewBox()]));
  await drag('#rd-split-left', -2000, 0);
  check('kéo ngược quá xa: cột trái dừng ở cỡ nhỏ nhất (160)', (await sizes()).left === 160);
  // Mở cửa sổ lần sau (cùng máy): cỡ đã kéo được dùng lại.
  // Trang mở bằng browser.newPage không mở thêm trang cùng ngữ cảnh được: ngữ cảnh mới, chép localStorage sang.
  const stored = await page.evaluate(() => JSON.stringify(Object.assign({}, localStorage)));
  const ctx2 = await browser.newContext({ viewport: { width: 1200, height: 780 } });
  const page2 = await ctx2.newPage();
  await page2.addInitScript((data) => {
    window.sketchup = new Proxy({}, { get: () => () => {} });
    const items = JSON.parse(data);
    Object.keys(items).forEach((key) => localStorage.setItem(key, items[key]));
  }, stored);
  await page2.goto(dialog);
  await page2.waitForFunction(() => VGD.__render().state !== null);
  const sz2 = await page2.evaluate(() => VGD.__render().state.panels.sizes);
  await ctx2.close();
  check('mở lại cửa sổ: cột trái, cột phải giữ cỡ đã kéo', sz2.left === 160 && sz2.side === sz1.side, JSON.stringify(sz2));
  await page.locator('#rd-split-left').dblclick();
  await page.locator('#rd-split-side').dblclick();
  check('bấm đúp mép cột: về cỡ mặc định', (await sizes()).left === sz0.left && (await sizes()).side === sz0.side &&
        Math.abs((await viewBox()).w - vb0.w) < 1);
  await drag('#rd-split-bar', 0, 14);
  sz1 = await sizes();
  const barFont = await page.evaluate(() => parseFloat(getComputedStyle(document.getElementById('render-refresh')).fontSize));
  check('kéo mép dưới thanh trên xuống 14 px: thanh cao thêm 14, nút to hơn, nhớ', Math.abs(sz1.bar - sz0.bar - 14) <= 2 &&
        (await page.locator('.rd-bar').boundingBox()).height >= sz1.bar - 1 && barFont > 12 && (await savedSizes()).bar === sz1.bar,
        JSON.stringify([sz1, barFont]));
  await page.locator('#rd-split-bar').dblclick();
  check('bấm đúp: thanh trên về cao mặc định', (await sizes()).bar === sz0.bar);
  await page.locator('#rd-mode-video').click();
  const stripH = (await page.locator('#rd-out-strip').boundingBox()).height;
  await drag('#rd-split-strip', 0, -40);
  sz1 = await sizes();
  check('Video: kéo mép trên dải góc nhìn lên 40 px: dải cao thêm 40, khung thấp đi, nhớ',
        Math.abs(sz1.strip - sz0.strip - 40) <= 2 && Math.abs((await page.locator('#rd-out-strip').boundingBox()).height - stripH - 40) <= 3 &&
        (await savedSizes()).strip === sz1.strip, JSON.stringify(sz1));
  await page.locator('#rd-split-strip').dblclick();
  await page.locator('#rd-mode-video').click();
  check('chế độ Ảnh / tắt Video: không có mép kéo của dải video', await page.locator('#rd-split-strip').isHidden());
  await page.locator('#rd-lib-btn').click();
  await drag('#rd-split-lib', 60, 0);
  sz1 = await sizes();
  check('thư viện: kéo mép phải ra 60 px: rộng thêm 60, nhớ', Math.abs(sz1.lib - sz0.lib - 60) <= 2 &&
        Math.abs((await page.locator('#rd-lib').boundingBox()).width - sz1.lib) <= 1 && (await savedSizes()).lib === sz1.lib, JSON.stringify(sz1));
  await page.locator('#rd-split-lib').dblclick();
  await page.locator('#rd-lib-close').click();
  await page.locator('#rd-left-btn').click();
  check('ẩn cột trái: ẩn luôn mép kéo của nó', await page.locator('#rd-left').isHidden() && await page.locator('#rd-split-left').isHidden());
  await page.locator('#rd-left-btn').click();
  if (await page.locator('#rd-menu').isVisible()) await page.locator('#rd-menu-btn').click();
  await page.locator('#rd-tab-env').click();
  await page.locator('#render-fit').click();
  const box = await page.locator('#render-canvas').boundingBox();
  // Mẫu có nhiều mặt chưa gán vật liệu: dò lưới (tia như khi bấm, hook pickInfo) tìm điểm trúng mặt có vật liệu, rồi bấm thật.
  const spot = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.first.length && info.first[0].key) return { x: x, y: y, key: info.first[0].key };
      }
    }
    return null;
  }, box);
  if (spot) await page.mouse.click(spot.x, spot.y);
  mv = (await state(page)).materials;
  check('bấm lên vật thể (Chọn vật liệu): mở tab Thuộc tính, chọn đúng vật liệu dưới con trỏ', !!spot && mv.tab && mv.selected === spot.key);
  if (!spot) console.log('  chẩn đoán ống hút màu: không điểm nào trên lưới 23 x 23 trúng mặt có vật liệu');
  await page.mouse.move(box.x + 100, box.y + 100);
  await page.mouse.down();
  await page.mouse.move(box.x + 200, box.y + 140, { steps: 5 });
  await page.mouse.up();
  check('kéo chuột trái trên khung: không đổi vật liệu đang chọn', (await state(page)).materials.selected === mv.selected);
  // Bấm đúp chuột trái lên vật (từ 0.20.0-beta.46): camera phóng tới, đối tượng ngoài cùng đó vừa khung, giữ hướng nhìn.
  const dbl = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.first.length && typeof info.first[0].pid === 'number') return { x: x, y: y, pid: info.first[0].pid };
      }
    }
    return null;
  }, box);
  const dblNav = (await state(page)).nav;
  if (dbl) await page.mouse.dblclick(dbl.x, dbl.y);
  await page.waitForTimeout(100);
  st = await state(page);
  const fc = st.focus;
  const camDist = fc ? Math.hypot(st.camera.position[0] - fc.center[0], st.camera.position[1] - fc.center[1], st.camera.position[2] - fc.center[2]) : 0;
  const tgtErr = fc ? Math.hypot(st.camera.target[0] - fc.center[0], st.camera.target[1] - fc.center[1], st.camera.target[2] - fc.center[2]) : 1;
  const half = fc ? Math.min(st.camera.fov / 2, Math.atan(Math.tan(st.camera.fov * Math.PI / 360) * st.camera.aspect) * 180 / Math.PI) : 1;
  check('bấm đúp chuột trái lên vật: phóng tới đối tượng đó, tâm ở giữa khung, cả đối tượng vừa khung, giữ hướng nhìn',
        !!dbl && !!fc && fc.pid === dbl.pid && tgtErr < 0.01 && Math.abs(camDist - fc.radius / Math.sin(half * Math.PI / 180)) < camDist * 0.02 &&
        Math.abs(Math.sin(st.nav.yaw - dblNav.yaw)) < 1e-6 && Math.cos(st.nav.yaw - dblNav.yaw) > 0 && Math.abs(st.nav.pitch - dblNav.pitch) < 1e-6,
        JSON.stringify({ dbl, fc, camDist, half }));
  const skySpot = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && !info.first.length) return { x: x, y: y };
      }
    }
    return null;
  }, box);
  const camSky = (await state(page)).camera;
  if (skySpot) await page.mouse.dblclick(skySpot.x, skySpot.y);
  await page.waitForTimeout(100);
  check('bấm đúp chỗ trống: camera đứng yên', !!skySpot && dist((await state(page)).camera.position, camSky.position) < 1e-9);
  // Camera đang sát một đối tượng: Vừa khung lại để các phần sau thấy cả model.
  await page.locator('#render-fit').click();

  // ---- Chọn đối tượng SketchUp (0.20.0-beta.31): công cụ Chọn đối tượng, bấm lên nhóm / component ngoài cùng.
  const lastObj = (name) => page.evaluate((n) => { const c = window.__calls.filter((x) => x.name === n).pop(); return c ? JSON.parse(c.args[0]) : null; }, name);
  const objSpot = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.first.length && info.first[0].instanced && typeof info.first[0].pid === 'number') {
          return { x: x, y: y, pid: info.first[0].pid };
        }
      }
    }
    return null;
  }, box);
  const voidSpot = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.hits === 0) return { x: x, y: y };
      }
    }
    return null;
  }, box);
  await page.locator('#rd-pick-model').click();
  if (objSpot) await page.mouse.click(objSpot.x, objSpot.y);
  let ov = await state(page);
  const vol = (bx) => (bx[1][0] - bx[0][0]) * (bx[1][1] - bx[0][1]) * (bx[1][2] - bx[0][2]);
  check('Chọn đối tượng, bấm lên ghế (bản trong InstancedMesh): chọn đúng đối tượng ngoài cùng, mở Thuộc tính, xin Ruby thông tin',
        !!objSpot && ov.picked.pid === objSpot.pid && ov.panels.props === 'object' && await page.locator('#rd-props-object').isVisible() &&
        (await lastObj('render_object_info')).pid === objSpot.pid && (await page.locator('#rd-obj-msg').textContent()).includes('Đang đọc'),
        JSON.stringify({ objSpot, picked: ov.picked }));
  check('khung viền quanh đúng một ghế (nhỏ hơn cả model nhiều)', !!ov.picked.box && vol(ov.picked.box) > 0 && vol(ov.picked.box) < vol(ov.bounds) / 50,
        JSON.stringify(ov.picked.box));
  await page.evaluate((pid) => VGD.onRenderObject({ pid: pid, name: 'Ghế 3', kind: 'component', definition: 'Ghế', tag: '', material: '',
    size: [457, 508, 559], copies: 14 }), objSpot ? objSpot.pid : -1);
  const objText = await page.locator('#rd-obj-info').textContent();
  check('Ruby trả thông tin: tên, loại, tag, kích thước mm, số bản', (await page.locator('#rd-obj-name').textContent()) === 'Ghế 3' &&
        objText.includes('Component') && objText.includes('Không có tag') && objText.includes('457 × 508 × 559 mm') && objText.includes('14') &&
        await page.locator('#rd-obj-select').isVisible() && await page.locator('#rd-obj-msg').isHidden(), objText);
  await page.evaluate((pid) => VGD.onRenderObject({ pid: pid + 7, name: 'Bàn', kind: 'group', definition: 'Bàn', tag: '', material: '', size: [1, 1, 1], copies: 1 }),
    objSpot ? objSpot.pid : -1);
  check('trả lời cho lần chọn khác: bỏ qua', (await page.locator('#rd-obj-name').textContent()) === 'Ghế 3');
  await page.locator('#rd-obj-select').click();
  check('Chọn trong SketchUp: gửi Ruby pid của đối tượng', objSpot && (await lastObj('render_object_select')).pid === objSpot.pid);
  await page.evaluate((pid) => VGD.onRenderObject({ pid: pid, name: 'Ghế 3', kind: 'component', definition: 'Ghế', tag: '', material: '',
    size: [457, 508, 559], copies: 14, selected: true }), objSpot ? objSpot.pid : -1);
  check('Ruby đã chọn: báo đã chọn trong SketchUp', (await page.locator('#rd-obj-msg').textContent()) === 'Đã chọn trong SketchUp.');
  await page.evaluate((pid) => VGD.onRenderObject({ pid: pid, error: 'Đang sửa bên trong một nhóm: bấm Esc trong SketchUp để ra ngoài rồi chọn lại.' }),
    objSpot ? objSpot.pid : -1);
  check('Ruby báo lỗi: hiện lỗi, vẫn giữ thông tin', (await page.locator('#rd-obj-msg').textContent()).includes('Esc') &&
        (await page.locator('#rd-obj-msg').getAttribute('class')).includes('rd-obj-error') && await page.locator('#rd-obj-edit').isVisible());
  await page.locator('#rd-pick-mat').click();
  check('Chọn vật liệu: ẩn khung viền, vẫn nhớ đối tượng', (await state(page)).picked.box === null && (await state(page)).picked.pid === objSpot.pid);
  await page.locator('#rd-pick-model').click();
  check('Chọn đối tượng lại: hiện lại khung viền', !!(await state(page)).picked.box);
  // Phím Z (D5): phóng tới đối tượng đang chọn; I hút vật liệu, G chọn đối tượng; F9 ẩn / hiện mọi bảng; F2 khung xem nhẹ.
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('z');
  st = await state(page);
  check('Z: phóng tới đối tượng đang chọn (tâm giữa khung)', !!st.focus && st.focus.pid === objSpot.pid &&
        Math.hypot(st.camera.target[0] - st.focus.center[0], st.camera.target[1] - st.focus.center[1], st.camera.target[2] - st.focus.center[2]) < 0.01,
        JSON.stringify(st.focus));
  await page.keyboard.press('i');
  check('I: chuyển sang Chọn vật liệu', (await state(page)).panels.pick === 'mat');
  await page.keyboard.press('g');
  check('G: chuyển sang Chọn đối tượng', (await state(page)).panels.pick === 'model');
  const vwz0 = (await page.locator('#rd-view').boundingBox()).width;
  await page.keyboard.press('F9');
  st = await state(page);
  check('F9: ẩn mọi bảng (cột trái, cột phải, nút trên khung), khung render rộng ra', !st.panels.left && !st.panels.side && !st.panels.ov &&
        (await page.locator('#rd-view').boundingBox()).width > vwz0 + 100);
  await page.keyboard.press('F9');
  st = await state(page);
  check('F9 lần nữa: hiện lại như cũ', st.panels.left && st.panels.side && st.panels.ov && Math.abs((await page.locator('#rd-view').boundingBox()).width - vwz0) < 1);
  const qz0 = (await state(page)).quality.level;
  await page.keyboard.press('F2');
  const qz1 = (await state(page)).quality.level;
  await page.keyboard.press('F2');
  check('F2: khung xem nhẹ (mức Thấp), bấm lại về mức cũ', qz1 === 'low' && (await state(page)).quality.level === qz0 && qz0 !== 'low', qz0 + ' / ' + qz1);
  await page.locator('#render-fit').click();
  if (voidSpot) await page.mouse.click(voidSpot.x, voidSpot.y);
  ov = await state(page);
  // Từ 0.20.0-beta.57 (như D5): bỏ chọn thì tab Thuộc tính ẩn, cột phải về tab trước đó.
  check('bấm chỗ trống: bỏ chọn, ẩn khung viền, ẩn tab Thuộc tính', !!voidSpot && ov.picked.pid === null && ov.picked.box === null &&
        await page.locator('#rd-tab-props').isHidden() && ov.panels.tab !== 'props', JSON.stringify(ov.panels));
  await page.locator('#rd-pick-mat').click();
  if (spot) await page.mouse.click(spot.x, spot.y);
  check('về Chọn vật liệu: bấm lên vật thể lại mở Thuộc tính vật liệu', (await state(page)).panels.props === 'mat' && await page.locator('#rd-props-mat').isVisible());

  // ---- Môi trường (0.20.0-beta.12): mặt trời theo ngày giờ và vị trí của model.
  await page.locator('#rd-tab-env').click();
  check('tab Môi trường: mở bảng, xin Ruby một lần (lúc mở cửa sổ, kể cả khi mở bảng Camera)', await page.locator('#rd-pane-env').isVisible() && (await calls(page, 'render_env')) === 1);
  const geo = { lat: 21.03, lon: 105.85, tz: 7, north: 0, city: 'Hà Nội', country: 'Việt Nam', located: true };
  const skpDir = await page.evaluate(() => VGDRenderEnv.sunVector(40, 135, 0));
  await page.evaluate((d) => VGD.onRenderEnv({ settings: { sun: { follow: true } }, geo: d.geo, sketchup: { month: 3, day: 4, hour: 9.5, direction: d.dir } }),
    { geo: geo, dir: skpDir });
  let ev = (await state(page)).env;
  check('Theo SketchUp: mặt trời theo hướng SketchUp, hiện ngày giờ và vị trí', ev.loaded && Math.abs(ev.sun.elevation - 40) < 1e-6 &&
        Math.abs(ev.dir[1] - Math.sin(40 * Math.PI / 180)) < 1e-6 && ev.sunVisible &&
        (await page.locator('#rd-sun-info').textContent()).includes('Đông Nam') &&
        (await page.locator('#rd-sun-info').textContent()).includes('4/3 lúc 09:30') &&
        (await page.locator('#rd-geo-info').textContent()).includes('Hà Nội') &&
        (await page.locator('#rd-sun-follow').getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-sun-hour-num').fill('18:30');
  await page.locator('#rd-sun-hour-num').press('Enter');
  const envSave = await page.evaluate(() => { const c = window.__calls.filter((x) => x.name === 'render_env_save').pop(); return c ? JSON.parse(c.args[0]) : null; });
  ev = (await state(page)).env;
  check('gõ giờ 18:30: chuyển Tự chỉnh từ ngày đang thấy, lưu một lần', !!envSave && envSave.settings.sun.follow === false &&
        envSave.settings.sun.hour === 18.5 && envSave.settings.sun.month === 3 && envSave.settings.sun.day === 4 &&
        (await calls(page, 'render_env_save')) === 1 && (await page.locator('#rd-sun-custom').getAttribute('aria-pressed')) === 'true');
  check('Hà Nội 4/3 lúc 18:30: mặt trời đã lặn, tắt đèn mặt trời, ánh sáng nền yếu', !ev.sunVisible && ev.sun.elevation < 0 &&
        ev.ambient < 0.5 && (await page.locator('#rd-sun-info').textContent()).includes('đã lặn'));
  await page.evaluate((d) => VGD.onRenderEnv({ settings: { sun: { follow: true } }, geo: d, sketchup: null, seq: 0 }), geo);
  check('bản cũ của Ruby (seq nhỏ hơn) không ghi đè bản đang lưu', (await state(page)).env.settings.sun.follow === false);
  await page.evaluate((d) => VGD.onRenderEnv({ settings: { sun: { follow: false, month: 6, day: 21, hour: 12, intensity: 1 } }, geo: d.geo, sketchup: null, seq: d.seq }),
    { geo: geo, seq: envSave ? envSave.seq : -1 });
  ev = (await state(page)).env;
  check('Ruby xác nhận: theo bản trong model (trưa hè, mặt trời gần đỉnh đầu)', ev.pending === null && ev.sun.elevation > 80 && ev.sunVisible &&
        ev.sunIntensity === 2.5);
  await page.locator('#rd-sun-follow').click();
  check('bấm Theo SketchUp: lưu follow', (await page.evaluate(() => JSON.parse(window.__calls.filter((x) => x.name === 'render_env_save').pop().args[0]).settings.sun.follow)) === true);

  // ---- Bầu trời và sương mù (0.20.0-beta.13): trời dựng sẵn, ảnh HDRI (file, thư viện, lấy lại từ model), sương mù.
  const last = (name) => page.evaluate((n) => { const c = window.__calls.filter((x) => x.name === n).pop(); return c ? JSON.parse(c.args[0]) : null; }, name);
  await page.locator('#rd-sky-modes button[data-sky="clear"]').click();
  await page.waitForTimeout(300);
  ev = (await state(page)).env;
  check('Trời quang: lưu, dựng bầu trời làm môi trường và nền', (await last('render_env_save')).settings.sky.mode === 'clear' &&
        ev.sky.envIsSky && ev.sky.key.startsWith('clear|') && ev.sky.background === 'texture' &&
        (await page.locator('#rd-sky-modes button[data-sky="clear"]').getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-sky-modes button[data-sky="overcast"]').click();
  await page.waitForTimeout(300);
  ev = (await state(page)).env;
  check('U ám: nắng yếu, bóng mềm, dựng lại bầu trời', ev.sky.key.startsWith('overcast|') && ev.sky.shadowRadius === 10 && ev.sunIntensity < 1);
  let saves = await calls(page, 'render_env_save');
  await page.locator('#rd-sky-modes button[data-sky="hdri"]').click();
  check('Ảnh HDRI khi chưa có ảnh: chỉ nhắc chọn ảnh, không lưu', (await calls(page, 'render_env_save')) === saves &&
        (await page.locator('#rd-sky-hint').textContent()).includes('.hdr'));
  // Ảnh .hdr nhỏ hợp lệ (Radiance, 4 x 2 điểm ảnh, không nén).
  const hdrBytes = Buffer.concat([Buffer.from('#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 2 +X 4\n', 'latin1'), Buffer.from(new Array(8).fill([128, 128, 160, 129]).flat())]);
  await page.locator('#rd-hdri-file').setInputFiles({ name: 'studio.hdr', mimeType: 'application/octet-stream', buffer: hdrBytes });
  await page.waitForFunction(() => { const h = VGDRender.debug().env.hdri; return h.textures.length + h.failed.length > 0; }, null, { timeout: 15000 }).catch(() => {}); // HDRLoader đọc bất đồng bộ: chờ xong (máy CI chậm)
  ev = (await state(page)).env;
  let envSave2 = await last('render_env_save');
  const hdriId = envSave2.settings.sky.hdri;
  const hdrParts = await page.evaluate((id) => window.__calls.filter((x) => x.name === 'render_image_part').map((c) => JSON.parse(c.args[0])).filter((d) => d.id === id), hdriId);
  check('chọn file .hdr: gửi ảnh trước rồi lưu, dùng làm môi trường và nền', envSave2.settings.sky.mode === 'hdri' && /^i[a-z0-9]+$/.test(hdriId) &&
        envSave2.settings.sky.hdriName === 'studio' && hdrParts.length > 0 && hdrParts[hdrParts.length - 1].done &&
        hdrParts.map((d) => d.data).join('').startsWith('data:image/vnd.radiance;base64,Iz9') &&
        ev.hdri.textures.includes(hdriId) && !ev.sky.envIsSky && !ev.sky.envIsStudio && ev.sky.background === 'texture' &&
        (await page.locator('#rd-hdri-name').textContent()) === 'studio');
  await page.locator('#rd-sky-rotation-num').fill('90');
  await page.locator('#rd-sky-rotation-num').press('Enter');
  ev = (await state(page)).env;
  check('xoay HDRI 90°: xoay môi trường, lưu', Math.abs(ev.sky.rotation - Math.PI / 2) < 1e-6 && (await last('render_env_save')).settings.sky.rotation === 90);
  await page.locator('#rd-sky-bg').click();
  check('tắt Làm nền: nền màu trơn, vẫn giữ ánh sáng HDRI', (await state(page)).env.sky.background === 'color' &&
        (await last('render_env_save')).settings.sky.background === false);
  saves = await calls(page, 'render_image_part');
  await page.locator('#rd-sky-bg').click();
  check('lưu lại cùng ảnh: không gửi ảnh lần nữa', (await calls(page, 'render_image_part')) === saves);
  await page.locator('#rd-hdri-q').fill('sky');
  await page.locator('#rd-hdri-search').click();
  const hs = await last('render_library_search');
  check('tìm HDRI: nguồn polyhaven_hdri', hs.source === 'polyhaven_hdri' && hs.query === 'sky');
  await page.evaluate((seq) => VGD.onRenderLibrary({ seq: seq, source: 'polyhaven_hdri', items: [{ id: 'sky_a', name: 'Sky A', thumb: '' }], more: false }), hs.seq);
  await page.locator('#rd-hdri-list button').first().click();
  const hg = await last('render_library_get');
  const hdrUrl = 'data:image/vnd.radiance;base64,' + hdrBytes.toString('base64');
  await page.evaluate((d) => VGD.onRenderLibraryFile({ seq: d.seq, index: 0, count: 1, name: 'sky_a_1k.hdr', data: d.url, done: true }), { seq: hg.seq, url: hdrUrl });
  await page.waitForFunction(() => { const h = VGDRender.debug().env.hdri; const c = window.__calls.filter((x) => x.name === 'render_env_save').pop(); const id = c && JSON.parse(c.args[0]).settings.sky.hdri; return (id && h.textures.length === 1 && h.textures[0] === id) || h.failed.length > 0; }, null, { timeout: 15000 }).catch(() => {}); // HDRLoader đọc bất đồng bộ: chờ xong (máy CI chậm)
  envSave2 = await last('render_env_save');
  ev = (await state(page)).env;
  check('thư viện HDRI: tải về, dùng ảnh mới, chỉ giữ ảnh đang dùng', hg.source === 'polyhaven_hdri' && hg.id === 'sky_a' &&
        envSave2.settings.sky.hdri !== hdriId && envSave2.settings.sky.hdriName.includes('Sky A') &&
        ev.hdri.textures.length === 1 && ev.hdri.textures[0] === envSave2.settings.sky.hdri);
  // Mở lại: ảnh nằm trong model, xin Ruby gửi lại.
  await page.evaluate((d) => VGD.onRenderEnv({ settings: { sun: { follow: true }, sky: { mode: 'hdri', hdri: 'iold1', hdriName: 'Cũ' }, fog: { on: true, distance: 120 } },
    geo: d.geo, sketchup: null, seq: d.seq }), { geo: geo, seq: envSave2.seq });
  check('ảnh HDRI trong model: xin Ruby một lần', (await last('render_env_hdri')).id === 'iold1' && (await calls(page, 'render_env_hdri')) === 1);
  await page.evaluate((url) => VGD.onRenderEnvHdri({ id: 'iold1', data: url, done: true }), hdrUrl);
  await page.waitForFunction(() => { const h = VGDRender.debug().env.hdri; return h.textures.indexOf('iold1') >= 0 || h.failed.indexOf('iold1') >= 0; }, null, { timeout: 15000 }).catch(() => {}); // HDRLoader đọc bất đồng bộ: chờ xong (máy CI chậm)
  ev = (await state(page)).env;
  check('Ruby gửi ảnh: dùng làm môi trường, sương mù tầm nhìn 120 m', ev.hdri.textures.includes('iold1') && ev.sky.background === 'texture' &&
        ev.fog && Math.abs(ev.fog.density - Math.sqrt(3) / 120) < 1e-9);
  await page.locator('#rd-fog-on').click();
  check('tắt sương mù: bỏ sương, lưu', (await state(page)).env.fog === null && (await last('render_env_save')).settings.fog.on === false);
  await page.locator('#rd-sky-modes button[data-sky="studio"]').click();
  check('về Phòng chụp: môi trường phòng chụp', (await state(page)).env.sky.envIsStudio && (await last('render_env_save')).settings.sky.mode === 'studio');
  await page.locator('#rd-lib-close').click();

  // ---- Mức chất lượng (0.20.0-beta.6): Thấp tắt bóng và giảm độ phân giải, Cao như beta.5.
  check('chất lượng mặc định Cao: bóng 4096', (await state(page)).quality.level === 'high' && (await state(page)).quality.shadowMapSize === 4096);
  await page.locator('#rd-quality button[data-quality="low"]').click();
  sv = await state(page);
  check('chất lượng Thấp: tắt bóng, tỉ lệ điểm ảnh 0,75, nhớ lựa chọn', sv.quality.level === 'low' && !sv.quality.shadows &&
        sv.quality.pixelRatio === 0.75 && (await page.evaluate(() => localStorage.getItem('vgd.render.quality'))) === 'low' &&
        (await page.locator('#rd-quality button[data-quality="low"]').getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-quality button[data-quality="high"]').click();
  sv = await state(page);
  check('về Cao: bật lại bóng 4096', sv.quality.shadows && sv.quality.shadowMapSize === 4096);

  // ---- Bóng mềm và rõ hơn (0.20.0-beta.37): khung bóng ôm sát model theo hướng nắng (thay cầu bao), độ nhòe theo mét đổi ra
  // điểm ảnh, mức Cao lọc 16 điểm (Vừa giữ 5 điểm như cũ).
  const shadowNear = (sh) => {
    const want = Math.min(Math.max(sv.env.sky.shadowRadius * 0.01 / sh.texel, 1), sh.max);
    return Math.abs(sh.radius - want) < 1e-6;
  };
  let sh = sv.shadow;
  check('bóng Cao: lọc 16 điểm (đã sửa shader bóng của three.js)', sh.patched && sh.taps === 16);
  check('bóng Cao: khung bóng chứa đủ 8 góc hộp bao model', sh.inside === 8, JSON.stringify(sh));
  check('bóng Cao: khung bóng nhỏ hơn cầu bao (điểm ảnh bóng nhỏ hơn, bóng rõ hơn)', sh.area < sh.sphereArea,
        'tỉ lệ ' + (sh.area / sh.sphereArea).toFixed(3));
  check('bóng Cao: độ nhòe theo mét đổi ra điểm ảnh, tối đa 8', shadowNear(sh) && sh.max === 8 && sh.normalBias > 0 && sh.normalBias <= 0.05);
  console.log('ĐO bóng: khung bóng / cầu bao = ' + (sh.area / sh.sphereArea).toFixed(3) + ', điểm ảnh bóng ' + (sh.texel * 1000).toFixed(1) +
              ' mm, nhòe ' + sh.radius.toFixed(2) + ' điểm ảnh');
  check('bóng Cao: vẫn vẽ được (shader dịch được)', (await page.evaluate(() => VGDRender.colors())) > 1);
  await page.locator('#rd-quality button[data-quality="medium"]').click();
  sh = (await state(page)).shadow;
  check('bóng Vừa: lọc 5 điểm như cũ, nhòe tối đa 3, khung vẫn chứa đủ model', sh.taps === 5 && sh.max === 3 && shadowNear(sh) && sh.inside === 8);
  await page.locator('#rd-quality button[data-quality="high"]').click();

  // ---- Phản chiếu cảnh xung quanh (0.20.0-beta.38): mức Cao chụp cảnh 6 hướng tại vị trí máy ảnh khi máy ảnh đứng yên; vật
  // liệu bóng (nhám thấp hoặc kim loại) phản chiếu ảnh chụp đó (thấy đồ đạc, tường) thay vì chỉ bầu trời. Vừa / Thấp không chụp.
  const metalSet = await page.evaluate(() => Object.assign(VGDRenderMaterials.create('metal'), { roughness: 0.1 }));
  await page.evaluate(({ list, key, s }) => VGD.onRenderMaterials({ materials: list, settings: { [key]: s } }), { list: matList, key: matKeys[0], s: metalSet });
  await page.waitForTimeout(700);
  let pv = await state(page);
  const nearPos = (a, b) => a.every((v, i) => Math.abs(v - b[i]) < 1e-4);
  check('phản chiếu Cao: chụp cảnh quanh máy ảnh, kim loại bóng dùng ảnh chụp', pv.probe.on && pv.probe.updates >= 1 && pv.probe.mats >= 1 &&
        pv.materials.byKey[matKeys[0]].envProbe === true, JSON.stringify(pv.probe));
  check('phản chiếu: chụp đúng chỗ máy ảnh, không có dấu đèn / viền chọn trong ảnh chụp', nearPos(pv.probe.at, pv.camera.position) && pv.probe.helpers === 0);
  const probeBefore = pv.probe.updates;
  await page.evaluate(async () => {
    for (let i = 0; i < 8; i++) {
      VGD.onRenderCamera({ eye: [6 + i * 0.2, 2.5, 6], target: [0, 0.5, 0], up: [0, 1, 0], fov: 50, perspective: true, fov_is_height: true });
      await new Promise((resolve) => requestAnimationFrame(resolve));
    }
  });
  check('đang quay view: chưa chụp lại (không làm chậm lúc quay)', (await state(page)).probe.updates === probeBefore);
  await page.waitForTimeout(700);
  pv = await state(page);
  check('dừng quay: chụp lại một lần tại chỗ mới', pv.probe.updates === probeBefore + 1 && nearPos(pv.probe.at, pv.camera.position));
  console.log('ĐO phản chiếu: một lần chụp ' + pv.probe.ms + ' ms (6 hướng ' + pv.probe.size + ' px + PMREM), ' + pv.probe.mats + ' vật liệu dùng');
  check('phản chiếu: vẫn vẽ được', (await page.evaluate(() => VGDRender.colors())) > 1);
  await page.locator('#rd-quality button[data-quality="medium"]').click();
  pv = await state(page);
  check('phản chiếu Vừa: không chụp, vật liệu trả về môi trường như cũ', !pv.probe.on && pv.probe.mats === 0 && pv.materials.byKey[matKeys[0]].envProbe === false);
  await page.locator('#rd-quality button[data-quality="high"]').click();
  await page.evaluate((list) => VGD.onRenderMaterials({ materials: list, settings: {} }), matList);
  await page.waitForTimeout(700);
  check('bỏ thiết lập kim loại: vật liệu gốc nhám, không dùng ảnh chụp', (await state(page)).materials.byKey[matKeys[0]].envProbe === false);

  // ---- Ánh sáng hắt trong phòng (0.20.0-beta.39): mức Cao lấy ảnh chụp tại máy ảnh (tường, sàn đang được chiếu sáng) làm ánh
  // sáng môi trường, nên mặt được nắng chiếu hắt sáng và màu sang vật xung quanh. Ảnh chụp lấy với môi trường gốc (một lần dội,
  // không dội lặp). Thiết lập môi trường gốc (bầu trời / phòng chụp) giữ nguyên. Vừa / Thấp không dùng.
  let bv = await state(page);
  check('ánh sáng hắt Cao (mặc định bật): ánh sáng môi trường lấy từ ảnh chụp tại máy ảnh', bv.bounce.on && bv.bounce.active &&
        bv.bounce.envIsProbe && bv.bounce.intensity === 1, JSON.stringify(bv.bounce));
  check('ánh sáng hắt: ảnh chụp lấy với môi trường gốc (không dội lặp), môi trường gốc giữ nguyên', bv.bounce.capturedBase === true &&
        bv.env.sky.envIsStudio);
  const lumaOn = await page.evaluate(() => VGDRender.luma());
  const tabBefore = bv.panels.tab;
  await page.locator('#rd-tab-post').click();
  await page.locator('#rd-bounce-on').click();
  bv = await state(page);
  const lumaOff = await page.evaluate(() => VGDRender.luma());
  check('tắt ánh sáng hắt: về môi trường gốc, khóa thanh kéo, lưu', !bv.bounce.on && !bv.bounce.active && !bv.bounce.envIsProbe &&
        bv.env.sky.envIsStudio && (await last('render_env_save')).settings.bounce.on === false &&
        await page.locator('#rd-bounce-strength').isDisabled());
  console.log('ĐO ánh sáng hắt: độ sáng trung bình khung ' + lumaOn.toFixed(1) + ' (bật) / ' + lumaOff.toFixed(1) + ' (tắt), thang 0..255');
  check('ánh sáng hắt: bật và tắt cho khung khác nhau, vẫn vẽ được', Math.abs(lumaOn - lumaOff) > 0.05 && lumaOn > 1);
  await page.locator('#rd-bounce-on').click();
  await page.locator('#rd-bounce-strength-num').fill('1.5');
  await page.locator('#rd-bounce-strength-num').press('Enter');
  bv = await state(page);
  check('cường độ ánh sáng hắt 1,5: áp dụng và lưu', bv.bounce.active && bv.bounce.intensity === 1.5 &&
        (await last('render_env_save')).settings.bounce.strength === 1.5);
  await page.locator('#rd-quality button[data-quality="medium"]').click();
  bv = await state(page);
  check('ánh sáng hắt Vừa: không dùng, về môi trường gốc', !bv.bounce.active && !bv.bounce.envIsProbe && bv.env.sky.envIsStudio);
  await page.locator('#rd-quality button[data-quality="high"]').click();
  await page.waitForTimeout(700);
  check('về Cao: dùng lại ánh sáng hắt', (await state(page)).bounce.active);
  await page.locator('#rd-bounce-strength-num').fill('1');
  await page.locator('#rd-bounce-strength-num').press('Enter');
  await page.locator('#rd-tab-' + tabBefore).click();

  // ---- Đèn (0.20.0-beta.14): đèn điểm, rọi, mảng từ node đèn của model; sửa, bật / tắt, xóa; đặt bằng bấm lên mặt.
  const lit = path.join(tmp, 'den.glb');
  execFileSync('ruby', [path.join(__dirname, 'render_sample_model.rb'), lit, '2', '0', '--lights']);
  const litModel = { b64: fs.readFileSync(lit).toString('base64'), meta: JSON.parse(fs.readFileSync(lit.replace(/\.glb$/, '.json'))) };
  await send(page, litModel, 50000);
  let lv = (await state(page)).lights;
  const r3l = (a) => a.map((v) => Math.round(v * 1000) / 1000).join();
  check('đèn: dựng 4 đèn theo thứ tự trong model', lv.list.map((l) => l.type).join() === 'point,spot,rect,strip' && litModel.meta.stats.lights === 4);
  const lpt = lv.list[0];
  const lsp = lv.list[1];
  const lrc = lv.list[2];
  check('đèn điểm: cách sàn 25 cm, độ sáng theo công suất', r3l(lpt.position) === '2,0.275,-2' && lpt.visible &&
        Math.abs(lpt.intensity - 800 * 0.05 / (4 * Math.PI)) < 1e-9);
  check('đèn rọi: chiếu xuống, góc 40° (nửa góc 20°), đổ bóng ở mức Cao', r3l(lsp.direction) === '0,-1,0' &&
        Math.abs(lsp.angle - 20 * Math.PI / 180) < 1e-9 && lsp.castShadow && lsp.settings.power === 1200);
  check('đèn mảng: chiếu xuống, rộng 2 m, cao 0,2 m', r3l(lrc.direction) === '0,-1,0' && Math.abs(lrc.width - 2) < 1e-9 && Math.abs(lrc.height - 0.2) < 1e-9);
  const lst = lv.list[3];
  check('đèn dải (0.20.0-beta.29): chiếu xuống, dài 1,5 m, bề ngang dải mảnh, độ sáng theo công suất', r3l(lst.direction) === '0,-1,0' &&
        Math.abs(lst.width - 1.5) < 1e-9 && Math.abs(lst.height - 0.02) < 1e-9 &&
        Math.abs(lst.intensity - 1000 * 0.05 / (1.5 * 0.02 * Math.PI)) < 1e-6, JSON.stringify(lst));
  check('màu đèn 4000 K: trắng ấm (đỏ > lam)', lpt.color[0] > lpt.color[2]);
  check('đang Chọn vật liệu: ẩn dấu đèn', lv.list.every((l) => !l.marker));
  await page.locator('#rd-pick-model').click();
  lv = (await state(page)).lights;
  check('Chọn đối tượng: hiện dấu đèn; cột trái liệt kê 4 đèn có tên', lv.list.every((l) => l.marker) &&
        (await page.locator('#rd-light-list .rd-item').allTextContents()).join('|') === 'Đèn điểm 1|Đèn rọi 1|Đèn mảng 1|Đèn dải 1' &&
        await page.locator('#rd-light-edit').isHidden());
  await page.locator('#rd-light-list .rd-item-name').nth(1).click();
  check('chọn đèn rọi: mở Thuộc tính đèn ở cột phải, có góc chiếu, không có rộng / cao', (await state(page)).lights.selected === lsp.pid &&
        await page.locator('#rd-light-edit').isVisible() && await page.locator('#rd-light-angle').isVisible() &&
        await page.locator('#rd-light-width').isHidden() && (await page.locator('#rd-light-power-num').inputValue()) === '1200');
  await page.locator('#rd-light-power-num').fill('2000');
  await page.locator('#rd-light-power-num').press('Enter');
  let ln = await last('render_light_save');
  lv = (await state(page)).lights;
  check('sửa công suất 2000 lm: lưu kèm pid, seq; khung đổi ngay', ln.pid === lsp.pid && ln.settings.power === 2000 && ln.settings.type === 'spot' &&
        typeof ln.seq === 'number' && lv.pending === 1 && Math.abs(lv.list[1].intensity - 2000 * 0.05 / Math.PI) < 1e-9);
  await page.evaluate((d) => VGD.onRenderLightSaved({ pid: d.pid, seq: d.seq, settings: d.settings }), ln);
  check('Ruby đã ghi: hết chờ, giữ 2000 lm', (await state(page)).lights.pending === 0 && (await state(page)).lights.list[1].settings.power === 2000);
  await page.locator('#rd-light-on').click();
  ln = await last('render_light_save');
  check('tắt đèn: lưu, đèn tắt, danh sách ghi (tắt)', ln.settings.on === false && !(await state(page)).lights.list[1].visible &&
        (await page.locator('#rd-light-list .rd-item').nth(1).textContent()).includes('(tắt)'));
  await page.evaluate((d) => VGD.onRenderLightSaved({ pid: d.pid, seq: d.seq, error: 'Không lưu được đèn: khóa' }), ln);
  lv = (await state(page)).lights;
  check('lưu lỗi: báo lỗi, về bản trong model (bật, 2000 lm)', lv.list[1].visible && lv.list[1].settings.power === 2000 &&
        (await page.locator('#render-msg').textContent()).includes('Không lưu được đèn'));
  await page.locator('#rd-light-list .rd-item-name').nth(2).click();
  check('chọn đèn mảng: có rộng / cao, không có góc chiếu', await page.locator('#rd-light-width').isVisible() && await page.locator('#rd-light-angle').isHidden() &&
        await page.locator('#rd-light-length').isHidden());
  await page.locator('#rd-light-list .rd-item-name').nth(3).click();
  check('chọn đèn dải: có chiều dài (1,5 m), không có rộng / cao hay góc chiếu', await page.locator('#rd-light-length').isVisible() &&
        (await page.locator('#rd-light-length-num').inputValue()) === '1,5' && await page.locator('#rd-light-width').isHidden() &&
        await page.locator('#rd-light-angle').isHidden());
  await page.locator('#rd-light-length-num').fill('3');
  await page.locator('#rd-light-length-num').press('Enter');
  ln = await last('render_light_save');
  check('sửa chiều dài đèn dải 3 m: lưu, khung đổi ngay', ln.settings.type === 'strip' && ln.settings.length === 3 &&
        Math.abs((await state(page)).lights.list[3].width - 3) < 1e-9);
  await page.evaluate((d) => VGD.onRenderLightSaved({ pid: d.pid, seq: d.seq, settings: d.settings }), ln);
  check('thanh trên: 4 loại đèn, nút thứ tư là Đèn dải', (await page.locator('#rd-light-add button').count()) === 4 &&
        (await page.locator('#rd-light-add button').nth(3).getAttribute('data-light-add')) === 'strip');
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('4');
  check('phím 4: chờ đặt đèn dải', (await state(page)).lights.placing === 'strip');
  await page.keyboard.press('Escape');
  await page.locator('#rd-light-add button[data-light-add="spot"]').click();
  check('bấm Đèn rọi: chờ bấm lên khung (nút sáng, con trỏ chữ thập)', (await state(page)).lights.placing === 'spot' &&
        (await page.locator('#rd-light-add button[data-light-add="spot"]').getAttribute('aria-pressed')) === 'true' &&
        (await page.locator('#render-canvas').getAttribute('class')).includes('rd-placing'));
  await page.waitForTimeout(100);
  check('đang đặt đèn: dòng gợi ý dưới khung nói cách đặt (beta.57)', ((await state(page)).panels.hint || '').startsWith('Bấm lên một mặt để đặt đèn'),
        (await state(page)).panels.hint);
  await page.keyboard.press('Escape');
  check('Esc: thôi đặt đèn', (await state(page)).lights.placing === null);
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('2');
  const second = await page.locator('#rd-light-add button').nth(1).getAttribute('data-light-add');
  check('phím 2: chờ đặt loại đèn thứ hai trên thanh (như D5)', (await state(page)).lights.placing === second);
  await page.keyboard.press('2');
  check('phím 2 lần nữa: thôi đặt', (await state(page)).lights.placing === null);
  await page.locator('#rd-light-add button[data-light-add="point"]').click();
  const lbox = await page.locator('#render-canvas').boundingBox();
  const lspot = await page.evaluate((b) => {
    for (let gy = 1; gy < 16; gy++) {
      for (let gx = 1; gx < 16; gx++) {
        const x = b.x + b.width * gx / 16;
        const y = b.y + b.height * gy / 16;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.first.length) return { x: x, y: y };
      }
    }
    return null;
  }, lbox);
  if (lspot) await page.mouse.click(lspot.x, lspot.y);
  const la = await last('render_light_add');
  check('bấm lên mặt: gửi Ruby loại, điểm, pháp tuyến (hướng về máy ảnh), thôi chờ', !!lspot && la && la.type === 'point' && la.point.length === 3 &&
        Math.abs(Math.hypot(...la.normal) - 1) < 1e-6 && (await state(page)).lights.placing === null);
  await page.locator('#rd-light-tool').click();
  check('Đặt trong SketchUp: bật công cụ Đặt đèn với loại vừa chọn (0.20.0-beta.15)', (await last('render_light_tool')).type === 'point');
  await page.evaluate((pid) => VGD.onRenderLightResult({ pid: pid }), lrc.pid);
  await send(page, litModel, 50000);
  check('đèn vừa thêm tới cùng model: chọn đèn đó', (await state(page)).lights.selected === lrc.pid);
  await page.locator('#rd-light-delete').click();
  check('Xóa đèn: gửi Ruby pid, bỏ chọn', (await last('render_light_delete')).pid === lrc.pid && (await state(page)).lights.selected === null);
  await page.evaluate(() => VGD.onRenderLightResult({ error: 'Không xóa được đèn: hỏng' }));
  check('xóa lỗi: báo lỗi', (await page.locator('#render-msg').textContent()).includes('Không xóa được đèn'));
  await page.locator('#rd-quality button[data-quality="low"]').click();
  check('chất lượng Thấp: đèn rọi không đổ bóng', !(await state(page)).lights.list[1].castShadow);
  await page.locator('#rd-quality button[data-quality="high"]').click();
  check('đang sửa đèn ở Thuộc tính: vẫn hiện dấu đèn', (await state(page)).lights.list.every((l) => l.marker));
  await page.locator('#rd-pick-mat').click();
  await page.locator('#rd-tab-env').click();
  check('về Chọn vật liệu, rời Thuộc tính đèn: ẩn dấu đèn', (await state(page)).lights.list.every((l) => !l.marker));

  // ---- Mô hình thư viện (0.20.0-beta.24): node hộp thay thế trong model; khung vẽ khung hộp, tải glTF rồi thay bằng mô hình thật.
  const assetFile = path.join(tmp, 'mohinh.glb');
  execFileSync('ruby', [path.join(__dirname, 'render_sample_model.rb'), assetFile, '2', '0', '--assets']);
  const assetModel = { b64: fs.readFileSync(assetFile).toString('base64'), meta: JSON.parse(fs.readFileSync(assetFile.replace(/\.glb$/, '.json'))) };
  // glTF tự chứa: hộp 1 × 2 × 0,5 m (Y lên) quanh gốc, buffer data URI.
  const gltfBox = (() => {
    const p = [];
    for (const x of [-0.5, 0.5]) for (const y of [-1, 1]) for (const z of [-0.25, 0.25]) p.push(x, y, z);
    const idx = [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3];
    const buf = Buffer.concat([Buffer.from(new Float32Array(p).buffer), Buffer.from(new Uint16Array(idx).buffer)]);
    return JSON.stringify({ asset: { version: '2.0' }, scene: 0, scenes: [{ nodes: [0] }], nodes: [{ mesh: 0 }],
      meshes: [{ primitives: [{ attributes: { POSITION: 0 }, indices: 1, material: 0 }] }], materials: [{ pbrMetallicRoughness: { baseColorFactor: [0.6, 0.4, 0.2, 1] } }],
      buffers: [{ byteLength: buf.length, uri: 'data:application/octet-stream;base64,' + buf.toString('base64') }],
      bufferViews: [{ buffer: 0, byteOffset: 0, byteLength: 96 }, { buffer: 0, byteOffset: 96, byteLength: 72 }],
      accessors: [{ bufferView: 0, componentType: 5126, count: 8, type: 'VEC3', min: [-0.5, -1, -0.25], max: [0.5, 1, 0.25] },
        { bufferView: 1, componentType: 5123, count: 36, type: 'SCALAR' }] });
  })();
  const sendAsset = (id) => page.evaluate(({ id, text }) => {
    const half = Math.floor(text.length / 2);
    VGD.onRenderAsset({ id: id, data: text.slice(0, half) });
    VGD.onRenderAsset({ id: id, data: text.slice(half), done: true });
  }, { id: id, text: gltfBox });
  const nAssetGet = await calls(page, 'render_asset_get');
  await send(page, assetModel, 50000);
  let av = (await state(page)).assets;
  const r2 = (a) => a.map((v) => Math.round(v * 100) / 100).join();
  check('mô hình: 2 hộp thay thế, xin Ruby tải mô hình một lần', assetModel.meta.stats.assets === 2 && av.placed.length === 2 &&
        av.placed.every((a) => !a.real && a.meshes === 0 && a.id === 'ghe_thu') && (await calls(page, 'render_asset_get')) === nAssetGet + 1 &&
        (await last('render_asset_get')).id === 'ghe_thu' && av.waiting.join() === 'ghe_thu');
  check('khung hộp: đúng chỗ, đúng cỡ (0,5 × 0,9 × 0,4 m), bản xoay 90° đổi rộng / sâu', r2(av.placed[0].position) === '1,0,-1' &&
        r2(av.placed[0].size) === '0.5,0.9,0.4' && r2(av.placed[1].size) === '0.4,0.9,0.5' && Math.abs(av.placed[0].bottom) < 1e-3);
  await sendAsset('ghe_thu');
  await page.waitForFunction(() => VGD.__render().state.assets.loaded.length === 1);
  av = (await state(page)).assets;
  check('tải xong: thay khung bằng mô hình thật, gốc ở giữa đáy, Y lên thành Z lên', av.placed.every((a) => a.real && a.meshes === 1) &&
        r2(av.loaded[0].size) === '1,2,0.5' && r2(av.placed[0].size) === '1,2,0.5' && r2(av.placed[1].size) === '0.5,2,1' &&
        Math.abs(av.placed[0].bottom) < 1e-3 && r2(av.placed[0].position) === '1,0,-1' && av.waiting.length === 0);
  await send(page, assetModel, 50000);
  av = (await state(page)).assets;
  check('gửi lại model: dùng mô hình đã tải, không xin lại', av.placed.length === 2 && av.placed.every((a) => a.real) &&
        (await calls(page, 'render_asset_get')) === nAssetGet + 1);
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('m');
  check('phím M: mở thư viện', await page.locator('#rd-lib').isVisible());
  await page.locator('#rd-libcat-assets').click();
  await page.locator('#rd-asset-q').fill('ghe');
  await page.locator('#rd-asset-search').click();
  const as = await last('render_library_search');
  check('thư viện Mô hình: tìm trên Poly Haven loại mô hình', as.source === 'polyhaven_model' && as.query === 'ghe' && as.page === 0 &&
        await page.locator('#rd-asset-search').isDisabled());
  await page.evaluate((seq) => VGD.onRenderLibrary({ seq: seq, source: 'polyhaven_model', more: false, items: [
    { id: 'ghe_thu', name: 'Ghế thử', thumb: '' }, { id: 'den', name: 'Đèn bàn', thumb: '' }, { id: 'hong', name: 'Hỏng', thumb: '' }] }), as.seq);
  check('danh sách 3 mô hình, kéo thả được', (await page.locator('#rd-asset-list .rd-lib-name').allTextContents()).join('|') === 'Ghế thử|Đèn bàn|Hỏng' &&
        (await page.locator('#rd-asset-list li').first().getAttribute('draggable')) === 'true' && (await state(page)).assets.items === 3);
  await page.locator('#rd-asset-list button[data-asset-id="den"]').click();
  av = (await state(page)).assets;
  check('bấm Đặt: tải mô hình, nút Đang tải..., chờ bấm lên khung', av.placing === 'den' && (await last('render_asset_get')).id === 'den' &&
        (await page.locator('#rd-asset-list button[data-asset-id="den"]').textContent()) === 'Đang tải...' &&
        (await page.locator('#render-canvas').getAttribute('class')).includes('rd-placing'));
  const abox = await page.locator('#render-canvas').boundingBox();
  const nAdd = await calls(page, 'render_asset_add');
  // Điểm trên khung không bị nút hay lời báo che (khung hẹp hơn khi mở thư viện).
  const aspot = await page.evaluate((b) => {
    for (const fy of [0.75, 0.6, 0.5, 0.4, 0.85]) {
      for (const fx of [0.5, 0.35, 0.65, 0.2, 0.8]) {
        const info = VGDRender.pickInfo(b.x + b.width * fx, b.y + b.height * fy);
        if (info && info.top === 'render-canvas') return { x: b.x + b.width * fx, y: b.y + b.height * fy };
      }
    }
    return { x: b.x + b.width / 2, y: b.y + b.height * 0.75 };
  }, abox);
  const atop = await page.evaluate((b) => { const i = VGDRender.pickInfo(b.x + b.width / 2, b.y + b.height * 0.75); return i ? i.top : null; }, abox);
  if (atop !== 'render-canvas') console.log('  chẩn đoán: điểm giữa, 75 % khung trúng ' + atop);
  await page.mouse.click(aspot.x, aspot.y);
  check('bấm khi chưa tải xong: báo chờ, chưa thêm', (await calls(page, 'render_asset_add')) === nAdd &&
        (await page.locator('#render-msg').textContent()).includes('đang tải'));
  await sendAsset('den');
  await page.waitForFunction(() => VGD.__render().state.assets.loaded.length === 2);
  check('tải xong: nút về Đặt (đang chọn)', (await page.locator('#rd-asset-list button[data-asset-id="den"]').textContent()) === 'Đặt' &&
        (await page.locator('#rd-asset-list button[data-asset-id="den"]').getAttribute('aria-pressed')) === 'true');
  await page.mouse.click(aspot.x, aspot.y);
  const aa = await last('render_asset_add');
  check('bấm lên khung: gửi Ruby mã, tên, cỡ mô hình, điểm; thôi chờ', aa && aa.id === 'den' && aa.name === 'Đèn bàn' && r2(aa.size) === '1,2,0.5' &&
        aa.point.length === 3 && aa.point.every(Number.isFinite) && (await state(page)).assets.placing === null);
  await page.evaluate(() => VGD.onRenderAssetResult({ pid: 999 }));
  check('Ruby đã thêm: báo đã thêm, Ctrl+Z được', (await page.locator('#render-msg').textContent()).includes('Đã thêm Đèn bàn'));
  await page.locator('#rd-asset-list button[data-asset-id="hong"]').click();
  await page.evaluate(() => VGD.onRenderAsset({ id: 'hong', error: 'Không tải được mô hình: HTTP 404' }));
  av = (await state(page)).assets;
  check('tải lỗi: báo lỗi, thôi chờ, nút về Đặt', av.failed.join() === 'hong' && av.placing === null &&
        (await page.locator('#render-msg').textContent()).includes('HTTP 404') &&
        (await page.locator('#rd-asset-list button[data-asset-id="hong"]').textContent()) === 'Đặt');
  await page.locator('#rd-asset-list button[data-asset-id="ghe_thu"]').click();
  await page.keyboard.press('Escape');
  check('Esc: thôi đặt mô hình', (await state(page)).assets.placing === null);
  await page.locator('#rd-asset-list button[data-asset-id="ghe_thu"]').click();
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('m');
  check('phím M lần nữa: đóng thư viện, thôi đặt', await page.locator('#rd-lib').isHidden() && (await state(page)).assets.placing === null &&
        !(await page.locator('#render-canvas').getAttribute('class') || '').includes('rd-placing'));
  await page.evaluate(() => VGD.onRenderAssetResult({ error: 'Không thêm được mô hình: hỏng' }));
  check('thêm lỗi: báo lỗi', (await page.locator('#render-msg').textContent()).includes('Không thêm được mô hình'));
  // ---- Vùng rải (0.20.0-beta.25): nhóm bãi cỏ 2 × 1 m rải mô hình ghe_thu (đã tải ở trên), 5 cái / m², kiểu 3.
  const scatFile = path.join(tmp, 'rai.glb');
  execFileSync('ruby', [path.join(__dirname, 'render_sample_model.rb'), scatFile, '2', '0', '--assets', '--scatter']);
  const scatModel = { b64: fs.readFileSync(scatFile).toString('base64'), meta: JSON.parse(fs.readFileSync(scatFile.replace(/\.glb$/, '.json'))) };
  await send(page, scatModel, 50000);
  let sv2 = (await state(page)).scatter;
  const sp = sv2.list.length ? sv2.list[0].pid : null;
  check('vùng rải: đọc 1 vùng 2 m², rải 10 mô hình đã tải (mỗi mesh một InstancedMesh)', scatModel.meta.stats.scatter === 1 && sv2.list.length === 1 &&
        Math.abs(sv2.list[0].area - 2) < 1e-3 && sv2.list[0].count === 10 && sv2.list[0].drawn === 10 && sv2.meshes === 1 && sv2.points[0].count === 10);
  const fp = sv2.points.length ? sv2.points[0].first : [0, 0, 0];
  // Gốc mô hình ở giữa đáy hộp (mesh nhấc lên 1 m), cỡ 80..120 %: tâm mesh cao 1,5 inch + 0,8..1,2 m.
  check('mô hình rải nằm trên mặt bãi cỏ (x 3..5, z -3..-2, đáy cao 1,5 inch)', fp[0] >= 3 - 1e-6 && fp[0] <= 5 + 1e-6 && fp[2] >= -3 - 1e-6 &&
        fp[2] <= -2 + 1e-6 && fp[1] >= 1.5 * 0.0254 + 0.8 - 1e-4 && fp[1] <= 1.5 * 0.0254 + 1.2 + 1e-4);
  check('cột trái: danh sách vùng rải, chưa chọn thì ẩn bảng sửa', (await page.locator('#rd-scatter-list .rd-item').allTextContents()).join('|') === 'Vùng rải 1 (10 mô hình)' &&
        await page.locator('#rd-scatter-edit').isHidden() && await page.locator('#rd-scatter-empty').isHidden() &&
        (await page.locator('#rd-asset-list button[data-scatter-id]').count()) === 0);
  await page.locator('#rd-scatter-list .rd-item-name').first().click();
  check('chọn vùng: Thuộc tính vùng rải ở cột phải có mô hình, mật độ 5, thông tin; danh sách mô hình hiện nút Rải', (await state(page)).scatter.selected === sp &&
        await page.locator('#rd-scatter-edit').isVisible() && (await page.locator('#rd-scatter-items .rd-item-name').allTextContents()).join() === 'Ghế thử' &&
        (await page.locator('#rd-scatter-density-num').inputValue()) === '5' && (await page.locator('#rd-scatter-info').textContent()).startsWith('10 mô hình trên 2 m²') &&
        (await page.locator('#rd-asset-list button[data-scatter-id]').count()) === 3 && await page.locator('#rd-asset-list button[data-scatter-id="ghe_thu"]').isDisabled());
  await page.locator('#rd-scatter-density-num').fill('10');
  await page.locator('#rd-scatter-density-num').press('Enter');
  let ss = await last('render_scatter_save');
  sv2 = (await state(page)).scatter;
  check('mật độ 10: vẽ ngay 20 mô hình, lưu kèm pid, seq', ss.pid === sp && ss.settings.density === 10 && typeof ss.seq === 'number' &&
        sv2.list[0].count === 20 && sv2.pending === 1);
  await page.evaluate((d) => VGD.onRenderScatterSaved({ pid: d.pid, seq: d.seq, settings: d.settings }), ss);
  check('Ruby đã ghi: hết chờ, giữ 20 mô hình', (await state(page)).scatter.pending === 0 && (await state(page)).scatter.list[0].count === 20);
  const first0 = (await state(page)).scatter.points[0].first;
  await page.locator('#rd-scatter-reseed').click();
  ss = await last('render_scatter_save');
  check('Đổi kiểu rải: kiểu 4, chỗ khác, vẫn 20', ss.settings.seed === 4 && (await state(page)).scatter.list[0].count === 20 &&
        JSON.stringify((await state(page)).scatter.points[0].first) !== JSON.stringify(first0));
  await page.locator('#rd-scatter-rotate').click();
  check('tắt xoay ngẫu nhiên: lưu', (await last('render_scatter_save')).settings.rotate === false &&
        (await page.locator('#rd-scatter-rotate').getAttribute('aria-checked')) === 'false');
  await page.locator('#rd-asset-list button[data-scatter-id="den"]').click();
  ss = await last('render_scatter_save');
  sv2 = (await state(page)).scatter;
  check('Rải thêm Đèn bàn (đã tải): 2 loại kèm cỡ, 2 InstancedMesh', ss.settings.items.map((i) => i.id).join() === 'ghe_thu,den' &&
        JSON.stringify(ss.settings.items[1].size) === '[1,2,0.5]' && sv2.meshes === 2 && sv2.list[0].drawn === 20);
  await page.locator('#rd-scatter-items button[data-scatter-remove="den"]').click();
  ss = await last('render_scatter_save');
  check('Bỏ Đèn bàn khỏi vùng: còn 1 loại', ss.settings.items.map((i) => i.id).join() === 'ghe_thu' && (await state(page)).scatter.meshes === 1);
  await page.evaluate((d) => VGD.onRenderScatterSaved({ pid: d.pid, seq: d.seq, error: 'Không lưu được vùng rải: khóa' }), ss);
  sv2 = (await state(page)).scatter;
  check('lưu lỗi: báo lỗi, về bản trong model (10 / m², kiểu 3, xoay)', sv2.pending === 0 && sv2.list[0].settings.density === 10 &&
        sv2.list[0].settings.seed === 3 && sv2.list[0].settings.rotate === true && (await page.locator('#render-msg').textContent()).includes('Không lưu được vùng rải'));
  await page.locator('#rd-scatter-add').click();
  check('Tạo vùng rải: gửi Ruby thiết lập mặc định', JSON.stringify((await last('render_scatter_add')).settings) ===
        JSON.stringify({ items: [], rotate: true, density: 2, scaleMin: 80, scaleMax: 120, seed: 1 }));
  await page.locator('#rd-scatter-list .rd-item-name').first().click();
  await page.evaluate((pid) => VGD.onRenderScatterResult({ pid: pid }), sp);
  await send(page, scatModel, 50000);
  check('vùng vừa tạo tới cùng model: chọn vùng đó', (await state(page)).scatter.selected === sp && await page.locator('#rd-scatter-edit').isVisible());
  await page.evaluate(() => VGD.onRenderScatterResult({ error: 'Không tạo được vùng rải: Hãy chọn đúng một nhóm' }));
  check('tạo lỗi: báo lỗi', (await page.locator('#render-msg').textContent()).includes('Hãy chọn đúng một nhóm'));
  await page.locator('#rd-scatter-delete').click();
  check('Bỏ vùng rải: gửi Ruby pid, bỏ chọn', (await last('render_scatter_delete')).pid === sp && (await state(page)).scatter.selected === null &&
        await page.locator('#rd-scatter-edit').isHidden());
  await page.locator('#rd-lib-close').click();
  await send(page, litModel, 50000); // các phần sau chạy trên model đèn như trước
  check('đổi model: bỏ mô hình cũ, vùng rải cũ', (await state(page)).assets.placed.length === 0 && (await state(page)).scatter.list.length === 0 &&
        (await state(page)).scatter.meshes === 0);

  // ---- Hậu kỳ (0.20.0-beta.16): mặc định tắt hết (vẽ thẳng như trước); mức Thấp không chạy hậu kỳ.
  await page.locator('#rd-tab-post').click();
  let pd = (await state(page)).post;
  check('tab Hiệu ứng: mặc định tắt hết, chưa tạo bộ hậu kỳ', !pd.on && !pd.created && (await page.locator('#rd-ao-on').getAttribute('aria-checked')) === 'false');
  // Phơi sáng ở tab Hiệu ứng như D5 (0.20.0-beta.53): cùng một giá trị với ô ở bảng Camera (ô ở Camera giữ làm lối tắt).
  await page.locator('#rd-post-exposure-num').fill('1,5');
  await page.locator('#rd-post-exposure-num').press('Enter');
  check('tab Hiệu ứng có Phơi sáng: đổi ở đây thì ô ở bảng Camera đổi theo', Math.abs((await state(page)).exposure - Math.pow(2, 1.5)) < 1e-6 &&
        (await page.locator('#rd-exposure-num').inputValue()) === '1,5' && (await page.locator('#rd-post-exposure').inputValue()) === '1.5');
  await page.locator('#rd-post-exposure').fill('0');
  check('kéo thanh Phơi sáng ở tab Hiệu ứng về 0: cả hai ô về 0', (await state(page)).exposure === 1 &&
        (await page.locator('#rd-exposure-num').inputValue()) === '0,0' && (await page.locator('#rd-post-exposure-num').inputValue()) === '0,0');
  await page.locator('#rd-ao-on').click();
  pd = (await state(page)).post;
  check('bật AO: nhóm AO tự mở ra (beta.57, nhóm gập theo nút gạt)', (await state(page)).panels.folds.ao === true &&
        await page.locator('#rd-fold-body-ao').isVisible(), JSON.stringify((await state(page)).panels.folds));
  check('bật AO: chạy qua bộ hậu kỳ, vẫn vẽ ra hình, lưu', pd.on && pd.created && pd.ao.enabled && !pd.bloom.enabled && pd.passes === 4 &&
        (await last('render_env_save')).settings.ao.on === true &&
        (await page.locator('#rd-ao-on').getAttribute('aria-checked')) === 'true' && (await page.evaluate(() => VGDRender.colors())) > 3);
  check('AO mức Cao (beta.39): 32 mẫu, khử nhiễu 32 mẫu', pd.ao.samples === 32 && pd.ao.pdSamples === 32, JSON.stringify(pd.ao));
  await page.locator('#rd-quality button[data-quality="medium"]').click();
  pd = (await state(page)).post;
  check('AO mức Vừa: 16 mẫu như cũ (nhanh)', pd.ao.samples === 16 && pd.ao.pdSamples === 16);
  await page.locator('#rd-quality button[data-quality="high"]').click();
  await page.locator('#rd-bloom-on').click();
  await page.locator('#rd-bloom-strength-num').fill('1.5');
  await page.locator('#rd-bloom-strength-num').press('Enter');
  await page.locator('#rd-ao-radius-num').fill('1.2');
  await page.locator('#rd-ao-radius-num').press('Enter');
  pd = (await state(page)).post;
  let ps = (await last('render_env_save')).settings;
  check('bật bloom, độ mạnh 1,5, tầm AO 1,2 m: áp dụng và lưu', pd.bloom.enabled && pd.bloom.strength === 1.5 && Math.abs(pd.ao.radius - 1.2) < 1e-6 &&
        ps.bloom.on === true && ps.bloom.strength === 1.5 && ps.ao.radius === 1.2);
  await page.locator('#rd-ao-on').click();
  await page.locator('#rd-bloom-on').click();
  pd = (await state(page)).post;
  check('tắt cả AO và bloom: vẽ thẳng như trước, khóa thanh kéo', !pd.on && (await last('render_env_save')).settings.ao.on === false &&
        await page.locator('#rd-ao-intensity').isDisabled() && (await page.evaluate(() => VGDRender.colors())) > 3);
  await page.locator('#rd-ao-on').click();
  // Phản chiếu màn hình và khử răng cưa cao (0.20.0-beta.17).
  await page.locator('#rd-ssr-on').click();
  await page.locator('#rd-ssr-distance-num').fill('20');
  await page.locator('#rd-ssr-distance-num').press('Enter');
  const ssrColors = await page.evaluate(() => VGDRender.colors());
  pd = (await state(page)).post;
  ps = (await last('render_env_save')).settings;
  check('bật SSR, tầm 20 m: SSR thay lượt vẽ thường, vẫn ra hình, lưu', pd.on && pd.ssr.enabled && !pd.ssr.renderPass && pd.ssr.maxDistance === 20 &&
        typeof pd.ssr.selects === 'number' && ssrColors > 3 && ps.ssr.on === true && ps.ssr.distance === 20);
  await page.locator('#rd-smaa-on').click();
  pd = (await state(page)).post;
  check('khử răng cưa Cao: thêm SMAA sau cùng, lưu', pd.smaa.enabled && pd.smaa.last && (await last('render_env_save')).settings.smaa.on === true &&
        (await page.evaluate(() => VGDRender.colors())) > 3);
  await page.locator('#rd-ssr-on').click();
  await page.locator('#rd-smaa-on').click();
  pd = (await state(page)).post;
  check('tắt SSR và SMAA: về lượt vẽ thường', !pd.ssr.enabled && pd.ssr.renderPass && !pd.smaa.enabled &&
        await page.locator('#rd-ssr-opacity').isDisabled());
  // Độ sâu trường ảnh và tối viền (0.20.0-beta.18).
  check('DOF tắt: khóa nút Lấy nét giữa khung', await page.locator('#rd-dof-center').isDisabled());
  await page.locator('#rd-dof-on').click();
  await page.locator('#rd-dof-blur-num').fill('1');
  await page.locator('#rd-dof-blur-num').press('Enter');
  await page.locator('#rd-dof-center').click();
  pd = (await state(page)).post;
  ps = (await last('render_env_save')).settings;
  check('bật DOF, độ nhòe 1, lấy nét giữa khung: khoảng lấy nét theo vật giữa khung, lưu', pd.dof.enabled && ps.dof.on === true && ps.dof.blur === 1 &&
        ps.dof.focus > 0.2 && ps.dof.focus < 200 && Math.abs(pd.dof.focus - ps.dof.focus) < 1e-9 && Math.abs(pd.dof.aperture - 0.004) < 1e-9 &&
        (await page.evaluate(() => VGDRender.colors())) > 3);
  await page.locator('#rd-vignette-on').click();
  pd = (await state(page)).post;
  check('bật tối viền: sau OutputPass, SMAA vẫn cuối nếu có, lưu', pd.vignette.enabled && pd.vignette.afterOutput && pd.vignette.darkness === 0.6 &&
        (await last('render_env_save')).settings.vignette.on === true && (await page.evaluate(() => VGDRender.colors())) > 3);
  await page.locator('#rd-dof-on').click();
  await page.locator('#rd-vignette-on').click();
  pd = (await state(page)).post;
  check('tắt DOF và tối viền', !pd.dof.enabled && !pd.vignette.enabled && (await last('render_env_save')).settings.vignette.on === false);
  // Chỉnh màu (0.20.0-beta.19): không có công tắc, khác 0 là chạy.
  await page.locator('#rd-ao-on').click(); // tắt AO: chỉ còn chỉnh màu
  check('chỉnh màu mặc định 0: nút Về mặc định khóa, không chạy hậu kỳ', await page.locator('#rd-grade-reset').isDisabled() && !(await state(page)).post.on);
  const gray0 = await page.evaluate(() => VGDRender.colors());
  await page.locator('#rd-grade-saturation-num').fill('-1');
  await page.locator('#rd-grade-saturation-num').press('Enter');
  pd = (await state(page)).post;
  ps = (await last('render_env_save')).settings;
  check('bão hòa -1: chạy chỉnh màu sau OutputPass, lưu', pd.on && pd.grade.enabled && pd.grade.afterOutput && pd.grade.saturation === -1 &&
        ps.grade.saturation === -1 && (await page.evaluate(() => VGDRender.colors())) > 1 && gray0 > 1);
  // Theo D5 2.9 (0.20.0-beta.53): Vùng sáng, Vùng tối, Cân bằng trắng (K, mặc định 6500) và Tint thay "Nhiệt độ màu" -1..1.
  check('bảng Chỉnh màu: có Vùng sáng, Vùng tối, Cân bằng trắng 6500 K, Tint; bỏ ô Nhiệt độ màu cũ',
        (await page.locator('#rd-grade-kelvin-num').inputValue()) === '6500' && (await page.locator('#rd-grade-highlights').count()) === 1 &&
        (await page.locator('#rd-grade-shadows').count()) === 1 && (await page.locator('#rd-grade-tint').count()) === 1 &&
        (await page.locator('#rd-grade-temperature').count()) === 0);
  for (const [key, value] of [['kelvin', '9000'], ['tint', '0,2'], ['highlights', '-0,5'], ['shadows', '0,3']]) {
    await page.locator('#rd-grade-' + key + '-num').fill(value);
    await page.locator('#rd-grade-' + key + '-num').press('Enter');
  }
  pd = (await state(page)).post;
  ps = (await last('render_env_save')).settings;
  const wb = await page.evaluate(() => VGDRenderEnv.whiteBalance(9000, 0.2));
  const nearNum = (a, b) => Math.abs(a - b) < 1e-9; // làm tròn theo bước có thể ra 0.30000000000000004
  check('9000 K, Tint 0,2, Vùng sáng -0,5, Vùng tối 0,3: vào bộ chỉnh màu, lưu', pd.grade.enabled && nearNum(pd.grade.highlights, -0.5) &&
        nearNum(pd.grade.shadows, 0.3) && pd.grade.balance.every((v, i) => Math.abs(v - wb[i]) < 1e-6) && pd.grade.balance[0] > pd.grade.balance[2] &&
        ps.grade.kelvin === 9000 && nearNum(ps.grade.tint, 0.2) && nearNum(ps.grade.highlights, -0.5) && nearNum(ps.grade.shadows, 0.3), JSON.stringify(pd.grade));
  await page.locator('#rd-grade-reset').click();
  pd = (await state(page)).post;
  check('Về mặc định: về 6500 K, còn lại 0, thôi chạy hậu kỳ, lưu', !pd.on && !pd.grade.enabled &&
        JSON.stringify((await last('render_env_save')).settings.grade) ===
        JSON.stringify({ contrast: 0, saturation: 0, highlights: 0, shadows: 0, kelvin: 6500, tint: 0, sharpen: 0 }));
  // ---- Theo D5 2.9 (0.20.0-beta.54): Tự phơi sáng, Lóa ống kính, Lệch màu viền.
  const order = (p) => p.order.join();
  await page.locator('#rd-chroma-on').click();
  pd = (await state(page)).post;
  check('bật Lệch màu viền: chạy sau chỉnh màu, trước tối viền, độ mạnh 2,5, lưu', pd.on && pd.chroma.enabled && pd.chroma.strength === 2.5 &&
        pd.order.indexOf('chroma') > pd.order.indexOf('output') && (await last('render_env_save')).settings.chroma.on === true &&
        (await page.evaluate(() => VGDRender.colors())) > 1, order(pd));
  await page.locator('#rd-chroma-strength-num').fill('5');
  await page.locator('#rd-chroma-strength-num').press('Enter');
  check('Lệch màu viền độ mạnh 5: áp dụng, lưu', (await state(page)).post.chroma.strength === 5 &&
        (await last('render_env_save')).settings.chroma.strength === 5);
  await page.locator('#rd-chroma-on').click();
  check('tắt Lệch màu viền: thôi chạy, khóa ô độ mạnh', !(await state(page)).post.on && await page.locator('#rd-chroma-strength').isDisabled());
  // Lóa ống kính: chỉ khi thấy mặt trời trên bầu trời Trời quang / Chiều tà, không bị vật che (dò tia tới mặt trời).
  await page.locator('#rd-sky-modes button[data-sky="clear"]').click();
  await page.locator('#rd-flare-on').click();
  let sd = await state(page);
  const mid = sd.bounds[0].map((v, i) => (v + sd.bounds[1][i]) / 2);
  const toward = (from, dir) => page.evaluate((a) => VGDRender.aimTest(a.from, a.from.map((v, i) => v + a.dir[i] * 10)), { from: from, dir: dir });
  await toward(mid.map((v, i) => v + sd.env.dir[i] * 400), sd.env.dir);
  await page.waitForTimeout(200);
  sd = await state(page);
  check('bật Lóa ống kính, nhìn thẳng mặt trời (không vật che): lóa chạy sau chỉnh màu, mặt trời giữa khung, lưu',
        sd.post.on && sd.post.flare.enabled && sd.post.flare.visible === 1 && Math.abs(sd.post.flare.sun[0] - 0.5) < 0.05 &&
        Math.abs(sd.post.flare.sun[1] - 0.5) < 0.05 && sd.post.order.indexOf('flare') > sd.post.order.indexOf('output') &&
        (await last('render_env_save')).settings.flare.on === true, JSON.stringify(sd.post.flare));
  await toward(mid.map((v, i) => v + sd.env.dir[i] * 400), sd.env.dir.map((v) => -v));
  await page.waitForTimeout(200);
  sd = await state(page);
  check('quay lưng về mặt trời: không lóa', sd.post.flare.visible === 0 && !sd.post.flare.enabled, JSON.stringify(sd.post.flare));
  await page.locator('#rd-sky-modes button[data-sky="studio"]').click();
  await toward(mid.map((v, i) => v + sd.env.dir[i] * 400), sd.env.dir);
  await page.waitForTimeout(200);
  sd = await state(page);
  check('Phòng chụp (không có mặt trời trên nền): không lóa', sd.post.flare.visible === 0 && !sd.post.flare.enabled, JSON.stringify(sd.post.flare));
  await page.locator('#rd-flare-on').click();
  check('tắt Lóa ống kính: lưu', (await last('render_env_save')).settings.flare.on === false);
  await page.evaluate(() => document.getElementById('render-fit').click()); // trả góc nhìn cả model cho phần sau
  // Tự phơi sáng: đo độ sáng khung vừa vẽ, chỉnh dần về mức giữa; ô Phơi sáng thành bù trừ thêm.
  check('Tự phơi sáng mặc định tắt', !(await state(page)).autoexp.on && (await page.locator('#rd-autoexp-on').getAttribute('aria-checked')) === 'false');
  await page.locator('#rd-autoexp-on').click();
  // Máy CI vẽ bằng phần mềm, mỗi khung chậm: chờ tới khi mức tự chỉnh gần đứng yên (lệch đích dưới 0,12 EV, tối đa 15 s) thay vì chờ cố định.
  // Mức đích = mức giữa × 2^(ô Phơi sáng): ô Phơi sáng là bù trừ, Tự phơi sáng không được kéo ngược lại.
  const settled = (a, bias) => Math.abs(Math.log2(a.measured / (a.target * Math.pow(2, bias)))) < 0.4 || Math.abs(a.ev) >= a.range;
  const waitSettled = (bias) => page.waitForFunction((b) => {
    const a = window.VGD.__render().state.autoexp;
    return a.measured > 0 && (Math.abs(Math.log2(a.measured / (a.target * Math.pow(2, b)))) < 0.12 || Math.abs(a.ev) >= a.range);
  }, bias, { timeout: 15000 }).catch(() => {});
  await waitSettled(0);
  sd = await state(page);
  check('bật Tự phơi sáng: độ sáng khung về gần mức giữa, phơi sáng = 2^(ô Phơi sáng + mức tự chỉnh), lưu',
        sd.autoexp.on && sd.autoexp.measured > 0 && settled(sd.autoexp, 0) && Math.abs(sd.exposure - Math.pow(2, sd.nav.exposure + sd.autoexp.ev)) < 1e-6 &&
        (await last('render_env_save')).settings.autoexp.on === true, JSON.stringify(sd.autoexp));
  const autoLum = sd.autoexp.measured;
  await page.locator('#rd-post-exposure-num').fill('1');
  await page.locator('#rd-post-exposure-num').press('Enter');
  await waitSettled(1);
  await page.waitForTimeout(500);
  sd = await state(page);
  // Đo trên khung đã qua tone mapping (ACES, không tuyến tính): khung sáng gấp đôi mức giữa, mức tự chỉnh được phép dời theo.
  check('Tự phơi sáng + bù 1 EV: sáng hơn mức tự chỉnh 1 EV', Math.abs(sd.exposure - Math.pow(2, 1 + sd.autoexp.ev)) < 1e-6 &&
        settled(sd.autoexp, 1) && sd.autoexp.measured > autoLum * 1.4,
        JSON.stringify({ autoexp: sd.autoexp, exposure: sd.exposure, before: autoLum }));
  await page.locator('#rd-autoexp-on').click();
  await page.locator('#rd-post-exposure-num').fill('0');
  await page.locator('#rd-post-exposure-num').press('Enter');
  sd = await state(page);
  check('tắt Tự phơi sáng: phơi sáng chỉ theo ô Phơi sáng, lưu', !sd.autoexp.on && sd.exposure === 1 &&
        (await last('render_env_save')).settings.autoexp.on === false);
  await page.locator('#rd-ao-on').click();
  await page.locator('#rd-quality button[data-quality="low"]').click();
  pd = (await state(page)).post;
  check('chất lượng Thấp: không chạy hậu kỳ, có nhắc', !pd.on && !pd.effects && (await page.locator('#rd-post-hint').textContent()).includes('Thấp'));
  await page.locator('#rd-quality button[data-quality="high"]').click();
  check('về Cao: chạy lại AO', (await state(page)).post.on);

  // ---- Quay view mượt khi đồng bộ góc nhìn (0.20.0-beta.36, anh báo lag): camera SketchUp đổi liên tục thì vẽ nhẹ (bỏ hậu
  // kỳ, không vẽ lại bản đồ bóng), yên 0,25 giây thì vẽ lại đủ chất lượng. Đo một loạt 30 khung có và không có vẽ nhẹ.
  const syncRun = (light) => page.evaluate(async (light) => {
    VGDRender.syncLight(light);
    const frame = () => new Promise((resolve) => requestAnimationFrame(resolve));
    const draws0 = Object.assign({}, VGD.__render().state.view.draws);
    await frame();
    const t0 = performance.now();
    let eye = null;
    for (let i = 0; i < 30; i++) {
      const a = i / 15;
      eye = [8 * Math.cos(a), 3, 8 * Math.sin(a)];
      VGD.onRenderCamera({ eye: eye, target: [0, 0, 0], up: [0, 1, 0], fov: 50, perspective: true, fov_is_height: true });
      await frame();
    }
    const ms = (performance.now() - t0) / 30;
    const during = VGD.__render().state.view;
    await new Promise((resolve) => setTimeout(resolve, 450));
    await frame();
    await frame();
    const after = VGD.__render().state;
    return { ms: Math.round(ms * 10) / 10, light: during.draws.light - draws0.light, full: after.view.draws.full - draws0.full,
      lightDuring: during.light, lightAfter: after.view.light, eye: eye, cam: after.camera.position, post: after.post.on };
  }, light);
  const syncFull = await syncRun(false);
  const syncFast = await syncRun(true);
  const near = (a, b) => a.every((v, i) => Math.abs(v - b[i]) < 1e-6);
  check('quay view khi đồng bộ (chất lượng Cao, có AO): vẽ nhẹ trong lúc quay, camera theo đúng từng lần',
        syncFast.post && syncFast.lightDuring && syncFast.light >= 20 && syncFast.full <= 2 && near(syncFast.cam, syncFast.eye));
  check('dừng quay 0,25 giây: vẽ lại đủ chất lượng (hậu kỳ, bóng)', !syncFast.lightAfter && syncFast.full >= 1);
  check('tắt vẽ nhẹ (như bản cũ): mỗi khung vẽ đủ', syncFull.light === 0 && syncFull.full >= 20 && near(syncFull.cam, syncFull.eye));
  console.log('ĐO quay view đồng bộ: vẽ đủ ' + syncFull.ms + ' ms/khung, vẽ nhẹ ' + syncFast.ms + ' ms/khung' +
              (syncFast.ms > 0 ? ' (nhanh hơn ' + (syncFull.ms / syncFast.ms).toFixed(1) + ' lần)' : ''));
  await page.locator('#rd-ao-on').click();
  check('tắt AO: thôi chạy hậu kỳ (phần sau đo như trước)', !(await state(page)).post.on);

  // ---- Xuất ảnh (0.20.0-beta.20): vẽ lại góc đang xem ở cỡ lớn, từng mảnh, cộng dồn nhiều khung; gửi Ruby từng đoạn.
  await page.evaluate(() => {
    window.__out = [];
    window.__fake = {
      render_out_part: (json) => {
        const d = JSON.parse(json);
        window.__out.push(d);
        setTimeout(() => VGD.onRenderOutAck({ key: d.key, index: d.index }), 0);
      },
      render_out_end: () => setTimeout(() => VGD.onRenderOutDone({ folder: 'C:/anh', files: ['mau-render.png'] }), 0)
    };
  });
  await page.locator('#rd-mode-image').click();
  let od = (await state(page)).out;
  check('chế độ Ảnh: bảng xuất dưới khung; mặc định 4K theo khung, 8 khung cộng dồn, PNG; ghi cỡ ảnh', od.settings.size === '4k' && od.settings.aspect === 'frame' &&
        od.settings.samples === 8 && od.settings.format === 'png' && od.size.width === 3840 &&
        (await page.locator('#rd-out-info').textContent()).startsWith('3840 × ' + od.size.height) && await page.locator('#rd-out-image').isEnabled());
  await page.locator('#rd-out-size').selectOption('fhd');
  await page.locator('#rd-out-samples').selectOption('1');
  od = (await state(page)).out;
  check('chọn Full HD, 1 khung: nhớ cho lần sau', od.size.width === 1920 && od.settings.samples === 1 &&
        JSON.parse(await page.evaluate(() => localStorage.getItem('vgd.render.output'))).size === 'fhd');
  await page.locator('#rd-out-aspect').selectOption('1:1');
  od = (await state(page)).out;
  check('tỉ lệ 1:1: 1920 × 1920', od.size.width === 1920 && od.size.height === 1920);
  await page.locator('#rd-out-aspect').selectOption('frame');
  // ---- Tỉ lệ khung hình theo từng góc nhìn (0.20.0-beta.45, như D5): chọn góc nhìn / Scene ở cột trái thì ô Tỉ lệ lưu theo
  // góc đó, khung xem hiện khung tỉ lệ, ảnh xuất đúng phần trong khung.
  const aspPage = { id: 'su-0', name: 'Phòng khách', aspect: '9:16',
    camera: { eye: [4, 1.5, 4], target: [0, 1, 0], up: [0, 1, 0], fov: 40, perspective: true, fov_is_height: true } };
  const aspSaved = [{ id: 'v1', name: 'Góc 1', eye: [4, 1.5, 4], target: [0, 1, 0], fov: 45, two_point: false }];
  await page.evaluate((d) => VGD.onRenderViews({ pages: [d.p], saved: d.s }), { p: aspPage, s: aspSaved });
  check('chưa chọn góc nhìn: tỉ lệ chung, không có khung tỉ lệ, không có nút Bỏ chọn',
        await page.locator('#rd-frame').isHidden() && await page.locator('#rd-out-aspect-clear').isHidden() &&
        (await page.locator('#rd-out-aspect-for').textContent()).includes('chung'));
  await page.locator('#rd-saved .rd-item-name').first().click();
  check('chọn góc đã lưu: đánh dấu đang chọn, ô Tỉ lệ ghi theo góc nhìn đó',
        (await page.locator('#rd-saved .rd-item').first().getAttribute('aria-current')) === 'true' &&
        (await state(page)).views.active === 'v1' && (await page.locator('#rd-out-aspect-for').textContent()).includes('Góc 1') &&
        await page.locator('#rd-out-aspect-clear').isVisible());
  await page.locator('#rd-out-aspect').selectOption('1:1');
  const aspSave = await lastSave();
  check('đổi Tỉ lệ khi đang chọn góc nhìn: gửi Ruby lưu vào góc đó, tỉ lệ chung giữ Theo khung',
        aspSave && aspSave[0].id === 'v1' && aspSave[0].aspect === '1:1' &&
        JSON.parse(await page.evaluate(() => localStorage.getItem('vgd.render.output'))).aspect === 'frame');
  await page.evaluate((d) => VGD.onRenderViews({ pages: [d.p], saved: d.s, message: 'Đã lưu' }), { p: aspPage, s: aspSave });
  const aspBox = async (sel) => page.locator(sel).boundingBox();
  let fb = await aspBox('#rd-frame');
  let vb = await aspBox('#rd-view');
  od = (await state(page)).out;
  check('góc 1:1: ảnh 1920 × 1920, khung vuông giữa khung xem, cao bằng khung xem',
        od.size.width === 1920 && od.size.height === 1920 && (await page.locator('#rd-out-aspect').inputValue()) === '1:1' &&
        fb && Math.abs(fb.width - fb.height) <= 2 && Math.abs(fb.height - vb.height) <= 2 &&
        Math.abs((fb.x - vb.x) - (vb.x + vb.width - fb.x - fb.width)) <= 2, JSON.stringify({ fb, vb }));
  await page.locator('#rd-pages .rd-item-name').first().click();
  od = (await state(page)).out;
  check('chọn Scene có tỉ lệ 9:16: ô Tỉ lệ đổi theo, ảnh 1080 × 1920',
        (await page.locator('#rd-out-aspect').inputValue()) === '9:16' && od.size.width === 1080 && od.size.height === 1920 &&
        (await state(page)).views.active === 'su-0');
  await page.locator('#rd-out-aspect').selectOption('16:9');
  const pa = await page.evaluate(() => {
    const c = window.__calls.filter((x) => x.name === 'render_page_aspect').pop();
    return c ? JSON.parse(c.args[0]) : null;
  });
  fb = await aspBox('#rd-frame');
  // Khung xem có thể rộng hơn hay hẹp hơn 16:9 tùy cỡ cửa sổ: rộng hơn thì khung cắt hai bên, hẹp hơn thì cắt trên dưới
  // (cả hai cách tính đã có test riêng ở test_render_output.cjs, frameFit).
  const vr = vb.width / vb.height, wide = 16 / 9 > vr;
  check('đổi Tỉ lệ khi chọn Scene: gửi Ruby lưu theo Scene (id, tên, tỉ lệ); khung 16:9 vừa khung xem (' + (wide ? 'cắt trên dưới' : 'cắt hai bên') + ')',
        pa && pa.id === 'su-0' && pa.name === 'Phòng khách' && pa.aspect === '16:9' &&
        (wide ? Math.abs(fb.width - vb.width) <= 2 : Math.abs(fb.height - vb.height) <= 2) &&
        Math.abs(fb.width / fb.height - 16 / 9) < 0.02, JSON.stringify({ pa, fb, vb }));
  await page.evaluate(() => { window.__out = []; VGDRender.setOutTile(0); });
  const aspBegins = await calls(page, 'render_out_begin');
  await page.locator('#rd-out-image').click();
  await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, aspBegins);
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'png', name: 'asp.png' }));
  await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 240000 });
  const aspLast = (await state(page)).out.last;
  const af = aspLast.fit;
  check('xuất khi chọn Scene 16:9: ảnh 1920 × 1080 đúng phần trong khung',
        aspLast.width === 1920 && aspLast.height === 1080 && af &&
        (wide ? af.w === 1 && af.x === 0 && Math.abs(af.h - vr / (16 / 9)) < 0.01 && Math.abs(af.y - (1 - af.h) / 2) < 0.01
              : af.h === 1 && af.y === 0 && Math.abs(af.w - (16 / 9) / vr) < 0.01 && Math.abs(af.x - (1 - af.w) / 2) < 0.01) &&
        Math.abs(af.w / af.h * vr - 16 / 9) < 0.02, JSON.stringify({ aspLast, vb }));
  await page.locator('#rd-out-aspect-clear').click();
  check('Bỏ chọn góc nhìn: về tỉ lệ chung Theo khung, hết khung tỉ lệ, hết đánh dấu',
        (await page.locator('#rd-out-aspect').inputValue()) === 'frame' && await page.locator('#rd-frame').isHidden() &&
        (await page.locator('#rd-pages .rd-item[aria-current="true"]').count()) === 0 && (await state(page)).views.active === null);
  await page.locator('#rd-saved .rd-item-name').first().click();
  await page.evaluate(() => VGD.onRenderViews({ pages: [], saved: [] }));
  check('góc đang chọn bị xóa: tự bỏ chọn, về tỉ lệ chung', (await state(page)).views.active === null &&
        (await page.locator('#rd-out-aspect').inputValue()) === 'frame');
  // Một lần xuất: tile = cạnh mảnh (hook kiểm thử), Ruby giả chọn nơi lưu rồi trả lời từng đoạn.
  const exportOnce = async (tile, format) => {
    await page.evaluate((t) => { window.__out = []; VGDRender.setOutTile(t); }, tile);
    const begins = await calls(page, 'render_out_begin');
    await page.locator('#rd-out-image').click();
    await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, begins);
    await page.evaluate((f) => VGD.onRenderOut({ ok: true, format: f, name: 'mau-render.' + f }), format || 'png');
    await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 240000 });
    return page.evaluate(() => ({ last: VGDRender.debug().out.last, b64: window.__out.map((p) => p.data).join(''), parts: window.__out.length,
      keys: window.__out.map((p) => p.key + '.' + p.ext), ordered: window.__out.every((p, i) => p.index === i),
      done: window.__out.length > 0 && window.__out[window.__out.length - 1].done && window.__out.slice(0, -1).every((p) => !p.done) }));
  };
  // So hai ảnh PNG (base64): cỡ, sai khác trung bình mỗi kênh, số màu.
  const compare = (a, b) => page.evaluate(async ({ a, b }) => {
    const load = async (b64) => {
      const img = await createImageBitmap(await (await fetch('data:image/png;base64,' + b64)).blob());
      const c = document.createElement('canvas');
      c.width = img.width;
      c.height = img.height;
      const x = c.getContext('2d');
      x.drawImage(img, 0, 0);
      return { w: img.width, h: img.height, d: x.getImageData(0, 0, img.width, img.height).data };
    };
    const A = await load(a);
    const B = await load(b);
    let sum = 0;
    const colors = new Set();
    for (let i = 0; i < A.d.length; i += 4) {
      for (let k = 0; k < 3; k++) sum += Math.abs(A.d[i + k] - B.d[i + k]);
      if (i % 64 === 0) colors.add(A.d[i] >> 3 << 10 | A.d[i + 1] >> 3 << 5 | A.d[i + 2] >> 3);
    }
    return { w: A.w, h: A.h, same: A.w === B.w && A.h === B.h, mean: sum / (A.d.length / 4 * 3), colors: colors.size };
  }, { a: a, b: b });
  const camBefore = (await state(page)).camera;
  const one = await exportOnce(4096);
  const begin = await last('render_out_begin');
  check('Xuất ảnh: hỏi Ruby nơi lưu (ảnh, PNG, 1920)', begin.kind === 'image' && begin.format === 'png' && begin.width === 1920);
  check('xuất Full HD một mảnh: đủ cỡ, gửi từng đoạn đúng thứ tự, đoạn cuối đánh dấu xong, ghi file chính', one.last.width === 1920 &&
        one.last.tiles === 1 && one.last.samples === 1 && one.parts >= 1 && one.ordered && one.done && one.keys.every((k) => k === '.png') &&
        one.b64.startsWith('iVBORw0KGgo'));
  const camAfter = (await state(page)).camera;
  check('xuất xong: khung xem về như cũ (máy ảnh, không còn vẽ mảnh), báo đã lưu', JSON.stringify(camAfter) === JSON.stringify(camBefore) &&
        !(await state(page)).out.rendering && (await page.locator('#render-msg').textContent()).includes('mau-render.png') &&
        await page.locator('#rd-out-run').isHidden());
  const tiled = await exportOnce(256);
  let cmp = await compare(one.b64, tiled.b64);
  check('xuất từng mảnh 256: ' + tiled.last.tiles + ' mảnh, ghép lại giống ảnh một mảnh (sai khác ' + cmp.mean.toFixed(2) + ')',
        tiled.last.tiles > 20 && cmp.same && cmp.w === 1920 && cmp.mean < 1 && cmp.colors > 5);
  // ---- Thứ phụ trợ không lọt vào file xuất (0.20.0-beta.32): dấu đèn, viền chọn đối tượng chỉ hiện trên khung xem.
  await page.locator('#rd-pick-model').click();
  const hbox = await page.locator('#render-canvas').boundingBox();
  const hspot = await page.evaluate((b) => {
    for (let gy = 1; gy < 24; gy++) {
      for (let gx = 1; gx < 24; gx++) {
        const x = b.x + b.width * gx / 24;
        const y = b.y + b.height * gy / 24;
        const info = VGDRender.pickInfo(x, y);
        if (info && info.top === 'render-canvas' && info.first.length && typeof info.first[0].pid === 'number') return { x: x, y: y };
      }
    }
    return null;
  }, hbox);
  if (hspot) await page.mouse.click(hspot.x, hspot.y);
  let hv = await state(page);
  check('Chọn đối tượng trước khi xuất: dấu đèn và viền chọn đang hiện trên khung', !!hspot && hv.helpers.markers > 0 && hv.helpers.box,
        JSON.stringify(hv.helpers));
  await exportOnce(4096);
  hv = await state(page);
  check('xuất ảnh: lúc vẽ không có dấu đèn, viền chọn; xong hiện lại trên khung', hv.out.helpers === 0 && hv.helpers.markers > 0 && hv.helpers.box,
        JSON.stringify({ out: hv.out.helpers, now: hv.helpers }));
  await page.evaluate(() => { window.__out = []; VGDRender.setOutTile(4096); });
  const hn0 = await calls(page, 'render_out_begin');
  await page.locator('#rd-out-pano').click();
  await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, hn0);
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'png', name: 'mau-render-360.png' }));
  await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 240000 });
  hv = await state(page);
  check('xuất ảnh 360°: lúc chụp không có dấu đèn, viền chọn; xong hiện lại', hv.out.helpers === 0 && hv.helpers.markers > 0 && hv.helpers.box,
        JSON.stringify({ out: hv.out.helpers, now: hv.helpers }));
  // Phím L (D5): ẩn / hiện mọi dấu (đèn); Alt + L: hiện tầm chiếu của đèn. Cả hai không lọt vào file xuất.
  await page.evaluate(() => document.activeElement && document.activeElement.blur());
  await page.keyboard.press('l');
  check('L: ẩn mọi dấu đèn (vẫn ở Chọn đối tượng)', (await state(page)).helpers.markers === 0 && (await state(page)).panels.pick === 'model');
  await page.keyboard.press('l');
  check('L lần nữa: hiện lại dấu đèn', (await state(page)).helpers.markers > 0);
  await page.keyboard.press('Alt+l');
  hv = await state(page);
  check('Alt + L: hiện tầm chiếu của đèn (mỗi đèn đang bật một hình)', hv.helpers.ranges > 0 && hv.helpers.ranges <= hv.lights.list.length, JSON.stringify(hv.helpers));
  await exportOnce(4096);
  hv = await state(page);
  check('xuất ảnh khi đang hiện tầm đèn: lúc vẽ không có, xong hiện lại', hv.out.helpers === 0 && hv.helpers.ranges > 0, JSON.stringify({ out: hv.out.helpers, now: hv.helpers }));
  await page.keyboard.press('Alt+l');
  check('Alt + L lần nữa: ẩn tầm đèn', (await state(page)).helpers.ranges === 0);
  // ---- Chọn hai chiều (0.20.0-beta.34): chọn nhóm / component trong SketchUp thì khung render hiện viền và Thuộc tính.
  const selPid = hv.picked.pid;
  const lightPid = hv.lights.list[0].pid;
  await page.locator('#rd-pick-mat').click();
  await page.locator('#rd-tab-env').click();
  await page.evaluate(() => VGD.onRenderSelection({ pid: null }));
  let selState = await state(page);
  check('SketchUp bỏ chọn: khung render bỏ đối tượng đang chọn', selState.picked.pid === null, JSON.stringify(selState.picked));
  const oi0 = await calls(page, 'render_object_info');
  await page.evaluate((p) => VGD.onRenderSelection({ pid: p }), selPid);
  selState = await state(page);
  check('chọn nhóm / component trong SketchUp: khung render chuyển Chọn đối tượng, hiện viền, mở Thuộc tính, xin thông tin',
        typeof selPid === 'number' && selState.picked.pid === selPid && selState.panels.pick === 'model' && !!selState.picked.box && selState.helpers.box &&
        selState.panels.tab === 'props' && selState.panels.props === 'object' && await page.locator('#rd-props-object').isVisible() &&
        (await calls(page, 'render_object_info')) === oi0 + 1, JSON.stringify({ selPid, picked: selState.picked, panels: selState.panels }));
  await page.evaluate((p) => VGD.onRenderSelection({ pid: p }), selPid);
  check('SketchUp báo lại cùng đối tượng (vd. sau nút Chọn trong SketchUp): không làm lại', (await calls(page, 'render_object_info')) === oi0 + 1);
  await page.evaluate(() => VGD.onRenderSelection({ pid: 987654321 }));
  check('đối tượng không có trong khung render: giữ nguyên', (await state(page)).picked.pid === selPid);
  await page.evaluate((p) => VGD.onRenderSelection({ pid: p }), lightPid);
  selState = await state(page);
  check('chọn đèn trong SketchUp: khung render chọn đèn đó, Thuộc tính đèn', selState.lights.selected === lightPid && selState.picked.pid === null &&
        selState.panels.props === 'light' && selState.panels.tab === 'props', JSON.stringify({ lights: selState.lights.selected, panels: selState.panels }));
  await page.evaluate(() => VGD.onRenderSelection({ pid: null }));
  // ---- Chọn nhiều đối tượng (0.20.0-beta.42), như SketchUp: Ctrl + bấm thêm, Shift + bấm thêm / bớt, Ctrl + Shift + bấm bớt.
  await page.locator('#rd-pick-model').click();
  const mbox = await page.locator('#render-canvas').boundingBox();
  const mspots = await page.evaluate((b) => {
    const found = [];
    for (let gy = 1; gy < 32 && found.length < 2; gy++) {
      for (let gx = 1; gx < 32 && found.length < 2; gx++) {
        const x = b.x + b.width * gx / 32;
        const y = b.y + b.height * gy / 32;
        const info = VGDRender.pickInfo(x, y);
        const pid = info && info.top === 'render-canvas' && info.first.length ? info.first[0].pid : null;
        if (typeof pid === 'number' && !found.some((f) => f.pid === pid)) found.push({ x: x, y: y, pid: pid });
      }
    }
    return found;
  }, mbox);
  const clickWith = async (spot, keys) => {
    for (const k of keys) await page.keyboard.down(k);
    await page.mouse.click(spot.x, spot.y);
    for (const k of keys.slice().reverse()) await page.keyboard.up(k);
  };
  const selPicks = async () => { const s = await state(page); return { list: s.picked.list, pid: s.picked.pid, boxes: s.helpers.boxes, msg: s.picked.note }; };
  check('chọn nhiều: tìm được hai đối tượng khác nhau trên khung', mspots.length === 2, JSON.stringify(mspots));
  if (mspots.length === 2) {
    const [ma, mb] = mspots;
    await clickWith(ma, []);
    let mp = await selPicks();
    check('bấm thường: chọn một đối tượng', JSON.stringify(mp.list) === JSON.stringify([ma.pid]) && mp.pid === ma.pid && mp.boxes === 1, JSON.stringify(mp));
    const mi0 = await calls(page, 'render_object_info');
    await clickWith(mb, ['Control']);
    mp = await selPicks();
    check('Ctrl + bấm: thêm đối tượng thứ hai, đối tượng chính là cái vừa bấm, hai khung viền, xin thông tin cái mới',
          JSON.stringify(mp.list) === JSON.stringify([ma.pid, mb.pid]) && mp.pid === mb.pid && mp.boxes === 2 &&
          (await calls(page, 'render_object_info')) === mi0 + 1, JSON.stringify(mp));
    check('Thuộc tính ghi số đối tượng đang chọn', (await page.locator('#rd-obj-count').textContent()).includes('2 đối tượng') &&
          await page.locator('#rd-obj-count').isVisible());
    await clickWith(mb, ['Control']);
    mp = await selPicks();
    check('Ctrl + bấm lại cái đã chọn: vẫn giữ (Ctrl chỉ thêm)', JSON.stringify(mp.list) === JSON.stringify([ma.pid, mb.pid]), JSON.stringify(mp));
    await clickWith(ma, ['Shift']);
    mp = await selPicks();
    check('Shift + bấm cái đã chọn: bỏ ra', JSON.stringify(mp.list) === JSON.stringify([mb.pid]) && mp.pid === mb.pid && mp.boxes === 1, JSON.stringify(mp));
    await clickWith(ma, ['Shift']);
    mp = await selPicks();
    check('Shift + bấm cái chưa chọn: thêm vào', JSON.stringify(mp.list) === JSON.stringify([mb.pid, ma.pid]) && mp.pid === ma.pid, JSON.stringify(mp));
    await clickWith(ma, ['Control', 'Shift']);
    mp = await selPicks();
    check('Ctrl + Shift + bấm: bỏ ra, đối tượng chính về cái còn lại', JSON.stringify(mp.list) === JSON.stringify([mb.pid]) && mp.pid === mb.pid, JSON.stringify(mp));
    await clickWith(ma, ['Control']);
    // Ruby trả thông tin đối tượng chính (nút Chọn trong SketchUp nằm trong phần thông tin, hiện khi đã có thông tin).
    await page.evaluate((pid) => VGD.onRenderObject({ pid: pid, name: 'Ghế', kind: 'component', definition: 'Ghế', tag: '', material: '',
      size: [450, 450, 900], copies: 2 }), ma.pid);
    const os0 = await calls(page, 'render_object_select');
    await page.locator('#rd-obj-select').click();
    const osel = await last('render_object_select');
    check('Chọn trong SketchUp: gửi cả danh sách, đối tượng chính', (await calls(page, 'render_object_select')) === os0 + 1 &&
          JSON.stringify(osel.pids) === JSON.stringify([mb.pid, ma.pid]) && osel.pid === ma.pid, JSON.stringify(osel));
    await clickWith(mb, []);
    mp = await selPicks();
    check('bấm thường khi đang chọn nhiều: còn đúng cái vừa bấm', JSON.stringify(mp.list) === JSON.stringify([mb.pid]) && mp.boxes === 1, JSON.stringify(mp));
    const mi1 = await calls(page, 'render_object_info');
    await page.evaluate((p) => VGD.onRenderSelection({ pid: p[0], pids: p }), [ma.pid, mb.pid]);
    mp = await selPicks();
    check('SketchUp chọn hai đối tượng: khung render chọn cả hai, hai khung viền', JSON.stringify(mp.list) === JSON.stringify([ma.pid, mb.pid]) &&
          mp.boxes === 2, JSON.stringify(mp));
    const mi2 = await calls(page, 'render_object_info');
    await page.evaluate((p) => VGD.onRenderSelection({ pid: p[0], pids: p }), [ma.pid, mb.pid]);
    check('SketchUp báo lại cùng danh sách: không làm lại', (await calls(page, 'render_object_info')) === mi2 && mi2 <= mi1 + 1);
    await page.evaluate((p) => VGD.onRenderSelection({ pid: p, pids: [p, 987654321] }), ma.pid);
    mp = await selPicks();
    check('SketchUp chọn có đối tượng không có trong khung: bỏ qua cái đó', JSON.stringify(mp.list) === JSON.stringify([ma.pid]), JSON.stringify(mp));
    await page.evaluate((p) => VGD.onRenderSelection({ pid: p[0], pids: p }), [ma.pid, lightPid]);
    mp = await selPicks();
    check('SketchUp chọn đối tượng lẫn đèn: khung render chọn đối tượng, không chọn đèn', JSON.stringify(mp.list) === JSON.stringify([ma.pid]) &&
          (await state(page)).lights.selected === null, JSON.stringify(mp));
    await page.evaluate((p) => VGD.onRenderSelection({ pid: p[0], pids: p }), [ma.pid, mb.pid]);
    await exportOnce(4096);
    const mh = await state(page);
    check('xuất ảnh khi đang chọn nhiều: lúc vẽ không có khung viền nào, xong hiện lại cả hai', mh.out.helpers === 0 && mh.helpers.boxes === 2,
          JSON.stringify({ out: mh.out.helpers, now: mh.helpers }));
  }
  await page.evaluate(() => VGD.onRenderSelection({ pid: null, pids: [] }));
  check('SketchUp bỏ chọn: khung render bỏ hết', (await state(page)).picked.list.length === 0 && (await state(page)).helpers.boxes === 0);
  await page.locator('#rd-pick-mat').click();
  await page.locator('#rd-tab-post').click();
  await page.locator('#rd-vignette-on').click();
  const vOne = await exportOnce(4096);
  const vTiled = await exportOnce(256);
  cmp = await compare(vOne.b64, vTiled.b64);
  const vDiff = await compare(one.b64, vOne.b64);
  check('tối viền + từng mảnh: tính theo cả ảnh, có lề ' + vTiled.last.margin + ' (sai khác ' + cmp.mean.toFixed(2) + ')',
        vTiled.last.margin > 0 && cmp.same && cmp.mean < 1.5 && vDiff.mean > 1);
  await page.locator('#rd-tab-post').click();
  await page.locator('#rd-vignette-on').click();
  const sunBefore = (await state(page)).env;
  const sunCast = sunBefore.sunVisible && (await state(page)).quality.shadows;
  await page.locator('#rd-out-samples').selectOption('4');
  const four = await exportOnce(4096);
  cmp = await compare(one.b64, four.b64);
  check('4 khung cộng dồn: ảnh mịn hơn nhưng gần như cũ (sai khác ' + cmp.mean.toFixed(2) + ')', four.last.samples === 4 && cmp.mean > 0 && cmp.mean < 8);
  const sunAfter = (await state(page)).env;
  check('4 khung cộng dồn (beta.40): nắng lệch nhẹ mỗi khung (bóng mềm như nắng thật), xong trả hướng nắng như cũ',
        four.last.sunSamples === (sunCast ? 4 : 0) && (!sunCast || four.last.sunSpread > 0) &&
        sunAfter.dir.every((v, i) => Math.abs(v - sunBefore.dir[i]) < 1e-9) && (await state(page)).shadow.inside === 8, JSON.stringify(four.last));
  console.log('ĐO xuất cộng dồn: 1 khung ' + one.last.ms + ' ms, 4 khung ' + four.last.ms + ' ms, nắng lệch tối đa ' +
              ((four.last.sunSpread || 0) * 180 / Math.PI).toFixed(2) + '°');
  check('có lựa chọn 32 và 64 khung cộng dồn', (await page.locator('#rd-out-samples option[value="64"]').count()) === 1 &&
        (await page.locator('#rd-out-samples option[value="32"]').count()) === 1);
  await page.locator('#rd-out-samples').selectOption('1');
  await page.locator('#rd-out-format').selectOption('jpg');
  const jpg = await exportOnce(4096, 'jpg');
  check('JPG: gửi file .jpg', (await last('render_out_begin')).format === 'jpg' && jpg.keys.every((k) => k === '.jpg') && jpg.b64.startsWith('/9j/'));
  await page.locator('#rd-out-format').selectOption('png');
  // ---- Ảnh kênh (0.20.0-beta.21): độ sâu, vùng vật liệu, vùng đối tượng, AO; PNG cạnh ảnh chính, tên thêm đuôi.
  for (const id of ['depth', 'material', 'object', 'ao']) await page.locator('#rd-out-ch-' + id).click();
  od = (await state(page)).out;
  check('ảnh kênh: bật đủ 4 kênh, nhớ cho lần sau, ghi kèm số kênh', od.settings.channels.join() === 'depth,material,object,ao' &&
        JSON.parse(await page.evaluate(() => localStorage.getItem('vgd.render.output'))).channels.length === 4 &&
        (await page.locator('#rd-out-info').textContent()).includes('kèm 4 ảnh kênh') &&
        (await page.locator('#rd-out-ch-ao').getAttribute('aria-checked')) === 'true');
  // Đọc từng file đã gửi (theo key) và đếm màu: xám (R = G = B), số màu, màu có thuộc bảng màu vùng không.
  const channelFiles = () => page.evaluate(async () => {
    const files = {};
    window.__out.forEach((p) => { files[p.key] = (files[p.key] || '') + p.data; });
    const palette = new Set([0]);
    for (let i = 0; i < 1024; i++) { const c = VGDRenderOutput.idColor(i); palette.add(c[0] << 16 | c[1] << 8 | c[2]); }
    const result = { order: [] };
    window.__out.forEach((p) => { if (result.order[result.order.length - 1] !== p.key + '.' + p.ext) result.order.push(p.key + '.' + p.ext); });
    for (const key of Object.keys(files)) {
      const img = await createImageBitmap(await (await fetch('data:image/png;base64,' + files[key])).blob());
      const c = document.createElement('canvas');
      c.width = img.width;
      c.height = img.height;
      const x = c.getContext('2d');
      x.drawImage(img, 0, 0);
      const d = x.getImageData(0, 0, img.width, img.height).data;
      const colors = new Set();
      let gray = true;
      let min = 255;
      let max = 0;
      for (let i = 0; i < d.length; i += 4) {
        colors.add(d[i] << 16 | d[i + 1] << 8 | d[i + 2]);
        if (Math.abs(d[i] - d[i + 1]) > 2 || Math.abs(d[i] - d[i + 2]) > 2) gray = false;
        min = Math.min(min, d[i]);
        max = Math.max(max, d[i]);
      }
      const list = Array.from(colors);
      result[key] = { w: img.width, h: img.height, gray: gray, min: min, max: max, colors: list.length, b64: files[key],
        inPalette: list.every((v) => palette.has(v)), nonBlack: list.filter((v) => v !== 0).length };
    }
    return result;
  });
  const postBefore = JSON.stringify((await state(page)).post);
  await exportOnce(512);
  const ch = await channelFiles();
  check('xuất kèm ảnh kênh: ảnh chính rồi do-sau, vat-lieu, doi-tuong, ao (PNG, cùng cỡ)',
        ch.order.join() === '.png,do-sau.png,vat-lieu.png,doi-tuong.png,ao.png' &&
        ['do-sau', 'vat-lieu', 'doi-tuong', 'ao'].every((k) => ch[k].w === ch[''].w && ch[k].h === ch[''].h));
  check('độ sâu: ảnh xám, gần trắng xa tối (' + ch['do-sau'].min + '..' + ch['do-sau'].max + ', ' + ch['do-sau'].colors + ' mức)',
        ch['do-sau'].gray && ch['do-sau'].max > 150 && ch['do-sau'].colors > 10);
  check('vùng vật liệu: chỉ màu phẳng trong bảng (không pha ở cạnh), ' + ch['vat-lieu'].nonBlack + ' vật liệu',
        ch['vat-lieu'].inPalette && ch['vat-lieu'].nonBlack >= 1);
  check('vùng đối tượng: chỉ màu phẳng trong bảng, ' + ch['doi-tuong'].nonBlack + ' đối tượng',
        ch['doi-tuong'].inPalette && ch['doi-tuong'].nonBlack >= 2);
  check('AO: ảnh xám, có chỗ tối (' + ch.ao.min + '..' + ch.ao.max + ')', ch.ao.gray && ch.ao.min < 230 && ch.ao.max > 200);
  od = (await state(page)).out;
  check('xuất kênh xong: khung xem trở lại như cũ (hậu kỳ, vật liệu)', !od.rendering && !od.busy &&
        JSON.stringify((await state(page)).post) === postBefore &&
        od.flat === 0);
  await exportOnce(4096);
  const chOne = await channelFiles();
  cmp = await compare(ch['vat-lieu'].b64, chOne['vat-lieu'].b64);
  const cmpObj = await compare(ch['doi-tuong'].b64, chOne['doi-tuong'].b64);
  check('ảnh vùng vẽ từng mảnh giống một mảnh (sai khác ' + cmp.mean.toFixed(3) + ', ' + cmpObj.mean.toFixed(3) + ')',
        cmp.same && cmp.mean < 0.5 && cmpObj.mean < 0.5 && chOne['vat-lieu'].colors === ch['vat-lieu'].colors);
  for (const id of ['depth', 'material', 'object', 'ao']) await page.locator('#rd-out-ch-' + id).click();
  check('tắt ảnh kênh', (await state(page)).out.settings.channels.length === 0);
  // ---- Video MP4 (0.20.0-beta.22): bay qua các góc nhìn đã lưu, dựng từng khung, mã hóa H.264 trong trình duyệt.
  await page.evaluate(() => VGD.onRenderViews({ pages: [], saved: [] }));
  check('video: chưa đủ 2 góc nhìn thì nút tắt, ghi cần góc nhìn', await page.locator('#rd-out-video').isDisabled() &&
        (await page.locator('#rd-out-vinfo').textContent()).includes('ít nhất 2 góc nhìn'));
  const camV = (await state(page)).camera;
  await page.evaluate((c) => {
    const away = c.position.map((v, i) => v + (c.target[i] - v) * 0.4);
    VGD.onRenderViews({ pages: [], saved: [
      { id: 'v1', name: 'Góc 1', eye: c.position, target: c.target, fov: 50, two_point: false },
      { id: 'v2', name: 'Góc 2', eye: away, target: c.target, fov: 40, two_point: false }] });
  }, camV);
  await page.locator('#rd-out-vsize').selectOption('720');
  await page.locator('#rd-out-fps').selectOption('24');
  await page.locator('#rd-out-seconds').selectOption('2');
  await page.locator('#rd-out-aspect').selectOption('16:9'); // video theo Tỉ lệ như ảnh; khung 1200 × 780 không phải 16:9
  od = (await state(page)).out;
  check('video: 720p, 24 khung / giây, 2 giây mỗi đoạn: 49 khung, nhớ cho lần sau', od.settings.vsize === '720' && od.settings.fps === 24 &&
        od.settings.seconds === 2 && (await page.locator('#rd-out-vinfo').textContent()).includes('49 khung') &&
        await page.locator('#rd-out-video').isEnabled());
  check('chế độ Video: dải góc nhìn theo thứ tự dưới khung', (await state(page)).panels.out === 'video' && await page.locator('#rd-out-strip').isVisible() &&
        (await page.locator('#rd-out-timeline li').allTextContents()).join('|') === 'Góc 1|Góc 2');
  // ---- Ảnh thu nhỏ như D5 (0.20.0-beta.55): góc nhìn đã lưu, Scene có camera và dải video có ảnh nhỏ 16:9 vẽ từ khung render
  // (không ghi vào model); Scene không có camera thì ô trống.
  await page.waitForFunction(() => document.querySelectorAll('#rd-saved img.rd-thumb').length === 2, null, { timeout: 8000 }).catch(() => {});
  const thumbs = () => page.evaluate(() => {
    const imgs = (sel) => [...document.querySelectorAll(sel)];
    return { saved: imgs('#rd-saved .rd-item img.rd-thumb').map((i) => i.src), strip: imgs('#rd-out-timeline li img.rd-thumb').map((i) => i.src),
      pages: imgs('#rd-pages .rd-item').map((li) => (li.querySelector('img.rd-thumb') ? 'img' : li.querySelector('.rd-thumb-empty') ? 'empty' : '-')),
      size: imgs('#rd-saved img.rd-thumb').map((i) => i.naturalWidth + 'x' + i.naturalHeight), src: VGD.__render().state.views.thumbs };
  });
  let th = await thumbs();
  check('góc nhìn đã lưu có ảnh thu nhỏ JPEG 192 × 108, hai góc khác nhau, dải video cũng có',
        th.saved.length === 2 && th.saved.every((u) => u.startsWith('data:image/jpeg')) && th.saved[0] !== th.saved[1] &&
        th.size.every((z) => z === '192x108') && th.strip.length === 2 && th.strip[0] === th.saved[0] && th.strip[1] === th.saved[1],
        JSON.stringify({ size: th.size, strip: th.strip.length, src: th.src }));
  check('ảnh thu nhỏ không ghi vào model (không gửi Ruby lưu góc nhìn)', (await calls(page, 'render_views_save')) === 0 ||
        !(await page.evaluate(() => window.__calls.some((c) => c.name === 'render_views_save' && c.args.join('').includes('data:image')))));
  await page.evaluate((c) => {
    VGD.onRenderViews({ pages: [{ id: 'su-t1', name: 'Scene A', camera: { eye: c.position, target: c.target, up: [0, 1, 0], fov: 45, perspective: true, fov_is_height: true } },
      { id: 'su-t2', name: 'Scene B' }], saved: [
      { id: 'v1', name: 'Góc 1', eye: c.position, target: c.target, fov: 50, two_point: false },
      { id: 'v2', name: 'Góc 2', eye: c.position.map((v, i) => v + (c.target[i] - v) * 0.4), target: c.target, fov: 40, two_point: false }] });
  }, camV);
  await page.waitForFunction(() => document.querySelectorAll('#rd-pages img.rd-thumb').length === 1, null, { timeout: 8000 }).catch(() => {});
  th = await thumbs();
  check('Scene có camera có ảnh thu nhỏ, Scene không có camera là ô trống; góc đã có ảnh không vẽ lại',
        th.pages.join() === 'img,empty' && th.src.v1 === 'auto' && th.src.v2 === 'auto', JSON.stringify(th.pages) + JSON.stringify(th.src));
  await page.locator('#rd-pages .rd-item-name').first().click();
  await page.waitForFunction(() => VGD.__render().state.views.thumbs['su-t1'] === 'view', null, { timeout: 8000 }).catch(() => {});
  check('bấm Scene: tới nơi thì ảnh thu nhỏ chụp lại từ khung render (đúng thiết lập của Scene)',
        (await state(page)).views.thumbs['su-t1'] === 'view', JSON.stringify((await state(page)).views.thumbs));
  await page.evaluate((c) => VGD.onRenderViews({ pages: [], saved: [
    { id: 'v1', name: 'Góc 1', eye: c.position, target: c.target, fov: 50, two_point: false },
    { id: 'v2', name: 'Góc 2', eye: c.position.map((v, i) => v + (c.target[i] - v) * 0.4), target: c.target, fov: 40, two_point: false }] }), camV);
  const hasH264 = await page.evaluate(async () => {
    if (typeof VideoEncoder !== 'function') return false;
    const r = await VideoEncoder.isConfigSupported({ codec: 'avc1.42E028', width: 1280, height: 720, framerate: 24, bitrate: 2e6 });
    return !!r.supported;
  });
  if (hasH264) {
    await page.evaluate(() => { window.__out = []; VGDRender.setOutTile(4096); });
    const vBegins = await calls(page, 'render_out_begin');
    await page.locator('#rd-out-video').click();
    await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, vBegins, { timeout: 30000 });
    const vBegin = await last('render_out_begin');
    await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'mp4', name: 'mau-render.mp4' }));
    await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 240000 });
    const vid = await page.evaluate(() => ({ last: VGDRender.debug().out.last, b64: window.__out.map((p) => p.data).join(''),
      keys: window.__out.map((p) => p.key + '.' + p.ext), msg: document.querySelector('#render-msg').textContent }));
    check('video: hỏi Ruby nơi lưu (video, mp4, 1280 × 720)', vBegin.kind === 'video' && vBegin.format === 'mp4' && vBegin.width === 1280 && vBegin.height === 720);
    const vbuf = Buffer.from(vid.b64, 'base64');
    check('video: dựng đủ 49 khung, mỗi khung một gói, gửi file .mp4 có hộp ftyp (' + vbuf.length + ' byte)', !!vid.last && vid.last.kind === 'video' &&
          vid.last.frames === 49 && vid.last.chunks === 49 && vid.keys.every((k) => k === '.mp4') && vbuf.slice(4, 8).toString() === 'ftyp', JSON.stringify(vid.last));
    const camAfterV = (await state(page)).camera;
    check('video xong: máy ảnh về góc trước khi xuất, báo đã lưu', JSON.stringify(camAfterV.position) === JSON.stringify(camV.position) &&
          Math.abs(camAfterV.fov - camV.fov) < 1e-6 && vid.msg.includes('mau-render.png'));
    const { spawnSync } = require('child_process');
    if (spawnSync('ffprobe', ['-version']).status === 0) {
      const file = path.join(tmp, 'render-video.mp4');
      fs.writeFileSync(file, vbuf);
      const info = spawnSync('ffprobe', ['-v', 'error', '-count_frames', '-select_streams', 'v:0', '-show_entries',
        'stream=codec_name,width,height,nb_read_frames', '-of', 'json', file], { encoding: 'utf8' });
      const stream = info.status === 0 ? JSON.parse(info.stdout).streams[0] : null;
      check('video: ffprobe đọc được, H.264, 1280 × 720, 49 khung', !!stream && stream.codec_name === 'h264' && stream.width === 1280 &&
            stream.height === 720 && Number(stream.nb_read_frames) === 49, info.stderr);
    } else {
      console.log('OK   (bỏ qua kiểm ffprobe: máy này không có ffprobe)');
    }
  } else {
    console.log('OK   (bỏ qua dựng video: trình duyệt này không mã hóa được H.264)');
  }
  await page.locator('#rd-out-aspect').selectOption('frame');
  // Không có bộ mã hóa: báo rõ, không hỏi nơi lưu.
  const begins0 = await calls(page, 'render_out_begin');
  await page.evaluate(() => { window.__saveEncoder = window.VideoEncoder; window.VideoEncoder = undefined; });
  await page.locator('#rd-out-video').click();
  await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 30000 });
  check('video: máy không mã hóa được H.264 thì báo rõ, không hỏi nơi lưu',
        (await page.locator('#render-msg').textContent()).includes('không mã hóa được video H.264') && (await calls(page, 'render_out_begin')) === begins0);
  // ---- Video khi trình duyệt không mã hóa được H.264 (0.20.0-beta.28): có ffmpeg đi kèm (dùng chung với video Sơ đồ) thì
  // vẽ từng khung PNG gửi Ruby (mp4_frame, owner render), chờ Ruby ghi từng khung rồi ghép; file về nơi chọn ở tab Xuất.
  const camF = (await state(page)).camera;
  await page.evaluate(() => {
    window.__out = [];
    window.__mp4 = { begin: null, frames: [], encoded: 0 };
    window.__fake.mp4_begin = (json) => { window.__mp4.begin = JSON.parse(json); setTimeout(() => VGD.onRenderMp4Ready({}), 0); };
    window.__fake.mp4_frame = (json) => {
      const d = JSON.parse(json);
      window.__mp4.frames.push({ index: d.index, png: /^data:image\/png;base64,/.test(d.data) && d.data.length > 1000 });
      setTimeout(() => VGD.onRenderMp4Ack({ index: d.index }), 0);
    };
    window.__fake.mp4_encode = () => {
      window.__mp4.encoded += 1;
      setTimeout(() => { VGD.onRenderMp4Progress({ fraction: 0.5 }); VGD.onRenderMp4Done({ path: 'C:/anh/mau-render.mp4' }); }, 0);
    };
    window.__saveOutEnd = window.__fake.render_out_end;
    window.__fake.render_out_end = () => setTimeout(() => VGD.onRenderOutDone({ folder: 'C:/anh', files: ['mau-render.mp4'] }), 0);
    VGD.onFfmpeg({ ok: true });
  });
  const fBegins = await calls(page, 'render_out_begin');
  await page.locator('#rd-out-video').click();
  await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, fBegins, { timeout: 30000 }).catch(() => {});
  const fBegin = await last('render_out_begin');
  check('video không H.264, có ffmpeg đi kèm: vẫn hỏi nơi lưu (video, mp4)', (await calls(page, 'render_out_begin')) === fBegins + 1 &&
        fBegin.kind === 'video' && fBegin.format === 'mp4');
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'mp4', name: 'mau-render.mp4' }));
  await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 240000 }).catch(() => {});
  const ff = await page.evaluate(() => ({ mp4: window.__mp4, parts: window.__out.length, msg: document.querySelector('#render-msg').textContent,
    busy: VGDRender.debug().out.busy }));
  const fTotal = ff.mp4.begin ? ff.mp4.begin.total : -1;
  check('ffmpeg: xin Ruby ghép (owner render, đúng cỡ, 24 khung / giây, 49 khung, có bitrate)', !!ff.mp4.begin && ff.mp4.begin.owner === 'render' &&
        ff.mp4.begin.width === fBegin.width && ff.mp4.begin.height === fBegin.height && ff.mp4.begin.fps === 24 && fTotal === 49 &&
        ff.mp4.begin.bps > 0, JSON.stringify(ff.mp4.begin));
  check('ffmpeg: gửi đủ ' + fTotal + ' khung PNG theo thứ tự, mỗi khung chờ Ruby ghi xong; rồi mới ghép một lần',
        ff.mp4.frames.length === fTotal && ff.mp4.frames.every((f, i) => f.index === i && f.png) && ff.mp4.encoded === 1, JSON.stringify(ff.mp4.frames.slice(0, 3)));
  check('ffmpeg: không gửi file qua đường ghi từng đoạn; xong báo đã lưu .mp4, máy ảnh về như trước',
        ff.parts === 0 && !ff.busy && ff.msg.includes('mau-render.mp4') && JSON.stringify((await state(page)).camera) === JSON.stringify(camF), ff.msg);
  // Ruby báo lỗi (ví dụ máy không có bộ mã hóa H.264 của hệ điều hành): báo rõ, thôi chờ.
  await page.evaluate(() => {
    window.__fake.mp4_begin = () => setTimeout(() => VGD.onRenderMp4Failed({ message: 'Máy này chưa có ffmpeg đi kèm để xuất MP4.' }), 0);
  });
  const fCancels = await calls(page, 'render_out_cancel');
  await page.locator('#rd-out-video').click();
  await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, fBegins + 1, { timeout: 30000 }).catch(() => {});
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'mp4', name: 'mau-render.mp4' }));
  await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 30000 }).catch(() => {});
  check('ffmpeg báo lỗi: hiện lỗi, thôi chờ, báo Ruby bỏ file dở', !(await state(page)).out.busy &&
        (await page.locator('#render-msg').textContent()).includes('chưa có ffmpeg') && (await calls(page, 'render_out_cancel')) > fCancels);
  await page.evaluate(() => {
    VGD.onFfmpeg({ ok: false });
    window.__fake.render_out_end = window.__saveOutEnd;
    ['mp4_begin', 'mp4_frame', 'mp4_encode'].forEach((k) => { delete window.__fake[k]; });
  });
  await page.evaluate(() => { window.VideoEncoder = window.__saveEncoder; });
  // ---- Ảnh 360° (0.20.0-beta.23): 6 mặt quanh máy ảnh trải thành ảnh 2:1.
  await page.locator('#rd-out-size').selectOption('fhd');
  await page.locator('#rd-out-format').selectOption('png');
  check('ảnh 360°: ghi cỡ 1920 × 960 theo Cỡ ảnh, nút bật', (await page.locator('#rd-out-pinfo').textContent()).startsWith('1920 × 960') &&
        await page.locator('#rd-out-pano').isEnabled());
  // Thẻ 360° nằm ở chế độ 360° (từ beta.57): đổi sang trước khi ghi máy ảnh (dải Video dưới khung làm khung thấp đi, tỉ lệ đổi).
  if ((await page.locator('#rd-mode-pano').getAttribute('aria-pressed')) !== 'true') await page.locator('#rd-mode-pano').click();
  await page.waitForTimeout(100);
  const camP = (await state(page)).camera;
  const panoOnce = async (tile) => {
    await page.evaluate((t) => { window.__out = []; VGDRender.setOutTile(t); }, tile);
    const n0 = await calls(page, 'render_out_begin');
    await page.locator('#rd-out-pano').click();
    await page.waitForFunction((n) => window.__calls.filter((c) => c.name === 'render_out_begin').length > n, n0);
    await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'png', name: 'mau-render-360.png' }));
    await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 240000 });
    return page.evaluate(() => ({ last: VGDRender.debug().out.last, b64: window.__out.map((p) => p.data).join(''),
      keys: window.__out.map((p) => p.key + '.' + p.ext) }));
  };
  const pano = await panoOnce(4096);
  const pBegin = await last('render_out_begin');
  check('ảnh 360°: hỏi Ruby nơi lưu (panorama, PNG, 1920 × 960)', pBegin.kind === 'panorama' && pBegin.format === 'png' &&
        pBegin.width === 1920 && pBegin.height === 960);
  // Mép trái và mép phải là cùng một hướng (nối liền); hàng trên cùng gần như một màu (đỉnh trời).
  const panoStats = await page.evaluate(async (b64) => {
    const img = await createImageBitmap(await (await fetch('data:image/png;base64,' + b64)).blob());
    const c = document.createElement('canvas');
    c.width = img.width;
    c.height = img.height;
    const x = c.getContext('2d');
    x.drawImage(img, 0, 0);
    const d = x.getImageData(0, 0, img.width, img.height).data;
    const at = (col, row, k) => d[(row * img.width + col) * 4 + k];
    let seam = 0;
    let inner = 0;
    for (let r = 0; r < img.height; r++) {
      for (let k = 0; k < 3; k++) {
        seam += Math.abs(at(0, r, k) - at(img.width - 1, r, k));
        inner += Math.abs(at(img.width / 2, r, k) - at(img.width / 2 + 1, r, k));
      }
    }
    let lo = 255;
    let hi = 0;
    for (let col = 0; col < img.width; col++) {
      const v = (at(col, 0, 0) + at(col, 0, 1) + at(col, 0, 2)) / 3;
      lo = Math.min(lo, v);
      hi = Math.max(hi, v);
    }
    const colors = new Set();
    for (let i = 0; i < d.length; i += 256) colors.add(d[i] >> 3 << 10 | d[i + 1] >> 3 << 5 | d[i + 2] >> 3);
    return { w: img.width, h: img.height, seam: seam / (img.height * 3), inner: inner / (img.height * 3), top: hi - lo, colors: colors.size };
  }, pano.b64);
  check('ảnh 360°: 1920 × 960, mặt ' + pano.last.face + ' điểm ảnh, mép trái nối mép phải (sai khác ' + panoStats.seam.toFixed(2) +
        ', giữa ảnh ' + panoStats.inner.toFixed(2) + '), đỉnh trời một màu (' + panoStats.top.toFixed(1) + ')',
        pano.last.kind === 'panorama' && panoStats.w === 1920 && panoStats.h === 960 && pano.last.face === 720 &&
        panoStats.seam < Math.max(3, panoStats.inner * 3) && panoStats.top < 8 && panoStats.colors > 5 && pano.keys.every((k) => k === '.png'));
  const panoTiled = await panoOnce(256);
  cmp = await compare(pano.b64, panoTiled.b64);
  check('ảnh 360° từng mảnh 256: ' + panoTiled.last.tiles + ' mảnh, giống ảnh một mảnh (sai khác ' + cmp.mean.toFixed(2) + ')',
        panoTiled.last.tiles > 20 && cmp.same && cmp.mean < 1);
  check('ảnh 360° xong: máy ảnh như cũ, báo đã lưu', JSON.stringify((await state(page)).camera) === JSON.stringify(camP) &&
        !(await state(page)).out.rendering && (await page.locator('#render-msg').textContent()).includes('mau-render.png'),
        JSON.stringify({ before: camP, after: (await state(page)).camera, msg: await page.locator('#render-msg').textContent(), panels: (await state(page)).panels }));
  // ---- Path tracing khi xuất ảnh (0.20.0-beta.41): dò tia nhiều lần dội (bóng, phản chiếu, ánh sáng hắt như thật), cộng
  // dồn theo số mẫu; vẽ từng phần nhỏ rồi nhường để giao diện và nút Hủy vẫn chạy. Khung xem vẫn vẽ thường.
  check('cách vẽ: mặc định Thường, có Path tracing; số mẫu mặc định 256, khóa khi vẽ Thường',
        (await page.locator('#rd-out-engine').inputValue()) === 'raster' && (await page.locator('#rd-out-engine option[value="path"]').count()) === 1 &&
        (await page.locator('#rd-out-spp').inputValue()) === '256' && await page.locator('#rd-out-spp').isDisabled());
  const ptt = await page.evaluate(() => VGDRender.pathTest(160, 90, 4));
  check('path tracing: dựng cảnh (tách InstancedMesh, có nắng), vẽ đủ 4 mẫu, ra hình', ptt.ok && ptt.samples >= 4 && ptt.colors > 1 &&
        ptt.meshes > 0 && ptt.lights >= 1, JSON.stringify(ptt));
  console.log('ĐO path tracing: dựng cảnh ' + ptt.buildMs + ' ms (' + ptt.meshes + ' mesh), ' + ptt.samples + ' mẫu 160 × 90 mất ' + ptt.ms + ' ms');
  // Khử nhiễu path tracing (0.20.0-beta.44): lọc à-trous theo pháp tuyến và độ sâu (ảnh dẫn vẽ từ chính cảnh path tracing),
  // giữ cạnh vật, làm mịn hạt; ít mẫu vẫn ra ảnh mịn. Khung xem không đổi (chỉ ảnh xuất).
  check('khử nhiễu: ô Khử nhiễu, mặc định Nhẹ, khóa khi vẽ Thường', (await page.locator('#rd-out-denoise').inputValue()) === 'low' &&
        await page.locator('#rd-out-denoise').isDisabled() && (await page.locator('#rd-out-denoise option').count()) === 3);
  // pathTest vẽ với mẫu ngẫu nhiên cố định (stableNoise): Tắt và Mạnh lọc cùng một ảnh nhiễu. Trước đó mỗi lần một ảnh nhiễu khác,
  // độ hạt dao động (CI: 44.84 → 36.95, 48.08 → 41.58 trượt; 37.30 → 10.81 đạt) dù mã không đổi.
  const dnOff = await page.evaluate(() => VGDRender.pathTest(160, 90, 2, 'off'));
  const dnHigh = await page.evaluate(() => VGDRender.pathTest(160, 90, 2, 'high'));
  check('khử nhiễu Mạnh: cùng cảnh 2 mẫu, trong lòng mặt phẳng mịn hơn hẳn (độ hạt ' + (dnOff.roughIn || 0).toFixed(2) + ' → ' +
        (dnHigh.roughIn || 0).toFixed(2) + ', ' + dnOff.pairsIn + ' cặp điểm), cả ảnh bớt lởm chởm, độ sáng giữ nguyên, ảnh dẫn có model, đủ 5 lượt lọc',
        dnOff.ok && dnHigh.ok && dnOff.denoised === 0 && dnHigh.denoised === 5 && dnHigh.guide > 0.03 &&
        dnOff.pairsIn > 50 && dnHigh.roughIn < dnOff.roughIn * 0.6 && dnHigh.rough < dnOff.rough &&
        Math.abs(dnHigh.mean - dnOff.mean) < Math.max(4, dnOff.mean * 0.08),
        JSON.stringify({ dnOff, dnHigh, camera: (await state(page)).camera }));
  console.log('ĐO khử nhiễu Mạnh 160 × 90: ' + dnHigh.denoiseMs + ' ms');
  // Tăng tốc path tracing (0.20.0-beta.48): model không đổi thì giữ cảnh phụ và BVH (không dựng lại), vật liệu, đèn, môi
  // trường vẫn đọc lại; dời một vật thì dựng lại. Chọn Path tracing thì dựng sẵn cảnh (và dịch shader) trước khi xuất.
  const dnAgain = await page.evaluate(() => VGDRender.pathTest(160, 90, 2, 'high'));
  check('path tracing lần sau, model không đổi: dùng lại cảnh (không dựng BVH), ảnh như lần dựng mới',
        dnAgain.ok && dnAgain.reused === true && dnHigh.reused === true && dnAgain.colors > 1 && Math.abs(dnAgain.mean - dnHigh.mean) < 8,
        JSON.stringify({ dnAgain, dnHigh }));
  await page.evaluate(() => VGDRender.nudgeModel && VGDRender.nudgeModel(0.5)); // bản cũ chưa có: bỏ qua để vẫn đo
  const dnMoved = await page.evaluate(() => VGDRender.pathTest(160, 90, 2, 'high'));
  check('dời model rồi path tracing: dựng lại cảnh', dnMoved.ok && dnMoved.reused === false && dnMoved.buildMs >= 0, JSON.stringify(dnMoved));
  await page.evaluate(() => VGDRender.nudgeModel && VGDRender.nudgeModel(-0.5));
  const warm0 = (await state(page)).out.path || {};
  await page.locator('#rd-out-engine').selectOption('path');
  if (typeof warm0.warm === 'number') {
    await page.waitForFunction((n) => { const p = VGDRender.debug().out.path; return p.warm > n && p.ready && !p.compiling; }, warm0.warm, { timeout: 180000 });
  }
  check('chọn Path tracing: dựng sẵn cảnh khi model đã đổi (lần xuất sau không phải chờ dựng)', warm0.ready === false && !!((await state(page)).out.path || {}).ready,
        JSON.stringify({ warm0, now: (await state(page)).out.path }));
  check('chọn Path tracing: lưu, mở số mẫu, ghi chú', (await page.evaluate(() => JSON.parse(localStorage.getItem('vgd.render.output')).engine)) === 'path' &&
        await page.locator('#rd-out-spp').isEnabled() && (await page.locator('#rd-out-info').textContent()).includes('path tracing'));
  await page.locator('#rd-out-denoise').selectOption('high');
  check('chọn Path tracing: mở ô Khử nhiễu, chọn Mạnh thì lưu, ghi chú có khử nhiễu', await page.locator('#rd-out-denoise').isEnabled() &&
        (await page.evaluate(() => JSON.parse(localStorage.getItem('vgd.render.output')).denoise)) === 'high' &&
        (await page.locator('#rd-out-info').textContent()).includes('khử nhiễu'));
  await page.locator('#rd-out-denoise').selectOption('low');
  await page.locator('#rd-out-spp').selectOption('64');
  const helpersBefore = (await state(page)).helpers;
  // Máy CI vẽ bằng CPU (SwiftShader): xuất path tracing thu nhỏ (cạnh dài 192) cho kịp; máy thật dùng đúng Cỡ ảnh.
  await page.evaluate(() => VGDRender.setPathTest({ spp: 1, long: 192 }));
  const ptOne = await exportOnce(4096);
  check('xuất path tracing (1 mẫu, ảnh thu nhỏ của kiểm thử): đủ cỡ, gửi file, máy ảnh như cũ, khử nhiễu Nhẹ 3 lượt', ptOne.last.engine === 'path' && ptOne.last.spp === 1 &&
        ptOne.last.denoise === 'low' && ptOne.last.denoised === 3 &&
        ptOne.last.width === 192 && ptOne.last.samples === 1 && ptOne.done && JSON.stringify((await state(page)).camera) === JSON.stringify(camBefore),
        JSON.stringify(ptOne.last));
  console.log('ĐO path tracing xuất ' + ptOne.last.width + ' × ' + ptOne.last.height + ', 1 mẫu: ' + ptOne.last.ms + ' ms');
  const L = ptOne.last;
  check('xuất path tracing: dùng cảnh dựng sẵn, ghi thời gian từng khâu (dựng, dịch shader, vẽ mẫu, khử nhiễu, đọc ảnh)',
        L.reused === true && ['buildMs', 'compileMs', 'sampleMs', 'denoiseMs', 'readMs'].every((k) => typeof L[k] === 'number' && L[k] >= 0) &&
        L.buildMs + L.compileMs + L.sampleMs + L.denoiseMs + L.readMs <= L.ms + 5, JSON.stringify(L));
  // Đo trước / sau (ghi vào bàn giao): ảnh 1024 cạnh dài, 4 mẫu, chia 2 × 2 phần mỗi mẫu; xuất hai lần liền.
  await page.evaluate(() => VGDRender.setPathTest({ spp: 4, long: 1024 }));
  const big1 = (await exportOnce(4096)).last;
  const big2 = (await exportOnce(4096)).last;
  const phases = (b) => b.ms + ' ms (dựng ' + b.buildMs + ', dịch shader ' + b.compileMs + ', vẽ mẫu ' + b.sampleMs + ', khử nhiễu ' + b.denoiseMs +
    ', đọc ảnh ' + b.readMs + '; ' + b.calls + ' lượt vẽ, ' + b.syncs + ' lần chờ card, ' + b.blits + ' lần chép lên khung)';
  console.log('ĐO path tracing xuất ' + big1.width + ' × ' + big1.height + ', 4 mẫu: lần 1 ' + phases(big1) + '; lần 2 ' + phases(big2));
  check('path tracing 4 mẫu chia 2 × 2 phần: chép lên khung một lần mỗi mảnh (không chép sau mỗi lượt), gom lượt vẽ, lần 2 dùng lại cảnh',
        big1.samples === 4 && big1.calls === 16 && big1.blits === big1.tiles && big1.syncs <= big1.calls && big2.reused === true,
        JSON.stringify({ big1, big2 }));
  // Cách cũ (trước 0.20.0-beta.48) trên cùng máy, cùng lần chạy: dựng lại cảnh mỗi lần xuất, chép lên khung sau mỗi lượt vẽ, chờ card mỗi lượt.
  await page.evaluate(() => VGDRender.setPathTest({ spp: 4, long: 1024, legacy: true }));
  const old1 = (await exportOnce(4096)).last;
  await page.evaluate(() => VGDRender.setPathTest({ spp: 4, long: 1024 }));
  const big3 = (await exportOnce(4096)).last;
  console.log('ĐO path tracing xuất ' + old1.width + ' × ' + old1.height + ', 4 mẫu, trước (cách cũ): ' + phases(old1) + '; sau (cách mới): ' + phases(big3) +
    '; nhanh hơn ' + (old1.ms / Math.max(1, big3.ms)).toFixed(2) + ' lần');
  check('đo trước / sau: cách cũ dựng lại cảnh, chép lên khung mỗi lượt vẽ; cách mới dùng lại cảnh, ít lần chép hơn',
        old1.reused === false && old1.blits === old1.calls && old1.syncs === old1.calls && big3.reused === true && big3.blits < old1.blits,
        JSON.stringify({ old1, big3 }));
  // Dừng sớm khi đủ mịn (0.20.0-beta.49): chia ảnh thành ô 256, mỗi ô đo độ hạt ở mốc 4, 8, 16... mẫu (chênh sáng giữa hai mốc),
  // ô đủ mịn thì thôi lấy mẫu; ghép các ô vào một ảnh số thực rồi mới khử nhiễu cả mảnh (không lộ đường nối giữa ô).
  const hasAdaptive = (await page.locator('#rd-out-adaptive').count()) > 0;
  check('dừng sớm: ô Dừng sớm có Tắt, Mịn vừa, Mịn, Rất mịn; mặc định Mịn; mở khi chọn Path tracing',
        hasAdaptive && (await page.locator('#rd-out-adaptive').inputValue()) === 'fine' &&
        (await page.locator('#rd-out-adaptive option').count()) === 4 && !(await page.locator('#rd-out-adaptive').isDisabled()));
  const stopEarly = await page.evaluate(() => VGDRender.pathTest(160, 90, 64, 'off', { thr: 1000 }));
  check('dừng sớm, ngưỡng rất dễ: mọi ô dừng ở mốc đầu (8 mẫu thay vì 64)',
        stopEarly.ok && stopEarly.adaptive === true && stopEarly.samples === 8 && stopEarly.samplesMax === 8 && stopEarly.regions >= 1 &&
        stopEarly.stopped === stopEarly.regions && stopEarly.colors > 1, JSON.stringify(stopEarly));
  const noStop = await page.evaluate(() => VGDRender.pathTest(160, 90, 16, 'off', { thr: 1e-9 }));
  const plain16 = await page.evaluate(() => VGDRender.pathTest(160, 90, 16, 'off', { adaptive: 'off' }));
  check('dừng sớm, ngưỡng không tới được: vẽ đủ số mẫu; Tắt thì vẽ cả mảnh như trước, độ sáng như nhau',
        noStop.ok && noStop.adaptive === true && noStop.samples === 16 && noStop.stopped === 0 &&
        plain16.ok && plain16.adaptive === false && plain16.samples === 16 && Math.abs(noStop.mean - plain16.mean) < Math.max(4, plain16.mean * 0.05),
        JSON.stringify({ noStop, plain16 }));
  // Đo trước / sau cùng cảnh như beta.48 (cạnh dài 1024): tối đa 32 mẫu, vẽ đủ (như beta.48) rồi dừng sớm mức Mịn.
  const imageStats = (b64) => page.evaluate(async (b) => {
    const img = await createImageBitmap(await (await fetch('data:image/png;base64,' + b)).blob());
    const c = document.createElement('canvas');
    c.width = img.width;
    c.height = img.height;
    const x = c.getContext('2d');
    x.drawImage(img, 0, 0);
    const d = x.getImageData(0, 0, img.width, img.height).data;
    const L = (i) => (d[i] + d[i + 1] + d[i + 2]) / 3;
    let sum = 0;
    for (let i = 0; i < d.length; i += 4) sum += L(i);
    // chênh giữa hai cột kề nhau: ở đường chia ô (x = 256k) và giữa ô (x = 256k + 128)
    const col = (x0) => { let t = 0; for (let y = 0; y < img.height; y++) t += Math.abs(L((y * img.width + x0) * 4) - L((y * img.width + x0 - 1) * 4)); return t / img.height; };
    let seam = 0, inner = 0, n = 0;
    for (let x0 = 256; x0 + 128 < img.width; x0 += 256) { seam += col(x0); inner += col(x0 + 128); n++; }
    return { mean: sum / (d.length / 4), seam: n ? seam / n : 0, inner: n ? inner / n : 0 };
  }, b64);
  await page.evaluate(() => { window.__bars = []; window.__barTimer = setInterval(() => { const b = document.getElementById('rd-out-bar');
    const p = document.getElementById('rd-out-progress'); // chỉ khâu path tracing (khâu ghi file sau đó tính lại từ 0)
    if (b && !b.hidden && p && /^Path tracing/.test(p.textContent)) window.__bars.push(b.value); }, 50); });
  await page.evaluate(() => VGDRender.setPathTest({ spp: 32, long: 1024, adaptive: 'off' }));
  const full32 = await exportOnce(4096);
  await page.evaluate(() => { window.__bars = []; VGDRender.setPathTest({ spp: 32, long: 1024 }); });
  const ad32 = await exportOnce(4096);
  const bars = await page.evaluate(() => { clearInterval(window.__barTimer); return window.__bars; });
  const F = full32.last;
  const A = ad32.last;
  const fStat = await imageStats(full32.b64);
  const aStat = await imageStats(ad32.b64);
  console.log('ĐO path tracing xuất ' + F.width + ' × ' + F.height + ', tối đa 32 mẫu: vẽ đủ (như beta.48) ' + F.ms + ' ms; dừng sớm mức Mịn ' + A.ms +
    ' ms (' + A.stopped + ' / ' + A.regions + ' ô dừng sớm, mẫu ít nhất ' + A.samplesMin + ', nhiều nhất ' + A.samplesMax + ', trung bình ' +
    (A.samplesAvg || 0).toFixed(1) + '; vẽ mẫu ' + A.sampleMs + ', đo độ hạt ' + A.checkMs + ', khử nhiễu ' + A.denoiseMs + '); nhanh hơn ' +
    (F.ms / Math.max(1, A.ms)).toFixed(2) + ' lần; độ sáng ' + fStat.mean.toFixed(1) + ' / ' + aStat.mean.toFixed(1) + ', đường chia ô ' + aStat.seam.toFixed(2) +
    ' (giữa ô ' + aStat.inner.toFixed(2) + ')');
  check('dừng sớm mức Mịn: không vẽ nhiều mẫu hơn vẽ đủ, độ sáng như ảnh vẽ đủ, không lộ đường chia ô, thanh tiến trình không lùi và tới cuối',
        A.adaptive === true && F.adaptive === false && A.samplesMin >= 8 && A.samplesMax <= 32 && A.pixelSamples <= F.pixelSamples &&
        Math.abs(aStat.mean - fStat.mean) < Math.max(4, fStat.mean * 0.05) && aStat.seam < Math.max(3, aStat.inner * 2) &&
        bars.length > 1 && bars.every((v, i) => i === 0 || v >= bars[i - 1]) && bars[bars.length - 1] > 0.8,
        JSON.stringify({ F, A, fStat, aStat, bars: bars.slice(-5) }));
  // Số lần dội tia (chỉ đo, không đổi mặc định 6; thư viện đã có cắt tia ngẫu nhiên kiểu russian roulette từ lần dội thứ 3).
  await page.evaluate(() => VGDRender.setPathTest({ spp: 4, long: 1024, bounces: 3 }));
  const b3 = (await exportOnce(4096)).last;
  console.log('ĐO path tracing xuất ' + b3.width + ' × ' + b3.height + ', 4 mẫu: 6 lần dội ' + big3.sampleMs + ' ms vẽ mẫu, 3 lần dội ' + b3.sampleMs + ' ms vẽ mẫu');
  check('đo số lần dội: 3 lần dội vẽ được, ghi số lần dội', b3.bounces === 3 && b3.samples === 4, JSON.stringify(b3));
  await page.evaluate(() => { window.__out = []; VGDRender.setPathTest({ spp: 512, long: 192, adaptive: 'off' }); }); // nhiều mẫu: đủ lâu để thấy ước còn lại rồi Hủy
  await page.locator('#rd-out-image').click();
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'png' }));
  await page.waitForFunction(() => /Path tracing/.test(VGDRender.debug().out.progress), null, { timeout: 120000 });
  const barNow = () => page.evaluate(() => { const b = document.getElementById('rd-out-bar'); const t = document.getElementById('rd-out-time');
    return { value: b ? b.value : 0, shown: !!b && !b.hidden, time: t ? t.textContent : '' }; });
  const hasBar = (await page.locator('#rd-out-bar').count()) > 0; // bản cũ chưa có thanh: bỏ phần chờ để vẫn chạy tiếp
  if (hasBar) await page.waitForFunction(() => { const b = document.getElementById('rd-out-bar'); return !b.hidden && b.value > 0; }, null, { timeout: 120000 });
  const bar1 = await barNow();
  if (hasBar) await page.waitForFunction(() => /còn khoảng \d+:\d\d/.test(document.getElementById('rd-out-time').textContent), null, { timeout: 120000 });
  const bar2 = await barNow();
  check('đang path tracing: thanh tiến trình chạy tới, ghi phần trăm, thời gian đã chạy, ước còn lại (' + bar2.time + ')',
        bar1.value > 0 && bar2.value >= bar1.value && bar2.value < 1 && /^\d+% · đã chạy \d+:\d\d/.test(bar1.time) &&
        bar2.time.startsWith(Math.floor(bar2.value * 100) + '%'), JSON.stringify({ bar1, bar2 }));
  const lag0 = Date.now();
  await page.evaluate(() => 1);
  const lag = Date.now() - lag0;
  await page.locator('#rd-out-cancel').click();
  await page.waitForTimeout(300);
  od = (await state(page)).out;
  check('đang path tracing: giao diện vẫn trả lời (' + lag + ' ms); Hủy: dừng, không gửi ảnh, máy ảnh và dấu đèn như cũ, ẩn thanh tiến trình',
        lag < 3000 && !od.busy && !od.rendering && (await page.evaluate(() => window.__out.length)) === 0 &&
        await page.locator('#rd-out-run').isHidden() &&
        JSON.stringify((await state(page)).camera) === JSON.stringify(camBefore) &&
        JSON.stringify((await state(page)).helpers) === JSON.stringify(helpersBefore));
  await page.evaluate(() => VGDRender.setPathTest(null));
  await page.locator('#rd-out-engine').selectOption('raster');
  // Hủy hộp lưu, hủy giữa chừng, Ruby báo lỗi ghi.
  const partsBefore = await calls(page, 'render_out_part');
  await page.locator('#rd-out-image').click();
  await page.evaluate(() => VGD.onRenderOut({ cancelled: true }));
  await page.waitForTimeout(100);
  check('bỏ hộp lưu: không vẽ, không gửi', !(await state(page)).out.busy && (await calls(page, 'render_out_part')) === partsBefore &&
        await page.locator('#rd-out-image').isEnabled());
  await page.evaluate(() => { window.__out = []; VGDRender.setOutTile(128); });
  await page.locator('#rd-out-image').click();
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'png' }));
  await page.waitForFunction(() => /mảnh/.test(VGDRender.debug().out.progress), null, { timeout: 60000 });
  const rasterBar = await barNow();
  check('xuất ảnh thường từng mảnh: cũng có thanh tiến trình và thời gian đã chạy', rasterBar.shown && /đã chạy \d+:\d\d/.test(rasterBar.time),
        JSON.stringify(rasterBar));
  await page.locator('#rd-out-cancel').click();
  await page.waitForTimeout(200);
  od = (await state(page)).out;
  check('Hủy giữa chừng: dừng vẽ, báo Ruby bỏ file dở, khung xem về như cũ', !od.busy && !od.rendering && (await calls(page, 'render_out_cancel')) >= 1 &&
        (await page.evaluate(() => window.__out.length)) === 0 && JSON.stringify((await state(page)).camera) === JSON.stringify(camBefore));
  await page.evaluate(() => {
    VGDRender.setOutTile(4096);
    window.__fake.render_out_part = () => setTimeout(() => VGD.onRenderOutFailed({ message: 'Đĩa đầy' }), 0);
  });
  await page.locator('#rd-out-image').click();
  await page.evaluate(() => VGD.onRenderOut({ ok: true, format: 'png' }));
  await page.waitForFunction(() => !VGDRender.debug().out.busy, null, { timeout: 120000 });
  check('Ruby báo lỗi ghi: thôi chờ, báo lỗi', (await page.locator('#render-msg').textContent()).includes('Đĩa đầy') && await page.locator('#rd-out-image').isEnabled());
  await page.evaluate(() => { VGDRender.setOutTile(0); window.__fake = null; });
  await page.locator('#rd-mode-image').click();
  check('bấm Ảnh lần nữa: đóng bảng xuất', await page.locator('#rd-out').isHidden() && (await state(page)).panels.out === null);

  // ---- Hàng chờ render (0.20.0-beta.30): nút bên phải thanh trên như D5; mỗi việc giữ cỡ, thiết lập, góc nhìn và nơi lưu
  // chọn lúc thêm; Chạy thì xuất lần lượt, không hỏi lại nơi lưu.
  await page.evaluate(() => {
    window.__out = [];
    window.__begins = [];
    window.__fake = {
      render_out_pick: (json) => {
        const d = JSON.parse(json);
        const name = 'viec-' + d.id + '.' + d.format;
        setTimeout(() => VGD.onRenderQueuePick(d.id === window.__skipPick ? { id: d.id, cancelled: true } :
          { id: d.id, ok: true, path: 'C:/anh/' + name, format: d.format, name: name }), 0);
      },
      render_out_begin: (json) => {
        const d = JSON.parse(json);
        window.__begins.push({ data: d, camera: VGDRender.debug().camera.position });
        setTimeout(() => VGD.onRenderOut(d.path === 'C:/anh/loi.png' ? { error: 'Thư mục lưu không còn: C:/anh' } :
          { ok: true, format: d.format, name: String(d.path).split('/').pop() }), 0);
      },
      render_out_part: (json) => {
        const d = JSON.parse(json);
        window.__out.push(d);
        setTimeout(() => VGD.onRenderOutAck({ key: d.key, index: d.index }), 0);
      },
      render_out_end: () => setTimeout(() => {
        const b = window.__begins[window.__begins.length - 1];
        VGD.onRenderOutDone({ folder: 'C:/anh', files: [String(b.data.path).split('/').pop()] });
      }, 0)
    };
    VGDRender.setOutTile(4096);
  });
  const qState = async () => (await state(page)).queue;
  const syncBefore = (await state(page)).sync;
  const moveCam = async (eye) => {
    await page.evaluate((e) => {
      VGD.onRenderLive({ live: false, view: true });
      VGD.onRenderCamera({ eye: e, target: [0, 0, 0], up: [0, 1, 0], fov: 50, perspective: true, fov_is_height: true });
      VGD.onRenderLive({ live: false, view: false });
    }, eye);
    return (await state(page)).camera.position.map((v) => Math.round(v * 1000) / 1000).join();
  };
  const topRight = await page.evaluate(() => {
    const q = document.getElementById('rd-queue-btn').getBoundingClientRect();
    const v = document.getElementById('rd-mode-video').getBoundingClientRect();
    return q.left >= v.right - 1 && Math.abs(q.top - v.top) < 8;
  });
  check('nút Hàng chờ ở bên phải thanh trên (cạnh Ảnh / Video)', topRight && (await page.locator('#rd-queue-btn').textContent()).trim() === 'Hàng chờ');
  await page.locator('#rd-queue-btn').click();
  check('bấm Hàng chờ: mở bảng, chưa có việc, nút Chạy tắt', await page.locator('#rd-queue').isVisible() &&
        await page.locator('#rd-queue-empty').isVisible() && await page.locator('#rd-queue-run').isDisabled() &&
        (await page.locator('#rd-queue-btn').getAttribute('aria-pressed')) === 'true');
  await page.locator('#rd-mode-image').click();
  await page.locator('#rd-out-size').selectOption('fhd');
  await page.locator('#rd-out-samples').selectOption('1');
  const camA = await moveCam([3, 2, 4]);
  await page.locator('#rd-out-image-q').click();
  await page.waitForFunction(() => VGDRender.debug().queue.items.length === 1);
  const camB = await moveCam([-4, 1.5, 2]);
  await page.locator('#rd-out-pano-q').click();
  await page.waitForFunction(() => VGDRender.debug().queue.items.length === 2);
  await page.evaluate(() => { window.__skipPick = 3; });
  await page.locator('#rd-out-image-q').click();
  await page.waitForTimeout(150);
  let q = await qState();
  const picks = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_out_pick').map((c) => JSON.parse(c.args[0])));
  check('thêm vào hàng chờ: hỏi nơi lưu ngay (ảnh PNG, ảnh 360°), bỏ hộp lưu thì không thêm', picks.length === 3 &&
        picks[0].kind === 'image' && picks[0].format === 'png' && picks[1].kind === 'panorama' && q.items.length === 2);
  check('hàng chờ: 2 việc chờ, tên ghi loại và cỡ, nút có số việc, chưa xuất gì', q.items.map((it) => it.status).join() === 'wait,wait' &&
        q.items[0].label === 'Ảnh 1920 × ' + q.items[0].height && q.items[1].label === 'Ảnh 360° 1920 × 960' &&
        (await page.locator('#rd-queue-list li').count()) === 2 && (await page.locator('#rd-queue-btn').textContent()).includes('2') &&
        (await page.evaluate(() => window.__begins.length)) === 0);
  const camNow = await moveCam([0, 5, 9]);
  await page.locator('#rd-queue-run').click();
  await page.waitForFunction(() => !VGDRender.debug().queue.running, null, { timeout: 240000 });
  q = await qState();
  const begins = await page.evaluate(() => window.__begins.map((b) => ({ d: b.data, cam: b.camera.map((v) => Math.round(v * 1000) / 1000).join() })));
  check('chạy hàng chờ: xuất lần lượt, không hỏi lại nơi lưu, mỗi việc đúng góc nhìn lúc thêm', begins.length === 2 &&
        begins[0].d.kind === 'image' && begins[0].d.path === 'C:/anh/viec-1.png' && begins[0].cam === camA &&
        begins[1].d.kind === 'panorama' && begins[1].d.path === 'C:/anh/viec-2.png' && begins[1].cam === camB);
  check('hàng chờ xong: hai việc đã lưu, báo tóm tắt, góc nhìn trả về như trước khi chạy', q.items.map((it) => it.status).join() === 'done,done' &&
        (await page.locator('#render-msg').textContent()).includes('Hàng chờ xong: 2 việc đã lưu') &&
        (await state(page)).camera.position.map((v) => Math.round(v * 1000) / 1000).join() === camNow && !(await state(page)).out.busy);
  await page.locator('#rd-queue-clear').click();
  check('Xóa việc đã xong: hàng chờ trống', (await qState()).items.length === 0 && await page.locator('#rd-queue-empty').isVisible());
  // Lỗi một việc thì ghi lỗi rồi chạy tiếp; Hủy giữa chừng thì dừng cả hàng chờ, việc còn lại vẫn chờ.
  await page.evaluate(() => {
    window.__begins = [];
    const pick = window.__fake.render_out_pick;
    window.__fake.render_out_pick = (json) => {
      const d = JSON.parse(json);
      if (d.id === window.__badId) setTimeout(() => VGD.onRenderQueuePick({ id: d.id, ok: true, path: 'C:/anh/loi.png', format: 'png', name: 'loi.png' }), 0);
      else pick(json);
    };
    window.__badId = VGDRender.debug().queue.seq + 1;
  });
  await page.locator('#rd-out-image-q').click();
  await page.waitForFunction(() => VGDRender.debug().queue.items.length === 1);
  await page.locator('#rd-out-image-q').click();
  await page.waitForFunction(() => VGDRender.debug().queue.items.length === 2);
  await page.locator('#rd-queue-run').click();
  await page.waitForFunction(() => !VGDRender.debug().queue.running, null, { timeout: 240000 });
  q = await qState();
  check('một việc lỗi (thư mục mất): ghi lỗi, chạy tiếp việc sau', q.items.map((it) => it.status).join() === 'error,done' &&
        q.items[0].note.includes('Thư mục lưu không còn') && (await page.locator('#render-msg').textContent()).includes('1 việc đã lưu, 1 việc lỗi'));
  await page.locator('#rd-queue-clear').click();
  await page.evaluate(() => VGDRender.setOutTile(128));
  await page.locator('#rd-out-image-q').click();
  await page.waitForFunction(() => VGDRender.debug().queue.items.length === 1);
  await page.locator('#rd-out-image-q').click();
  await page.waitForFunction(() => VGDRender.debug().queue.items.length === 2);
  const cancels0 = await calls(page, 'render_out_cancel');
  await page.locator('#rd-queue-run').click();
  await page.waitForFunction(() => /mảnh/.test(VGDRender.debug().out.progress), null, { timeout: 60000 });
  await page.locator('#rd-queue-stop').click();
  await page.waitForTimeout(200);
  q = await qState();
  check('Dừng hàng chờ giữa chừng: hủy việc đang chạy, việc sau vẫn chờ, báo Ruby bỏ file dở', !q.running && !(await state(page)).out.busy &&
        q.items.map((it) => it.status).join() === 'cancelled,wait' && (await calls(page, 'render_out_cancel')) === cancels0 + 1);
  // ---- Hàng chờ giữ lại khi đóng cửa sổ (0.20.0-beta.33): mở cửa sổ xin Ruby hàng chờ đã lưu; chưa nhận thì chưa gửi lưu.
  check('mở cửa sổ: xin Ruby hàng chờ đã lưu một lần; chưa nhận thì chưa gửi lưu', (await calls(page, 'render_queue')) === 1 &&
        (await calls(page, 'render_queue_save')) === 0 && !(await qState()).loaded);
  await page.evaluate(() => {
    const cam = (x) => ({ eye: [x, 2, 4], target: [0, 0, 0], fov: 50 });
    VGD.onRenderQueue({ items: [
      { id: 1, kind: 'image', file: 'C:/anh/cu.png', name: 'cu.png', format: 'png', width: 1280, height: 720,
        settings: { size: 'fhd', samples: 1, format: 'png' }, view: cam(3), status: 'wait', note: 'Chưa xong: cửa sổ đóng khi đang xuất.' },
      { id: 2, kind: 'video', file: 'C:/anh/cu.mp4', name: 'cu.mp4', format: 'mp4', width: 1920, height: 1080,
        settings: { seconds: 4, fps: 30 }, view: cam(1), cams: [cam(1), cam(-1)], seconds: 4, status: 'done', note: '' }] });
  });
  q = await qState();
  const restoredText = await page.locator('#rd-queue-list li').nth(2).textContent();
  check('nhận hàng chờ đã lưu: xếp sau việc đang có, đánh số tiếp, tên tính lại (video có số giây), việc dở ghi chưa xong',
        q.loaded && q.items.map((it) => it.status).join() === 'cancelled,wait,wait,done' && q.items[2].id === q.seq - 1 &&
        q.items[2].label === 'Ảnh 1280 × 720' && q.items[3].label === 'Video 1920 × 1080, 4 giây' && restoredText.includes('Chưa xong'));
  let qsaves = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_queue_save').map((c) => JSON.parse(c.args[0])));
  const s0 = qsaves[qsaves.length - 1];
  check('đã nhận: gửi Ruby lưu cả hàng chờ (nơi lưu, cỡ, thiết lập, góc nhìn; video có góc máy), không gửi tên hiển thị, đường bay',
        qsaves.length === 1 && !s0.running && s0.items.length === 4 && s0.items.every((it) => it.file && it.settings && it.view && it.width > 0 &&
        !('label' in it) && !('path' in it)) && s0.items[3].cams.length === 2 && s0.items[3].seconds === 4);
  await page.locator('#rd-queue-list li').nth(3).locator('.rd-queue-del').click();
  await page.evaluate(() => VGDRender.setOutTile(4096));
  await page.locator('#rd-queue-run').click();
  await page.waitForFunction(() => !VGDRender.debug().queue.running, null, { timeout: 240000 });
  qsaves = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_queue_save').map((c) => JSON.parse(c.args[0])));
  const sEnd = qsaves[qsaves.length - 1];
  check('bỏ một việc, chạy hàng chờ: gửi lưu khi đổi, lúc chạy báo đang chạy, xong gửi bản cuối không chạy',
        qsaves[1].items.length === 3 && qsaves.some((s) => s.running) && !sEnd.running &&
        sEnd.items.map((it) => it.status).join() === 'cancelled,done,done' &&
        (await page.evaluate(() => window.__begins.map((b) => b.data.path))).slice(-1)[0] === 'C:/anh/cu.png');
  const nSaves = qsaves.length;
  await page.evaluate(() => VGDRender.debug());
  check('không đổi gì: không gửi lưu lại', (await calls(page, 'render_queue_save')) === nSaves);
  await page.locator('#rd-queue-clear').click();
  check('Xóa việc đã xong: gửi lưu hàng chờ rỗng', (await page.evaluate(() => {
    const c = window.__calls.filter((x) => x.name === 'render_queue_save');
    return JSON.parse(c[c.length - 1].args[0]).items.length;
  })) === 0);
  // ---- Mở file khác trong SketchUp khi cửa sổ đang mở (0.20.0-beta.43): hàng chờ thay bằng hàng chờ của file mới,
  // không gửi hàng chờ cũ đi lưu (Ruby sẽ ghi vào file mới); đang xuất thì dừng.
  const swItem = (file) => ({ id: 1, kind: 'image', file: file, name: file.split('/').pop(), format: 'png', width: 1280, height: 720,
    settings: { size: 'fhd', samples: 1, format: 'png' }, view: { eye: [3, 2, 4], target: [0, 0, 0], fov: 50 }, status: 'wait', note: '' });
  let sw0 = await calls(page, 'render_queue_save');
  await page.evaluate((it) => VGD.onRenderModelSwitch({ items: [it] }), swItem('C:/anh/file-moi.png'));
  q = await qState();
  check('mở file khác: hàng chờ là của file mới, không gửi lưu lại, báo trên khung',
        q.loaded && q.items.length === 1 && q.items[0].file === 'C:/anh/file-moi.png' && q.items[0].label === 'Ảnh 1280 × 720' &&
        (await calls(page, 'render_queue_save')) === sw0 && (await page.locator('#render-msg').textContent()).includes('file khác'),
        JSON.stringify(q.items));
  // Giữ việc đang xuất: Ruby giả chưa trả lời nơi lưu, nên việc còn chạy lúc báo mở file khác.
  await page.evaluate(() => { window.__heldBegin = window.__fake.render_out_begin; window.__fake.render_out_begin = () => {}; });
  await page.locator('#rd-queue-run').click();
  await page.waitForFunction(() => VGDRender.debug().queue.running && VGDRender.debug().out.busy, null, { timeout: 60000 });
  const swCancels = await calls(page, 'render_out_cancel');
  sw0 = await calls(page, 'render_queue_save');
  await page.evaluate((it) => VGD.onRenderModelSwitch({ items: [it] }), swItem('C:/anh/file-thu-ba.png'));
  await page.waitForTimeout(200);
  q = await qState();
  check('mở file khác khi đang chạy hàng chờ: dừng xuất, bỏ file dở, hàng chờ của file mới còn chờ, không gửi lưu hàng chờ cũ',
        !q.running && !(await state(page)).out.busy && (await calls(page, 'render_out_cancel')) === swCancels + 1 &&
        q.items.length === 1 && q.items[0].file === 'C:/anh/file-thu-ba.png' && q.items[0].status === 'wait' &&
        (await calls(page, 'render_queue_save')) === sw0, JSON.stringify(q.items));
  await page.evaluate(() => { window.__fake.render_out_begin = window.__heldBegin; });
  await page.evaluate(() => VGD.onRenderModelSwitch({ items: [] }));
  check('mở file chưa có hàng chờ: hàng chờ rỗng', (await qState()).items.length === 0);
  await page.locator('#rd-queue-btn').click();
  check('bấm Hàng chờ lần nữa: đóng bảng', await page.locator('#rd-queue').isHidden());
  await page.evaluate((s) => { VGDRender.setOutTile(0); window.__fake = null; VGD.onRenderLive({ live: s.live, view: s.view }); }, syncBefore);
  await page.locator('#rd-mode-image').click();

  // ---- Thiết lập theo Scene (0.20.0-beta.51, như danh sách Scene của D5): mỗi góc nhìn / Scene SketchUp lưu môi trường,
  // hậu kỳ, phơi sáng và mặt cắt gần riêng. Lưu riêng từng scene (mặc định): bấm Scene là đọc thiết lập của Scene đó
  // (không ghi model), sửa xong bấm Cập nhật mới lưu vào Scene; Áp cho tất cả: đổi Scene giữ thiết lập đang dùng.
  // Chép / Dán thiết lập giữa các Scene; bay chuyển cảnh khi đổi Scene (công tắc tắt được). Hàng chờ giữ thiết lập.
  const lookOf = (env, exposure) => ({ env: env, exposure: exposure || 0, clip: 0 });
  const lkCam = (eye) => ({ eye: eye, target: [0, 1, 0], up: [0, 1, 0], fov: 40, perspective: true, fov_is_height: true });
  const lkPages = [{ id: 'su-0', name: 'Hiên', camera: lkCam([4, 1.5, 4]), look: lookOf({ sky: { mode: 'sunset' }, fog: { on: true, distance: 120 } }, 1) },
    { id: 'su-1', name: 'Bếp', camera: lkCam([-3, 1.6, 2]), look: null }];
  const lkSaved = [{ id: 'v1', name: 'Góc A', eye: [2, 1.6, 5], target: [0, 1, 0], fov: 50, two_point: false,
    look: lookOf({ sky: { mode: 'overcast' } }, -1) }];
  const lkItem = (id) => page.locator('.rd-item[data-id="' + id + '"]');
  const lkCalls = (name) => page.evaluate((n) => window.__calls.filter((c) => c.name === n).map((c) => JSON.parse(c.args[0])), name);
  await page.evaluate(() => VGD.onRenderEnv({ settings: {}, geo: null, sketchup: null }));
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'separate' }), { p: lkPages, s: lkSaved });
  check('cách lưu: mặc định Lưu riêng từng scene (công tắc bật)',
        (await page.locator('#rd-look-separate').getAttribute('aria-checked')) === 'true' && (await state(page)).views.mode === 'separate');
  check('Scene có thiết lập riêng có dấu chấm, Scene chưa có thì không',
        await lkItem('su-0').locator('.rd-look-dot').isVisible() && await lkItem('v1').locator('.rd-look-dot').isVisible() &&
        (await lkItem('su-1').locator('.rd-look-dot').count()) === 0);
  check('bay chuyển cảnh đã tắt ở trên: nhớ trên máy',
        (await page.locator('#rd-view-fly').getAttribute('aria-checked')) === 'false' &&
        (await page.evaluate(() => localStorage.getItem('vgd.render.fly'))) === '0');
  const envSaves0 = await calls(page, 'render_env_save');
  await lkItem('su-0').locator('.rd-item-name').click();
  let lk = await state(page);
  check('Lưu riêng: bấm Scene có thiết lập thì đọc thiết lập đó (bầu trời, sương, phơi sáng), nhảy ngay tới góc, không ghi model',
        lk.env.settings.sky.mode === 'sunset' && lk.env.settings.fog.on && lk.env.settings.fog.distance === 120 && lk.nav.exposure === 1 &&
        lk.camera.position.map(r3).join() === '4,1.5,4' && (await calls(page, 'render_env_save')) === envSaves0 &&
        (await page.locator('#rd-sky-modes [data-sky="sunset"]').getAttribute('aria-pressed')) === 'true', JSON.stringify(lk.env.settings.sky));
  check('Scene đang chọn khớp thiết lập: nút Cập nhật không nhắc', !(await lkItem('su-0').locator('.rd-look-update').getAttribute('class')).includes('rd-stale'));
  await page.locator('#rd-tab-env').click();
  await page.locator('#rd-fog-on').click();
  lk = await state(page);
  const envSaved = (await lkCalls('render_env_save')).pop();
  check('sửa môi trường khi đang ở Scene: lưu vào thiết lập chung như trước (từ thiết lập của Scene), Cập nhật nhắc chưa lưu vào Scene, tạm khóa tới khi lưu xong',
        envSaved && envSaved.settings.sky.mode === 'sunset' && envSaved.settings.fog.on === false &&
        (await lkItem('su-0').locator('.rd-look-update').getAttribute('class')).includes('rd-stale') &&
        await lkItem('su-0').locator('.rd-look-update').isDisabled(), JSON.stringify(envSaved && envSaved.settings.fog));
  await page.evaluate((s) => VGD.onRenderEnv({ settings: s.settings, seq: s.seq, geo: null, sketchup: null }), envSaved);
  await lkItem('su-0').locator('.rd-look-update').click();
  let pl = (await lkCalls('render_page_look')).pop();
  check('Cập nhật Scene SketchUp: gửi Ruby thiết lập đang dùng (Scene, tên, môi trường, phơi sáng), không đổi camera Scene',
        pl && pl.id === 'su-0' && pl.name === 'Hiên' && pl.look.env.sky.mode === 'sunset' && pl.look.env.fog.on === false &&
        pl.look.exposure === 1 && !('camera' in pl), JSON.stringify(pl));
  lkPages[0].look = pl.look;
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'separate', message: 'Đã lưu thiết lập Scene.' }), { p: lkPages, s: lkSaved });
  check('Ruby gửi lại: hết nhắc Cập nhật', !(await lkItem('su-0').locator('.rd-look-update').getAttribute('class')).includes('rd-stale'));
  await lkItem('su-1').locator('.rd-item-name').click();
  lk = await state(page);
  check('Scene chưa có thiết lập riêng: giữ thiết lập đang dùng (như model cũ), chỉ đổi góc',
        lk.env.settings.sky.mode === 'sunset' && lk.nav.exposure === 1 && lk.camera.position.map(r3).join() === '-3,1.6,2');
  await lkItem('v1').locator('.rd-item-name').click();
  lk = await state(page);
  check('bấm góc nhìn đã lưu có thiết lập: đọc thiết lập đó', lk.env.settings.sky.mode === 'overcast' && lk.nav.exposure === -1);
  await lkItem('v1').locator('.rd-look-copy').click();
  check('Chép thiết lập: nút Dán mở ở các Scene', await lkItem('su-1').locator('.rd-look-paste').isEnabled());
  await lkItem('su-1').locator('.rd-look-paste').click();
  pl = (await lkCalls('render_page_look')).pop();
  check('Dán lên Scene SketchUp: gửi Ruby đúng thiết lập đã chép', pl.id === 'su-1' && pl.name === 'Bếp' &&
        JSON.stringify(pl.look) === JSON.stringify((await state(page)).views.saved[0].look), JSON.stringify(pl));
  lkPages[1].look = pl.look;
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'separate' }), { p: lkPages, s: lkSaved });
  await lkItem('su-0').locator('.rd-look-copy').click();
  await lkItem('v1').locator('.rd-look-paste').click();
  let vs = await lastSave();
  check('Dán lên góc nhìn đã lưu: gửi Ruby cả danh sách, góc đó mang thiết lập đã chép, giữ camera',
        vs && vs[0].id === 'v1' && vs[0].look.env.sky.mode === 'sunset' && vs[0].eye.join() === '2,1.6,5');
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'separate' }), { p: lkPages, s: lkSaved });
  await moveCam([1, 2, 6]);
  await lkItem('v1').locator('.rd-look-update').click();
  vs = await lastSave();
  check('Cập nhật góc nhìn đã lưu: thay camera bằng góc đang xem và lưu thiết lập đang dùng',
        vs[0].eye.map(r3).join() === '1,2,6' && vs[0].look.env.sky.mode === 'overcast' && vs[0].look.exposure === -1);
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'separate' }), { p: lkPages, s: lkSaved });
  await page.locator('#rd-look-separate').click();
  const sm = (await lkCalls('render_scene_mode')).pop();
  check('tắt Lưu riêng: gửi Ruby cách lưu Áp cho tất cả', sm && sm.mode === 'all');
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'all' }), { p: lkPages, s: lkSaved });
  await lkItem('su-0').locator('.rd-item-name').click();
  lk = await state(page);
  check('Áp cho tất cả: đổi Scene giữ thiết lập đang dùng (không đọc thiết lập của Scene), không có dấu nhắc Cập nhật',
        (await page.locator('#rd-look-separate').getAttribute('aria-checked')) === 'false' &&
        lk.env.settings.sky.mode === 'overcast' && lk.nav.exposure === -1 && lk.camera.position.map(r3).join() === '4,1.5,4');
  await page.evaluate((d) => VGD.onRenderViews({ pages: d.p, saved: d.s, mode: 'separate' }), { p: lkPages, s: lkSaved });
  await page.locator('#rd-view-fly').click();
  await lkItem('su-1').locator('.rd-item-name').click();
  lk = await state(page);
  const flying = lk.views.fly && lk.camera.position.map(r3).join() !== '-3,1.6,2';
  await page.waitForFunction(() => !VGDRender.debug().views.fly, null, { timeout: 5000 });
  lk = await state(page);
  check('bay chuyển cảnh: máy ảnh bay dần tới Scene rồi dừng đúng góc', flying && lk.camera.position.map(r3).join() === '-3,1.6,2' &&
        lk.env.settings.sky.mode === 'overcast');
  await page.locator('#rd-view-fly').click();
  // Hàng chờ (Lưu riêng): việc giữ thiết lập lúc thêm; chạy thì dùng thiết lập đó, xong trả lại thiết lập đang dùng.
  await page.evaluate(() => {
    window.__begins = [];
    window.__fake = {
      render_out_pick: (json) => {
        const d = JSON.parse(json);
        setTimeout(() => VGD.onRenderQueuePick({ id: d.id, ok: true, path: 'C:/anh/lk-' + d.id + '.png', format: 'png', name: 'lk-' + d.id + '.png' }), 0);
      },
      render_out_begin: (json) => {
        const d = JSON.parse(json);
        window.__begins.push({ data: d, sky: VGDRender.debug().env.settings.sky.mode, exposure: VGDRender.debug().nav.exposure });
        setTimeout(() => VGD.onRenderOut({ ok: true, format: 'png', name: String(d.path).split('/').pop() }), 0);
      },
      render_out_part: (json) => {
        const d = JSON.parse(json);
        setTimeout(() => VGD.onRenderOutAck({ key: d.key, index: d.index }), 0);
      },
      render_out_end: () => setTimeout(() => VGD.onRenderOutDone({ folder: 'C:/anh', files: [] }), 0)
    };
    VGDRender.setOutTile(4096);
  });
  await lkItem('su-0').locator('.rd-item-name').click(); // thiết lập Hiên: chiều tà, phơi sáng 1
  await page.locator('#rd-mode-image').click();
  await page.locator('#rd-out-size').selectOption('fhd');
  await page.locator('#rd-out-samples').selectOption('1');
  const qn = (await qState()).items.length;
  await page.locator('#rd-out-image-q').click();
  await page.waitForFunction((n) => VGDRender.debug().queue.items.length === n + 1, qn);
  const qsave = (await lkCalls('render_queue_save')).pop();
  const qLook = qsave.items[qsave.items.length - 1].look;
  check('thêm vào hàng chờ (Lưu riêng): việc mang thiết lập đang dùng', qLook && qLook.env.sky.mode === 'sunset' && qLook.exposure === 1);
  await lkItem('v1').locator('.rd-item-name').click(); // về u ám, phơi sáng -1
  check('thêm xong: bảng Hàng chờ tự mở', (await qState()).open);
  await page.locator('#rd-queue-run').click();
  await page.waitForFunction(() => !VGDRender.debug().queue.running, null, { timeout: 240000 });
  lk = await state(page);
  const qb = await page.evaluate(() => window.__begins.pop());
  check('chạy hàng chờ: xuất bằng thiết lập của việc, xong trả lại thiết lập đang dùng',
        qb && qb.sky === 'sunset' && qb.exposure === 1 && lk.env.settings.sky.mode === 'overcast' && lk.nav.exposure === -1, JSON.stringify(qb));
  await page.locator('#rd-queue-btn').click();
  await page.locator('#rd-mode-image').click();
  await page.evaluate(() => { VGDRender.setOutTile(0); window.__fake = null; VGD.onRenderViews({ pages: [], saved: [], mode: 'separate' }); });

  // Model lớn hơn (swiftshader: chỉ để biết không treo; tốc độ thật phải đo trên card đồ họa).
  const big = sample('lon', 400, 300);
  const ms = await send(page, big, 2000000);
  const bigCalls = await page.evaluate(() => { VGDRender.colors(); return VGDRender.debug().calls; });
  check(`model ${big.meta.stats.instances} bản, ${(big.b64.length * 0.75 / 1048576).toFixed(1)} MB: nạp xong (${ms} ms), vẽ ${bigCalls} lần / khung`,
        (await state(page)).loaded && bigCalls < 20);

  // ---- Mở file khác khi khung đã có model (0.20.0-beta.52, anh chọn "Chờ anh bấm Nhập"): bỏ model của file cũ, không tự
  // xin đọc file mới, màn chờ có nút Nhập model. Đang ở Sơ đồ thì lúc bật Render tự đọc như lần mở đầu.
  let imports = await calls(page, 'render_model');
  await page.evaluate(() => VGD.onRenderModelSwitch({ items: [], wait: true }));
  await page.waitForTimeout(100);
  check('mở file khác khi đang ở Render: bỏ model file cũ, không tự xin đọc, màn chờ báo bấm Nhập model',
        !(await state(page)).loaded && (await calls(page, 'render_model')) === imports && await page.locator('#render-loading').isVisible() &&
        (await page.locator('#render-loading-text').textContent()).includes('Nhập model') && await page.locator('#render-reload').isVisible() &&
        (await page.locator('#render-reload').textContent()) === 'Nhập model' && await page.locator('#render-loading-cancel').isHidden());
  await page.locator('#render-reload').click();
  const imp = await page.evaluate(() => window.__calls.filter((c) => c.name === 'render_model').pop());
  check('bấm Nhập model trên màn chờ: xin Ruby đọc đủ model của file mới', (await calls(page, 'render_model')) === imports + 1 &&
        JSON.parse(imp.args[0]).full === true && (await page.locator('#render-loading-text').textContent()).startsWith('Đang đọc model'));
  await send(page, big, 2000000);
  check('đọc xong file mới: khung có model, tắt màn chờ', (await state(page)).loaded && await page.locator('#render-loading').isHidden());
  await page.locator('#mode-diagram').click();
  await page.evaluate(() => VGD.onRenderModelSwitch({ items: [], wait: true }));
  imports = await calls(page, 'render_model');
  check('mở file khác khi đang ở Sơ đồ: không xin đọc', !(await state(page)).loaded && (await calls(page, 'render_model')) === imports);
  await page.locator('#mode-render').click();
  check('bật lại Render sau khi đổi file: tự đọc file mới như lần mở đầu', (await calls(page, 'render_model')) === imports + 1);
  await send(page, big, 2000000);

  // Lần mở sau khi đã chọn Sơ đồ lắp ráp: mở thẳng sơ đồ, KHÔNG tải phần render.
  await page.locator('#mode-diagram').click();
  await page.reload();
  await page.waitForTimeout(300);
  check('mở lại khi đã chọn Sơ đồ lắp ráp: mở sơ đồ, chưa tải render.js, chưa xin đọc model render',
        await page.evaluate(() => !window.VGDRender && !document.querySelector('script[src="render.js"]')) &&
        (await calls(page, 'render_model')) === 0 && await page.locator('main.workspace').isVisible());

  check('không có lỗi JavaScript', errors.length === 0, errors.join(' | '));
  if (errors.length) console.log(errors);
  await browser.close();
  fs.rmSync(tmp, { recursive: true, force: true });
  console.log(`\n${pass} đạt, ${failed.length} lỗi`);
  process.exit(failed.length ? 1 : 0);
})().catch((error) => { console.error(error); process.exit(1); });
