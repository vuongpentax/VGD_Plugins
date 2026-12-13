// Kiểm tra khung render VGD Render trong Chromium (không có SketchUp): nạp GLB mẫu như Ruby gửi, instancing, UV,
// tone mapping, theme sáng / tối, lỗi khi dữ liệu hỏng. WebGL chạy bằng swiftshader (phần mềm), nên số đo tốc độ
// ở đây KHÔNG phải tốc độ trên card đồ họa thật.
// Chạy từ plugins/VGD_Render: node dev/test_ui.cjs [thư mục lưu ảnh chụp]
// (đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local)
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
function check(name, ok) {
  ok ? pass++ : failed.push(name);
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${name}`);
}

// Dựng GLB mẫu bằng chính mã Ruby của plugin (model giả lập, dev/sample_model.rb).
function sample(name, chairs, strips) {
  const file = path.join(tmp, name + '.glb');
  execFileSync('ruby', [path.join(__dirname, 'sample_model.rb'), file, String(chairs), String(strips)]);
  return { b64: fs.readFileSync(file).toString('base64'), meta: JSON.parse(fs.readFileSync(file.replace(/\.glb$/, '.json'))) };
}

// Gửi model như Ruby (Dialog#transfer_model): begin, nhiều đoạn base64 dài bội số 4, end.
async function send(page, model, chunk) {
  await page.evaluate(({ b64, meta, chunk }) => {
    VGD.onModelBegin({ stats: meta.stats, camera: meta.camera, chunks: Math.ceil(b64.length / chunk) });
    for (let i = 0; i < b64.length; i += chunk) VGD.onModelChunk(b64.slice(i, i + chunk));
    VGD.onModelEnd({});
  }, { b64: model.b64, meta: model.meta, chunk: chunk });
  const started = Date.now();
  await page.waitForFunction(() => VGD.__debug().loaded && document.getElementById('loading').hidden, null, { timeout: 120000 });
  return Date.now() - started;
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1200, height: 760 }, deviceScaleFactor: shots ? 2 : 1 });
  await page.addInitScript(() => {
    window.__calls = [];
    window.sketchup = new Proxy({}, { get: (_t, name) => (...args) => window.__calls.push({ name, args }) });
    localStorage.setItem('vgd.render.theme', 'light');
  });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  await page.goto(dialog);

  check('mở ra là báo sẵn sàng cho Ruby (ready)', (await page.evaluate(() => window.__calls.map((c) => c.name))).includes('ready'));
  check('đang chờ Ruby: hiện "Đang đọc model..."', await page.locator('#loading').isVisible());
  await page.evaluate(() => VGD.onVersion({ version: '0.1.0-beta.1' }));
  check('hiện số phiên bản', (await page.locator('#ver').textContent()) === 'v0.1.0-beta.1');

  const base = await page.evaluate(() => VGD.__debug());
  check('three.js bản r187', base.revision === '187');
  check('WebGL2', base.webgl2);
  check('tone mapping ACES', base.toneMapping === 'aces');

  const model = sample('mau', 12, 0);
  await send(page, model, 4000); // đoạn nhỏ để thử ghép nhiều đoạn
  const dbg = await page.evaluate(() => VGD.__debug());
  check('nạp được model GLB gửi từng đoạn', dbg.loaded);
  check('12 ghế giống nhau gom thành MỘT nhóm vẽ chung 12 bản', JSON.stringify(dbg.instanced) === '[12]');
  check('mọi mesh có UV', dbg.hasUv);
  check('số lần vẽ ít hơn số bản đặt (instancing có tác dụng)', dbg.calls > 0 && dbg.calls < dbg.stats.instances);
  check('dùng góc nhìn SketchUp: vị trí camera = mắt SketchUp đổi sang mét, Y lên',
        dbg.camera.position.map((v) => Math.round(v * 1000) / 1000).join() === [2.54, 1.524, 5.08].join() && dbg.camera.fov === 35);
  check('bảng thông số hiện số tam giác', /74/.test(await page.locator('#stats').textContent()));
  const pixels = await page.evaluate(() => VGD.__colors());
  check('khung render có vẽ model (nhiều màu, không phải nền trơn)', pixels > 20);

  const before = (await page.evaluate(() => VGD.__debug())).camera.position.join();
  await page.locator('#fit').click();
  const fitted = (await page.evaluate(() => VGD.__debug())).camera.position.join();
  check('nút Vừa khung đổi camera', fitted !== before);
  await page.locator('#sketchup-view').click();
  check('nút Góc SketchUp về đúng góc lúc làm mới', (await page.evaluate(() => VGD.__debug())).camera.position.join() === before);

  if (shots) {
    fs.mkdirSync(shots, { recursive: true });
    await page.locator('#fit').click();
    await page.waitForTimeout(1200); // chờ bảng thông số có khung hình / giây
    await page.screenshot({ path: path.join(shots, 'render_gd0_light.png') });
    await page.locator('#theme').click();
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(shots, 'render_gd0_dark.png') });
    await page.locator('#theme').click();
  }

  await page.locator('#refresh').click();
  check('nút Làm mới gọi Ruby (refresh) và hiện chờ', (await page.evaluate(() => window.__calls.map((c) => c.name))).includes('refresh') &&
        await page.locator('#loading').isVisible());
  await page.evaluate(() => VGD.onError({ message: 'NoMethodError: lỗi thử' }));
  check('lỗi từ Ruby: tắt chờ, hiện lỗi màu đỏ ở thanh trạng thái',
        await page.locator('#loading').isHidden() && (await page.locator('#status.error').textContent()).includes('lỗi thử'));

  // Dữ liệu hỏng: báo lỗi, giữ model cũ, không treo.
  await page.evaluate(() => { VGD.onModelBegin({ stats: { bytes: 8 }, camera: null, chunks: 1 }); VGD.onModelChunk('AAAAAAAAAAA='); VGD.onModelEnd({}); });
  await page.waitForFunction(() => document.getElementById('loading').hidden, null, { timeout: 10000 });
  check('GLB hỏng: báo "Không đọc được model" và giữ model đang xem',
        (await page.locator('#status').textContent()).startsWith('Không đọc được model') && (await page.evaluate(() => VGD.__debug().loaded)));

  // Nạp lại nhiều lần: giải phóng model cũ (số mesh không cộng dồn).
  await send(page, model, 2000000);
  await send(page, model, 2000000);
  check('nạp lại nhiều lần không cộng dồn mesh', (await page.evaluate(() => VGD.__debug().meshes)) === dbg.meshes);

  // Model lớn hơn (swiftshader, chỉ để biết không treo; tốc độ thật phải đo trên máy có card đồ họa).
  const big = sample('lon', 400, 300);
  const ms = await send(page, big, 2000000);
  const bigDbg = await page.evaluate(() => VGD.__debug());
  const drawn = await page.evaluate(() => { VGD.__render(); return VGD.__debug().calls; });
  check(`model ${big.meta.stats.instances} bản, ${(big.b64.length * 0.75 / 1048576).toFixed(1)} MB: nạp xong (${ms} ms), vẽ ${drawn} lần / khung`,
        bigDbg.loaded && drawn < 20);

  check('không có lỗi JavaScript', errors.length === 0);
  if (errors.length) console.log(errors);
  await browser.close();
  fs.rmSync(tmp, { recursive: true, force: true });
  console.log(`\n${pass} đạt, ${failed.length} lỗi`);
  process.exit(failed.length ? 1 : 0);
})().catch((error) => { console.error(error); process.exit(1); });
