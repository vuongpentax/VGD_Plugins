// Kiểm tra chế độ Render trong hộp thoại VGD Diagram (Chromium, không có SketchUp): chỉ tải render.js khi bật,
// nạp GLB mẫu như Ruby gửi (Dialog#send_render_model), instancing, UV, tone mapping, bật / tắt về sơ đồ, lỗi.
// WebGL chạy bằng swiftshader (phần mềm): số đo tốc độ ở đây KHÔNG phải tốc độ trên card đồ họa thật.
// Chạy từ plugins/VGD_Diagram: node dev/test_render_ui.cjs [thư mục lưu ảnh chụp]
// (đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local; cần ruby để dựng GLB mẫu)
const path = require('path');
const fs = require('fs');
const os = require('os');
const { execFileSync } = require('child_process');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const dialog = 'file://' + path.resolve(__dirname, '../runtime/vgd_diagram/ui/dialog.html');
const shots = process.argv[2] || null;
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'vgd-render-'));

let pass = 0;
const failed = [];
function check(name, ok) {
  ok ? pass++ : failed.push(name);
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${name}`);
}

// Dựng GLB mẫu bằng chính mã Ruby của plugin (model giả lập, dev/render_sample_model.rb).
function sample(name, chairs, strips) {
  const file = path.join(tmp, name + '.glb');
  execFileSync('ruby', [path.join(__dirname, 'render_sample_model.rb'), file, String(chairs), String(strips)]);
  return { b64: fs.readFileSync(file).toString('base64'), meta: JSON.parse(fs.readFileSync(file.replace(/\.glb$/, '.json'))) };
}

// Gửi model như Ruby: begin, nhiều đoạn base64 (dài bội số 4), end.
async function send(page, model, chunk) {
  await page.evaluate(({ b64, meta, chunk }) => {
    VGD.onRenderBegin({ stats: meta.stats, camera: meta.camera });
    for (let i = 0; i < b64.length; i += chunk) VGD.onRenderChunk(b64.slice(i, i + chunk));
    VGD.onRenderEnd({});
  }, { b64: model.b64, meta: model.meta, chunk: chunk });
  const started = Date.now();
  await page.waitForFunction(() => { const s = VGD.__render().state; return s && s.loaded && !s.loading; }, null, { timeout: 120000 });
  return Date.now() - started;
}

const state = (page) => page.evaluate(() => VGD.__render().state);
const calls = (page, name) => page.evaluate((n) => window.__calls.filter((c) => c.name === n).length, name);

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1200, height: 780 }, deviceScaleFactor: shots ? 2 : 1 });
  await page.addInitScript(() => {
    window.__calls = [];
    window.sketchup = new Proxy({}, { get: (_t, name) => (...args) => window.__calls.push({ name, args }) });
  });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  await page.goto(dialog);
  // Sơ đồ có sẵn một model nhỏ (để chắc chế độ Render không làm hỏng khung sơ đồ).
  await page.evaluate(() => {
    VGD.onTree({ nodes: [{ key: 1, name: 'Đáy', count: 1, ids: [1], order: 1, mixed: false, children: [] }] });
    VGD.onScene({ truncated: false, parts: [{ id: 1, name: 'Đáy', order: 1, positions: [0, 0, 0, 100, 0, 0, 0, 100, 0] }] });
  });

  check('mở hộp thoại: CHƯA tải render.js (người chỉ dùng sơ đồ không tải phần render)',
        await page.evaluate(() => !window.VGDRender && !document.querySelector('script[src="render.js"]')));
  check('mở hộp thoại: chưa xin Ruby đọc model render', (await calls(page, 'render_model')) === 0);
  check('khung sơ đồ dùng three.js r187', (await page.evaluate(() => THREE.REVISION)) === '187');

  await page.locator('#render-btn').click();
  await page.waitForFunction(() => VGD.__render().state !== null);
  check('bật Render: tải render.js và xin Ruby đọc model một lần', (await calls(page, 'render_model')) === 1);
  check('bật Render: nút sáng (aria-pressed) và hiện chờ', (await page.locator('#render-btn').getAttribute('aria-pressed')) === 'true' &&
        await page.locator('#render-loading').isVisible());
  const base = await state(page);
  check('khung render: tone mapping ACES, màu sRGB', base.toneMapping === 'aces' && base.outputColorSpace === 'srgb');

  const model = sample('mau', 12, 0);
  await send(page, model, 4000); // đoạn nhỏ để thử ghép nhiều đoạn
  const dbg = await state(page);
  check('nạp được model GLB gửi từng đoạn', dbg.loaded);
  check('12 ghế giống nhau gom thành MỘT nhóm vẽ chung 12 bản', JSON.stringify(dbg.instanced) === '[12]');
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
      await page.screenshot({ path: path.join(shots, `diagram_render_${theme}.png`) });
    }
  }
  await page.locator('#render-sketchup').click();
  check('nút Góc SketchUp về đúng góc lúc làm mới', (await state(page)).camera.position.join() === before);

  // Tắt Render: về sơ đồ, giữ model render (bật lại không đọc lại).
  await page.locator('#render-btn').click();
  check('tắt Render: ẩn khung render, khung sơ đồ còn nguyên',
        await page.locator('#render-stage').isHidden() && (await page.evaluate(() => VGD.__debug().parts)) === 1);
  await page.locator('#render-btn').click();
  check('bật lại Render: không xin Ruby đọc lại, không dựng lại khung', (await calls(page, 'render_model')) === 1 &&
        (await page.evaluate(() => document.querySelectorAll('#render-stage').length)) === 1 && (await state(page)).loaded);

  await page.locator('#render-refresh').click();
  check('nút Làm mới của Render xin Ruby đọc lại model', (await calls(page, 'render_model')) === 2);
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

  // Model lớn hơn (swiftshader: chỉ để biết không treo; tốc độ thật phải đo trên card đồ họa).
  const big = sample('lon', 400, 300);
  const ms = await send(page, big, 2000000);
  const bigCalls = await page.evaluate(() => { VGDRender.colors(); return VGDRender.debug().calls; });
  check(`model ${big.meta.stats.instances} bản, ${(big.b64.length * 0.75 / 1048576).toFixed(1)} MB: nạp xong (${ms} ms), vẽ ${bigCalls} lần / khung`,
        (await state(page)).loaded && bigCalls < 20);

  check('không có lỗi JavaScript', errors.length === 0);
  if (errors.length) console.log(errors);
  await browser.close();
  fs.rmSync(tmp, { recursive: true, force: true });
  console.log(`\n${pass} đạt, ${failed.length} lỗi`);
  process.exit(failed.length ? 1 : 0);
})().catch((error) => { console.error(error); process.exit(1); });
