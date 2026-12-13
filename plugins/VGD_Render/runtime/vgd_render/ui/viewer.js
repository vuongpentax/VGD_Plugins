// Khung render VGD Render (three.js, WebGL2). Ruby gọi VGD.onVersion / onModelBegin / onModelChunk / onModelEnd / onError;
// giao diện gọi sketchup.ready / sketchup.refresh. Viết cho Chromium 88 (SketchUp 2022/2023): không dùng cú pháp mới hơn.
(function () {
  'use strict';
  const VGD = window.VGD = window.VGD || {};
  const $ = (id) => document.getElementById(id);
  const canvas = $('viewport');
  const view = canvas.parentElement;

  // ---- Renderer: ánh sáng vật lý chuẩn (mặc định của three.js từ r155), tone mapping ACES, màu sRGB.
  const renderer = new THREE.WebGLRenderer({ canvas: canvas, antialias: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.0;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0xc9d3de);
  // Môi trường phòng dựng sẵn của three.js: cho ánh sáng nền và phản chiếu trước khi có HDRI (giai đoạn 3).
  const pmrem = new THREE.PMREMGenerator(renderer);
  scene.environment = pmrem.fromScene(new THREE.RoomEnvironment(), 0.04).texture;
  scene.environmentIntensity = 0.5;
  const hemi = new THREE.HemisphereLight(0xe8f0ff, 0x8a7f72, 0.8);
  const sun = new THREE.DirectionalLight(0xffffff, 2.5);
  sun.castShadow = true;
  sun.shadow.mapSize.set(4096, 4096);
  sun.shadow.bias = -0.0003;
  sun.shadow.normalBias = 0.02;
  scene.add(hemi, sun, sun.target);

  const camera = new THREE.PerspectiveCamera(35, 1, 0.05, 5000);
  camera.position.set(8, 6, 8);
  const controls = new THREE.OrbitControls(camera, canvas);
  // Giữ thói quen SketchUp: chuột giữa xoay, Shift + kéo dời (OrbitControls tự đổi sang dời khi giữ Shift).
  controls.mouseButtons = { LEFT: THREE.MOUSE.ROTATE, MIDDLE: THREE.MOUSE.ROTATE, RIGHT: THREE.MOUSE.PAN };
  controls.zoomToCursor = true;
  controls.screenSpacePanning = true;

  // ---- Trạng thái
  let modelRoot = null;
  let bounds = null;
  let sketchupCamera = null;
  let incoming = null;       // {info, parts: [Uint8Array]} trong lúc nhận model
  let stats = null;          // thống kê từ Ruby + của khung render
  let dirty = true;
  const fps = { frames: 0, since: performance.now(), value: 0 };

  function setStatus(text, error) {
    const el = $('status');
    el.textContent = text || '';
    el.className = error ? 'vgd-selectable error' : 'vgd-selectable';
  }

  function setLoading(text) {
    $('loading').hidden = !text;
    $('loading-text').textContent = text || '';
  }

  function resize() {
    const w = Math.max(1, view.clientWidth);
    const h = Math.max(1, view.clientHeight);
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    if (sketchupCamera) camera.fov = verticalFov(sketchupCamera, camera.aspect);
    camera.updateProjectionMatrix();
    dirty = true;
  }

  // ---- Nhận model: Ruby gửi GLB thành nhiều đoạn base64 (mỗi đoạn dài bội số của 4 nên giải mã riêng từng đoạn).
  function decodeBase64(text) {
    const raw = atob(text);
    const bytes = new Uint8Array(raw.length);
    for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
    return bytes;
  }

  function joinParts(parts) {
    const total = parts.reduce((sum, part) => sum + part.length, 0);
    const out = new Uint8Array(total);
    let offset = 0;
    parts.forEach((part) => { out.set(part, offset); offset += part.length; });
    return out.buffer;
  }

  function disposeModel() {
    if (!modelRoot) return;
    const textures = new Set();
    modelRoot.traverse((obj) => {
      if (!obj.isMesh) return;
      obj.geometry.dispose();
      [].concat(obj.material).forEach((mat) => {
        Object.keys(mat).forEach((key) => { if (mat[key] && mat[key].isTexture) textures.add(mat[key]); });
        mat.dispose();
      });
      if (obj.isInstancedMesh) obj.dispose();
    });
    textures.forEach((tex) => tex.dispose());
    scene.remove(modelRoot);
    modelRoot = null;
  }

  // Mesh cùng hình học và cùng vật liệu xuất hiện nhiều lần (component lặp lại) gom thành MỘT InstancedMesh:
  // card đồ họa vẽ một lần cho mọi bản. Bản lật gương (định thức âm) giữ riêng, vì một InstancedMesh chỉ có một chiều
  // mặt trước và mặt lật sẽ bị chiếu sáng ngược.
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
    root.add(container);
    // container nằm dưới node gốc (có ma trận đổi đơn vị) nhưng matrixWorld của từng bản đã gồm ma trận đó:
    // đặt container về hệ thế giới bằng nghịch đảo ma trận gốc.
    container.matrixAutoUpdate = false;
    container.matrix.copy(root.matrixWorld).invert();
    container.updateMatrixWorld(true);
    return { instancedMeshes: instancedMeshes, instancedCount: instancedCount };
  }

  function prepareMaterials(root) {
    root.traverse((obj) => {
      if (!obj.isMesh) return;
      obj.castShadow = true;
      obj.receiveShadow = true;
      const mat = obj.material;
      if (mat.map) mat.map.anisotropy = renderer.capabilities.getMaxAnisotropy();
      // Vật liệu trong suốt của SketchUp: không ghi độ sâu để thấy vật phía sau.
      if (mat.transparent) mat.depthWrite = false;
    });
  }

  function setModel(gltfScene) {
    disposeModel();
    modelRoot = gltfScene;
    prepareMaterials(modelRoot);
    const inst = buildInstances(modelRoot);
    scene.add(modelRoot);
    modelRoot.updateMatrixWorld(true);
    bounds = new THREE.Box3().setFromObject(modelRoot);
    fitShadow();
    stats = Object.assign({}, stats, inst);
    if (sketchupCamera) applySketchupCamera(); else fitView();
    dirty = true;
  }

  // Mặt trời tạm (giai đoạn 3 sẽ theo giờ và vị trí): chiếu xiên từ phía nam trên cao, hộp bóng ôm vừa model.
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
    const distance = radius / Math.sin(THREE.MathUtils.degToRad(camera.fov) / 2);
    camera.position.copy(center).add(dir.normalize().multiplyScalar(distance));
    controls.target.copy(center);
    updateClipping();
    controls.update();
    dirty = true;
  }

  // SketchUp đo góc nhìn theo chiều cao (mặc định) hoặc chiều ngang: three.js cần góc theo chiều cao.
  function verticalFov(cam, aspect) {
    if (cam.fov_is_height !== false) return cam.fov;
    const half = THREE.MathUtils.degToRad(cam.fov) / 2;
    return THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(half) / aspect));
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

  function finishLoad(buffer) {
    const started = performance.now();
    const loader = new THREE.GLTFLoader();
    const fail = (error) => {
      incoming = null;
      setLoading('');
      setStatus('Không đọc được model: ' + (error && error.message ? error.message : error), true);
    };
    try {
      loader.parse(buffer, '', (gltf) => {
      setModel(gltf.scene);
      stats.load_ms = Math.round(performance.now() - started + (incoming ? incoming.receiveMs : 0));
      incoming = null;
      setLoading('');
      setStatus('Đã nạp model.', false);
      renderStats();
      }, fail);
    } catch (error) {
      fail(error); // GLTFLoader ném lỗi ngay (không qua onError) khi dữ liệu không phải glTF
    }
  }

  function renderStats() {
    if (!stats) return;
    const info = renderer.info.render;
    const rows = [
      ['Tam giác', (stats.triangles || 0).toLocaleString('vi-VN')],
      ['Mesh riêng', stats.meshes],
      ['Bản đặt (instance)', stats.instances],
      ['Nhóm vẽ chung', stats.instancedMeshes + ' (' + stats.instancedCount + ' bản)'],
      ['Lần vẽ / khung', info.calls],
      ['Khung hình / giây', fps.value || '–'],
      ['Đọc model (Ruby)', stats.export_ms + ' ms'],
      ['Nạp khung render', stats.load_ms + ' ms'],
      ['Dung lượng GLB', (stats.bytes / 1048576).toFixed(1) + ' MB']
    ];
    $('stats').innerHTML = rows.map((row) => '<dt>' + row[0] + '</dt><dd>' + row[1] + '</dd>').join('');
  }

  // ---- Vòng vẽ: chỉ vẽ khi có thay đổi (đỡ nóng máy); đếm khung hình / giây trong lúc đang vẽ liên tục.
  function loop(now) {
    requestAnimationFrame(loop);
    if (!dirty) return;
    dirty = false;
    renderer.render(scene, camera);
    fps.frames++;
    if (now - fps.since >= 1000) {
      fps.value = Math.round(fps.frames * 1000 / (now - fps.since));
      fps.frames = 0;
      fps.since = now;
      renderStats();
    }
  }

  controls.addEventListener('change', () => { dirty = true; });
  new ResizeObserver(resize).observe(view);
  $('refresh').addEventListener('click', () => VGD.refresh());
  $('fit').addEventListener('click', fitView);
  $('sketchup-view').addEventListener('click', () => { if (sketchupCamera) applySketchupCamera(); });

  function callRuby(name, data) {
    if (window.sketchup && window.sketchup[name]) window.sketchup[name](JSON.stringify(data || {}));
  }

  Object.assign(VGD, {
    refresh: function () {
      setLoading('Đang đọc model...');
      callRuby('refresh');
    },
    onVersion: function (data) { $('ver').textContent = 'v' + data.version; },
    onError: function (data) { setLoading(''); setStatus(data.message, true); },
    onModelBegin: function (data) {
      incoming = { info: data, parts: [], started: performance.now(), receiveMs: 0 };
      stats = Object.assign({}, data.stats);
      sketchupCamera = data.camera || null;
      setLoading('Đang nhận model (' + (data.stats.bytes / 1048576).toFixed(1) + ' MB)...');
    },
    onModelChunk: function (text) {
      if (incoming) incoming.parts.push(decodeBase64(text));
    },
    onModelEnd: function () {
      if (!incoming) return;
      incoming.receiveMs = performance.now() - incoming.started;
      setLoading('Đang dựng khung render...');
      // Nhường một khung để chữ "Đang dựng" kịp hiện trước khi trình duyệt bận dựng model.
      const buffer = joinParts(incoming.parts);
      setTimeout(() => finishLoad(buffer), 30);
    },
    // Hook kiểm thử (dev/test_ui.cjs).
    __debug: function () {
      const meshes = [];
      if (modelRoot) modelRoot.traverse((obj) => { if (obj.isMesh) meshes.push(obj); });
      return {
        revision: THREE.REVISION,
        webgl2: renderer.capabilities.isWebGL2 !== false,
        toneMapping: renderer.toneMapping === THREE.ACESFilmicToneMapping ? 'aces' : renderer.toneMapping,
        loaded: !!modelRoot,
        stats: stats,
        meshes: meshes.length,
        instanced: meshes.filter((m) => m.isInstancedMesh).map((m) => m.count),
        calls: renderer.info.render.calls,
        hasUv: meshes.every((m) => !!m.geometry.attributes.uv),
        camera: { position: camera.position.toArray(), target: controls.target.toArray(), fov: camera.fov }
      };
    },
    __render: function () { renderer.render(scene, camera); return renderer.info.render.calls; },
    // Vẽ rồi đọc ngay một lưới điểm ảnh (cùng lượt chạy, không cần preserveDrawingBuffer): số màu khác nhau.
    __colors: function () {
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
  });
  VGDTheme.start({ key: 'vgd.render.theme', button: $('theme') });
  resize();
  requestAnimationFrame(loop);
  callRuby('ready');
  if (window.sketchup) setLoading('Đang đọc model...');
})();
