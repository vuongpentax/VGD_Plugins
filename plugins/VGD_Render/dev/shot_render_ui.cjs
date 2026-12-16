// Chụp ảnh giao diện VGD Render (Chromium, không có SketchUp) để xem nhanh: màn hình Render, các bảng, sơ đồ lắp ráp; sáng và tối.
// Không kiểm tra gì: dữ liệu là model mẫu giả lập (dev/render_sample_model.rb), Ruby giả trả lời bằng VGD.on...
// Ảnh chỉ là trình duyệt giả lập, KHÔNG phải SketchUp thật; WebGL chạy bằng swiftshader (phần mềm).
// Chạy từ plugins/VGD_Render: node dev/shot_render_ui.cjs <thư mục lưu ảnh>
// (đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local; cần ruby để dựng GLB mẫu)
const path = require('path');
const fs = require('fs');
const os = require('os');
const { execFileSync } = require('child_process');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const dialog = 'file://' + path.resolve(__dirname, '../runtime/vgd_render/ui/dialog.html');
const out = process.argv[2];
if (!out) {
  console.error('Cần thư mục lưu ảnh: node dev/shot_render_ui.cjs <thư mục>');
  process.exit(2);
}
fs.mkdirSync(out, { recursive: true });
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'vgd-shot-'));

// glTF tự chứa: hộp 1 × 2 × 0,5 m làm mô hình thư viện mẫu (như dev/test_render_ui.cjs).
const gltfBox = (() => {
  const p = [];
  for (const x of [-0.25, 0.25]) for (const y of [-0.45, 0.45]) for (const z of [-0.2, 0.2]) p.push(x, y, z);
  const idx = [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3];
  const buf = Buffer.concat([Buffer.from(new Float32Array(p).buffer), Buffer.from(new Uint16Array(idx).buffer)]);
  return JSON.stringify({ asset: { version: '2.0' }, scene: 0, scenes: [{ nodes: [0] }], nodes: [{ mesh: 0 }],
    meshes: [{ primitives: [{ attributes: { POSITION: 0 }, indices: 1, material: 0 }] }], materials: [{ pbrMetallicRoughness: { baseColorFactor: [0.3, 0.55, 0.25, 1] } }],
    buffers: [{ byteLength: buf.length, uri: 'data:application/octet-stream;base64,' + buf.toString('base64') }],
    bufferViews: [{ buffer: 0, byteOffset: 0, byteLength: 96 }, { buffer: 0, byteOffset: 96, byteLength: 72 }],
    accessors: [{ bufferView: 0, componentType: 5126, count: 8, type: 'VEC3', min: [-0.25, -0.45, -0.2], max: [0.25, 0.45, 0.2] },
      { bufferView: 1, componentType: 5123, count: 36, type: 'SCALAR' }] });
})();

async function send(page, model) {
  await page.evaluate(({ b64, meta }) => {
    VGD.onRenderBegin({ stats: meta.stats, camera: meta.camera, update: meta.update });
    for (let i = 0; i < b64.length; i += 50000) VGD.onRenderChunk(b64.slice(i, i + 50000));
    VGD.onRenderEnd({});
  }, model);
  await page.waitForFunction(() => { const s = VGD.__render().state; return s && s.loaded && !s.loading; }, null, { timeout: 120000 });
}

