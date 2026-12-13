// Chế độ Render của VGD Render (giai đoạn 0 kế hoạch render kiểu D5). File này chỉ được nạp khi người dùng bật
// Render lần đầu (dialog.js chèn thẻ <script>), nên ai chỉ dùng sơ đồ lắp ráp không tải phần này.
// Khung render có bộ vẽ riêng (màu sRGB, tone mapping ACES, ánh sáng vật lý), chiếm cả cửa sổ như D5 (sơ đồ lắp ráp là
// chế độ riêng); điều hướng ở render_camera.js (nạp trước file này).
// Ruby gửi model dạng GLB (core/model_export.rb, core/glb_writer.rb) từng đoạn base64 qua VGD.onRenderBegin / Chunk / End.
// Viết cho Chromium 88 (SketchUp 2022/2023): không dùng cú pháp mới hơn (dev/test_compat.cjs).
(function () {
  'use strict';

  const BACKGROUND = 0xc9d3de; // nền tạm (sRGB) cho tới khi có bầu trời ở giai đoạn 3

  let stage = null;
  let renderer = null;
  let scene = null;
  let camera = null;
  let nav = null; // điều hướng kiểu D5 (render_camera.js)
  const raycaster = new THREE.Raycaster();
  const DOWN = new THREE.Vector3(0, -1, 0);
  const NAV_KEY = 'vgd.render.rendercam'; // cách điều hướng, phơi sáng, mặt cắt (không lưu góc nhìn)
  const PANEL_KEY = 'vgd.render.renderpanels'; // bảng thông số, bảng bên phải đang bật hay tắt, tab đang mở
  const QUALITY_KEY = 'vgd.render.quality'; // mức chất lượng Thấp / Vừa / Cao (render_quality.js)
  let speedTimer = null;
  let lastFrame = 0;
  let sun = null;
  let modelRoot = null;
  let bounds = null;
  let sketchupCamera = null;
  let incoming = null;
  let stats = null;
  let dirty = true;
  let active = false;
  let hooks = {}; // dialog.js đưa vào: request(full) gọi Ruby đọc model, setLive(on), setViewSync(on)
  // LiveSync: hình (mesh) đã nhận, theo khóa Ruby (định nghĩa | vật liệu kế thừa). Lần cập nhật Ruby chỉ gửi mesh đổi,
  // node của mesh không đổi chỉ mang khóa (extras.meshKey) và được dựng lại từ đây.
  let meshCache = new Map();
  let updates = 0;
  let missingMeshes = 0;
  const sync = { live: true, view: false };
  // Góc nhìn (tab Góc nhìn): Scene SketchUp (chỉ đọc) và góc nhìn đã lưu trong model. Ruby giữ bản gốc: mỗi lần lưu gửi
  // cả danh sách, Ruby ghi model rồi gửi lại (VGD.onRenderViews), giao diện vẽ theo bản Ruby gửi.
  const views = { pages: [], saved: [], loaded: false, pending: false, editing: null };
  let quality = null; // thông số mức chất lượng đang dùng (VGDRenderQuality.settings)
  const fps = { frames: 0, since: 0, value: 0 };
  let statsStale = false;
  const el = {};

  // Hàng điều chỉnh ở bảng Camera: thanh kéo + số. key: tên thông số của render_camera.js (fov, exposure...).
  function slider(key, label, step, unit, tip) {
    const range = VGDRenderCamera.LIMITS[key];
    return '<label class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span>' +
      '<span class="rd-slider"><input type="range" id="rd-' + key + '" data-key="' + key + '" min="' + range[0] + '" max="' + range[1] + '" step="' + step + '" aria-label="' + label + '">' +
      '<span class="rd-value"><input type="text" id="rd-' + key + '-num" data-key="' + key + '" inputmode="decimal" aria-label="' + label + ' (số)">' + unit + '</span></span></label>';
  }

  // Bố cục kiểu D5: thanh công cụ trên cùng, khung render chiếm phần lớn, bảng thuộc tính bên phải (tab Camera).
  function build(container, dialogHooks) {
    hooks = dialogHooks || {};
    stage = document.createElement('div');
    stage.id = 'render-stage';
    stage.className = 'render-stage';
    stage.hidden = true;
    stage.innerHTML =
      '<div class="rd-bar" role="toolbar" aria-label="Công cụ Render">' +
      '<div class="rd-group">' +
      '<button type="button" id="render-refresh" title="Đọc lại cả model đang mở trong SketchUp">Làm mới</button>' +
      '<button type="button" id="render-live" class="render-toggle" aria-pressed="true" title="LiveSync: tự cập nhật khi sửa model trong SketchUp">LiveSync</button>' +
      '<button type="button" id="render-viewsync" class="render-toggle" aria-pressed="false" title="Khung render đi theo góc nhìn của SketchUp">Theo góc SketchUp</button>' +
      '<span id="render-sync" class="render-sync" hidden>Đang cập nhật...</span>' +
      '</div>' +
      '<div class="rd-group rd-seg" role="group" aria-label="Kiểu di chuyển">' +
      '<button type="button" id="rd-nav-free" data-mode="free" aria-pressed="true" title="Tự do: chuột giữa xoay quanh điểm, chuột phải nhìn quanh, W A S D Q E bay">Tự do</button>' +
      '<button type="button" id="rd-nav-walk" data-mode="walk" aria-pressed="false" title="Đi bộ: mắt cách sàn, tường chặn, bước lên bậc thấp; Q / E hạ / nâng tầm mắt">Đi bộ</button>' +
      '</div>' +
      '<div class="rd-group rd-seg" id="rd-quality" role="group" aria-label="Chất lượng">' +
      '<button type="button" data-quality="low" aria-pressed="false" title="Thấp: nhẹ máy nhất, không bóng đổ, hình hơi mờ. Hợp khi model nặng hoặc máy yếu">Thấp</button>' +
      '<button type="button" data-quality="medium" aria-pressed="false" title="Vừa: có bóng đổ, độ phân giải thường. Cân bằng giữa đẹp và mượt">Vừa</button>' +
      '<button type="button" data-quality="high" aria-pressed="true" title="Cao: nét nhất, bóng đổ mịn (như bản trước). Nặng máy nhất">Cao</button>' +
      '</div>' +
      '<div class="rd-group">' +
      '<button type="button" id="render-fit" title="Đưa cả model vào khung nhìn">Vừa khung</button>' +
      '<button type="button" id="render-sketchup" title="Về góc nhìn đang xem trong SketchUp lúc làm mới">Góc SketchUp</button>' +
      '<button type="button" id="rd-stats-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn bảng thông số (tam giác, khung hình / giây, thời gian nạp)">Thông số</button>' +
      '<button type="button" id="rd-side-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn bảng thuộc tính bên phải">Bảng</button>' +
      '</div>' +
      '</div>' +
      '<div class="rd-body">' +
      '<div class="rd-view" id="rd-view">' +
      '<canvas id="render-canvas" tabindex="0" aria-label="Khung render" title="Chuột giữa: xoay quanh điểm · Shift + chuột giữa: dời · Cuộn: tiến / lùi · Chuột phải: nhìn quanh · W A S D Q E: di chuyển (Shift nhanh, Space chậm) · F8: 2 điểm tụ"></canvas>' +
      '<div id="render-loading" class="render-loading" hidden><span id="render-loading-text"></span></div>' +
      '<dl id="render-stats" class="render-stats vgd-selectable" aria-label="Thông số khung render"></dl>' +
      '<span id="rd-speed-badge" class="rd-speed" hidden></span>' +
      '<p id="render-msg" class="render-msg vgd-selectable" role="status"></p>' +
      '</div>' +
      '<aside class="rd-side" id="rd-side" aria-label="Thuộc tính render">' +
      '<div class="tab-row" role="tablist" aria-label="Thuộc tính render">' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="true" id="rd-tab-camera" data-tab="camera" aria-controls="rd-pane-camera">Camera</button>' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="false" id="rd-tab-views" data-tab="views" aria-controls="rd-pane-views">Góc nhìn</button>' +
      '</div>' +
      '<div class="rd-pane" id="rd-pane-camera" role="tabpanel" aria-labelledby="rd-tab-camera">' +
      '<div class="props-card"><span class="group-label">Ống kính</span>' +
      '<div class="rd-row"><span class="rd-label">Phép chiếu</span><span class="rd-seg" role="group" aria-label="Phép chiếu">' +
      '<button type="button" id="rd-persp" aria-pressed="true" title="Phối cảnh thường (phím P)">Phối cảnh</button>' +
      '<button type="button" id="rd-twopoint" aria-pressed="false" title="Phối cảnh 2 điểm tụ: đường thẳng đứng luôn thẳng đứng (phím F8)">2 điểm tụ</button>' +
      '</span></div>' +
      slider('fov', 'Góc nhìn (FOV)', 1, '°', 'Góc nhìn theo chiều dọc: nhỏ là nhìn hẹp (như zoom), lớn là nhìn rộng') +
      slider('exposure', 'Phơi sáng', 0.1, ' EV', 'Sáng hơn (+) hoặc tối hơn (-) toàn khung, mỗi 1 EV gấp đôi độ sáng') +
      slider('clip', 'Mặt cắt gần', 0.1, ' m', 'Bỏ phần model gần camera hơn khoảng này (nhìn xuyên tường). 0 là tắt') +
      '</div>' +
      '<div class="props-card"><span class="group-label">Di chuyển</span>' +
      slider('speed', 'Tốc độ', 1, '', 'Tốc độ bay / đi bằng phím W A S D (giữ chuột phải + cuộn cũng đổi được)') +
      slider('eye', 'Tầm mắt (Đi bộ)', 0.05, ' m', 'Chiều cao mắt khi Đi bộ (phím Q / E cũng chỉnh được)') +
      slider('mouse', 'Tốc độ chuột', 0.1, '×', 'Tốc độ xoay khi kéo chuột') +
      '<button type="button" id="rd-reset" class="rd-reset" title="Trả phơi sáng, mặt cắt, tốc độ, tầm mắt, tốc độ chuột về mặc định">Mặc định</button>' +
      '</div>' +
      '<div class="props-card rd-keys"><span class="group-label">Phím và chuột</span>' +
      '<dl><dt>Chuột giữa kéo</dt><dd>Xoay quanh điểm dưới con trỏ</dd><dt>Shift + chuột giữa</dt><dd>Dời ngang</dd>' +
      '<dt>Cuộn</dt><dd>Tiến / lùi về phía con trỏ</dd><dt>Chuột phải kéo</dt><dd>Nhìn quanh tại chỗ</dd>' +
      '<dt>W A S D</dt><dd>Tiến, trái, lùi, phải</dd><dt>Q / E</dt><dd>Xuống / lên (Đi bộ: hạ / nâng tầm mắt)</dd>' +
      '<dt>Shift / Space</dt><dd>Nhanh gấp 3 / chậm lại</dd><dt>Chuột phải + cuộn</dt><dd>Đổi tốc độ</dd><dt>F8 / P</dt><dd>2 điểm tụ / phối cảnh</dd></dl>' +
      '</div>' +
      '</div>' +
      '<div class="rd-pane" id="rd-pane-views" role="tabpanel" aria-labelledby="rd-tab-views" hidden>' +
      '<div class="props-card"><span class="group-label">Góc nhìn đã lưu</span>' +
      '<button type="button" id="rd-view-add" class="rd-reset" title="Lưu góc đang xem trong khung render (vị trí, hướng, góc nhìn, 2 điểm tụ) vào model. Ctrl+Z trong SketchUp để hoàn tác">Lưu góc nhìn hiện tại</button>' +
      '<ul id="rd-saved" class="rd-list" aria-label="Góc nhìn đã lưu"></ul>' +
      '<p id="rd-saved-empty" class="rd-hint">Chưa có góc nhìn nào. Xoay tới góc đẹp rồi bấm nút ở trên.</p>' +
      '</div>' +
      '<div class="props-card"><span class="group-label">Scene của SketchUp</span>' +
      '<ul id="rd-pages" class="rd-list" aria-label="Scene của SketchUp"></ul>' +
      '<p id="rd-pages-empty" class="rd-hint">Model chưa có Scene. Scene tạo trong SketchUp sẽ hiện ở đây.</p>' +
      '</div>' +
      '</div>' +
      '</aside>' +
      '</div>';
    container.appendChild(stage);
    ['render-canvas', 'render-loading', 'render-loading-text', 'render-stats', 'render-msg', 'render-live', 'render-viewsync', 'render-sync',
      'rd-view', 'rd-side', 'rd-stats-btn', 'rd-side-btn', 'rd-nav-free', 'rd-nav-walk', 'rd-persp', 'rd-twopoint', 'rd-speed-badge',
      'rd-tab-camera', 'rd-tab-views', 'rd-pane-camera', 'rd-pane-views', 'rd-view-add', 'rd-saved', 'rd-saved-empty', 'rd-pages',
      'rd-pages-empty'].forEach((id) => { el[id] = stage.querySelector('#' + id); });

    renderer = new THREE.WebGLRenderer({ canvas: el['render-canvas'], antialias: true });
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.0;
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFShadowMap;

    scene = new THREE.Scene();
    // Khung sơ đồ tắt ColorManagement (giữ màu như three.js r150), nên màu hex ở đây phải tự đổi sang tuyến tính.
    scene.background = new THREE.Color(BACKGROUND).convertSRGBToLinear();
    const pmrem = new THREE.PMREMGenerator(renderer);
    scene.environment = pmrem.fromScene(new THREE.RoomEnvironment(), 0.04).texture;
    pmrem.dispose();
    scene.environmentIntensity = 0.5;
    const hemi = new THREE.HemisphereLight(new THREE.Color(0xe8f0ff).convertSRGBToLinear(), new THREE.Color(0x8a7f72).convertSRGBToLinear(), 0.8);
    sun = new THREE.DirectionalLight(0xffffff, 2.5);
    sun.castShadow = true;
    sun.shadow.mapSize.set(4096, 4096);
    sun.shadow.bias = -0.0003;
    sun.shadow.normalBias = 0.02;
    sun.shadow.radius = 2;
    scene.add(hemi, sun, sun.target);
    applyQuality(readQuality());

    camera = new THREE.PerspectiveCamera(35, 1, 0.05, 5000);
    nav = VGDRenderCamera.create({
      camera: camera,
      dom: el['render-canvas'],
      settings: readNavSettings(),
      active: () => active,
      pick: pick,
      groundAt: groundAt,
      blocked: blocked,
      onChange: () => { dirty = true; },
      onSettings: navSettingsChanged
    });
    nav.lookAt(new THREE.Vector3(8, 6, 8), new THREE.Vector3(0, 0, 0));

    stage.querySelector('#render-refresh').addEventListener('click', refresh);
    stage.querySelector('#render-fit').addEventListener('click', fitView);
    stage.querySelector('#render-sketchup').addEventListener('click', () => { if (sketchupCamera) applySketchupCamera(); });
    el['render-live'].addEventListener('click', () => { if (hooks.setLive) hooks.setLive(!sync.live); });
    el['render-viewsync'].addEventListener('click', () => { if (hooks.setViewSync) hooks.setViewSync(!sync.view); });
    el['render-live'].setAttribute('aria-pressed', sync.live ? 'true' : 'false');
    el['render-viewsync'].setAttribute('aria-pressed', sync.view ? 'true' : 'false');
    el['rd-nav-free'].addEventListener('click', () => nav.setMode('free'));
    el['rd-nav-walk'].addEventListener('click', () => nav.setMode('walk'));
    el['rd-persp'].addEventListener('click', () => nav.setTwoPoint(false));
    el['rd-twopoint'].addEventListener('click', () => nav.setTwoPoint(true));
    el['rd-stats-btn'].addEventListener('click', () => setPanel('stats', el['rd-stats-btn'].getAttribute('aria-pressed') !== 'true'));
    el['rd-side-btn'].addEventListener('click', () => setPanel('side', el['rd-side-btn'].getAttribute('aria-pressed') !== 'true'));
    stage.querySelectorAll('#rd-quality button').forEach((btn) => btn.addEventListener('click', () => applyQuality(btn.dataset.quality)));
    el['rd-tab-camera'].addEventListener('click', () => setTab('camera'));
    el['rd-tab-views'].addEventListener('click', () => setTab('views'));
    el['rd-view-add'].addEventListener('click', addView);
    stage.querySelector('#rd-reset').addEventListener('click', () => {
      const d = VGDRenderCamera.DEFAULTS;
      ['exposure', 'clip', 'speed', 'eye', 'mouse'].forEach((key) => nav.set(key, d[key]));
    });
    stage.querySelectorAll('.rd-slider input[type="range"]').forEach((input) => {
      input.addEventListener('input', () => nav.set(input.dataset.key, input.value));
    });
    stage.querySelectorAll('.rd-value input').forEach((input) => {
      const commit = () => { if (!nav.set(input.dataset.key, input.value.replace(',', '.'))) syncPanel(); };
      input.addEventListener('change', commit);
      input.addEventListener('keydown', (event) => { if (event.key === 'Enter') input.blur(); });
    });
    const panels = readJson(PANEL_KEY) || {};
    setPanel('stats', panels.stats !== false);
    setPanel('side', panels.side !== false);
    setTab(panels.tab === 'views' ? 'views' : 'camera');
    syncPanel();
    renderViews();
    new ResizeObserver(resize).observe(el['rd-view']);
    requestAnimationFrame(loop);
  }

  function readJson(key) {
    try {
      return JSON.parse(window.localStorage.getItem(key) || 'null');
    } catch (e) {
      return null;
    }
  }

  function writeJson(key, value) {
    try { window.localStorage.setItem(key, JSON.stringify(value)); } catch (e) { /* trang không cho lưu: bỏ qua */ }
  }

  function readNavSettings() {
    const saved = readJson(NAV_KEY);
    return saved && typeof saved === 'object' ? saved : {};
  }

  // Bảng thông số và bảng bên phải: bật / tắt, nhớ cho lần mở sau.
  function setPanel(name, on) {
    const btn = el[name === 'stats' ? 'rd-stats-btn' : 'rd-side-btn'];
    btn.setAttribute('aria-pressed', on ? 'true' : 'false');
    if (name === 'stats') el['render-stats'].classList.toggle('off', !on);
    else el['rd-side'].hidden = !on;
    const panels = readJson(PANEL_KEY) || {};
    panels[name] = on;
    writeJson(PANEL_KEY, panels);
  }

  function setTab(name) {
    const isViews = name === 'views';
    el['rd-tab-camera'].setAttribute('aria-selected', isViews ? 'false' : 'true');
    el['rd-tab-views'].setAttribute('aria-selected', isViews ? 'true' : 'false');
    el['rd-pane-camera'].hidden = isViews;
    el['rd-pane-views'].hidden = !isViews;
    const panels = readJson(PANEL_KEY) || {};
    panels.tab = isViews ? 'views' : 'camera';
    writeJson(PANEL_KEY, panels);
    if (isViews && !views.loaded && hooks.requestViews) hooks.requestViews();
  }

  // ---- Mức chất lượng (render_quality.js): độ phân giải vẽ, bóng đổ, độ nét vân vật liệu nhìn nghiêng.
  function readQuality() {
    try {
      return VGDRenderQuality.normalize(window.localStorage.getItem(QUALITY_KEY));
    } catch (e) {
      return VGDRenderQuality.DEFAULT;
    }
  }

  function applyQuality(level) {
    const next = VGDRenderQuality.settings(level, window.devicePixelRatio || 1, renderer.capabilities.getMaxAnisotropy());
    const old = quality;
    quality = next;
    renderer.setPixelRatio(next.pixelRatio); // three.js tự đặt lại cỡ khung vẽ
    if (!old || old.shadows !== next.shadows) {
      renderer.shadowMap.enabled = next.shadows;
      sun.castShadow = next.shadows;
      eachMaterial((mat) => { mat.needsUpdate = true; }); // bật / tắt bóng phải dựng lại shader
    }
    if (!old || old.shadowMapSize !== next.shadowMapSize) {
      sun.shadow.mapSize.set(next.shadowMapSize, next.shadowMapSize);
      if (sun.shadow.map) {
        sun.shadow.map.dispose(); // three.js tạo lại bản đồ bóng theo cỡ mới ở lần vẽ sau
        sun.shadow.map = null;
      }
    }
    if (!old || old.anisotropy !== next.anisotropy) setAnisotropy(next.anisotropy);
    stage.querySelectorAll('#rd-quality button').forEach((btn) => {
      btn.setAttribute('aria-pressed', btn.dataset.quality === next.level ? 'true' : 'false');
    });
    try { window.localStorage.setItem(QUALITY_KEY, next.level); } catch (e) { /* trang không cho lưu: bỏ qua */ }
    renderStats();
    dirty = true;
  }

  function eachMaterial(fn) {
    if (!modelRoot) return;
    const seen = new Set();
    modelRoot.traverse((obj) => {
      if (!obj.isMesh) return;
      [].concat(obj.material).forEach((mat) => {
        if (seen.has(mat)) return;
        seen.add(mat);
        fn(mat);
      });
    });
  }

  function setAnisotropy(value) {
    eachMaterial((mat) => {
      if (mat.map && mat.map.anisotropy !== value) {
        mat.map.anisotropy = value;
        mat.map.needsUpdate = true;
      }
    });
  }

  // ---- Góc nhìn: Scene SketchUp và góc nhìn đã lưu (render_views.js).
  function currentView() {
    return { eye: camera.position.toArray(), target: nav.target().toArray(), fov: camera.fov, two_point: nav.state.twoPoint };
  }

  function saveViews(list, message) {
    if (!hooks.saveViews) return;
    views.pending = true;
    views.editing = null;
    renderViews();
    setMsg(message || '');
    hooks.saveViews(list);
  }

  function addView() {
    const r = VGDRenderViews.add(views.saved, currentView());
    if (!r.ok) {
      setMsg(r.reason, true);
      return;
    }
    saveViews(r.views, 'Đang lưu góc nhìn...');
  }

  function renameView(id, name) {
    const r = VGDRenderViews.rename(views.saved, id, name);
    if (!r.ok) {
      setMsg(r.reason, true);
      views.editing = null;
      renderViews();
      return;
    }
    const old = VGDRenderViews.find(views.saved, id);
    if (old && old.name === VGDRenderViews.find(r.views, id).name) {
      views.editing = null;
      renderViews();
      return;
    }
    saveViews(r.views, 'Đang đổi tên...');
  }

  function updateView(id) {
    const r = VGDRenderViews.update(views.saved, id, currentView());
    if (!r.ok) setMsg(r.reason, true);
    else saveViews(r.views, 'Đang cập nhật góc nhìn...');
  }

  function removeView(id) {
    const r = VGDRenderViews.remove(views.saved, id);
    if (!r.ok) setMsg(r.reason, true);
    else saveViews(r.views, 'Đang xóa góc nhìn...');
  }

  function goToView(view) {
    applyCamera(view.eye, view.target, view.fov, view.two_point);
  }

  // Scene SketchUp: góc theo SketchUp (đổi góc mở về chiều dọc), giữ kiểu phép chiếu đang chọn.
  function goToPage(page) {
    if (!page.camera) return;
    applyCamera(page.camera.eye, page.camera.target, verticalFov(page.camera, camera.aspect), null);
  }

  function button(text, title, onClick, cls) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.textContent = text;
    btn.title = title;
    if (cls) btn.className = cls;
    btn.disabled = views.pending;
    btn.addEventListener('click', onClick);
    return btn;
  }

  function savedItem(view) {
    const li = document.createElement('li');
    li.className = 'rd-item';
    li.dataset.id = view.id;
    if (views.editing === view.id) {
      const input = document.createElement('input');
      input.type = 'text';
      input.className = 'rd-item-input';
      input.maxLength = VGDRenderViews.NAME_LIMIT;
      input.value = view.name;
      input.setAttribute('aria-label', 'Tên góc nhìn');
      let done = false;
      const finish = (commit) => {
        if (done) return;
        done = true;
        if (commit) renameView(view.id, input.value);
        else {
          views.editing = null;
          renderViews();
        }
      };
      input.addEventListener('keydown', (event) => {
        event.stopPropagation(); // phím W A S D trong ô tên không được điều khiển camera
        if (event.key === 'Enter') finish(true);
        else if (event.key === 'Escape') finish(false);
      });
      input.addEventListener('blur', () => finish(true));
      li.appendChild(input);
      setTimeout(() => { input.focus(); input.select(); }, 0);
      return li;
    }
    li.appendChild(button(view.name, 'Nhảy tới góc nhìn này' + (view.two_point ? ' (2 điểm tụ)' : ''), () => goToView(view), 'rd-item-name'));
    const tools = document.createElement('span');
    tools.className = 'rd-item-tools';
    tools.appendChild(button('Cập nhật', 'Thay góc này bằng góc đang xem, giữ tên', () => updateView(view.id)));
    tools.appendChild(button('Đổi tên', 'Đổi tên góc nhìn', () => { views.editing = view.id; renderViews(); }));
    tools.appendChild(button('Xóa', 'Xóa góc nhìn này khỏi model (Ctrl+Z trong SketchUp để lấy lại)', () => removeView(view.id), 'rd-item-del'));
    li.appendChild(tools);
    return li;
  }

  function pageItem(page) {
    const li = document.createElement('li');
    li.className = 'rd-item';
    li.dataset.id = page.id;
    const btn = button(page.name, page.camera ? 'Nhảy tới góc nhìn của Scene này' : 'Scene này không lưu vị trí camera', () => goToPage(page), 'rd-item-name');
    btn.disabled = !page.camera;
    li.appendChild(btn);
    return li;
  }

  function renderViews() {
    if (!stage) return;
    el['rd-saved'].replaceChildren(...views.saved.map(savedItem));
    el['rd-pages'].replaceChildren(...views.pages.map(pageItem));
    el['rd-saved-empty'].hidden = views.saved.length > 0;
    el['rd-pages-empty'].hidden = views.pages.length > 0;
    el['rd-pages-empty'].textContent = views.loaded ? 'Model chưa có Scene. Scene tạo trong SketchUp sẽ hiện ở đây.' : 'Đang đọc danh sách...';
    el['rd-view-add'].disabled = views.pending || !hooks.saveViews;
  }

  function navSettingsChanged() {
    writeJson(NAV_KEY, nav.settings());
    renderer.toneMappingExposure = Math.pow(2, nav.state.exposure);
    updateClipping();
    syncPanel();
    showSpeed();
    dirty = true;
  }

  // Tốc độ vừa đổi (chuột phải + cuộn): hiện số giữa khung một lúc như D5.
  function showSpeed() {
    el['rd-speed-badge'].textContent = 'Tốc độ ' + nav.state.speed;
    el['rd-speed-badge'].hidden = false;
    clearTimeout(speedTimer);
    speedTimer = setTimeout(() => { el['rd-speed-badge'].hidden = true; }, 900);
  }

  function formatValue(key, value) {
    if (key === 'fov' || key === 'speed') return String(Math.round(value));
    if (key === 'eye') return value.toFixed(2).replace('.', ',');
    return value.toFixed(1).replace('.', ',');
  }

  function syncPanel() {
    const values = { fov: camera.fov, exposure: nav.state.exposure, clip: nav.state.clip, speed: nav.state.speed, eye: nav.state.eye, mouse: nav.state.mouse };
    Object.keys(values).forEach((key) => {
      const range = stage.querySelector('#rd-' + key);
      const num = stage.querySelector('#rd-' + key + '-num');
      if (document.activeElement !== range) range.value = values[key];
      if (document.activeElement !== num) num.value = formatValue(key, values[key]);
    });
    const walk = nav.state.mode === 'walk';
    el['rd-nav-free'].setAttribute('aria-pressed', walk ? 'false' : 'true');
    el['rd-nav-walk'].setAttribute('aria-pressed', walk ? 'true' : 'false');
    el['rd-persp'].setAttribute('aria-pressed', nav.state.twoPoint ? 'false' : 'true');
    el['rd-twopoint'].setAttribute('aria-pressed', nav.state.twoPoint ? 'true' : 'false');
  }

  // ---- Dò điểm trên model cho điều hướng (xoay quanh điểm, tiến về con trỏ, Đi bộ bám sàn và tường chặn).
  function hitFirst(origin, dir, far) {
    if (!modelRoot) return null;
    raycaster.set(origin, dir);
    raycaster.near = 0;
    raycaster.far = far;
    const hits = raycaster.intersectObject(modelRoot, true);
    return hits.length ? hits[0] : null;
  }

  function pick(ndcX, ndcY) {
    if (!modelRoot) return null;
    raycaster.setFromCamera(new THREE.Vector2(ndcX, ndcY), camera);
    raycaster.far = Infinity;
    const hits = raycaster.intersectObject(modelRoot, true);
    return hits.length ? hits[0].point : null;
  }

  // Sàn dưới chân: dò từ ngang đầu gối (bậc thấp hơn step thì bước lên) xuống tối đa 100 m.
  function groundAt(feet, step) {
    const origin = feet.clone();
    origin.y += step;
    const hit = hitFirst(origin, DOWN, step + 100);
    return hit ? hit.point.y : null;
  }

  function blocked(from, dir, dist) {
    return !!hitFirst(from, dir, dist);
  }

  function setMsg(text, error) {
    el['render-msg'].textContent = text || '';
    el['render-msg'].classList.toggle('error', !!error);
  }

  function setLoading(text) {
    el['render-loading'].hidden = !text;
    el['render-loading-text'].textContent = text || '';
  }

  function resize() {
    if (!active) return;
    const w = Math.max(1, el['rd-view'].clientWidth);
    const h = Math.max(1, el['rd-view'].clientHeight);
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    nav.setSize(w, h);
    dirty = true;
  }

  function refresh() {
    setLoading('Đang đọc model...');
    setMsg('');
    if (hooks.request) hooks.request(true);
  }

  // ---- Nhận model: mỗi đoạn base64 dài bội số của 4 nên giải mã riêng từng đoạn (không ghép chuỗi khổng lồ).
  function decodeBase64(text) {
    const raw = atob(text);
    const bytes = new Uint8Array(raw.length);
    for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
    return bytes;
  }

  function joinParts(parts) {
    const out = new Uint8Array(parts.reduce((sum, part) => sum + part.length, 0));
    let offset = 0;
    parts.forEach((part) => { out.set(part, offset); offset += part.length; });
    return out.buffer;
  }

  // Trả bộ nhớ card đồ họa của model cũ, trừ hình, vật liệu, ảnh còn dùng (keep: Set, LiveSync dùng lại).
  function disposeModel(keep) {
    if (!modelRoot) return;
    const textures = new Set();
    const kept = keep || new Set();
    modelRoot.traverse((obj) => {
      if (!obj.isMesh) return;
      if (obj.isInstancedMesh) obj.dispose(); // chỉ trả bảng vị trí các bản, không đụng hình dùng chung
      if (!kept.has(obj.geometry)) obj.geometry.dispose();
      [].concat(obj.material).forEach((mat) => {
        if (kept.has(mat)) return;
        Object.keys(mat).forEach((key) => { if (mat[key] && mat[key].isTexture && !kept.has(mat[key])) textures.add(mat[key]); });
        mat.dispose();
      });
    });
    textures.forEach((tex) => tex.dispose());
    scene.remove(modelRoot);
    modelRoot = null;
  }

  // Node hình (extras.meshKey): mesh mới thì ghi vào bộ nhớ, node chỉ có khóa thì dựng lại từ hình đã có. Trả về bộ
  // nhớ mới (chỉ các khóa model đang dùng) và số khóa không tìm thấy (giao diện mất hình: phải xin gửi đủ).
  function resolveMeshes(root) {
    const used = new Map();
    const holders = [];
    let missing = 0;
    root.traverse((obj) => { if (obj.userData && obj.userData.meshKey) holders.push(obj); });
    holders.forEach((holder) => {
      const key = holder.userData.meshKey;
      const own = holder.isMesh ? [holder] : holder.children.filter((child) => child.isMesh);
      if (own.length) {
        used.set(key, own.map((mesh) => ({ geometry: mesh.geometry, material: mesh.material, name: mesh.name })));
        return;
      }
      const prims = used.get(key) || meshCache.get(key);
      if (!prims) {
        missing++;
        return;
      }
      used.set(key, prims);
      prims.forEach((prim) => {
        const mesh = new THREE.Mesh(prim.geometry, prim.material);
        mesh.name = prim.name;
        holder.add(mesh);
      });
    });
    return { cache: used, missing: missing };
  }

  function cacheResources(cache) {
    const keep = new Set();
    cache.forEach((prims) => prims.forEach((prim) => {
      keep.add(prim.geometry);
      [].concat(prim.material).forEach((mat) => {
        keep.add(mat);
        Object.keys(mat).forEach((key) => { if (mat[key] && mat[key].isTexture) keep.add(mat[key]); });
      });
    }));
    return keep;
  }

  // Mesh cùng hình học và cùng vật liệu xuất hiện nhiều lần (component lặp lại) gom thành MỘT InstancedMesh: card đồ
  // họa vẽ một lần cho mọi bản. Bản lật gương (định thức âm) giữ riêng, vì một InstancedMesh chỉ có một chiều mặt trước.
  function buildInstances(root) {
    root.updateMatrixWorld(true);
    const groups = new Map();
    root.traverse((obj) => {
      if (!obj.isMesh || obj.matrixWorld.determinant() < 0) return;
      const key = obj.geometry.uuid + '|' + obj.material.uuid;
      if (!groups.has(key)) groups.set(key, []);
      groups.get(key).push(obj);
    });
    const container = new THREE.Group();
    container.name = 'instanced';
    let instancedMeshes = 0;
    let instancedCount = 0;
    groups.forEach((meshes) => {
      if (meshes.length < 2) return;
      const first = meshes[0];
      const inst = new THREE.InstancedMesh(first.geometry, first.material, meshes.length);
      meshes.forEach((mesh, i) => {
        inst.setMatrixAt(i, mesh.matrixWorld);
        mesh.parent.remove(mesh);
      });
      inst.instanceMatrix.needsUpdate = true;
      inst.computeBoundingSphere();
      inst.name = first.name;
      container.add(inst);
      instancedMeshes++;
      instancedCount += meshes.length;
    });
    // matrixWorld của từng bản đã gồm ma trận đổi đơn vị của node gốc: đặt container về hệ thế giới.
    container.matrixAutoUpdate = false;
    container.matrix.copy(root.matrixWorld).invert();
    root.add(container);
    container.updateMatrixWorld(true);
    return { instancedMeshes: instancedMeshes, instancedCount: instancedCount };
  }

  function prepareMaterials(root) {
    const anisotropy = quality.anisotropy;
    root.traverse((obj) => {
      if (!obj.isMesh) return;
      obj.castShadow = true;
      obj.receiveShadow = true;
      if (obj.material.map) obj.material.map.anisotropy = anisotropy;
      if (!quality.shadows) obj.material.needsUpdate = true; // vật liệu mới dựng đúng theo bóng đổ đang tắt
      if (obj.material.transparent) obj.material.depthWrite = false; // vật trong suốt không che vật phía sau
    });
  }

  // update (LiveSync): giữ góc nhìn đang xem, chỉ thay model.
  function setModel(root, update) {
    const resolved = resolveMeshes(root);
    missingMeshes = resolved.missing;
    disposeModel(cacheResources(resolved.cache));
    meshCache = resolved.cache;
    modelRoot = root;
    prepareMaterials(modelRoot);
    const inst = buildInstances(modelRoot);
    scene.add(modelRoot);
    modelRoot.updateMatrixWorld(true);
    bounds = new THREE.Box3().setFromObject(modelRoot);
    fitShadow();
    stats = Object.assign({}, stats, inst);
    if (update) updateClipping();
    else if (sketchupCamera) applySketchupCamera();
    else fitView();
    dirty = true;
  }

  // Mặt trời tạm (giai đoạn 3 sẽ theo giờ và vị trí): chiếu xiên từ trên cao, hộp bóng ôm vừa model.
  function fitShadow() {
    if (!bounds || bounds.isEmpty()) return;
    const center = bounds.getCenter(new THREE.Vector3());
    const radius = Math.max(bounds.getSize(new THREE.Vector3()).length() / 2, 0.5);
    sun.target.position.copy(center);
    sun.position.copy(center).add(new THREE.Vector3(0.55, 1, 0.75).normalize().multiplyScalar(radius * 2));
    const cam = sun.shadow.camera;
    cam.left = cam.bottom = -radius;
    cam.right = cam.top = radius;
    cam.near = radius * 0.1;
    cam.far = radius * 4;
    cam.updateProjectionMatrix();
    sun.target.updateMatrixWorld();
  }

  function fitView() {
    if (!bounds || bounds.isEmpty()) return;
    const center = bounds.getCenter(new THREE.Vector3());
    const radius = Math.max(bounds.getSize(new THREE.Vector3()).length() / 2, 0.1);
    const dir = camera.position.clone().sub(nav.target());
    if (dir.lengthSq() < 1e-9) dir.set(1, 0.7, 1);
    const eye = center.clone().add(dir.normalize().multiplyScalar(radius / Math.sin(THREE.MathUtils.degToRad(camera.fov) / 2)));
    updateClipping();
    nav.lookAt(eye, center);
    dirty = true;
  }

  // SketchUp đo góc nhìn theo chiều cao (mặc định) hoặc chiều ngang; three.js cần góc theo chiều cao.
  function verticalFov(cam, aspect) {
    if (cam.fov_is_height !== false) return cam.fov;
    return THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(cam.fov) / 2) / aspect));
  }

  function applySketchupCamera() {
    const cam = sketchupCamera; // bỏ qua cam.up: điều hướng luôn giữ trục đứng như D5
    applyCamera(cam.eye, cam.target, verticalFov(cam, camera.aspect), null);
  }

  // Đặt camera (tọa độ khung render). fov: góc theo chiều dọc. twoPoint: true / false đổi phép chiếu, null giữ nguyên.
  function applyCamera(eye, target, fov, twoPoint) {
    camera.fov = THREE.MathUtils.clamp(fov, VGDRenderCamera.LIMITS.fov[0], VGDRenderCamera.LIMITS.fov[1]);
    if (twoPoint !== null && twoPoint !== undefined && !!twoPoint !== nav.state.twoPoint) nav.setTwoPoint(!!twoPoint);
    updateClipping();
    nav.lookAt(new THREE.Vector3().fromArray(eye), new THREE.Vector3().fromArray(target));
    syncPanel();
    dirty = true;
  }

  function updateClipping() {
    if (!bounds || bounds.isEmpty()) return;
    const size = bounds.getSize(new THREE.Vector3()).length();
    // Mặt cắt gần (bảng Camera) đặt khoảng cắt; 0 thì tự chọn theo cỡ model.
    camera.near = nav && nav.state.clip > 0 ? nav.state.clip : Math.max(size / 20000, 0.01);
    camera.far = Math.max(size * 20, 100, camera.near * 10);
    camera.updateProjectionMatrix();
  }

  function finishLoad(buffer, receiveMs, update) {
    const started = performance.now();
    const fail = (error) => {
      setLoading('');
      el['render-sync'].hidden = true;
      setMsg('Không đọc được model: ' + (error && error.message ? error.message : error), true);
    };
    try {
      new THREE.GLTFLoader().parse(buffer, '', (gltf) => {
        setModel(gltf.scene, update);
        stats.load_ms = Math.round(performance.now() - started + receiveMs);
        setLoading('');
        el['render-sync'].hidden = true;
        setMsg('');
        if (update) updates++;
        // Khung render thiếu hình mà Ruby tưởng đã có (ví dụ trang vừa nạp lại): xin gửi đủ.
        if (missingMeshes && hooks.request) hooks.request(true);
        renderStats();
        statsStale = true; // số tam giác / lần vẽ chỉ có sau lần vẽ đầu
      }, fail);
    } catch (error) {
      fail(error); // GLTFLoader ném lỗi ngay (không qua onError) khi dữ liệu không phải glTF
    }
  }

  function renderStats() {
    if (!stats) return;
    const rows = [
      ['Tam giác (hình riêng)', (stats.triangles || 0).toLocaleString('vi-VN')],
      ['Tam giác đang vẽ', renderer.info.render.triangles.toLocaleString('vi-VN')],
      ['Mesh riêng', stats.meshes],
      ['Bản đặt (instance)', stats.instances],
      ['Nhóm vẽ chung', stats.instancedMeshes + ' (' + stats.instancedCount + ' bản)'],
      ['Lần vẽ / khung', renderer.info.render.calls],
      ['Khung hình / giây', fps.value || '–'],
      ['Đọc model (Ruby)', stats.export_ms + ' ms'],
      ['Nạp khung render', stats.load_ms + ' ms'],
      ['Dung lượng GLB', (stats.bytes / 1048576).toFixed(1) + ' MB'],
      ['Chất lượng', quality ? VGDRenderQuality.LABELS[quality.level] : '–']
    ];
    el['render-stats'].innerHTML = rows.map((row) => '<dt>' + row[0] + '</dt><dd>' + row[1] + '</dd>').join('');
  }

  // Chỉ vẽ khi có thay đổi và khi đang ở chế độ Render (đỡ nóng máy); đếm khung hình / giây trong lúc vẽ liên tục.
  function loop(now) {
    requestAnimationFrame(loop);
    const dt = lastFrame ? Math.min((now - lastFrame) / 1000, 0.1) : 0;
    lastFrame = now;
    if (active && dt) nav.update(dt);
    if (!active || !dirty) return;
    dirty = false;
    renderer.render(scene, camera);
    fps.frames++;
    if (statsStale) {
      statsStale = false;
      renderStats();
    }
    if (now - fps.since >= 1000) {
      fps.value = fps.since ? Math.round(fps.frames * 1000 / (now - fps.since)) : 0;
      fps.frames = 0;
      fps.since = now;
      renderStats();
    }
  }

  window.VGDRender = {
    // Dựng khung render trong container (lần đầu bật Render). onRefresh: hàm gọi Ruby đọc model.
    mount: build,
    mounted: () => !!stage,
    hasModel: () => !!modelRoot,
    show: function () {
      active = true;
      stage.hidden = false;
      resize();
      if (!modelRoot && !incoming) refresh();
    },
    hide: function () {
      active = false;
      stage.hidden = true;
    },
    onBegin: function (data) {
      const update = !!data.update && !!modelRoot;
      incoming = { parts: [], started: performance.now(), update: update };
      stats = Object.assign({}, data.stats);
      if (data.camera) sketchupCamera = data.camera;
      if (update) el['render-sync'].hidden = false; // cập nhật nhỏ: không che khung, chỉ hiện chữ ở thanh công cụ
      else setLoading('Đang nhận model (' + (data.stats.bytes / 1048576).toFixed(1) + ' MB)...');
    },
    onChunk: function (text) {
      if (incoming) incoming.parts.push(decodeBase64(text));
    },
    onEnd: function () {
      if (!incoming) return;
      const receiveMs = performance.now() - incoming.started;
      const buffer = joinParts(incoming.parts);
      const update = incoming.update;
      incoming = null;
      if (update) {
        finishLoad(buffer, receiveMs, true);
        return;
      }
      setLoading('Đang dựng khung render...');
      setTimeout(() => finishLoad(buffer, receiveMs, false), 30); // nhường một khung để chữ "Đang dựng" kịp hiện
    },
    // Trạng thái LiveSync / đồng bộ góc nhìn (Ruby giữ, nút toolbar SketchUp và nút ở đây cùng đổi).
    onLive: function (state) {
      sync.live = !!state.live;
      sync.view = !!state.view;
      if (!stage) return;
      el['render-live'].setAttribute('aria-pressed', sync.live ? 'true' : 'false');
      el['render-viewsync'].setAttribute('aria-pressed', sync.view ? 'true' : 'false');
    },
    // Đồng bộ góc nhìn: đặt camera theo SketchUp.
    onCamera: function (cam) {
      sketchupCamera = cam;
      if (stage) applySketchupCamera();
    },
    // Danh sách góc nhìn từ Ruby: {pages, saved, message?, error?}. Gửi sau mỗi lần nạp đủ model, lưu, Scene đổi.
    onViews: function (data) {
      const d = data || {};
      views.pages = VGDRenderViews.pages(d.pages);
      views.saved = VGDRenderViews.normalize(d.saved);
      views.loaded = true;
      views.pending = false;
      if (views.editing && !VGDRenderViews.find(views.saved, views.editing)) views.editing = null;
      if (!stage) return;
      // Đang gõ tên mà Scene SketchUp đổi: giữ ô đang gõ, chỉ vẽ lại Scene.
      if (views.editing && !d.message && !d.error) {
        el['rd-pages'].replaceChildren(...views.pages.map(pageItem));
        el['rd-pages-empty'].hidden = views.pages.length > 0;
        el['rd-pages-empty'].textContent = 'Model chưa có Scene. Scene tạo trong SketchUp sẽ hiện ở đây.';
      } else {
        renderViews();
      }
      if (d.error) setMsg(d.error, true);
      else if (d.message) setMsg(d.message);
    },
    onError: function (message) {
      incoming = null;
      setLoading('');
      el['render-sync'].hidden = true;
      setMsg(message, true);
    },
    // Hook kiểm thử: quên hình đã nhận (giả lập trang nạp lại trong khi Ruby tưởng giao diện còn giữ hình).
    forgetMeshes: function () { meshCache = new Map(); },
    // Hook kiểm thử (dev/test_render_ui.cjs).
    debug: function () {
      const meshes = [];
      if (modelRoot) modelRoot.traverse((obj) => { if (obj.isMesh) meshes.push(obj); });
      return {
        revision: THREE.REVISION,
        active: active,
        toneMapping: renderer.toneMapping === THREE.ACESFilmicToneMapping ? 'aces' : renderer.toneMapping,
        outputColorSpace: renderer.outputColorSpace,
        loaded: !!modelRoot,
        loading: !el['render-loading'].hidden,
        stats: stats,
        meshes: meshes.length,
        instanced: meshes.filter((m) => m.isInstancedMesh).map((m) => m.count),
        calls: renderer.info.render.calls,
        hasUv: meshes.every((m) => !!m.geometry.attributes.uv),
        cache: meshCache.size,
        bounds: bounds ? [bounds.min.toArray(), bounds.max.toArray()] : null,
        updates: updates,
        missing: missingMeshes,
        sync: { live: sync.live, view: sync.view },
        camera: { position: camera.position.toArray(), target: nav.target().toArray(), fov: camera.fov, near: camera.near,
          lookY: camera.getWorldDirection(new THREE.Vector3()).y, offset: !!(camera.view && camera.view.enabled) },
        nav: Object.assign({ twoPoint: nav.state.twoPoint, yaw: nav.state.yaw, pitch: nav.state.pitch }, nav.settings()),
        exposure: renderer.toneMappingExposure,
        panels: { stats: !el['render-stats'].classList.contains('off'), side: !el['rd-side'].hidden,
          tab: el['rd-pane-views'].hidden ? 'camera' : 'views' },
        quality: { level: quality.level, pixelRatio: renderer.getPixelRatio(), shadows: renderer.shadowMap.enabled,
          shadowMapSize: sun.shadow.mapSize.x, anisotropy: quality.anisotropy },
        views: { pages: views.pages.length, saved: views.saved.map((v) => ({ id: v.id, name: v.name, two_point: v.two_point })),
          pending: views.pending, editing: views.editing }
      };
    },
    // Vẽ rồi đọc ngay một lưới điểm ảnh (cùng lượt chạy, không cần preserveDrawingBuffer): số màu khác nhau.
    colors: function () {
      renderer.render(scene, camera);
      const gl = renderer.getContext();
      const w = gl.drawingBufferWidth;
      const h = gl.drawingBufferHeight;
      const px = new Uint8Array(w * h * 4);
      gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, px);
      const set = new Set();
      for (let y = 0; y < h; y += 8) {
        for (let x = 0; x < w; x += 8) {
          const i = (y * w + x) * 4;
          set.add((px[i] >> 3) << 10 | (px[i + 1] >> 3) << 5 | (px[i + 2] >> 3));
        }
      }
      return set.size;
    }
  };
})();
