// Chế độ Render của VGD Render (giai đoạn 0 kế hoạch render kiểu D5). File này chỉ được nạp khi người dùng bật
// Render lần đầu (dialog.js chèn thẻ <script>), nên ai chỉ dùng sơ đồ lắp ráp không tải phần này.
// Khung render có bộ vẽ riêng (màu sRGB, tone mapping ACES, ánh sáng vật lý), nằm phủ lên khung sơ đồ trong cùng cửa sổ.
// Ruby gửi model dạng GLB (core/model_export.rb, core/glb_writer.rb) từng đoạn base64 qua VGD.onRenderBegin / Chunk / End.
// Viết cho Chromium 88 (SketchUp 2022/2023): không dùng cú pháp mới hơn (dev/test_compat.cjs).
(function () {
  'use strict';

  const BACKGROUND = 0xc9d3de; // nền tạm (sRGB) cho tới khi có bầu trời ở giai đoạn 3

  let stage = null;
  let renderer = null;
  let scene = null;
  let camera = null;
  let controls = null;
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
  const fps = { frames: 0, since: 0, value: 0 };
  let statsStale = false;
  const el = {};

  function build(container, dialogHooks) {
    hooks = dialogHooks || {};
    stage = document.createElement('div');
    stage.id = 'render-stage';
    stage.className = 'render-stage';
    stage.hidden = true;
    stage.innerHTML =
      '<canvas id="render-canvas" aria-label="Khung render"></canvas>' +
      '<div class="render-tools">' +
      '<button type="button" id="render-refresh" title="Đọc lại model đang mở trong SketchUp">Làm mới</button>' +
      '<button type="button" id="render-fit" title="Đưa cả model vào khung nhìn">Vừa khung</button>' +
      '<button type="button" id="render-sketchup" title="Về góc nhìn đang xem trong SketchUp lúc làm mới">Góc SketchUp</button>' +
      '<button type="button" id="render-live" class="render-toggle" aria-pressed="true" title="LiveSync: tự cập nhật khi sửa model trong SketchUp">LiveSync</button>' +
      '<button type="button" id="render-viewsync" class="render-toggle" aria-pressed="false" title="Khung render đi theo góc nhìn của SketchUp">Theo góc SketchUp</button>' +
      '<span id="render-sync" class="render-sync" hidden>Đang cập nhật...</span>' +
      '</div>' +
      '<div id="render-loading" class="render-loading" hidden><span id="render-loading-text"></span></div>' +
      '<dl id="render-stats" class="render-stats vgd-selectable" aria-label="Thông số khung render"></dl>' +
      '<p id="render-msg" class="render-msg vgd-selectable" role="status"></p>';
    container.appendChild(stage);
    ['render-canvas', 'render-loading', 'render-loading-text', 'render-stats', 'render-msg', 'render-live', 'render-viewsync', 'render-sync'].forEach((id) => { el[id] = stage.querySelector('#' + id); });

    renderer = new THREE.WebGLRenderer({ canvas: el['render-canvas'], antialias: true });
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.0;
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFShadowMap;
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));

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

    camera = new THREE.PerspectiveCamera(35, 1, 0.05, 5000);
    camera.position.set(8, 6, 8);
    controls = new THREE.OrbitControls(camera, el['render-canvas']);
    // Như khung sơ đồ / SketchUp: chuột giữa hoặc phải xoay, Shift + kéo dời. Điều hướng Orbit / Fly / Walk ở giai đoạn 1.
    controls.mouseButtons = { LEFT: THREE.MOUSE.ROTATE, MIDDLE: THREE.MOUSE.ROTATE, RIGHT: THREE.MOUSE.ROTATE };
    controls.zoomToCursor = true;
    controls.screenSpacePanning = true;
    controls.addEventListener('change', () => { dirty = true; });

    stage.querySelector('#render-refresh').addEventListener('click', refresh);
    stage.querySelector('#render-fit').addEventListener('click', fitView);
    stage.querySelector('#render-sketchup').addEventListener('click', () => { if (sketchupCamera) applySketchupCamera(); });
    el['render-live'].addEventListener('click', () => { if (hooks.setLive) hooks.setLive(!sync.live); });
    el['render-viewsync'].addEventListener('click', () => { if (hooks.setViewSync) hooks.setViewSync(!sync.view); });
    el['render-live'].setAttribute('aria-pressed', sync.live ? 'true' : 'false');
    el['render-viewsync'].setAttribute('aria-pressed', sync.view ? 'true' : 'false');
    new ResizeObserver(resize).observe(stage);
    requestAnimationFrame(loop);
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
    const w = Math.max(1, stage.clientWidth);
    const h = Math.max(1, stage.clientHeight);
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    if (sketchupCamera) camera.fov = verticalFov(sketchupCamera, camera.aspect);
    camera.updateProjectionMatrix();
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
    const anisotropy = renderer.capabilities.getMaxAnisotropy();
    root.traverse((obj) => {
      if (!obj.isMesh) return;
      obj.castShadow = true;
      obj.receiveShadow = true;
      if (obj.material.map) obj.material.map.anisotropy = anisotropy;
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
    const dir = camera.position.clone().sub(controls.target);
    if (dir.lengthSq() < 1e-9) dir.set(1, 0.7, 1);
    camera.position.copy(center).add(dir.normalize().multiplyScalar(radius / Math.sin(THREE.MathUtils.degToRad(camera.fov) / 2)));
    controls.target.copy(center);
    updateClipping();
    controls.update();
    dirty = true;
  }

  // SketchUp đo góc nhìn theo chiều cao (mặc định) hoặc chiều ngang; three.js cần góc theo chiều cao.
  function verticalFov(cam, aspect) {
    if (cam.fov_is_height !== false) return cam.fov;
    return THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(cam.fov) / 2) / aspect));
  }

  function applySketchupCamera() {
    const cam = sketchupCamera; // bỏ qua cam.up: điều hướng luôn giữ trục đứng như D5
    camera.position.fromArray(cam.eye);
    controls.target.fromArray(cam.target);
    camera.fov = verticalFov(cam, camera.aspect);
    camera.updateProjectionMatrix();
    updateClipping();
    controls.update();
    dirty = true;
  }

  function updateClipping() {
    if (!bounds || bounds.isEmpty()) return;
    const size = bounds.getSize(new THREE.Vector3()).length();
    camera.near = Math.max(size / 20000, 0.01);
    camera.far = Math.max(size * 20, 100);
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
      ['Dung lượng GLB', (stats.bytes / 1048576).toFixed(1) + ' MB']
    ];
    el['render-stats'].innerHTML = rows.map((row) => '<dt>' + row[0] + '</dt><dd>' + row[1] + '</dd>').join('');
  }

  // Chỉ vẽ khi có thay đổi và khi đang ở chế độ Render (đỡ nóng máy); đếm khung hình / giây trong lúc vẽ liên tục.
  function loop(now) {
    requestAnimationFrame(loop);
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
        camera: { position: camera.position.toArray(), target: controls.target.toArray(), fov: camera.fov }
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