const lastArgs = (page, name) => page.evaluate((n) => { const c = window.__calls.filter((x) => x.name === n).pop(); return c ? JSON.parse(c.args[0]) : null; }, name);

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2 });
  await page.addInitScript(() => {
    window.__calls = [];
    window.sketchup = new Proxy({}, { get: (_t, name) => (...args) => { window.__calls.push({ name, args }); } });
  });
  await page.goto(dialog);
  await page.waitForFunction(() => VGD.__render().state !== null);
  const file = path.join(tmp, 'mau.glb');
  execFileSync('ruby', [path.join(__dirname, 'render_sample_model.rb'), file, '12', '0', '--lights', '--assets', '--scatter']);
  const model = { b64: fs.readFileSync(file).toString('base64'), meta: JSON.parse(fs.readFileSync(file.replace(/\.glb$/, '.json'))) };
  await send(page, model);
  // Mô hình thư viện mẫu tải xong: hộp thay thế và vùng rải vẽ mô hình thật.
  await page.evaluate((text) => VGD.onRenderAsset({ id: 'ghe_thu', data: text, done: true }), gltfBox);
  await page.waitForFunction(() => VGD.__render().state.assets.loaded.length === 1);
  const shots = [];
  const close = () => page.evaluate(() => document.body.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))); // đóng bảng nổi
  await page.locator('#rd-pop-nav-btn').click();
  await page.locator('#render-fit').click();
  await close();
  // Mỗi ảnh chụp cả giao diện sáng và tối (…_sang.png, …_toi.png), độ nét gấp đôi.
  async function shot(name, fn) {
    try {
      if (fn) await fn();
      for (const [theme, tail] of [['light', 'sang'], ['dark', 'toi']]) {
        await page.evaluate((t) => document.documentElement.setAttribute('data-theme', t), theme);
        await page.waitForTimeout(800);
        await page.screenshot({ path: path.join(out, name + '_' + tail + '.png') });
        shots.push(name + '_' + tail);
      }
      console.log('OK   ' + name);
    } catch (e) {
      console.log('LỖI ' + name + ': ' + e.message.split('\n')[0]);
    }
  }

  // Bố cục kiểu D5 (0.20.0-beta.26): thanh trên, cột trái (góc nhìn, đèn, vùng rải), khung giữa có nút trên khung, cột phải.
  await shot('01_render', async () => {
    const c = (await page.evaluate(() => VGD.__render().state)).camera;
    await page.evaluate((cam) => VGD.onRenderViews({ pages: [
      { id: 'su-0', name: 'Phòng khách', camera: { eye: [4, 1.5, 4], target: [0, 1, 0], up: [0, 1, 0], fov: 40, perspective: true, fov_is_height: true } },
      { id: 'su-1', name: 'Bếp', camera: { eye: [-3, 1.6, 2], target: [0, 1, 0], up: [0, 1, 0], fov: 45, perspective: true, fov_is_height: true } }],
    saved: [{ id: 'v1', name: 'Góc tổng', eye: cam.position, target: cam.target, fov: 50, two_point: false },
      { id: 'v2', name: 'Góc gần', eye: cam.position.map((v, i) => v + (cam.target[i] - v) * 0.4), target: cam.target, fov: 40, two_point: true }] }), c);
    await page.locator('#rd-tab-env').click();
  });
  await shot('02_bang_camera', () => page.locator('#rd-pop-camera-btn').click());
  await shot('03_bang_hien_thi', async () => { await close(); await page.locator('#rd-pop-display-btn').click(); });
  await shot('04_menu', async () => { await close(); await page.locator('#rd-menu-btn').click(); });
  await shot('05_vat_lieu', async () => {
    await close();
    // Từ 0.20.0-beta.57 tab Thuộc tính chỉ hiện khi đang chọn: bấm lên một mặt có vật liệu để mở.
    const box = await page.locator('#render-canvas').boundingBox();
    const spot = await page.evaluate((b) => {
      for (let gy = 1; gy < 24; gy++) {
        for (let gx = 1; gx < 24; gx++) {
          const x = b.x + b.width * gx / 24;
          const y = b.y + b.height * gy / 24;
          const info = VGDRender.pickInfo(x, y);
          if (info && info.top === 'render-canvas' && info.first.length && info.first[0].key) return { x: x, y: y };
        }
      }
      return null;
    }, box);
    if (spot) await page.mouse.click(spot.x, spot.y);
    const keys = Object.keys((await page.evaluate(() => VGD.__render().state)).materials.byKey);
    await page.evaluate((list) => VGD.onRenderMaterials({ materials: list, settings: {} }),
      keys.map((k, i) => ({ key: k, name: ['Gỗ sồi', 'Sơn trắng', 'Inox', 'Vải bọc', 'Kính'][i % 5] + (i >= 5 ? ' ' + i : ''), color: '#8a8a8a', alpha: 1, texture: i === 0 })));
    await page.locator('#rd-mat-list .rd-item-name').first().click();
    await page.locator('#rd-mat-template').selectOption({ index: 1 });
  });
  await shot('06_thu_vien_vat_lieu', async () => {
    await page.locator('#rd-lib-btn').click();
    await page.locator('#rd-libcat-mats').click();
    await page.locator('#rd-lib-q').fill('wood');
    await page.locator('#rd-lib-search').click();
    const s = await lastArgs(page, 'render_library_search');
    await page.evaluate((seq) => VGD.onRenderLibrary({ seq: seq, more: true, items: [
      { id: 'oak', name: 'Gỗ sồi', thumb: '' }, { id: 'walnut', name: 'Gỗ óc chó', thumb: '' }, { id: 'pine', name: 'Gỗ thông', thumb: '' }] }), s.seq);
  });
  await shot('07_den', async () => {
    await page.locator('#rd-lib-close').click();
    await page.locator('#rd-pick-model').click();
    await page.locator('#rd-ltab-objects').click(); // từ beta.57 danh sách đèn, vùng rải ở tab Đối tượng của cột trái
    await page.locator('#rd-light-list .rd-item-name').first().click();
  });
  await shot('08_hieu_ung', async () => {
    await page.locator('#rd-pick-mat').click();
    await page.locator('#rd-tab-post').click();
    for (const id of ['#rd-bloom-on', '#rd-vignette-on']) {
      const sw = page.locator(id);
      if (await sw.count() && (await sw.getAttribute('aria-checked')) === 'false') await sw.click();
    }
  });
  await shot('09_xuat_anh', async () => { await page.locator('#rd-tab-env').click(); await page.locator('#rd-mode-image').click(); });
  await shot('10_xuat_video', () => page.locator('#rd-mode-video').click());
  await shot('11_mo_hinh_rai', async () => {
    await page.locator('#rd-mode-video').click();
    await page.locator('#rd-lib-btn').click();
    await page.locator('#rd-libcat-assets').click();
    await page.locator('#rd-asset-q').fill('chair');
    await page.locator('#rd-asset-search').click();
    const s = await lastArgs(page, 'render_library_search');
    await page.evaluate((seq) => VGD.onRenderLibrary({ seq: seq, source: 'polyhaven_model', more: true, items: [
      { id: 'ghe_thu', name: 'Ghế gỗ', thumb: '' }, { id: 'cay_chau', name: 'Cây chậu', thumb: '' }, { id: 'da_cuoi', name: 'Đá cuội', thumb: '' },
      { id: 'den_ban', name: 'Đèn bàn', thumb: '' }] }), s.seq);
    await page.locator('#rd-scatter-list .rd-item-name').first().click();
  });
  await shot('12_so_do_lap_rap', async () => {
    await page.locator('#mode-diagram').click();
    await page.evaluate(() => {
      VGD.onTree({ nodes: [
        { key: 1, name: 'Tủ bếp dưới', count: 1, ids: [1], order: 1, mixed: false, children: [
          { key: 2, name: 'Hông trái', count: 1, ids: [2], order: 1, mixed: false, children: [] },
          { key: 3, name: 'Hông phải', count: 1, ids: [3], order: 2, mixed: false, children: [] },
          { key: 4, name: 'Đáy', count: 1, ids: [4], order: 3, mixed: false, children: [] },
          { key: 5, name: 'Cánh', count: 2, ids: [5, 6], order: 4, mixed: false, children: [] }] }] });
      const box = (x, y, z, w, d, h) => {
        const p = [[x, y, z], [x + w, y, z], [x + w, y + d, z], [x, y + d, z], [x, y, z + h], [x + w, y, z + h], [x + w, y + d, z + h], [x, y + d, z + h]];
        const f = [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7]];
        return [].concat(...f.map((t) => [].concat(...t.map((i) => p[i]))));
      };
      VGD.onScene({ truncated: false, parts: [
        { id: 2, name: 'Hông trái', order: 1, positions: box(0, 0, 0, 0.7, 22, 32) },
        { id: 3, name: 'Hông phải', order: 2, positions: box(23.3, 0, 0, 0.7, 22, 32) },
        { id: 4, name: 'Đáy', order: 3, positions: box(0.7, 0, 3, 22.6, 22, 0.7) },
        { id: 5, name: 'Cánh', order: 4, positions: box(0, -0.8, 0, 11.9, 0.7, 32) },
        { id: 6, name: 'Cánh', order: 4, positions: box(12.1, -0.8, 0, 11.9, 0.7, 32) }] });
    });
  });
  await browser.close();
  console.log(shots.length + ' ảnh trong ' + out);
  process.exit(shots.length ? 0 : 1);
})().catch((e) => { console.error(e); process.exit(1); });
