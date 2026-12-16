// Kiểm tra giao diện hộp thoại VGD Render trong Chromium (không có SketchUp).
// Chạy từ plugins/VGD_Render: node dev/test_ui.cjs (đặt VGD_PLAYWRIGHT_MODULE nếu Playwright không cài local)
const path = require('path');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const dialog = 'file://' + path.resolve(__dirname, '../runtime/vgd_render/ui/dialog.html');
const sample = {
  nodes: [
    {
      key: 100, name: 'Tủ', count: 2, ids: [100, 103], order: null, mixed: false,
      children: [
        { key: 51, name: 'Đáy', count: 1, ids: [51], order: 1, mixed: false, children: [] },
        { key: 52, name: 'Cánh', count: 2, ids: [52, 54], order: null, mixed: true, children: [] }
      ]
    },
    { key: 200, name: 'Chân', count: 4, ids: [200, 201, 202, 203], order: 3, mixed: false, children: [] }
  ]
};

let pass = 0;
const failed = [];
function check(name, ok, detail) {
  ok ? pass++ : failed.push(name);
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${name}${!ok && detail ? '\n     ' + detail : ''}`);
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  // Giả lập đối tượng sketchup của SketchUp: ghi lại mọi lời gọi từ giao diện.
  await page.addInitScript(() => {
    window.__calls = [];
    window.sketchup = new Proxy({}, {
      get: (_t, name) => (...args) => window.__calls.push({ name, args })
    });
    // Ghi lại mọi context WebGL được tạo (cái đầu tiên là khung 3D chính) để kiểm tra việc giải phóng sau khi xuất.
    window.__realVideoEncoder = window.VideoEncoder; // bộ mã hóa từng khung thật; các test quay thời gian thực tắt nó đi, test video từng khung bật lại
    window.VideoEncoder = undefined;
    window.__gl = [];
    const originalGetContext = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function (type, ...rest) {
      const context = originalGetContext.call(this, type, ...rest);
      if (context && /webgl/.test(type) && !window.__gl.includes(context)) window.__gl.push(context);
      return context;
    };
  });
  // Thẻ kiểu animation nằm ở tab Animation của cột phải; các test thuộc tính segment ở tab Thiết lập (mặc định).
  const tplClick = async (name) => {
    await page.locator('#rtab-template').click();
    await page.locator('[data-template="' + name + '"]').click();
    await page.locator('#rtab-settings').click();
  };
  // Thao tác segment bằng phím tắt (dải timeline gọn như D5, không còn hàng nút). Bỏ focus ô nhập trước để phím tới timeline.
  const segKey = async (key) => { await page.evaluate(() => document.activeElement && document.activeElement.blur && document.activeElement.blur()); await page.keyboard.press(key); await page.waitForTimeout(30); };
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  // Cửa sổ mở ở chế độ Render theo mặc định (như D5); các test ở đây là của chế độ Sơ đồ lắp ráp: chọn một lần rồi mở lại
  // (đặt trong addInitScript thì mỗi lần tải lại đều đụng localStorage sớm, làm hỏng các test "nhớ sau khi mở lại").
  await page.goto(dialog);
  await page.evaluate(() => window.localStorage.setItem('vgd.render.mode', 'diagram'));
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await page.evaluate((data) => window.VGD.onTree(data), sample);

  const calls = await page.evaluate(() => window.__calls);
  check('khi mở, giao diện báo sẵn sàng (ready)', calls.some((c) => c.name === 'ready'));
  check('vẽ đúng 2 nhóm cấp đầu', (await page.locator('#tree > li').count()) === 2);
  check('nhóm con hiện đúng (Đáy, Cánh)', (await page.locator('#tree ul li .name').allTextContents()).join(',') === 'Đáy,Cánh');
  check('nhóm không đồng nhất hiện ô trống với gợi ý "nhiều số"',
    (await page.locator('input.order').nth(2).getAttribute('placeholder')) === 'nhiều số');
  check('thứ tự lắp lấy từ timeline: không còn nút Lưu thứ tự, ô số trong cây chỉ đọc',
    (await page.locator('#save').count()) === 0 && (await page.locator('input.order').evaluateAll((els) => els.every((el) => el.readOnly))));

  // Bấm tên: gửi select với khóa nhóm.
  await page.evaluate(() => { window.__calls = []; });
  await page.locator('#tree .name').first().click();
  const sel = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'select');
  check('bấm tên: gửi select đúng khóa nhóm', sel && JSON.parse(sel.args[0]).key === 100);

  // Ruby báo lỗi: hiện thông báo lỗi.
  await page.evaluate(() => window.VGD.onError({ message: 'Thứ tự 3 trùng.' }));
  check('onError: hiện thông báo lỗi', (await page.locator('#status').textContent()) === 'Thứ tự 3 trùng.');

  // ---- Khung 3D: vẽ mô hình, tách rời, phát lắp ráp theo thứ tự ----
  const scene = {
    truncated: false,
    parts: [
      { id: 51, name: 'Đáy', order: 1, positions: [0, 0, 0, 100, 0, 0, 0, 100, 0] },
      { id: 52, name: 'Cánh', order: 2, positions: [500, 0, 0, 600, 0, 0, 500, 100, 0] },
      { id: 200, name: 'Chân', order: null, positions: [0, 500, 0, 100, 500, 0, 0, 600, 0] }
    ]
  };
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  const dbg = () => page.evaluate(() => window.VGD.__debug());
  let state = await dbg();
  check('3D: vẽ đủ 3 mảnh', state.parts === 3);
  check('3D: canvas có kích thước', await page.locator('#view').evaluate((el) => el.clientWidth > 0 && el.clientHeight > 0));
  check('3D: nút Phát lắp ráp mở khi có cấu kiện có thứ tự', !(await page.locator('#play').isDisabled()));

  const centerOf = (positions) => positions.map((p) => Math.hypot(p[0], p[1], p[2]));
  await page.locator('#explode').fill('0');
  const assembled = await dbg();
  await page.locator('#explode').fill('100');
  const exploded = await dbg();
  const grew = exploded.positions.every((p, i) => Math.hypot(...p) > Math.hypot(...assembled.positions[i]) - 1e-6);
  check('3D: kéo tách rời làm các mảnh ra xa tâm', grew && exploded.slider === 100);
  check('3D: tách rời 0 đưa mảnh về vị trí lắp', assembled.slider === 0);

  await page.locator('#explode').fill('0');
  await page.locator('#play').click();
  state = await dbg();
  check('phát lắp ráp: đang chạy', state.playing === true);
  await page.waitForTimeout(2500);
  state = await dbg();
  check('phát lắp ráp: kết thúc và thanh trượt về 0', state.playing === false && state.slider === 0);
  const afterPlay = await dbg();
  check('phát lắp ráp: các mảnh đã về đúng vị trí lắp',
    afterPlay.positions.every((p, i) => Math.hypot(...p) - Math.hypot(...assembled.positions[i]) < 1e-3));

  // ---- Tách theo cụm: danh sách, hướng tách riêng, khoảng cách nhập tay / tự động, góc nhìn ----
  const optionTexts = (selector) => page.locator(selector + ' option').allTextContents();
  check('cụm: danh sách có "Tất cả" và đủ 3 cấu kiện',
    JSON.stringify(await optionTexts('#explode-part')) === JSON.stringify(['Tất cả', '1. Đáy', '2. Cánh', '3. Chân']));
  check('hướng tách: đủ 8 lựa chọn đúng thứ tự',
    JSON.stringify(await optionTexts('#explode-dir')) === JSON.stringify(['Tự động', 'Giữ nguyên', 'Trước', 'Sau', 'Trái', 'Phải', 'Lên', 'Xuống']));
  check('góc nhìn: đủ 5 lựa chọn',
    JSON.stringify(await optionTexts('#viewpoint')) === JSON.stringify(['Góc đang xem', 'Trước trái', 'Trước phải', 'Sau trái', 'Sau phải']));

  await page.selectOption('#explode-part', '1');
  await page.selectOption('#explode-dir', 'left');
  await page.locator('#explode').fill('100');
  let tilt = await dbg();
  const cánh = tilt.offsets[1];
  check('hướng Trái: cụm Cánh chỉ tách theo -X', cánh[0] < -1 && Math.abs(cánh[1]) < 1e-6 && Math.abs(cánh[2]) < 1e-6);

  await page.selectOption('#explode-part', '2');
  await page.selectOption('#explode-dir', 'still');
  tilt = await dbg();
  check('Giữ nguyên: cụm Chân không di chuyển', tilt.offsets[2].every((v) => Math.abs(v) < 1e-6));

  await page.selectOption('#explode-part', '0');
  await page.selectOption('#explode-dir', 'front');
  await page.locator('#explode-auto').uncheck();
  await page.locator('#explode-distance').fill('150');
  await page.locator('#explode-distance').dispatchEvent('change');
  tilt = await dbg();
  check('khoảng cách nhập tay 150 mm: cụm Đáy tách đúng 150 mm theo -Y',
    Math.abs(tilt.offsets[0][1] + 150) < 1e-6 && Math.abs(tilt.offsets[0][0]) < 1e-6);
  check('khoảng cách nhập tay: ô hiện 150', (await page.locator('#explode-distance').inputValue()) === '150');

  await page.locator('#explode-auto').check();
  tilt = await dbg();
  check('bật Tự động: khoảng cách không còn là 150 mm và ô bị khóa',
    Math.abs(Math.hypot(...tilt.offsets[0]) - 150) > 1 && (await page.locator('#explode-distance').isDisabled()));

  await page.selectOption('#explode-part', 'all');
  check('Tất cả với nhiều hướng khác nhau: hiện "Nhiều hướng"',
    (await page.locator('#explode-dir').inputValue()) === 'mixed');
  await page.selectOption('#explode-dir', 'up');
  tilt = await dbg();
  check('Tất cả đổi sang Lên: mọi cụm tách theo +Z',
    tilt.offsets.every((o) => o[2] > 0 && Math.abs(o[0]) < 1e-6 && Math.abs(o[1]) < 1e-6));

  await page.selectOption('#viewpoint', 'front_left');
  await page.waitForTimeout(120);
  tilt = await dbg();
  check('góc Trước trái: camera ở phía -X, -Y', tilt.camera[0] < -1 && tilt.camera[1] < -1);
  await page.selectOption('#viewpoint', 'back_right');
  await page.waitForTimeout(120);
  tilt = await dbg();
  check('góc Sau phải: camera ở phía +X, +Y', tilt.camera[0] > 1 && tilt.camera[1] > 1);

  // Trả về mặc định để các phần sau của kiểm thử không bị ảnh hưởng.
  await page.selectOption('#explode-part', 'all');
  await page.selectOption('#explode-dir', 'auto');
  await page.selectOption('#viewpoint', 'current');
  await page.locator('#explode').fill('0');

  // Không có mảnh nào có thứ tự: nút phát bị khóa
  await page.evaluate(() => window.VGD.onScene({ truncated: false, parts: [{ id: 1, name: 'A', order: null, positions: [0, 0, 0, 1, 0, 0, 0, 1, 0] }] }));
  check('không có thứ tự: nút Phát lắp ráp bị khóa', await page.locator('#play').isDisabled());
  await page.evaluate(() => window.VGD.onScene({ truncated: true, parts: [] }));
  check('mô hình rỗng: thông báo không có hình học',
    (await page.locator('#view-msg').textContent()).includes('chưa có hình học'));

  // Model lớn: hình học gửi nhiều đợt rồi mới dựng một lần
  await page.evaluate(() => {
    window.VGD.onSceneBegin({});
    window.VGD.onSceneChunk({ parts: [{ id: 1, name: 'A', order: null, positions: [0, 0, 0, 1, 0, 0, 0, 1, 0] }] });
  });
  check('model lớn: nhận đợt đầu thì chưa dựng (còn thông báo không có hình học)', (await page.locator('#view-msg').textContent()).includes('chưa có hình học'));
  await page.evaluate(() => {
    window.VGD.onSceneChunk({ parts: [{ id: 2, name: 'B', order: null, positions: [5, 0, 0, 6, 0, 0, 5, 1, 0] }] });
    window.VGD.onSceneEnd({ triangles: 2, truncated: false });
  });
  check('model lớn: gửi từng đợt rồi kết thúc thì dựng đủ 2 mảnh', (await page.evaluate(() => window.VGD.__debug().parts)) === 2);
  await page.evaluate(() => { window.VGD.onSceneBegin({}); window.VGD.onSceneChunk({ parts: [{ id: 1, name: 'A', order: null, positions: [0, 0, 0, 1, 0, 0, 0, 1, 0] }] }); window.VGD.onSceneEnd({ triangles: 1500000 }); });
  check('model rất lớn (1,5 triệu tam giác): dựng đủ, không còn báo chỉ hiện một phần', (await page.evaluate(() => window.VGD.__debug().parts)) === 1 && !(await page.locator('#view-msg').textContent()).includes('một phần'));
  await page.evaluate(() => window.VGD.onSceneChunk({ parts: [] })); // đợt lạc khi chưa Begin: bỏ qua, không lỗi
  await page.evaluate(() => window.VGD.onScene({ truncated: true, parts: [] }));

  // ---- Số nhãn: trên cây (badge) và trên mô hình 3D (tag), khớp nhau ----
  const numbered = {
    nodes: [
      { key: 100, name: 'Tủ', count: 1, ids: [100], order: null, mixed: false, number: null, children: [
        { key: 51, name: 'Đáy', count: 1, ids: [51], order: 1, mixed: false, number: 1, children: [] },
        { key: 52, name: 'Cánh', count: 1, ids: [52], order: 2, mixed: false, number: 2, children: [] }
      ] },
      { key: 200, name: 'Chân', count: 1, ids: [200], order: null, mixed: false, number: 3, children: [] }
    ]
  };
  await page.evaluate((data) => window.VGD.onTree(data), numbered);
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  check('số nhãn: cây có 3 badge (nhóm không có hình học không có số)', (await page.locator('.badge').count()) === 3);
  const tagTexts = await page.locator('#labels .tag').allTextContents();
  check('số nhãn: trên mô hình có 3 nhãn 1, 2, 3', tagTexts.join(',') === '1,2,3');
  const tagPos = async () => page.locator('#labels .tag').evaluateAll((els) => els.map((el) => el.style.left + ' ' + el.style.top));
  // Nhãn đổi vị trí ở vòng lặp khung hình, nên chờ vài khung trước khi đọc.
  await page.locator('#explode').fill('0');
  await page.waitForTimeout(300);
  const before = await tagPos();
  await page.locator('#explode').fill('100');
  await page.waitForTimeout(300);
  const after = await tagPos();
  check('số nhãn: nhãn di chuyển khi tách rời', before.join('|') !== after.join('|'));
  check('số nhãn: nhãn có toạ độ hợp lệ', after.every((p) => /^-?[\d.]+px -?[\d.]+px$/.test(p) || p === ' '));

  // ---- Đề xuất thứ tự, phạm vi trống, xuất ảnh các góc ----
  await page.evaluate((data) => window.VGD.onTree(data), sample);
  await page.evaluate(() => { window.__calls = []; });
  await page.locator('button', { hasText: 'Đề xuất thứ tự' }).click();
  check('đề xuất: gửi suggest_orders về Ruby', (await page.evaluate(() => window.__calls)).some((c) => c.name === 'suggest_orders'));

  await page.evaluate(() => window.VGD.onTree({ nodes: [], message: 'Hãy chọn đối tượng trong model rồi bấm Làm mới.' }));
  check('phạm vi trống: hiện hướng dẫn chọn đối tượng',
    (await page.locator('#empty').textContent()).includes('Hãy chọn đối tượng') && (await page.locator('#empty').isVisible()));
  await page.evaluate((data) => window.VGD.onTree(data), sample);

  // Xuất: 4 góc chuẩn, theo cụm, theo bước lắp. Cây có số nhãn để có nhãn trên ảnh.
  const exportTree = {
    nodes: [
      { key: 100, name: 'Tủ', count: 1, ids: [100], order: null, mixed: false, number: null, children: [
        { key: 51, name: 'Đáy', count: 1, ids: [51], order: 1, mixed: false, number: 1, children: [] },
        { key: 52, name: 'Cánh', count: 1, ids: [52], order: 2, mixed: false, number: 2, children: [] }
      ] },
      { key: 200, name: 'Chân', count: 1, ids: [200], order: null, mixed: false, number: 3, children: [] }
    ]
  };
  await page.evaluate((data) => window.VGD.onTree(data), exportTree);
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onExport({ base: 'thu' }));
  const shots = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_image').map((c) => JSON.parse(c.args[0]));
  const keys = shots.map((s) => s.key).join(',');
  check('xuất: đủ ảnh 4 góc chuẩn, ảnh góc đang xem (gocxem), theo cụm (cum-01, cum-02) và theo bước (buoc-01, buoc-02)',
    keys === 'truoc,phai,tren,iso,gocxem,cum-01,cum-02,buoc-01,buoc-02');
  check('xuất: mỗi ảnh là PNG có dữ liệu',
    shots.every((s) => s.data.startsWith('data:image/png;base64,') && s.data.length > 5000));
  const bySteps = shots.filter((s) => s.key.startsWith('buoc-'));
  check('xuất: ảnh các bước khác nhau (mỗi bước hiện thêm cấu kiện)', bySteps.length === 2 && bySteps[0].data !== bySteps[1].data);
  check('xuất: báo xong (export_done)', (await page.evaluate(() => window.__calls)).some((c) => c.name === 'export_done'));
  check('xuất: không lỗi khi vẽ', !(await page.locator('#status').textContent()).includes('thất bại'));
  // Mỗi lần xuất tạo một WebGL riêng; phải giải phóng hẳn (trình duyệt chỉ cho khoảng 16 context, vượt thì mất context cũ nhất = khung 3D chính).
  const glAfterImages = await page.evaluate(() => window.__gl.map((gl) => gl.isContextLost()));
  check('xuất ảnh: giải phóng WebGL của lần xuất, khung 3D chính vẫn sống',
    glAfterImages.length >= 2 && glAfterImages[0] === false && glAfterImages.slice(1).every((lost) => lost === true));

  // Kiểm tra: Chân chưa có thứ tự lắp -> cảnh báo
  await page.evaluate(() => window.VGD.checkDiagram());
  check('kiểm tra: cảnh báo nhóm chưa có thứ tự', (await page.locator('#status').textContent()).includes('chưa có thứ tự lắp'));

  // ---- Xuất video lắp ráp: quay thật trong trình duyệt, rồi kiểm tra dữ liệu ----
  await page.evaluate((data) => window.VGD.onTree(data), exportTree);
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ base: 'thu' }));
  let video = null;
  for (let i = 0; i < 80 && !video; i++) {
    await page.waitForTimeout(250);
    video = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
  }
  const videoPayload = video ? JSON.parse(video.args[0]) : null;
  check('video: quay xong và gửi về Ruby', !!videoPayload);
  check('video: dữ liệu là WebM có nội dung',
    !!videoPayload && /^data:video\/webm/.test(videoPayload.data) && videoPayload.data.length > 5000);
  check('video: đuôi file là webm', !!videoPayload && videoPayload.ext === 'webm');
  check('video: báo đã quay (có số cấu kiện có thứ tự)', (await page.locator('#status').textContent()).includes('2 cấu kiện'));
  const orderedIds = (await dbg()).ordered;
  check('video: thứ tự bay giống khung 3D (51 trước 52)', JSON.stringify(orderedIds) === JSON.stringify([51, 52]));
  const glAfterVideo = await page.evaluate(() => window.__gl.map((gl) => gl.isContextLost()));
  check('quay video: giải phóng WebGL, khung 3D chính vẫn sống',
    glAfterVideo[0] === false && glAfterVideo.slice(1).every((lost) => lost === true));

  // Không có bước lắp: không quay, báo rõ
  await page.evaluate(() => window.VGD.onScene({ truncated: false, parts: [{ id: 1, name: 'A', order: null, positions: [0, 0, 0, 1, 0, 0, 0, 1, 0] }] }));
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ base: 'thu' }));
  check('video: không có bước lắp thì báo và không quay',
    (await page.locator('#status').textContent()).includes('Chưa có chuyển động hay bước lắp') &&
    !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'));

  // ---- Định dạng khi lưu: JPG cho ảnh, WebM cho video, MP4 khi trình duyệt không hỗ trợ ----
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onExport({ format: 'jpg' }));
  const jpgShots = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_image').map((c) => JSON.parse(c.args[0]));
  check('định dạng: xuất JPG cho ảnh', jpgShots.length > 0 && jpgShots.every((s) => s.data.startsWith('data:image/jpeg;base64,')));

  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  let webm = null;
  for (let i = 0; i < 80 && !webm; i++) {
    await page.waitForTimeout(250);
    webm = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
  }
  check('định dạng: quay WebM khi chọn WebM', !!webm && JSON.parse(webm.args[0]).ext === 'webm');

  // ---- MP4: chỉ cho chọn khi trình duyệt quay được (dò bằng MediaRecorder.isTypeSupported) ----
  check('video: ô định dạng chỉ có WebM và MP4 (không còn PNG chuỗi khung hình)',
    (await page.locator('#video-format option').evaluateAll((os) => os.map((o) => o.value))).join(',') === 'webm,mp4');
  check('video: không còn phần ffmpeg và thanh ghép MP4 trong giao diện',
    (await page.locator('#ffmpeg-path, details.ffmpeg-box, #encode-row, #encode-progress').count()) === 0);
  // Giả lập trình duyệt quay được cả WebM lẫn MP4
  await page.evaluate(() => {
    window.__mime = null;
    window.MediaRecorder = class {
      constructor(stream, options) { window.__mime = options.mimeType; }
      start() {}
      stop() { this.ondataavailable({ data: new Blob(['x'], { type: window.__mime.split(';')[0] }) }); this.onstop(); }
      static isTypeSupported(type) { return type.indexOf('video/mp4') === 0 || type.indexOf('video/webm') === 0; }
    };
    window.VGD.__refreshVideoFormats();
  });
  check('video: máy hỗ trợ MP4 thì mục MP4 chọn được, tên không kèm ghi chú',
    await page.evaluate(() => { const o = document.querySelector('#video-format option[value=mp4]'); return !o.disabled && o.textContent === 'MP4'; }));
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  let mp4 = null;
  for (let i = 0; i < 80 && !mp4; i++) {
    await page.waitForTimeout(250);
    mp4 = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
  }
  const mp4Args = mp4 ? JSON.parse(mp4.args[0]) : {};
  check('video: chọn MP4 thì quay bằng kiểu video/mp4 và gửi ext mp4 về Ruby',
    !!mp4 && mp4Args.ext === 'mp4' && mp4Args.data.startsWith('data:video/mp4;base64,') && (await page.evaluate(() => window.__mime)).startsWith('video/mp4'));
  // Giả lập trình duyệt chỉ quay được WebM
  await page.evaluate(() => {
    window.MediaRecorder.isTypeSupported = (type) => type.indexOf('video/webm') === 0;
    document.getElementById('video-format').value = 'mp4';
    window.VGD.__refreshVideoFormats();
    window.__calls = [];
  });
  check('video: máy không hỗ trợ MP4 thì mục MP4 bị khóa, ghi chú rõ và tự chuyển về WebM',
    await page.evaluate(() => { const o = document.querySelector('#video-format option[value=mp4]'); return o.disabled && o.textContent.includes('không hỗ trợ') && document.getElementById('video-format').value === 'webm'; }));
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' })); // vẫn có thể bị gọi nếu người dùng gõ đuôi .mp4 trong hộp lưu
  check('video: MP4 không được hỗ trợ mà vẫn yêu cầu thì báo rõ và không lưu',
    (await page.locator('#status').textContent()).includes('không quay được video MP4') &&
    (await page.locator('#status').textContent()).includes('Hãy chọn WebM') &&
    !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'));
  await page.evaluate(() => { window.MediaRecorder.isTypeSupported = () => false; window.VGD.__refreshVideoFormats(); window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  check('video: WebM không được hỗ trợ thì báo rõ, không lưu',
    (await page.locator('#status').textContent()).includes('không quay được video WebM') &&
    !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'));

  // ---- MP4 bằng ffmpeg đi kèm: giao diện gửi từng khung PNG sang Ruby, Ruby ghép ----
  await page.evaluate(() => { window.VGD.onFfmpeg({ ok: true }); });
  check('MP4 ffmpeg: Ruby báo có ffmpeg thì mục MP4 chọn được dù trình duyệt không quay được MP4',
    await page.evaluate(() => { const o = document.querySelector('#video-format option[value=mp4]'); return !o.disabled && o.textContent === 'MP4'; }));
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  const begin = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'mp4_begin');
  const beginArgs = begin ? JSON.parse(begin.args[0]) : {};
  check('MP4 ffmpeg: bắt đầu thì gửi mp4_begin với kích thước, khung/giây, bitrate và tổng số khung; không quay bằng trình duyệt',
    !!begin && beginArgs.width > 0 && beginArgs.height > 0 && beginArgs.fps > 0 && beginArgs.bps > 0 && beginArgs.total > 0 &&
    !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'), JSON.stringify(beginArgs));
  check('MP4 ffmpeg: nút Hủy video hiện khi đang xuất', await page.locator('#video-cancel').isVisible());
  // Giả lập Ruby: nhận từng khung rồi báo đã ghi
  await page.evaluate(() => window.VGD.onMp4Ready({}));
  const framesSeen = [];
  let encodeCall = null;
  for (let guard = 0; guard < 4000 && !encodeCall; guard++) {
    const calls = await page.evaluate(() => window.__calls);
    const frames = calls.filter((c) => c.name === 'mp4_frame');
    if (frames.length > framesSeen.length) {
      const frame = JSON.parse(frames[framesSeen.length].args[0]);
      framesSeen.push(frame);
      await page.evaluate((index) => window.VGD.onMp4Ack({ index }), frame.index);
    } else {
      encodeCall = calls.find((c) => c.name === 'mp4_encode');
      if (!encodeCall) await page.waitForTimeout(10);
    }
  }
  const pngInfo = (data) => { const raw = Buffer.from(data.split(',')[1], 'base64'); return { sig: raw.slice(1, 4).toString(), w: raw.readUInt32BE(16), h: raw.readUInt32BE(20) }; };
  check('MP4 ffmpeg: gửi đúng và đủ số khung theo thứ tự rồi mới gửi mp4_encode',
    !!encodeCall && framesSeen.length === beginArgs.total && framesSeen.every((f, i) => f.index === i), JSON.stringify([framesSeen.length, beginArgs.total]));
  check('MP4 ffmpeg: mỗi khung là ảnh PNG đúng kích thước video', framesSeen.length > 0 && framesSeen.every((f) => f.data.startsWith('data:image/png;base64,')) &&
    (() => { const z = pngInfo(framesSeen[0].data); return z.sig === 'PNG' && z.w === beginArgs.width && z.h === beginArgs.height; })());
  check('MP4 ffmpeg: khung đầu và khung cuối khác nhau (có chuyển động)', framesSeen.length > 1 && framesSeen[0].data !== framesSeen[framesSeen.length - 1].data);
  await page.evaluate(() => window.VGD.onMp4Progress({ fraction: 0.5 }));
  check('MP4 ffmpeg: tiến độ ghép hiện trên thanh trạng thái', (await page.locator('#status').textContent()).includes('50 %'));
  await page.evaluate(() => window.VGD.onMp4Done({ path: 'C:/video/lap-rap.mp4' }));
  check('MP4 ffmpeg: xong thì báo đã lưu, ẩn nút Hủy, cho xuất lại',
    (await page.locator('#status').textContent()).includes('Đã lưu video MP4') && (await page.locator('#status').textContent()).includes('lap-rap.mp4') &&
    await page.locator('#video-cancel').isHidden() && (await page.evaluate(() => window.VGD.__debug().videoRun)).codec === 'mp4-ffmpeg');
  const glAfterMp4 = await page.evaluate(() => window.__gl.map((c) => c.isContextLost()));
  check('MP4 ffmpeg: xong thì giải phóng WebGL của lần dựng video, khung 3D chính vẫn sống', glAfterMp4[0] === false && glAfterMp4.slice(1).every((lost) => lost === true));

  // Hủy giữa chừng
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  await page.evaluate(() => window.VGD.onMp4Ready({}));
  await page.waitForTimeout(100);
  await page.locator('#video-cancel').click();
  check('MP4 ffmpeg: bấm Hủy gửi mp4_cancel', (await page.evaluate(() => window.__calls)).some((c) => c.name === 'mp4_cancel'));
  await page.evaluate(() => window.VGD.onMp4Failed({ cancelled: true, message: 'Đã hủy xuất MP4.' }));
  check('MP4 ffmpeg: hủy xong báo đã hủy (không phải lỗi), ẩn nút Hủy, khung đang chờ bị bỏ qua',
    (await page.locator('#status').textContent()).includes('Đã hủy') && !(await page.locator('#status').getAttribute('class') || '').includes('error') &&
    await page.locator('#video-cancel').isHidden());
  const callsBefore = (await page.evaluate(() => window.__calls)).length;
  await page.evaluate(() => window.VGD.onMp4Ack({ index: 0 }));
  await page.waitForTimeout(80);
  check('MP4 ffmpeg: ack muộn sau khi hủy không gửi thêm khung', (await page.evaluate(() => window.__calls)).length === callsBefore);

  // Lỗi từ Ruby (ffmpeg không chạy được): hiện nguyên văn lời báo, cho xuất lại
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  await page.evaluate(() => window.VGD.onMp4Failed({ message: 'ffmpeg thoát với mã 1\nHãy xuất WebM.' }));
  check('MP4 ffmpeg: Ruby báo lỗi thì hiện lời báo, ẩn nút Hủy, không kẹt ở trạng thái đang xuất',
    (await page.locator('#status').textContent()).includes('Hãy xuất WebM') && await page.locator('#video-cancel').isHidden());
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  check('MP4 ffmpeg: sau lỗi vẫn xuất lại được', await page.locator('#video-cancel').isVisible());
  await page.evaluate(() => window.VGD.onMp4Failed({ message: 'x' }));

  // Máy không có ffmpeg đi kèm (hoặc hệ khác): trở lại cách cũ
  await page.evaluate(() => { window.VGD.onFfmpeg({ ok: false }); });
  check('MP4 ffmpeg: Ruby báo không có ffmpeg thì mục MP4 bị khóa trở lại (khi trình duyệt cũng không quay được MP4)',
    await page.evaluate(() => { const o = document.querySelector('#video-format option[value=mp4]'); return o.disabled && o.textContent.includes('không hỗ trợ'); }));

  // ---- Bố cục nhóm Xuất ở cỡ nhỏ nhất (800 x 640): vừa khung nhìn, không tràn trang ----
  await page.setViewportSize({ width: 800, height: 640 });
  await page.evaluate(() => window.VGD.onToast({ message: '' })); // ô trạng thái trống: hiện gợi ý mặc định (trường hợp chật nhất)
  await page.waitForTimeout(150);
  const exportFit = await page.evaluate(() => {
    const r = document.querySelector('.export-group').getBoundingClientRect();
    const f = document.querySelector('footer').getBoundingClientRect();
    return { inView: r.bottom <= f.top + 1 && r.right <= innerWidth, overflow: document.documentElement.scrollHeight > innerHeight, footerH: f.height };
  });
  check('bố cục: nhóm Xuất vừa khung nhìn ở 800 x 640, chân cửa sổ một dòng, không tràn trang', exportFit.inView && !exportFit.overflow && exportFit.footerH < 50);

  // ---- Số phiên bản dưới logo: Ruby gửi onVersion khi sẵn sàng ----
  await page.evaluate(() => window.VGD.onVersion({ version: '0.10.2-beta.1' }));
  check('phiên bản: hiện số phiên bản dưới logo', (await page.locator('#ver').textContent()) === 'Phiên bản 0.10.2-beta.1');
  check('phiên bản: nhãn nằm dưới dòng logo VGD Render',
    await page.evaluate(() => {
      const brand = document.querySelector('.brand').getBoundingClientRect();
      const ver = document.getElementById('ver').getBoundingClientRect();
      return ver.top >= brand.bottom - 1;
    }));

  // ---- Số trên mô hình: công tắc Tắt/Bật và 3 kiểu (chấm số, nhãn "số. tên", nhãn có đường dẫn), dùng chung cho xuất ----
  await page.setViewportSize({ width: 980, height: 760 });
  await page.evaluate(() => localStorage.removeItem('vgd.render.numbers'));
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  const trig = (x, y, z) => [x, y, z, x + 100, y, z, x, y + 100, z];
  const numNames = ['Đáy', 'Hông', 'Nóc', 'Cánh có tay nắm dài'];
  const numScene = { truncated: false, parts: numNames.map((name, i) => ({ id: 61 + i, name: name, order: i + 1,
    positions: trig([0, 500, 0, 500][i], [0, 0, 500, 500][i], [0, 0, 0, 300][i]) })) };
  const numTree = { nodes: numNames.map((name, i) => ({ key: 61 + i, name: name, count: 1, ids: [61 + i], order: i + 1, mixed: false, number: i + 1, children: [] })) };
  const loadNumbers = async () => {
    await page.evaluate((data) => window.VGD.onTree(data), numTree);
    await page.evaluate((data) => window.VGD.onScene(data), numScene);
    await page.waitForTimeout(200);
  };
  await loadNumbers();
  const tagState = () => page.evaluate(() => {
    const tags = [...document.querySelectorAll('#labels .tag')];
    const shown = tags.filter((el) => el.style.display !== 'none');
    const stage = document.querySelector('.view-stage').getBoundingClientRect();
    const rects = shown.map((el) => el.getBoundingClientRect());
    let overlap = false;
    rects.forEach((a, i) => rects.slice(i + 1).forEach((b) => { if (a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom) overlap = true; }));
    const lines = [...document.querySelectorAll('#leaders line')].filter((el) => el.style.display !== 'none');
    const farFromBox = lines.filter((line, i) => {
      const r = shown[i] ? shown[i].getBoundingClientRect() : null;
      if (!r) return true;
      const x = Number(line.getAttribute('x2')) + stage.left, y = Number(line.getAttribute('y2')) + stage.top;
      const dx = Math.max(r.left - x, 0, x - r.right), dy = Math.max(r.top - y, 0, y - r.bottom);
      return Math.hypot(dx, dy) > 2;
    }).length;
    return { texts: shown.map((el) => el.textContent), total: tags.length, shown: shown.length, overlap: overlap, lines: lines.length, farFromBox: farFromBox,
      inside: rects.every((r) => r.left >= stage.left - 1 && r.right <= stage.right + 1 && r.top >= stage.top - 1 && r.bottom <= stage.bottom + 1),
      on: document.getElementById('numbers-switch').getAttribute('aria-checked'), style: document.getElementById('number-style').value,
      styleDisabled: document.getElementById('number-style').disabled };
  });
  let nums = await tagState();
  check('số: mặc định bật, kiểu chấm số, nhãn chỉ có số 1..4',
    nums.on === 'true' && nums.style === 'dot' && nums.texts.join(',') === '1,2,3,4' && nums.lines === 0);
  await page.locator('#numbers-switch').click();
  nums = await tagState();
  check('số: tắt công tắc thì không nhãn nào hiện, ô chọn kiểu bị khóa, nút gạt báo tắt',
    nums.on === 'false' && nums.shown === 0 && nums.styleDisabled && (await page.evaluate(() => window.VGD.__debug().shownLabels)) === 0);
  await page.locator('#numbers-switch').click();
  nums = await tagState();
  check('số: bật lại thì nhãn hiện lại và ô chọn kiểu mở khóa', nums.on === 'true' && nums.shown === 4 && !nums.styleDisabled);
  await page.selectOption('#number-style', 'name');
  nums = await tagState();
  check('số: kiểu nhãn "số. tên" hiện đúng chữ', nums.texts.join('|') === '1. Đáy|2. Hông|3. Nóc|4. Cánh có tay nắm dài');
  await page.selectOption('#number-style', 'leader');
  await page.waitForTimeout(150);
  nums = await tagState();
  check('số: kiểu nhãn có đường dẫn: mỗi nhãn một đường nối, chữ "số. tên"', nums.shown === 4 && nums.lines === 4 && nums.texts[0] === '1. Đáy');
  check('số: nhãn có đường dẫn không chồng nhau và nằm trong khung 3D', !nums.overlap && nums.inside);
  check('số: đầu đường dẫn chạm mép hộp nhãn (không lơ lửng)', nums.farFromBox === 0);
  await page.waitForTimeout(400);
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadNumbers();
  await page.waitForTimeout(400);
  nums = await tagState();
  check('số: nhớ lựa chọn sau khi mở lại (bật, nhãn có đường dẫn)', nums.on === 'true' && nums.style === 'leader' && nums.lines === 4);

  // Hàm bố trí nhãn (thuần): tránh chồng nhau, trong khung, ổn định
  const lay = await page.evaluate(() => {
    const crowd = []; for (let i = 0; i < 8; i++) crowd.push({ x: 200 + i * 3, y: 150 + (i % 2) * 2, number: i + 1, name: 'Cánh ' + i });
    const run = (style) => window.VGD.__layout(crowd, style, 640, 400, 1);
    const boxes = run('leader');
    let overlap = false;
    boxes.forEach((a, i) => boxes.slice(i + 1).forEach((b) => {
      if (Math.abs(a.lx - b.lx) < (a.w + b.w) / 2 && Math.abs(a.ly - b.ly) < (a.h + b.h) / 2) overlap = true;
    }));
    const dots = run('dot');
    return { overlap: overlap, inside: boxes.every((b) => b.lx - b.w / 2 >= 0 && b.lx + b.w / 2 <= 640 && b.ly - b.h / 2 >= 0 && b.ly + b.h / 2 <= 400),
      leaders: boxes.every((b) => b.leader), stable: JSON.stringify(boxes) === JSON.stringify(run('leader')),
      dotAtAnchor: dots.every((b, i) => b.lx === crowd[i].x && b.ly === crowd[i].y && b.w === 22 && b.h === 22 && !b.leader) };
  });
  check('bố trí: 8 nhãn chụm một chỗ vẫn không chồng nhau', !lay.overlap);
  check('bố trí: mọi nhãn nằm trong khung', lay.inside);
  check('bố trí: cùng đầu vào cho cùng kết quả (không giật)', lay.stable);
  check('bố trí: kiểu chấm đặt ngay tại điểm neo, không đường dẫn', lay.dotAtAnchor && lay.leaders);

  // Cỡ nhỏ nhất: thanh công tắc nằm trong khung 3D và nhãn có đường dẫn không bị nó che
  await page.setViewportSize({ width: 800, height: 640 });
  await page.waitForTimeout(250);
  const barState = await page.evaluate(() => {
    const stage = document.querySelector('.view-stage').getBoundingClientRect();
    const bar = document.querySelector('.number-bar').getBoundingClientRect();
    const tags = [...document.querySelectorAll('#labels .tag')].filter((el) => el.style.display !== 'none').map((el) => el.getBoundingClientRect());
    return { inside: bar.left >= stage.left && bar.right <= stage.right && bar.top >= stage.top && bar.bottom <= stage.bottom,
      covered: tags.filter((r) => r.left < bar.right && bar.left < r.right && r.top < bar.bottom && bar.top < r.bottom).length, shown: tags.length };
  });
  check('số: ở cỡ 800 × 640 thanh công tắc nằm trong khung 3D và không che nhãn', barState.inside && barState.covered === 0 && barState.shown === 4);
  await page.setViewportSize({ width: 980, height: 760 });

  // Nhãn có đường dẫn: hai cột trái / phải đứng yên, chỉ đường nối chạy theo cấu kiện
  const side = await page.evaluate(() => {
    const crowd = [];
    for (let i = 0; i < 9; i++) crowd.push({ x: 300 + (i % 3) * 60, y: 120 + i * 20, number: i + 1, name: 'Cấu kiện ' + i });
    const boxes = window.VGD.__layout(crowd, 'leader', 1000, 600, 1.3);
    const left = boxes.filter((b) => b.side === 'left'), right = boxes.filter((b) => b.side === 'right');
    const margin = 8 * 1.3;
    // Cùng điểm tham chiếu (rx, ry), điểm neo hiện tại (x, y) khác đi: nhãn phải đứng yên, đường nối đổi
    const moved = crowd.map((p) => ({ x: p.x + 120, y: p.y - 40, rx: p.x, ry: p.y, number: p.number, name: p.name }));
    const still = crowd.map((p) => ({ x: p.x, y: p.y, rx: p.x, ry: p.y, number: p.number, name: p.name }));
    const a = window.VGD.__layout(still, 'leader', 1000, 600, 1.3), b = window.VGD.__layout(moved, 'leader', 1000, 600, 1.3);
    const sorted = (list) => list.slice().sort((p, q) => p.ly - q.ly);
    const longName = window.VGD.__layout([{ x: 100, y: 100, number: 1, name: 'Một cái tên rất rất dài dài dài dài dài dài dài dài dài' }], 'leader', 300, 200, 1);
    return {
      balanced: Math.abs(left.length - right.length) <= 1 && left.length + right.length === 9,
      leftFlush: left.every((b) => Math.abs((b.lx - b.w / 2) - margin) < 0.01),
      rightFlush: right.every((b) => Math.abs((b.lx + b.w / 2) - (1000 - margin)) < 0.01),
      leftCol: new Set(left.map((b) => Math.round(b.lx - b.w / 2))).size === 1,
      noOverlap: [left, right].every((col) => sorted(col).every((b, i, l) => i === 0 || b.ly - l[i - 1].ly >= b.h - 0.01)),
      inside: boxes.every((b) => b.ly - b.h / 2 >= -0.01 && b.ly + b.h / 2 <= 600.01),
      textStill: JSON.stringify(a.map((x) => [x.lx, x.ly, x.text])) === JSON.stringify(b.map((x) => [x.lx, x.ly, x.text])),
      lineFollows: a.every((x, i) => x.ax !== b[i].ax && x.ey === x.ly && x.ex !== undefined),
      lineAtInnerEdge: boxes.every((x) => Math.abs(x.ex - (x.side === 'left' ? x.lx + x.w / 2 : x.lx - x.w / 2)) < 0.01),
      cappedWidth: longName[0].w <= 0.36 * 300 + 0.01 && longName[0].text.endsWith('…'),
      orderByHeight: [left, right].every((col) => sorted(col).every((x, i, l) => i === 0 || x.ay >= l[i - 1].ay - 0.01))
    };
  });
  check('bố trí hai bên: chia đều hai cột trái / phải (lệch tối đa 1 nhãn)', side.balanced);
  check('bố trí hai bên: cột trái sát mép trái, cột phải sát mép phải, thẳng hàng', side.leftFlush && side.rightFlush && side.leftCol);
  check('bố trí hai bên: nhãn cùng cột không chồng nhau và nằm trong khung', side.noOverlap && side.inside);
  check('bố trí hai bên: thứ tự trong cột theo độ cao điểm neo (đường nối không bắt chéo trong cột)', side.orderByHeight);
  check('bố trí hai bên: chữ đứng yên khi điểm neo di chuyển, đường nối đổi theo', side.textStill && side.lineFollows);
  check('bố trí hai bên: đường nối nối vào mép trong của nhãn', side.lineAtInnerEdge);
  check('bố trí hai bên: tên quá dài bị cắt (…) để nhãn không rộng quá 36% khung', side.cappedWidth);

  // Khung 3D: nhãn đứng yên khi kéo thanh Tách rời, đường nối chạy theo
  await page.selectOption('#number-style', 'leader');
  await page.locator('#explode').fill('0');
  await page.waitForTimeout(250);
  const snap = () => page.evaluate(() => ({
    tags: [...document.querySelectorAll('#labels .tag')].map((el) => el.style.left + ',' + el.style.top).join('|'),
    lines: [...document.querySelectorAll('#leaders line')].map((el) => el.getAttribute('x1') + ',' + el.getAttribute('y1')).join('|') }));
  const rest = await snap();
  await page.locator('#explode').fill('100');
  await page.waitForTimeout(250);
  const spread = await snap();
  check('khung 3D: kéo Tách rời thì nhãn đứng yên, còn đầu đường nối chạy theo cấu kiện', rest.tags === spread.tags && rest.lines !== spread.lines);
  await page.locator('#explode').fill('0');
  await page.selectOption('#number-style', 'dot');

  // Video: nhãn nhỏ hơn ảnh (khung 1280 × 720) và đứng yên trong lúc cấu kiện bay
  await page.evaluate(() => {
    window.__mime = null;
    window.MediaRecorder = class {
      constructor(stream, options) { window.__mime = options.mimeType; }
      start() {}
      stop() { this.ondataavailable({ data: new Blob(['x'], { type: 'video/webm' }) }); this.onstop(); }
      static isTypeSupported(type) { return type.indexOf('video/webm') === 0; }
    };
    window.VGD.__setNumbers({ on: true, style: 'leader' });
  });
  await page.evaluate((data) => window.VGD.onScene(data), numScene);
  await page.evaluate((data) => window.VGD.onTree(data), numTree);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  const frames = [];
  for (let i = 0; i < 90; i++) {
    await page.waitForTimeout(100);
    const d = await page.evaluate(() => window.VGD.__debug().lastDraw);
    if (d && d.context === 'video') frames.push(d);
    if ((await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video')) break;
  }
  const textKey = (d) => JSON.stringify(d.boxes.map((b) => [b.lx, b.ly]));
  const endsKey = (d) => JSON.stringify(d.boxes.map((b) => [b.ax, b.ay]));
  check('video: nhãn có đường dẫn, chữ đứng yên suốt video, đầu đường nối chạy theo cấu kiện',
    frames.length >= 10 && new Set(frames.map(textKey)).size === 1 && new Set(frames.map(endsKey)).size > 3);
  check('video: nhãn cao khoảng 28 px (nhỏ hơn ảnh xuất 44 px) và có đủ 4 đường nối',
    frames.length > 0 && frames.every((d) => d.height > 24 && d.height < 34 && d.leaders === 4));
  const imgLog = await (async () => {
    await page.evaluate(() => window.VGD.__setExport({ aspect: '4:3' })); // 4:3 = 1600 × 1200 như trước khi có tỉ lệ chung
    await page.evaluate(() => window.VGD.onExport({ format: 'png' }));
    const log = await page.evaluate(() => window.VGD.__debug().exportLog);
    await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9' }));
    return log;
  })();
  check('ảnh xuất (4:3): nhãn vẫn cao 44 px như cũ', imgLog.length > 0 && imgLog.every((e) => e.height === 44 || e.drawn === 0));
  await page.evaluate(() => window.VGD.__setNumbers({ on: true, style: 'dot' }));

  // Xuất ảnh dùng chung cài đặt: tắt thì ảnh không có nhãn; kiểu chấm không có đường dẫn; kiểu đường dẫn có đường nối
  const exportLog = async (style, on) => {
    await page.evaluate(([st, enabled]) => window.VGD.__setNumbers({ on: enabled, style: st }), [style, on]);
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onExport({ format: 'png' }));
    return page.evaluate(() => ({ log: window.VGD.__debug().exportLog, shots: window.__calls.filter((c) => c.name === 'save_image').map((c) => JSON.parse(c.args[0]).data) }));
  };
  const withLeader = await exportLog('leader', true);
  const overview = withLeader.log.filter((e) => ['truoc', 'phai', 'tren', 'iso'].includes(e.key));
  check('xuất: kiểu đường dẫn: 4 ảnh tổng quan đều vẽ đủ 4 nhãn kèm 4 đường nối', overview.length === 4 && overview.every((e) => e.drawn === 4 && e.leaders === 4));
  const withDot = await exportLog('dot', true);
  check('xuất: kiểu chấm: có nhãn nhưng không có đường nối', withDot.log.every((e) => e.drawn > 0 && e.leaders === 0));
  const withName = await exportLog('name', true);
  check('xuất: kiểu "số. tên": vẽ đủ nhãn, không đường nối', withName.log.filter((e) => e.key === 'iso').every((e) => e.drawn === 4 && e.leaders === 0));
  const withoutNumbers = await exportLog('leader', false);
  check('xuất: tắt số thì mọi ảnh không có nhãn nào', withoutNumbers.log.length > 0 && withoutNumbers.log.every((e) => e.drawn === 0 && e.leaders === 0));
  check('xuất: ảnh có số khác ảnh không số', withDot.shots[3] !== withoutNumbers.shots[3] && withDot.shots[3] !== withLeader.shots[3]);
  await page.evaluate(() => window.VGD.__setNumbers({ on: true, style: 'dot' }));

  // ---- Bảng thứ tự lắp: thẻ Cây / Thứ tự lắp, kéo thả, gộp "cùng bước", bấm lần lượt trên khung 3D ----
  await page.setViewportSize({ width: 1040, height: 780 }); // cỡ mở mặc định của hộp thoại: bảng có đủ chỗ cho kéo thả
  await page.evaluate(() => { localStorage.removeItem('vgd.render.panel'); localStorage.removeItem('vgd.render.numbers'); });
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  const cube = (x, y, z, w) => {
    const v = [[x, y, z], [x + w, y, z], [x + w, y + w, z], [x, y + w, z], [x, y, z + w], [x + w, y, z + w], [x + w, y + w, z + w], [x, y + w, z + w]];
    const f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]];
    return f.flatMap((t) => t.flatMap((i) => v[i]));
  };
  const ordNames = ['Đáy', 'Hông', 'Nóc', 'Cánh', 'Chân'];
  const ordOrders = [1, 2, 2, 3, null];
  const ordSpots = [[0, 0, 0], [1000, 0, 0], [0, 1000, 0], [1000, 1000, 0], [2000, 500, 0]]; // cách xa nhau để không che nhau khi bấm chọn
  const ordScene = { truncated: false, parts: ordNames.map((name, i) => ({ id: 61 + i, name: name, order: ordOrders[i], positions: cube(...ordSpots[i], 200) })) };
  const leaf = (i, extra) => Object.assign({ key: 61 + i, name: ordNames[i], count: 1, ids: [61 + i], order: ordOrders[i], mixed: false, number: i + 1, children: [] }, extra || {});
  const ordTree = { nodes: [
    { key: 100, name: 'Tủ', count: 1, ids: [100], order: null, mixed: false, number: null, children: [leaf(0), leaf(1, { count: 2 }), leaf(2), leaf(3)] },
    leaf(4)
  ] };
  const loadOrdering = async () => {
    await page.evaluate((data) => window.VGD.onTree(data), ordTree);
    await page.evaluate((data) => window.VGD.onScene(data), ordScene);
    await page.waitForTimeout(150);
  };
  await loadOrdering();
  const panel = () => page.evaluate(() => ({
    treeShown: !document.getElementById('tree-wrap').hidden, stepsShown: !document.getElementById('steps-wrap').hidden,
    treeOpen: document.getElementById('tab-tree').getAttribute('aria-selected'), stepsOpen: document.getElementById('tab-steps').getAttribute('aria-selected'),
    treeH: document.getElementById('tree-wrap').getBoundingClientRect().height, stepsH: document.getElementById('steps-wrap').getBoundingClientRect().height }));
  let pn = await panel();
  check('bảng cột trái: mặc định tab Object hiện, Thứ tự lắp ẩn (hai tab của một bảng)', pn.treeShown && !pn.stepsShown && pn.treeOpen === 'true' && pn.stepsOpen === 'false' && pn.treeH > 40);
  await page.locator('#tab-steps').click();
  pn = await panel();
  check('bảng cột trái: bấm tab Thứ tự lắp thì Object ẩn, Thứ tự lắp hiện đủ chỗ', !pn.treeShown && pn.stepsShown && pn.treeOpen === 'false' && pn.stepsOpen === 'true' && pn.stepsH > 100);
  await page.waitForTimeout(400); // localStorage ghi xuống nền chậm một chút; chờ rồi mới tải lại
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await page.waitForTimeout(400);
  pn = await panel();
  check('bảng cột trái: nhớ tab đang chọn sau khi mở lại', !pn.treeShown && pn.stepsShown);
  await page.locator('#tab-tree').click();
  check('bảng cột trái: bấm lại tab Object thì hiện Object', (await panel()).treeShown && !(await panel()).stepsShown);
  check('cột trái kiểu D5: ba bảng Scene, Tag, Object xếp dọc theo thứ tự đó và đều mở mặc định', await page.evaluate(() => {
    const ids = ['panel-scenes', 'panel-tags', 'panel-object'];
    const tops = ids.map((id) => document.getElementById(id).getBoundingClientRect().top);
    return tops[0] < tops[1] && tops[1] < tops[2] && document.getElementById('tab-scenes').getAttribute('aria-expanded') === 'true' && document.getElementById('tab-tags').getAttribute('aria-expanded') === 'true';
  }));
  await page.locator('#tab-scenes').click(); // gập Scene và Tag cho bảng thứ tự có đủ chỗ kéo thả (các test bên dưới)
  await page.locator('#tab-tags').click();
  const table = () => page.evaluate(() => ({
    steps: [...document.querySelectorAll('#steps .step-card:not(.unassigned)')].map((card) => ({
      title: card.querySelector('.step-title').textContent, names: [...card.querySelectorAll('.step-row .name')].map((el) => el.textContent) })),
    unassigned: [...document.querySelectorAll('#steps-wrap .step-card.unassigned .step-row .name')].map((el) => el.textContent),
    inputs: Object.fromEntries([...document.querySelectorAll('#tree input.order')].map((el) => [el.getAttribute('aria-label').replace('Thứ tự lắp của ', ''), el.value])),
    tlSaveDisabled: document.getElementById('tl-save').disabled, changed: document.querySelectorAll('#tree input.order.changed').length }));
  const stepsText = (t) => t.steps.map((st) => st.names.join('+')).join(' | ');
  let tb = await table();
  check('bảng: gom đúng theo bước (Đáy | Hông + Nóc | Cánh), Chân chưa có thứ tự', stepsText(tb) === 'Đáy | Hông+Nóc | Cánh' && tb.unassigned.join(',') === 'Chân');
  check('bảng: tiêu đề bước đánh số liên tục', tb.steps.map((st) => st.title).join(',') === 'Bước 1,Bước 2,Bước 3');
  check('bảng: nhóm không có hình học (Tủ) không có trong bảng', !(await page.locator('#steps .step-row .name', { hasText: 'Tủ' }).count()));
  check('cây: nhóm mẹ (Tủ) hiện số nhỏ nhất của nhóm con, mờ, chỉ để xem, không tính là thay đổi', tb.inputs['Tủ'] === '1' && tb.changed === 0 &&
    await page.locator('#tree input.order.derived[aria-label="Thứ tự lắp của Tủ"]').count() === 1, JSON.stringify(tb.inputs));
  check('bảng chỉ để xem: không kéo thả, không nút sửa, có ghi chú số lấy theo timeline',
    (await page.locator('#steps [draggable="true"], #steps .step-up, #steps .step-add, #steps .step-remove, .step-gap, #click-mode, #steps-undo').count()) === 0 &&
    (await page.locator('#steps-note').textContent()).includes('timeline'));

  // Số thứ tự lấy từ timeline (như D5): segment đi vào xếp theo lúc bắt đầu, rồi làn
  await page.locator('#tab-steps').click();
  const segsOrd = (list) => page.evaluate((l) => window.VGD.onSegments({ stored: true, missing: 0, segments: l }), list);
  await segsOrd([
    { id: 's1', name: 'A', start: 0, duration: 1, lane: 0, members: [65], template: 'drop' },
    { id: 's2', name: 'B', start: 1, duration: 1, lane: 0, members: [61, 62], template: 'fly_to' },
    { id: 's3', name: 'C', start: 1, duration: 1, lane: 1, members: [64], template: 'slide_left' },
    { id: 's4', name: 'D', start: 0, duration: 1, lane: 1, members: [63], template: 'fly_out' },
    { id: 's5', name: 'E', start: 3, duration: 1, lane: 0, members: [64], template: 'door_open' }]);
  tb = await table();
  check('timeline → số: Chân (bắt đầu 0) | Đáy + Hông (giây 1, làn 1) | Cánh (giây 1, làn 2); Nóc chỉ rời đi nên chưa có thứ tự, Mở cánh không tính',
    stepsText(tb) === 'Chân | Đáy+Hông | Cánh' && tb.unassigned.join(',') === 'Nóc' && tb.inputs['Chân'] === '1' && tb.inputs['Đáy'] === '2' && tb.inputs['Nóc'] === '' && tb.inputs['Cánh'] === '3');
  check('timeline → số: khác số đang lưu thì báo và mở nút Lưu chuyển động', !tb.tlSaveDisabled && (await page.locator('#status').textContent()).includes('khác số đang lưu ở 3 cấu kiện'));
  await page.evaluate(() => { window.__calls = []; });
  await page.locator('#tl-save').click();
  const segSavedOrd = JSON.parse((await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_segments').args[0]);
  check('Lưu chuyển động gửi kèm số mới, chỉ cấu kiện đổi số (Đáy 1 → 2, Nóc bỏ số, Chân → 1)',
    JSON.stringify(segSavedOrd.orders.map((c) => [c.key, c.order]).sort()) === JSON.stringify([[61, 2], [63, null], [65, 1]]) && segSavedOrd.segments.length === 5);
  check('sau khi lưu: nút Lưu chuyển động khóa, ô số không còn đánh dấu đổi', (await table()).tlSaveDisabled && (await table()).changed === 0);
  await page.locator('.tl-seg[data-id="s1"]').click();
  await page.locator('#tl-start').fill('5');
  await page.locator('#tl-start').press('Enter');
  tb = await table();
  check('dời segment Chân ra sau (giây 5) thì số đổi ngay: Đáy + Hông | Cánh | Chân, chờ Lưu chuyển động', stepsText(tb) === 'Đáy+Hông | Cánh | Chân' && tb.inputs['Chân'] === '3' && !tb.tlSaveDisabled);
  await segKey('Control+z');
  tb = await table();
  check('Hoàn tác trên timeline trả số cũ, không còn gì chưa lưu', stepsText(tb) === 'Chân | Đáy+Hông | Cánh' && tb.changed === 0);
  await segKey('Control+Shift+z');
  tb = await table();
  check('Ctrl + Shift + Z: làm lại lần dời segment Chân', stepsText(tb) === 'Đáy+Hông | Cánh | Chân' && (await page.evaluate(() => window.VGD.__timeline().undo)) > 0);
  await segKey('Control+Shift+z');
  check('Ctrl + Shift + Z: hết lịch sử làm lại thì không đổi', stepsText(await table()) === 'Đáy+Hông | Cánh | Chân');
  await segKey('Control+z');
  await page.locator('.tl-seg[data-id="s1"]').click();
  await page.locator('#tl-start').fill('6');
  await page.locator('#tl-start').press('Enter');
  await page.keyboard.press('Control+z'); // con trỏ vẫn trong ô Bắt đầu, đã Enter
  check('Ctrl + Z ngay sau khi Enter trong ô số (con trỏ còn trong ô): hoàn tác của timeline', stepsText(await table()) === 'Chân | Đáy+Hông | Cánh');
  await page.locator('#tl-start').fill('7');
  await page.keyboard.press('Control+z'); // đang gõ dở: hoàn tác chữ trong ô
  check('Ctrl + Z khi đang gõ dở trong ô: không đụng timeline', stepsText(await table()) === 'Chân | Đáy+Hông | Cánh' && (await page.evaluate(() => window.VGD.__timeline().segments.find((x) => x.id === 's1').start)) !== 7);
  await page.locator('#tl-start').press('Escape');
  await segKey('Control+a');
  const allSel = await page.evaluate(() => ({ sel: window.VGD.__timeline().selection.length, n: window.VGD.__timeline().segments.length }));
  check('Ctrl + A: chọn mọi segment của clip', allSel.n > 1 && allSel.sel === allSel.n, JSON.stringify(allSel));
  await page.locator('.tl-seg[data-id="s1"]').click();
  await page.evaluate(() => window.VGD.onScenes({ scenes: [], shots: [], missing: 0, clips: [{ id: 'c1', name: 'Một' }, { id: 'c2', name: 'Hai' }] }));
  await page.locator('#tl-clip').selectOption('c2');
  check('chỉ clip đầu quyết định số: mở clip khác (trống) số vẫn giữ', stepsText(await table()) === 'Chân | Đáy+Hông | Cánh');
  await page.evaluate(() => { window.__calls = []; });
  await page.locator('button', { hasText: 'Đề xuất thứ tự' }).click();
  check('đề xuất: gửi suggest_orders về Ruby', (await page.evaluate(() => window.__calls)).some((c) => c.name === 'suggest_orders'));
  await page.evaluate(() => window.VGD.onSuggested({ changes: [{ key: 61, order: 1 }, { key: 62, order: 2 }, { key: 63, order: 2 }, { key: 64, order: 3 }, { key: 65, order: 3 }] }));
  tb = await table();
  const sugTl = await page.evaluate(() => ({ clip: window.VGD.__scenes().clip, segs: window.VGD.__timeline().segments.map((x) => x.members.join('+')) }));
  check('đề xuất: thay timeline của clip đầu bằng 3 segment (mỗi bước một segment) và số theo đó', sugTl.clip === 'c1' && sugTl.segs.join(' | ') === '61 | 62+63 | 64+65' && stepsText(tb) === 'Đáy | Hông+Nóc | Cánh+Chân');
  await segKey('Control+z');
  check('đề xuất: Hoàn tác lấy lại timeline cũ', stepsText(await table()) === 'Chân | Đáy+Hông | Cánh');
  await page.evaluate(() => window.VGD.onScenes({ scenes: [], shots: [], missing: 0 }));
  await loadOrdering();
  await page.evaluate(() => window.VGD.onSegments({ stored: false, missing: 0, segments: [] })); // model chưa có timeline: tạo từ thứ tự cũ
  check('model cũ chưa có timeline: tạo timeline từ thứ tự đang lưu, số không đổi', stepsText(await table()) === 'Đáy | Hông+Nóc | Cánh' && (await table()).changed === 0);
  await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [] })); // không timeline: Phát lắp ráp theo số đang lưu (cách cũ)
  await loadOrdering();

  // Phát lắp ráp: cấu kiện cùng bước bay cùng lúc
  await page.locator('#play').click();
  const ranksNow = await page.evaluate(() => window.VGD.__debug());
  check('phát lắp ráp: cấu kiện cùng số cùng một hạng (0, 1, 1, 2), 3 bước', JSON.stringify(ranksNow.ranks) === '[0,1,1,2,null]' && ranksNow.steps === 3);
  await page.evaluate(() => window.VGD.reset());

  // (tab Thứ tự lắp vẫn đang chọn cho phần kiểm bố cục bên dưới)

  // Bố cục ở cỡ nhỏ nhất: thẻ và bảng vừa khung, bảng cuộn bên trong
  await page.setViewportSize({ width: 800, height: 640 });
  await page.waitForTimeout(200);
  const ordFit = await page.evaluate(() => {
    const footer = document.querySelector('footer').getBoundingClientRect();
    const wrap = document.getElementById('steps-wrap').getBoundingClientRect();
    return { overflow: document.documentElement.scrollHeight > innerHeight, wrapH: wrap.height, wrapInside: wrap.bottom <= footer.top + 1 };
  });
  check('bố cục: ở 800 × 640 bảng thứ tự vừa khung, không tràn trang', !ordFit.overflow && ordFit.wrapInside && ordFit.wrapH >= 150);
  await page.setViewportSize({ width: 980, height: 760 });

  // ---- Tùy chọn xuất: bảng màu, kiểu vẽ, màu riêng, nền trong suốt, chất lượng video ----
  await page.setViewportSize({ width: 980, height: 760 });
  await page.evaluate(() => { localStorage.removeItem('vgd.render.export'); localStorage.removeItem('vgd.render.panel'); });
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  const app = () => page.evaluate(() => window.VGD.__debug().appearance);
  let ap = await app();
  check('tùy chọn: mặc định là bảng màu Mặc định, kiểu Đặc, chất lượng Nhanh, nền trong suốt tắt',
    ap.palette === 'default' && ap.style === 'solid' && ap.quality === 'fast' && ap.transparent === false && ap.video.width === 1280 && ap.video.height === 720 && ap.video.fps === 30 && ap.video.bps === 4000000);
  check('tùy chọn: mục gập "Tùy chọn xuất" mặc định đóng', await page.evaluate(() => !document.getElementById('options-box').open));
  await page.locator('#options-box summary').click();
  check('tùy chọn: mở mục gập thì thấy ô Bảng màu, Kiểu vẽ, Chất lượng', await page.locator('#palette').isVisible() && await page.locator('#draw-style').isVisible() && await page.locator('#quality').isVisible());
  check('tùy chọn: ô Bảng màu có 5 bảng', (await page.locator('#palette option').evaluateAll((os) => os.map((o) => o.value))).join(',') === 'default,dark,blueprint,wood,blue');
  check('tùy chọn: ô Kiểu vẽ có Đặc, Phẳng, Khung cạnh', (await page.locator('#draw-style option').evaluateAll((os) => os.map((o) => o.value))).join(',') === 'solid,flat,wire');

  // Bảng màu: đổi màu mảnh, màu cạnh, nền khung 3D, màu nhãn
  const defaultFace = ap.partFace;
  await page.selectOption('#palette', 'dark');
  ap = await app();
  check('bảng màu Tối: màu mảnh, màu cạnh và nền theo bảng', ap.palette === 'dark' && ap.colors.face === 0xb9bec4 && ap.colors.edge === 0x0b0c0d && ap.partFace === 0xb9bec4 && ap.partEdge === 0x0b0c0d && ap.colors.bg === '#1f2226');
  check('bảng màu Tối: nền khung 3D và màu nhãn đổi theo', ap.stageBg.includes('31, 34, 38') && ap.tagBg === '#2b3036' && ap.tagBorder === '#e0b07a');
  await page.selectOption('#palette', 'default');
  ap = await app();
  check('bảng màu Mặc định: trả về màu cũ, nền và nhãn theo theme giao diện', ap.partFace === defaultFace && ap.stageBg === '' && ap.tagBg === '' && ap.colors.bg === '#ffffff');
  await page.selectOption('#palette', 'blueprint');
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await page.locator('#options-box summary').click(); // mục gập đóng lại sau khi mở lại hộp thoại
  ap = await app();
  check('bảng màu: nhớ lựa chọn sau khi mở lại', ap.palette === 'blueprint' && ap.colors.bg === '#0f3a66' && ap.partFace === ap.colors.face);
  await page.selectOption('#palette', 'default');

  // Kiểu vẽ
  await page.selectOption('#draw-style', 'flat');
  ap = await app();
  check('kiểu vẽ Phẳng: vật liệu không đổ bóng (MeshBasicMaterial), mặt vẫn hiện', ap.materials.every((m) => m === 'MeshBasicMaterial') && ap.visible.every((v) => v));
  await page.selectOption('#draw-style', 'wire');
  ap = await app();
  check('kiểu vẽ Khung cạnh: mặt ẩn, chỉ còn cạnh', ap.visible.every((v) => v === false) && ap.edgesVisible.every((v) => v));
  await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [{ id: 's1', name: 'A', start: 0, duration: 1, lane: 0, members: [], template: 'drop' }] }));
  await page.locator('.tl-seg[data-id="s1"]').click();
  await page.locator('#tl-pick3d').click();
  const spotWire = await page.evaluate(() => window.VGD.__debug().screen[1]);
  const boxWire = await page.locator('#view').boundingBox();
  await page.mouse.click(boxWire.x + spotWire.x, boxWire.y + spotWire.y);
  await page.waitForTimeout(80);
  check('kiểu vẽ Khung cạnh: vẫn bấm chọn được cấu kiện trên khung 3D', (await page.evaluate(() => window.VGD.__timeline().segments[0].members)).join() === '62');
  await page.locator('#tl-pick3d').click();
  await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [] }));
  await loadOrdering();
  await page.selectOption('#draw-style', 'solid');
  ap = await app();
  check('kiểu vẽ Đặc: trở lại vật liệu đổ bóng', ap.materials.every((m) => m === 'MeshLambertMaterial') && ap.visible.every((v) => v));

  // Màu nhấn và màu nhãn riêng
  await page.locator('#color-hot').evaluate((el) => { el.value = '#00ff00'; el.dispatchEvent(new Event('input', { bubbles: true })); });
  await page.locator('#color-label').evaluate((el) => { el.value = '#ff0000'; el.dispatchEvent(new Event('input', { bubbles: true })); });
  ap = await app();
  check('màu riêng: màu ván đang lắp và màu nhãn theo ô chọn màu', ap.colors.hot === 0x00ff00 && ap.colors.border === '#ff0000' && ap.tagBorder === '#ff0000');
  await page.locator('#tab-tree').click(); // tab Object (cây) cho phần trỏ chuột vào tên nhóm
  await page.locator('#tree .name').nth(1).hover();
  ap = await app();
  check('màu riêng: trỏ vào dòng cây thì mảnh tô đúng màu đã chọn', ap.partColorsNow.includes(0x00ff00));
  await page.mouse.move(5, 5);
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  ap = await app();
  check('màu riêng: nhớ sau khi mở lại', ap.colors.hot === 0x00ff00 && ap.colors.border === '#ff0000');
  await page.locator('#options-box summary').click();
  await page.locator('#colors-reset').click();
  ap = await app();
  check('màu riêng: nút Về màu mặc định trả lại màu của bảng màu', ap.colors.hot === 0xe8a25e && ap.colors.border === '#B48963' && ap.tagBorder === '');

  // Nền ảnh xuất: theo bảng màu, hoặc trong suốt (chỉ PNG)
  const cornerAlpha = (dataUrl) => page.evaluate(async (url) => {
    const img = new Image(); img.src = url; await img.decode();
    const c = document.createElement('canvas'); c.width = img.width; c.height = img.height;
    const ctx = c.getContext('2d'); ctx.drawImage(img, 0, 0);
    const px = ctx.getImageData(3, 3, 1, 1).data; return [px[0], px[1], px[2], px[3]];
  }, dataUrl);
  const exportImagesWith = async (format) => {
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate((f) => window.VGD.onExport({ format: f }), format);
    return (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_image').map((c) => JSON.parse(c.args[0]).data);
  };
  await page.selectOption('#palette', 'dark');
  let imgs = await exportImagesWith('png');
  let px = await cornerAlpha(imgs[0]);
  check('xuất ảnh: nền theo bảng màu (Tối: #1f2226, đục)', px[3] === 255 && px[0] === 0x1f && px[1] === 0x22 && px[2] === 0x26);
  await page.locator('#transparent').check();
  imgs = await exportImagesWith('png');
  px = await cornerAlpha(imgs[0]);
  check('xuất ảnh PNG: bật nền trong suốt thì góc ảnh trong suốt hoàn toàn', px[3] === 0);
  imgs = await exportImagesWith('jpg');
  px = await cornerAlpha(imgs[0]);
  check('xuất ảnh JPG: nền trong suốt không áp dụng, vẫn có nền theo bảng màu', px[3] === 255 && Math.abs(px[0] - 0x1f) < 6);
  const logT = await page.evaluate(() => window.VGD.__debug().exportLog);
  check('xuất ảnh: nhật ký ghi nền và màu nhãn đã dùng', logT.length > 0 && logT.every((e) => e.bg === '#1f2226' && e.transparent === false));
  await page.locator('#transparent').uncheck();
  await page.selectOption('#palette', 'default');

  // Chất lượng video: mức dựng sẵn và tùy chọn (tỉ lệ, kích thước, khung hình, bitrate)
  const summary = () => page.locator('#video-summary').textContent();
  check('chất lượng: mặc định Nhanh hiện 1280 × 720, 30 khung/giây, 4 Mbps', (await summary()) === '1280 × 720, 30 khung/giây, 4 Mbps');
  check('chất lượng: ô tùy chọn (tỉ lệ, rộng, cao...) ẩn khi dùng mức dựng sẵn', !(await page.locator('#custom-video').isVisible()));
  const presets = { standard: [1920, 1080, 30, 8], high: [1920, 1080, 60, 14], ultra: [2560, 1440, 60, 24] };
  for (const [name, [w, h, fps, mbps]] of Object.entries(presets)) {
    await page.selectOption('#quality', name);
    const v = (await app()).video;
    check('chất lượng ' + name + ': ' + w + ' × ' + h + ', ' + fps + ' khung/giây, ' + mbps + ' Mbps', v.width === w && v.height === h && v.fps === fps && v.bps === mbps * 1000000);
  }
  await page.selectOption('#quality', 'custom');
  check('chất lượng Tùy chọn: hiện các ô tỉ lệ, rộng, cao, khung hình, bitrate', await page.locator('#custom-video').isVisible());
  check('chất lượng Tùy chọn: lần đầu dùng cài đặt mặc định 1920 × 1080, 30 khung/giây, 8 Mbps', (await app()).video.width === 1920 && (await app()).video.height === 1080 && (await app()).video.fps === 30 && (await app()).video.bps === 8000000);
  await page.selectOption('#vaspect', '4:3');
  check('tùy chọn: đổi tỉ lệ sang 4:3 giữ rộng 1920 và tính lại cao = 1440', (await app()).video.width === 1920 && (await app()).video.height === 1440);
  await page.locator('#vwidth').fill('1600'); await page.locator('#vwidth').dispatchEvent('change');
  let cv = (await app()).video;
  check('tùy chọn: tỉ lệ 4:3, nhập rộng 1600 thì cao tự thành 1200', cv.width === 1600 && cv.height === 1200);
  await page.locator('#vheight').fill('600'); await page.locator('#vheight').dispatchEvent('change');
  cv = (await app()).video;
  check('tùy chọn: tỉ lệ 4:3, nhập cao 600 thì rộng tự thành 800', cv.width === 800 && cv.height === 600);
  await page.selectOption('#vaspect', 'free');
  await page.locator('#vwidth').fill('1000'); await page.locator('#vwidth').dispatchEvent('change');
  cv = (await app()).video;
  check('tùy chọn: tỉ lệ Tự do thì rộng và cao độc lập', cv.width === 1000 && cv.height === 600);
  await page.locator('#vwidth').fill('100'); await page.locator('#vwidth').dispatchEvent('change');
  check('tùy chọn: nhập quá nhỏ thì nâng lên tối thiểu 320', (await app()).video.width === 320);
  await page.locator('#vwidth').fill('9999'); await page.locator('#vwidth').dispatchEvent('change');
  check('tùy chọn: nhập quá lớn thì hạ xuống tối đa 4096', (await app()).video.width === 4096);
  await page.locator('#vwidth').fill('1001'); await page.locator('#vwidth').dispatchEvent('change');
  check('tùy chọn: số lẻ được làm tròn thành số chẵn (codec yêu cầu)', (await app()).video.width % 2 === 0);
  await page.locator('#vwidth').fill('abc'); await page.locator('#vwidth').dispatchEvent('change');
  check('tùy chọn: nhập chữ thì giữ giá trị cũ, không hỏng', Number.isInteger((await app()).video.width) && (await page.locator('#vwidth').inputValue()) === String((await app()).video.width));
  await page.selectOption('#vaspect', '9:16');
  await page.locator('#vwidth').fill('720'); await page.locator('#vwidth').dispatchEvent('change');
  await page.selectOption('#vfps', '60');
  await page.selectOption('#vmbps', '16');
  cv = (await app()).video;
  check('tùy chọn: dọc 9:16 720 × 1280, 60 khung/giây, 16 Mbps', cv.width === 720 && cv.height === 1280 && cv.fps === 60 && cv.bps === 16000000);
  check('chất lượng: dòng tóm tắt theo cài đặt hiện tại', (await summary()) === '720 × 1280, 60 khung/giây, 16 Mbps');
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  cv = (await app()).video;
  check('chất lượng: nhớ cài đặt tùy chọn sau khi mở lại', (await app()).quality === 'custom' && cv.width === 720 && cv.height === 1280 && cv.fps === 60);

  // Video thật dùng cài đặt: kích thước khung, số khung/giây, bitrate và cỡ nhãn / chú thích theo khung
  const oneStep = { truncated: false, parts: [{ id: 61, name: 'Đáy', order: 1, positions: cube(0, 0, 0, 200) }, { id: 62, name: 'Hông', order: null, positions: cube(500, 0, 0, 200) }] };
  const oneTree = { nodes: [leaf(0), leaf(1)] };
  await page.evaluate(() => {
    window.__rec = {};
    HTMLCanvasElement.prototype.captureStream = function (fps) { window.__rec.fps = fps; return {}; };
    window.MediaRecorder = class {
      constructor(stream, options) { window.__rec.bps = options.videoBitsPerSecond; window.__rec.mime = options.mimeType; }
      start() {}
      stop() { this.ondataavailable({ data: new Blob(['x'], { type: 'video/webm' }) }); this.onstop(); }
      static isTypeSupported(type) { return type.indexOf('video/webm') === 0; }
    };
    window.VGD.__refreshVideoFormats();
    window.VGD.__setNumbers({ on: true, style: 'leader' });
  });
  const recordWith = async (quality) => {
    await page.evaluate((q) => window.VGD.__setExport({ quality: q }), quality);
    await page.evaluate((d) => window.VGD.onTree(d), oneTree);
    await page.evaluate((d) => window.VGD.onScene(d), oneStep);
    await page.evaluate(() => { window.__calls = []; window.__rec = {}; });
    await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
    let frame = null;
    for (let i = 0; i < 120; i++) {
      await page.waitForTimeout(100);
      const d = await page.evaluate(() => window.VGD.__debug().lastDraw);
      if (d && d.context === 'video' && d.canvasWidth) frame = d;
      if ((await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video')) break;
    }
    return { frame, rec: await page.evaluate(() => window.__rec) };
  };
  await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9' })); // các test tỉ lệ ở trên có thể để lại 9:16
  let rec = await recordWith('standard');
  check('video thật mức Chuẩn: khung 1920 × 1080, quay 30 khung/giây, 8 Mbps',
    !!rec.frame && rec.frame.canvasWidth === 1920 && rec.frame.canvasHeight === 1080 && rec.rec.fps === 30 && rec.rec.bps === 8000000);
  check('video thật: nhãn lớn theo khung (1080p cao hơn 720p) và không có dòng chú thích dưới khung',
    !!rec.frame && rec.frame.height > 40 && rec.frame.height < 46 && rec.frame.captionY === undefined);
  await page.evaluate(() => window.VGD.__setExport({ aspect: '9:16', custom: { width: 720 } }));
  rec = await recordWith('custom');
  check('video thật tùy chọn dọc: khung 720 × 1280, 60 khung/giây, 16 Mbps',
    !!rec.frame && rec.frame.canvasWidth === 720 && rec.frame.canvasHeight === 1280 && rec.rec.fps === 60 && rec.rec.bps === 16000000);
  check('video thật: khung dọc thì cỡ nhãn theo cạnh ngắn (720 → 28 px)', !!rec.frame && rec.frame.height > 27 && rec.frame.height < 30 && rec.frame.captionY === undefined);
  await page.evaluate(() => window.VGD.__setExport({ quality: 'fast', palette: 'default', style: 'solid' }));
  await page.evaluate(() => window.VGD.__setNumbers({ on: true, style: 'dot' }));
  await loadOrdering();

  // ---- Đường guide nét đứt: từ vị trí đang tách về chỗ gắn ----
  await page.setViewportSize({ width: 1040, height: 780 }); // cỡ mặc định: khung 3D đủ rộng để các cấu kiện không bay ra khỏi khung
  await page.evaluate(() => { localStorage.removeItem('vgd.render.export'); });
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await page.locator('#options-box summary').click();
  const guideState = () => page.evaluate(() => ({
    lines: [...document.querySelectorAll('#guides line')].filter((l) => l.style.display !== 'none').map((l) => ['x1', 'y1', 'x2', 'y2'].map((k) => Number(l.getAttribute(k)))),
    color: document.querySelector('.view-stage').style.getPropertyValue('--guide-color').trim(),
    width: document.querySelector('.view-stage').style.getPropertyValue('--guide-width').trim(),
    dash: document.querySelector('.view-stage').style.getPropertyValue('--guide-dash').trim(),
    mode: document.getElementById('guide-mode').value, weight: document.getElementById('guide-weight').value, dashKind: document.getElementById('guide-dash').value,
    detailDisabled: document.getElementById('guide-weight').disabled && document.getElementById('guide-dash').disabled }));
  let gd = await guideState();
  check('guide: mặc định kiểu "Từ các góc", độ đậm Vừa, nét Vừa', gd.mode === 'corners' && gd.weight === 'normal' && gd.dashKind === 'normal' && !gd.detailDisabled);
  check('guide: ô kiểu có Không có / Một đường ở tâm / Từ các góc', (await page.locator('#guide-mode option').evaluateAll((os) => os.map((o) => o.value))).join(',') === 'off,center,corners');
  await page.locator('#explode').fill('0');
  await page.waitForTimeout(250);
  gd = await guideState();
  check('guide: chưa tách rời thì không có đường guide nào', gd.lines.length === 0);
  const assembledAt = await page.evaluate(() => window.VGD.__debug().screen);
  await page.locator('#explode').fill('100');
  await page.waitForTimeout(250);
  gd = await guideState();
  check('guide: tách rời thì mỗi cấu kiện có 1 đến 4 đường (5 cấu kiện: từ 10 đến 20 đường)', gd.lines.length >= 10 && gd.lines.length <= 20);
  const cornersNow = (await guideState()).lines;
  const explodedFirst = await page.evaluate(() => window.VGD.__debug().screen);
  // Dung sai 40 px: góc của cấu kiện nhỏ (Chân) cách tâm hơn 25 px; các cấu kiện khác cách nhau trên 100 px nên vẫn phân biệt được
  const sameParts = cornersNow.every((l) => explodedFirst.some((e, i) => Math.hypot(l[0] - e.x, l[1] - e.y) < 40 && Math.hypot(l[2] - assembledAt[i].x, l[3] - assembledAt[i].y) < 40));
  const perPart = explodedFirst.map((e, i) => cornersNow.filter((l) => Math.hypot(l[0] - e.x, l[1] - e.y) < 40 && Math.hypot(l[2] - assembledAt[i].x, l[3] - assembledAt[i].y) < 40).length);
  check('guide: kiểu Từ các góc thì mỗi đường nối ĐÚNG MỘT cấu kiện: đầu gần chỗ đang tách, cuối gần chỗ lắp của chính nó, mỗi cấu kiện 1 đến 4 đường',
    sameParts && perPart.every((n) => n >= 1 && n <= 4));
  await page.selectOption('#guide-mode', 'center');
  await page.waitForTimeout(150);
  gd = await guideState();
  const explodedAt = await page.evaluate(() => window.VGD.__debug().screen);
  check('guide: kiểu Một đường ở tâm thì đúng 5 đường (mỗi cấu kiện một)', gd.lines.length === 5);
  const near = (a, b) => Math.abs(a - b) < 1.5;
  check('guide: mỗi đường nối vị trí đang tách (đầu 1) về đúng chỗ lắp (đầu 2)',
    gd.lines.every((l) => explodedAt.some((e) => near(l[0], e.x) && near(l[1], e.y)) && assembledAt.some((e) => near(l[2], e.x) && near(l[3], e.y))));
  await page.selectOption('#guide-mode', 'off');
  await page.waitForTimeout(150);
  gd = await guideState();
  check('guide: kiểu Không có thì không đường nào, ô độ đậm và độ dài nét bị khóa', gd.lines.length === 0 && gd.detailDisabled);
  await page.selectOption('#guide-mode', 'corners');
  gd = await guideState();
  check('guide: độ đậm Vừa = 1,25 px, nét Vừa = 8 / 6 px, màu theo bảng màu Mặc định', gd.width === '1.25px' && gd.dash === '8px 6px' && gd.color === '#8b8f94');
  await page.selectOption('#guide-weight', 'thin');
  await page.selectOption('#guide-dash', 'long');
  gd = await guideState();
  check('guide: đổi sang Mảnh và nét Dài thì 0,75 px và 14 / 8 px', gd.width === '0.75px' && gd.dash === '14px 8px');
  await page.selectOption('#guide-weight', 'thick');
  await page.selectOption('#guide-dash', 'short');
  gd = await guideState();
  check('guide: Đậm = 2 px, nét Ngắn = 4 / 4 px', gd.width === '2px' && gd.dash === '4px 4px');
  await page.selectOption('#palette', 'blueprint');
  gd = await guideState();
  check('guide: màu đường guide đổi theo bảng màu (Bản vẽ xanh)', gd.color === '#bfe0ff');
  await page.selectOption('#palette', 'default');
  await page.selectOption('#guide-weight', 'normal');
  await page.selectOption('#guide-dash', 'normal');
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await page.locator('#options-box summary').click();
  await page.selectOption('#guide-mode', 'center');
  await page.selectOption('#guide-weight', 'thick');
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  gd = await guideState();
  check('guide: nhớ kiểu và độ đậm sau khi mở lại', gd.mode === 'center' && gd.weight === 'thick');
  await page.evaluate(() => window.VGD.__setExport({ guide: { mode: 'corners', weight: 'normal', dash: 'normal' } }));

  // Ảnh xuất: tổng quan có guide khi đang tách; ảnh theo cụm (đã lắp) không có; ảnh theo bước có guide của ván đang lắp
  const logFor = async (mode, explode) => {
    await page.evaluate((m) => window.VGD.__setExport({ guide: { mode: m } }), mode);
    await page.locator('#explode').fill(String(explode));
    await page.evaluate(() => window.VGD.__setExport({ aspect: '4:3' })); // cỡ ảnh 1600 × 1200 (u = 2)
    await page.evaluate(() => window.VGD.onExport({ format: 'png' }));
    const log = await page.evaluate(() => window.VGD.__debug().exportLog);
    await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9' }));
    return log;
  };
  let glog = await logFor('corners', 100);
  const overviewG = glog.filter((e) => ['truoc', 'phai', 'tren', 'iso'].includes(e.key));
  check('ảnh xuất: ảnh tổng quan lúc đang tách có đường guide (nhiều hơn 5 đường)', overviewG.length === 4 && overviewG.every((e) => e.guides >= 5));
  check('ảnh xuất: độ đậm và nét theo cỡ ảnh (1,25 × 2 = 2,5 px; nét 16 / 12 px), màu theo bảng màu', overviewG.every((e) => e.guideWidth === 2.5 && JSON.stringify(e.guideDash) === '[16,12]' && e.guideColor === '#8b8f94'));
  check('ảnh xuất: ảnh theo cụm (ván ở chỗ lắp) không có guide', glog.filter((e) => /^cum-/.test(e.key)).every((e) => e.guides === 0));
  const stepsG = glog.filter((e) => /^buoc-/.test(e.key));
  check('ảnh xuất: ảnh theo bước có guide của ván đang lắp (1 đến 4 đường mỗi cấu kiện đang lắp)', stepsG.length === 3 && stepsG.every((e) => e.guides >= 1 && e.guides <= 8));
  glog = await logFor('center', 100);
  check('ảnh xuất: kiểu Một đường ở tâm thì ảnh tổng quan có đúng 5 đường', glog.filter((e) => e.key === 'iso').every((e) => e.guides === 5));
  glog = await logFor('off', 100);
  check('ảnh xuất: kiểu Không có thì mọi ảnh không có guide', glog.length > 0 && glog.every((e) => e.guides === 0));
  glog = await logFor('corners', 0);
  check('ảnh xuất: chưa tách rời thì ảnh tổng quan không có guide', glog.filter((e) => e.key === 'iso').every((e) => e.guides === 0));
  await page.locator('#explode').fill('0');

  // Video: đầu video ván còn ở xa (nhiều guide), cuối video ván đã vào chỗ (không còn guide); đường guide co dần khi ván bay vào
  const gScene = { truncated: false, parts: [{ id: 61, name: 'Đáy', order: 1, positions: cube(0, 0, 0, 200) }, { id: 62, name: 'Hông', order: 2, positions: cube(500, 0, 0, 200) }] };
  const gTree = { nodes: [leaf(0), leaf(1)] };
  await page.evaluate(() => {
    window.MediaRecorder = class {
      constructor() {}
      start() {}
      stop() { this.ondataavailable({ data: new Blob(['x'], { type: 'video/webm' }) }); this.onstop(); }
      static isTypeSupported(type) { return type.indexOf('video/webm') === 0; }
    };
    window.VGD.__refreshVideoFormats();
    window.VGD.__setExport({ guide: { mode: 'corners' }, quality: 'fast' });
    window.VGD.__setNumbers({ on: false, style: 'dot' });
  });
  await page.evaluate((d) => window.VGD.onTree(d), gTree);
  await page.evaluate((d) => window.VGD.onScene(d), gScene);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  const guideFrames = [];
  for (let i = 0; i < 150; i++) {
    await page.waitForTimeout(80);
    const d = await page.evaluate(() => window.VGD.__debug().lastDraw);
    if (d && d.context === 'video' && d.guides !== undefined) guideFrames.push({ guides: d.guides, length: d.guideLength, width: d.guideWidth });
    if ((await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video')) break;
  }
  check('video: đầu video có đường guide cho các ván chưa bay vào', guideFrames.length > 5 && guideFrames[0].guides >= 2);
  check('video: cuối video (ván đã vào chỗ) không còn đường guide nào', guideFrames[guideFrames.length - 1].guides === 0);
  const firstLen = guideFrames[0].length;
  const mid = guideFrames.find((f) => f.length > 0 && f.length < firstLen * 0.8);
  check('video: đường guide co dần lại khi ván bay vào chỗ gắn', !!mid && guideFrames.every((f) => f.width === 1.25 * 1.3));
  await page.evaluate(() => window.VGD.__setNumbers({ on: true, style: 'dot' }));
  await loadOrdering();

  // ---- Khung xuất trên khung 3D, ảnh theo tỉ lệ, xuất theo góc đang xem, video dựng từng khung ----
  await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9', frame: true, quality: 'fast' }));
  await loadOrdering();
  await page.evaluate(() => { document.getElementById('options-box').open = true; });
  await page.waitForTimeout(250); // khung 3D đổi cỡ khi mở mục gập, chờ khung xuất tính lại
  const frameState = () => page.evaluate(() => {
    const b = document.getElementById('frame');
    const st = document.querySelector('.view-stage');
    return { hidden: b.hidden, w: b.offsetWidth, h: b.offsetHeight, l: b.offsetLeft, t: b.offsetTop, sw: st.clientWidth, sh: st.clientHeight, text: document.getElementById('frame-label').textContent };
  });
  const frameInside = (f) => f.l >= 0 && f.t >= 0 && f.l + f.w <= f.sw && f.t + f.h <= f.sh && Math.abs(f.l - (f.sw - f.w) / 2) <= 1 && Math.abs(f.t - (f.sh - f.h) / 2) <= 1;
  let frm = await frameState();
  check('khung xuất: mặc định hiện, tỉ lệ 16:9, nhãn "16:9"', !frm.hidden && Math.abs(frm.w / frm.h - 16 / 9) < 0.03 && frm.text === '16:9');
  check('khung xuất: nằm trọn và căn giữa trong khung 3D', frameInside(frm));
  for (const [name, ratio] of [['4:3', 4 / 3], ['1:1', 1], ['9:16', 9 / 16], ['21:9', 21 / 9]]) {
    await page.selectOption('#vaspect', name);
    frm = await frameState();
    check('khung xuất: chọn ' + name + ' thì khung đổi đúng tỉ lệ, nhãn ' + name + ', vẫn trong khung 3D',
      Math.abs(frm.w / frm.h - ratio) < 0.04 && frm.text === name && frameInside(frm));
  }
  await page.setViewportSize({ width: 800, height: 640 });
  await page.waitForTimeout(150);
  frm = await frameState();
  check('khung xuất: cỡ cửa sổ nhỏ nhất (800 × 640) khung vẫn trong khung 3D và đúng tỉ lệ', frameInside(frm) && Math.abs(frm.w / frm.h - 21 / 9) < 0.06);
  await page.setViewportSize({ width: 980, height: 760 });
  await page.waitForTimeout(150);
  await page.selectOption('#vaspect', 'free');
  check('khung xuất: chọn Tự do thì chuyển sang chất lượng Tùy chọn để nhập kích thước', (await app()).quality === 'custom' && (await page.locator('#vwidth').isVisible()));
  await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9', quality: 'fast' }));
  await page.locator('#frame-switch').click();
  frm = await frameState();
  check('khung xuất: tắt công tắc thì khung ẩn', frm.hidden && (await page.locator('#frame-switch').getAttribute('aria-checked')) === 'false');
  await page.selectOption('#vaspect', '4:3');
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await page.evaluate(() => { document.getElementById('options-box').open = true; });
  await page.waitForTimeout(250); // khung 3D đổi cỡ khi mở mục gập, chờ khung xuất tính lại
  frm = await frameState();
  check('khung xuất: nhớ trạng thái tắt và tỉ lệ 4:3 sau khi mở lại', frm.hidden && (await page.locator('#vaspect').inputValue()) === '4:3');
  await page.locator('#frame-switch-label').click();
  frm = await frameState();
  check('khung xuất: bấm chữ "Khung xuất" bật lại, đúng tỉ lệ 4:3', !frm.hidden && Math.abs(frm.w / frm.h - 4 / 3) < 0.03);

  // Ảnh xuất theo tỉ lệ: cạnh dài 1600 px, mọi ảnh cùng cỡ
  const pngSize = (dataUrl) => { const b = Buffer.from(dataUrl.split(',')[1], 'base64'); return [b.readUInt32BE(16), b.readUInt32BE(20)].join('x'); };
  const exportShots = async () => {
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onExport({ format: 'png' }));
    return (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_image').map((c) => JSON.parse(c.args[0]));
  };
  for (const [name, size] of [['16:9', '1600x900'], ['4:3', '1600x1200'], ['1:1', '1600x1600'], ['9:16', '900x1600'], ['21:9', '1600x686']]) {
    await page.selectOption('#vaspect', name);
    const shots2 = await exportShots();
    check('ảnh xuất: tỉ lệ ' + name + ' thì mọi ảnh (' + shots2.length + ' ảnh) cỡ ' + size, shots2.length > 0 && shots2.every((x) => pngSize(x.data) === size));
  }
  await page.selectOption('#vaspect', '1:1');
  check('video: mức Nhanh theo tỉ lệ chung (1:1 → 720 × 720)', (await app()).video.width === 720 && (await app()).video.height === 720);
  await page.selectOption('#vaspect', '9:16');
  check('video: mức Nhanh theo tỉ lệ chung (9:16 → 720 × 1280)', (await app()).video.width === 720 && (await app()).video.height === 1280);
  await page.selectOption('#vaspect', '4:3');
  await page.selectOption('#quality', 'standard');
  check('video: mức Chuẩn theo tỉ lệ chung (4:3 → 1440 × 1080)', (await app()).video.width === 1440 && (await app()).video.height === 1080);
  await page.selectOption('#quality', 'fast');

  // Xuất theo góc đang xem: ảnh theo cụm, theo bước và ảnh "gocxem" nhìn đúng hướng đã đặt trong ô Góc nhìn
  const expectedDir = (theta, phi) => [Math.sin(phi) * Math.cos(theta), Math.sin(phi) * Math.sin(theta), Math.cos(phi)];
  const nearDir = (a, b) => a.length === b.length && a.every((v, i) => Math.abs(v - b[i]) < 0.01);
  await page.selectOption('#vaspect', '16:9');
  for (const [name, theta] of [['back_left', 3 * Math.PI / 4], ['front_right', -Math.PI / 4], ['front_left', -3 * Math.PI / 4]]) {
    await page.selectOption('#viewpoint', name);
    await exportShots();
    const log2 = await page.evaluate(() => window.VGD.__debug().exportLog);
    const want = expectedDir(theta, 1.1);
    const mine = log2.filter((e) => e.key === 'gocxem' || /^(cum|buoc)-/.test(e.key));
    check('góc xuất: ' + name + ' → ảnh góc đang xem, theo cụm, theo bước (' + mine.length + ' ảnh) đều nhìn đúng hướng đã chọn', mine.length >= 3 && mine.every((e) => nearDir(e.dir, want)));
    check('góc xuất: ' + name + ' → 4 góc chuẩn vẫn theo trục (trước = [0,-1,0], iso = [1,-1,1])',
      nearDir(log2.find((e) => e.key === 'truoc').dir, [0, -1, 0]) && nearDir(log2.find((e) => e.key === 'iso').dir, [0.577, -0.577, 0.577]));
  }
  // Xoay tay (kéo chuột giữa) cũng được tính là góc đang xem
  const stageBox = await page.locator('.view-stage').boundingBox();
  const cx = stageBox.x + stageBox.width / 2;
  const cy = stageBox.y + stageBox.height / 2;
  await page.mouse.move(cx, cy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(cx + 120, cy + 10, { steps: 6 });
  await page.mouse.up({ button: 'middle' });
  await exportShots();
  const dragged = await page.evaluate(() => window.VGD.__debug().exportLog.find((e) => e.key === 'gocxem').dir);
  check('góc xuất: xoay tay trong khung 3D rồi xuất thì ảnh theo góc vừa xoay (khác góc đã chọn trước đó)', !nearDir(dragged, expectedDir(-3 * Math.PI / 4, 1.1)) && Math.abs(Math.hypot(...dragged) - 1) < 0.01);

  // Tự căn vừa khung: hộp bao bố cục tách nằm trọn trong khung và lấp đầy phần lớn khung, ở nhiều hướng và tỉ lệ
  let fitOk = true;
  let fitFull = true;
  for (const dir of [[1, -1, 1], [-1, 1, 0.6], [0.2, -1, 0.1], [0, 0.3, 1]]) {
    for (const aspect of [16 / 9, 4 / 3, 1, 9 / 16, 21 / 9]) {
      const f = await page.evaluate(([d, a]) => window.VGD.__fit(d, a), [dir, aspect]);
      if (!(f.min[0] >= -1.001 && f.min[1] >= -1.001 && f.max[0] <= 1.001 && f.max[1] <= 1.001)) fitOk = false;
      if (!(Math.max(f.max[0] - f.min[0], f.max[1] - f.min[1]) > 1.6)) fitFull = false; // ít nhất 80 % một chiều
    }
  }
  check('tự căn: mọi hướng và tỉ lệ đều trọn trong khung (không cắt)', fitOk);
  check('tự căn: hình lấp đầy trên 80 % một chiều của khung (không quá nhỏ)', fitFull);

  // ---- Thao tác xem giống SketchUp: chuột giữa xoay, Shift + chuột giữa pan, cuộn zoom về phía con trỏ, nhấp đúp chuột giữa xem vừa ----
  await page.evaluate((d) => window.VGD.onTree(d), oneTree);
  await page.evaluate((d) => window.VGD.onScene(d), scene);
  await page.waitForTimeout(150);
  const navState = () => page.evaluate(() => window.VGD.__debug().viewState);
  const navScreen = () => page.evaluate(() => window.VGD.__debug().screen);
  const navBox = await page.locator('.view-stage').boundingBox();
  const ncx = navBox.x + navBox.width / 2;
  const ncy = navBox.y + navBox.height / 2;
  const nvSameVec = (a, b, eps = 1e-6) => a.every((v, i) => Math.abs(v - b[i]) < eps);
  const nvHome = await navState();
  let nvNs = await navState();
  await page.mouse.move(ncx, ncy);
  await page.mouse.down();
  await page.mouse.move(ncx + 90, ncy + 60, { steps: 5 });
  await page.mouse.up();
  let nvAfter = await navState();
  check('xem 3D: kéo chuột TRÁI không xoay, không dời, không zoom (chuột trái chỉ để chọn, như SketchUp)',
    nvAfter.theta === nvNs.theta && nvAfter.phi === nvNs.phi && nvAfter.dist === nvNs.dist && nvSameVec(nvAfter.target, nvNs.target), JSON.stringify([nvNs, nvAfter]));
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(ncx + 90, ncy + 40, { steps: 5 });
  await page.mouse.up({ button: 'middle' });
  nvAfter = await navState();
  let nvPivot = await page.evaluate(() => window.VGD.__pivot());
  const nvDistTo = (st, p) => Math.hypot(st.camera[0] - p[0], st.camera[1] - p[1], st.camera[2] - p[2]);
  check('xem 3D: kéo chuột GIỮA xoay quanh điểm trên mô hình dưới con trỏ (như D5): đổi góc, camera cách điểm đó không đổi',
    Math.abs(nvAfter.theta - nvNs.theta) > 0.3 && Math.abs(nvAfter.phi - nvNs.phi) > 0.1 && nvAfter.dist === nvNs.dist && !!nvPivot && Math.abs(nvDistTo(nvAfter, nvPivot) - nvDistTo(nvNs, nvPivot)) < 1e-3, JSON.stringify([nvNs, nvAfter, nvPivot]));
  nvNs = await navState();
  let nvBeforeShot = await navScreen();
  await page.keyboard.down('Shift');
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(ncx + 80, ncy - 50, { steps: 6 });
  await page.mouse.up({ button: 'middle' });
  await page.keyboard.up('Shift');
  nvAfter = await navState();
  let nvAfterShot = await navScreen();
  const nvShiftX = nvAfterShot.reduce((sum, p, i) => sum + (p.x - nvBeforeShot[i].x), 0) / nvAfterShot.length;
  const nvShiftY = nvAfterShot.reduce((sum, p, i) => sum + (p.y - nvBeforeShot[i].y), 0) / nvAfterShot.length;
  check('xem 3D: Shift + chuột giữa là pan: góc và độ xa giữ nguyên, tâm nhìn dời',
    nvAfter.theta === nvNs.theta && nvAfter.phi === nvNs.phi && nvAfter.dist === nvNs.dist && !nvSameVec(nvAfter.target, nvNs.target, 1e-6), JSON.stringify([nvNs, nvAfter]));
  check('xem 3D: pan làm mô hình đi theo con trỏ (kéo sang phải 80 px, lên 50 px thì hình dời khoảng đó)',
    nvShiftX > 80 * 0.75 && nvShiftX < 80 * 1.25 && nvShiftY < -50 * 0.75 && nvShiftY > -50 * 1.25, JSON.stringify([nvShiftX, nvShiftY]));
  // Cuộn: zoom về phía con trỏ. Lấy cấu kiện xa tâm khung nhất làm điểm đặt con trỏ.
  nvBeforeShot = await navScreen();
  nvNs = await navState();
  const nvFarthest = nvBeforeShot.map((p, i) => ({ i, r: Math.hypot(p.x - navBox.width / 2, p.y - navBox.height / 2), inside: p.x > 10 && p.y > 40 && p.x < navBox.width - 10 && p.y < navBox.height - 40 })).filter((p) => p.inside).sort((a, b) => b.r - a.r)[0];
  const nvCursorX = navBox.x + nvBeforeShot[nvFarthest.i].x;
  const nvCursorY = navBox.y + nvBeforeShot[nvFarthest.i].y;
  await page.mouse.move(nvCursorX, nvCursorY);
  await page.mouse.wheel(0, -300);
  await page.waitForTimeout(120);
  nvAfter = await navState();
  nvAfterShot = await navScreen();
  const nvDrift = Math.hypot(nvAfterShot[nvFarthest.i].x - nvBeforeShot[nvFarthest.i].x, nvAfterShot[nvFarthest.i].y - nvBeforeShot[nvFarthest.i].y);
  check('xem 3D: cuộn lên thì zoom vào (đến gần hơn)', nvAfter.dist < nvNs.dist * 0.85, JSON.stringify([nvNs.dist, nvAfter.dist, nvCursorX, nvCursorY, await page.evaluate(([x, y]) => { const e = document.elementFromPoint(x, y); return e && (e.id || e.className); }, [nvCursorX, nvCursorY])]));
  check('xem 3D: zoom về phía con trỏ: cấu kiện dưới con trỏ gần như đứng yên trên màn hình (khác zoom về giữa khung sẽ trôi xa)',
    nvFarthest.r > 40 && nvDrift < nvFarthest.r * 0.15 + 6, JSON.stringify({ r: nvFarthest.r, nvDrift }));
  await page.mouse.wheel(0, 300);
  await page.waitForTimeout(120);
  let nvZoomedOut = await navState();
  check('xem 3D: cuộn xuống thì zoom ra, độ xa giới hạn trong 50 đến 1.000.000', nvZoomedOut.dist > nvAfter.dist && nvZoomedOut.dist >= 50 && nvZoomedOut.dist <= 1e6);
  // Xoay lật qua đỉnh, không bị chặn góc dọc
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(ncx, ncy - 500, { steps: 10 });
  await page.mouse.up({ button: 'middle' });
  nvAfter = await navState();
  check('xem 3D: kéo dọc đủ xa thì xoay lật qua đỉnh (góc dọc vượt 180 độ, không bị chặn), camera lật đầu nhưng vẫn hợp lệ',
    nvAfter.phi > Math.PI && nvAfter.phi < 2 * Math.PI && nvAfter.upZ === -1 && nvAfter.camera.every(Number.isFinite), JSON.stringify(nvAfter));
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(ncx, ncy + 500, { steps: 10 });
  await page.mouse.up({ button: 'middle' });
  nvAfter = await navState();
  check('xem 3D: kéo ngược lại thì lật về phía cũ (camera dựng đứng lại)', nvAfter.upZ === 1 && nvAfter.phi >= 0 && nvAfter.phi < Math.PI, JSON.stringify(nvAfter.phi));
  // Nhấp đúp chuột giữa: xem vừa toàn bộ, giữ góc đang xem
  await page.keyboard.down('Shift');
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(ncx + 100, ncy + 30, { steps: 4 });
  await page.mouse.up({ button: 'middle' });
  await page.keyboard.up('Shift');
  nvNs = await navState();
  check('xem 3D: trước khi nhấp đúp, tâm nhìn đang lệch khỏi giữa mô hình (đã pan)', !nvSameVec(nvNs.target, nvNs.center, 1e-6), JSON.stringify(nvNs));
  await page.mouse.click(ncx, ncy, { button: 'middle' });
  await page.mouse.click(ncx, ncy, { button: 'middle' });
  await page.waitForTimeout(100);
  nvAfter = await navState();
  check('xem 3D: nhấp đúp chuột giữa đưa tâm nhìn về giữa mô hình và độ xa về mặc định, giữ nguyên góc đang xem',
    nvSameVec(nvAfter.target, nvAfter.center) && nvAfter.dist === nvAfter.home && nvAfter.theta === nvNs.theta && nvAfter.phi === nvNs.phi, JSON.stringify({ nvNs, nvAfter }));
  await page.mouse.click(ncx, ncy, { button: 'middle' });
  await page.waitForTimeout(500);
  await page.mouse.click(ncx, ncy, { button: 'middle' });
  nvAfter = await navState();
  check('xem 3D: hai lần bấm chuột giữa cách nhau lâu không tính là nhấp đúp (không làm gì)', nvAfter.dist === nvAfter.home && nvSameVec(nvAfter.target, nvAfter.center));
  // Chọn góc nhìn có sẵn thì đưa tâm nhìn về giữa mô hình (sau khi pan không bị lạc)
  await page.keyboard.down('Shift');
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'middle' });
  await page.mouse.move(ncx - 120, ncy - 40, { steps: 4 });
  await page.mouse.up({ button: 'middle' });
  await page.keyboard.up('Shift');
  nvNs = await navState();
  const otherView = (await page.locator('#viewpoint').inputValue()) === 'front_left' ? 'back_right' : 'front_left'; // phải chọn góc khác góc đang chọn thì mới có sự kiện đổi
  await page.selectOption('#viewpoint', otherView);
  await page.waitForTimeout(100);
  nvAfter = await navState();
  check('xem 3D: chọn góc nhìn có sẵn sau khi pan thì tâm nhìn về giữa mô hình', !nvSameVec(nvNs.target, nvNs.center, 1e-6) && nvSameVec(nvAfter.target, nvAfter.center), JSON.stringify([nvNs.target, nvAfter.target]));
  check('xem 3D: kéo chuột giữa không làm trang cuộn tự động (mousedown giữa bị chặn mặc định)',
    await page.evaluate(() => { const e = new MouseEvent('mousedown', { bubbles: true, cancelable: true, button: 1 }); document.getElementById('view').dispatchEvent(e); return e.defaultPrevented; }));

  // ---- Di chuyển kiểu D5: Orbit (chuột phải) và Fly (chuột phải quay đầu, WASD bay), nút chuyển ----
  await page.evaluate(() => { try { window.localStorage.removeItem('vgd.render.nav'); } catch (e) {} });
  check('di chuyển: có nút Orbit / Fly / Walk, mặc định Orbit', (await page.locator('#nav-mode').textContent()) === 'Orbit');
  check('di chuyển: chuột phải trên khung 3D không mở menu trình duyệt',
    await page.evaluate(() => { const e = new MouseEvent('contextmenu', { bubbles: true, cancelable: true, button: 2 }); document.getElementById('view').dispatchEvent(e); return e.defaultPrevented; }));
  await page.evaluate(() => document.getElementById('view').dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, cancelable: true })));
  nvNs = await navState();
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'right' });
  await page.mouse.move(ncx + 90, ncy + 40, { steps: 5 });
  await page.mouse.up({ button: 'right' });
  nvAfter = await navState();
  nvPivot = await page.evaluate(() => window.VGD.__pivot());
  check('Orbit: kéo chuột PHẢI xoay quanh điểm dưới con trỏ (đổi góc, camera cách điểm đó không đổi)',
    Math.abs(nvAfter.theta - nvNs.theta) > 0.3 && nvAfter.dist === nvNs.dist && Math.abs(nvDistTo(nvAfter, nvPivot) - nvDistTo(nvNs, nvPivot)) < 1e-3, JSON.stringify([nvNs, nvAfter, nvPivot]));
  await page.waitForTimeout(80);
  check('Orbit: thả chuột thì ẩn dấu tâm xoay', await page.locator('#orbit-pivot').isHidden());
  // Bảng Camera (nút máy ảnh, như D5): FOV, tốc độ chuột, tầm mắt Walk
  check('Camera: có nút máy ảnh ở góc khung 3D, bảng đóng sẵn', await page.locator('#cam-btn').isVisible() && await page.locator('#cam-panel').isHidden());
  await page.click('#cam-btn');
  check('Camera: bấm nút thì mở bảng, hiện FOV 35°, tốc độ chuột 1,0×, tầm mắt 1,60 m',
    await page.locator('#cam-panel').isVisible() && (await page.locator('#cam-fov-input').inputValue()) === '35' && (await page.locator('#cam-mouse-value').textContent()) === '1,0×' && (await page.locator('#cam-eye-value').textContent()) === '1,60 m',
    JSON.stringify([await page.locator('#cam-fov-input').inputValue(), await page.locator('#cam-mouse-value').textContent(), await page.locator('#cam-eye-value').textContent()]));
  await page.locator('#cam-fov').fill('60');
  check('Camera: kéo FOV thì camera đổi góc nhìn và nhớ cho lần sau', (await page.evaluate(() => window.VGD.__debug().fov)) === 60 && (await page.evaluate(() => window.localStorage.getItem('vgd.render.fov'))) === '60' && (await page.locator('#cam-fov-input').inputValue()) === '60');
  await page.locator('#cam-fov-input').fill('72');
  await page.locator('#cam-fov-input').press('Enter');
  check('Camera: nhập số FOV 72 rồi Enter thì camera đổi theo, thanh kéo khớp', (await page.evaluate(() => window.VGD.__debug().fov)) === 72 && (await page.locator('#cam-fov').inputValue()) === '72');
  await page.locator('#cam-fov-input').fill('150');
  await page.locator('#cam-fov-input').press('Enter');
  check('Camera: nhập FOV quá 90 thì đưa về 90', (await page.evaluate(() => window.VGD.__debug().fov)) === 90 && (await page.locator('#cam-fov-input').inputValue()) === '90');
  await page.locator('#cam-fov-input').fill('abc');
  await page.locator('#cam-fov-input').press('Enter');
  check('Camera: nhập chữ thì giữ góc cũ', (await page.evaluate(() => window.VGD.__debug().fov)) === 90 && (await page.locator('#cam-fov-input').inputValue()) === '90');
  await page.locator('#cam-fov-input').fill('60');
  await page.locator('#cam-fov-input').press('Enter');
  await page.locator('#cam-mouse').fill('0.5');
  check('Camera: tốc độ chuột 0,5× được nhớ', (await page.locator('#cam-mouse-value').textContent()) === '0,5×' && (await page.evaluate(() => window.localStorage.getItem('vgd.render.mouse'))) === '0.5');
  await page.keyboard.press('Escape');
  check('Camera: Esc đóng bảng', await page.locator('#cam-panel').isHidden());
  nvNs = await navState();
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'right' });
  await page.mouse.move(ncx + 90, ncy, { steps: 5 });
  await page.mouse.up({ button: 'right' });
  nvAfter = await navState();
  const slowTurn = Math.abs(nvAfter.theta - nvNs.theta);
  check('Camera: tốc độ chuột 0,5× thì cùng quãng kéo xoay chậm còn một nửa', Math.abs(slowTurn - 90 * 0.008 * 0.5) < 0.02, String(slowTurn));
  await page.click('#cam-btn');
  await page.click('#cam-reset');
  check('Camera: Mặc định trả FOV 35°, tốc độ 1,0×', (await page.evaluate(() => window.VGD.__debug().fov)) === 35 && (await page.locator('#cam-mouse-value').textContent()) === '1,0×');
  await page.mouse.click(5, 5);
  check('Camera: bấm ra ngoài thì đóng bảng', await page.locator('#cam-panel').isHidden());
  await page.mouse.move(ncx, ncy);
  nvNs = await navState();
  await page.keyboard.down('Shift');
  await page.mouse.down({ button: 'right' });
  await page.mouse.move(ncx - 100, ncy - 30, { steps: 4 });
  await page.mouse.up({ button: 'right' });
  await page.keyboard.up('Shift');
  nvAfter = await navState();
  check('Orbit: Shift + chuột phải kéo = pan (tâm nhìn dời, góc giữ nguyên)', !nvSameVec(nvAfter.target, nvNs.target, 1e-3) && nvAfter.theta === nvNs.theta && nvAfter.phi === nvNs.phi);
  await page.selectOption('#viewpoint', (await page.locator('#viewpoint').inputValue()) === 'front_left' ? 'back_right' : 'front_left');
  await page.waitForTimeout(100);
  await page.mouse.move(ncx, ncy);
  nvNs = await navState();
  await page.keyboard.down('KeyW');
  await page.waitForTimeout(300);
  await page.keyboard.up('KeyW');
  nvAfter = await navState();
  check('Orbit: phím W không làm gì', nvSameVec(nvAfter.target, nvNs.target));
  await page.click('#nav-mode');
  check('Fly: bấm nút chuyển sang Fly và nhớ lựa chọn', (await page.locator('#nav-mode').textContent()) === 'Fly' && (await page.evaluate(() => window.localStorage.getItem('vgd.render.nav'))) === 'fly');
  const flyPos = async () => page.evaluate(() => { const v = window.VGD.__debug().viewState; const s = (a) => Math.sin(a); const c = (a) => Math.cos(a);
    return [v.target[0] + v.dist * s(v.phi) * c(v.theta), v.target[1] + v.dist * s(v.phi) * s(v.theta), v.target[2] + v.dist * c(v.phi)]; });
  let fp0 = await flyPos();
  nvNs = await navState();
  await page.mouse.move(ncx, ncy);
  await page.mouse.down({ button: 'right' });
  await page.mouse.move(ncx + 80, ncy - 30, { steps: 5 });
  await page.mouse.up({ button: 'right' });
  let fp1 = await flyPos();
  nvAfter = await navState();
  check('Fly: chuột phải kéo quay đầu tại chỗ (vị trí camera giữ nguyên, hướng nhìn đổi)', nvSameVec(fp0, fp1, 1e-3) && Math.abs(nvAfter.theta - nvNs.theta) > 0.3, JSON.stringify([fp0, fp1]));
  await page.mouse.move(ncx, ncy);
  await page.keyboard.down('KeyW');
  await page.waitForTimeout(400);
  await page.keyboard.up('KeyW');
  const fp2 = await flyPos();
  const forwardMoved = Math.hypot(fp2[0] - fp1[0], fp2[1] - fp1[1], fp2[2] - fp1[2]);
  check('Fly: giữ W bay tới (camera dời)', forwardMoved > 1, String(forwardMoved));
  await page.keyboard.down('Shift');
  await page.keyboard.down('KeyW');
  await page.waitForTimeout(400);
  await page.keyboard.up('KeyW');
  await page.keyboard.up('Shift');
  const fp3 = await flyPos();
  const fastMoved = Math.hypot(fp3[0] - fp2[0], fp3[1] - fp2[1], fp3[2] - fp2[2]);
  check('Fly: giữ Shift thì bay nhanh hơn rõ rệt', fastMoved > forwardMoved * 2, JSON.stringify([forwardMoved, fastMoved]));
  await page.keyboard.down('KeyE');
  await page.waitForTimeout(300);
  await page.keyboard.up('KeyE');
  const fp4 = await flyPos();
  check('Fly: giữ E bay lên (Z tăng)', fp4[2] > fp3[2] + 1, JSON.stringify([fp3[2], fp4[2]]));
  await page.mouse.move(ncx, ncy);
  await page.mouse.wheel(0, -300);
  await page.waitForTimeout(100);
  const fp5 = await flyPos();
  check('Fly: cuộn lên thì tiến tới', Math.hypot(fp5[0] - fp4[0], fp5[1] - fp4[1], fp5[2] - fp4[2]) > 1);
  await page.mouse.move(5, 5);
  await page.keyboard.down('KeyW');
  await page.waitForTimeout(200);
  await page.keyboard.up('KeyW');
  const fp6 = await flyPos();
  check('Fly: chuột không ở trên khung 3D thì W không bay', nvSameVec(fp5, fp6, 1e-6));
  await page.mouse.move(ncx, ncy);
  await page.click('#nav-mode');
  let wk = await page.evaluate(() => window.VGD.__walk());
  check('Walk: bấm nút lần nữa chuyển sang Walk, nhớ lựa chọn', (await page.locator('#nav-mode').textContent()) === 'Walk' && (await page.evaluate(() => window.localStorage.getItem('vgd.render.nav'))) === 'walk');
  check('Walk: rơi xuống mặt bên dưới, mắt cao 1,6 m, nhìn ngang', Math.abs(wk.z - wk.ground - 1600) < 1 && Math.abs(wk.phi - Math.PI / 2) < 1e-6, JSON.stringify(wk));
  await page.mouse.move(ncx, ncy);
  let wp0 = await flyPos();
  await page.keyboard.down('KeyD');
  await page.waitForTimeout(300);
  await page.keyboard.up('KeyD');
  let wp1 = await flyPos();
  check('Walk: giữ D đi sang ngang, cao độ mắt không đổi', Math.hypot(wp1[0] - wp0[0], wp1[1] - wp0[1]) > 50 && Math.abs(wp1[2] - wp0[2]) < 1, JSON.stringify([wp0, wp1]));
  await page.keyboard.down('KeyE');
  await page.waitForTimeout(300);
  await page.keyboard.up('KeyE');
  wk = await page.evaluate(() => window.VGD.__walk());
  check('Walk: giữ E nâng tầm mắt (không quá 2,5 m), nhớ chiều cao', wk.eye > 1600 && wk.eye <= 2500 && Math.abs(wk.z - wk.ground - wk.eye) < 1 && Number(await page.evaluate(() => window.localStorage.getItem('vgd.render.eye'))) === Math.round(wk.eye), JSON.stringify(wk));
  await page.keyboard.down('KeyQ');
  await page.waitForTimeout(3000);
  await page.keyboard.up('KeyQ');
  wk = await page.evaluate(() => window.VGD.__walk());
  check('Walk: giữ Q hạ tầm mắt, thấp nhất 0,8 m', wk.eye === 800, JSON.stringify(wk));
  await page.keyboard.down('Shift');
  await page.keyboard.down('KeyW');
  await page.waitForTimeout(4000);
  await page.keyboard.up('KeyW');
  await page.keyboard.up('Shift');
  wk = await page.evaluate(() => window.VGD.__walk());
  check('Walk: đi thẳng vào mô hình thì bị chặn, không xuyên vào trong cấu kiện', !wk.inside, JSON.stringify(wk));
  await page.keyboard.down('KeyE');
  await page.waitForTimeout(1200);
  await page.keyboard.up('KeyE');
  await page.click('#nav-mode');
  check('Orbit: bấm nút lần nữa trở lại Orbit', (await page.locator('#nav-mode').textContent()) === 'Orbit');

  // Video dựng từng khung (WebCodecs): đủ số khung theo khung/giây, đúng kích thước và thời lượng, đúng góc đang xem
  await page.evaluate(() => { window.VideoEncoder = window.__realVideoEncoder; });
  check('video từng khung: trình duyệt thử có WebCodecs (VideoEncoder)', await page.evaluate(() => typeof window.VideoEncoder === 'function'));
  await page.selectOption('#viewpoint', 'back_right');
  await page.evaluate((d) => window.VGD.onTree(d), oneTree);
  await page.evaluate((d) => window.VGD.onScene(d), oneStep);
  await page.waitForTimeout(150);
  const statusText = () => page.locator('#status').textContent();
  const runVideo = async (fps) => {
    await page.evaluate((f) => window.VGD.__setExport({ aspect: '16:9', quality: 'custom', custom: { width: 568, fps: f, mbps: 2 } }), fps);
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
    let call = null;
    for (let i = 0; i < 300 && !call; i++) {
      await page.waitForTimeout(200);
      call = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
    }
    return call ? JSON.parse(call.args[0]) : null;
  };
  const probe = (dataUrl) => page.evaluate((url) => new Promise((resolve) => {
    const v = document.createElement('video');
    v.muted = true;
    v.onloadedmetadata = () => resolve({ w: v.videoWidth, h: v.videoHeight, d: v.duration });
    v.onerror = () => resolve({ error: String(v.error && v.error.message) });
    v.src = url;
  }), dataUrl);
  const saveSample = (payload, name) => {
    if (process.env.VGD_TEST_OUT) require('fs').writeFileSync(process.env.VGD_TEST_OUT + '/' + name, Buffer.from(payload.data.split(',')[1], 'base64'));
  };
  // Lỗi khi dựng: báo rõ, không lưu file, và lần sau vẫn dựng được (không kẹt trạng thái đang quay)
  await page.evaluate(() => {
    window.VideoEncoder = class { static isConfigSupported() { return Promise.resolve({ supported: true }); } constructor() { throw new Error('thử nghiệm lỗi'); } };
  });
  await page.evaluate((f) => window.VGD.__setExport({ quality: 'custom', custom: { width: 568, fps: f, mbps: 2 } }), 30);
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  await page.waitForTimeout(500);
  check('video từng khung: bộ mã hóa lỗi thì báo "Dựng video thất bại", không lưu file',
    (await statusText()).includes('Dựng video thất bại') && (await statusText()).includes('thử nghiệm lỗi') && !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'));
  // Bộ mã hóa không hỗ trợ cỡ này: quay thời gian thực bằng MediaRecorder nếu có
  await page.evaluate(() => {
    window.VideoEncoder = class { static isConfigSupported() { return Promise.resolve({ supported: false }); } };
    window.MediaRecorder = class {
      constructor() {}
      start() {}
      stop() { this.ondataavailable({ data: new Blob(['x'], { type: 'video/webm' }) }); this.onstop(); }
      static isTypeSupported(type) { return type.indexOf('video/webm') === 0; }
    };
    HTMLCanvasElement.prototype.captureStream = function () { return {}; };
    window.VGD.__refreshVideoFormats();
    window.__calls = [];
  });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  let fallback = null;
  for (let i = 0; i < 100 && !fallback; i++) {
    await page.waitForTimeout(200);
    fallback = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
  }
  check('video từng khung: bộ mã hóa không hỗ trợ cỡ này thì quay thời gian thực và nói rõ có thể giật', !!fallback && (await statusText()).includes('thời gian thực'));
  await page.evaluate(() => { window.VideoEncoder = window.__realVideoEncoder; });
  for (const fps of [30, 60]) {
    const payload = await runVideo(fps);
    const run = await page.evaluate(() => window.VGD.__debug().videoRun);
    const first = payload ? Buffer.from(payload.data.split(',')[1].slice(0, 8), 'base64') : Buffer.alloc(0);
    check('video từng khung ' + fps + ' khung/giây: lưu file webm, đúng chuẩn EBML', !!payload && payload.ext === 'webm' && payload.data.startsWith('data:video/webm;base64,') && first.readUInt32BE(0) === 0x1A45DFA3);
    check('video từng khung ' + fps + ' khung/giây: mỗi khung có một gói mã hóa (' + (run && run.chunks) + ' khung), không rớt khung',
      !!run && run.fps === fps && run.frames === run.total && run.chunks === run.total && run.total >= fps * 2);
    const info = payload ? await probe(payload.data) : { error: 'không lưu' };
    check('video từng khung ' + fps + ' khung/giây: trình duyệt mở được, cỡ 568 × 320, thời lượng = số khung / ' + fps,
      !info.error && info.w === 568 && info.h === 320 && Math.abs(info.d - run.total / fps) < 0.05);
    if (payload) saveSample(payload, 'video-' + fps + '.webm');
  }
  const runDir = await page.evaluate(() => window.VGD.__debug().lastDraw.dir);
  check('video từng khung: video nhìn đúng góc đang xem (Sau phải)', nearDir(runDir, expectedDir(Math.PI / 4, 1.1)));
  check('video từng khung: xong thì ô trạng thái báo đủ khung/giây', (await statusText()).includes('60 khung/giây đủ khung'));
  // ---- MP4 H.264 dựng từng khung ngay trong trình duyệt (WebCodecs + bộ ghép MP4 tự viết) ----
  const { spawnSync } = require('child_process');
  const hasProbe = spawnSync('ffprobe', ['-version']).status === 0;
  const probeFile = (buffer, tag) => {
    const file = require('path').join(require('os').tmpdir(), 'vgd-test-' + process.pid + '-' + tag + '.mp4');
    require('fs').writeFileSync(file, buffer);
    const out = spawnSync('ffprobe', ['-v', 'error', '-count_frames', '-select_streams', 'v:0', '-show_entries', 'stream=codec_name,profile,width,height,pix_fmt,nb_read_frames,r_frame_rate:format=duration', '-of', 'json', file], { encoding: 'utf8' });
    require('fs').unlinkSync(file);
    return { status: out.status, stderr: out.stderr, json: out.status === 0 ? JSON.parse(out.stdout) : null };
  };
  const saveMp4Sample = (payload, name) => { if (process.env.VGD_TEST_OUT) require('fs').writeFileSync(process.env.VGD_TEST_OUT + '/' + name, Buffer.from(payload.data.split(',')[1], 'base64')); };
  await page.evaluate(() => { window.VideoEncoder = window.__realVideoEncoder; window.VGD.__probeH264(); });
  await page.waitForTimeout(400);
  check('MP4 H.264: trình duyệt có WebCodecs H.264 thì mục MP4 chọn được (không cần MediaRecorder hay ffmpeg)',
    await page.evaluate(() => { const o = document.querySelector('#video-format option[value=mp4]'); return !o.disabled && o.textContent === 'MP4'; }));
  const runMp4 = async (fps, width) => {
    await page.evaluate(([f, w]) => window.VGD.__setExport({ aspect: '16:9', quality: 'custom', custom: { width: w, fps: f, mbps: 2 } }), [fps, width]);
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
    let call = null;
    for (let i = 0; i < 300 && !call; i++) {
      await page.waitForTimeout(200);
      call = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
    }
    return call ? JSON.parse(call.args[0]) : null;
  };
  for (const [fps, width] of [[30, 568], [60, 568], [30, 1280]]) {
    const payload = await runMp4(fps, width);
    const run = await page.evaluate(() => window.VGD.__debug().videoRun);
    const bytes = payload ? Buffer.from(payload.data.split(',')[1], 'base64') : Buffer.alloc(0);
    const tag = fps + 'fps-' + width + 'px';
    check('MP4 H.264 ' + tag + ': lưu file mp4 (ext mp4, data:video/mp4), có hộp ftyp ở đầu',
      !!payload && payload.ext === 'mp4' && payload.data.startsWith('data:video/mp4;base64,') && bytes.slice(4, 8).toString() === 'ftyp');
    check('MP4 H.264 ' + tag + ': mỗi khung một gói, không rớt khung, dùng ' + (run && run.avcFormat), !!run && run.codec.startsWith('avc1.42E0') && run.frames === run.total && run.chunks === run.total && run.total >= fps * 2);
    const height = Math.round(width * 9 / 16 / 2) * 2;
    if (hasProbe && payload) {
      const info = probeFile(bytes, tag);
      const stream = info.json && info.json.streams[0];
      check('MP4 H.264 ' + tag + ': ffprobe đọc được, H.264, ' + width + ' × ' + height + ', yuv420p, đủ ' + run.total + ' khung, thời lượng đúng',
        info.status === 0 && !!stream && stream.codec_name === 'h264' && stream.width === width && stream.height === height && /^yuvj?420p$/.test(stream.pix_fmt) &&
        Number(stream.nb_read_frames) === run.total && Math.abs(Number(info.json.format.duration) - run.total / fps) < 0.05, info.stderr + JSON.stringify(info.json));
    } else {
      console.log('OK   (bỏ qua kiểm ffprobe: máy này không có ffprobe)');
    }
    const decoded = payload ? await probe(payload.data) : { error: 'không lưu' };
    check('MP4 H.264 ' + tag + ': chính trình duyệt cũng mở và phát được file (video ' + width + ' × ' + height + ')', !decoded.error && decoded.w === width && decoded.h === height && Math.abs(decoded.d - run.total / fps) < 0.05, JSON.stringify(decoded));
    if (payload) saveMp4Sample(payload, 'video-' + tag + '.mp4');
  }
  check('MP4 H.264: xong thì ô trạng thái báo H.264 và đủ khung/giây, nút Hủy ẩn', (await statusText()).includes('H.264') && (await statusText()).includes('khung/giây đủ khung') && await page.locator('#video-cancel').isHidden());
  // Trình duyệt chỉ cho gói Annex B (không hiểu tùy chọn avc.format): phải tự đổi sang MP4
  await page.evaluate(() => {
    const Real = window.__realVideoEncoder;
    window.VideoEncoder = class extends Real {
      static async isConfigSupported(config) { const copy = Object.assign({}, config); delete copy.avc; const r = await Real.isConfigSupported(copy); return { supported: r.supported, config: r.config }; }
      configure(config) { const copy = Object.assign({}, config, { avc: { format: 'annexb' } }); return super.configure(copy); }
    };
  });
  const annexb = await runMp4(30, 568);
  const annexbRun = await page.evaluate(() => window.VGD.__debug().videoRun);
  check('MP4 H.264: bộ mã hóa trả gói Annex B (không có avcC) thì tự đổi sang MP4 (avcFormat = annexb)', !!annexb && annexbRun.avcFormat === 'annexb', JSON.stringify(annexbRun));
  if (hasProbe && annexb) {
    const info = probeFile(Buffer.from(annexb.data.split(',')[1], 'base64'), 'annexb');
    const stream = info.json && info.json.streams[0];
    check('MP4 H.264 (Annex B đổi sang MP4): ffprobe đọc được, H.264, đủ khung', info.status === 0 && stream.codec_name === 'h264' && Number(stream.nb_read_frames) === annexbRun.total, info.stderr);
  }
  await page.evaluate(() => { window.VideoEncoder = window.__realVideoEncoder; });
  // Hủy giữa chừng
  await page.evaluate(() => { window.VGD.__setExport({ quality: 'custom', custom: { width: 1280, fps: 60, mbps: 4 } }); window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  await page.waitForTimeout(300);
  check('MP4 H.264: đang dựng thì nút Hủy hiện', await page.locator('#video-cancel').isVisible());
  await page.locator('#video-cancel').click();
  await page.waitForTimeout(800);
  check('MP4 H.264: bấm Hủy thì dừng, không lưu file, báo đã hủy, nút Hủy ẩn, dựng lại được',
    !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video') && (await statusText()).includes('Đã hủy') && await page.locator('#video-cancel').isHidden());
  // Bộ mã hóa không hỗ trợ cỡ này mà không có ffmpeg: báo rõ
  await page.evaluate(() => {
    window.VideoEncoder = class { static isConfigSupported(config) { return Promise.resolve({ supported: config.codec.indexOf('avc1') !== 0 }); } };
    window.__calls = [];
  });
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  await page.waitForTimeout(500);
  check('MP4 H.264: không có bộ mã hóa H.264 ở cỡ này (và không có ffmpeg) thì báo rõ, không lưu file',
    (await statusText()).includes('không mã hóa được H.264') && !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'));
  // Máy chỉ mã hóa H.264 tới 1920 px: chọn Rất cao thì lỗi nêu đúng cỡ bị từ chối và gợi ý các mức dùng được, KHÔNG tự đổi mức
  await page.evaluate(() => {
    window.VideoEncoder = class { static isConfigSupported(config) { return Promise.resolve({ supported: config.codec.indexOf('avc1') !== 0 || config.width <= 1920 }); } };
    window.VGD.__setExport({ quality: 'ultra' });
    window.__calls = [];
  });
  await page.evaluate(() => window.VGD.onVideo({ format: 'mp4' }));
  await page.waitForTimeout(500);
  const ultraMsg = await statusText();
  check('MP4 H.264 (Rất cao bị từ chối): lỗi nêu đúng cỡ 2560 × 1440 và 60 khung/giây, gợi ý Cao và Chuẩn, không gợi ý Rất cao, không lưu file',
    ultraMsg.includes('2560 × 1440, 60 khung/giây') && ultraMsg.includes('Cao · 1080p 60 khung') && ultraMsg.includes('Chuẩn · 1080p') && !ultraMsg.includes('Rất cao ·') &&
    !(await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video'), ultraMsg);
  check('MP4 H.264 (Rất cao bị từ chối): không tự đổi mức Chất lượng', (await page.locator('#quality').inputValue()) === 'ultra');
  await page.evaluate(() => { window.VGD.__setExport({ quality: 'custom', custom: { width: 1280, fps: 60, mbps: 4 } }); });
  // Bộ mã hóa báo "hỗ trợ" nhưng lúc mã hóa thật lại Encoding error (máy thật hay gặp với bộ mã hóa phần cứng): thử cách khác rồi mới báo lỗi
  const installFlaky = (mode) => page.evaluate((mode) => {
    const Real = window.__realVideoEncoder;
    window.__encAttempts = [];
    window.VideoEncoder = class {
      static isConfigSupported(config) { return Real.isConfigSupported(config); }
      constructor(init) { this.init = init; this.real = new Real(init); this.bad = false; this.errored = false; }
      configure(config) {
        window.__encAttempts.push(config.hardwareAcceleration || 'default');
        this.bad = mode === 'level31' ? /1F$/.test(config.codec) : !(config.hardwareAcceleration === 'prefer-software' && mode === 'software');
        if (!this.bad) this.real.configure(config);
      }
      encode(frame, options) {
        if (!this.bad) return this.real.encode(frame, options);
        if (!this.errored) { this.errored = true; setTimeout(() => this.init.error(new DOMException('Encoding error', 'EncodingError')), 0); }
      }
      flush() { return this.bad ? Promise.resolve() : this.real.flush(); }
      close() { try { this.real.close(); } catch (e) { /* đã đóng */ } }
      get encodeQueueSize() { return this.bad ? 0 : this.real.encodeQueueSize; }
    };
  }, mode);
  await installFlaky('software');
  const flaky = await runMp4(30, 568);
  const attempts = await page.evaluate(() => window.__encAttempts);
  check('MP4 H.264: các mức bộ mã hóa mặc định đều báo Encoding error thì tự thử bộ mã hóa phần mềm (cách cuối) và xuất được file', !!flaky && attempts[0] === 'default' && attempts[attempts.length - 1] === 'prefer-software' && attempts.length === 5 && (await page.evaluate(() => window.VGD.__debug().videoRun)).frames === (await page.evaluate(() => window.VGD.__debug().videoRun)).total, JSON.stringify(attempts));
  await installFlaky('none');
  const hopeless = await runMp4(30, 568);
  check('MP4 H.264: mọi cách đều Encoding error thì báo lỗi kèm số cách đã thử và hướng dẫn, không lưu file, nút Hủy ẩn',
    !hopeless && (await statusText()).includes('Encoding error') && (await statusText()).includes('đã thử 6') && (await statusText()).includes('WebM') && await page.locator('#video-cancel').isHidden());
  // Máy báo Encoding error ở mức H.264 3.1 (khung 1280 × 720 / 30 chạm đúng giới hạn mức 3.1) nhưng chạy tốt từ mức 4.0: thử mức 4.0 trước nên xuất được ngay lần đầu
  await installFlaky('level31');
  const level31 = await runMp4(30, 1280);
  const level31Run = await page.evaluate(() => window.VGD.__debug().videoRun);
  check('MP4 H.264 720p: mức 3.1 hỏng nhưng mức 4.0 chạy được thì xuất được ngay lần đầu, dùng mức 4.0 (avc1.42E028), chỉ một cách mã hóa',
    !!level31 && level31Run.codec === 'avc1.42E028' && (await page.evaluate(() => window.__encAttempts)).length === 1, JSON.stringify(level31Run));
  await page.evaluate(() => { window.VideoEncoder = undefined; window.VGD.__probeH264(); window.VGD.__setExport({ aspect: '16:9', quality: 'fast', frame: true }); });
  await page.waitForTimeout(200);
  await loadOrdering();

  // ---- Tốc độ lắp ráp (nút Phát lắp ráp, video) và công tắc mũi tên ----
  const openOptions = async () => {
    await page.evaluate(() => { document.getElementById('options-box').open = true; });
    await page.waitForTimeout(200);
  };
  const timingNow = () => page.evaluate(() => window.VGD.__debug().timing);
  const sumText = () => page.locator('#t-summary').textContent();
  await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9', quality: 'fast', timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 2 }, arrows: true }));
  await loadOrdering();
  await openOptions();
  let tm0 = await timingNow();
  check('tốc độ: mặc định giữ như các bản trước (bay 0,7 giây, bước sau cách 0,35 giây, giữ hình cuối 2 giây, chồng lên nhau)',
    tm0.fly === 0.7 && tm0.stagger === 0.35 && tm0.hold === 2 && (await page.locator('#t-mode').inputValue()) === 'overlap');
  check('tốc độ: các ô hiện đúng số (dấu phẩy) và nhãn "Bước sau bắt đầu sau"',
    (await page.locator('#t-fly').inputValue()) === '0,7' && (await page.locator('#t-gap').inputValue()) === '0,35' && (await page.locator('#t-hold').inputValue()) === '2' &&
    (await page.locator('#t-gap-label').textContent()).includes('Bước sau bắt đầu sau'));
  check('tốc độ: dòng tổng thời lượng (3 bước, chồng lên nhau): phát 1,4 giây, video 3,4 giây', (await sumText()).includes('3 bước') && (await sumText()).includes('phát lắp ráp 1,4 giây') && (await sumText()).includes('video 3,4 giây'));
  await page.selectOption('#t-mode', 'sequence');
  await page.locator('#t-fly').fill('0,5');
  await page.locator('#t-fly').press('Tab');
  await page.locator('#t-gap').fill('1');
  await page.locator('#t-gap').press('Tab');
  await page.locator('#t-hold').fill('1.5');
  await page.locator('#t-hold').press('Tab');
  tm0 = await timingNow();
  check('tốc độ: nối tiếp, bay 0,5 (nhập bằng dấu phẩy), nghỉ 1, giữ 1,5 → bước sau bắt đầu cách 1,5 giây', tm0.fly === 0.5 && tm0.stagger === 1.5 && tm0.hold === 1.5);
  check('tốc độ: nhãn đổi thành "Nghỉ giữa hai bước"', (await page.locator('#t-gap-label').textContent()).includes('Nghỉ giữa hai bước'));
  check('tốc độ: tổng thời lượng nối tiếp = 2 × 1,5 + 0,5 = 3,5 giây phát, 5 giây video', (await sumText()).includes('phát lắp ráp 3,5 giây') && (await sumText()).includes('video 5 giây'));
  await page.locator('#t-fly').fill('abc');
  await page.locator('#t-fly').press('Tab');
  check('tốc độ: nhập chữ thì trả lại giá trị cũ', (await page.locator('#t-fly').inputValue()) === '0,5' && (await timingNow()).fly === 0.5);
  await page.locator('#t-fly').fill('99');
  await page.locator('#t-fly').press('Tab');
  await page.locator('#t-hold').fill('0');
  await page.locator('#t-hold').press('Tab');
  tm0 = await timingNow();
  check('tốc độ: giới hạn bay tối đa 10 giây, giữ hình cuối được đặt 0', tm0.fly === 10 && tm0.hold === 0);
  await page.locator('#t-fly').fill('0');
  await page.locator('#t-fly').press('Tab');
  check('tốc độ: bay tối thiểu 0,2 giây (không cho 0)', (await timingNow()).fly === 0.2);
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await openOptions();
  tm0 = await timingNow();
  check('tốc độ: nhớ cài đặt sau khi mở lại (nối tiếp, bay 0,2, nghỉ 1, giữ 0)', tm0.fly === 0.2 && tm0.stagger === 1.2 && tm0.hold === 0 && (await page.locator('#t-mode').inputValue()) === 'sequence');

  // Phát lắp ráp theo tốc độ đã đặt
  const timePlay = () => page.evaluate(() => new Promise((resolve) => {
    window.VGD.reset();
    const t0 = performance.now();
    window.VGD.play();
    const tick = () => { if (!window.VGD.__debug().playing) resolve((performance.now() - t0) / 1000); else requestAnimationFrame(tick); };
    requestAnimationFrame(tick);
  }));
  await page.evaluate(() => window.VGD.__setExport({ timing: { mode: 'overlap', fly: 0.3, gap: 0.1, hold: 0 } }));
  let took = await timePlay();
  check('phát lắp ráp: nhanh (bay 0,3, cách 0,1) kéo dài khoảng 0,5 giây (đo ' + took.toFixed(2) + ')', took > 0.4 && took < 1.1);
  await page.evaluate(() => window.VGD.__setExport({ timing: { mode: 'sequence', fly: 0.5, gap: 1, hold: 0 } }));
  took = await timePlay();
  check('phát lắp ráp: nối tiếp (bay 0,5, nghỉ 1) kéo dài khoảng 3,5 giây (đo ' + took.toFixed(2) + ')', took > 3.3 && took < 4.3);
  // Nối tiếp: lúc 1,0 giây bước 1 đã vào chỗ, bước 2 chưa bắt đầu bay (còn tách hết)
  await page.evaluate(() => window.VGD.reset());
  const basePos = await page.evaluate(() => window.VGD.__debug().positions);
  const midPos = await page.evaluate(() => new Promise((resolve) => {
    window.VGD.play();
    setTimeout(() => resolve(window.VGD.__debug().positions), 1000);
  }));
  const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
  check('phát lắp ráp: nối tiếp, lúc 1 giây Đáy (bước 1) đã vào chỗ, Hông (bước 2) chưa nhúc nhích', dist(midPos[0], basePos[0]) < 2 && dist(midPos[1], basePos[1]) > 10);
  await page.evaluate(() => window.VGD.reset());
  await page.evaluate(() => window.VGD.__setExport({ timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 2 } }));
  const overlapMid = await page.evaluate(() => new Promise((resolve) => {
    window.VGD.play();
    setTimeout(() => resolve(window.VGD.__debug().positions), 500);
  }));
  check('phát lắp ráp: chồng lên nhau, lúc 0,5 giây bước 2 đã bắt đầu bay (khác vị trí tách hết)', dist(overlapMid[1], midPos[1]) > 1);
  await page.evaluate(() => window.VGD.reset());

  // Mũi tên khi phát lắp ráp, ảnh theo bước và video
  const arrowsDuringPlay = () => page.evaluate(() => new Promise((resolve) => {
    window.VGD.reset();
    let most = 0;
    window.VGD.play();
    const t0 = performance.now();
    const tick = () => {
      most = Math.max(most, window.VGD.__debug().arrows);
      if (!window.VGD.__debug().playing) resolve({ most, after: window.VGD.__debug().arrows });
      else requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  }));
  await page.evaluate(() => window.VGD.__setExport({ arrows: true, timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 0 } }));
  let ar = await arrowsDuringPlay();
  check('mũi tên: bật thì có mũi tên khi phát lắp ráp, hết phát thì không còn mũi tên nào', ar.most >= 1 && ar.after === 0);
  await page.locator('#arrows-switch').click();
  check('mũi tên: tắt công tắc thì aria-checked = false', (await page.locator('#arrows-switch').getAttribute('aria-checked')) === 'false');
  ar = await arrowsDuringPlay();
  check('mũi tên: tắt thì phát lắp ráp không có mũi tên nào', ar.most === 0 && ar.after === 0);
  await page.locator('#arrows-label').click();
  check('mũi tên: bấm chữ bật lại', (await page.locator('#arrows-switch').getAttribute('aria-checked')) === 'true');
  // Tắt giữa chừng thì mũi tên biến mất ngay
  await page.evaluate(() => window.VGD.__setExport({ timing: { mode: 'sequence', fly: 2, gap: 1, hold: 0 } }));
  await page.evaluate(() => { window.VGD.reset(); window.VGD.play(); });
  await page.waitForTimeout(400);
  const midOn = await page.evaluate(() => window.VGD.__debug().arrows);
  await page.locator('#arrows-switch').click();
  await page.waitForTimeout(200);
  const midOff = await page.evaluate(() => window.VGD.__debug().arrows);
  check('mũi tên: đang phát mà tắt công tắc thì mũi tên biến mất ngay (trước ' + midOn + ', sau ' + midOff + ')', midOn >= 1 && midOff === 0);
  await page.evaluate(() => { window.VGD.reset(); window.VGD.__setExport({ arrows: true, timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 2 } }); });
  await page.waitForTimeout(100);

  // Ảnh theo bước: mũi tên theo công tắc
  const stepArrows = async () => {
    await page.evaluate(() => window.VGD.onExport({ format: 'png' }));
    return page.evaluate(() => window.VGD.__debug().exportLog.map((e) => [e.key, e.arrows]));
  };
  await page.locator('#explode').fill('100');
  let sa = await stepArrows();
  check('mũi tên: bật thì ảnh theo bước có mũi tên, ảnh tổng quan và ảnh theo cụm không có',
    sa.filter(([k]) => k.startsWith('buoc-')).length === 3 && sa.filter(([k]) => k.startsWith('buoc-')).every(([, n]) => n >= 1) && sa.filter(([k]) => !k.startsWith('buoc-')).every(([, n]) => n === 0));
  await page.evaluate(() => window.VGD.__setExport({ arrows: false }));
  sa = await stepArrows();
  check('mũi tên: tắt thì ảnh theo bước không có mũi tên', sa.length > 0 && sa.every(([, n]) => n === 0));
  await page.locator('#explode').fill('0');

  // Video (quay thời gian thực giả lập): mũi tên theo công tắc
  await page.evaluate(() => {
    window.VideoEncoder = undefined;
    window.MediaRecorder = class {
      constructor() {}
      start() {}
      stop() { this.ondataavailable({ data: new Blob(['x'], { type: 'video/webm' }) }); this.onstop(); }
      static isTypeSupported(type) { return type.indexOf('video/webm') === 0; }
    };
    HTMLCanvasElement.prototype.captureStream = function () { return {}; };
    window.VGD.__refreshVideoFormats();
  });
  const videoArrows = async (on) => {
    await page.evaluate((v) => window.VGD.__setExport({ arrows: v, quality: 'fast', timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 0.5 } }), on);
    await loadOrdering();
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
    let most = 0;
    for (let i = 0; i < 100; i++) {
      await page.waitForTimeout(80);
      const d = await page.evaluate(() => window.VGD.__debug().lastDraw);
      if (d && d.context === 'video') most = Math.max(most, d.arrows);
      if ((await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video')) break;
    }
    return most;
  };
  check('video: không có mũi tên chiều lắp dù công tắc mũi tên đang bật (chủ dự án muốn video không có chữ và mũi tên)', (await videoArrows(true)) === 0);
  check('video: công tắc mũi tên tắt thì vẫn không có mũi tên', (await videoArrows(false)) === 0);
  await page.evaluate(() => window.VGD.__setExport({ arrows: true }));
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  await openOptions();
  await page.locator('#arrows-switch').click();
  await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
  await page.reload();
  await loadOrdering();
  check('mũi tên: nhớ trạng thái tắt sau khi mở lại', (await page.locator('#arrows-switch').getAttribute('aria-checked')) === 'false' && (await page.evaluate(() => window.VGD.__debug().appearance.palette)) !== undefined);
  await page.evaluate(() => window.VGD.__setExport({ arrows: true }));

  // Video dựng từng khung theo tốc độ đã đặt: số khung = thời lượng × khung/giây
  await page.evaluate(() => { window.VideoEncoder = window.__realVideoEncoder; });
  await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9', quality: 'custom', custom: { width: 568, fps: 30, mbps: 2 }, timing: { mode: 'sequence', fly: 0.5, gap: 0.5, hold: 1 } }));
  await loadOrdering();
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  let tcall = null;
  for (let i = 0; i < 300 && !tcall; i++) {
    await page.waitForTimeout(200);
    tcall = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
  }
  let trun = await page.evaluate(() => window.VGD.__debug().videoRun);
  check('video: nối tiếp (bay 0,5, nghỉ 0,5, giữ 1) với 3 bước dài 2 × 1 + 0,5 + 1 = 3,5 giây = 105 khung ở 30 khung/giây (có ' + (trun && trun.total) + ')', !!tcall && !!trun && trun.total === 105 && trun.chunks === 105);
  await page.evaluate(() => window.VGD.__setExport({ timing: { mode: 'overlap', fly: 0.4, gap: 0.2, hold: 0 } }));
  await page.evaluate(() => { window.__calls = []; });
  await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
  tcall = null;
  for (let i = 0; i < 300 && !tcall; i++) {
    await page.waitForTimeout(200);
    tcall = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
  }
  trun = await page.evaluate(() => window.VGD.__debug().videoRun);
  check('video: chồng lên nhau (bay 0,4, cách 0,2, giữ 0) với 3 bước dài 2 × 0,2 + 0,4 = 0,8 giây = 24 khung (có ' + (trun && trun.total) + ')', !!tcall && !!trun && trun.total === 24 && trun.chunks === 24);
  await page.evaluate(() => { window.VideoEncoder = undefined; window.VGD.__setExport({ aspect: '16:9', quality: 'fast', arrows: true, timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 2 } }); });
  await loadOrdering();

  // ---- Khung 3D đổi cỡ (mở / đóng Tùy chọn xuất, cửa sổ nhỏ sang lớn): bộ vẽ phải theo, hình không bị kéo giãn ----
  await page.evaluate(() => window.VGD.__setExport({ aspect: '16:9', frame: true, quality: 'fast' }));
  await page.setViewportSize({ width: 800, height: 640 });
  await loadOrdering();
  await page.waitForTimeout(250);
  const bufferState = () => page.evaluate(() => {
    const c = document.getElementById('view');
    const st = document.querySelector('.view-stage');
    const ratio = window.devicePixelRatio || 1;
    return { bw: c.width, bh: c.height, cw: Math.round(c.clientWidth * Math.min(ratio, 2)), ch: Math.round(c.clientHeight * Math.min(ratio, 2)), sw: st.clientWidth, sh: st.clientHeight };
  });
  const bufferOk = (b) => Math.abs(b.bw - b.cw) <= 1 && Math.abs(b.bh - b.ch) <= 1;
  let bs = await bufferState();
  check('khung 3D: cửa sổ nhỏ (800 × 640) bộ vẽ khớp cỡ khung', bufferOk(bs));
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.waitForTimeout(250);
  const bigBuffer = await bufferState();
  check('khung 3D: chuyển từ cửa sổ nhỏ sang lớn (1280 × 800) bộ vẽ khớp cỡ khung mới', bufferOk(bigBuffer) && bigBuffer.sw > bs.sw);
  await page.evaluate(() => { document.getElementById('options-box').open = true; });
  await page.waitForTimeout(300);
  bs = await bufferState();
  check('khung 3D: mở Tùy chọn xuất (cột thuộc tính riêng) không làm khung 3D bị kéo giãn: bộ vẽ khớp cỡ khung (' + bs.bh + ' / ' + bs.ch + ')', bufferOk(bs));
  const centerGap = await page.evaluate(() => {
    const parts = window.VGD.__debug().screen;
    const box = document.getElementById('view').getBoundingClientRect();
    const f = document.getElementById('frame');
    const xs = parts.map((p) => p.x);
    const ys = parts.map((p) => p.y);
    const mid = [(Math.min(...xs) + Math.max(...xs)) / 2, (Math.min(...ys) + Math.max(...ys)) / 2];
    return { dx: Math.abs(mid[0] - (f.offsetLeft + f.offsetWidth / 2)), dy: Math.abs(mid[1] - (f.offsetTop + f.offsetHeight / 2)), fw: f.offsetWidth, fh: f.offsetHeight, bw: box.width, bh: box.height };
  });
  check('khung 3D: mở Tùy chọn xuất thì mô hình vẫn nằm giữa ô khung xuất (lệch ' + Math.round(centerGap.dx) + ' / ' + Math.round(centerGap.dy) + ' px)', centerGap.dx < centerGap.fw * 0.2 && centerGap.dy < centerGap.fh * 0.2);
  await page.evaluate(() => { document.getElementById('options-box').open = false; });
  await page.waitForTimeout(300);
  bs = await bufferState();
  check('khung 3D: đóng Tùy chọn xuất thì bộ vẽ lớn lại đúng cỡ khung', bufferOk(bs) && bs.sh >= bigBuffer.sh - 2);
  await page.setViewportSize({ width: 980, height: 760 });
  await page.waitForTimeout(250);

  {
  // ---- Timeline chuyển động (0.19.0-beta.2): dải ngang dưới cùng, kéo thả, thuộc tính, menu, lưu ----
  const tlState = () => page.evaluate(() => window.VGD.__timeline());
  const tlSegs = async () => (await tlState()).segments;
  const tlBlock = (id) => page.locator('.tl-seg[data-id="' + id + '"]');
  const tlStatus = () => page.locator('#status').textContent();
  const timelineNodes = [
    { key: 61, name: 'Đáy', count: 1, ids: [61], order: 1, mixed: false, number: 1, children: [] },
    { key: 62, name: 'Hông', count: 1, ids: [62], order: 3, mixed: false, number: 2, children: [] },
    { key: 63, name: 'Nóc', count: 1, ids: [63], order: 2, mixed: false, number: 3, children: [] }
  ];
  const seeded = [
    { id: 's1', name: 'Đáy tủ', start: 0, duration: 3, members: [61], lane: 0 },
    { id: 's2', name: 'Hông', start: 4, duration: 3, members: [62], lane: 0 },
    { id: 's3', name: 'Nóc', start: 0, duration: 3, members: [63, 'g9001-9002'], lane: 1 }
  ];
  const loadTimeline = async (payload) => {
    await page.evaluate((d) => window.VGD.onTree({ nodes: d }), timelineNodes);
    await page.evaluate(() => window.VGD.onScene({ truncated: false, parts: [] }));
    await page.evaluate((p) => window.VGD.onSegments(p), payload);
    await page.waitForTimeout(120);
  };
  await loadTimeline({ segments: seeded, stored: true, missing: 0 });
  check('timeline: hiện đúng số segment và số làn từ dữ liệu trong model', (await page.locator('.tl-seg').count()) === 3 && (await page.locator('.tl-lane').count()) === 3);
  check('timeline: segment hiện đúng tên và vị trí (Đáy tủ bắt đầu 0 giây, dài 3 giây)', (await tlBlock('s1').textContent()).includes('Đáy tủ') && Math.abs((await tlBlock('s1').boundingBox()).width - 120) < 2);
  check('timeline: chưa có thay đổi thì Lưu bị khóa và thông tin ghi 3 segment', (await page.locator('#tl-save').isDisabled()) && (await page.locator('#tl-info').textContent()).startsWith('3 segment'));
  check('timeline: dữ liệu đã lưu thì không đánh dấu thay đổi', !(await tlState()).dirty);

  // Chọn món mới (nạp lại cây và segment): timeline của món cũ không được còn lại (đang tua, đang chọn, lịch sử sửa)
  await page.locator('#tl-ruler').click({ position: { x: 100, y: 8 } });
  await tlBlock('s1').click();
  await page.locator('#tl-add').click();
  const oldItem = await tlState();
  check('chọn món mới (chuẩn bị): timeline đang tua, có segment được chọn và lịch sử sửa', oldItem.clock.active && oldItem.selected !== null && oldItem.undo > 0, JSON.stringify([oldItem.clock, oldItem.selected, oldItem.undo]));
  await loadTimeline({ segments: [{ id: 'n1', name: 'Món mới', start: 0, duration: 2, members: [61], lane: 0 }], stored: true, missing: 0 });
  const newItem = await tlState();
  check('chọn món mới: ngừng tua, bỏ chọn, xóa lịch sử sửa và dấu chưa lưu của món cũ', !newItem.clock.active && !newItem.clock.running && newItem.selected === null && newItem.undo === 0 && !newItem.dirty, JSON.stringify([newItem.clock, newItem.selected, newItem.undo, newItem.dirty]));
  check('chọn món mới: timeline chỉ còn segment của món mới', (await page.locator('.tl-seg').count()) === 1 && (await tlBlock('n1').count()) === 1);
  await loadTimeline({ segments: seeded, stored: true, missing: 0 });

  // Chưa có dữ liệu trong model: tạo segment từ các bước hiện có, mỗi bước một làn, và chưa lưu
  await loadTimeline({ segments: [], stored: false, missing: 0 });
  const migrated = await tlSegs();
  check('timeline: chưa có dữ liệu thì tạo segment từ 3 bước hiện có, mỗi bước một làn', migrated.length === 3 && migrated.map((s) => s.lane).join(',') === '0,1,2');
  check('timeline: segment tạo từ bước chưa được lưu (Lưu bật, báo có thay đổi)', !(await page.locator('#tl-save').isDisabled()) && (await page.locator('#tl-info').textContent()).includes('chưa lưu'));
  check('timeline: cấu kiện của bước 2 nằm trong segment làn 2', JSON.stringify(migrated[1].members) === '[62]' || JSON.stringify(migrated[1].members) === '[63]');

  // Làm mới khi còn thay đổi chưa lưu: báo rõ là sẽ bỏ thay đổi
  await page.locator('#tl-add').click();
  await page.evaluate((p) => window.VGD.onSegments(p), { segments: seeded, stored: true, missing: 0 });
  check('timeline: làm mới khi còn thay đổi chưa lưu thì báo là bỏ thay đổi', (await tlStatus()).includes('bỏ các thay đổi chuyển động chưa lưu'));
  await page.locator('#tl-add').click();
  await page.evaluate((p) => window.VGD.onSegments(p), { segments: seeded, stored: true, missing: 2 });
  check('timeline: làm mới khi chưa lưu và có cấu kiện mất thì báo cả hai (không che nhau)', (await tlStatus()).includes('bỏ các thay đổi') && (await tlStatus()).includes('Bỏ qua 2 cấu kiện'));
  // Dữ liệu cũ bị hỏng: không cho lưu đè
  await page.evaluate(() => window.VGD.onSegmentsError({ message: 'Dữ liệu chuyển động trong model bị hỏng.' }));
  check('timeline: dữ liệu hỏng thì báo lỗi, khóa Lưu, không xóa dữ liệu trong bộ nhớ', (await tlStatus()).includes('bị hỏng') && (await page.locator('#tl-save').isDisabled()) && (await tlState()).blocked);
  await loadTimeline({ segments: seeded, stored: true, missing: 2 });
  check('timeline: cấu kiện không còn trong model được báo đúng số', (await tlStatus()).includes('Bỏ qua 2 cấu kiện'));

  // Thêm, chọn, đổi tên, thuộc tính
  await page.locator('#tl-add').click();
  const afterAdd = await tlSegs();
  check('timeline: nút + Segment thêm một segment mới ở cuối và chọn nó', afterAdd.length === 4 && (await tlState()).selected === afterAdd[3].id);
  await page.locator('#tl-name').fill('Cửa đi');
  await page.locator('#tl-name').press('Tab');
  check('timeline: đổi tên ở thuộc tính thì tên trên dải đổi theo', (await tlBlock(afterAdd[3].id).textContent()).includes('Cửa đi'));
  await page.locator('#tl-duration').fill('2,5');
  await page.locator('#tl-duration').press('Tab');
  check('timeline: nhập thời lượng bằng dấu phẩy (2,5 giây)', (await tlSegs()).find((x) => x.id === afterAdd[3].id).duration === 2.5);
  await page.locator('#tl-duration').fill('abc');
  await page.locator('#tl-duration').press('Tab');
  check('timeline: nhập chữ vào thời lượng thì báo lỗi và trả lại giá trị cũ', (await tlStatus()).includes('0,2') && (await page.locator('#tl-duration').inputValue()) === '2.5');

  // Kéo thả: dời sang làn 2 và sang phải 2 giây (cùng dải, không chồng)
  await tlBlock('s1').scrollIntoViewIfNeeded();
  const box1 = await tlBlock('s1').boundingBox();
  await page.mouse.move(box1.x + 30, box1.y + 12);
  await page.mouse.down();
  await page.mouse.move(box1.x + 30 + 40, box1.y + 12 + 34, { steps: 4 });
  await page.mouse.move(box1.x + 30 + 80, box1.y + 12 + 68, { steps: 4 });
  await page.mouse.up();
  await page.waitForTimeout(80);
  const moved = (await tlSegs()).find((x) => x.id === 's1');
  check('timeline: kéo segment sang phải 2 giây và xuống 2 làn thì thời điểm 2 giây, làn 3 (làn 2 đang có Nóc)', Math.abs(moved.start - 2) < 0.11 && moved.lane === 2, JSON.stringify(moved));

  // Kéo dài: mép phải của Nóc từ 3 giây lên 4,5 giây (làn của Nóc không có segment nào khác)
  const gripNoc = await page.locator('.tl-seg[data-id="s3"] .tl-grip').boundingBox();
  await page.mouse.move(gripNoc.x + 3, gripNoc.y + 10);
  await page.mouse.down();
  await page.mouse.move(gripNoc.x + 3 + 60, gripNoc.y + 10, { steps: 4 });
  await page.mouse.up();
  await page.waitForTimeout(80);
  check('timeline: kéo mép phải để dài thêm 1,5 giây (từ 3 lên 4,5 giây)', Math.abs((await tlSegs()).find((x) => x.id === 's3').duration - 4.5) < 0.11);
  // Kéo dài Hông (làn 0, từ 4 giây) lên 4,5 giây: chồng lên Cửa đi (từ 7 giây) nên bị từ chối, giữ nguyên
  const gripHong = await page.locator('.tl-seg[data-id="s2"] .tl-grip').boundingBox();
  await page.mouse.move(gripHong.x + 3, gripHong.y + 10);
  await page.mouse.down();
  await page.mouse.move(gripHong.x + 3 + 120, gripHong.y + 10, { steps: 4 });
  await page.mouse.up();
  await page.waitForTimeout(80);
  check('timeline: kéo dài trùng segment sau trên cùng làn thì bị từ chối, báo lý do, thời lượng giữ nguyên',
    (await tlStatus()).includes('trùng') && Math.abs((await tlSegs()).find((x) => x.id === 's2').duration - 3) < 0.01);

  // Chồng lên nhau trên cùng làn: bị từ chối, giữ nguyên
  await page.evaluate(() => { window.VGD.onSegments({ segments: [
    { id: 'a', name: 'A', start: 0, duration: 3, members: [61], lane: 0 },
    { id: 'b', name: 'B', start: 5, duration: 3, members: [62], lane: 0 }], stored: true, missing: 0 }); });
  await page.waitForTimeout(80);
  const boxA = await tlBlock('a').boundingBox();
  await page.mouse.move(boxA.x + 20, boxA.y + 12);
  await page.mouse.down();
  await page.mouse.move(boxA.x + 20 + 120, boxA.y + 12, { steps: 4 });
  await page.mouse.up();
  await page.waitForTimeout(80);
  check('timeline: kéo chồng lên segment khác cùng làn thì bị từ chối, báo lý do, vị trí không đổi', (await tlStatus()).includes('trùng') && Math.abs((await tlSegs()).find((x) => x.id === 'a').start) < 0.01);

  // Nhân bản, cắt, dán, xóa, hoàn tác
  await loadTimeline({ segments: seeded, stored: true, missing: 0 });
  await tlBlock('s1').click();
  await segKey('Control+d');
  const dup = (await tlSegs()).filter((x) => x.name === 'Đáy tủ (2)');
  check('timeline: Ctrl + D nhân bản, đặt bản sao ngay sau các segment của làn 0 (không chồng)', dup.length === 1 && dup[0].start === 7 && dup[0].lane === 0);
  await tlBlock('s1').click();
  await segKey('Delete');
  check('timeline: xóa segment đang chọn; Hoàn tác lấy lại', !(await tlSegs()).some((x) => x.id === 's1') && !(await page.locator('#tl-undo').isDisabled()));
  await page.locator('#tl-undo').click();
  check('timeline: Hoàn tác trả lại segment đã xóa', (await tlSegs()).some((x) => x.id === 's1'));
  await tlBlock('s2').click();
  await segKey('Control+x');
  check('timeline: Ctrl + X cắt segment thì biến khỏi dải và có trong bộ nhớ tạm', !(await tlSegs()).some((x) => x.id === 's2') && (await page.evaluate(() => (window.VGD.__timeline().clipboard || []).length)) === 1);
  await tlBlock('s1').click();
  await segKey('Control+v');
  const pasted = (await tlSegs()).find((x) => x.name === 'Hông' && x.id !== 's2');
  check('timeline: Ctrl + V dán, đặt bản sao cuối làn đang chọn và giữ cấu kiện', pasted && pasted.members[0] === 62 && pasted.lane === 0);

  // Menu chuột phải
  await loadTimeline({ segments: seeded, stored: true, missing: 0 });
  await tlBlock('s3').click({ button: 'right' });
  check('timeline: chuột phải lên segment mở menu có Đổi tên, Xem riêng, Sao chép, Cắt, Dán, Nhân bản, Xóa (kèm phím tắt)', !(await page.locator('#tl-menu').isHidden()) && (await page.locator('#tl-menu button').count()) === 7 && (await page.locator('#tl-menu kbd').count()) === 5);
  await page.locator('#tl-menu button[data-act="del"]').click();
  check('timeline: menu Xóa xóa segment và đóng menu', !(await tlSegs()).some((x) => x.id === 's3') && (await page.locator('#tl-menu').isHidden()));
  check('dải timeline gọn như D5: không còn nút Sao chép, Cắt, Dán, Nhân bản, Solo, Xóa; còn + Segment, Hoàn tác, Lưu', await page.evaluate(() => ['tl-copy', 'tl-cut', 'tl-paste', 'tl-dup', 'tl-solo', 'tl-del'].every((id) => document.getElementById(id).offsetParent === null) && ['tl-add', 'tl-undo', 'tl-save'].every((id) => document.getElementById(id).offsetParent !== null)));
  await segKey('Control+z');
  check('phím tắt: Ctrl + Z hoàn tác (lấy lại segment vừa xóa)', (await tlSegs()).some((x) => x.id === 's3'));
  await tlBlock('s1').click();
  await segKey('Control+c');
  const lanesRect = await page.locator('#tl-lanes').boundingBox();
  const rowH = await page.evaluate(() => document.querySelector('#tl-lanes .tl-lane').getBoundingClientRect().height);
  await page.mouse.click(lanesRect.x + lanesRect.width - 30, lanesRect.y + rowH * 1.5, { button: 'right' });
  const emptyMenu = await page.locator('#tl-menu button').evaluateAll((els) => els.filter((b) => !b.disabled).map((b) => b.dataset.act));
  check('chuột phải chỗ trống: menu chỉ bật Dán', !(await page.locator('#tl-menu').isHidden()) && emptyMenu.join() === 'paste', emptyMenu.join());
  const beforePaste = (await tlSegs()).length;
  await page.locator('#tl-menu button[data-act="paste"]').click();
  const pastedEmpty = (await tlSegs()).filter((x) => x.members[0] === 61 && x.id !== 's1');
  check('chuột phải chỗ trống: Dán đặt bản sao vào đúng làn được bấm (làn 2)', (await tlSegs()).length === beforePaste + 1 && pastedEmpty.length === 1 && pastedEmpty[0].lane === 1, JSON.stringify(pastedEmpty));
  await segKey('Control+z');
  await page.mouse.click(lanesRect.x + lanesRect.width - 30, lanesRect.y + rowH * 1.5);
  await segKey('Delete');
  check('phím tắt: không chọn segment nào thì Delete không xóa gì', (await tlSegs()).length === beforePaste);

  // Cấu kiện trong segment: nhiều segment có thể chứa cùng một cấu kiện; nhóm ngoài phạm vi được giữ
  await tlBlock('s1').click();
  const cbox = page.locator('#tl-members input[type=checkbox]');
  await cbox.nth(1).check();
  const withHong = (await tlSegs()).find((x) => x.id === 's1');
  check('timeline: tick thêm Hông vào Đáy tủ thì một cấu kiện nằm trong hai segment; nhóm ngoài phạm vi được giữ', withHong.members.includes(62) && withHong.members.includes(61));
  await loadTimeline({ segments: [{ id: 'x', name: 'X', start: 0, duration: 2, members: ['g9003'], lane: 0 }], stored: true, missing: 0 });
  await tlBlock('x').click();
  check('timeline: nhóm ngoài phạm vi hiện dòng "giữ nguyên" và không mất khi sửa', (await page.locator('#tl-members').textContent()).includes('giữ nguyên'));

  // Lưu: chỉ khi bấm, gửi đúng dữ liệu, sau đó hết đánh dấu thay đổi
  await loadTimeline({ segments: seeded, stored: true, missing: 0 });
  await page.evaluate(() => { window.__calls = []; });
  await page.locator('#tl-add').click();
  check('timeline: có thay đổi thì Lưu bật', !(await page.locator('#tl-save').isDisabled()));
  await page.locator('#tl-save').click();
  const saved = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_segments');
  check('timeline: bấm Lưu gửi đúng danh sách segment về Ruby', !!saved && JSON.parse(saved.args[0]).segments.length === 4);
  check('timeline: sau khi lưu không còn đánh dấu thay đổi và Lưu bị khóa', !(await tlState()).dirty && (await page.locator('#tl-save').isDisabled()));
  await page.evaluate(() => window.VGD.onToast({ message: 'Đã lưu 4 segment chuyển động. Dùng Ctrl+Z để hoàn tác.' }));
  check('timeline: thông báo lưu hiện ở ô trạng thái', (await tlStatus()).includes('Đã lưu 4 segment'));
  // Báo Ruby phần chưa lưu (để hỏi khi đóng hộp thoại): chỉ khi người dùng có sửa
  const lastUnsaved = async () => { const list = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'unsaved'); return list.length ? JSON.parse(list[list.length - 1].args[0]) : null; };
  await page.evaluate(() => { window.__calls = []; });
  await page.locator('#tl-add').click();
  await page.waitForTimeout(450);
  const un1 = await lastUnsaved();
  check('chưa lưu: sửa timeline thì báo Ruby danh sách segment chưa lưu', !!un1 && Array.isArray(un1.segments) && un1.segments.length === 5 && un1.scenes === null, JSON.stringify(un1 && un1.segments && un1.segments.length));
  await page.locator('#tl-save').click();
  await page.waitForTimeout(450);
  const un2 = await lastUnsaved();
  check('chưa lưu: bấm Lưu xong thì báo không còn gì chưa lưu', !!un2 && un2.segments === null);
  await loadTimeline({ segments: [], stored: false, missing: 0 });
  await page.evaluate(() => { window.__calls = []; });
  await page.waitForTimeout(450);
  const un3 = await lastUnsaved();
  check('chưa lưu: segment tự tạo khi mở lần đầu (chưa sửa gì) không bị coi là chưa lưu', un3 === null || un3.segments === null, JSON.stringify(un3));

  // Bố cục: dải timeline nằm trọn trong cửa sổ, không tràn ngang trang
  await page.setViewportSize({ width: 800, height: 640 });
  await page.waitForTimeout(150);
  const tlLayout = await page.evaluate(() => {
    const t = document.getElementById('timeline').getBoundingClientRect();
    return { bottomOk: t.bottom <= innerHeight + 1, rightOk: t.right <= innerWidth + 1, overflowX: document.documentElement.scrollWidth > innerWidth + 1 };
  });
  check('timeline: ở 800 × 640 dải timeline nằm trọn trong cửa sổ, không tràn ngang', tlLayout.bottomOk && tlLayout.rightOk && !tlLayout.overflowX, JSON.stringify(tlLayout));
  await page.setViewportSize({ width: 980, height: 760 });

  }
  // ---- Phát theo timeline (0.19.0-beta.4): thanh phát, vạch chạy, tua, 3D theo segment ----
  {
    await page.setViewportSize({ width: 1040, height: 780 });
    await loadOrdering();
    const clockState = () => page.evaluate(() => window.VGD.__timeline().clock);
    const pose = () => page.evaluate(() => window.VGD.__pose());
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'pa', name: 'Đáy', start: 0, duration: 2, members: [61], lane: 0, interval: 1 },
      { id: 'pb', name: 'Hông và Nóc', start: 1, duration: 2, members: [62, 63], lane: 1, interval: 1 }] }));
    await page.waitForTimeout(150);
    check('phát: có segment thì nút Phát mở khóa', !(await page.locator('#play').isDisabled()));
    check('phát: thanh phát hiện thời gian hiện tại / tổng (0:00.0 / 0:03.0)', (await page.locator('#tp-time').textContent()) === '0:00.0 / 0:03.0');
    check('phát: chưa phát thì không có vạch chạy và 3D theo thanh Tách rời (mọi mảnh hiện, ở chỗ lắp)',
      (await page.locator('.tl-playhead').isHidden()) && (await pose()).every((p) => p.visible && p.offset < 0.01));

    await page.locator('#tp-start').click();
    let pz = await pose();
    check('tua về đầu: Đáy (segment bắt đầu ở 0) hiện ở vị trí tách, Hông và Nóc (chưa tới giờ) bị ẩn, mảnh ngoài segment vẫn hiện',
      pz[0].visible && pz[0].offset > 1 && !pz[1].visible && !pz[2].visible && pz[3].visible && pz[4].visible);
    check('tua về đầu: hiện vạch chạy ở đầu thước', (await page.locator('.tl-playhead').isVisible()) && (await clockState()).t === 0);

    await page.locator('#tl-ruler').click({ position: { x: 58 + 40, y: 8 } }); // 1 giây (lề 58 px, 40 px mỗi giây)
    const mid = await clockState();
    pz = await pose();
    check('bấm thước: tua tới 1 giây, đang tạm dừng', Math.abs(mid.t - 1) < 0.06 && !mid.running);
    check('tua 1 giây: Đáy đang bay (hiện, còn cách chỗ lắp), Hông và Nóc vừa bắt đầu',
      pz[0].visible && pz[0].offset > 1 && pz[1].visible && pz[2].visible);
    const vx = await page.locator('.tl-playhead').evaluate((el) => parseFloat(el.style.left));
    check('tua 1 giây: vạch chạy đúng vị trí trên thước (98 px)', Math.abs(vx - 98) < 3, String(vx));

    await page.locator('#tp-end').click();
    pz = await pose();
    check('tua về cuối: mọi mảnh hiện và về đúng chỗ lắp', pz.every((p) => p.visible && p.offset < 0.01));
    check('tua về cuối: thời gian 0:03.0 / 0:03.0', (await page.locator('#tp-time').textContent()) === '0:03.0 / 0:03.0');

    await page.locator('#play').click(); // đang ở cuối: phát lại từ đầu
    await page.waitForTimeout(500);
    let ck = await clockState();
    check('phát: từ cuối thì bắt đầu lại từ đầu, đồng hồ chạy', ck.running && ck.t > 0.2 && ck.t < 1.5, JSON.stringify(ck));
    check('phát: nút đổi thành Tạm dừng', (await page.locator('#play').getAttribute('aria-label')) === 'Tạm dừng');
    await page.locator('#play').click();
    ck = await clockState();
    const heldAt = ck.t;
    await page.waitForTimeout(300);
    check('tạm dừng: đồng hồ đứng yên', !ck.running && Math.abs((await clockState()).t - heldAt) < 0.001);
    await page.locator('#play').click();
    await page.waitForTimeout(3200);
    ck = await clockState();
    pz = await pose();
    check('phát hết: dừng ở cuối, mọi mảnh về chỗ lắp', !ck.running && Math.abs(ck.t - 3) < 0.01 && pz.every((p) => p.visible && p.offset < 0.01), JSON.stringify(ck));

    await page.evaluate(() => window.VGD.reset());
    ck = await clockState();
    check('Đặt lại: bỏ chế độ timeline, mọi mảnh hiện, thời gian về 0', !ck.active && ck.t === 0 && (await pose()).every((p) => p.visible && p.offset < 0.01));

    // Mẫu chuyển động
    await page.evaluate(() => window.VGD.reset());
    await page.locator('.tl-seg[data-id="pb"]').click();
    check('mẫu: chọn segment thì hiện 13 mẫu, "Theo Tách rời" đang chọn', (await page.locator('#tl-templates button').count()) === 16 && (await page.locator('[data-template="part"]').getAttribute('aria-pressed')) === 'true');
    await tplClick('drop');
    let segPb = (await page.evaluate(() => window.VGD.__timeline().segments)).find((x) => x.id === 'pb');
    check('mẫu: bấm Rơi xuống đổi mẫu của segment, đánh dấu chưa lưu, ẩn trước khi bắt đầu',
      segPb.template === 'drop' && segPb.visibility.beforeStart === false && (await page.evaluate(() => window.VGD.__timeline().dirty)) && (await page.locator('[data-template="drop"]').getAttribute('aria-pressed')) === 'true');
    await page.locator('#tl-ruler').click({ position: { x: 58 + 40 * 1.4, y: 8 } });
    pz = await pose();
    check('Drop: Hông rơi từ trên xuống, chỉ lệch theo +Z', pz[1].visible && pz[1].delta[2] > 1 && Math.abs(pz[1].delta[0]) < 0.01 && Math.abs(pz[1].delta[1]) < 0.01, JSON.stringify(pz[1]));
    await tplClick('rise');
    await page.waitForTimeout(80); // 3D cập nhật ở khung hình kế tiếp
    pz = await pose();
    check('Rise: Hông nâng từ dưới lên, lệch theo -Z', pz[1].delta[2] < -1 && Math.abs(pz[1].delta[0]) < 0.01, JSON.stringify(pz[1]));
    await tplClick('ascend');
    segPb = (await page.evaluate(() => window.VGD.__timeline().segments)).find((x) => x.id === 'pb');
    check('Ascend: mẫu rời đi nên hiện sẵn trước khi bắt đầu', segPb.visibility.beforeStart === true);
    await page.locator('#tp-start').click();
    await page.waitForTimeout(80);
    pz = await pose();
    check('Ascend: trước khi bắt đầu Hông đang ở đúng chỗ lắp, hiện', pz[1].visible && pz[1].offset < 0.01, JSON.stringify(pz[1]));
    await page.locator('#tp-end').click();
    await page.waitForTimeout(80);
    pz = await pose();
    check('Ascend: sau khi kết thúc Hông ở trên cao (+Z) và vẫn hiện', pz[1].visible && pz[1].delta[2] > 1, JSON.stringify(pz[1]));
    await tplClick('fly_out');
    await page.locator('#tp-end').click();
    await page.waitForTimeout(80);
    pz = await pose();
    check('Fly out: sau khi kết thúc Hông bay ra xa tâm mô hình theo hướng ngang', pz[1].offset > 1 && Math.hypot(pz[1].delta[0], pz[1].delta[1]) > 0.1, JSON.stringify(pz[1]));
    await tplClick('part');
    await page.evaluate(() => window.VGD.reset());

    // Video theo timeline: có segment thì video chạy đúng timeline (không dùng bước lắp cũ)
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onVideo({ base: 'timeline' }));
    let tlVideo = null;
    for (let i = 0; i < 120 && !tlVideo; i++) {
      await page.waitForTimeout(250);
      tlVideo = (await page.evaluate(() => window.__calls)).find((c) => c.name === 'save_video');
    }
    check('video theo timeline: quay xong và gửi về Ruby', !!tlVideo && /^data:video\//.test(JSON.parse(tlVideo.args[0]).data));
    check('video theo timeline: báo quay theo timeline với 2 segment', (await page.locator('#status').textContent()).includes('theo timeline (2 segment)'));
    check('video theo timeline: sau khi quay, các mảnh trong khung 3D hiện lại và ở chỗ lắp', (await pose()).every((p) => p.visible && p.offset < 0.01));

    // Nhịp, easing, sắp xếp theo trục, đảo chiều
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'pm', name: 'Ba tấm', start: 0, duration: 3, members: [61, 62, 65], lane: 0 }] }));
    await page.waitForTimeout(150);
    await page.locator('.tl-seg[data-id="pm"]').click();
    const motion = () => page.evaluate(() => { const s = window.VGD.__timeline().segments[0]; return { easing: s.easing, sort: s.sort, reverse: s.reverse, interval: s.interval }; });
    const atSecond = async (sec) => { await page.locator('#tl-ruler').click({ position: { x: 58 + 40 * sec, y: 8 } }); await page.waitForTimeout(80); return pose(); };
    check('chuyển động: ô Easing, Sắp xếp, Đảo chiều, Nhịp hiện đúng giá trị của segment (êm hai đầu, thứ tự nhập, không đảo, 0,5)',
      (await page.locator('#tl-easing').inputValue()) === 'ease_in_out' && (await page.locator('#tl-sort').inputValue()) === 'order'
      && !(await page.locator('#tl-reverse').isChecked()) && (await page.locator('#tl-interval').inputValue()) === '0.5' && (await page.locator('#tl-interval-value').textContent()) === '0,5');
    check('chuyển động: có đủ 4 kiểu easing và 5 cách sắp xếp', (await page.locator('#tl-easing option').count()) === 4 && (await page.locator('#tl-sort option').allTextContents()).join('|') === 'Theo danh sách|Trục X|Trục Y|Trục Z|Từ tâm ra');

    // Easing: ở 1/6 thời gian, êm hai đầu mới nhích ít, đều thì đã đi được 1/6
    await page.locator('#tl-interval').fill('1'); // đồng loạt: cả ba cùng chạy trọn 3 giây
    await page.waitForTimeout(80);
    const easedAt = await atSecond(0.5);
    await page.selectOption('#tl-easing', 'linear');
    await page.waitForTimeout(80);
    const linearAt = await pose();
    check('easing: chọn Đều ghi vào segment, đánh dấu chưa lưu', (await motion()).easing === 'linear' && (await page.evaluate(() => window.VGD.__timeline().dirty)));
    check('easing: ở 1/6 thời gian, Đều đã đi xa hơn Êm hai đầu (còn cách chỗ lắp ít hơn)', linearAt[0].offset < easedAt[0].offset - 1 && easedAt[0].offset > 0, JSON.stringify([linearAt[0].offset, easedAt[0].offset]));

    // Nhịp
    check('nhịp: kéo thanh tới 1 (đồng loạt) thì ghi 1 vào segment, ô số hiện 1', (await motion()).interval === 1 && (await page.locator('#tl-interval-value').textContent()) === '1');
    pz = await atSecond(1.5);
    check('nhịp 1 (đồng loạt): ở giữa thời gian cả ba tấm đều đang bay', [0, 1, 4].every((i) => pz[i].visible && pz[i].offset > 1), JSON.stringify(pz.map((p) => [p.visible, Math.round(p.offset)])));
    await page.locator('#tl-interval').fill('0'); // nối tiếp: lần lượt từng tấm, mỗi tấm 1 giây
    await page.waitForTimeout(80);
    pz = await atSecond(1.5);
    check('nhịp 0 (nối tiếp, thứ tự nhập): tấm đầu đã vào chỗ, tấm giữa đang bay, tấm cuối chưa tới giờ nên ẩn',
      pz[0].visible && pz[0].offset < 0.01 && pz[1].visible && pz[1].offset > 1 && !pz[4].visible, JSON.stringify(pz.map((p) => [p.visible, Math.round(p.offset)])));

    // Sắp xếp theo trục và đảo chiều (ba tấm cách nhau theo X: 61 < 62 < 65)
    await page.selectOption('#tl-sort', 'x');
    pz = await atSecond(1.5);
    check('sắp xếp trục X: tấm có X nhỏ nhất chạy trước (61 xong, 62 đang bay, 65 ẩn)', (await motion()).sort === 'x' && pz[0].offset < 0.01 && pz[1].offset > 1 && !pz[4].visible);
    await page.locator('#tl-reverse').check();
    pz = await atSecond(1.5);
    check('đảo chiều: tấm có X lớn nhất chạy trước (65 xong, 62 đang bay, 61 ẩn)', (await motion()).reverse === true && pz[4].visible && pz[4].offset < 0.01 && pz[1].offset > 1 && !pz[0].visible);
    await page.locator('#tl-reverse').uncheck();
    await page.selectOption('#tl-sort', 'z'); // ba tấm cùng độ cao: giữ thứ tự nhập
    pz = await atSecond(1.5);
    check('sắp xếp trục Z: ba tấm cùng độ cao nên giữ thứ tự nhập (61 xong, 62 đang bay, 65 ẩn)', pz[0].offset < 0.01 && pz[1].offset > 1 && !pz[4].visible);

    // Hoàn tác từng thay đổi; khung 3D theo kịp ngay
    const undoBefore = (await page.evaluate(() => window.VGD.__timeline().undo));
    await page.locator('#tl-undo').click();
    check('hoàn tác: bỏ lần đổi cách sắp xếp gần nhất, ô Sắp xếp về Trục X', (await page.evaluate(() => window.VGD.__timeline().undo)) === undoBefore - 1 && (await page.locator('#tl-sort').inputValue()) === 'x');
    await page.evaluate(() => window.VGD.reset());

    // Khoảng cách bay theo đơn vị của file SketchUp, ẩn / hiện trước và sau
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'pm', name: 'Ba tấm', start: 0, duration: 3, members: [61, 62, 65], lane: 0 },
      { id: 'pz', name: 'Nóc', start: 4, duration: 1, members: [63], lane: 1 }] }));
    await page.waitForTimeout(150);
    await page.locator('.tl-seg[data-id="pm"]').click();
    const seg0 = () => page.evaluate(() => window.VGD.__timeline().segments.find((x) => x.id === 'pm'));
    const statusText = () => page.locator('#status').textContent();
    check('khoảng cách: mẫu "Theo Tách rời" thì ô khoảng cách và ô Tự động bị khóa (dùng mục Tách rời)',
      (await page.locator('#tl-distance').isDisabled()) && (await page.locator('#tl-distance-auto').isDisabled()) && (await page.locator('#tl-distance').getAttribute('placeholder')) === 'Theo Tách rời');
    await tplClick('drop');
    check('khoảng cách: chọn Rơi xuống thì ô Tự động mở và đang tích, ô số khóa', !(await page.locator('#tl-distance-auto').isDisabled()) && (await page.locator('#tl-distance-auto').isChecked()) && (await page.locator('#tl-distance').isDisabled()));
    await page.locator('#tl-distance-auto').uncheck();
    const startValue = await page.locator('#tl-distance').inputValue();
    check('khoảng cách: bỏ Tự động thì ô số mở, lấy số tự tính làm điểm xuất phát (lớn hơn 0)', !(await page.locator('#tl-distance').isDisabled()) && parseFloat(startValue.replace(',', '.')) > 0 && (await seg0()).distance > 0, startValue);
    check('khoảng cách: đơn vị mặc định là mm', (await page.locator('#tl-distance-unit').textContent()) === 'mm');
    await page.locator('#tl-distance').fill('2000');
    await page.locator('#tl-distance').dispatchEvent('change');
    check('khoảng cách: nhập 2000 (mm) thì lưu 2000 vào segment', (await seg0()).distance === 2000);
    await page.locator('#tp-start').click();
    await page.waitForTimeout(80);
    pz = await pose();
    check('khoảng cách: ở đầu timeline tấm đầu cách chỗ lắp đúng 2000 mm theo +Z (Rơi xuống)', Math.abs(pz[0].delta[2] - 2000) < 1 && Math.abs(pz[0].delta[0]) < 0.01, JSON.stringify(pz[0]));
    await page.evaluate(() => window.VGD.onUnits({ unit: 'm' }));
    check('đơn vị m: nhãn đổi thành m và ô số hiện 2 (2000 mm)', (await page.locator('#tl-distance-unit').textContent()) === 'm' && (await page.locator('#tl-distance').inputValue()) === '2');
    await page.locator('#tl-distance').fill('1,5');
    await page.locator('#tl-distance').dispatchEvent('change');
    check('đơn vị m: nhập 1,5 (dấu phẩy) thì lưu 1500 mm', (await seg0()).distance === 1500);
    await page.evaluate(() => window.VGD.onUnits({ unit: 'ft' }));
    check('đơn vị ft: 1500 mm hiện 4,92', (await page.locator('#tl-distance').inputValue()) === '4,92');
    await page.evaluate(() => window.VGD.onUnits({ unit: 'in' }));
    await page.locator('#tl-distance').fill('10');
    await page.locator('#tl-distance').dispatchEvent('change');
    check('đơn vị in: nhập 10 inch thì lưu 254 mm', Math.abs((await seg0()).distance - 254) < 0.001);
    await page.evaluate(() => window.VGD.onUnits({ unit: 'dặm' })); // đơn vị lạ bị bỏ qua
    check('đơn vị lạ: giữ đơn vị cũ', (await page.locator('#tl-distance-unit').textContent()) === 'in');
    await page.locator('#tl-distance').fill('abc');
    await page.locator('#tl-distance').dispatchEvent('change');
    check('khoảng cách: nhập chữ thì báo lỗi và giữ số cũ', (await statusText()).includes('Khoảng cách phải là số') && Math.abs((await seg0()).distance - 254) < 0.001);
    await page.locator('#tl-distance').fill('0');
    await page.locator('#tl-distance').dispatchEvent('change');
    check('khoảng cách: nhập 0 bị từ chối, giữ số cũ', Math.abs((await seg0()).distance - 254) < 0.001 && (await statusText()).includes('Khoảng cách'));
    await page.evaluate(() => window.VGD.onUnits({ unit: 'mm' }));
    await page.locator('#tl-distance-auto').check();
    check('khoảng cách: tích lại Tự động thì về null và ô số khóa', (await seg0()).distance === null && (await page.locator('#tl-distance').isDisabled()));

    check('ẩn hiện: mẫu đi vào thì mặc định ẩn trước, hiện sau', !(await page.locator('#tl-before').isChecked()) && (await page.locator('#tl-after').isChecked()));
    pz = await atSecond(4.5); // sau khi segment "Ba tấm" kết thúc
    check('ẩn hiện: hiện sau khi kết thúc thì ba tấm vẫn hiện', pz[0].visible && pz[1].visible && pz[4].visible);
    await page.locator('#tl-after').uncheck();
    pz = await atSecond(4.5);
    check('ẩn hiện: bỏ "Sau khi kết thúc" thì ba tấm biến mất sau khi chạy xong, tấm khác không bị ảnh hưởng',
      !(await seg0()).visibility.afterEnd && !pz[0].visible && !pz[1].visible && !pz[4].visible && pz[3].visible);
    await page.locator('#tl-after').check();
    await page.locator('#tl-before').check();
    await page.locator('#tp-start').click();
    await page.waitForTimeout(80);
    pz = await pose();
    check('ẩn hiện: tích "Trước khi bắt đầu" thì tấm chưa tới giờ vẫn hiện ở vị trí tách', (await seg0()).visibility.beforeStart === true && pz[4].visible && pz[4].offset > 1);
    await page.locator('#tl-before').uncheck();
    await page.waitForTimeout(80);
    pz = await pose();
    check('ẩn hiện: bỏ tích thì tấm chưa tới giờ ẩn lại', !pz[4].visible);
    await page.evaluate(() => window.VGD.reset());

    // Solo: chạy riêng segment đang chọn
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'pa', name: 'Đáy', start: 0, duration: 2, members: [61], lane: 0, interval: 1 },
      { id: 'pb', name: 'Hông và Nóc', start: 1, duration: 2, members: [62, 63], lane: 1, interval: 1 }] }));
    await page.waitForTimeout(150);
    await page.evaluate(() => window.VGD.reset());
    check('Solo: chưa chọn segment thì nút Xem riêng bị khóa', await page.locator('#tl-preview').isDisabled());
    await page.locator('.tl-seg[data-id="pb"]').click();
    check('Solo: chọn segment thì nút Xem riêng mở', !(await page.locator('#tl-preview').isDisabled()));
    await page.locator('#tl-preview').click();
    await page.waitForTimeout(500);
    let soloClock = await page.evaluate(() => window.VGD.__timeline().clock);
    check('Solo: bắt đầu từ thời điểm bắt đầu của segment (1 giây), đang chạy, ghi nhận segment solo',
      soloClock.solo === 'pb' && soloClock.running && soloClock.t > 1.2 && soloClock.t < 2.2, JSON.stringify(soloClock));
    pz = await pose();
    check('Solo: cấu kiện ngoài segment (Đáy) đứng yên ở chỗ lắp dù theo timeline đầy đủ lúc này nó đang bay', pz[0].visible && pz[0].offset < 0.01 && pz[1].visible && pz[1].offset > 1, JSON.stringify(pz.slice(0, 3)));
    check('Solo: nút Xem riêng hiện đang bật', (await page.locator('#tl-preview').getAttribute('aria-pressed')) === 'true');
    await page.waitForTimeout(2200);
    soloClock = await page.evaluate(() => window.VGD.__timeline().clock);
    check('Solo: chạy hết segment thì dừng ở cuối segment (3 giây), không chạy tiếp phần còn lại', !soloClock.running && Math.abs(soloClock.t - 3) < 0.02, JSON.stringify(soloClock));
    check('Solo: dừng thì nút Xem riêng hết bật', (await page.locator('#tl-preview').getAttribute('aria-pressed')) === 'false');
    await page.locator('#tp-start').click();
    soloClock = await page.evaluate(() => window.VGD.__timeline().clock);
    pz = await pose();
    check('Solo: tua về đầu thì thoát solo, 3D lại theo timeline đầy đủ (Đáy đang ở vị trí tách)', soloClock.solo === null && pz[0].offset > 1, JSON.stringify(soloClock));
    await page.locator('#tl-preview').click();
    await page.waitForTimeout(300);
    await page.locator('#play').click();
    soloClock = await page.evaluate(() => window.VGD.__timeline().clock);
    check('Solo: bấm Phát khi đang solo thì thoát solo và chạy timeline đầy đủ', soloClock.solo === null && soloClock.running);
    await page.locator('#play').click();
    await page.locator('#tl-preview').click();
    await page.locator('.tl-seg[data-id="pb"]').click({ button: 'right' });
    await page.locator('#tl-menu button[data-act="del"]').click();
    soloClock = await page.evaluate(() => window.VGD.__timeline().clock);
    check('Solo: xóa segment đang solo thì thoát solo', soloClock.solo === null);
    await page.evaluate(() => window.VGD.reset());

    // Rotate và Bounce: hiệu ứng phụ của segment
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'ra', name: 'Đáy', start: 0, duration: 2, members: [61], lane: 0, interval: 1, template: 'drop' }] }));
    await page.waitForTimeout(150);
    await page.locator('.tl-seg[data-id="ra"]').click();
    const segRa = async () => (await page.evaluate(() => window.VGD.__timeline().segments)).find((x) => x.id === 'ra');
    check('Rotate/Bounce: có hai ô tích trong thuộc tính segment, mặc định tắt',
      (await page.locator('#tl-rotate').count()) === 1 && (await page.locator('#tl-bounce').count()) === 1 &&
      !(await page.locator('#tl-rotate').isChecked()) && !(await page.locator('#tl-bounce').isChecked()));
    pz = await atSecond(0.5);
    check('Rotate: chưa bật thì không xoay và giữ đúng cỡ', pz[0].rotation === 0 && pz[0].scale === 1 && pz[1].rotation === 0, JSON.stringify(pz[0]));
    await page.locator('#tl-rotate').check();
    check('Rotate: bật thì ghi vào segment, thao tác hoàn tác được', (await segRa()).rotate === true && (await page.evaluate(() => window.VGD.__timeline().undo)) > 0);
    pz = await atSecond(0.5);
    const early = pz[0].rotation;
    check('Rotate: đang bay thì xoay quanh trục Z một góc đáng kể (hơn 8 độ), mảnh ngoài segment không xoay',
      Math.abs(early) > 0.14 && Math.abs(early) <= 2.1 && pz[1].rotation === 0 && pz[2].rotation === 0, JSON.stringify(early));
    pz = await atSecond(0.5);
    check('Rotate: xem lại cùng thời điểm cho đúng cùng một góc (không ngẫu nhiên mỗi lần)', pz[0].rotation === early);
    const midAngle = (await atSecond(1.2))[0].rotation;
    check('Rotate: càng gần chỗ lắp góc càng nhỏ dần về 0', Math.abs(midAngle) < Math.abs(early) && Math.abs(midAngle) > 0);
    pz = await atSecond(2);
    check('Rotate: tới chỗ lắp thì góc về đúng 0', Math.abs(pz[0].rotation) < 1e-6, JSON.stringify(pz[0].rotation));
    await page.locator('#tl-rotate').uncheck();
    pz = await atSecond(0.5);
    check('Rotate: tắt lại thì không xoay nữa', pz[0].rotation === 0 && (await segRa()).rotate === false);
    await page.locator('#tl-rotate').check();
    await atSecond(0.5);
    await page.evaluate(() => window.VGD.reset());
    pz = await pose();
    check('Rotate: về trạng thái thường (bấm đặt lại) thì mọi mảnh hết xoay', pz.every((x) => x.rotation === 0 && x.scale === 1));

    check('Rotate tùy chọn: bật Rotate thì hiện trục, góc, góc tự động, ngẫu nhiên (mặc định Z, tự động)',
      !(await page.locator('#tl-rotate-opts').isHidden()) && (await page.locator('#tl-rotate-axis').inputValue()) === 'z' && (await page.locator('#tl-rotate-auto').isChecked()) && (await page.locator('#tl-rotate-angle').isDisabled()));
    await page.locator('#tl-rotate-axis').selectOption('x');
    check('Rotate tùy chọn: đổi trục x ghi vào segment', (await segRa()).rotateAxis === 'x');
    pz = await atSecond(0.5);
    check('Rotate tùy chọn: xoay quanh trục X (không phải Z)', pz[0].axis === 'x' && Math.abs(pz[0].rotation) > 0.14, JSON.stringify(pz[0]));
    await page.locator('#tl-rotate-auto').uncheck();
    check('Rotate tùy chọn: bỏ góc tự động thì ô góc nhập được, mặc định 90', !(await page.locator('#tl-rotate-angle').isDisabled()) && (await page.locator('#tl-rotate-angle').inputValue()) === '90' && (await segRa()).rotateAngle === 90);
    await page.locator('#tl-rotate-angle').fill('45');
    await page.locator('#tl-rotate-angle').press('Tab');
    check('Rotate tùy chọn: nhập 45 độ thì ghi 45', (await segRa()).rotateAngle === 45);
    pz = await atSecond(0.2);
    check('Rotate tùy chọn: góc cố định không vượt 45 độ (0,785 rad)', Math.abs(pz[0].rotation) > 0.1 && Math.abs(pz[0].rotation) <= Math.PI / 4 + 1e-6, JSON.stringify(pz[0].rotation));
    await page.locator('#tl-rotate-angle').fill('500');
    await page.locator('#tl-rotate-angle').press('Tab');
    check('Rotate tùy chọn: góc ngoài 1 đến 360 bị từ chối, giữ 45', (await segRa()).rotateAngle === 45 && (await page.locator('#tl-rotate-angle').inputValue()) === '45');
    await page.locator('#tl-rotate-random').check();
    check('Rotate tùy chọn: Ngẫu nhiên ghi vào segment', (await segRa()).rotateRandom === true);
    await page.locator('#tl-rotate-auto').check();
    check('Rotate tùy chọn: bật lại góc tự động thì góc về null', (await segRa()).rotateAngle === null);
    await page.locator('#tl-rotate-axis').selectOption('z');
    await page.evaluate(() => window.VGD.reset());
    pz = await pose();
    check('Rotate tùy chọn: đặt lại thì mọi mảnh hết xoay trên cả ba trục', pz.every((x) => x.rotation === 0));
    // Ba nút nhịp nhanh
    check('Nhịp nhanh: có 3 nút, nút "Đồng loạt" sáng khi nhịp = 1', (await page.locator('.tl-presets button').count()) === 3 && (await page.locator('.tl-presets button[data-interval="1"]').getAttribute('aria-pressed')) === 'true');
    await page.locator('.tl-presets button[data-interval="0"]').click();
    check('Nhịp nhanh: bấm "Nối tiếp" thì nhịp = 0, thanh trượt và nút sáng theo', (await segRa()).interval === 0 && (await page.locator('#tl-interval').inputValue()) === '0' && (await page.locator('.tl-presets button[data-interval="0"]').getAttribute('aria-pressed')) === 'true' && (await page.locator('.tl-presets button[data-interval="1"]').getAttribute('aria-pressed')) === 'false');
    await page.locator('.tl-presets button[data-interval="0.5"]').click();
    check('Nhịp nhanh: bấm "Tầng tầng" thì nhịp = 0,5', (await segRa()).interval === 0.5);
    await page.locator('#tl-interval').fill('0.3');
    check('Nhịp nhanh: kéo thanh sang giá trị khác thì không nút nào sáng', (await page.locator('.tl-presets button[aria-pressed="true"]').count()) === 0);
    await page.locator('.tl-presets button[data-interval="1"]').click();
    check('Nhịp nhanh: bấm "Đồng loạt" thì nhịp = 1 (trả lại cho các test sau)', (await segRa()).interval === 1);

    // Shift + bấm ô cấu kiện: chọn cả khoảng
    const memberBoxes = page.locator('#tl-members input[type=checkbox]');
    const nBoxes = await memberBoxes.count();
    if (nBoxes >= 3) {
      await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
        { id: 'ra', name: 'Đáy', start: 0, duration: 2, members: [], lane: 0, interval: 1, template: 'drop' }] }));
      await page.waitForTimeout(150);
      await page.locator('.tl-seg[data-id="ra"]').click();
      await memberBoxes.nth(0).click();
      await memberBoxes.nth(nBoxes - 1).click({ modifiers: ['Shift'] });
      check('Cấu kiện: Shift + bấm ô cuối chọn cả khoảng từ ô đầu đến ô cuối', (await segRa()).members.length === nBoxes, JSON.stringify((await segRa()).members));
      await memberBoxes.nth(1).click({ modifiers: ['Shift'] });
      check('Cấu kiện: Shift + bấm ô giữa (đang chọn) bỏ chọn khoảng từ ô cuối tới ô giữa', (await segRa()).members.length === 1, JSON.stringify((await segRa()).members));
      // Thứ tự trong segment (như D5): theo thứ tự bấm chọn, ▲ ▼ và kéo thả để đổi, × để bỏ
      const loadRa = async (members, sort) => {
        await page.evaluate((a) => window.VGD.onSegments({ stored: true, missing: 0, segments: [
          { id: 'ra', name: 'Đáy', start: 0, duration: 2, members: a.members, lane: 0, interval: 1, template: 'drop', sort: a.sort || 'order' }] }), { members, sort });
        await page.waitForTimeout(150);
        await page.locator('.tl-seg[data-id="ra"]').click();
      };
      const orderRows = async () => page.locator('#tl-order .tl-order-row').evaluateAll((els) => els.map((el) => Number(el.dataset.key)));
      await loadRa([]);
      await memberBoxes.nth(2).click();
      await memberBoxes.nth(0).click();
      const m1 = (await segRa()).members;
      check('Thứ tự: tick ô thứ 3 rồi ô thứ 1 thì thứ tự chạy theo lần bấm (ô 3 trước)', m1.length === 2 && JSON.stringify(await orderRows()) === JSON.stringify(m1) && (await page.locator('#tl-order .tl-order-name').first().textContent()).startsWith('1. '), JSON.stringify(m1));
      await page.locator('#tl-order .tl-order-row').first().locator('button[title="Xuống sau"]').click();
      const m2 = (await segRa()).members;
      check('Thứ tự: bấm ▼ ở dòng đầu thì đổi chỗ hai cấu kiện', JSON.stringify(m2) === JSON.stringify([m1[1], m1[0]]), JSON.stringify(m2));
      await page.locator('#tl-order .tl-order-row').first().locator('button[title="Lên trước"]').isDisabled().then((d) => check('Thứ tự: dòng đầu không có ▲ (bị khóa)', d));
      await page.locator('#tl-order .tl-order-row').first().locator('button[title="Bỏ khỏi segment"]').click();
      check('Thứ tự: bấm × thì bỏ cấu kiện khỏi segment', JSON.stringify((await segRa()).members) === JSON.stringify([m1[0]]));
      await loadRa([]);
      await memberBoxes.nth(0).click();
      await memberBoxes.nth(1).click();
      await memberBoxes.nth(2).click();
      const three = (await segRa()).members;
      await page.locator('#tl-order .tl-order-row').nth(2).dragTo(page.locator('#tl-order .tl-order-row').first());
      const dragged = (await segRa()).members;
      check('Thứ tự: kéo dòng cuối lên dòng đầu thì cấu kiện cuối chạy đầu tiên', three.length === 3 && JSON.stringify(dragged) === JSON.stringify([three[2], three[0], three[1]]), JSON.stringify([three, dragged]));
      await loadRa([m1[0]], 'x');
      check('Thứ tự: đang sắp theo trục thì có ghi chú thứ tự danh sách không dùng', (await page.locator('#tl-order').textContent()).includes('chỉ dùng khi Sắp xếp là Theo danh sách'));
      // Chọn trên 3D: bấm cấu kiện thì thêm, bấm lại thì bỏ
      await page.selectOption('#viewpoint', (await page.locator('#viewpoint').inputValue()) === 'front_left' ? 'back_right' : 'front_left');
      await page.waitForTimeout(100);
      const clickPart = async (index, options) => {
        const point = await page.evaluate((i) => window.VGD.__debug().screen[i], index);
        const box = await page.locator('#view').boundingBox();
        if (options && options.shift) await page.keyboard.down('Shift');
        await page.mouse.click(box.x + point.x, box.y + point.y);
        if (options && options.shift) await page.keyboard.up('Shift');
        await page.waitForTimeout(80);
      };
      await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
        { id: 'ra', name: 'Đáy', start: 0, duration: 2, members: [], lane: 0, interval: 1, template: 'drop' }] }));
      await page.waitForTimeout(150);
      await page.locator('.tl-seg[data-id="ra"]').click();
      check('Chọn trên 3D: mặc định tắt', (await page.locator('#tl-pick3d').getAttribute('aria-pressed')) === 'false');
      await page.locator('#tl-pick3d').click();
      check('Chọn trên 3D: bật thì nút sáng và khung 3D có hướng dẫn', (await page.locator('#tl-pick3d').getAttribute('aria-pressed')) === 'true' && (await page.locator('#view-msg').textContent()).includes('segment'));
      await clickPart(0);
      check('Chọn trên 3D: bấm một cấu kiện thì thêm vào segment', (await segRa()).members.length === 1, JSON.stringify((await segRa()).members));
      await clickPart(1);
      check('Chọn trên 3D: bấm cấu kiện thứ hai thì có hai', (await segRa()).members.length === 2);
      await clickPart(0);
      check('Chọn trên 3D: bấm lại cấu kiện đầu thì bỏ khỏi segment', (await segRa()).members.length === 1);
      await page.locator('#tl-pick3d').click();
      await clickPart(2);
      check('Chọn trên 3D: tắt rồi thì bấm 3D không đổi segment', (await segRa()).members.length === 1);
      // Như D5: chưa chọn segment, bấm thẻ kiểu thì tạo segment mới và vào chế độ Chọn cấu kiện (danh sách + nút Xong)
      await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [] }));
      await page.waitForTimeout(150);
      await page.locator('#rtab-template').click();
      check('Chọn cấu kiện: chưa chọn segment thì thẻ kiểu vẫn bấm được (để tạo mới)', !(await page.locator('[data-template="drop"]').isDisabled()) && await page.locator('#tpl-hint').isVisible());
      await page.locator('[data-template="drop"]').click();
      const eoSegs = async () => page.evaluate(() => window.VGD.__timeline().segments);
      let eo = await eoSegs();
      check('Chọn cấu kiện: bấm thẻ Rơi xuống tạo một segment mới kiểu đó, tên theo kiểu', eo.length === 1 && eo[0].template === 'drop' && eo[0].name === 'Rơi xuống' && eo[0].members.length === 0, JSON.stringify(eo));
      check('Chọn cấu kiện: cột phải chỉ còn bảng chọn và nút Xong (ẩn tab và thuộc tính)', await page.locator('#edit-objects').isVisible() && await page.locator('#eo-done').isVisible() && await page.locator('#tl-inspector').isHidden() && await page.locator('#rtab-template').isHidden());
      check('Chọn cấu kiện: khung 3D có hướng dẫn', (await page.locator('#view-msg').textContent()).includes('G: chọn cả nhóm'));
      await clickPart(1);
      eo = await eoSegs();
      check('Chọn cấu kiện: bấm trên 3D thì thêm, danh sách bên phải có 1 dòng, cây tô dòng đó', eo[0].members.length === 1 && (await page.locator('#eo-order .tl-order-row').count()) === 1 && (await page.locator('#tree .row.in-seg').count()) === 1, JSON.stringify(eo[0].members));
      await page.evaluate(() => [...document.querySelectorAll('#tree .name')].find((b) => b.textContent === 'Chân').click());
      eo = await eoSegs();
      check('Chọn cấu kiện: bấm tên trong cây Object thì thêm vào cuối', eo[0].members.length === 2 && eo[0].members[1] === 65, JSON.stringify(eo[0].members));
      await page.mouse.move(5, 5);
      await page.keyboard.press('g');
      check('Chọn cấu kiện: phím G bật chọn cả nhóm', (await page.locator('#eo-group').getAttribute('aria-pressed')) === 'true');
      await clickPart(0);
      eo = await eoSegs();
      check('Chọn cả nhóm: bấm một cấu kiện trong Tủ thì thêm mọi cấu kiện của Tủ (từng cái, như D5)', eo[0].members.length === 5 && [61, 62, 63, 64, 65].every((k) => eo[0].members.includes(k)), JSON.stringify(eo[0].members));
      await clickPart(0);
      eo = await eoSegs();
      check('Chọn cả nhóm: bấm lại thì bỏ cả nhóm, còn Chân', JSON.stringify(eo[0].members) === '[65]', JSON.stringify(eo[0].members));
      await page.keyboard.press('g');
      await page.evaluate(() => [...document.querySelectorAll('#tree .name')].find((b) => b.textContent === 'Tủ').click());
      eo = await eoSegs();
      check('Chọn cấu kiện: bấm tên nhóm cha (không có số) trong cây thì thêm mọi cấu kiện bên trong', eo[0].members.length === 5, JSON.stringify(eo[0].members));
      await page.keyboard.press('Control+z');
      check('Chọn cấu kiện: Ctrl + Z hoàn tác lần chọn vừa rồi, vẫn ở chế độ chọn', JSON.stringify((await eoSegs())[0].members) === '[65]' && await page.locator('#edit-objects').isVisible());
      await page.keyboard.press('Control+Shift+z');
      check('Chọn cấu kiện: Ctrl + Shift + Z làm lại', (await eoSegs())[0].members.length === 5);
      await page.keyboard.press('Enter');
      check('Chọn cấu kiện: Enter = Xong, trở về bảng thuộc tính (tab Thiết lập), bỏ tô cây', await page.locator('#edit-objects').isHidden() && await page.locator('#tl-inspector').isVisible() && (await page.locator('#rtab-settings').getAttribute('aria-selected')) === 'true' && (await page.locator('#tree .row.in-seg').count()) === 0);
      await page.locator('#tl-edit-objects').click();
      check('Chọn cấu kiện: nút Sửa cấu kiện mở lại chế độ chọn', await page.locator('#edit-objects').isVisible() && (await page.locator('#tree .row.in-seg').count()) === 5);
      await page.locator('#eo-done').click();
      check('Chọn cấu kiện: nút Xong thoát chế độ chọn; bấm 3D không còn đổi segment', await page.locator('#edit-objects').isHidden());
      await clickPart(1);
      check('Chọn cấu kiện: sau Xong bấm 3D không đổi danh sách', (await eoSegs())[0].members.length === 5);
      await page.locator('#tl-undo').click();
      await page.locator('#tl-undo').click();
      await page.locator('#tl-undo').click();
      await page.locator('#tl-undo').click();
      await page.locator('#tl-undo').click();
      await page.locator('#tl-undo').click();
      check('Chọn cấu kiện: tạo segment từ thẻ là một bước Hoàn tác (hoàn tác hết thì không còn segment)', (await eoSegs()).length === 0, JSON.stringify(await eoSegs()));
      await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
        { id: 'ra', name: 'Đáy', start: 0, duration: 2, members: [61], lane: 0, interval: 1, template: 'drop' }] }));
      await page.waitForTimeout(150);
      await page.locator('.tl-seg[data-id="ra"]').click();
    }
    // Mở cánh: xoay quanh bản lề
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'ra', name: 'Cánh', start: 0, duration: 2, members: [61], lane: 0, interval: 1, template: 'door_open' }] }));
    await page.waitForTimeout(150);
    await page.locator('.tl-seg[data-id="ra"]').click();
    check('Mở cánh: có thẻ "Mở cánh" sáng khi segment dùng mẫu này; ô bản lề, góc mở hiện ra (mặc định trái, 90)',
      (await page.locator('[data-template="door_open"]').getAttribute('aria-pressed')) === 'true' && !(await page.locator('#tl-door-opts').isHidden()) &&
      (await page.locator('#tl-hinge').inputValue()) === 'left' && (await page.locator('#tl-open-angle').inputValue()) === '90');
    pz = await atSecond(0);
    check('Mở cánh: lúc bắt đầu cánh còn đóng (không xoay, không dời), vẫn hiện', pz[0].visible && pz[0].rotation === 0 && pz[0].offset < 1e-6, JSON.stringify(pz[0]));
    pz = await atSecond(1);
    check('Mở cánh: giữa chừng cánh đã xoay và đổi vị trí quanh bản lề', pz[0].rotation !== 0 && pz[0].offset > 0.5 && pz[0].visible, JSON.stringify(pz[0]));
    const midLeft = pz[0].rotation;
    pz = await atSecond(2);
    check('Mở cánh: hết segment cánh mở đúng 90 độ', Math.abs(Math.abs(pz[0].rotation) - Math.PI / 2) < 1e-3, JSON.stringify(pz[0].rotation));
    await page.locator('#tl-hinge').selectOption('right');
    pz = await atSecond(1);
    check('Mở cánh: bản lề phải xoay ngược chiều với bản lề trái (cùng mở ra ngoài)', (await segRa()).hinge === 'right' && pz[0].rotation * midLeft < 0, JSON.stringify([pz[0].rotation, midLeft]));
    await page.locator('#tl-open-flip').check();
    pz = await atSecond(1);
    check('Mở cánh: Mở vào trong đảo chiều xoay', (await segRa()).openFlip === true && pz[0].rotation * midLeft > 0, JSON.stringify(pz[0].rotation));
    await page.locator('#tl-open-flip').uncheck();
    await page.locator('#tl-open-angle').fill('120');
    await page.locator('#tl-open-angle').press('Tab');
    pz = await atSecond(2);
    check('Mở cánh: góc mở 120 độ', (await segRa()).openAngle === 120 && Math.abs(Math.abs(pz[0].rotation) - 2 * Math.PI / 3) < 1e-3, JSON.stringify(pz[0].rotation));
    await page.locator('#tl-open-angle').fill('400');
    await page.locator('#tl-open-angle').press('Tab');
    check('Mở cánh: góc ngoài 1 đến 180 bị từ chối, giữ 120', (await segRa()).openAngle === 120 && (await page.locator('#tl-open-angle').inputValue()) === '120');
    await page.locator('#tl-hinge').selectOption('top');
    pz = await atSecond(1);
    check('Mở cánh: bản lề trên xoay quanh trục ngang', (await segRa()).hinge === 'top' && pz[0].axis !== 'z' && pz[0].rotation !== 0, JSON.stringify(pz[0]));
    await page.locator('#rtab-template').click();
    check('Mở cánh: nút Tháo dỡ chưa sáng với Mở cánh (đây là bản gốc)', (await page.locator('#tl-disassemble').getAttribute('aria-pressed')) === 'false');
    await page.locator('#tl-disassemble').click();
    await page.locator('#rtab-settings').click();
    check('Mở cánh: nút Tháo dỡ đổi thành Đóng cánh (thẻ vẫn sáng)', (await segRa()).template === 'door_close' && (await page.locator('[data-template="door_open"]').getAttribute('aria-pressed')) === 'true');
    pz = await atSecond(0);
    check('Đóng cánh: lúc bắt đầu cánh đang mở', pz[0].rotation !== 0, JSON.stringify(pz[0]));
    pz = await atSecond(2);
    check('Đóng cánh: hết segment cánh đã đóng', Math.abs(pz[0].rotation) < 1e-6 && pz[0].offset < 1e-6, JSON.stringify(pz[0]));
    await page.evaluate(() => window.VGD.reset());
    pz = await pose();
    check('Mở cánh: đặt lại thì mọi mảnh về chỗ cũ', pz.every((x) => x.rotation === 0 && x.offset < 1e-6));
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'ra', name: 'Đáy', start: 0, duration: 2, members: [61], lane: 0, interval: 1, template: 'drop' }] }));
    await page.waitForTimeout(150);
    await page.locator('.tl-seg[data-id="ra"]').click();

    pz = await atSecond(2.15);
    check('Bounce: chưa bật thì không phình', pz[0].scale === 1);
    await page.locator('#tl-bounce').check();
    check('Bounce: bật thì ghi vào segment', (await segRa()).bounce === true);
    pz = await atSecond(2.15);
    check('Bounce: ngay sau khi vào chỗ lắp thì phình lên (hơn 3 % và không quá 8 %); mảnh khác không phình',
      pz[0].scale > 1.03 && pz[0].scale <= 1.0801 && pz[1].scale === 1, JSON.stringify(pz[0].scale));
    pz = await atSecond(1.5);
    check('Bounce: đang bay (chưa vào chỗ lắp) thì chưa phình', pz[0].scale === 1);
    pz = await atSecond(2.5);
    check('Bounce: sau 0,3 giây về đúng cỡ', pz[0].scale === 1);
    check('Bounce: tổng thời gian timeline dài thêm 0,3 giây để nhịp nhún không bị cắt', (await page.locator('#tp-time').textContent()).includes('0:02.3'), await page.locator('#tp-time').textContent());
    await page.locator('#tl-bounce').uncheck();
    check('Bounce: tắt thì tổng thời gian về 2,0 giây', (await page.locator('#tp-time').textContent()).includes('0:02.0'));
    await page.evaluate(() => window.VGD.reset());
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 'pa', name: 'Đáy', start: 0, duration: 2, members: [61], lane: 0, interval: 1 }] })); // trả lại dữ liệu cho các test sau
    await page.waitForTimeout(150);

    // Chặn menu chuột phải của trình duyệt (View page source...) và bôi đen văn bản
    const rightClick = (selector) => page.evaluate((sel) => {
      const event = new MouseEvent('contextmenu', { bubbles: true, cancelable: true, button: 2 });
      document.querySelector(sel).dispatchEvent(event);
      return event.defaultPrevented;
    }, selector);
    check('chuột phải: bị chặn trên khung 3D, cột trái, thanh phát, timeline và chân trang',
      (await Promise.all(['#view', '#tree-wrap', '.transport', '#tl-ruler', 'footer', 'header'].map(rightClick))).every(Boolean));
    check('chuột phải trong ô nhập được giữ (Sao chép / Dán), theo bộ theme chung', !(await rightClick('#tl-name')));
    {
      // Màu giao diện chỉ qua token --vgd-*: dialog.css, dialog.html không có hex; dialog.js chỉ còn bảng màu xuất hình (PALETTES), màu mặc định ô chọn màu và mẫu thử bộ mã hóa video.
      const fs = require('fs'), ui = path.resolve(__dirname, '../runtime/vgd_render/ui');
      const hex = (text) => (text.match(/(?<!&)#[0-9a-fA-F]{3,8}\b/g) || []);
      const js = fs.readFileSync(path.join(ui, 'dialog.js'), 'utf8').replace(/  var PALETTES = \{[\s\S]*?\n  \};/, '').replace("'#b48963'", "''").replace("'#c08040' : '#406080'", "1 : 0");
      const left = { css: hex(fs.readFileSync(path.join(ui, 'dialog.css'), 'utf8')), html: hex(fs.readFileSync(path.join(ui, 'dialog.html'), 'utf8')), js: hex(js) };
      check('màu: dialog.css, dialog.html, dialog.js không còn mã hex ngoài bảng màu xuất hình' + (left.css.length + left.html.length + left.js.length ? ' ' + JSON.stringify(left) : ''), left.css.length + left.html.length + left.js.length === 0);
    }
    check('chọn văn bản: toàn trang không cho bôi đen, ô nhập thì vẫn cho (để sửa chữ)', await page.evaluate(() =>
      getComputedStyle(document.body).userSelect === 'none' && getComputedStyle(document.getElementById('tl-name')).userSelect !== 'none'
      && getComputedStyle(document.getElementById('tl-distance')).userSelect !== 'none'));
    await page.locator('.brand').dblclick();
    await page.locator('#tl-lanes .tl-lane-name').first().dblclick({ force: true });
    await page.locator('footer').dblclick();
    await page.locator('#tp-time').dblclick();
    check('chọn văn bản: nhấp đúp hay kéo chuột trên chữ không bôi đen được gì', (await page.evaluate(() => window.getSelection().toString())) === '');
    await page.locator('.tl-seg[data-id="pa"]').click();
    await page.locator('#tl-name').dblclick();
    check('ô nhập tên segment vẫn bôi đen được chữ', await page.evaluate(() => document.activeElement.id === 'tl-name' && document.activeElement.selectionEnd > document.activeElement.selectionStart));

    // Kiểm tra khả năng xuất video (chẩn đoán MP4)
    const verdictOf = (flags) => page.evaluate((f) => window.VGD.__probeVerdict(f), flags);
    const allNo = { h264Supported: false, h264Encoded: false, wasm: false, workerBlob: false, workerFile: false, workerImport: false, workerModule: false, fetchFile: false, vp9Encoded: true };
    let vd = await verdictOf(Object.assign({}, allNo, { h264Supported: true, h264Encoded: true }));
    check('chẩn đoán: mã hóa được H.264 thì kết luận làm MP4 H.264 trực tiếp, không cần ffmpeg', vd.route === 'h264' && /H\.264/.test(vd.text));
    vd = await verdictOf(Object.assign({}, allNo, { h264Supported: true, h264Encoded: false, wasm: true, workerFile: true, fetchFile: true }));
    check('chẩn đoán: báo hỗ trợ H.264 nhưng mã hóa thử thất bại thì KHÔNG coi là dùng được H.264', vd.route !== 'h264');
    vd = await verdictOf(Object.assign({}, allNo, { wasm: true, workerFile: true, fetchFile: true }));
    check('chẩn đoán: không có H.264 nhưng có WebAssembly, Worker từ file và đọc file thì ffmpeg.wasm khả thi', vd.route === 'wasm');
    vd = await verdictOf(Object.assign({}, allNo, { wasm: true, workerBlob: true, workerImport: true, fetchFile: true }));
    check('chẩn đoán: Worker nạp được file qua blob + importScripts cũng đủ cho ffmpeg.wasm', vd.route === 'wasm');
    vd = await verdictOf(Object.assign({}, allNo, { wasm: true, workerBlob: true, fetchFile: true }));
    check('chẩn đoán: chỉ có Worker blob, không nạp được file thì ffmpeg.wasm không khả thi', vd.route === 'vp9mp4');
    vd = await verdictOf(Object.assign({}, allNo, { wasm: true, workerFile: true, fetchFile: false }));
    check('chẩn đoán: Worker file được nhưng không đọc được file cục bộ thì ffmpeg.wasm không khả thi', vd.route === 'vp9mp4');
    vd = await verdictOf(Object.assign({}, allNo, { vp9Encoded: false }));
    check('chẩn đoán: không có gì hết thì giữ WebM', vd.route === 'webm');

    await page.locator('#options-box').evaluate((el) => { el.open = true; });
    check('chẩn đoán: có nút Kiểm tra video, ô kết quả ẩn cho tới khi chạy', await page.locator('#probe-run').isVisible() && await page.locator('#probe-out').isHidden());
    await page.evaluate(() => { window.__calls = []; });
    await page.locator('#probe-run').click();
    await page.locator('#probe-out').waitFor({ state: 'visible', timeout: 30000 });
    const report = await page.locator('#probe-out').inputValue();
    check('chẩn đoán: báo cáo có phiên bản trình duyệt, WebAssembly, Worker, đọc file cục bộ',
      /Trình duyệt:/.test(report) && /WebAssembly:/.test(report) && /Worker \(blob\):/.test(report) && /Worker \(file\):/.test(report) && /Đọc file cục bộ:/.test(report));
    check('chẩn đoán: báo cáo liệt kê các codec H.264, VP9, VP8, AV1 và MediaRecorder MP4', ['avc1.42001f', 'avc1.640028', 'vp09.00.50.08', 'vp8', 'av01.0.08M.08'].every((c) => report.includes(c)) && /MediaRecorder video\/mp4/.test(report));
    check('chẩn đoán: báo cáo kết thúc bằng một kết luận rõ ràng', /Kết luận:/.test(report) && report.trim().split('\n').length > 12);
    check('chẩn đoán: nút chạy mở lại sau khi xong và ô kết quả cho chọn chữ để sao chép', !(await page.locator('#probe-run').isDisabled()) && (await page.evaluate(() => getComputedStyle(document.getElementById('probe-out')).userSelect)) !== 'none');
    check('chẩn đoán: không ghi gì vào model (không gửi lệnh nào về Ruby)', !(await page.evaluate(() => window.__calls)).some((c) => /save|export/.test(c.name)));

    {
      // Segment mới chưa có cấu kiện: lời nhắc dài xuống dòng, cột phải không tràn ngang (lỗi thử thật ở 1180 × 740)
      const vp = page.viewportSize();
      await page.setViewportSize({ width: 1180, height: 740 });
      await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [{ id: 'e1', name: 'Trống', start: 0, duration: 2, members: [], lane: 0, template: 'drop' }] }));
      await page.locator('.tl-seg').first().click();
      await page.locator('#rtab-settings').click();
      await page.waitForTimeout(100);
      const props = await page.evaluate(() => { const p = document.querySelector('.props'); return [p.scrollWidth, p.clientWidth]; });
      check('segment chưa có cấu kiện: cột phải không tràn ngang (ô Kiểu, Đảo chiều không bị cắt)', props[0] <= props[1] + 1, JSON.stringify(props));
      await page.setViewportSize(vp);
    }
    {
      // 20 nhóm: không còn cảnh báo quá 15 nhãn; Đề xuất thứ tự (chưa lưu) thì hết cảnh báo chưa có thứ tự
      const many = Array.from({ length: 20 }, (_, i) => i);
      await page.evaluate((m) => window.VGD.onTree({ nodes: m.map((i) => ({ key: 500 + i, name: 'Tấm ' + i, count: 1, ids: [500 + i], order: null, mixed: false, number: i + 1, children: [] })) }), many);
      await page.evaluate((m) => window.VGD.onScene({ parts: m.map((i) => ({ id: 500 + i, name: 'Tấm ' + i, order: null, positions: [i * 10, 0, 0, i * 10 + 5, 0, 0, i * 10, 5, 0] })) }), many);
      await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [] }));
      await page.waitForTimeout(100);
      await page.evaluate(() => window.VGD.checkDiagram());
      const before = await page.locator('#status').textContent();
      check('kiểm tra: 20 nhóm chưa có thứ tự thì báo 20, không còn cảnh báo quá 15 nhãn', before.includes('20 nhóm chưa có thứ tự') && !before.includes('nhãn'), before);
      await page.evaluate((m) => window.VGD.onSuggested({ changes: m.map((i) => ({ key: 500 + i, order: i + 1 })) }), many);
      await page.waitForTimeout(100);
      await page.evaluate(() => window.VGD.checkDiagram());
      const after = await page.locator('#status').textContent();
      check('kiểm tra: sau Đề xuất thứ tự (chưa lưu) thì không còn cảnh báo', after.includes('Không có cảnh báo'), after);
    }
    // Màu, texture và pháp tuyến mượt từ SketchUp
    await page.evaluate(() => window.VGD.reset());
    const skinScene = (extra) => Object.assign({ truncated: false, materials: [
      { name: 'Gỗ đỏ', color: [200, 30, 30], alpha: 1, texture: null },
      { name: 'Kính', color: [120, 160, 200], alpha: 0.4, texture: null }], parts: [] }, extra);
    const tri = (z) => [0, 0, z, 100, 0, z, 0, 100, z];
    const loadSkin = async () => {
      await page.evaluate((d) => window.VGD.onScene(d), skinScene({ parts: [
        { id: 61, name: 'Đỏ và thường', order: null, positions: tri(0).concat(tri(10)), mats: [0, -1] },
        { id: 62, name: 'Kính', order: null, positions: tri(20), mats: [1] },
        { id: 63, name: 'Không màu', order: null, positions: tri(30) }] }));
      await page.waitForTimeout(150);
    };
    await loadSkin();
    await page.evaluate(() => { document.getElementById('options-box').open = true; });
    const skinInfo = () => page.evaluate(() => window.VGD.__debug().skin);
    let sk = await skinInfo();
    check('màu SketchUp: mảnh có màu dùng mảng vật liệu (đỏ + màu nền cho phần chưa tô), mảnh không màu dùng một vật liệu', sk.parts[0].multi && sk.parts[0].count === 3 && !sk.parts[2].multi, JSON.stringify(sk));
    check('màu SketchUp: màu đỏ của vật liệu đúng (200, 30, 30)', sk.parts[0].colors[0] === ((200 << 16) | (30 << 8) | 30), JSON.stringify(sk.parts[0].colors));
    check('màu SketchUp: vật liệu kính trong suốt 0,4', sk.parts[1].opacity[1] === 0.4 && sk.parts[1].transparent[1] === true && sk.parts[1].opacity[0] === 1 && sk.parts[1].transparent[0] === false, JSON.stringify(sk.parts[1]));
    check('màu SketchUp: hình học chia nhóm theo vật liệu (mảnh 1 có 2 nhóm: tam giác đỏ rồi tam giác chưa tô)', sk.parts[0].groups.length === 2 && sk.parts[0].groups[0].materialIndex === 0 && sk.parts[0].groups[1].materialIndex === 2, JSON.stringify(sk.parts[0].groups));
    check('màu SketchUp: mặc định bật, ô tích trong Tùy chọn xuất', await page.locator('#skin').isChecked());
    await page.locator('#skin').uncheck();
    sk = await skinInfo();
    check('màu SketchUp: tắt ô tích thì mọi mảnh về màu của bảng màu (một vật liệu)', sk.parts.every((p) => !p.multi));
    await page.locator('#skin').check();
    sk = await skinInfo();
    check('màu SketchUp: bật lại thì có màu SketchUp', sk.parts[0].multi);
    await page.selectOption('#draw-style', 'wire');
    sk = await skinInfo();
    check('màu SketchUp: kiểu vẽ Khung cạnh không dùng màu SketchUp (chỉ có cạnh)', sk.parts.every((p) => !p.multi));
    await page.selectOption('#draw-style', 'flat');
    sk = await skinInfo();
    check('màu SketchUp: kiểu vẽ Phẳng vẫn có màu, dùng vật liệu không đổ bóng', sk.parts[0].multi && sk.parts[0].types[0] === 'MeshBasicMaterial', JSON.stringify(sk.parts[0].types));
    await page.selectOption('#draw-style', 'solid');
    sk = await skinInfo();
    check('màu SketchUp: kiểu vẽ Đặc dùng vật liệu đổ bóng', sk.parts[0].multi && sk.parts[0].types[0] === 'MeshLambertMaterial');
    await page.locator('#skin').uncheck();
    await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
    await page.reload();
    await loadSkin();
    await page.evaluate(() => { document.getElementById('options-box').open = true; });
    check('màu SketchUp: tắt rồi mở lại hộp thoại thì vẫn tắt (được nhớ), mọi mảnh về màu bảng màu', !(await page.locator('#skin').isChecked()) && (await skinInfo()).parts.every((p) => !p.multi));
    await page.locator('#skin').check();

    // Tab Môi trường: ánh sáng và vật liệu cơ bản (lưu theo model, không sửa vật liệu SketchUp)
    {
      const envInfo = () => page.evaluate(() => window.VGD.__debug().env);
      const lastUnsaved = async () => { const list = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'unsaved'); return list.length ? JSON.parse(list[list.length - 1].args[0]) : {}; };
      const slide = (id, value) => page.evaluate(([i, v]) => { const el = document.getElementById(i); el.value = v; el.dispatchEvent(new Event('input', { bubbles: true })); }, [id, value]);
      await page.evaluate(() => { window.__calls = []; document.getElementById('options-box').open = false; });
      await page.locator('#rtab-env').click();
      check('môi trường: tab Môi trường hiện bảng ánh sáng và vật liệu, ẩn tab khác', await page.locator('#rpane-env').isVisible() && (await page.locator('#rtab-env').getAttribute('aria-selected')) === 'true');
      let ev = await envInfo();
      check('môi trường: mặc định độ sáng 0,7 / 0,75, không đổ bóng, nút Lưu tắt', Math.abs(ev.sun - 0.7) < 1e-6 && Math.abs(ev.ambient - 0.75) < 1e-6 && !ev.shadows && !ev.ground && await page.locator('#env-save').isDisabled(), JSON.stringify(ev));
      await slide('env-sun', 1.5);
      await slide('env-ambient', 0.3);
      await slide('env-elevation', 90);
      ev = await envInfo();
      check('môi trường: kéo thanh trượt đổi độ sáng mặt trời và môi trường ngay', Math.abs(ev.sun - 1.5) < 1e-6 && Math.abs(ev.ambient - 0.3) < 1e-6, JSON.stringify(ev));
      check('môi trường: độ cao 90° thì mặt trời chiếu thẳng từ trên xuống', ev.sunDir[2] > 0.999, JSON.stringify(ev.sunDir));
      await slide('env-elevation', 30);
      await slide('env-azimuth', 0);
      ev = await envInfo();
      check('môi trường: hướng 0°, cao 30° thì mặt trời nằm phía +X, nghiêng 30°', Math.abs(ev.sunDir[0] - Math.cos(Math.PI / 6)) < 1e-3 && Math.abs(ev.sunDir[1]) < 1e-3 && Math.abs(ev.sunDir[2] - 0.5) < 1e-3, JSON.stringify(ev.sunDir));
      await page.waitForTimeout(400); // báo chưa lưu gửi sau 300 ms
      check('môi trường: có thay đổi thì nút Lưu môi trường bật và báo chưa lưu khi đóng', !(await page.locator('#env-save').isDisabled()) && !!(await lastUnsaved()).env);
      await page.locator('#env-shadows').click();
      ev = await envInfo();
      check('môi trường: bật Đổ bóng thì bộ vẽ đổ bóng, mặt nhận bóng hiện, mảnh đổ bóng', ev.shadows && ev.ground && ev.castShadow && (await page.locator('#env-shadows').getAttribute('aria-checked')) === 'true', JSON.stringify(ev));
      check('bóng mềm: mặc định bật (lọc mềm, bản đồ bóng 4096)', ev.soft && ev.mapSize === 4096 && (await page.locator('#env-soft').getAttribute('aria-checked')) === 'true', JSON.stringify(ev));
      await page.locator('#env-soft').click();
      ev = await envInfo();
      check('bóng mềm: tắt thì bóng thường (2048), bật lại thì về 4096', !ev.soft && ev.mapSize === 2048 && ev.saved.softShadows === false, JSON.stringify(ev));
      await page.locator('#env-soft').click();
      check('bóng mềm: bật lại', (await envInfo()).mapSize === 4096);
      // Vật liệu: danh sách theo tên SketchUp, chỉnh độ bóng / kim loại / màu / trong suốt
      check('vật liệu: danh sách có Gỗ đỏ và Kính', JSON.stringify(await page.locator('#env-mat option').evaluateAll((o) => o.map((x) => x.value))) === '["Gỗ đỏ","Kính"]');
      check('vật liệu: ô màu lấy màu SketchUp (#c81e1e)', (await page.locator('#env-color').inputValue()) === '#c81e1e');
      await slide('env-gloss', 0.8);
      await slide('env-metal', 0.5);
      sk = await skinInfo();
      check('vật liệu: chỉnh độ bóng / kim loại thì vật liệu Gỗ đỏ thành loại PBR với độ nhám 0,2, kim loại 0,5', sk.parts[0].types[0] === 'MeshStandardMaterial' && Math.abs(sk.parts[0].roughness[0] - 0.2) < 1e-6 && Math.abs(sk.parts[0].metalness[0] - 0.5) < 1e-6, JSON.stringify(sk.parts[0]));
      check('vật liệu: vật liệu khác (Kính) và phần chưa tô không đổi', sk.parts[1].types[1] === 'MeshLambertMaterial' && sk.parts[0].types[2] === 'MeshLambertMaterial', JSON.stringify(sk.parts[1].types));
      await page.locator('#env-color').evaluate((el) => { el.value = '#00ff00'; el.dispatchEvent(new Event('input', { bubbles: true })); });
      sk = await skinInfo();
      check('vật liệu: đổi màu thì mảnh đổi màu theo', sk.parts[0].colors[0] === 0x00ff00, JSON.stringify(sk.parts[0].colors));
      check('vật liệu: tên trong danh sách đánh dấu (đã chỉnh)', /đã chỉnh/.test(await page.locator('#env-mat option[value="Gỗ đỏ"]').textContent()));
      await page.selectOption('#env-mat', 'Kính');
      check('vật liệu: chọn Kính thì độ trong suốt hiện 60 %', (await page.locator('#env-clear-value').textContent()).trim() === '60 %' && await page.locator('#env-mat-reset').isDisabled());
      await slide('env-clear', 0);
      sk = await skinInfo();
      check('vật liệu: kéo trong suốt về 0 thì Kính đục hẳn', sk.parts[1].opacity[1] === 1 && sk.parts[1].transparent[1] === false, JSON.stringify(sk.parts[1]));
      await page.locator('#env-mat-reset').click();
      sk = await skinInfo();
      check('vật liệu: Đặt lại thì Kính về trong suốt 0,4 như SketchUp', sk.parts[1].opacity[1] === 0.4);
      // Bump và phát sáng (Gỗ đỏ: không có texture)
      await page.selectOption('#env-mat', 'Gỗ đỏ');
      await slide('env-bump', 0.6);
      sk = await skinInfo();
      check('bump: vật liệu không texture, nguồn Tự tạo từ texture thì chưa có bump và có lời nhắc chọn ảnh', sk.parts[0].bump[0] === null && sk.parts[0].normal[0] === null && await page.locator('#env-bump-note').isVisible(), JSON.stringify(sk.parts[0]));
      check('bump: nguồn Tự tạo thì ẩn nút Chọn ảnh và ô cỡ ảnh', await page.locator('#env-bump-pick').isHidden() && await page.locator('#env-bump-size').isHidden());
      const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==', 'base64');
      await page.selectOption('#env-bump-src', 'normal');
      await page.setInputFiles('#env-bump-file', { name: 'da_normal.png', mimeType: 'image/png', buffer: png });
      await page.waitForTimeout(300);
      ev = await envInfo();
      sk = await skinInfo();
      const tweakNow = ev.saved.materials['Gỗ đỏ'];
      check('bump: chọn ảnh Normal thì có ảnh, vật liệu dùng normalMap với độ gồ ghề đang đặt (0,6)', ev.images.length === 1 && tweakNow.bumpImage === ev.images[0] && tweakNow.bumpType === 'normal'
        && Math.abs(sk.parts[0].normal[0] - 0.6) < 1e-6 && sk.parts[0].bump[0] === null, JSON.stringify([tweakNow, sk.parts[0].normal]));
      let uvs = (await page.evaluate(() => window.VGD.__debug().uvs))[0];
      check('bump: vật liệu không texture bọc ảnh kiểu hộp (tam giác Gỗ đỏ có uv theo mm / 600, tam giác chưa tô giữ 0)', !!uvs && Math.abs(Math.abs(uvs[2]) - 50 / 600) < 1e-4 && uvs.slice(6, 12).every((v) => v === 0), JSON.stringify(uvs));
      check('bump: hiện ô Cỡ ảnh (mm) = 600 và tên ảnh', await page.locator('#env-bump-size').isVisible() && (await page.locator('#env-bump-size').inputValue()) === '600' && /đã có ảnh/.test(await page.locator('#env-bump-name').textContent()));
      await page.fill('#env-bump-size', '300');
      await page.locator('#env-bump-size').press('Enter');
      uvs = (await page.evaluate(() => window.VGD.__debug().uvs))[0];
      check('bump: cỡ ảnh 300 mm thì ảnh lặp dày gấp đôi', Math.abs(Math.abs(uvs[2]) - 50 / 300) < 1e-4, JSON.stringify(uvs.slice(0, 6)));
      await slide('env-bump', -0.4);
      sk = await skinInfo();
      check('bump: kéo sang âm thì lõm (normalScale âm)', Math.abs(sk.parts[0].normal[0] + 0.4) < 1e-6);
      await page.selectOption('#env-bump-src', 'height');
      sk = await skinInfo();
      check('bump: đổi sang Ảnh đen trắng thì dùng bumpMap, độ cao theo mm (-0,4 × 5)', Math.abs(sk.parts[0].bump[0] + 2) < 1e-6 && sk.parts[0].normal[0] === null, JSON.stringify(sk.parts[0].bump));
      // Phát sáng
      check('phát sáng: mặc định tắt, ẩn màu và cường độ', (await page.locator('#env-glow').getAttribute('aria-checked')) === 'false' && await page.locator('#env-glow-power').isHidden());
      await page.locator('#env-glow').click();
      sk = await skinInfo();
      check('phát sáng: bật thì mặt tự sáng theo màu vật liệu, cường độ 1', sk.parts[0].emissive[0] === 0x00ff00 && sk.parts[0].emissiveIntensity[0] === 1 && await page.locator('#env-glow-power').isVisible(), JSON.stringify([sk.parts[0].emissive, sk.parts[0].emissiveIntensity]));
      await slide('env-glow-power', 3);
      await page.locator('#env-glow-color').evaluate((el) => { el.value = '#ffcc00'; el.dispatchEvent(new Event('input', { bubbles: true })); });
      sk = await skinInfo();
      check('phát sáng: đổi cường độ 3 và màu vàng', sk.parts[0].emissiveIntensity[0] === 3 && sk.parts[0].emissive[0] === 0xffcc00);
      await page.waitForTimeout(400);
      const unsavedEnv = await lastUnsaved();
      check('bump: báo chưa lưu gửi kèm ảnh bump đang dùng', !!unsavedEnv.env_images && Object.keys(unsavedEnv.env_images).length === 1 && /^data:image\/jpeg;base64,/.test(Object.values(unsavedEnv.env_images)[0]));
      // Lưu
      await page.locator('#env-save').click();
      const saved = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_env').pop();
      const savedEnv = saved ? JSON.parse(saved.args[0]).env : null;
      check('môi trường: Lưu gửi kèm ảnh bump (chỉ ảnh đang dùng)', !!saved && Object.keys(JSON.parse(saved.args[0]).images).length === 1);
      check('môi trường: Lưu gửi save_env có ánh sáng và vật liệu đã chỉnh (chỉ Gỗ đỏ)', !!savedEnv && savedEnv.shadows === true && savedEnv.sun === 1.5 && savedEnv.azimuth === 0
        && JSON.stringify(Object.keys(savedEnv.materials)) === '["Gỗ đỏ"]' && savedEnv.materials['Gỗ đỏ'].color === '#00ff00', JSON.stringify(savedEnv));
      await page.waitForTimeout(400);
      check('môi trường: sau khi lưu thì nút Lưu tắt, không còn báo chưa lưu', await page.locator('#env-save').isDisabled() && !(await lastUnsaved()).env);
      // Nhận từ model (mở lại): dữ liệu sai bị bỏ, phần đúng giữ
      await page.evaluate(() => window.VGD.onEnv({ env: { azimuth: 90, elevation: 200, sun: 'x', shadows: false, materials: { 'Kính': { opacity: 1, color: 'đỏ' }, '': { color: '#ffffff' } } },
        images: { b1: 'data:image/png;base64,AA', 'x y': 'data:image/png;base64,AA', b2: 'javascript:1' } }));
      ev = await envInfo();
      check('môi trường: nhận từ model thì giới hạn độ cao 90°, giá trị sai về mặc định, màu sai bị bỏ', ev.saved.azimuth === 90 && ev.saved.elevation === 90 && ev.saved.sun === 0.7 && !ev.shadows && !ev.ground
        && JSON.stringify(ev.saved.materials) === '{"Kính":{"opacity":1}}' && JSON.stringify(ev.images) === '["b1"]', JSON.stringify(ev));
      sk = await skinInfo();
      check('môi trường: nhận từ model thì dựng lại vật liệu (Gỗ đỏ về màu gốc, Kính đục)', sk.parts[0].colors[0] === ((200 << 16) | (30 << 8) | 30) && sk.parts[1].opacity[1] === 1, JSON.stringify(sk.parts.map((p) => p.colors)));
      await page.locator('#env-light-reset').click();
      ev = await envInfo();
      check('môi trường: Đặt lại ánh sáng về mặc định (giữ vật liệu)', ev.saved.azimuth === 297 && ev.saved.elevation === 53 && Object.keys(ev.saved.materials).length === 1);
      await page.evaluate(() => window.VGD.onEnv({ env: null }));
      await page.locator('#rtab-settings').click();
    }

    // Pháp tuyến mượt: mặt cong dùng pháp tuyến SketchUp, mặt phẳng tự tính
    const curvedNormals = [0, 0, 1, 0.6, 0, 0.8, 0, 0.6, 0.8];
    await page.evaluate((n) => window.VGD.onScene({ truncated: false, materials: [], parts: [
      { id: 61, name: 'Ống', order: null, positions: [0, 0, 0, 100, 0, 0, 0, 100, 0], normals: n },
      { id: 62, name: 'Tấm', order: null, positions: [0, 0, 50, 100, 0, 50, 0, 100, 50] }] }), curvedNormals);
    await page.waitForTimeout(150);
    const normalInfo = await page.evaluate(() => window.VGD.__debug().normals);
    check('pháp tuyến: mảnh cong giữ đúng pháp tuyến SketchUp gửi (không bị tính lại thành pháp tuyến phẳng)', Math.abs(normalInfo[0][3] - 0.6) < 1e-6 && Math.abs(normalInfo[0][5] - 0.8) < 1e-6, JSON.stringify(normalInfo[0]));
    check('pháp tuyến: mảnh phẳng không gửi pháp tuyến thì vẫn có pháp tuyến tự tính (hướng +Z)', Math.abs(normalInfo[1][2] - 1) < 1e-6 || Math.abs(normalInfo[1][2] + 1) < 1e-6);
    // Texture: vật liệu có ảnh thì có map, màu trắng (không nhân tối ảnh), mảnh có uv
    const pixel = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    await page.evaluate((u) => window.VGD.onScene({ truncated: false, materials: [{ color: [90, 60, 30], alpha: 1, texture: u }], parts: [
      { id: 71, name: 'Gỗ', order: null, positions: [0, 0, 0, 100, 0, 0, 0, 100, 0], uvs: [0, 0, 1, 0, 0, 1], mats: [0] }] }), pixel);
    await page.waitForTimeout(200);
    const texInfo = await page.evaluate(() => {
      const part = window.VGD.__debug();
      return part.skin.parts[0];
    });
    check('texture: vật liệu có texture dùng màu trắng và có ảnh (map)', texInfo.multi && texInfo.colors[0] === 0xffffff && texInfo.hasMap[0] === true, JSON.stringify(texInfo));
    check('texture: mảnh có tọa độ uv', (await page.evaluate(() => window.VGD.__debug().hasUv))[0] === true);
    await page.evaluate(() => window.VGD.onScene({ truncated: false, materials: [], parts: [] }));

    const stageWidth = () => page.evaluate(() => document.querySelector('.view-stage').getBoundingClientRect().width);
    const w0 = await stageWidth();
    await page.locator('#hide-left').click();
    await page.waitForTimeout(80);
    const w1 = await stageWidth();
    await page.locator('#hide-right').click();
    await page.waitForTimeout(80);
    const w2 = await stageWidth();
    check('ẩn cột trái rồi cột phải: khung 3D rộng ra từng bước', w1 > w0 + 150 && w2 > w1 + 150, JSON.stringify([w0, w1, w2]));
    check('ẩn cột: nút ở trạng thái đang ẩn và không chồng trang', (await page.locator('#hide-left').getAttribute('aria-pressed')) === 'true'
      && !(await page.evaluate(() => document.documentElement.scrollWidth > innerWidth)));
    await page.locator('#hide-left').click();
    await page.locator('#hide-right').click();
    await page.waitForTimeout(80);
    check('hiện lại hai cột: khung 3D về độ rộng cũ', Math.abs((await stageWidth()) - w0) < 3);

    await page.locator('#export-head').click();
    check('thẻ Xuất: bấm tiêu đề thì gập lại, nội dung ẩn', await page.locator('#export-body').isHidden());
    await page.locator('#export-head').click();
    check('thẻ Xuất: bấm lại thì mở, có nút SVG, Ảnh, Video và Tùy chọn xuất', await page.locator('#export-body').isVisible() && (await page.locator('#export-body button', { hasText: /^Video$/ }).count()) === 1 && (await page.locator('#options-box').count()) === 1);
  }

  // ---- Bố cục 3 cột + timeline: thanh chia kéo được, nhớ cỡ, khung 3D lớn ----
  {
    await page.setViewportSize({ width: 1040, height: 780 });
    await page.evaluate(() => { localStorage.removeItem('vgd.render.sizes'); });
    await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
    await page.reload();
    await page.waitForTimeout(150);
    const widths = () => page.evaluate(() => ({
      left: document.querySelector('.side').getBoundingClientRect().width,
      view: document.querySelector('.view-stage').getBoundingClientRect().width,
      viewH: document.querySelector('.view-stage').getBoundingClientRect().height,
      right: document.querySelector('.props').getBoundingClientRect().width,
      tl: document.getElementById('timeline').getBoundingClientRect().height
    }));
    const w0 = await widths();
    check('bố cục: mặc định khung 3D lớn nhất (rộng ≥ 400 px, cao ≥ 300 px ở 1040 × 780)', w0.view >= 400 && w0.viewH >= 300, JSON.stringify(w0));
    check('bố cục: mặc định có ba cột và dải timeline (cây, khung 3D, thuộc tính, timeline)', w0.left > 200 && w0.right > 200 && w0.tl > 150);

    const sp = await page.locator('#split-left').boundingBox();
    await page.mouse.move(sp.x + 3, sp.y + 200);
    await page.mouse.down();
    await page.mouse.move(sp.x + 3 + 40, sp.y + 200, { steps: 4 });
    await page.mouse.up();
    await page.waitForTimeout(80);
    const w1 = await widths();
    check('kéo thanh chia cột cây sang phải 40 px thì cột cây rộng thêm ~40 px', Math.abs((w1.left - w0.left) - 40) < 3, JSON.stringify([w0.left, w1.left]));
    check('kéo thanh chia cột cây thì khung 3D thu lại đúng phần đó (không đè)', Math.abs((w0.view - w1.view) - 40) < 3);

    const spr = await page.locator('#split-right').boundingBox();
    await page.mouse.move(spr.x + 3, spr.y + 200);
    await page.mouse.down();
    await page.mouse.move(spr.x + 3 - 50, spr.y + 200, { steps: 4 });
    await page.mouse.up();
    await page.waitForTimeout(80);
    const w2 = await widths();
    check('kéo thanh chia cột thuộc tính sang trái 50 px thì cột thuộc tính rộng thêm ~50 px', Math.abs((w2.right - w1.right) - 50) < 3, JSON.stringify([w1.right, w2.right]));

    const spt = await page.locator('#split-tl').boundingBox();
    await page.mouse.move(spt.x + 200, spt.y + 3);
    await page.mouse.down();
    await page.mouse.move(spt.x + 200, spt.y + 3 - 30, { steps: 4 });
    await page.mouse.up();
    await page.waitForTimeout(80);
    const w3 = await widths();
    check('kéo thanh chia timeline lên 30 px thì dải timeline cao thêm ~30 px', Math.abs((w3.tl - w2.tl) - 30) < 3, JSON.stringify([w2.tl, w3.tl]));

    // Giới hạn: kéo quá mức thì cột dừng ở mức tối thiểu, khung 3D vẫn còn chỗ
    const spl = await page.locator('#split-left').boundingBox();
    await page.mouse.move(spl.x + 3, spl.y + 200);
    await page.mouse.down();
    await page.mouse.move(spl.x + 3 + 900, spl.y + 200, { steps: 6 });
    await page.mouse.up();
    await page.waitForTimeout(80);
    const w4 = await widths();
    check('kéo quá mức: khung 3D không nhỏ hơn 240 px (cột khác tự co lại)', w4.view >= 239);

    // Bàn phím: thanh chia lấy tiêu điểm và đổi cỡ bằng mũi tên
    await page.locator('#split-left').focus();
    await page.keyboard.press('ArrowLeft');
    await page.waitForTimeout(60);
    const w5 = await widths();
    check('bàn phím: mũi tên trái trên thanh chia cột cây thu hẹp cột 16 px', Math.abs((w4.left - w5.left) - 16) < 3, JSON.stringify([w4.left, w5.left]));

    // Nhớ cỡ sau khi mở lại; nhấp đúp về mặc định
    const saved = await page.evaluate(() => localStorage.getItem('vgd.render.sizes'));
    check('nhớ cỡ: cỡ được ghi vào localStorage (có khóa left, right, tl)', !!saved && JSON.parse(saved).left && JSON.parse(saved).right && JSON.parse(saved).tl);
    await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
    await page.reload();
    await page.waitForTimeout(150);
    const w6 = await widths();
    check('nhớ cỡ: mở lại hộp thoại thì cột và dải timeline giữ cỡ đã kéo', Math.abs(w6.left - w5.left) < 2 && Math.abs(w6.right - w3.right) < 2 && Math.abs(w6.tl - w3.tl) < 2, JSON.stringify([w5.left, w6.left, w3.tl, w6.tl]));
    await page.locator('#split-left').dblclick();
    await page.waitForTimeout(80);
    const w7 = await widths();
    check('nhấp đúp thanh chia cột cây thì trả về độ rộng mặc định (230 px)', Math.abs(w7.left - 230) < 2, JSON.stringify(w7));

    // Cỡ nhỏ nhất 800 × 640: không tràn ngang, timeline và khung 3D còn trong cửa sổ
    await page.setViewportSize({ width: 800, height: 640 });
    await page.waitForTimeout(150);
    const small = await page.evaluate(() => ({
      overflowX: document.documentElement.scrollWidth > innerWidth + 1,
      tlBottom: document.getElementById('timeline').getBoundingClientRect().bottom <= innerHeight + 1,
      viewH: document.querySelector('.view-stage').getBoundingClientRect().height,
      viewW: document.querySelector('.view-stage').getBoundingClientRect().width
    }));
    check('ở 800 × 640 không tràn ngang, dải timeline nằm trong cửa sổ, khung 3D còn đủ chỗ', !small.overflowX && small.tlBottom && small.viewH >= 200 && small.viewW >= 240, JSON.stringify(small));
    await page.setViewportSize({ width: 1040, height: 780 });
    await page.evaluate(() => { localStorage.removeItem('vgd.render.sizes'); });
    await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
    await page.reload();
    await page.waitForTimeout(120);
  }

  // ---- Bố cục và theme (chặn tái phát lỗi vỡ bố cục khi hẹp, token không tồn tại, ô chọn kiểu mặc định) ----
  const fs = require('fs');
  const themeDir = path.resolve(__dirname, '../runtime/vgd_render/ui/vgd-theme');
  const themeCss = fs.readFileSync(path.join(themeDir, 'vgd-theme.css'), 'utf8') + fs.readFileSync(path.join(themeDir, 'vgd-controls.css'), 'utf8');
  const dialogCss = fs.readFileSync(path.resolve(__dirname, '../runtime/vgd_render/ui/dialog.css'), 'utf8');
  const defined = new Set([...themeCss.matchAll(/(--vgd-[a-z-]+)\s*:/g)].map((m) => m[1]));
  const used = [...new Set([...dialogCss.matchAll(/var\((--vgd-[a-z-]+)/g)].map((m) => m[1]))];
  const missing = used.filter((name) => !defined.has(name));
  check('theme: mọi token --vgd-* dùng trong dialog.css đều có trong vgd-theme.css hoặc vgd-controls.css' + (missing.length ? ' (thiếu ' + missing.join(', ') + ')' : ''), missing.length === 0);
  check('theme: dialog.css không có màu hex cứng', !/#[0-9a-fA-F]{3,8}\b/.test(dialogCss));
  check('theme: nạp chuẩn điều khiển dùng chung vgd-controls.css',
    await page.evaluate(() => [...document.styleSheets].some((sheet) => (sheet.href || '').endsWith('vgd-theme/vgd-controls.css'))));

  await page.evaluate((data) => window.VGD.onTree(data), sample);
  await page.evaluate((data) => window.VGD.onScene(data), scene);
  for (const [width, height] of [[980, 760], [800, 640], [1280, 800]]) {
    await page.setViewportSize({ width, height });
    await page.waitForTimeout(250);
    const lay = await page.evaluate(() => {
      const box = (selector) => document.querySelector(selector).getBoundingClientRect();
      const controls = box('.transport');
      const stray = [...document.querySelectorAll('.transport button')]
        .filter((el) => el.offsetParent !== null)
        .filter((el) => { const r = el.getBoundingClientRect(); return r.right > controls.right + 1 || r.left < controls.left - 1; })
        .map((el) => el.id || el.textContent.trim());
      const root = document.documentElement;
      return {
        overflowX: root.scrollWidth > innerWidth, overflowY: root.scrollHeight > innerHeight,
        tree: box('.tree-wrap').height, stage: box('.view-stage').height, stray: stray,
        footerInView: box('footer').bottom <= innerHeight + 1
      };
    });
    const tag = width + 'x' + height;
    check('bố cục ' + tag + ': không tràn trang', !lay.overflowX && !lay.overflowY);
    check('bố cục ' + tag + ': danh sách cây còn đủ chỗ (>= 50 px) và khung 3D (>= 200 px)', lay.tree >= 50 && lay.stage >= 200);
    check('bố cục ' + tag + ': không điều khiển nào bị cắt mép' + (lay.stray.length ? ' (' + lay.stray.join(', ') + ')' : ''), lay.stray.length === 0);
    check('bố cục ' + tag + ': chân cửa sổ nằm trong khung nhìn', lay.footerInView);
  }

  const parts = await page.evaluate(() => [...document.querySelectorAll('.combo')].map((combo) => {
    const kids = [...combo.children].map((el) => el.tagName);
    const [button, select] = combo.children;
    return { kids: kids.join(','), sameRow: Math.abs(button.getBoundingClientRect().top - select.getBoundingClientRect().top) < 3,
             touching: Math.abs(button.getBoundingClientRect().right - select.getBoundingClientRect().left) < 2 };
  }));
  check('xuất: ô chọn định dạng ghép liền với nút Ảnh và nút Video', parts.length === 2 && parts.every((c) => c.kids === 'BUTTON,SELECT' && c.sameRow && c.touching));

  const themed = async (colorScheme) => {
    await page.emulateMedia({ colorScheme });
    await page.evaluate(() => localStorage.removeItem('vgd.render.theme'));
    await page.waitForTimeout(400); // localStorage ghi nền chậm: chờ rồi mới tải lại
    await page.reload();
    return page.evaluate(() => {
      const probe = (token) => { const el = document.createElement('div'); el.style.background = 'var(' + token + ')'; document.body.append(el); const c = getComputedStyle(el).backgroundColor; el.remove(); return c; };
      const style = (selector, prop) => getComputedStyle(document.querySelector(selector))[prop];
      return {
        selectBg: style('#explode-dir', 'backgroundColor'), surface: probe('--vgd-surface'),
        bg: probe('--vgd-bg'), body: style('body', 'backgroundColor'),
        selectAppearance: style('#explode-dir', 'appearance'), checkAppearance: style('#explode-auto', 'appearance'),
        saveBg: style('#tl-save', 'backgroundColor'), accent: probe('--vgd-accent'),
        quietBg: style('.toolbar button', 'backgroundColor'), elevated: probe('--vgd-elevated')
      };
    });
  };
  for (const scheme of ['light', 'dark']) {
    const t = await themed(scheme);
    check('theme ' + scheme + ': nền cửa sổ theo token', t.body === t.bg);
    check('theme ' + scheme + ': ô chọn có nền theo token (không trong suốt, không kiểu mặc định)', t.selectBg === t.surface && t.selectAppearance === 'none');
    check('theme ' + scheme + ': ô tick dùng kiểu chung (appearance none)', t.checkAppearance === 'none');
    check('theme ' + scheme + ': nút chính dùng màu nhấn, nút phụ dùng nền trung tính', t.saveBg === t.accent && t.quietBg === t.elevated);
  }
  await page.emulateMedia({ colorScheme: 'light' });

  {
  // ---- Timeline beta.15: phủ hết bề ngang, quét chọn nhiều, kéo bước vào timeline, cập nhật từ thứ tự ----
  const tlState = () => page.evaluate(() => window.VGD.__timeline());
  const tlSegs = async () => (await tlState()).segments;
  const tlBlock = (id) => page.locator('.tl-seg[data-id="' + id + '"]');
  const nodes15 = [
    { key: 61, name: 'Đáy', count: 1, ids: [61], order: 1, mixed: false, number: 1, children: [] },
    { key: 62, name: 'Hông', count: 1, ids: [62], order: 2, mixed: false, number: 2, children: [] },
    { key: 63, name: 'Nóc', count: 1, ids: [63], order: 3, mixed: false, number: 3, children: [] }
  ];
  const seed15 = [
    { id: 's1', name: 'Đáy tủ', start: 0, duration: 3, members: [61], lane: 0 },
    { id: 's2', name: 'Hông', start: 4, duration: 3, members: [62], lane: 0 },
    { id: 's3', name: 'Nóc', start: 0, duration: 3, members: [63, 'g9001-9002'], lane: 1 }
  ];
  const load15 = async (list, tree) => {
    await page.evaluate((d) => window.VGD.onTree({ nodes: d }), tree || nodes15);
    await page.evaluate(() => window.VGD.onScene({ truncated: false, parts: [] }));
    await page.evaluate((p2) => window.VGD.onSegments(p2), { segments: list, stored: true, missing: 0 });
    await page.waitForTimeout(120);
  };
  const GUT = 58, PX = 40, ROW = 28;
  const lanesBox = () => page.locator('#tl-lanes').boundingBox();
  const mouseAt = async (t, laneY) => { const b = await lanesBox(); return { x: b.x + GUT + t * PX, y: b.y + laneY }; };
  const drag = async (from, to) => {
    await page.mouse.move(from.x, from.y);
    await page.mouse.down();
    await page.mouse.move((from.x + to.x) / 2, (from.y + to.y) / 2, { steps: 3 });
    await page.mouse.move(to.x, to.y, { steps: 3 });
    await page.mouse.up();
  };

  // A) Dải thời gian phủ hết bề ngang
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.waitForTimeout(250);
  await load15(seed15);
  const fill = () => page.evaluate(() => {
    const scroll = document.getElementById('tl-scroll').getBoundingClientRect();
    const rows = document.querySelectorAll('#tl-lanes .tl-lane');
    const last = rows[rows.length - 1].getBoundingClientRect();
    const ruler = document.getElementById('tl-ruler').getBoundingClientRect();
    return { scrollRight: scroll.right, laneRight: last.right, rulerRight: ruler.right, hasHScroll: document.getElementById('tl-scroll').scrollWidth > document.getElementById('tl-scroll').clientWidth + 1 };
  });
  let f = await fill();
  check('timeline beta.15: làn và thước thời gian phủ hết bề ngang bảng (cửa sổ 1280)', f.laneRight >= f.scrollRight - 2 && f.rulerRight >= f.scrollRight - 2, JSON.stringify(f));
  await page.setViewportSize({ width: 1800, height: 800 });
  await page.waitForTimeout(400);
  f = await fill();
  check('timeline beta.15: mở rộng cửa sổ (1800) thì dải vẽ lại và vẫn phủ hết bề ngang', f.laneRight >= f.scrollRight - 2 && f.rulerRight >= f.scrollRight - 2, JSON.stringify(f));
  await page.setViewportSize({ width: 1280, height: 800 });
  await page.waitForTimeout(400);

  // B) Quét chọn
  const free = await mouseAt(11, 2 * ROW + 10); // làn trống (làn 3) ở giây 11
  await drag(free, await mouseAt(0.2, 4));
  let st = await tlState();
  check('quét chọn: kéo khung từ chỗ trống phủ cả ba segment thì chọn cả ba', st.selection.length === 3 && (await page.locator('.tl-seg.selected').count()) === 3, JSON.stringify(st.selection));
  check('quét chọn: khung quét biến mất sau khi nhả chuột', (await page.locator('.tl-marquee').count()) === 0);
  check('quét chọn: nhiều segment thì ô thuộc tính khóa tên / thời điểm / làn và có ghi chú', (await page.locator('#tl-name').isDisabled()) && (await page.locator('#tl-start').isDisabled()) && !(await page.locator('#tl-multi').isHidden()));
  await drag(await mouseAt(8, 14), await mouseAt(3.5, 14));
  st = await tlState();
  check('quét chọn: khung chỉ giao với Hông (làn 1, từ giây 4) thì chỉ chọn segment đó', st.selection.length === 1 && st.selection[0] === 's2', JSON.stringify(st.selection));
  await page.mouse.click((await mouseAt(11, 2 * ROW + 10)).x, (await mouseAt(11, 2 * ROW + 10)).y);
  check('quét chọn: bấm chỗ trống bỏ chọn', (await tlState()).selection.length === 0);
  await tlBlock('s1').click();
  await tlBlock('s3').click({ modifiers: ['Control'] });
  check('chọn nhiều: Ctrl + bấm thêm segment vào lựa chọn', (await tlState()).selection.join() === 's1,s3');
  await tlBlock('s1').click({ modifiers: ['Control'] });
  check('chọn nhiều: Ctrl + bấm segment đang chọn thì bỏ nó khỏi lựa chọn', (await tlState()).selection.join() === 's3');
  await page.keyboard.press('Escape');

  // C) Kéo dời cả nhóm
  await tlBlock('s2').click();
  await tlBlock('s3').click({ modifiers: ['Shift'] });
  const sBox = await tlBlock('s2').boundingBox();
  await drag({ x: sBox.x + 30, y: sBox.y + 10 }, { x: sBox.x + 30 + 4 * PX, y: sBox.y + 10 });
  const moved = await tlSegs();
  const at = (id) => moved.find((x) => x.id === id);
  check('chọn nhiều: kéo một segment trong nhóm thì cả nhóm dời cùng khoảng (Hông 8 giây, Nóc 4 giây, làn giữ nguyên)', at('s2').start === 8 && at('s3').start === 4 && at('s2').lane === 0 && at('s3').lane === 1 && at('s1').start === 0, JSON.stringify(moved.map((x) => [x.id, x.start, x.lane])));
  check('chọn nhiều: sau khi dời nhóm vẫn được chọn', (await tlState()).selection.length === 2);
  await page.locator('#tl-undo').click();
  check('chọn nhiều: Hoàn tác trả cả nhóm về chỗ cũ trong một lần', (await tlSegs()).find((x) => x.id === 's2').start === 4 && (await tlSegs()).find((x) => x.id === 's3').start === 0);
  // dời nhóm vào chỗ đè segment ngoài nhóm: từ chối cả nhóm
  await tlBlock('s1').click();
  await tlBlock('s3').click({ modifiers: ['Control'] });
  const s3Box = await tlBlock('s3').boundingBox();
  const beforeBad = JSON.stringify(await tlSegs());
  await drag({ x: s3Box.x + 30, y: s3Box.y + 10 }, { x: s3Box.x + 30 + 4 * PX, y: s3Box.y + 10 });
  check('chọn nhiều: dời nhóm vào chỗ đè segment ngoài nhóm thì từ chối cả nhóm, không đổi gì', JSON.stringify(await tlSegs()) === beforeBad);

  // D) Thao tác cả nhóm: sao chép, dán, nhân bản, cắt, xóa, đổi mẫu hàng loạt
  await tlBlock('s2').click();
  await tlBlock('s3').click({ modifiers: ['Control'] });
  await segKey('Control+c');
  await segKey('Control+v');
  let list = await tlSegs();
  check('chọn nhiều: Sao chép rồi Dán nhóm thêm đúng 2 segment và chọn luôn hai bản mới', list.length === 5 && (await tlState()).selection.length === 2 && !(await tlState()).selection.includes('s2'));
  await segKey('Control+d');
  check('chọn nhiều: Nhân bản nhóm thêm 2 segment nữa, không chồng nhau trên cùng làn', (await tlSegs()).length === 7 && (await tlSegs()).every((a, i, all) => all.every((b, j) => i >= j || a.lane !== b.lane || a.start + a.duration <= b.start + 1e-9 || b.start + b.duration <= a.start + 1e-9)));
  await segKey('Delete');
  check('chọn nhiều: Xóa nhóm bỏ đúng các segment đang chọn', (await tlSegs()).length === 5);
  await page.locator('#tl-undo').click();
  await page.locator('#tl-undo').click();
  await page.locator('#tl-undo').click();
  check('chọn nhiều: Hoàn tác từng bước trở về đúng 3 segment ban đầu', (await tlSegs()).length === 3);
  await load15(seed15);
  await tlBlock('s1').click();
  await tlBlock('s2').click({ modifiers: ['Control'] });
  await tplClick('drop');
  const tpl = await tlSegs();
  check('chọn nhiều: đổi mẫu chuyển động áp dụng cho cả nhóm đang chọn, không đụng segment ngoài', tpl.find((x) => x.id === 's1').template === 'drop' && tpl.find((x) => x.id === 's2').template === 'drop' && tpl.find((x) => x.id === 's3').template !== 'drop');
  await page.locator('#tl-easing').selectOption('linear');
  check('chọn nhiều: đổi easing hàng loạt', (await tlSegs()).filter((x) => x.easing === 'linear').map((x) => x.id).sort().join() === 's1,s2');
  await segKey('Delete');
  await page.locator('#tl-undo').click();

  await page.setViewportSize({ width: 980, height: 760 });
  await page.waitForTimeout(250);
  }

  {
  // ---- Scene (beta.16): góc nhìn + nhóm đang ẩn, ảnh thu nhỏ, lưu trong model ----
  await page.locator('#tab-tree').click(); // nút mắt nằm ở tab Object
  await page.setViewportSize({ width: 1040, height: 780 });
  await page.waitForTimeout(250);
  const cube16 = (x, y, z, w) => {
    const v = [[x, y, z], [x + w, y, z], [x + w, y + w, z], [x, y + w, z], [x, y, z + w], [x + w, y, z + w], [x + w, y + w, z + w], [x, y + w, z + w]];
    const f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]];
    return f.flatMap((t) => t.flatMap((i) => v[i]));
  };
  const names16 = ['Đáy', 'Hông', 'Nóc'];
  const tree16 = { nodes: [
    { key: 100, name: 'Tủ', count: 1, ids: [100], order: null, mixed: false, number: null, children: names16.map((name, i) => ({ key: 71 + i, name, count: 1, ids: [71 + i], order: i + 1, mixed: false, number: i + 1, children: [] })) }
  ] };
  const scene16 = { truncated: false, parts: names16.map((name, i) => ({ id: 71 + i, name, order: i + 1, positions: cube16(i * 600, 0, 0, 400) })) };
  const sc = () => page.evaluate(() => window.VGD.__scenes());
  await page.evaluate((d) => window.VGD.onTree(d), tree16);
  await page.evaluate((d) => window.VGD.onScene(d), scene16);
  await page.evaluate(() => window.VGD.onScenes({ scenes: [], missing: 0 }));
  await page.waitForTimeout(200);
  if ((await page.locator('#tab-scenes').getAttribute('aria-expanded')) === 'false') await page.locator('#tab-scenes').click();
  if ((await page.locator('#tab-tags').getAttribute('aria-expanded')) === 'false') await page.locator('#tab-tags').click();
  check('scene: mở thẻ thì thấy danh sách trống kèm hướng dẫn, Lưu scene khóa', !(await page.locator('#sc-empty').isHidden()) && (await page.locator('#sc-save').isDisabled()) && (await page.locator('.sc-row').count()) === 0);
  check('scene: Cập nhật, Nhân bản, Xóa khóa khi chưa chọn scene', (await page.locator('#sc-update').isDisabled()) && (await page.locator('#sc-dup').isDisabled()) && (await page.locator('#sc-del').isDisabled()));

  // Nút mắt trong Cây
  check('ẩn nhóm: mỗi nhóm có hình học và nhóm cha của nó có nút mắt', (await page.locator('#tree .eye').count()) === 4);
  await page.locator('#tree .eye[data-key="72"]').click();
  check('ẩn nhóm: bấm mắt Hông thì nhóm đó ẩn (nút bật, dòng mờ), "Hiện tất cả" bật', (await sc()).hidden.join() === '72' && (await page.locator('#tree .eye[data-key="72"]').getAttribute('aria-pressed')) === 'true' && !(await page.locator('#sc-showall').isDisabled()));
  await page.locator('#tree .eye[data-key="100"]').click();
  check('ẩn nhóm: bấm mắt nhóm cha thì ẩn mọi nhóm con (đang ẩn một phần thì ẩn nốt)', (await sc()).hidden.sort().join() === '71,72,73');
  await page.locator('#tree .eye[data-key="100"]').click();
  check('ẩn nhóm: bấm lần nữa thì hiện lại cả ba', (await sc()).hidden.length === 0);
  await page.locator('#tree .eye[data-key="72"]').click();
  // Thêm scene
  await page.locator('#sc-add').click();
  let st = await sc();
  check('scene: + Scene lưu góc nhìn, nhóm đang ẩn (Hông) và ảnh thu nhỏ jpeg; chọn sẵn scene mới; chưa lưu thì Lưu scene bật', st.scenes.length === 1 && st.scenes[0].name === 'Scene 1' && st.scenes[0].hidden.join() === '72' && /^data:image\/jpeg;base64,/.test(st.scenes[0].thumb) && st.scenes[0].thumb.length > 300 && st.selected === st.scenes[0].id && st.dirty && !(await page.locator('#sc-save').isDisabled()), JSON.stringify([st.scenes.length, st.scenes[0] && st.scenes[0].hidden, st.scenes[0] && st.scenes[0].thumb.length]));
  // Khung 3D thật sự không vẽ nhóm ẩn: ảnh thu nhỏ cùng góc nhìn khác nhau khi hiện / ẩn Hông, và giống nhau khi trở lại cùng trạng thái
  const thumb0 = (await sc()).scenes[0].thumb;
  await page.locator('#sc-showall').click();
  await page.locator('#sc-update').click();
  const thumbAll = (await sc()).scenes[0].thumb;
  await page.locator('#tree .eye[data-key="72"]').click();
  await page.locator('#sc-update').click();
  const thumbBack = (await sc()).scenes[0].thumb;
  check('ẩn nhóm: ảnh thu nhỏ khi hiện đủ khác khi ẩn Hông, và ẩn lại thì giống ảnh ban đầu', thumbAll !== thumb0 && thumbBack === thumb0, [thumb0.length, thumbAll.length, thumbBack.length].join());
  check('scene: hàng scene có ảnh thu nhỏ, tên và được tô sáng (khớp góc nhìn hiện tại)', (await page.locator('.sc-row .sc-thumb').getAttribute('src')).startsWith('data:image/jpeg') && (await page.locator('.sc-row.active').count()) === 1);
  check('scene: danh sách đã có scene thì ẩn dòng hướng dẫn', await page.locator('#sc-empty').isHidden());

  // Scene thứ hai: góc nhìn khác, hiện hết
  await page.locator('#viewpoint').selectOption('back_left');
  await page.locator('#sc-showall').click();
  await page.waitForTimeout(100);
  check('scene: đổi góc nhìn và hiện tất cả thì scene 1 hết được tô sáng', (await page.locator('.sc-row.active').count()) === 0);
  await page.locator('#sc-add').click();
  st = await sc();
  const view2 = await page.evaluate(() => window.VGD.__debug().viewState);
  check('scene: scene 2 nhớ góc nhìn mới và không có nhóm ẩn', st.scenes.length === 2 && st.scenes[1].name === 'Scene 2' && st.scenes[1].hidden.length === 0 && Math.abs(st.scenes[1].theta - view2.theta) < 1e-9 && st.scenes[0].theta !== st.scenes[1].theta);

  // Bấm scene để áp dụng
  await page.locator('.sc-row').nth(0).click();
  await page.waitForTimeout(150);
  const view1 = await page.evaluate(() => window.VGD.__debug().viewState);
  st = await sc();
  check('scene: bấm scene 1 thì khung 3D về đúng góc nhìn đã lưu và ẩn lại đúng nhóm Hông', Math.abs(view1.theta - st.scenes[0].theta) < 1e-9 && Math.abs(view1.dist - st.scenes[0].dist) < 1e-6 && st.hidden.join() === '72' && st.selected === st.scenes[0].id);
  check('scene: bấm scene thì nút mắt của Hông bật lại và scene đó được tô sáng', (await page.locator('#tree .eye[data-key="72"]').getAttribute('aria-pressed')) === 'true' && (await page.locator('.sc-row.active').count()) === 1 && (await page.locator('.sc-row').nth(0).getAttribute('class')).includes('active'));
  await page.locator('.sc-row').nth(1).click();
  check('scene: bấm scene 2 thì hiện lại mọi nhóm', (await sc()).hidden.length === 0);

  // Cập nhật theo góc nhìn hiện tại
  await page.locator('.sc-row').nth(0).click();
  await page.locator('#viewpoint').selectOption('front_right');
  await page.locator('#tree .eye[data-key="73"]').click();
  await page.locator('#sc-update').click();
  st = await sc();
  const view3 = await page.evaluate(() => window.VGD.__debug().viewState);
  check('scene: Cập nhật ghi đè góc nhìn và nhóm ẩn (Hông + Nóc) nhưng giữ tên và vị trí', st.scenes[0].name === 'Scene 1' && Math.abs(st.scenes[0].theta - view3.theta) < 1e-9 && st.scenes[0].hidden.sort().join() === '72,73' && st.scenes.length === 2);

  // Đổi tên, nhân bản, sắp xếp, xóa, hoàn tác
  await page.locator('.sc-row').nth(0).locator('.sc-name').dblclick();
  await page.locator('.sc-name-input').fill('Mặt trước');
  await page.locator('.sc-name-input').press('Enter');
  check('scene: bấm đúp tên để đổi tên, Enter xác nhận', (await sc()).scenes[0].name === 'Mặt trước');
  await page.locator('.sc-row').nth(0).locator('.sc-name').dblclick();
  await page.locator('.sc-name-input').fill('Scene 2');
  await page.locator('.sc-name-input').press('Enter');
  check('scene: đổi sang tên đã có thì bị từ chối, tên cũ giữ nguyên, báo lý do', (await sc()).scenes[0].name === 'Mặt trước' && (await page.locator('#status').textContent()).includes('Đã có scene'));
  await page.locator('.sc-row').nth(0).locator('.sc-name').dblclick();
  await page.locator('.sc-name-input').fill('Bỏ qua');
  await page.locator('.sc-name-input').press('Escape');
  check('scene: Esc khi đổi tên thì giữ tên cũ', (await sc()).scenes[0].name === 'Mặt trước');
  await page.locator('.sc-row').nth(0).click();
  await page.locator('#sc-dup').click();
  st = await sc();
  check('scene: Nhân bản chèn bản sao ngay sau bản gốc, tên "(2)", cùng góc nhìn', st.scenes.map((x) => x.name).join('|') === 'Mặt trước|Mặt trước (2)|Scene 2' && st.scenes[1].theta === st.scenes[0].theta && st.selected === st.scenes[1].id);
  await page.locator('.sc-row').nth(1).locator('.sc-up').click();
  check('scene: nút ▲ đưa scene lên trước', (await sc()).scenes.map((x) => x.name).join('|') === 'Mặt trước (2)|Mặt trước|Scene 2');
  await page.locator('.sc-row').nth(0).locator('.sc-down').click();
  check('scene: nút ▼ đưa scene xuống sau', (await sc()).scenes.map((x) => x.name).join('|') === 'Mặt trước|Mặt trước (2)|Scene 2');
  await page.setViewportSize({ width: 1040, height: 1000 }); // cửa sổ cao hơn để danh sách scene thấy cả ba hàng khi kéo thả
  await page.waitForTimeout(250);
  const from16 = await page.locator('.sc-row').nth(2).boundingBox();
  const to16 = await page.locator('.sc-row').nth(0).boundingBox();
  await page.mouse.move(from16.x + 90, from16.y + from16.height / 2);
  await page.mouse.down();
  await page.mouse.move(from16.x + 90, from16.y + from16.height / 2 - 8, { steps: 4 });
  await page.mouse.move(to16.x + 90, to16.y + to16.height / 2, { steps: 8 });
  await page.mouse.up();
  const afterDrag = (await sc()).scenes.map((x) => x.name).join('|');
  check('scene: kéo thả hàng để đổi chỗ (Scene 2 lên đầu): ' + afterDrag, afterDrag === 'Scene 2|Mặt trước|Mặt trước (2)');
  await page.locator('.sc-row').nth(1).click();
  await page.locator('#sc-del').click();
  check('scene: Xóa bỏ scene đang chọn; nút Hoàn tác lấy lại', (await sc()).scenes.length === 2 && !(await page.locator('#sc-undo').isDisabled()));
  await page.locator('#sc-undo').click();
  check('scene: Hoàn tác trả lại scene đã xóa đúng chỗ cũ', (await sc()).scenes.map((x) => x.name).join('|') === 'Scene 2|Mặt trước|Mặt trước (2)');
  await page.setViewportSize({ width: 1040, height: 780 });
  await page.waitForTimeout(250);

  // Lưu
  await page.evaluate(() => { window.__calls.length = 0; });
  await page.locator('#sc-save').click();
  const savedScenes = await page.evaluate(() => window.__calls.filter((c) => c.name === 'save_scenes').pop());
  const rows16 = JSON.parse(typeof savedScenes.args[0] === 'string' ? savedScenes.args[0] : JSON.stringify(savedScenes.args[0])).scenes;
  check('scene: Lưu scene gửi đủ 3 scene (góc nhìn, nhóm ẩn, ảnh) sang Ruby và hết dấu chưa lưu', rows16.length === 3 && rows16.every((x) => x.thumb && Array.isArray(x.hidden) && Array.isArray(x.target)) && !(await sc()).dirty && (await page.locator('#sc-save').isDisabled()));

  // Nạp từ model và làm mới
  await page.evaluate((list) => window.VGD.onScenes({ scenes: list, missing: 2 }), rows16);
  await page.waitForTimeout(100);
  check('scene: nạp từ model thì hiện đủ, không đánh dấu chưa lưu, báo số nhóm ẩn không còn', (await page.locator('.sc-row').count()) === 3 && !(await sc()).dirty && (await page.locator('#status').textContent()).includes('2 nhóm ẩn'));
  await page.locator('#sc-add').click();
  await page.evaluate((list) => window.VGD.onScenes({ scenes: list, missing: 0 }), rows16);
  check('scene: làm mới khi còn thay đổi chưa lưu thì báo bỏ thay đổi và đọc lại từ model', (await sc()).scenes.length === 3 && (await page.locator('#status').textContent()).includes('bỏ các thay đổi scene'));
  await page.evaluate(() => window.VGD.onScenesError({ message: 'Dữ liệu Scene hỏng' }));
  check('scene: dữ liệu hỏng thì khóa lưu và thêm, báo lỗi', (await sc()).blocked && (await page.locator('#sc-save').isDisabled()) && (await page.locator('#sc-add').isDisabled()));
  await page.evaluate(() => window.VGD.onScenes({ scenes: [], missing: 0 }));
  await page.evaluate((d) => window.VGD.onTree(d), tree16);
  check('scene: làm mới cây thì bỏ trạng thái ẩn (khóa nhóm cũ không còn nghĩa)', (await sc()).hidden.length === 0);

  // Nhóm ẩn không ảnh hưởng ảnh xuất
  await page.locator('#tree .eye[data-key="71"]').click();
  await page.evaluate((d) => window.VGD.onScene(d), scene16);
  check('scene: nhóm ẩn chỉ áp dụng cho khung 3D chính (mọi mảnh vẫn hiện cho ảnh, video, timeline và chọn)', (await page.evaluate(() => window.VGD.__pose().filter((p) => p.visible).length)) === 3);
  await page.locator('#tab-scenes').click();
  await page.setViewportSize({ width: 980, height: 760 });
  await page.waitForTimeout(250);
  }

  {
  // ---- Tag và khóa (beta.17): Tag ẩn / hiện chỉ trong Diagram, Object có khóa không cho bấm chọn trên 3D ----
  await page.setViewportSize({ width: 1040, height: 780 });
  await page.locator('#tab-tree').click();
  const cubeT = (x, y, z, w) => {
    const v = [[x, y, z], [x + w, y, z], [x + w, y + w, z], [x, y + w, z], [x, y, z + w], [x + w, y, z + w], [x + w, y + w, z + w], [x, y + w, z + w]];
    const f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]];
    return f.flatMap((t) => t.flatMap((i) => v[i]));
  };
  const namesT = ['Đáy', 'Hông', 'Nóc'];
  const tagsT = [['Khung'], ['Khung', 'Tường'], ['Mái']];
  const treeT = { nodes: [
    { key: 100, name: 'Tủ', count: 1, ids: [100], order: null, mixed: false, number: null, children: namesT.map((name, i) => ({ key: 71 + i, name, count: 1, ids: [71 + i], order: i + 1, mixed: false, number: i + 1, children: [] })) }
  ] };
  const sceneT = { truncated: false, parts: namesT.map((name, i) => ({ id: 71 + i, name, order: i + 1, tags: tagsT[i], positions: cubeT(i * 700, 0, 0, 400) })) };
  const stT = () => page.evaluate(() => window.VGD.__scenes());
  await page.evaluate((d) => window.VGD.onTree(d), treeT);
  await page.evaluate((d) => window.VGD.onScene(d), sceneT);
  await page.evaluate(() => window.VGD.onScenes({ scenes: [], missing: 0 }));
  await page.waitForTimeout(200);
  if ((await page.locator('#tab-scenes').getAttribute('aria-expanded')) === 'false') await page.locator('#tab-scenes').click();
  if ((await page.locator('#tab-tags').getAttribute('aria-expanded')) === 'false') await page.locator('#tab-tags').click();

  let t = await stT();
  check('tag: bảng Tag liệt kê đúng các tag của mô hình theo thứ tự xuất hiện, kèm số mảnh', t.tags.map((x) => x.name + 'x' + x.count).join(',') === 'Khungx2,Tườngx1,Máix1' && (await page.locator('.tag-row').count()) === 3 && await page.locator('#tag-empty').isHidden());
  await page.locator('.tag-row[data-tag="Khung"] .eye').click();
  t = await stT();
  check('tag: bấm mắt tag Khung thì ghi nhận tag ẩn (nút bật, dòng mờ), Hiện tất cả bật', t.hiddenTags.join() === 'Khung' && (await page.locator('.tag-row[data-tag="Khung"] .eye').getAttribute('aria-pressed')) === 'true' && !(await page.locator('#sc-showall').isDisabled()));
  check('tag: ẩn tag KHÔNG đổi tag trong SketchUp (không gửi gì sang Ruby)', !(await page.evaluate(() => window.__calls.some((c) => /tag|layer/i.test(c.name)))));
  // ảnh thu nhỏ: ẩn tag Khung (hai mảnh) khác ẩn tag Mái (một mảnh) khác không ẩn gì
  await page.locator('#sc-add').click();
  await page.locator('.tag-row[data-tag="Khung"] .eye').click();
  await page.locator('#sc-add').click();
  await page.locator('.tag-row[data-tag="Mái"] .eye').click();
  await page.locator('#sc-add').click();
  t = await stT();
  const thumbs = t.scenes.map((x) => x.thumb);
  check('tag: scene nhớ tag đang ẩn (Khung | không | Mái) và ảnh thu nhỏ ba scene khác nhau', t.scenes.map((x) => x.hiddenTags.join('+')).join('|') === 'Khung||Mái' && new Set(thumbs).size === 3);
  await page.locator('.sc-row').nth(0).click();
  t = await stT();
  check('tag: bấm scene 1 thì chỉ tag Khung bị ẩn (nút mắt Mái bỏ ẩn), scene được tô sáng', t.hiddenTags.join() === 'Khung' && (await page.locator('.tag-row[data-tag="Mái"] .eye').getAttribute('aria-pressed')) === 'false' && (await page.locator('.sc-row.active').count()) === 1);
  await page.locator('.tag-row[data-tag="Tường"] .eye').click();
  check('tag: ẩn thêm một tag thì không còn scene nào khớp (hết tô sáng)', (await page.locator('.sc-row.active').count()) === 0);
  await page.locator('#sc-showall').click();
  t = await stT();
  check('tag: Hiện tất cả bỏ cả tag ẩn lẫn nhóm ẩn', t.hiddenTags.length === 0 && t.hidden.length === 0 && (await page.locator('.tag-row.is-hidden').count()) === 0);
  await page.locator('.sc-row').nth(1).click();
  check('tag: bấm scene 2 (không ẩn tag nào) thì hiện lại mọi thứ', (await stT()).hiddenTags.length === 0);
  await page.locator('.sc-row').nth(0).click();
  await page.locator('#sc-update').click();
  await page.evaluate(() => { window.__calls.length = 0; });
  await page.locator('#sc-save').click();
  const savedT = await page.evaluate(() => window.__calls.filter((c) => c.name === 'save_scenes').pop());
  const rowsT = JSON.parse(typeof savedT.args[0] === 'string' ? savedT.args[0] : JSON.stringify(savedT.args[0])).scenes;
  check('tag: Lưu scene gửi kèm tag ẩn của từng scene', rowsT.map((x) => x.hiddenTags.join('+')).join('|') === 'Khung||Mái');
  await page.evaluate((list) => window.VGD.onScenes({ scenes: list, missing: 0 }), rowsT);
  await page.locator('.sc-row').nth(2).click();
  check('tag: nạp lại từ model rồi bấm scene 3 thì ẩn đúng tag Mái', (await stT()).hiddenTags.join() === 'Mái');
  await page.locator('#sc-showall').click();
  await page.evaluate((d) => window.VGD.onTree(d), treeT);
  await page.evaluate((d) => window.VGD.onScene(d), sceneT);
  await page.waitForTimeout(150);
  check('tag: làm mới sơ đồ thì bỏ tag ẩn cũ', (await stT()).hiddenTags.length === 0);

  // Khóa
  check('khóa: mỗi nhóm có hình học và nhóm cha có nút khóa', (await page.locator('#tree .lock').count()) === 4);
  const at = (id) => page.evaluate(async (i) => { const p = window.VGD.__partScreen(i); return window.VGD.__partAt(p.x, p.y); }, id);
  check('khóa: chưa khóa thì bấm vào mảnh trên khung 3D chọn được đúng mảnh', (await at(72)) === 72 && (await at(71)) === 71);
  await page.locator('#tree .lock[data-key="72"]').click();
  check('khóa: khóa Hông thì bấm trên 3D không chọn được Hông (nút bật, dòng nghiêng), mảnh khác vẫn chọn được', (await at(72)) === null && (await at(71)) === 71 && (await page.locator('#tree .lock[data-key="72"]').getAttribute('aria-pressed')) === 'true' && (await stT()).locked.join() === '72');
  check('khóa: khóa KHÔNG ẩn mảnh (vẫn hiện trong khung 3D) và không gửi gì sang Ruby', (await page.evaluate(() => window.VGD.__pose().filter((p) => p.visible).length)) === 3);
  await page.locator('#tree .lock[data-key="100"]').click();
  check('khóa: khóa nhóm cha thì khóa hết nhóm con', (await stT()).locked.sort().join() === '71,72,73' && (await at(71)) === null && (await at(73)) === null);
  await page.locator('#tree .lock[data-key="100"]').click();
  check('khóa: bấm lại nhóm cha (đang khóa hết) thì mở khóa hết', (await stT()).locked.length === 0 && (await at(72)) === 72);
  await page.locator('#tree .eye[data-key="72"]').click();
  check('ẩn nhóm: nhóm đang ẩn cũng không bấm chọn được', (await at(72)) === null);
  await page.locator('#tree .eye[data-key="72"]').click();
  await page.locator('.tag-row[data-tag="Tường"] .eye').click();
  check('tag: mảnh thuộc tag đang ẩn (Hông có tag Tường) không bấm chọn được', (await at(72)) === null && (await at(71)) === 71);
  await page.locator('.tag-row[data-tag="Khung"] .eye').click();
  check('tag: ẩn tag của nhóm cha (Khung) thì ẩn cả nhóm con mang tag đó', (await at(71)) === null && (await at(72)) === null && (await at(73)) === 73);
  await page.locator('#sc-showall').click();
  await page.setViewportSize({ width: 980, height: 760 });
  await page.waitForTimeout(250);
  }

  {
  // ---- Cột phải kiểu D5, Export nhỏ ở góc dưới phải, phím Space (beta.18) ----
  await page.setViewportSize({ width: 1040, height: 780 });
  await page.waitForTimeout(250);
  const cubeR = (x, y, z, w) => {
    const v = [[x, y, z], [x + w, y, z], [x + w, y + w, z], [x, y + w, z], [x, y, z + w], [x + w, y, z + w], [x + w, y + w, z + w], [x, y + w, z + w]];
    const f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]];
    return f.flatMap((t) => t.flatMap((i) => v[i]));
  };
  const tlBlock16 = (id) => page.locator('.tl-seg[data-id="' + id + '"]');
  const namesR = ['Đáy', 'Hông'];
  const treeR = { nodes: namesR.map((name, i) => ({ key: 71 + i, name, count: 1, ids: [71 + i], order: i + 1, mixed: false, number: i + 1, children: [] })) };
  const sceneR = { truncated: false, parts: namesR.map((name, i) => ({ id: 71 + i, name, order: i + 1, tags: [], positions: cubeR(i * 700, 0, 0, 400) })) };
  const segsR = [{ id: 'r1', name: 'Đáy', start: 0, duration: 2, members: [71], lane: 0 }, { id: 'r2', name: 'Hông', start: 1, duration: 2, members: [72], lane: 1 }];
  const loadR = async (list) => {
    await page.evaluate((d) => window.VGD.onTree(d), treeR);
    await page.evaluate((d) => window.VGD.onScene(d), sceneR);
    await page.evaluate((l) => window.VGD.onSegments({ segments: l, stored: true, missing: 0 }), list);
    await page.waitForTimeout(150);
  };
  await loadR(segsR);
  await page.locator('#rtab-settings').click();
  const pane = () => page.evaluate(() => ({ template: !document.getElementById('rpane-template').hidden, settings: !document.getElementById('rpane-settings').hidden,
    tSel: document.getElementById('rtab-template').getAttribute('aria-selected'), sSel: document.getElementById('rtab-settings').getAttribute('aria-selected') }));
  let pr = await pane();
  check('cột phải: tab Thiết lập hiện (thuộc tính segment, tách rời), tab Animation ẩn', pr.settings && !pr.template && pr.sSel === 'true' && pr.tSel === 'false' && await page.locator('#tl-inspector').isVisible() && await page.locator('.props-explode').isVisible());
  await page.locator('#rtab-template').click();
  pr = await pane();
  check('cột phải: bấm tab Animation thì hiện bảng kiểu animation, ẩn Thiết lập', pr.template && !pr.settings && pr.tSel === 'true' && await page.locator('#tl-templates').isVisible() && !(await page.locator('#tl-inspector').isVisible()));
  const cards = await page.locator('#tl-templates button').evaluateAll((els) => els.map((el) => ({ t: el.dataset.template, svg: !!el.querySelector('svg.tpl-ico'), label: el.textContent.trim(), left: Math.round(el.getBoundingClientRect().left), w: Math.round(el.getBoundingClientRect().width), disabled: el.disabled })));
  check('animation: 13 thẻ kiểu, mỗi thẻ có hình minh họa và tên, xếp hai cột', cards.length === 16 && cards.every((c) => c.svg && c.label.length > 3) && new Set(cards.map((c) => c.left)).size === 2 && cards.every((c) => c.w > 60), JSON.stringify(cards.map((c) => [c.t, c.left, c.w])));
  check('animation: chưa chọn segment thì thẻ vẫn bấm được (bấm là tạo segment mới, như D5) và hiện hướng dẫn', cards.every((c) => !c.disabled) && await page.locator('#tpl-hint').isVisible());
  await page.locator('#rtab-settings').click();
  await tlBlock16('r1').click();
  await page.locator('#rtab-template').click();
  check('animation: chọn segment thì thẻ bấm được, "Theo Tách rời" đang chọn, hướng dẫn ẩn', (await page.locator('#tl-templates button:enabled').count()) === 16 && (await page.locator('[data-template="part"]').getAttribute('aria-pressed')) === 'true' && await page.locator('#tpl-hint').isHidden());
  await page.locator('[data-template="fly_in"]').click();
  check('animation: bấm thẻ Gom vào thì segment đổi mẫu và thẻ đó sáng lên', (await page.evaluate(() => window.VGD.__timeline().segments.find((x) => x.id === 'r1').template)) === 'fly_in' && (await page.locator('[data-template="fly_in"]').getAttribute('aria-pressed')) === 'true');
  check('animation: thẻ Gom vào / Nổ ra là Implode / Explode của D5', (await page.locator('[data-template="fly_in"]').textContent()).trim() === 'Gom vào' && (await page.locator('[data-template="fly_out"]').textContent()).trim() === 'Nổ ra');
  await page.locator('[data-template="fly_to"]').click();
  const r1Seg = async () => page.evaluate(() => window.VGD.__timeline().segments.find((x) => x.id === 'r1'));
  check('Bay vào (Fly in của D5): bấm thẻ thì mẫu fly_to, chỉ thẻ đó sáng (không sáng Bay ra)', (await r1Seg()).template === 'fly_to' && (await page.locator('[data-template="fly_to"]').getAttribute('aria-pressed')) === 'true' && (await page.locator('[data-template="fly_to_out"]').getAttribute('aria-pressed')) === 'false');
  await page.locator('[data-template="fly_to_out"]').click();
  check('Bay ra: bấm thẻ thì chỉ thẻ Bay ra sáng', (await r1Seg()).template === 'fly_to_out' && (await page.locator('[data-template="fly_to"]').getAttribute('aria-pressed')) === 'false' && (await page.locator('[data-template="fly_to_out"]').getAttribute('aria-pressed')) === 'true');
  await page.locator('[data-template="fly_to"]').click();
  await page.locator('#rtab-settings').click();
  check('Bay vào: tab Thiết lập có mục Hướng (mặc định Trái), mẫu khác thì ẩn', await page.locator('#tl-fly-opts').isVisible() && (await page.locator('#tl-fly-dir').inputValue()) === 'left');
  await page.selectOption('#tl-fly-dir', 'up');
  check('Bay vào: chọn hướng Trên thì ghi vào segment', (await r1Seg()).flyDir === 'up');
  await page.locator('#rtab-template').click();
  await page.locator('[data-template="fly_in"]').click();
  await page.locator('#rtab-settings').click();
  check('Bay vào: đổi sang Gom vào thì mục Hướng ẩn', await page.locator('#tl-fly-opts').isHidden());

  // Đợt 3: cột phải và bảng segment kiểu D5.
  check('cột phải: hai tab tên Mẫu và Thuộc tính', (await page.locator('#rtab-template').textContent()).trim() === 'Mẫu' && (await page.locator('#rtab-settings').textContent()).trim() === 'Thuộc tính');
  const heads = await page.locator('#tl-form .tl-head').allTextContents();
  check('bảng segment: thứ tự D5 (Tên, Kiểu, Easing, Xem riêng, rồi nhóm Thuộc tính, Hiệu ứng, cuối là Thời gian gập được)', heads.join('|') === 'Thuộc tính|Hiệu ứng' && await page.locator('#tl-kind').isVisible() && await page.locator('#tl-preview').isVisible() &&
    await page.evaluate(() => { const f = document.getElementById('tl-form'); const kids = Array.from(f.children); const at = (sel) => kids.indexOf(f.querySelector(sel).closest('#tl-form > *')); return at('#tl-name') < at('#tl-kind') && at('#tl-kind') < at('#tl-easing') && at('#tl-easing') < at('.tl-head') && at('.tl-members') < at('#tl-rotate') && at('#tl-rotate') < at('#tl-time') && kids[kids.length - 1].id === 'tl-time'; }));
  check('bảng segment: Bắt đầu, Thời lượng, Làn, Mỗi vật, Cách nhau nằm trong mục Thời gian (mở sẵn)', await page.evaluate(() => ['tl-start', 'tl-duration', 'tl-lane', 'tl-each', 'tl-stagger'].every((id) => document.getElementById(id).closest('#tl-time')) && document.getElementById('tl-time').open));
  check('bảng segment: ô Kiểu cho biết kiểu đang dùng (Gom vào)', (await page.locator('#tl-kind').inputValue()) === 'fly_in' && (await page.locator('#tl-kind option').count()) === 16);
  await page.selectOption('#tl-kind', 'drop');
  check('bảng segment: đổi ô Kiểu thì segment đổi mẫu và thẻ ở tab Mẫu sáng theo', (await r1Seg()).template === 'drop' && (await page.locator('[data-template="drop"]').getAttribute('aria-pressed')) === 'true');
  check('Nảy khi chạm: có ô Nảy và Phình, Rơi xuống bật được Nảy', await page.locator('#tl-land').isEnabled() && !(await page.locator('#tl-land').isChecked()) && (await page.locator('label:has(#tl-bounce)').textContent()).includes('Phình'));
  await page.locator('#tl-land').check();
  check('Nảy khi chạm: bật thì ghi land vào segment, khóa Easing (đường nảy thay easing)', (await r1Seg()).land === true && await page.locator('#tl-easing').isDisabled());
  await page.selectOption('#tl-kind', 'pop_in');
  check('Nảy khi chạm: mẫu Phóng vào (không bay) thì ô Nảy bị khóa, Easing mở lại', await page.locator('#tl-land').isDisabled() && await page.locator('#tl-easing').isEnabled());
  await page.selectOption('#tl-kind', 'drop');
  await page.locator('#tl-land').uncheck();
  check('Nảy khi chạm: tắt thì land về false, Easing mở lại', (await r1Seg()).land === false && await page.locator('#tl-easing').isEnabled());
  await page.selectOption('#tl-kind', 'fly_in');
  await page.locator('#tl-preview').click();
  await page.waitForTimeout(100);
  check('Xem riêng: bấm thì chạy riêng segment (Solo), nút đổi thành Dừng xem', (await page.evaluate(() => window.VGD.__timeline().clock.solo)) === 'r1' && (await page.locator('#tl-preview').getAttribute('aria-pressed')) === 'true');
  await page.locator('#tl-preview').click();
  check('Xem riêng: bấm lại thì dừng', (await page.locator('#tl-preview').getAttribute('aria-pressed')) === 'false');
  await page.locator('#tl-time summary').click();
  await page.waitForFunction(() => { try { return JSON.parse(localStorage.getItem('vgd.render.fold')).seg_time === false; } catch (e) { return false; } }, null, { timeout: 2000 }).catch(() => {}); // sự kiện toggle chạy sau, không cùng lượt với cú bấm
  check('Thời gian: bấm tiêu đề thì gập, nhớ trong khóa fold', !(await page.evaluate(() => document.getElementById('tl-time').open)) && (await page.evaluate(() => JSON.parse(localStorage.getItem('vgd.render.fold')).seg_time)) === false);
  await page.locator('#tl-time summary').click();
  const laneBox = await page.locator('#tl-lanes').boundingBox();
  await page.mouse.click(laneBox.x + laneBox.width - 15, laneBox.y + 8);
  pr = await pane();
  check('cột phải: bỏ chọn segment thì tự về tab Mẫu (như D5)', (await page.evaluate(() => window.VGD.__timeline().selection.length)) === 0 && pr.template && pr.tSel === 'true');
  await tlBlock16('r1').click();
  pr = await pane();
  check('cột phải: chọn segment thì tự sang tab Thuộc tính', pr.settings && pr.sSel === 'true' && await page.locator('#tl-form').isVisible());
  check('Tách rời: là mục gập riêng dưới hai tab, luôn thấy', await page.locator('#explode-box').isVisible() && (await page.evaluate(() => document.getElementById('explode-box').parentElement.classList.contains('props'))));
  await page.locator('#rtab-template').click();
  await page.locator('[data-template="drop"]').hover();
  const animIn = await page.evaluate(() => getComputedStyle(document.querySelector('[data-template="drop"] .tpl-ico .b')).animationName);
  await page.locator('[data-template="ascend"]').hover();
  const animOut = await page.evaluate(() => getComputedStyle(document.querySelector('[data-template="ascend"] .tpl-ico .b')).animationName);
  const animIdle = await page.evaluate(() => getComputedStyle(document.querySelector('[data-template="drop"] .tpl-ico .b')).animationName);
  check('thẻ mẫu: rê chuột thì hình chạy (mẫu vào chạy tới chỗ lắp, mẫu ra chạy ngược), rời chuột thì đứng yên', animIn === 'tpl-in' && animOut === 'tpl-out' && animIdle === 'none', [animIn, animOut, animIdle].join(','));
  await page.locator('#rtab-settings').click();

  // Export nhỏ ở góc dưới bên phải
  const dock = async () => page.evaluate(() => {
    const r = (sel) => { const b = document.querySelector(sel).getBoundingClientRect(); return { l: b.left, t: b.top, r: b.right, b: b.bottom, h: b.height }; };
    return { card: r('#export-card'), tl: r('#timeline'), save: r('#tl-save'), bar: r('.tl-bar'), scroll: r('#tl-scroll'), bodyVisible: !document.getElementById('export-body').hidden };
  });
  let dk = await dock();
  check('Export: thẻ nằm ở góc dưới bên phải của dải timeline, trong khung cửa sổ', dk.card.r <= dk.tl.r + 1 && dk.card.b <= dk.tl.b + 1 && dk.card.l > dk.tl.l + dk.tl.r / 2 && dk.card.r <= 1040);
  const cardScroll = await page.evaluate(() => { const c = document.getElementById('export-card'); return [c.scrollHeight, c.clientHeight]; });
  check('Export: không che thanh nút timeline (nút Lưu chuyển động) và không đè lên dải thời gian; thu nhỏ thì không phải cuộn ' + JSON.stringify([cardScroll, Math.round(dk.card.t), Math.round(dk.bar.b)]), dk.card.t >= dk.bar.b - 1 && dk.scroll.r <= dk.card.l + 1 && cardScroll[0] <= cardScroll[1] + 1);
  check('Export: nút xuất (SVG, Ảnh, Video) thấy ngay khi mở hộp thoại, không phải mở thẻ', dk.bodyVisible && (await page.locator('#export-body button', { hasText: /^Video$/ }).isVisible()));
  const closedH = dk.card.h;
  await page.evaluate(() => { document.getElementById('options-box').open = true; });
  await page.waitForTimeout(200);
  dk = await dock();
  check('Export: mở Tùy chọn xuất thì thẻ lớn lên phía trên (đáy giữ nguyên), vẫn trong cửa sổ', dk.card.h > closedH + 100 && dk.card.t >= 0 && dk.card.b <= dk.tl.b + 1);
  await page.evaluate(() => { document.getElementById('options-box').open = false; });
  await page.waitForTimeout(200);
  dk = await dock();
  check('Export: đóng Tùy chọn thì thẻ thu về cỡ nhỏ', Math.abs(dk.card.h - closedH) < 3);

  // Phím Space = phát / tạm dừng timeline
  await page.evaluate(() => { document.activeElement && document.activeElement.blur && document.activeElement.blur(); });
  await page.evaluate(() => window.VGD.reset && window.VGD.reset());
  const running = () => page.evaluate(() => window.VGD.__timeline().clock.running);
  check('Space: nút Phát có ghi chú phím Space', (await page.locator('#play').getAttribute('title')).includes('Space'));
  check('Space: trước khi bấm thì timeline chưa chạy', !(await running()));
  await page.keyboard.press('Space');
  check('Space: bấm Space thì timeline bắt đầu phát', await running());
  await page.keyboard.press('Space');
  check('Space: bấm lần nữa thì tạm dừng', !(await running()));
  await page.keyboard.press('Space');
  await page.waitForTimeout(100);
  const tMid = await page.evaluate(() => window.VGD.__timeline().clock.t);
  await page.keyboard.press('Space');
  await page.keyboard.press('Space');
  check('Space: phát tiếp từ chỗ đang dừng (không về đầu)', (await page.evaluate(() => window.VGD.__timeline().clock.t)) >= tMid - 1e-6);
  await page.keyboard.press('Space');
  // đang gõ trong ô nhập chữ: Space là ký tự, không phát
  await tlBlock16('r1').click();
  await page.locator('#tl-name').click();
  await page.locator('#tl-name').press('End');
  await page.keyboard.press('Space');
  check('Space: đang gõ trong ô nhập chữ thì là dấu cách, không phát', !(await running()) && (await page.locator('#tl-name').inputValue()).endsWith(' '));
  await page.locator('#tl-name').fill('Đáy');
  await page.locator('#tl-name').blur();
  // đang đứng ở một nút: Space phát và KHÔNG bấm nút đó
  const segCount = (await page.evaluate(() => window.VGD.__timeline().segments.length));
  await page.locator('#tl-add').focus();
  await page.keyboard.press('Space');
  check('Space: đang đứng ở nút + Segment thì vẫn phát và không bấm nút (số segment không đổi)', await running() && (await page.evaluate(() => window.VGD.__timeline().segments.length)) === segCount);
  await page.keyboard.press('Space');
  // đang ở ô chọn: Space dành cho ô chọn
  await page.locator('#tl-easing').focus();
  await page.keyboard.press('Space');
  check('Space: đang ở ô chọn vẫn phát (chỉ trừ khi gõ chữ)', await running());
  await page.keyboard.press('Space');
  check('Space: ở ô chọn bấm lần nữa thì dừng', !(await running()));
  await page.locator('#tl-easing').blur();
  await page.keyboard.press('Control+Space');
  check('Space: Ctrl + Space không phát', !(await running()));
  // chưa có gì để phát: không lỗi
  await page.evaluate(() => window.VGD.onTree({ nodes: [] }));
  await page.evaluate(() => window.VGD.onScene({ truncated: false, parts: [] }));
  await page.evaluate(() => window.VGD.onSegments({ segments: [], stored: true, missing: 0 }));
  await page.waitForTimeout(100);
  await page.keyboard.press('Space');
  check('Space: chưa có gì để phát thì không phát và không lỗi', !(await running()));
  await page.setViewportSize({ width: 980, height: 760 });
  await page.waitForTimeout(250);
  }

  // ---- Làn Scene (shot), Switch View, camera và nhóm ẩn theo shot (beta.19) ----
  {
    await page.setViewportSize({ width: 1280, height: 900 });
    const cube = (x, y, z, w) => {
      const v = [[x, y, z], [x + w, y, z], [x + w, y + w, z], [x, y + w, z], [x, y, z + w], [x + w, y, z + w], [x + w, y + w, z + w], [x, y + w, z + w]];
      const f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [1, 6, 2], [1, 5, 6], [2, 7, 3], [2, 6, 7], [3, 4, 0], [3, 7, 4]];
      return f.flatMap((t) => t.flatMap((i) => v[i]));
    };
    const names = ['Đáy', 'Hông', 'Nóc'];
    const tree = { nodes: [
      { key: 100, name: 'Tủ', count: 1, ids: [100], order: null, mixed: false, number: null, children: names.map((name, i) => ({ key: 71 + i, name, count: 1, ids: [71 + i], order: i + 1, mixed: false, number: i + 1, children: [] })) }
    ] };
    const model = { truncated: false, parts: names.map((name, i) => ({ id: 71 + i, name, order: i + 1, positions: cube(i * 600, 0, 0, 400) })) };
    const sc = () => page.evaluate(() => window.VGD.__scenes());
    const tl = () => page.evaluate(() => window.VGD.__timeline());
    const status = () => page.locator('#status').textContent();
    await page.evaluate((d) => window.VGD.onTree(d), tree);
    await page.evaluate((d) => window.VGD.onScene(d), model);
    await page.evaluate(() => window.VGD.onSegments({ segments: [], stored: true, missing: 0 }));
    await page.evaluate(() => window.VGD.onScenes({ scenes: [], shots: [], missing: 0 }));
    await page.waitForTimeout(150);

    check('shot: chưa có shot thì làn Scene trống, chế độ Animation, nút Add Current View ẩn', (await page.locator('.tl-shot').count()) === 0 && (await sc()).mode === 'animation' && !(await page.locator('#tl-addview').isVisible()) && (await page.locator('#tl-add').isVisible()) && (await page.locator('#tl-mode').getAttribute('aria-pressed')) === 'false');
    await page.locator('#tl-mode').click();
    check('Switch View: sang chế độ Scene thì hiện nút Add Current View và khung thuộc tính shot, ẩn nút segment và khung thuộc tính segment',
      (await sc()).mode === 'scene' && (await page.locator('#timeline').getAttribute('data-mode')) === 'scene' && (await page.locator('#tl-addview').isVisible()) && !(await page.locator('#tl-add').isVisible()) &&
      (await page.locator('#shot-inspector').isVisible()) && !(await page.locator('#tl-inspector').isVisible()) && (await page.locator('#tl-mode').getAttribute('aria-pressed')) === 'true');

    // Add Current View (nút và Alt + C): mỗi lần là một scene mới + một shot nối đuôi; góc nhìn khác nhau giữa các lần
    const orbit = async (dx, dy) => {
      const box = await page.locator('#view').boundingBox();
      await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
      await page.mouse.down({ button: 'middle' }); // xoay 3D bằng chuột giữa (chuột trái chỉ để chọn)
      await page.mouse.move(box.x + box.width / 2 + dx, box.y + box.height / 2 + dy, { steps: 4 });
      await page.mouse.up({ button: 'middle' });
    };
    await page.locator('#tl-addview').click();
    let st = await sc();
    check('Add Current View: tạo một scene mới và một shot ở giây 0, dài 4 giây, chuyển 2 giây, đang chọn, có dấu chưa lưu',
      st.scenes.length === 1 && st.shots.length === 1 && st.shots[0].scene === st.scenes[0].id && st.shots[0].start === 0 && st.shots[0].duration === 4 && st.shots[0].move === 2 && st.shotSelected === st.shots[0].id && st.dirty);
    check('Add Current View: làn Scene vẽ một khối mang tên scene, đang chọn; khung thuộc tính shot hiện đủ giá trị', (await page.locator('.tl-shot').count()) === 1 && (await page.locator('.tl-shot').textContent()) === st.scenes[0].name && (await page.locator('.tl-shot.selected').count()) === 1 &&
      (await page.locator('#shot-duration').inputValue()) === '4' && (await page.locator('#shot-move').inputValue()) === '2');
    await orbit(120, 30);
    await page.keyboard.press('Alt+c');
    st = await sc();
    check('Alt + C: thêm scene và shot thứ hai ngay sau shot đầu (giây 4) với góc nhìn đã xoay khác scene đầu', st.shots.length === 2 && st.shots[1].start === 4 && st.scenes.length === 2 && Math.abs(st.scenes[1].theta - st.scenes[0].theta) > 0.05);
    check('Add Current View: cả hai lần nằm trong MỘT mục Hoàn tác mỗi lần (2 mục), Hoàn tác bỏ cả scene lẫn shot', st.undo === 2);
    await page.locator('#tl-shot-undo').click();
    st = await sc();
    check('Hoàn tác (làn Scene): bỏ cả scene và shot vừa thêm', st.scenes.length === 1 && st.shots.length === 1 && (await page.locator('.tl-shot').count()) === 1);
    await segKey('Control+Shift+z');
    st = await sc();
    check('Ctrl + Shift + Z (chế độ Scene): làm lại scene và shot vừa hoàn tác', st.scenes.length === 2 && st.shots.length === 2);
    await segKey('Control+z');
    st = await sc();
    check('Ctrl + Z (chế độ Scene): hoàn tác bằng phím', st.scenes.length === 1 && st.shots.length === 1);
    await page.keyboard.press('Alt+c');
    await page.locator('#tree .eye[data-key="72"]').click();
    await orbit(-60, 40);
    await page.keyboard.press('Alt+c');
    st = await sc();
    check('Add Current View: scene ghi cả nhóm đang ẩn (Hông ở scene thứ ba), ba shot nối đuôi giây 0, 4, 8', st.shots.map((x) => x.start).join() === '0,4,8' && st.scenes[2].hidden.join() === '72' && st.scenes[1].hidden.length === 0);
    check('Add Current View: ba scene hiện trong danh sách Scene bên trái', (await page.locator('.sc-row').count()) === 3);
    const ids = st.scenes.map((x) => x.id);

    // Camera và nhóm ẩn theo shot khi tua
    const camPos = () => page.evaluate(() => window.VGD.__debug().camera);
    const expectPos = (scene) => ({ // __debug().camera là vị trí camera so với tâm nhìn
      x: scene.dist * Math.sin(scene.phi) * Math.cos(scene.theta),
      y: scene.dist * Math.sin(scene.phi) * Math.sin(scene.theta),
      z: scene.dist * Math.cos(scene.phi)
    });
    const near = (a, b) => Math.hypot(a[0] - b.x, a[1] - b.y, a[2] - b.z) < 1;
    const seekTo = async (t) => {
      const rect = await page.locator('#tl-ruler').boundingBox();
      await page.mouse.click(rect.x + 58 + t * 40, rect.y + 10);
      await page.waitForTimeout(120);
    };
    await seekTo(1);
    check('tua tới giây 1 (trong shot đầu): camera đúng góc scene đầu, timeline dài 12 giây dù chưa có segment', near(await camPos(), expectPos(st.scenes[0])) && (await page.locator('#tp-time').textContent()).includes('/ 0:12.0'));
    await seekTo(7);
    check('tua tới giây 7 (qua thời gian chuyển của shot 2): camera đúng góc scene thứ hai', near(await camPos(), expectPos(st.scenes[1])));
    await seekTo(5);
    const mid = await camPos();
    const p1 = expectPos(st.scenes[0]);
    const p2 = expectPos(st.scenes[1]);
    const total = Math.hypot(p1.x - p2.x, p1.y - p2.y, p1.z - p2.z);
    const d1 = Math.hypot(mid[0] - p1.x, mid[1] - p1.y, mid[2] - p1.z);
    check('tua tới giây 5 (giữa lúc bay từ scene 1 sang scene 2): camera ở giữa hai góc, không nhảy', d1 > 1 && d1 < total + 1 && Math.hypot(mid[0] - p2.x, mid[1] - p2.y, mid[2] - p2.z) > 1);
    const partPicked = async (key) => {
      const at = await page.evaluate((k) => window.VGD.__partScreen(k), key);
      return page.evaluate((a) => window.VGD.__partAt(a.x, a.y), at);
    };
    await seekTo(7);
    check('tua: ở shot 2 (scene không ẩn gì) thì Hông được chọn trên 3D dù nút mắt đang ẩn nó', (await sc()).override === true && (await partPicked(72)) === 72);
    await seekTo(11);
    check('tua: ở shot 3 (scene ẩn Hông) thì Hông bị ẩn (không chọn được)', (await partPicked(72)) !== 72 && near(await camPos(), expectPos(st.scenes[2])));
    await page.evaluate(() => window.VGD.reset());
    await page.waitForTimeout(100);
    check('thoát timeline: trả về nút mắt của người dùng (Hông vẫn ẩn), không còn theo shot', (await sc()).override === false && (await sc()).hidden.join() === '72' && (await partPicked(72)) !== 72);

    // Phát: camera chạy theo shot, dừng ở cuối
    await seekTo(11);
    await page.locator('#play').click();
    await page.waitForTimeout(300);
    check('phát: đang chạy theo timeline (chỉ có shot) và camera đứng ở scene cuối', (await tl()).clock.running === true && (await sc()).override === true);
    await page.waitForTimeout(1500);
    check('phát: hết timeline (giây 12) thì dừng', !(await tl()).clock.running && (await tl()).clock.t === 12);

    // Camera tự do khi phát (Free Camera Playback của D5)
    check('Camera tự do: nút cạnh thanh phát, mặc định tắt', await page.locator('#tp-free').isVisible() && (await page.locator('#tp-free').getAttribute('aria-pressed')) === 'false' && (await tl()).free === false);
    await page.locator('#tp-free').click();
    await seekTo(1);
    check('Camera tự do: bật thì tua về giây 1 camera KHÔNG nhảy về scene đầu (vẫn ở góc cũ), ẩn / hiện vẫn theo shot', (await tl()).free === true && (await page.locator('#tp-free').getAttribute('aria-pressed')) === 'true' &&
      !near(await camPos(), expectPos(st.scenes[0])) && near(await camPos(), expectPos(st.scenes[2])) && (await sc()).override === true);
    check('Camera tự do: nhớ trong khóa fold', (await page.evaluate(() => JSON.parse(localStorage.getItem('vgd.render.fold')).free_camera)) === true);
    await page.locator('#tp-free').click();
    await seekTo(1);
    check('Camera tự do: tắt thì camera lại chạy theo shot', near(await camPos(), expectPos(st.scenes[0])));

    // Sửa shot ở khung thuộc tính
    await page.locator('.tl-shot').nth(1).click();
    check('chọn shot: khung thuộc tính hiện scene, bắt đầu, thời lượng, chuyển của shot đó', (await page.locator('#shot-start').inputValue()) === '4' && (await page.locator('#shot-scene').inputValue()) === ids[1]);
    await page.locator('#shot-start').fill('5');
    await page.locator('#shot-start').dispatchEvent('change');
    check('sửa shot: dời tới giây 5 sẽ chồng shot 3 (giây 8) thì từ chối, báo lý do và giữ nguyên', (await status()).includes('trùng') && (await sc()).shots[1].start === 4);
    await page.locator('#shot-duration').fill('2');
    await page.locator('#shot-duration').dispatchEvent('change');
    check('sửa shot: thời lượng 2 giây, thời gian chuyển tự co về 2', (await sc()).shots[1].duration === 2 && (await sc()).shots[1].move === 2);
    await page.locator('#shot-move').fill('5');
    await page.locator('#shot-move').dispatchEvent('change');
    check('sửa shot: thời gian chuyển 5 lớn hơn thời lượng thì từ chối', (await status()).includes('từ 0 đến 2') && (await sc()).shots[1].move === 2);
    await page.locator('#shot-move').fill('1');
    await page.locator('#shot-move').dispatchEvent('change');
    check('sửa shot: thời gian chuyển 1 giây được nhận', (await sc()).shots[1].move === 1);
    await page.locator('#shot-scene').selectOption(ids[0]);
    check('sửa shot: đổi scene của shot sang scene đầu', (await sc()).shots[1].scene === ids[0] && (await page.locator('.tl-shot').nth(1).textContent()) === st.scenes[0].name);

    // Kéo thân và kéo mép
    const block3 = page.locator('.tl-shot').nth(2);
    let box3 = await block3.boundingBox();
    await page.mouse.move(box3.x + 30, box3.y + 10);
    await page.mouse.down();
    await page.mouse.move(box3.x + 30 + 80, box3.y + 10, { steps: 5 });
    await page.mouse.up();
    check('kéo shot: dời sang phải 2 giây thì bắt đầu giây 10', (await sc()).shots[2].start === 10);
    box3 = await page.locator('.tl-shot').nth(2).boundingBox();
    await page.mouse.move(box3.x + box3.width - 3, box3.y + 10);
    await page.mouse.down();
    await page.mouse.move(box3.x + box3.width - 3 - 40, box3.y + 10, { steps: 5 });
    await page.mouse.up();
    check('kéo mép phải shot: đổi thời lượng 4 → 3 giây', (await sc()).shots[2].duration === 3);
    await page.locator('.tl-shot').nth(0).click();
    box3 = await page.locator('.tl-shot').nth(0).boundingBox();
    await page.mouse.move(box3.x + 30, box3.y + 10);
    await page.mouse.down();
    await page.mouse.move(box3.x + 30 + 200, box3.y + 10, { steps: 5 });
    await page.mouse.up();
    check('kéo shot đè lên shot khác: bị từ chối, báo lý do, vị trí không đổi', (await status()).includes('trùng') && (await sc()).shots[0].start === 0);

    // Xóa shot / xóa scene kéo theo shot
    await page.locator('.tl-shot').nth(1).click();
    await page.locator('#tl-shot-del').click();
    st = await sc();
    check('xóa shot: còn 2 shot, scene vẫn còn đủ 3', st.shots.length === 2 && st.scenes.length === 3);
    await page.locator('#tl-shot-undo').click();
    check('hoàn tác xóa shot: shot trở lại', (await sc()).shots.length === 3);
    await page.locator('.sc-row').nth(2).click();
    await page.locator('#sc-del').click();
    st = await sc();
    check('xóa scene: shot của scene đó bị xóa theo, báo số shot', st.scenes.length === 2 && st.shots.length === 2 && st.shots.every((x) => x.scene !== ids[2]) && (await status()).includes('1 shot'));
    await page.locator('#tl-shot-undo').click();
    st = await sc();
    check('hoàn tác xóa scene: trở lại cả scene lẫn shot trong một bước', st.scenes.length === 3 && st.shots.length === 3);

    // Lưu: gửi cả scene và shot sang Ruby
    await page.evaluate(() => { window.__calls = []; });
    await page.locator('#tl-shot-save').click();
    const saved = await page.evaluate(() => window.__calls.filter((c) => c.name === 'save_scenes').pop());
    const body = JSON.parse(typeof saved.args[0] === 'string' ? saved.args[0] : JSON.stringify(saved.args[0]));
    check('Lưu scene: gửi đủ scene và shot sang Ruby, hết dấu chưa lưu', body.scenes.length === 3 && body.shots.length === 3 && body.shots.every((x) => ['id', 'scene', 'start', 'duration', 'move'].every((k) => k in x)) && !(await sc()).dirty && (await page.locator('#tl-shot-save').isDisabled()));

    // Nạp từ model: shot trỏ tới scene không còn thì bị bỏ
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes.slice(0, 2), shots: b.shots, missing: 0 }), body);
    st = await sc();
    check('nạp từ model: shot trỏ tới scene không còn bị bỏ, còn lại hiện đủ trên làn Scene', st.shots.length === body.shots.filter((x) => x.scene !== ids[2]).length && (await page.locator('.tl-shot').count()) === st.shots.length && !st.dirty);
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes, shots: b.shots, missing: 0 }), body);

    // Animation nằm trong scene nào: dải nền, tên scene trên segment, và chế độ Animation
    await page.evaluate(() => window.VGD.onSegments({ segments: [
      { id: 'sa', name: 'Đáy vào', start: 5, duration: 2, lane: 0, members: [71], template: 'drop' }
    ], stored: true, missing: 0 }));
    await page.waitForTimeout(100);
    st = await sc();
    check('animation trong scene: mỗi shot có một dải nền mờ dưới các làn chuyển động', (await page.locator('.tl-band').count()) === st.shots.length);
    const sceneAt5 = st.scenes.find((x) => x.id === (st.shots.slice().sort((a, b) => a.start - b.start).filter((x) => x.start <= 5).pop() || st.shots[0]).scene);
    check('animation trong scene: chú thích segment cho biết nó nằm trong scene nào', (await page.locator('.tl-seg').first().getAttribute('title')).includes('trong scene "' + sceneAt5.name + '"'));
    await page.locator('#tl-mode').click();
    check('Switch View: về chế độ Animation, nút segment hiện lại, khung thuộc tính shot ẩn, làn Scene vẫn hiện', (await sc()).mode === 'animation' && (await page.locator('#tl-add').isVisible()) && !(await page.locator('#shot-inspector').isVisible()) && (await page.locator('.tl-shot').count()) === 3);
    const block1 = page.locator('.tl-shot').nth(1);
    await block1.click();
    check('chế độ Animation: bấm một shot là tua tới đầu shot (không sửa shot)', (await tl()).clock.t === (await sc()).shots[1].start && (await sc()).shots[1].start === 4);
    check('segment vẫn chạy cùng shot: tới giây 6 thì Đáy đang bay (segment và camera chạy song song)', await (async () => { await seekTo(6); const pose = await page.evaluate(() => window.VGD.__pose()); return pose[0].offset > 0; })());
    await page.evaluate(() => window.VGD.reset());

    let sp = null;
    // Pop In / Pop Out và Ease In (beta.23)
    check('Pop: tab Animation có thêm hai thẻ Phóng vào (Pop In) và Thu ra (Pop Out), tổng 16 thẻ, mỗi thẻ có hình', (await page.locator('#tl-templates button').count()) === 16 && (await page.locator('[data-template="pop_in"] svg.tpl-ico').count()) === 1 && (await page.locator('[data-template="pop_out"] svg.tpl-ico').count()) === 1);
    if ((await sc()).mode === 'scene') await page.locator('#tl-mode').click();
    await page.locator('.tl-seg').first().click();
    await tplClick('pop_in');
    const segSa = async () => (await tl()).segments.find((x) => x.id === 'sa');
    check('Pop In: chọn thẻ thì segment đổi mẫu, ô khoảng cách bay khóa và ghi "Không bay"', (await segSa()).template === 'pop_in' && (await page.locator('#tl-distance').isDisabled()) && (await page.locator('#tl-distance').getAttribute('placeholder')) === 'Không bay');
    await seekTo(6);
    let pose = await page.evaluate(() => window.VGD.__pose());
    check('Pop In: giữa chừng cấu kiện nhỏ hơn đúng cỡ (khoảng nửa) và KHÔNG dời chỗ (độ lệch 0)', pose[0].scale > 0.2 && pose[0].scale < 0.8 && pose[0].offset < 0.01, JSON.stringify(pose[0]));
    await seekTo(8);
    pose = await page.evaluate(() => window.VGD.__pose());
    check('Pop In: sau khi xong cấu kiện đúng cỡ 1', Math.abs(pose[0].scale - 1) < 1e-6 && pose[0].offset < 0.01);
    await tplClick('pop_out');
    await seekTo(6);
    pose = await page.evaluate(() => window.VGD.__pose());
    check('Pop Out: giữa chừng nhỏ hơn đúng cỡ và không dời chỗ', (await segSa()).template === 'pop_out' && pose[0].scale > 0.2 && pose[0].scale < 0.8 && pose[0].offset < 0.01, JSON.stringify(pose[0]));
    await seekTo(8);
    pose = await page.evaluate(() => window.VGD.__pose());
    check('Pop Out: sau khi xong cấu kiện thu về gần 0', pose[0].scale < 0.01);
    await page.locator('#tl-easing').selectOption('ease_in');
    check('Ease In: chọn "Êm đầu" thì ghi vào segment, đánh dấu chưa lưu', (await segSa()).easing === 'ease_in' && (await tl()).dirty);

    // Thời lượng mỗi vật và độ trễ bằng giây (beta.24)
    await page.evaluate(() => window.VGD.onSegments({ segments: [
      { id: 'sb', name: 'Nhiều vật', start: 0, duration: 3, lane: 0, members: [71, 72, 73], template: 'drop' }
    ], stored: true, missing: 0 }));
    await page.waitForTimeout(100);
    await page.locator('.tl-seg').first().click();
    const segSb = async () => (await tl()).segments.find((x) => x.id === 'sb');
    const nMem = (await segSb()).members.length;
    await page.locator('#tl-each').fill('2');
    await page.locator('#tl-each').dispatchEvent('change');
    await page.locator('#tl-stagger').fill('0.5');
    await page.locator('#tl-stagger').dispatchEvent('change');
    const timed = await segSb();
    check('giây: nhập mỗi vật 2 s và độ trễ 0,5 s thì tổng thời lượng = 2 + (n-1) × 0,5', nMem === 3 && Math.abs(timed.duration - (2 + (nMem - 1) * 0.5)) < 0.01, JSON.stringify([nMem, timed.duration, await status()]));
    check('giây: hai ô hiện lại đúng 2 và 0,5 sau khi vẽ lại', Number(await page.locator('#tl-each').inputValue()) === 2 && Number(await page.locator('#tl-stagger').inputValue()) === 0.5);
    await page.locator('#tl-stagger').fill('5');
    await page.locator('#tl-stagger').dispatchEvent('change');
    check('giây: độ trễ lớn hơn thời lượng mỗi vật bị từ chối, segment không đổi, có báo', (await segSb()).duration === timed.duration && (await status()).includes('Độ trễ'), await status());
    await page.locator('#tl-each').fill('0');
    await page.locator('#tl-each').dispatchEvent('change');
    check('giây: thời lượng mỗi vật 0 bị từ chối', (await segSb()).duration === timed.duration && (await status()).includes('lớn hơn 0'), await status());
    await page.locator('#tl-interval').evaluate((el) => { el.value = '1'; el.dispatchEvent(new Event('input', { bubbles: true })); });
    check('giây: kéo thanh nhịp (chưa nhả) thì hai ô đổi theo ngay: nhịp 1 = đồng loạt, độ trễ 0', Number(await page.locator('#tl-stagger').inputValue()) === 0);
    await page.evaluate(() => window.VGD.onSegments({ segments: [
      { id: 'sa', name: 'Đáy vào', start: 5, duration: 2, lane: 0, members: [71], template: 'drop' }
    ], stored: true, missing: 0 }));
    await page.waitForTimeout(100);
    await page.locator('.tl-seg').first().click();

    // Slide 4 hướng và Tháo dỡ (beta.24). Nút Tháo dỡ nằm ở tab Animation.
    const disClick = async () => { await page.locator('#rtab-template').click(); await page.locator('#tl-disassemble').click(); await page.locator('#rtab-settings').click(); };
    const disPressed = async () => { await page.locator('#rtab-template').click(); const v = await page.locator('#tl-disassemble').getAttribute('aria-pressed'); await page.locator('#rtab-settings').click(); return v; };
    await tplClick('slide_left');
    await page.locator('#tl-easing').selectOption('ease_out');
    check('Slide: chọn Trượt từ trái thì ô Tự động của khoảng cách bay mở (và đang tích)', (await segSa()).template === 'slide_left' && !(await page.locator('#tl-distance-auto').isDisabled()) && (await page.locator('#tl-distance-auto').isChecked()));
    await seekTo(0.5 + (await segSa()).start);
    pose = await page.evaluate(() => window.VGD.__pose());
    check('Slide: giữa chừng cấu kiện đầu đang lệch khỏi chỗ lắp', pose.some((x) => x.offset > 0.01), JSON.stringify(pose[0]));
    for (const dir of ['slide_right', 'slide_front', 'slide_back']) {
      await tplClick(dir);
      check('Slide: thẻ ' + dir + ' đổi mẫu và sáng lên', (await segSa()).template === dir && (await page.locator('[data-template="' + dir + '"]').getAttribute('aria-pressed')) === 'true');
    }
    await tplClick('slide_left');
    const before = await segSa();
    check('Tháo dỡ: nút bấm được khi có segment, chưa bật với mẫu đi vào', !(await page.locator('#tl-disassemble').isDisabled()) && (await disPressed()) === 'false');
    await disClick();
    const dis = await segSa();
    check('Tháo dỡ: bấm thì thành bản rời đi cùng hướng, đảo thứ tự, easing ê đầu, hiện trước / ẩn sau, nút sáng, thẻ gốc vẫn sáng',
      dis.template === 'slide_left_out' && dis.reverse === !before.reverse && dis.easing === 'ease_in' && dis.visibility.beforeStart === true && dis.visibility.afterEnd === false &&
      (await page.locator('#tl-disassemble').getAttribute('aria-pressed')) === 'true' && (await page.locator('[data-template="slide_left"]').getAttribute('aria-pressed')) === 'true', JSON.stringify(dis));
    await disClick();
    const back = await segSa();
    check('Tháo dỡ: bấm lại thì trở về đúng như cũ (mẫu, đảo chiều, easing, hiện / ẩn)', back.template === before.template && back.reverse === before.reverse && back.easing === before.easing && back.visibility.beforeStart === before.visibility.beforeStart && back.visibility.afterEnd === before.visibility.afterEnd);
    await disClick();
    await tplClick('pop_in');
    check('Tháo dỡ: đổi sang thẻ khác vẫn giữ nút ở trạng thái đúng với mẫu mới (Phóng vào = đi vào, nút tắt)', (await page.locator('#tl-disassemble').getAttribute('aria-pressed')) === 'false');
    await page.evaluate(() => window.VGD.reset());

    // Add Current View đặt tại vạch chạy (chỗ trống), trùng shot khác thì sang chỗ trống gần nhất sau nó
    await page.evaluate(() => window.VGD.reset());
    await page.evaluate(() => window.VGD.onScenes({ scenes: [{ id: 'p1', name: 'p1', theta: 0.8, phi: 1.1, dist: 3000, target: [800, 200, 200], hidden: [], hiddenTags: [], thumb: '' }], shots: [{ id: 'sh1', scene: 'p1', start: 0, duration: 4, move: 2 }, { id: 'sh2', scene: 'p1', start: 10, duration: 2, move: 1 }], missing: 0 }));
    await page.waitForTimeout(100);
    if ((await sc()).mode !== 'scene') await page.locator('#tl-mode').click();
    await seekTo(5);
    await page.keyboard.press('Alt+c');
    sp = await sc();
    check('Add Current View tại vạch chạy (giây 5, chỗ trống): shot mới bắt đầu đúng giây 5, báo "tại vạch chạy"', sp.shots.length === 3 && sp.shots[2].start === 5 && (await status()).includes('tại vạch chạy'));
    await page.evaluate(() => window.VGD.onScenes({ scenes: [{ id: 'p1', name: 'p1', theta: 0.8, phi: 1.1, dist: 3000, target: [800, 200, 200], hidden: [], hiddenTags: [], thumb: '' }], shots: [{ id: 'sh1', scene: 'p1', start: 0, duration: 4, move: 2 }, { id: 'sh2', scene: 'p1', start: 10, duration: 2, move: 1 }], missing: 0 }));
    await seekTo(8);
    await page.keyboard.press('Alt+c');
    sp = await sc();
    check('Add Current View tại vạch chạy giây 8 (8 đến 12 trùng shot giây 10): sang sau shot đó, giây 12', sp.shots.length === 3 && sp.shots[2].start === 12);
    await page.evaluate(() => window.VGD.reset());
    await page.evaluate(() => window.VGD.onScenes({ scenes: [{ id: 'p1', name: 'p1', theta: 0.8, phi: 1.1, dist: 3000, target: [800, 200, 200], hidden: [], hiddenTags: [], thumb: '' }], shots: [{ id: 'sh1', scene: 'p1', start: 0, duration: 4, move: 2 }], missing: 0 }));
    await page.keyboard.press('Alt+c');
    sp = await sc();
    check('Add Current View khi chưa dùng vạch chạy: vẫn nối vào cuối (giây 4), báo "nối vào cuối"', sp.shots.length === 2 && sp.shots[1].start === 4 && (await status()).includes('nối vào cuối'));

    // Thu phóng timeline bằng Alt + cuộn chuột
    const zoom = async () => (await tl()).zoom;
    const scrollBox = await page.locator('#tl-scroll').boundingBox();
    const overX = scrollBox.x + 58 + 2 * 40; // dưới con trỏ là giây 2 (đủ chỗ cuộn khi phóng to; timeline ngắn thì không cuộn quá nội dung)
    await page.mouse.move(overX, scrollBox.y + 60);
    check('thu phóng: mặc định 40 pixel mỗi giây', (await zoom()) === 40);
    await page.mouse.wheel(0, -300);
    await page.waitForTimeout(100);
    check('thu phóng: cuộn chuột KHÔNG giữ Alt thì không đổi mức thu phóng', (await zoom()) === 40);
    await page.keyboard.down('Alt');
    await page.mouse.wheel(0, -300);
    await page.keyboard.up('Alt');
    await page.waitForTimeout(100);
    const zoomedIn = await zoom();
    check('thu phóng: Alt + cuộn lên thì phóng to (khối shot rộng ra theo đúng tỉ lệ)', zoomedIn > 40 && Math.abs((await page.locator('.tl-shot').first().evaluate((el) => el.offsetWidth)) - 4 * zoomedIn) < 1.5, String(zoomedIn));
    const timeUnder = async () => { const r = await page.locator('#tl-scroll').boundingBox(); const left = await page.locator('#tl-scroll').evaluate((el) => el.scrollLeft); return (overX - r.x + left - 58) / (await zoom()); };
    await page.keyboard.down('Alt');
    await page.mouse.wheel(0, -200);
    await page.keyboard.up('Alt');
    await page.waitForTimeout(100);
    check('thu phóng: thời điểm dưới con trỏ đứng yên khi phóng to (sai số dưới 0,1 giây quanh giây 2)', Math.abs((await timeUnder()) - 2) < 0.1, String(await timeUnder()));
    await page.keyboard.down('Alt');
    await page.mouse.wheel(0, 20000);
    await page.keyboard.up('Alt');
    await page.waitForTimeout(100);
    check('thu phóng: thu nhỏ hết cỡ dừng ở 10 pixel mỗi giây (không nhỏ hơn)', (await zoom()) === 10);
    const ticks = await page.locator('.tl-tick').allTextContents();
    check('thu phóng: thu nhỏ thì vạch chia thưa ra (cách 5 giây) cho chữ khỏi chồng nhau', ticks[1] === '5s' && ticks[2] === '10s', ticks.slice(0, 4).join(','));
    await page.keyboard.down('Alt');
    await page.mouse.wheel(0, -40000);
    await page.keyboard.up('Alt');
    await page.waitForTimeout(100);
    check('thu phóng: phóng to hết cỡ dừng ở 160 pixel mỗi giây (không lớn hơn); vẫn tua được bằng cách bấm thước', (await zoom()) === 160 && (await page.locator('.tl-tick').nth(1).textContent()) === '1s');
    await page.keyboard.down('Alt');
    await page.mouse.wheel(0, 40000);
    await page.keyboard.up('Alt');
    await page.waitForTimeout(100);
    check('thu phóng: thu nhỏ lại rồi bấm thước tua vẫn đúng tỉ lệ (giây 3 ở mức đang dùng)', await (async () => {
      const z = await zoom();
      const r = await page.locator('#tl-ruler').boundingBox();
      await page.mouse.click(r.x + 58 + 3 * z, r.y + 10);
      await page.waitForTimeout(100);
      return Math.abs((await tl()).clock.t - 3) < 0.1;
    })());
    // trả về mức mặc định và dữ liệu như trước đoạn này cho phần video bên dưới
    await page.keyboard.down('Alt');
    await page.mouse.wheel(0, -2000);
    await page.keyboard.up('Alt');
    await page.evaluate(() => window.VGD.reset());
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes, shots: b.shots, missing: 0 }), body);
    await page.waitForTimeout(100);

    // Easing camera của từng shot
    if ((await sc()).mode !== 'scene') await page.locator('#tl-mode').click();
    await page.locator('.tl-shot').nth(1).click();
    check('easing camera: khung thuộc tính shot có ô Easing camera, mặc định Êm hai đầu', (await page.locator('#shot-ease').inputValue()) === 'ease_in_out');
    await page.locator('#shot-ease').selectOption('linear');
    check('easing camera: chọn Đều thì ghi vào shot đang chọn, hoàn tác được', (await sc()).shots[1].ease === 'linear' && (await sc()).dirty);
    await page.locator('#shot-ease').selectOption('ease_in');
    await page.locator('#tl-shot-undo').click();
    check('easing camera: Hoàn tác trả về lựa chọn trước (Đều)', (await sc()).shots[1].ease === 'linear');
    await page.evaluate(() => window.__calls = []);
    await page.locator('#tl-shot-save').click();
    const savedEase = await page.evaluate(() => window.__calls.filter((c) => c.name === 'save_scenes').pop());
    const bodyEase = JSON.parse(typeof savedEase.args[0] === 'string' ? savedEase.args[0] : JSON.stringify(savedEase.args[0]));
    check('easing camera: Lưu scene gửi easing của từng shot sang Ruby', bodyEase.shots.map((x) => x.ease).join() === 'ease_in_out,linear,ease_in_out');
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes, shots: b.shots, missing: 0 }), body);
    await page.waitForTimeout(100);

    // Camera chuyển động theo mẫu (Camera Movement của D5)
    if ((await sc()).mode !== 'scene') await page.locator('#tl-mode').click();
    await page.locator('.tl-shot').nth(1).click();
    check('camera chuyển động: bảng shot có ô Chuyển động camera, mặc định Đứng yên', (await page.locator('#shot-motion').inputValue()) === 'none');
    await page.locator('#rtab-template').click();
    check('camera chuyển động: tab Mẫu có 7 thẻ Camera, thẻ Đứng yên đang sáng', (await page.locator('#cam-templates button').count()) === 7 && (await page.locator('[data-motion="none"]').getAttribute('aria-pressed')) === 'true');
    await page.locator('[data-motion="orbit_left"]').click();
    check('camera chuyển động: đang chọn shot thì bấm Quay trái đặt cho shot đó, thẻ sáng, ô chọn đổi theo', (await sc()).shots[1].motion === 'orbit_left' && (await page.locator('[data-motion="orbit_left"]').getAttribute('aria-pressed')) === 'true' && (await page.locator('#shot-motion').inputValue()) === 'orbit_left');
    await page.locator('#tl-shot-undo').click();
    check('camera chuyển động: Hoàn tác trả về Đứng yên', (await sc()).shots[1].motion === 'none');
    await page.locator('#tl-mode').click(); // về chế độ Animation: không có shot đang chọn
    const shotCount = (await sc()).shots.length;
    await page.locator('#rtab-template').click();
    await page.locator('[data-motion="push_in"]').click();
    const madeCam = await sc();
    check('camera chuyển động: chưa chọn shot thì bấm Tiến lại gần lưu góc đang xem thành shot mới có chuyển động đó, chuyển sang chế độ Scene', madeCam.shots.length === shotCount + 1 && madeCam.shots[madeCam.shots.length - 1].motion === 'push_in' && madeCam.mode === 'scene');
    await page.evaluate(() => window.__calls = []);
    await page.locator('#tl-shot-save').click();
    const savedCam = await page.evaluate(() => window.__calls.filter((c) => c.name === 'save_scenes').pop());
    const bodyCam = JSON.parse(typeof savedCam.args[0] === 'string' ? savedCam.args[0] : JSON.stringify(savedCam.args[0]));
    check('camera chuyển động: Lưu scene gửi chuyển động của từng shot sang Ruby', bodyCam.shots[bodyCam.shots.length - 1].motion === 'push_in' && bodyCam.shots[0].motion === 'none');
    await page.locator('#tl-shot-undo').click();
    check('camera chuyển động: Hoàn tác bỏ cả scene và shot mới (một bước)', (await sc()).shots.length === shotCount);
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes, shots: b.shots, missing: 0 }), body);
    await page.waitForTimeout(100);

    // Nhiều Clip (như D5): mỗi clip segment và shot riêng, dùng chung scene
    if ((await sc()).mode === 'scene') await page.locator('#tl-mode').click();
    check('clip: dữ liệu chưa có clip thì chỉ có Clip 1', (await page.locator('#tl-clip option').count()) === 1 && (await page.locator('#tl-clip option').first().textContent()) === 'Clip 1');
    await page.evaluate(() => window.VGD.onSegments({ stored: true, missing: 0, segments: [
      { id: 's1', name: 'Toàn bộ', start: 0, duration: 1, members: [], lane: 0 },
      { id: 's1', name: 'Chỉ cánh', start: 0, duration: 2, members: [], lane: 0, clip: 'c2' }] }));
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes, shots: b.shots, clips: [{ id: 'c1', name: 'Toàn cảnh' }, { id: 'c2', name: 'Cận cảnh' }], missing: 0 }), body);
    await page.waitForTimeout(100);
    const clipOpts = await page.locator('#tl-clip option').allTextContents();
    check('clip: đọc danh sách clip từ model, mở clip đầu', clipOpts.join() === 'Toàn cảnh,Cận cảnh' && (await sc()).clip === 'c1');
    check('clip: timeline chỉ hiện segment và shot của clip đang mở', (await tl()).segments.map((x) => x.name).join() === 'Toàn bộ' && (await tl()).segmentsAll.length === 2 && (await sc()).shots.length === body.shots.length);
    await page.locator('#tl-clip').selectOption('c2');
    check('clip: đổi sang Cận cảnh thì thấy segment của nó, làn shot trống, lịch sử Hoàn tác xóa', (await tl()).segments.map((x) => x.name).join() === 'Chỉ cánh' && (await sc()).shots.length === 0 && (await tl()).undo === 0 && (await sc()).shotsAll.length === body.shots.length);
    await page.locator('#tl-clip-more').click();
    check('clip: nút ⋯ mở menu 4 mục', await page.locator('#clip-menu').isVisible() && (await page.locator('#clip-menu button').count()) === 4);
    await page.locator('#clip-menu [data-act="add"]').click();
    check('clip: Clip mới thêm clip thứ ba trống và mở nó, scene chưa lưu', (await page.locator('#tl-clip option').count()) === 3 && (await sc()).clip === 'c3' && (await tl()).segments.length === 0 && (await sc()).dirty === true);
    await page.locator('#tl-clip-more').click();
    await page.locator('#clip-menu [data-act="rename"]').click();
    check('clip: Đổi tên hiện ô nhập thay ô chọn', await page.locator('#tl-clip-name').isVisible() && !(await page.locator('#tl-clip').isVisible()));
    await page.locator('#tl-clip-name').fill('Phim chậm');
    await page.locator('#tl-clip-name').press('Enter');
    check('clip: Enter lưu tên mới', (await page.locator('#tl-clip option:checked').textContent()) === 'Phim chậm' && await page.locator('#tl-clip').isVisible());
    await page.locator('#tl-clip-more').click();
    await page.locator('#clip-menu [data-act="del"]').click();
    check('clip: Xóa bấm lần đầu chỉ hỏi lại, chưa xóa', (await page.locator('#clip-menu [data-act="del"]').textContent()).indexOf('Bấm lại') === 0 && await page.locator('#clip-menu').isVisible() && (await sc()).clips.length === 3);
    await page.locator('#clip-menu [data-act="del"]').click();
    check('clip: bấm lại thì xóa, mở clip liền trước', (await sc()).clips.map((x) => x.id).join() === 'c1,c2' && (await sc()).clip === 'c2' && await page.locator('#clip-menu').isHidden());
    await page.evaluate(() => { window.__calls = []; });
    await page.locator('#tl-clip-more').click();
    await page.locator('#clip-menu [data-act="dup"]').click();
    check('clip: Nhân bản chép segment sang clip mới, chuyển động chưa lưu', (await sc()).clip === 'c3' && (await tl()).segments.map((x) => x.name).join() === 'Chỉ cánh' && (await tl()).dirty === true);
    await page.waitForTimeout(450);
    const unsavedClip = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'unsaved').pop();
    const unsavedBody = unsavedClip ? JSON.parse(unsavedClip.args[0]) : null;
    check('clip: hỏi lưu khi đóng gửi đủ mọi clip (kể cả khi lịch sử Hoàn tác đã xóa lúc đổi clip)', !!unsavedBody && unsavedBody.segments.length === 3 && unsavedBody.scenes.clips.length === 3);
    await page.locator('#tl-save').click();
    const segSavedClip = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_segments').pop();
    const segBody = JSON.parse(segSavedClip.args[0]);
    check('clip: Lưu chuyển động gửi segment của mọi clip, mỗi cái ghi clip của nó', segBody.segments.map((x) => x.clip).sort().join() === 'c1,c2,c3');
    await page.locator('#tl-mode').click();
    await page.locator('#tl-shot-save').click();
    const scSavedClip = (await page.evaluate(() => window.__calls)).filter((c) => c.name === 'save_scenes').pop();
    const scBody = JSON.parse(scSavedClip.args[0]);
    check('clip: Lưu scene gửi danh sách clip và shot của mọi clip', scBody.clips.map((x) => x.name).join() === 'Toàn cảnh,Cận cảnh,Cận cảnh (bản sao)' && scBody.shots.length === body.shots.length && scBody.shots.every((x) => x.clip === 'c1'));
    await page.evaluate(() => window.VGD.onSegments({ segments: [], stored: true, missing: 0 }));
    await page.evaluate((b) => window.VGD.onScenes({ scenes: b.scenes, shots: b.shots, missing: 0 }), body);
    await page.waitForTimeout(100);
    check('clip: đọc lại dữ liệu cũ (không có clip) thì về Clip 1 với đủ shot', (await sc()).clip === 'c1' && (await sc()).clips.length === 1 && (await sc()).shots.length === body.shots.length);

    // Video: camera theo shot và nhóm ẩn theo shot (cắt cứng khi shot 3 bắt đầu); quay thời gian thực nên chờ đủ độ dài timeline
    await page.evaluate(() => window.VGD.onSegments({ segments: [], stored: true, missing: 0 }));
    await page.evaluate(() => {
      window.__rec = {};
      HTMLCanvasElement.prototype.captureStream = function (fps) { window.__rec.fps = fps; return {}; };
      window.MediaRecorder = class {
        constructor() {}
        start() {}
        stop() { this.ondataavailable({ data: new Blob(['x'], { type: 'video/webm' }) }); this.onstop(); }
        static isTypeSupported(type) { return type.indexOf('video/webm') === 0; }
      };
      window.VGD.__refreshVideoFormats();
      window.VGD.__setNumbers({ on: true, style: 'leader' });
      window.VGD.__setExport({ aspect: '16:9', quality: 'fast' });
    });
    await page.evaluate(() => { window.__calls = []; });
    await page.evaluate(() => window.VGD.onVideo({ format: 'webm' }));
    const frames = [];
    for (let i = 0; i < 400; i++) {
      await page.waitForTimeout(100);
      const d = await page.evaluate(() => window.VGD.__debug().lastDraw);
      if (d && d.context === 'video' && d.canvasWidth) frames.push({ dir: d.dir, drawn: d.drawn });
      if ((await page.evaluate(() => window.__calls)).some((c) => c.name === 'save_video')) break;
    }
    const last = frames[frames.length - 1];
    const want = (() => { const s = st.scenes[2]; return [Math.sin(s.phi) * Math.cos(s.theta), Math.sin(s.phi) * Math.sin(s.theta), Math.cos(s.phi)]; })();
    const first = (() => { const s = st.scenes[0]; return [Math.sin(s.phi) * Math.cos(s.theta), Math.sin(s.phi) * Math.sin(s.theta), Math.cos(s.phi)]; })();
    check('video theo shot: quay xong, khung cuối nhìn đúng hướng của scene cuối', frames.length > 5 && !!last && last.dir.every((v, i) => Math.abs(v - want[i]) < 0.01));
    check('video theo shot: khung đầu nhìn đúng hướng scene đầu (trước khi bay sang scene sau)', frames.length > 0 && frames[0].dir.every((v, i) => Math.abs(v - first[i]) < 0.02));
    const drawnMax = Math.max.apply(null, frames.map((f) => f.drawn));
    check('video theo shot: nhóm Hông ẩn theo scene cuối (ít hơn một nhãn so với lúc đầu)', drawnMax >= 2 && last.drawn === drawnMax - 1);
    check('video: xong thì trả khung 3D về bình thường (không còn theo shot), Hông vẫn theo nút mắt', (await sc()).override === false && (await sc()).hidden.join() === '72');
  }

  check('không có lỗi JavaScript trên trang', errors.length === 0, errors.join(' | '));
  await browser.close();
  console.log('');
  console.log(failed.length === 0 ? `TẤT CẢ ĐẠT (${pass})` : `CÓ ${failed.length} LỖI: ${failed.join(' | ')}`);
  process.exit(failed.length === 0 ? 0 : 1);
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
