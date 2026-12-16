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
  let shownSpeed = null; // tốc độ lần cuối đã biết, để chỉ hiện dấu khi tốc độ thật sự đổi
  let lastFrame = 0;
  let sun = null;
  // Màu sương theo bầu trời (sRGB), Phòng chụp theo màu nền.
  const FOG_COLORS = { clear: 0xc4d2e0, sunset: 0xd9c2ad, overcast: 0xb5bac0, hdri: 0xc8cdd2 };
  let hemi = null; // ánh sáng nền (trời / đất), mạnh yếu theo độ cao mặt trời
  // Môi trường (tab Môi trường, anim/render_env.js, từ 0.20.0-beta.12): thiết lập lưu trong model (Ruby giữ bản gốc), vị
  // trí địa lý và giờ đổ bóng của SketchUp (chỉ đọc). local: bản đang chỉnh chưa được Ruby xác nhận (như mats.local).
  // scene: thiết lập của Scene đang chọn (Lưu riêng từng scene, từ 0.20.0-beta.51), chỉ đè lên khung xem, không ghi model;
  // sửa môi trường thì lưu vào thiết lập chung (từ thiết lập này) và bỏ scene. frame: thiết lập tạm khi xuất (việc hàng chờ,
  // từng khung video trộn hai Scene), trả lại khi xong (frameBack giữ phơi sáng, mặt cắt gần cũ).
  const env = { settings: null, geo: null, sketchup: null, loaded: false, seq: 0, pending: null, local: null, sun: null, scene: null, frame: null };
  let frameBack = null;
  const sunDir = new THREE.Vector3(0.55, 1, 0.75).normalize(); // hướng tới mặt trời (khung render)
  // Bóng mềm và rõ (từ 0.20.0-beta.37): bán kính nhòe = shadowRadius của kiểu trời × SHADOW_SOFT mét, đổi ra điểm ảnh của bản
  // đồ bóng; bản đồ bóng ≥ SHADOW_TAPS_SIZE (mức Cao) lọc SHADOW_TAPS điểm thay 5 (patchShadowChunk).
  const SHADOW_SOFT = 0.01;
  // Ảnh xuất cộng dồn (từ 0.20.0-beta.40): mỗi khung lệch hướng nắng trong đĩa bán kính = độ nhòe bóng × SUN_SPREAD (radian;
  // trời quang 2 → 0,57°, u ám 10 → 2,9°), cộng lại ra vùng nửa tối như nắng thật (bóng gần vật sắc, xa vật mềm dần).
  const SUN_SPREAD = 0.005;
  const SHADOW_TAPS = 16;
  const SHADOW_TAPS_SIZE = 3000;
  const shadowFit = { patched: false, texel: 0, sphere: 0, soft: 2 };
  // Phản chiếu cảnh xung quanh (từ 0.20.0-beta.38, mức có quality.probe): chụp cảnh 6 hướng tại vị trí máy ảnh (CubeCamera,
  // PMREM) khi máy ảnh đứng yên PROBE_IDLE ms, gán làm envMap cho vật liệu bóng (nhám < PROBE_ROUGHNESS hoặc kim loại > 0,5):
  // sàn bóng, kim loại thấy đồ đạc, tường chứ không chỉ bầu trời. Chụp lại khi máy ảnh dời quá PROBE_MOVE m hoặc cảnh đổi.
  const PROBE_SIZE = 256;
  const PROBE_ROUGHNESS = 0.5;
  const PROBE_IDLE = 300;
  const PROBE_MOVE = 0.05;
  const probe = { cube: null, camera: null, rt: null, stale: true, at: new THREE.Vector3(), last: new THREE.Vector3(), moved: 0, updates: 0,
    ms: 0, helpers: 0, saved: new Map(), base: false };
  // Ánh sáng hắt (từ 0.20.0-beta.39): mức Cao dùng ảnh chụp trên làm ánh sáng môi trường (tường, sàn đang được chiếu sáng hắt
  // sáng và màu sang vật xung quanh). envBase: môi trường gốc theo bầu trời đang chọn (applySky), dùng khi chụp (một lần dội,
  // không dội lặp) và khi không dùng ánh sáng hắt.
  const envBase = { map: null, strength: 1, rot: 0 };
  // Bầu trời (từ 0.20.0-beta.13): studioMap = môi trường Phòng chụp (RoomEnvironment, như trước); sky = bầu trời vật lý vẽ
  // vào cube map (nền) rồi lọc PMREM (ánh sáng, phản chiếu), dựng lại khi mặt trời / chế độ đổi (key). hdri: ảnh HDRI theo
  // mã: urls (data URL, để gửi Ruby lưu), parts (đang nhận từng đoạn), textures, requested.
  let studioMap = null;
  let pmrem = null;
  const sky = { mesh: null, scene: null, cube: null, camera: null, rt: null, key: '', wanted: '' };
  // Hậu kỳ (EffectComposer): chỉ tạo khi lần đầu bật một hiệu ứng; không bật gì thì vẽ thẳng như trước.
  // ssr, smaa: chỉ tạo khi lần đầu bật (SSR tốn nhiều bộ nhớ). ssrSelects: mảng dùng chung, sửa tại chỗ (gán mảng mới thì dựng lại shader).
  const post = { composer: null, render: null, gtao: null, bloom: null, output: null, ssr: null, ssrSelects: [], smaa: null, dof: null, vignette: null, grade: null, flare: null, chroma: null };
  // Chỉnh màu trên màu đã ra màn hình (sau OutputPass): làm nét (trừ trung bình 4 điểm bên cạnh), cân bằng trắng (nhân
  // R, G, B theo balance = VGDRenderEnv.whiteBalance), vùng sáng / vùng tối (theo độ sáng, từ 0.20.0-beta.53), tương phản
  // quanh 0,5, bão hòa quanh độ sáng. texel = 1 / cỡ khung vẽ, đặt trước mỗi lần vẽ.
  const GRADE_SHADER = {
    uniforms: { tDiffuse: { value: null }, texel: { value: new THREE.Vector2(1, 1) }, contrast: { value: 0 }, saturation: { value: 0 },
      highlights: { value: 0 }, shadows: { value: 0 }, balance: { value: new THREE.Vector3(1, 1, 1) }, sharpen: { value: 0 } },
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: [
      'uniform sampler2D tDiffuse; uniform vec2 texel; uniform float contrast; uniform float saturation; uniform float highlights;',
      'uniform float shadows; uniform vec3 balance; uniform float sharpen;',
      'varying vec2 vUv;',
      'void main() {',
      '  vec4 c = texture2D(tDiffuse, vUv);',
      '  vec3 col = c.rgb;',
      '  if (sharpen > 0.0) {',
      '    vec3 around = (texture2D(tDiffuse, vUv + vec2(texel.x, 0.0)).rgb + texture2D(tDiffuse, vUv - vec2(texel.x, 0.0)).rgb +',
      '      texture2D(tDiffuse, vUv + vec2(0.0, texel.y)).rgb + texture2D(tDiffuse, vUv - vec2(0.0, texel.y)).rgb) * 0.25;',
      '    col += (col - around) * sharpen * 1.5;',
      '  }',
      '  col *= balance;',
      '  float l = dot(col, vec3(0.2126, 0.7152, 0.0722));',
      // Vùng sáng: nhân phần sáng (độ sáng trên 0,4). Vùng tối dương: dìm phần tối xuống đen; âm: nâng phần tối lên xám.
      '  col *= 1.0 + highlights * 0.5 * smoothstep(0.4, 1.0, l);',
      '  float sw = 1.0 - smoothstep(0.0, 0.5, l);',
      '  col = col * (1.0 - max(shadows, 0.0) * 0.6 * sw) + max(-shadows, 0.0) * 0.15 * sw;',
      '  col = (col - 0.5) * (1.0 + contrast * 0.6) + 0.5;',
      '  l = dot(col, vec3(0.2126, 0.7152, 0.0722));',
      '  col = mix(vec3(l), col, 1.0 + saturation);',
      '  gl_FragColor = vec4(clamp(col, 0.0, 1.0), c.a);',
      '}'
    ].join('\n')
  };
  // Tối viền như VignetteShader của three.js, thêm uvOffset / uvScale để khi xuất từng mảnh vẫn tính theo cả ảnh (mặc định 0 / 1).
  const VIGNETTE_SHADER = {
    uniforms: { tDiffuse: { value: null }, offset: { value: 1 }, darkness: { value: 1 }, uvOffset: { value: new THREE.Vector2(0, 0) },
      uvScale: { value: new THREE.Vector2(1, 1) } },
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: [
      'uniform float offset; uniform float darkness; uniform vec2 uvOffset; uniform vec2 uvScale; uniform sampler2D tDiffuse;',
      'varying vec2 vUv;',
      'void main() {',
      '  vec4 texel = texture2D(tDiffuse, vUv);',
      '  vec2 uv = (uvOffset + vUv * uvScale - vec2(0.5)) * vec2(offset);',
      '  gl_FragColor = vec4(mix(texel.rgb, vec3(1.0 - darkness), dot(uv, uv)), texel.a);',
      '}'
    ].join('\n')
  };
  // Lóa ống kính (từ 0.20.0-beta.54, tự vẽ, không dùng ảnh của phần mềm khác): quầng sáng và vệt ngang quanh mặt trời,
  // các vòng mờ trên đường từ mặt trời qua giữa khung. Cộng thêm vào màu đã ra màn hình. sun: chỗ mặt trời (uv cả ảnh),
  // aspect: rộng / cao cả ảnh, strength = độ mạnh × phần mặt trời không bị che (0 thì tắt lượt này).
  const FLARE_SHADER = {
    uniforms: { tDiffuse: { value: null }, sun: { value: new THREE.Vector2(0.5, 0.5) }, aspect: { value: 1 }, strength: { value: 0 },
      uvOffset: { value: new THREE.Vector2(0, 0) }, uvScale: { value: new THREE.Vector2(1, 1) } },
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: [
      'uniform sampler2D tDiffuse; uniform vec2 sun; uniform float aspect; uniform float strength; uniform vec2 uvOffset; uniform vec2 uvScale;',
      'varying vec2 vUv;',
      'float ghost(vec2 uv, float t, float r) {',
      '  vec2 c = sun + (vec2(0.5) - sun) * t;',
      '  float d = length((uv - c) * vec2(aspect, 1.0));',
      '  return 1.0 - smoothstep(r * 0.6, r, d);',
      '}',
      'void main() {',
      '  vec4 c = texture2D(tDiffuse, vUv);',
      '  vec2 uv = uvOffset + vUv * uvScale;',
      '  vec2 p = (uv - sun) * vec2(aspect, 1.0);',
      '  float d = length(p);',
      '  vec3 add = vec3(1.0, 0.92, 0.78) * (exp(-d * 16.0) * 0.6 + exp(-d * 4.0) * 0.12);',
      '  add += vec3(0.85, 0.9, 1.0) * exp(-abs(p.y) * 160.0) * exp(-abs(p.x) * 3.0) * 0.18;',
      '  add += vec3(0.55, 0.75, 1.0) * ghost(uv, 0.45, 0.035) * 0.06;',
      '  add += vec3(1.0, 0.7, 0.45) * ghost(uv, 0.8, 0.06) * 0.05;',
      '  add += vec3(0.6, 1.0, 0.7) * ghost(uv, 1.25, 0.025) * 0.07;',
      '  add += vec3(0.8, 0.6, 1.0) * ghost(uv, 1.6, 0.09) * 0.04;',
      '  add += vec3(1.0, 0.85, 0.6) * ghost(uv, 2.0, 0.045) * 0.05;',
      '  gl_FragColor = vec4(c.rgb + add * strength, c.a);',
      '}'
    ].join('\n')
  };
  // Lệch màu viền (từ 0.20.0-beta.54): đỏ lệch ra, xanh dương lệch vào theo khoảng cách tới giữa ảnh (giữa không lệch).
  // amount = độ lệch theo cả ảnh, đổi sang uv của mảnh bằng uvScale.
  const CHROMA_SHADER = {
    uniforms: { tDiffuse: { value: null }, amount: { value: 0 }, uvOffset: { value: new THREE.Vector2(0, 0) }, uvScale: { value: new THREE.Vector2(1, 1) } },
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: [
      'uniform sampler2D tDiffuse; uniform float amount; uniform vec2 uvOffset; uniform vec2 uvScale;',
      'varying vec2 vUv;',
      'void main() {',
      '  vec2 dir = uvOffset + vUv * uvScale - vec2(0.5);',
      '  vec2 off = dir * amount / uvScale;',
      '  vec4 c = texture2D(tDiffuse, vUv);',
      '  gl_FragColor = vec4(texture2D(tDiffuse, vUv + off).r, c.g, texture2D(tDiffuse, vUv - off).b, c.a);',
      '}'
    ].join('\n')
  };
  const CHROMA_SCALE = 0.002; // độ lệch 1 = 0,2% cỡ ảnh tính từ giữa (10: 2%)
  // Tự phơi sáng (từ 0.20.0-beta.54): đo trung bình log độ sáng của khung vừa vẽ (lưới 32 × 18), chỉnh dần để trung bình về
  // AUTO_TARGET (độ sáng tuyến tính của màu ra màn hình), mỗi lần tối đa 1 EV × AUTO_RATE, giới hạn ±AUTO_RANGE EV.
  const AUTO_TARGET = 0.18;
  const AUTO_RATE = 0.6;
  const AUTO_RANGE = 5;
  const autoExp = { ev: 0, measured: null, ctx: null, last: 0 };
  // Khung đổi cỡ lúc đang xuất (hay lúc chưa bật Render): ResizeObserver không báo lại, nên ghi nhớ rồi tính lại ở vòng vẽ sau.
  let resizeLater = false;
  const flareState = { key: '', visible: 0, sun: [0.5, 0.5] };
  const DOF_APERTURE = 0.004; // độ nhòe 1: vật cách điểm nét 2,5 m nhòe hết mức
  const DOF_MAXBLUR = [0.004, 0.012]; // nhòe tối đa = 0,004 + 0,012 × độ nhòe (tỉ lệ khung)
  const SSR_ROUGHNESS = 0.4; // mặt nhám hơn mức này không phản chiếu màn hình (kim loại > 0,5 thì luôn phản chiếu)
  const hdri = { urls: {}, parts: {}, textures: {}, requested: {}, loading: {}, failed: {}, sent: {} }; // sent: Ruby đã có ảnh
  const hdriLib = { seq: 0, query: '', page: 0, items: [], more: false, busy: false, getting: null, parts: '' };
  // Đèn (tab Đèn, anim/render_lights.js, từ 0.20.0-beta.14): đèn là bản đặt trong model (node có extras.light, pid =
  // persistent_id). list: đèn đang dựng {pid, type, base (thiết lập trong model), obj, marker, factor}; local / pending: lần
  // sửa chưa được Ruby xác nhận (theo seq); placing: loại đèn đang chờ bấm lên khung để đặt; want: đèn vừa thêm, chọn
  // khi nó tới trong lần gửi model kế tiếp. group: đèn three.js và dấu đèn (ngoài modelRoot: không vào hộp bao, không dò).
  const lights = { list: [], selected: null, placing: null, local: {}, pending: {}, seq: 0, group: null, want: null, rectReady: false, skipped: 0, lastType: 'spot' };
  let markerGeometry = null;
  // Mô hình thư viện (tab Mô hình, từ 0.20.0-beta.24): hộp thay thế trong model là node có extras.asset {id, name, size},
  // pid. loaded: id → {template (gốc ở giữa đáy, mét), size, name} hoặc {error}; parts / waiting: đang tải từ Ruby;
  // placing: mô hình đang chờ bấm lên khung; drop: điểm thả của mô hình đang tải; wrappers: bản vẽ gắn vào node (bỏ
  // trước khi dọn model: hình và vật liệu dùng chung với template).
  const assets = { seq: 0, query: '', page: 0, items: [], more: false, busy: false, loaded: {}, parts: {}, waiting: {}, placing: null,
    drop: null, dragging: null, wrappers: [], added: null };
  // Vùng rải (tab Mô hình, anim/render_scatter.js, từ 0.20.0-beta.25): node có extras.scatter (nhóm trong model, pid =
  // persistent_id). list: {pid, base (thiết lập trong model), tris (tam giác của vùng, tọa độ khung render), area, wanted,
  // count, drawn}; local / pending theo seq như đèn; want: vùng vừa tạo, chọn khi tới cùng model; adding: mô hình đang
  // tải để thêm vào vùng đang chọn. group: InstancedMesh của mô hình rải (con của modelRoot, ở hệ thế giới).
  const scatter = { list: [], selected: null, local: {}, pending: {}, seq: 0, want: null, adding: null, group: null };
  // Xuất (tab Xuất, anim/render_output.js, từ 0.20.0-beta.20). job: lần xuất đang chạy (chọn nơi lưu, vẽ, gửi file);
  // rendering: đang vẽ từng mảnh (vòng vẽ và đổi cỡ khung tạm dừng); tile: cạnh mảnh đặt riêng (hook kiểm thử, 0 = mặc định).
  const OUT_KEY = 'vgd.render.output';
  const OUT_CHUNK = 1 << 20; // mỗi đoạn base64 gửi Ruby
  const OUT_SELECTS = ['size', 'aspect', 'samples', 'engine', 'spp', 'denoise', 'adaptive', 'format', 'source', 'vsize', 'fps', 'seconds'];
  const OUT_NUMBERS = ['samples', 'spp', 'fps', 'seconds'];
  const out = { job: null, rendering: false, last: null, tile: 0, helpers: null, tick: null };
  // Hàng chờ render: việc chờ xuất (chỉ trong phiên này), việc đang chọn nơi lưu, góc nhìn trả về khi chạy xong.
  const queue = { items: [], seq: 0, picking: null, running: false, ran: [], restore: null, loaded: false, saved: null };
  // Đối tượng SketchUp đang chọn trong khung render (công cụ Chọn đối tượng): pid đối tượng chính (Thuộc tính hiện thông
  // tin của nó), danh sách mọi đối tượng đang chọn (chọn nhiều từ 0.20.0-beta.42), thông tin Ruby gửi, khung viền mỗi cái.
  const picked = { pid: null, list: [], info: null, error: null, note: '', helpers: [] };
  let libSeq = 0; // chung cho thư viện vật liệu và HDRI (Ruby gửi lại seq, không gửi nguồn khi tải file)
  let modelRoot = null;
  let bounds = null;
  let sketchupCamera = null;
  // Đồng bộ góc nhìn: camera SketchUp đang đổi liên tục (quay view) thì vẽ nhẹ cho kịp tay: bỏ hậu kỳ, không vẽ lại bản đồ
  // bóng (bóng không phụ thuộc camera). Yên SYNC_IDLE ms thì vẽ lại một lần đủ chất lượng.
  const SYNC_IDLE = 250;
  const syncMove = { until: 0, light: false, pending: false, off: false, draws: { light: 0, full: 0 } };
  let incoming = null;
  // Đọc model (từ 0.20.0-beta.50): reading = màn chờ đang báo tiến trình đọc; loadSeq tăng mỗi lần nhận hay hủy, lần
  // dựng khung của model đã hủy thì bỏ; cancelAsked = đã báo Ruby hủy, chờ Ruby trả onCancelled.
  let reading = false;
  let loadSeq = 0;
  let cancelAsked = false;
  let loads = 0; // số lần dựng model vào khung (kiểm thử: Hủy thì không dựng)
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
  const views = { pages: [], saved: [], loaded: false, pending: false, editing: null, active: null }; // active: id góc nhìn đang chọn (từ 0.20.0-beta.45)
  // Thiết lập theo Scene (từ 0.20.0-beta.51, như D5): mode 'separate' (Lưu riêng từng scene) | 'all' (Áp cho tất cả), lưu
  // trong model; copied: thiết lập vừa Chép; fly: lần bay chuyển cảnh đang chạy; flyOn: công tắc Bay chuyển cảnh (nhớ trên máy).
  Object.assign(views, { mode: 'separate', copied: null, fly: null, flyOn: true });
  // Ảnh thu nhỏ của góc nhìn / Scene (từ 0.20.0-beta.55, như D5): id -> { url, sig, src }. sig: góc chụp (đổi thì vẽ lại);
  // src 'auto' vẽ ngầm từ khung render (không hậu kỳ), 'view' chụp khung đang xem khi bay tới nơi (đủ thiết lập). Chỉ trên
  // máy (không ghi model), bỏ hết khi nhận model mới.
  const thumbs = new Map();
  const THUMB_W = 192;
  const THUMB_H = 108;
  const THUMB_GAP_MS = 300; // mỗi lần vẽ ngầm một ảnh, cách nhau chừng này để khung xem không giật
  let thumbLast = 0;
  let thumbNow = null; // id góc vừa bấm: tới nơi thì chụp khung đang xem
  const FLY_KEY = 'vgd.render.fly';
  const FLY_MS = 1000;
  // Vật liệu (tab Vật liệu, anim/render_materials.js): danh sách vật liệu SketchUp và thiết lập đã lưu trong model (Ruby
  // giữ bản gốc). Mỗi lần sửa xong gửi thiết lập của MỘT vật liệu kèm số thứ tự (seq); local giữ lần sửa chưa được Ruby
  // xác nhận để bản Ruby gửi muộn không kéo thanh trượt về giá trị cũ. shown: thiết lập đang vẽ trên bảng.
  const mats = { list: [], settings: {}, loaded: false, selected: null, seq: 0, edits: {}, local: {}, shown: null };
  // Vật liệu three.js theo thiết lập (MeshPhysicalMaterial), theo uuid của vật liệu gốc từ GLB. Vật liệu gốc giữ nguyên
  // (LiveSync dùng lại) để "Về như SketchUp" trả lại được.
  let physByBase = new Map();
  // Thư viện CC0 (từ 0.20.0-beta.10): Ruby tìm và tải (render_library.rb), giao diện chỉ hiện kết quả và gán ảnh qua
  // addMapFiles như ảnh người dùng chọn. seq: chỉ nhận kết quả của lần bấm cuối; parts: ảnh đang nhận theo từng đoạn.
  const lib = { seq: 0, source: 'polyhaven', query: '', page: 0, items: [], more: false, busy: false, getting: null, files: [], parts: '' };
  // Yêu thích của thư viện (từ 0.20.0-beta.35): mục đã đánh sao {source, id, name, thumb, zip?}, Ruby lưu trên máy.
  const favs = { asked: false, loaded: false, items: [], only: { mats: false, hdri: false, assets: false }, status: {} };
  let pickStart = null; // nhấn chuột trái trên khung (bấm không kéo = chọn vật liệu)
  let lastFocus = null; // lần bấm đúp phóng tới vật gần nhất (cho kiểm thử)
  // Ảnh PBR (từ 0.20.0-beta.8): data URL theo id (người dùng chọn, hoặc xin Ruby ảnh đã lưu trong model), đoạn đang nhận,
  // texture gốc (cạnh dài ≤ MAP_MAX). stored: id ảnh Ruby đã có trong model (ảnh khác phải gửi lên trước khi lưu).
  const imgs = { urls: {}, parts: {}, requested: {}, textures: new Map(), stored: [] };
  const MAP_MAX = 2048;
  // Thuộc tính của MeshPhysicalMaterial theo ô ảnh; true = ảnh màu (sRGB).
  const MAP_PROPS = [['map', 'color', true], ['normalMap', 'normal', false], ['roughnessMap', 'roughness', false],
    ['metalnessMap', 'metalness', false], ['aoMap', 'ao', false], ['emissiveMap', 'emissive', true], ['alphaMap', 'opacity', false]];
  let quality = null; // thông số mức chất lượng đang dùng (VGDRenderQuality.settings)
  const fps = { frames: 0, since: 0, value: 0 };
  let statsStale = false;
  const el = {};

  // Hàng điều chỉnh ở bảng Camera: thanh kéo + số. key: tên thông số của render_camera.js (fov, exposure...). id: mã khác
  // rd-<key> khi cùng thông số có hai chỗ (Phơi sáng ở tab Hiệu ứng, từ 0.20.0-beta.53); syncPanel cập nhật mọi ô theo data-key.
  function slider(key, label, step, unit, tip, id) {
    const range = VGDRenderCamera.LIMITS[key];
    const name = id || 'rd-' + key;
    return '<label class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span>' +
      '<span class="rd-slider"><input type="range" id="' + name + '" data-key="' + key + '" min="' + range[0] + '" max="' + range[1] + '" step="' + step + '" aria-label="' + label + '">' +
      '<span class="rd-value"><input type="text" id="' + name + '-num" data-key="' + key + '" inputmode="decimal" aria-label="' + label + ' (số)">' + unit + '</span></span></label>';
  }

  // Hàng thanh kéo của bảng Môi trường; group sun / sky / fog, giới hạn theo VGDRenderEnv.SUN / SKY / FOG.
  function envSlider(group, key, label, tip, unit) {
    const range = VGDRenderEnv[group.toUpperCase()][key];
    const id = 'rd-' + group + '-' + key;
    const data = ' data-group="' + group + '" data-env="' + key + '"';
    return '<label class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span>' +
      '<span class="rd-slider"><input type="range" id="' + id + '"' + data + ' min="' + range[0] + '" max="' + range[1] + '" step="' + range[2] + '" aria-label="' + label + '">' +
      '<span class="rd-value"><input type="text" id="' + id + '-num"' + data + ' inputmode="decimal" aria-label="' + label + ' (số)">' + (unit || '') + '</span></span></label>';
  }

  function lightSlider(key, label, tip, unit) {
    const r = VGDRenderLights.COMMON[key] || VGDRenderLights.FIELDS.spot[key] || VGDRenderLights.FIELDS.rect[key] || VGDRenderLights.FIELDS.strip[key];
    const id = 'rd-light-' + key;
    return '<label class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span>' +
      '<span class="rd-slider"><input type="range" id="' + id + '" data-light="' + key + '" min="' + r[0] + '" max="' + r[1] + '" step="' + r[2] + '" aria-label="' + label + '">' +
      '<span class="rd-value"><input type="text" id="' + id + '-num" data-light="' + key + '" inputmode="decimal" aria-label="' + label + ' (số)">' + (unit || '') + '</span></span></label>';
  }

  function scatterSlider(key, label, tip, unit) {
    const r = VGDRenderScatter.FIELDS[key];
    const id = 'rd-scatter-' + key;
    return '<label class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span>' +
      '<span class="rd-slider"><input type="range" id="' + id + '" data-scatter="' + key + '" min="' + r[0] + '" max="' + r[1] + '" step="' + r[2] + '" aria-label="' + label + '">' +
      '<span class="rd-value"><input type="text" id="' + id + '-num" data-scatter="' + key + '" inputmode="decimal" aria-label="' + label + ' (số)">' + (unit || '') + '</span></span></label>';
  }

  function outSelect(key, label, tip, options) {
    return '<label class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span><select id="rd-out-' + key + '" aria-label="' + label + '">' +
      options.map((o) => '<option value="' + o[0] + '">' + o[1] + '</option>').join('') + '</select></label>';
  }

  function envSwitch(id, label, tip) {
    return '<div class="rd-row" title="' + tip + '"><span class="rd-label">' + label + '</span>' +
      '<button type="button" id="' + id + '" class="vgd-switch" role="switch" aria-checked="false" aria-label="' + label + '"></button></div>';
  }

  // Nhóm của tab Hiệu ứng như D5 (từ 0.20.0-beta.57): bấm tiêu đề để mở / gập, công tắc bật nhóm nằm ngay trên tiêu đề
  // (switchId null: nhóm không có công tắc). syncFolds đặt nhóm nào đang mở.
  function foldCard(group, label, switchId, tip, body) {
    return '<div class="props-card rd-fold" id="rd-card-' + group + '"><div class="rd-fold-head">' +
      '<button type="button" id="rd-fold-' + group + '" class="rd-fold-btn" data-fold="' + group + '" aria-expanded="true" aria-controls="rd-fold-body-' + group + '">' + label + '</button>' +
      (switchId ? '<button type="button" id="' + switchId + '" class="vgd-switch" role="switch" aria-checked="false" aria-label="Bật ' + label + '" title="' + tip + '"></button>' : '') +
      '</div><div class="rd-fold-body" id="rd-fold-body-' + group + '" data-fold="' + group + '">' + body + '</div></div>';
  }

  // Bố cục như D5 Render: thanh trên (menu, nhập model, thư viện, đèn, rải; phải: Ảnh / Video), cột trái góc nhìn và đối tượng,
  // khung render có nút ở hai góc trên (chọn; Camera, Hiển thị, Điều hướng), cột phải Môi trường / Hiệu ứng / Thuộc tính,
  // bảng xuất dưới khung khi bật Ảnh / Video, thư viện (phím M) là cột riêng cạnh cột trái.
  function build(container, dialogHooks) {
    hooks = dialogHooks || {};
    stage = document.createElement('div');
    stage.id = 'render-stage';
    stage.className = 'render-stage';
    stage.hidden = true;
    stage.innerHTML =
      '<div class="rd-bar" role="toolbar" aria-label="Công cụ Render">' +
      '<div class="rd-group">' +
      '<div class="rd-pop-wrap"><button type="button" id="rd-menu-btn" class="rd-menu-btn" aria-haspopup="true" aria-expanded="false" title="Menu: theo góc SketchUp, bảng thông số, ẩn / hiện các cột">Menu</button>' +
      '<div class="rd-pop rd-menu" id="rd-menu" role="group" aria-label="Menu" hidden>' +
      '<button type="button" id="render-viewsync" class="render-toggle" aria-pressed="false" title="Khung render đi theo góc nhìn của SketchUp">Theo góc SketchUp</button>' +
      '<button type="button" id="rd-stats-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn bảng thông số (tam giác, khung hình / giây, thời gian nạp)">Thông số</button>' +
      '<button type="button" id="rd-left-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn cột trái (Scene, đối tượng)">Cột trái</button>' +
      '<button type="button" id="rd-hint-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn dòng gợi ý phím ở đáy khung render">Gợi ý phím</button>' +
      '<button type="button" id="rd-side-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn cột phải: môi trường, hiệu ứng, thuộc tính (phím ~)">Cột phải (~)</button>' +
      '<button type="button" id="rd-ov-btn" class="render-toggle" aria-pressed="true" title="Hiện / ẩn các nút trên khung render (Shift + H)">Nút trên khung (Shift+H)</button>' +
      '</div></div>' +
      '<button type="button" id="render-refresh" title="Nhập lại cả model đang mở trong SketchUp">Nhập model</button>' +
      '<button type="button" id="render-live" class="render-toggle" aria-pressed="true" title="LiveSync: tự cập nhật khi sửa model trong SketchUp">LiveSync</button>' +
      '<span id="render-sync" class="render-sync" hidden>Đang cập nhật...</span>' +
      '</div>' +
      '<div class="rd-group">' +
      '<button type="button" id="rd-lib-btn" class="render-toggle" aria-pressed="false" title="Thư viện vật liệu, HDRI, mô hình (phím M)">Thư viện</button>' +
      '</div>' +
      '<div class="rd-group rd-seg" id="rd-light-add" role="group" aria-label="Thêm đèn">' +
      VGDRenderLights.TYPES.map((t, i) => '<button type="button" data-light-add="' + t + '" aria-pressed="false" title="Thêm ' + VGDRenderLights.LABELS[t].toLowerCase() + ': bấm lên một mặt trong khung render (phím ' + (i + 1) + ')">' + VGDRenderLights.LABELS[t] + '</button>').join('') +
      '</div>' +
      '<div class="rd-group">' +
      '<button type="button" id="rd-scatter-add" title="Rải cây, cỏ, đá: chọn trong SketchUp một nhóm có mặt (bãi cỏ, sân, luống cây) rồi bấm">Rải cây cỏ</button>' +
      '</div>' +
      '<span class="rd-spacer"></span>' +
      '<div class="rd-group rd-seg" role="group" aria-label="Xuất">' +
      '<button type="button" id="rd-mode-image" data-out="image" aria-pressed="false" title="Chế độ Ảnh: thiết lập xuất ảnh (4K-8K, ảnh kênh) ở tab Xuất ảnh, cột phải">Ảnh</button>' +
      '<button type="button" id="rd-mode-pano" data-out="pano" aria-pressed="false" title="Chế độ 360°: thiết lập xuất ảnh toàn cảnh 360° ở tab Xuất 360°, cột phải">360°</button>' +
      '<button type="button" id="rd-mode-video" data-out="video" aria-pressed="false" title="Chế độ Video: thiết lập xuất video MP4 ở tab Xuất video, cột phải; dải góc nhìn ở dưới khung">Video</button>' +
      '</div>' +
      '<div class="rd-group">' +
      '<button type="button" id="rd-queue-btn" class="render-toggle" aria-pressed="false" title="Hàng chờ render: thêm việc ở tab Xuất (Ảnh, 360°, Video) rồi xuất lần lượt">Hàng chờ</button>' +
      '</div>' +
      '</div>' +
      '<div class="rd-split rd-split-h" id="rd-split-bar" role="separator" aria-orientation="horizontal" title="Kéo để đổi chiều cao thanh trên (nút to / nhỏ), bấm đúp về mặc định"></div>' +
      '<div class="rd-body">' +
      '<aside class="rd-left" id="rd-left" aria-label="Scene và đối tượng">' +
      '<div class="tab-row rd-left-tabs" role="tablist" aria-label="Cột trái">' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="true" id="rd-ltab-views" data-ltab="views" aria-controls="rd-pane-views">Scene</button>' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="false" id="rd-ltab-objects" data-ltab="objects" aria-controls="rd-pane-objects">Đối tượng</button>' +
      '</div>' +
      '<div class="rd-pane" id="rd-pane-views" role="tabpanel" aria-labelledby="rd-ltab-views">' +
      '<div class="rd-pane-head"><span class="rd-sec-title">Scene</span>' +
      '<button type="button" id="rd-scene-set-btn" class="rd-head-btn" aria-expanded="false" aria-controls="rd-scene-set" title="Thiết lập theo Scene: lưu riêng từng scene, bay chuyển cảnh">Thiết lập</button></div>' +
      '<div class="props-card" id="rd-scene-set" hidden><span class="group-label">Thiết lập theo Scene</span>' +
      envSwitch('rd-look-separate', 'Lưu riêng từng scene', 'Bật: mỗi góc nhìn / Scene giữ môi trường, hậu kỳ, phơi sáng riêng; bấm Scene là dùng thiết lập của Scene đó, sửa xong bấm Cập nhật để lưu. Tắt (Áp cho tất cả): đổi Scene vẫn giữ thiết lập đang dùng') +
      envSwitch('rd-view-fly', 'Bay chuyển cảnh', 'Đổi Scene thì máy ảnh bay dần tới góc mới (khoảng 1 giây). Bấm phím đi, chuột hoặc lăn chuột để dừng') +
      '</div>' +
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
      '<div class="rd-pane" id="rd-pane-objects" role="tabpanel" aria-labelledby="rd-ltab-objects" hidden>' +
      '<div class="props-card"><span class="group-label">Đèn</span>' +
      '<ul id="rd-light-list" class="rd-list" aria-label="Đèn trong model"></ul>' +
      '<p id="rd-light-empty" class="rd-hint">Model chưa có đèn.</p>' +
      '<button type="button" id="rd-light-tool" class="rd-reset" title="Bật công cụ Đặt đèn của SketchUp: bấm lên mặt ngay trong khung nhìn SketchUp (gõ 1, 2, 3 rồi Enter để đổi loại)">Đặt trong SketchUp</button>' +
      '<p id="rd-light-hint" class="rd-hint">Bấm loại đèn rồi bấm lên một mặt trong khung render: đèn chiếu ra từ mặt đó (trần: chiếu xuống). Đèn là component trong model SketchUp, Ctrl+Z được.</p>' +
      '</div>' +
      '<div class="props-card"><span class="group-label">Vùng rải</span>' +
      '<ul id="rd-scatter-list" class="rd-list" aria-label="Vùng rải trong model"></ul>' +
      '<p id="rd-scatter-empty" class="rd-hint">Model chưa có vùng rải.</p>' +
      '<p class="rd-hint">Cây, cỏ, đá chỉ vẽ trong khung render, rải lên các mặt nằm ngang của nhóm; model SketchUp vẫn nhẹ. Ctrl+Z được.</p>' +
      '</div>' +
      '</div>' +
      '</aside>' +
      '<div class="rd-split rd-split-v" id="rd-split-left" role="separator" aria-orientation="vertical" title="Kéo để đổi độ rộng cột trái, bấm đúp về mặc định"></div>' +
      '<div class="rd-center">' +
      '<div class="rd-view" id="rd-view">' +
      '<canvas id="render-canvas" tabindex="0" aria-label="Khung render" title="Kéo chuột trái: xoay quanh điểm · Giữ con lăn kéo: dời · Cuộn: tiến / lùi (đang giữ W A S D Q E thì đổi tốc độ) · Chuột phải: nhìn quanh · Bấm đúp: phóng tới vật · W A S D Q E: di chuyển (Shift nhanh, Space chậm) · F8: 2 điểm tụ"></canvas>' +
      '<div class="rd-frame-wrap"><div id="rd-frame" class="rd-frame" hidden></div></div>' +
      '<div id="render-loading" class="render-loading" hidden><div class="render-splash">' +
      '<img class="render-splash-logo logo-light" src="vgd_logo_light.svg" alt="VGD"><img class="render-splash-logo logo-dark" src="vgd_logo_dark.svg" alt="VGD">' +
      '<span id="render-loading-text"></span>' +
      '<progress id="render-loading-bar" class="rd-out-bar" max="1" value="0" hidden></progress>' +
      '<small id="render-loading-time" hidden></small>' +
      '<span class="render-splash-acts"><button type="button" id="render-loading-cancel" hidden title="Dừng đọc model; SketchUp không đổi gì">Hủy</button>' +
      '<button type="button" id="render-reload" hidden title="Đọc lại cả model đang mở trong SketchUp">Đọc lại model</button></span>' +
      '</div></div>' +
      '<dl id="render-stats" class="render-stats vgd-selectable" aria-label="Thông số khung render"></dl>' +
      '<span id="rd-speed-badge" class="rd-speed" hidden></span>' +
      '<span id="rd-lock-badge" class="rd-lock" hidden>Đang khóa điều hướng</span>' +
      '<p id="rd-keyhint" class="rd-keyhint" hidden></p>' +
      '<p id="render-msg" class="render-msg vgd-selectable" role="status"></p>' +
      '<div class="rd-ov rd-ov-left" id="rd-ov-left"><span class="rd-seg" role="group" aria-label="Chọn trên khung">' +
      '<button type="button" id="rd-pick-mat" data-pick="mat" aria-pressed="true" title="Chọn vật liệu: bấm lên vật thể để chỉnh vật liệu của nó (như ống hút màu)">Chọn vật liệu</button>' +
      '<button type="button" id="rd-pick-model" data-pick="model" aria-pressed="false" title="Chọn đối tượng: bấm lên nhóm hoặc component để xem thông tin và chọn trong SketchUp; bấm dấu đèn để chỉnh đèn">Chọn đối tượng</button>' +
      '</span></div>' +
      '<div class="rd-ov rd-ov-right" id="rd-ov-right">' +
      '<div class="rd-pop-wrap"><button type="button" id="rd-pop-camera-btn" class="rd-ov-btn" data-pop="camera" aria-expanded="false" title="Camera: phép chiếu, góc nhìn, phơi sáng, độ sâu trường ảnh">Camera</button>' +
      '<div class="rd-pop" id="rd-pop-camera" hidden>' +
      '<div class="props-card"><span class="group-label">Ống kính</span>' +
      '<div class="rd-row"><span class="rd-label">Phép chiếu</span><span class="rd-seg" role="group" aria-label="Phép chiếu">' +
      '<button type="button" id="rd-persp" aria-pressed="true" title="Phối cảnh thường (phím P)">Phối cảnh</button>' +
      '<button type="button" id="rd-twopoint" aria-pressed="false" title="Phối cảnh 2 điểm tụ: đường thẳng đứng luôn thẳng đứng (phím F8)">2 điểm tụ</button>' +
      '</span></div>' +
      slider('fov', 'Góc nhìn (FOV)', 1, '°', 'Góc nhìn theo chiều dọc: nhỏ là nhìn hẹp (như zoom), lớn là nhìn rộng') +
      '<label class="rd-row" title="Tiêu cự như máy ảnh full-frame 36 × 24 mm: số lớn là ống tele (hẹp), số nhỏ là góc rộng. Đổi cùng Góc nhìn">' +
      '<span class="rd-label">Tiêu cự</span><span class="rd-value"><input type="text" id="rd-mm-num" inputmode="decimal" aria-label="Tiêu cự (mm)">mm</span></label>' +
      '<label class="rd-row" title="Tầm mắt: độ cao máy ảnh so với chân model (mặt thấp nhất). Nhập số để nâng / hạ máy ảnh, giữ hướng nhìn">' +
      '<span class="rd-label">Tầm mắt</span><span class="rd-value"><input type="text" id="rd-level-num" inputmode="decimal" aria-label="Tầm mắt (m)">m</span></label>' +
      slider('exposure', 'Phơi sáng', 0.1, ' EV', 'Sáng hơn (+) hoặc tối hơn (-) toàn khung, mỗi 1 EV gấp đôi độ sáng') +
      slider('clip', 'Mặt cắt gần', 0.1, ' m', 'Bỏ phần model gần camera hơn khoảng này (nhìn xuyên tường). 0 là tắt') +
      '</div>' +
      '<div class="props-card"><span class="group-label">Độ sâu trường ảnh (DOF)</span>' +
      envSwitch('rd-dof-on', 'Bật', 'Chỉ vùng ở khoảng lấy nét rõ, gần hơn hay xa hơn thì nhòe như ảnh chụp máy ảnh') +
      envSlider('dof', 'focus', 'Lấy nét', 'Khoảng cách từ máy ảnh tới chỗ rõ nét nhất (m)', ' m') +
      envSlider('dof', 'blur', 'Độ nhòe', 'Vùng ngoài nét nhòe nhiều hay ít') +
      '<button type="button" id="rd-dof-center" class="rd-reset" title="Đặt khoảng lấy nét bằng khoảng tới vật ở giữa khung render">Lấy nét giữa khung</button>' +
      '</div>' +
      '</div></div>' +
      '<div class="rd-pop-wrap"><button type="button" id="rd-pop-display-btn" class="rd-ov-btn" data-pop="display" aria-expanded="false" title="Hiển thị: mức chất lượng của khung xem">Hiển thị</button>' +
      '<div class="rd-pop" id="rd-pop-display" hidden>' +
      '<div class="props-card"><span class="group-label">Chất lượng khung xem</span>' +
      '<div class="rd-row"><span class="rd-seg" id="rd-quality" role="group" aria-label="Chất lượng">' +
      '<button type="button" data-quality="low" aria-pressed="false" title="Thấp: nhẹ máy nhất, không bóng đổ, hình hơi mờ. Hợp khi model nặng hoặc máy yếu">Thấp</button>' +
      '<button type="button" data-quality="medium" aria-pressed="false" title="Vừa: có bóng đổ, độ phân giải thường. Cân bằng giữa đẹp và mượt">Vừa</button>' +
      '<button type="button" data-quality="high" aria-pressed="true" title="Cao: nét nhất, bóng đổ mịn (như bản trước). Nặng máy nhất">Cao</button>' +
      '</span></div>' +
      '</div>' +
      '</div></div>' +
      '<div class="rd-pop-wrap"><button type="button" id="rd-pop-nav-btn" class="rd-ov-btn" data-pop="nav" aria-expanded="false" title="Điều hướng: Tự do / Đi bộ, tốc độ, phím">Điều hướng</button>' +
      '<div class="rd-pop" id="rd-pop-nav" hidden>' +
      '<div class="props-card"><span class="group-label">Kiểu di chuyển</span>' +
      '<div class="rd-row"><span class="rd-seg" role="group" aria-label="Kiểu di chuyển">' +
      '<button type="button" id="rd-nav-free" data-mode="free" aria-pressed="true" title="Tự do: kéo chuột trái xoay quanh điểm, chuột phải nhìn quanh, W A S D Q E bay">Tự do</button>' +
      '<button type="button" id="rd-nav-walk" data-mode="walk" aria-pressed="false" title="Đi bộ: mắt cách sàn, tường chặn, bước lên bậc thấp; Q / E hạ / nâng tầm mắt">Đi bộ</button>' +
      '</span></div>' +
      '<div class="rd-row rd-btn-row"><button type="button" id="render-fit" class="rd-reset" title="Đưa cả model vào khung nhìn">Vừa khung</button>' +
      '<button type="button" id="render-sketchup" class="rd-reset" title="Về góc nhìn đang xem trong SketchUp lúc nhập model">Góc SketchUp</button></div>' +
      '<div class="rd-row rd-btn-row"><button type="button" id="rd-nav-back" class="rd-reset" title="Về góc nhìn trước lần nhảy vừa rồi (Vừa khung, Scene, phóng tới vật)" disabled>Về góc trước</button>' +
      '<button type="button" id="rd-nav-lock" class="rd-reset" aria-pressed="false" title="Khóa điều hướng: chuột và phím không đổi góc nhìn (vẫn bấm chọn được)">Khóa điều hướng</button></div>' +
      '</div>' +
      '<div class="props-card"><span class="group-label">Di chuyển</span>' +
      slider('speed', 'Tốc độ', 1, '', 'Tốc độ bay / đi bằng phím W A S D (giữ W A S D hay chuột phải rồi cuộn cũng đổi được)') +
      slider('eye', 'Tầm mắt (Đi bộ)', 0.05, ' m', 'Chiều cao mắt khi Đi bộ (phím Q / E cũng chỉnh được)') +
      slider('mouse', 'Tốc độ chuột', 0.1, '×', 'Tốc độ xoay khi kéo chuột') +
      '<button type="button" id="rd-reset" class="rd-reset" title="Trả phơi sáng, mặt cắt, tốc độ, tầm mắt, tốc độ chuột về mặc định">Mặc định</button>' +
      '</div>' +
      '<div class="props-card rd-keys"><span class="group-label">Phím và chuột</span>' +
      '<dl><dt>Kéo chuột trái</dt><dd>Xoay quanh điểm dưới con trỏ</dd><dt>Giữ con lăn kéo</dt><dd>Dời ngang</dd>' +
      '<dt>Cuộn</dt><dd>Tiến / lùi về phía con trỏ</dd><dt>Giữ W A S D / Q / E + cuộn</dt><dd>Đổi tốc độ</dd>' +
      '<dt>Chuột phải kéo</dt><dd>Nhìn quanh tại chỗ</dd><dt>Bấm đúp chuột trái</dt><dd>Phóng tới vật dưới con trỏ</dd>' +
      '<dt>W A S D</dt><dd>Tiến, trái, lùi, phải</dd><dt>Q / E</dt><dd>Xuống / lên (Đi bộ: hạ / nâng tầm mắt)</dd>' +
      '<dt>Shift / Space</dt><dd>Nhanh gấp 4 / chậm lại</dd><dt>Shift + Space</dt><dd>Nhanh gấp 2</dd><dt>Chuột phải + cuộn</dt><dd>Đổi tốc độ</dd><dt>F8 / P</dt><dd>2 điểm tụ / phối cảnh</dd>' +
      '<dt>Alt + V</dt><dd>Đổi Tự do / Đi bộ</dd><dt>Z</dt><dd>Phóng tới đối tượng đang chọn</dd><dt>I / G</dt><dd>Chọn vật liệu / chọn đối tượng</dd>' +
      '<dt>L / Alt + L</dt><dd>Ẩn / hiện dấu đèn, tầm chiếu của đèn</dd><dt>F9</dt><dd>Ẩn / hiện mọi bảng</dd><dt>F2</dt><dd>Khung xem nhẹ (mức Thấp)</dd></dl>' +
      '</div>' +
      '</div></div>' +
      '</div>' +
      // Thư viện nổi trên khung render (như D5), không chiếm chỗ của khung khi cửa sổ hẹp.
      '<aside class="rd-lib" id="rd-lib" aria-label="Thư viện" hidden>' +
      '<div class="rd-lib-head"><span class="rd-sec-title">Thư viện</span><button type="button" id="rd-lib-close" class="rd-lib-close" title="Đóng thư viện (phím M)" aria-label="Đóng thư viện">×</button></div>' +
      '<div class="rd-lib-body"><div class="rd-lib-cats" role="tablist" aria-label="Danh mục thư viện">' +
      '<button type="button" role="tab" id="rd-libcat-mats" data-lib="mats" aria-selected="true">Vật liệu</button>' +
      '<button type="button" role="tab" id="rd-libcat-hdri" data-lib="hdri" aria-selected="false">HDRI</button>' +
      '<button type="button" role="tab" id="rd-libcat-assets" data-lib="assets" aria-selected="false">Mô hình</button>' +
      '</div><div class="rd-lib-main">' +
      '<div class="rd-pane" id="rd-libpane-mats" role="tabpanel">' +
      '<div class="props-card"><span class="group-label">Thư viện vật liệu (CC0, miễn phí)</span>' +
      '<div class="rd-lib-bar"><select id="rd-lib-source" aria-label="Nguồn"><option value="polyhaven">Poly Haven</option>' +
      '<option value="ambientcg">ambientCG</option></select>' +
      '<input type="text" id="rd-lib-q" placeholder="Tìm (vd. wood, brick)" aria-label="Từ khóa tìm vật liệu">' +
      '<button type="button" id="rd-lib-search" class="rd-reset">Tìm</button>' +
      '<button type="button" id="rd-lib-fav" class="render-toggle rd-lib-fav" aria-pressed="false" title="Chỉ hiện vật liệu đã đánh sao">★ Yêu thích</button></div>' +
      '<ul id="rd-lib-list" class="rd-list rd-lib-list" aria-label="Kết quả thư viện"></ul>' +
      '<button type="button" id="rd-lib-more" class="rd-reset" hidden>Xem thêm</button>' +
      '<p id="rd-lib-status" class="rd-hint">Tải bộ ảnh PBR (1K) về máy khi bấm Gán, lần sau lấy từ máy. Cần chọn vật liệu trước.</p>' +
      '</div>' +
      '</div>' +
      '<div class="rd-pane" id="rd-libpane-hdri" role="tabpanel" hidden>' +
      '<div class="props-card"><span class="group-label">HDRI (CC0, miễn phí)</span>' +
      '<div class="rd-row rd-lib-bar"><input type="search" id="rd-hdri-q" placeholder="Tìm HDRI (vd. sky, indoor)" aria-label="Từ khóa tìm HDRI">' +
      '<button type="button" class="rd-reset" id="rd-hdri-search">Tìm</button>' +
      '<button type="button" id="rd-hdri-fav" class="render-toggle rd-lib-fav" aria-pressed="false" title="Chỉ hiện HDRI đã đánh sao">★ Yêu thích</button></div>' +
      '<ul class="rd-lib-list" id="rd-hdri-list"></ul>' +
      '<button type="button" class="rd-reset" id="rd-hdri-more" hidden>Xem thêm</button>' +
      '<p id="rd-hdri-status" class="rd-hint">Thư viện HDRI của Poly Haven (CC0): bấm Dùng để tải bản 1K về máy, lần sau lấy từ máy.</p>' +
      '</div>' +
      '</div>' +
      '<div class="rd-pane" id="rd-libpane-assets" role="tabpanel" hidden>' +
      '<div class="props-card"><span class="group-label">Thư viện mô hình</span>' +
      '<div class="rd-row rd-lib-bar"><input type="search" id="rd-asset-q" placeholder="Tìm mô hình (vd. chair, plant)" aria-label="Từ khóa tìm mô hình">' +
      '<button type="button" class="rd-reset" id="rd-asset-search">Tìm</button>' +
      '<button type="button" id="rd-asset-fav" class="render-toggle rd-lib-fav" aria-pressed="false" title="Chỉ hiện mô hình đã đánh sao">★ Yêu thích</button></div>' +
      '<ul class="rd-lib-list" id="rd-asset-list"></ul>' +
      '<button type="button" class="rd-reset" id="rd-asset-more" hidden>Xem thêm</button>' +
      '<p id="rd-asset-status" class="rd-hint">Mô hình miễn phí của Poly Haven (CC0). Bấm Đặt rồi bấm lên một mặt trong khung render, hoặc kéo mô hình thả vào khung.</p>' +
      '<p class="rd-hint">Trong SketchUp chỉ có một hộp thay thế nhẹ cùng cỡ: dời, xoay, chép, xóa hộp đó như đối tượng thường, khung render vẽ mô hình thật tại đó. Ctrl+Z được.</p>' +
      '</div>' +
      '</div>' +
      '</div></div>' +
      '<div class="rd-split rd-split-v rd-split-lib" id="rd-split-lib" role="separator" aria-orientation="vertical" title="Kéo để đổi độ rộng thư viện, bấm đúp về mặc định"></div>' +
      '</aside>' +
      // Hàng chờ render nổi bên phải khung (như D5): việc đã thêm, chạy lần lượt.
      '<aside class="rd-queue" id="rd-queue" aria-label="Hàng chờ render" hidden>' +
      '<div class="rd-lib-head"><span class="rd-sec-title">Hàng chờ render</span><button type="button" id="rd-queue-close" class="rd-lib-close" title="Đóng hàng chờ" aria-label="Đóng hàng chờ">×</button></div>' +
      '<div class="rd-queue-body">' +
      '<ul id="rd-queue-list" class="rd-list" aria-label="Việc trong hàng chờ"></ul>' +
      '<p id="rd-queue-empty" class="rd-hint">Chưa có việc nào. Ở bảng Ảnh hoặc Video bấm Thêm vào hàng chờ: mỗi việc giữ góc nhìn, cỡ, thiết lập và nơi lưu lúc thêm.</p>' +
      '<p id="rd-queue-status" class="rd-hint" role="status"></p>' +
      '<div class="rd-queue-actions">' +
      '<button type="button" id="rd-queue-run" class="rd-reset" title="Xuất lần lượt các việc đang chờ">Chạy hàng chờ</button>' +
      '<button type="button" id="rd-queue-stop" class="rd-reset" title="Hủy việc đang chạy, các việc sau vẫn chờ" hidden>Dừng</button>' +
      '<button type="button" id="rd-queue-clear" class="rd-reset" title="Bỏ các việc đã lưu, lỗi hoặc đã hủy khỏi danh sách">Xóa việc đã xong</button>' +
      '</div>' +
      '</div>' +
      '</aside>' +
      '</div>' +
      '<div class="rd-split rd-split-h" id="rd-split-strip" role="separator" aria-orientation="horizontal" title="Kéo để đổi chiều cao dải góc nhìn, bấm đúp về mặc định" hidden></div>' +
      '<div class="rd-out-strip" id="rd-out-strip" hidden><span class="rd-label">Camera bay qua:</span><ol id="rd-out-timeline" class="rd-out-timeline" aria-label="Thứ tự góc nhìn của video"></ol></div>' +
      '</div>' +
      '<div class="rd-split rd-split-v" id="rd-split-side" role="separator" aria-orientation="vertical" title="Kéo để đổi độ rộng cột phải, bấm đúp về mặc định"></div>' +
      '<aside class="rd-side" id="rd-side" aria-label="Thuộc tính render">' +
      '<div class="tab-row" role="tablist" aria-label="Thuộc tính render">' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="false" id="rd-tab-out" data-tab="out" aria-controls="rd-out" hidden>Xuất ảnh</button>' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="true" id="rd-tab-env" data-tab="env" aria-controls="rd-pane-env">Môi trường</button>' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="false" id="rd-tab-post" data-tab="post" aria-controls="rd-pane-post">Hiệu ứng</button>' +
      '<button type="button" class="tab-btn" role="tab" aria-selected="false" id="rd-tab-props" data-tab="props" aria-controls="rd-pane-props" hidden>Thuộc tính</button>' +
      '</div>' +
      '<div class="rd-pane" id="rd-pane-env" role="tabpanel" aria-labelledby="rd-tab-env">' +
      '<div class="props-card"><span class="group-label">Mặt trời</span>' +
      '<div class="rd-row"><span class="rd-label">Ngày giờ</span><span class="rd-seg" role="group" aria-label="Ngày giờ của mặt trời">' +
      '<button type="button" id="rd-sun-follow" aria-pressed="true" title="Theo ngày giờ trong cửa sổ Shadows của SketchUp (đổi trong SketchUp thì khung render đổi theo)">Theo SketchUp</button>' +
      '<button type="button" id="rd-sun-custom" aria-pressed="false" title="Tự đặt ngày giờ cho khung render, không đổi Shadows của SketchUp">Tự chỉnh</button>' +
      '</span></div>' +
      envSlider('sun', 'month', 'Tháng', 'Tháng trong năm') + envSlider('sun', 'day', 'Ngày', 'Ngày trong tháng') +
      envSlider('sun', 'hour', 'Giờ', 'Giờ đồng hồ tại vị trí của model (múi giờ trong Geo-location)') +
      envSlider('sun', 'intensity', 'Độ sáng', 'Độ sáng của nắng (1 là mặc định)') +
      '<p id="rd-sun-info" class="rd-hint"></p>' +
      '<p id="rd-geo-info" class="rd-hint"></p>' +
      '</div>' +
      '<div class="props-card"><span class="group-label">Bầu trời</span>' +
      '<div class="rd-sky-modes" id="rd-sky-modes" role="group" aria-label="Bầu trời">' +
      VGDRenderEnv.SKY_MODES.map((m) => '<button type="button" data-sky="' + m + '" aria-pressed="false">' + VGDRenderEnv.SKY_LABELS[m] + '</button>').join('') +
      '</div>' +
      '<p id="rd-sky-hint" class="rd-hint"></p>' +
      envSlider('sky', 'strength', 'Độ sáng', 'Độ sáng của bầu trời: ánh sáng nền và phản chiếu (1 là mặc định)') +
      envSlider('sky', 'rotation', 'Xoay', 'Xoay ảnh HDRI quanh trục đứng', '°') +
      envSwitch('rd-sky-bg', 'Làm nền', 'Hiện bầu trời phía sau model (tắt: nền màu trơn, vẫn giữ ánh sáng của bầu trời)') +
      '<div class="rd-row"><span class="rd-label">Ảnh HDRI</span><span id="rd-hdri-name" class="rd-hdri-name">Chưa chọn</span>' +
      '<button type="button" class="rd-reset" id="rd-hdri-pick" title="Chọn file .hdr trên máy">Chọn file...</button>' +
      '<input type="file" id="rd-hdri-file" accept=".hdr" hidden></div>' +
      '<button type="button" class="rd-reset" id="rd-hdri-lib" title="Mở thư viện HDRI (Poly Haven, CC0)">Thư viện HDRI...</button>' +
      '</div>' +
      '<div class="props-card"><span class="group-label">Sương mù</span>' +
      envSwitch('rd-fog-on', 'Bật', 'Phủ sương theo khoảng cách tới máy ảnh') +
      envSlider('fog', 'distance', 'Tầm nhìn', 'Quá khoảng này vật gần như chìm hẳn trong sương', ' m') +
      '</div>' +
      '</div>' +
      '<div class="rd-pane" id="rd-pane-post" role="tabpanel" aria-labelledby="rd-tab-post" hidden>' +
      foldCard('exposure', 'Phơi sáng', null, null,
        slider('exposure', 'Phơi sáng', 0.1, ' EV', 'Sáng hơn (+) hoặc tối hơn (-) toàn khung, mỗi 1 EV gấp đôi độ sáng (chung với ô ở bảng Camera; khi Tự phơi sáng bật là bù thêm)', 'rd-post-exposure') +
        envSwitch('rd-autoexp-on', 'Tự phơi sáng', 'Tự chỉnh độ sáng theo cảnh như mắt người: chỗ tối sáng lên, chỗ chói dịu xuống. Ô Phơi sáng thành bù thêm. Khi xuất, cả ảnh và cả video dùng một mức')) +
      foldCard('grade', 'Chỉnh màu', null, null,
        envSlider('grade', 'contrast', 'Tương phản', 'Âm: dịu hơn; dương: sáng tối rõ hơn (0 là giữ nguyên)') +
        envSlider('grade', 'saturation', 'Bão hòa', 'Âm: nhạt màu, -1 là đen trắng; dương: màu đậm hơn') +
        envSlider('grade', 'highlights', 'Vùng sáng', 'Âm: kéo lại chi tiết chỗ cháy sáng; dương: chỗ sáng sáng hơn') +
        envSlider('grade', 'shadows', 'Vùng tối', 'Dương: chỗ tối tối sâu hơn; âm: thấy rõ chi tiết chỗ tối nhưng ngả xám') +
        envSlider('grade', 'kelvin', 'Cân bằng trắng', 'Độ K của ảnh: 6500 K là giữ nguyên; cao hơn thì ấm (ngả vàng), thấp hơn thì lạnh (ngả xanh)', ' K') +
        envSlider('grade', 'tint', 'Tint', 'Dương: ngả hồng tím; âm: ngả xanh lá') +
        envSlider('grade', 'sharpen', 'Độ nét', 'Làm nét thêm cạnh và vân vật liệu') +
        '<button type="button" id="rd-grade-reset" class="rd-reset" title="Đưa mọi thông số chỉnh màu về mặc định (6500 K, còn lại 0)">Về mặc định</button>') +
      foldCard('bloom', 'Tỏa sáng (bloom)', 'rd-bloom-on', 'Chỗ rất sáng (đèn, nắng chói, kính phản chiếu) tỏa quầng sáng ra xung quanh',
        envSlider('bloom', 'strength', 'Độ mạnh', 'Độ sáng của quầng tỏa') +
        envSlider('bloom', 'threshold', 'Ngưỡng', 'Chỉ chỗ sáng hơn ngưỡng này mới tỏa (thấp: tỏa nhiều chỗ)') +
        envSlider('bloom', 'radius', 'Độ lan', 'Quầng tỏa lan rộng hay gọn')) +
      foldCard('flare', 'Lóa ống kính', 'rd-flare-on', 'Quầng sáng và vòng mờ khi nhìn thấy mặt trời, như ảnh chụp ngược sáng',
        envSlider('flare', 'strength', 'Độ mạnh', 'Độ sáng của quầng và vòng lóa') +
        '<p class="rd-hint">Chỉ có khi bầu trời là Trời quang hoặc Chiều tà, mặt trời trong khung và không bị vật che.</p>') +
      foldCard('vignette', 'Tối viền (vignette)', 'rd-vignette-on', 'Bốn góc khung tối dần, mắt dồn vào giữa ảnh',
        envSlider('vignette', 'darkness', 'Độ tối', 'Độ tối ở các góc') +
        envSlider('vignette', 'offset', 'Độ lan', 'Vùng tối lan vào giữa nhiều hay ít')) +
      foldCard('chroma', 'Lệch màu viền', 'rd-chroma-on', 'Viền đỏ / xanh ở mép ảnh như ống kính thật (quang sai màu); giữa ảnh không đổi',
        envSlider('chroma', 'strength', 'Độ mạnh', 'Độ lệch màu ở mép ảnh')) +
      '<span class="rd-sec-title rd-post-adv">Nâng cao</span>' +
      foldCard('ao', 'Che khuất môi trường (AO)', 'rd-ao-on', 'Làm tối góc, khe, chỗ hai mặt gặp nhau cho khối rõ hơn',
        envSlider('ao', 'intensity', 'Độ đậm', 'Độ tối của góc và khe (0: không thấy)') +
        envSlider('ao', 'radius', 'Tầm', 'Khoảng xa nhất (m) mà một vật còn làm tối mặt bên cạnh', ' m')) +
      foldCard('bounce', 'Ánh sáng hắt trong phòng', 'rd-bounce-on', 'Tường, sàn được nắng hay đèn chiếu sáng hắt ánh sáng và màu sang vật xung quanh',
        envSlider('bounce', 'strength', 'Cường độ', 'Độ mạnh của ánh sáng hắt (1: như thật)') +
        '<p class="rd-hint">Chỉ chạy ở chất lượng Cao. Lấy theo cảnh nhìn từ chỗ máy ảnh, cập nhật khi máy ảnh dừng.</p>') +
      foldCard('ssr', 'Phản chiếu màn hình (SSR)', 'rd-ssr-on', 'Mặt bóng (sàn bóng, kính, kim loại) phản chiếu rõ những vật đang thấy trên màn hình',
        envSlider('ssr', 'opacity', 'Độ rõ', 'Phản chiếu rõ hay mờ') +
        envSlider('ssr', 'distance', 'Tầm', 'Khoảng xa nhất (m) còn thấy trong phản chiếu', ' m') +
        envSlider('ssr', 'thickness', 'Độ dày', 'Độ dày coi như vật chắn tia phản chiếu (m): lớn thì ít lỗ hổng, nhỏ thì sắc hơn', ' m') +
        '<p class="rd-hint">Chỉ mặt có độ nhám dưới 0,4 hoặc kim loại mới phản chiếu. Vật ngoài màn hình không có trong phản chiếu.</p>') +
      foldCard('smaa', 'Khử răng cưa cao (SMAA)', 'rd-smaa-on', 'Làm mịn thêm cạnh xiên, cạnh mảnh (SMAA) sau mọi hiệu ứng',
        '<p class="rd-hint">Làm mịn thêm cạnh xiên, cạnh mảnh (SMAA) sau mọi hiệu ứng.</p>') +
      '<p id="rd-post-hint" class="rd-hint"></p>' +
      '</div>' +
      '<div class="rd-pane" id="rd-pane-props" role="tabpanel" aria-labelledby="rd-tab-props" hidden>' +
      '<div id="rd-props-mat" class="rd-pane">' +
      '<div class="props-card"><span class="group-label">Vật liệu đang chọn</span>' +
      '<p id="rd-mat-hint" class="rd-hint">Bấm lên vật thể trong khung render (như ống hút màu) hoặc chọn trong danh sách bên dưới.</p>' +
      '<div id="rd-mat-edit" class="rd-mat-edit" hidden>' +
      '<div class="rd-mat-head"><span id="rd-mat-swatch" class="rd-swatch"></span><span id="rd-mat-name" class="rd-mat-name vgd-selectable"></span></div>' +
      '<label class="rd-row"><span class="rd-label">Mẫu vật liệu</span><select id="rd-mat-template" aria-label="Mẫu vật liệu"></select></label>' +
      '<div id="rd-mat-fields"></div>' +
      '<input type="file" id="rd-mat-files" accept="image/png,image/jpeg" multiple hidden>' +
      '<input type="file" id="rd-mat-file" accept="image/png,image/jpeg" hidden>' +
      '<button type="button" id="rd-mat-reset" class="rd-reset" title="Bỏ thiết lập của Render, vật liệu hiện như trong SketchUp. Ctrl+Z trong SketchUp để hoàn tác">Về như SketchUp</button>' +
      '<button type="button" id="rd-mat-writeback" class="rd-reset" title="Ghi màu và ảnh màu đang chỉnh vào chính vật liệu SketchUp (model SketchUp đổi theo). Ctrl+Z trong SketchUp để hoàn tác">Ghi vào vật liệu SketchUp</button>' +
      '</div>' +
      '</div>' +
      '<div class="props-card"><span class="group-label">Vật liệu trong model</span>' +
      '<ul id="rd-mat-list" class="rd-list" aria-label="Vật liệu trong model"></ul>' +
      '<p id="rd-mat-empty" class="rd-hint">Đang đọc danh sách...</p>' +
      '</div>' +
      '</div>' +
      '<div id="rd-props-light" class="rd-pane" hidden>' +
      '<div class="props-card" id="rd-light-edit" hidden><span class="group-label" id="rd-light-name"></span>' +
      envSwitch('rd-light-on', 'Bật', 'Bật / tắt đèn này trong khung render') +
      lightSlider('power', 'Công suất', 'Quang thông (lm): bóng đèn thường 800 lm', ' lm') +
      lightSlider('temperature', 'Nhiệt độ màu', 'Thấp: vàng ấm; 4000 K: trắng trung tính; cao: trắng xanh', ' K') +
      '<div id="rd-light-spot">' + lightSlider('angle', 'Góc chiếu', 'Góc của vệt sáng (cả hình nón)', '°') +
      lightSlider('softness', 'Độ mềm', 'Mép vệt sáng: 0 sắc, 1 mềm nhất') + '</div>' +
      '<div id="rd-light-rect">' + lightSlider('width', 'Rộng', 'Chiều rộng của mảng sáng (theo trục đỏ của đèn)', ' m') +
      lightSlider('height', 'Cao', 'Chiều cao của mảng sáng (theo trục xanh lá của đèn)', ' m') + '</div>' +
      '<div id="rd-light-strip">' + lightSlider('length', 'Dài', 'Chiều dài của dải sáng (theo trục đỏ của đèn)', ' m') + '</div>' +
      '<button type="button" id="rd-light-delete" class="rd-reset" title="Xóa đèn này khỏi model SketchUp (Ctrl+Z trong SketchUp để hoàn tác)">Xóa đèn</button>' +
      '</div>' +
      '</div>' +
      '<div id="rd-props-scatter" class="rd-pane" hidden>' +
      '<div class="props-card" id="rd-scatter-edit" hidden><span class="group-label" id="rd-scatter-name"></span>' +
      '<ul id="rd-scatter-items" class="rd-list" aria-label="Mô hình rải trong vùng"></ul>' +
      scatterSlider('density', 'Mật độ', 'Số mô hình trên mỗi m² mặt của vùng', ' /m²') +
      scatterSlider('scaleMin', 'Cỡ nhỏ nhất', 'Mỗi mô hình lấy cỡ ngẫu nhiên giữa nhỏ nhất và lớn nhất (% cỡ thật)', ' %') +
      scatterSlider('scaleMax', 'Cỡ lớn nhất', 'Mỗi mô hình lấy cỡ ngẫu nhiên giữa nhỏ nhất và lớn nhất (% cỡ thật)', ' %') +
      envSwitch('rd-scatter-rotate', 'Xoay ngẫu nhiên', 'Mỗi mô hình xoay một góc ngẫu nhiên quanh trục đứng') +
      '<div class="rd-row"><span class="rd-label">Kiểu rải</span><button type="button" id="rd-scatter-reseed" class="rd-reset" title="Rải lại ở chỗ khác (cùng mật độ)">Đổi kiểu rải</button></div>' +
      '<p id="rd-scatter-info" class="rd-hint"></p>' +
      '<button type="button" id="rd-scatter-delete" class="rd-reset" title="Bỏ vùng rải (giữ nguyên nhóm và mặt trong SketchUp)">Bỏ vùng rải</button>' +
      '</div>' +
      '</div>' +
      '<div id="rd-props-object" class="rd-pane" hidden>' +
      '<div class="props-card"><span class="group-label">Đối tượng đang chọn</span>' +
      '<p id="rd-obj-hint" class="rd-hint">Bấm lên một nhóm hoặc component trong khung render. Ctrl + bấm để chọn thêm, Shift + bấm để thêm / bớt, Ctrl + Shift + bấm để bớt. Mặt nằm thẳng trong model (không thuộc nhóm) không chọn được.</p>' +
      '<p id="rd-obj-count" class="rd-hint" hidden></p>' +
      '<div id="rd-obj-edit" hidden>' +
      '<div class="rd-mat-head"><span id="rd-obj-name" class="rd-mat-name vgd-selectable"></span></div>' +
      '<dl id="rd-obj-info" class="rd-obj-info"></dl>' +
      '<button type="button" id="rd-obj-select" class="rd-reset" title="Chọn đúng các đối tượng đang chọn ở đây trong SketchUp (như bấm chọn trong SketchUp)">Chọn trong SketchUp</button>' +
      '</div>' +
      '<p id="rd-obj-msg" class="rd-hint" hidden></p>' +
      '</div>' +
      '</div>' +
      '</div>' +
      '<section class="rd-out rd-pane" id="rd-out" role="tabpanel" aria-labelledby="rd-tab-out" aria-label="Xuất" hidden>' +
      '<div class="rd-out-cards">' +
      '<div class="props-card" id="rd-out-card-image"><span class="group-label">Ảnh</span>' +
      outSelect('size', 'Cỡ ảnh', 'Cạnh dài của ảnh', VGDRenderOutput.SIZES.map((s) => [s.id, s.label + ' (' + s.long + ')'])) +
      outSelect('aspect', 'Tỉ lệ khung', 'Theo khung: đúng như khung đang xem; tỉ lệ khác thì khung ảnh rộng / hẹp hơn khung xem',
        VGDRenderOutput.ASPECTS.map((a) => [a.id, a.label])) +
      '<p id="rd-out-aspect-for" class="rd-hint"></p>' +
      '<button type="button" id="rd-out-aspect-clear" class="rd-out-shot" title="Bỏ chọn góc nhìn: Tỉ lệ đổi về tỉ lệ chung" hidden>Bỏ chọn góc nhìn</button>' +
      outSelect('samples', 'Khử răng cưa', 'Vẽ nhiều khung lệch nhau chút ít rồi cộng trung bình: cạnh mịn hơn, bóng nắng mềm như thật, lâu hơn',
        VGDRenderOutput.SAMPLES.map((n) => [String(n), n === 1 ? '1 khung (như khung xem)' : n + ' khung cộng dồn'])) +
      outSelect('engine', 'Cách vẽ', 'Thường: như khung xem, nhanh. Path tracing: dò tia sáng dội nhiều lần như thật (bóng, phản chiếu, ánh sáng hắt), ' +
        'chậm, đẹp nhất; không kèm hậu kỳ (AO, tỏa sáng, DOF...), Hủy được giữa chừng', [['raster', 'Thường (nhanh)'], ['path', 'Path tracing (chậm, đẹp nhất)']]) +
      outSelect('spp', 'Số mẫu', 'Path tracing: mỗi điểm ảnh dò bao nhiêu lần; nhiều thì ít hạt hơn nhưng lâu hơn. ' +
        'Khi bật Dừng sớm, đây là số mẫu tối đa',
        VGDRenderOutput.SPP.map((n) => [String(n), n + ' mẫu mỗi điểm ảnh'])) +
      outSelect('denoise', 'Khử nhiễu', 'Path tracing: làm mịn hạt nhiễu sau khi dò, giữ cạnh vật theo hướng mặt và độ sâu; ' +
        'Nhẹ giữ chi tiết, Mạnh mịn hơn với ít mẫu (thêm vài giây với ảnh lớn)', [['off', 'Tắt'], ['low', 'Nhẹ'], ['high', 'Mạnh']]) +
      outSelect('adaptive', 'Dừng sớm', 'Path tracing: chia ảnh thành ô 256 điểm, đo độ hạt từng ô ở 8, 16, 32... mẫu; ô nào đã đủ mịn thì thôi ' +
        'dò thêm (trời, tường trơn xong sớm, góc tối dò tới số mẫu tối đa). Mịn vừa nhanh nhất, Rất mịn kỹ nhất; Tắt thì ô nào cũng dò đủ số mẫu',
        [['off', 'Tắt (dò đủ số mẫu)'], ['normal', 'Khi mịn vừa (nhanh)'], ['fine', 'Khi mịn'], ['ultra', 'Khi rất mịn']]) +
      outSelect('format', 'Định dạng', 'PNG giữ nguyên chất lượng; JPG nhẹ hơn', [['png', 'PNG'], ['jpg', 'JPG']]) +
      '<p id="rd-out-info" class="rd-hint"></p>' +
      '<button type="button" id="rd-out-image" class="rd-reset" title="Chọn nơi lưu rồi vẽ ảnh theo góc đang xem">Xuất ảnh...</button>' +
      '<button type="button" id="rd-out-image-q" class="rd-reset" title="Chọn nơi lưu, giữ góc đang xem và thiết lập này để xuất sau trong Hàng chờ">Thêm vào hàng chờ...</button>' +
      '</div>' +
      '<div class="props-card" id="rd-out-card-channels"><span class="group-label">Ảnh kênh (để hậu kỳ)</span>' +
      VGDRenderOutput.CHANNELS.map((c) => envSwitch('rd-out-ch-' + c.id, c.label, c.tip)).join('') +
      '<p class="rd-hint">Lưu PNG cạnh ảnh chính, cùng cỡ, tên thêm đuôi (-do-sau, -vat-lieu, -doi-tuong, -ao).</p>' +
      '</div>' +
      '<div class="props-card" id="rd-out-card-pano"><span class="group-label">Ảnh 360°</span>' +
      '<p id="rd-out-pinfo" class="rd-hint"></p>' +
      '<button type="button" id="rd-out-pano" class="rd-reset" title="Ảnh toàn cảnh quanh vị trí máy ảnh, cỡ và định dạng theo bảng Ảnh">Xuất ảnh 360°...</button>' +
      '<button type="button" id="rd-out-pano-q" class="rd-reset" title="Chọn nơi lưu, giữ vị trí máy ảnh và thiết lập này để xuất sau trong Hàng chờ">Thêm vào hàng chờ...</button>' +
      '</div>' +
      '<div class="props-card" id="rd-out-card-video"><span class="group-label">Video MP4</span>' +
      outSelect('source', 'Bay qua', 'Camera bay lần lượt qua các góc này theo thứ tự ở cột trái (Góc nhìn)',
        [['saved', 'Góc nhìn đã lưu'], ['pages', 'Scene SketchUp']]) +
      outSelect('vsize', 'Cỡ video', 'Cạnh dài của video; tỉ lệ theo mục Tỉ lệ khung của bảng Ảnh', VGDRenderOutput.VIDEO_SIZES.map((v) => [v.id, v.label])) +
      outSelect('fps', 'Khung / giây', 'Số khung mỗi giây', VGDRenderOutput.FPS.map((n) => [String(n), String(n)])) +
      outSelect('seconds', 'Giây mỗi đoạn', 'Thời gian bay từ một góc tới góc kế', VGDRenderOutput.SECONDS.map((n) => [String(n), n + ' giây'])) +
      '<p id="rd-out-vinfo" class="rd-hint"></p>' +
      '<button type="button" id="rd-out-video" class="rd-reset" title="Chọn nơi lưu rồi dựng video từng khung (khử răng cưa theo mục ở trên)">Xuất video MP4...</button>' +
      '<button type="button" id="rd-out-video-q" class="rd-reset" title="Chọn nơi lưu, giữ các góc bay qua và thiết lập này để xuất sau trong Hàng chờ">Thêm vào hàng chờ...</button>' +
      '</div>' +
      '<div class="props-card" id="rd-out-run" hidden><span class="group-label">Đang xuất</span>' +
      '<p id="rd-out-progress" class="rd-hint" role="status"></p>' +
      '<progress id="rd-out-bar" class="rd-out-bar" max="1" value="0" hidden></progress>' +
      '<p id="rd-out-time" class="rd-hint"></p>' +
      '<button type="button" id="rd-out-cancel" class="rd-reset">Hủy</button>' +
      '</div>' +
      '</div>' +
      '<p id="rd-out-hint" class="rd-hint">Ảnh lớn được vẽ từng mảnh rồi ghép lại, nên khung xem đứng yên trong lúc xuất.</p>' +
      '</section>' +
      '</aside>' +
      '</div>';
    container.appendChild(stage);
    ['render-canvas', 'render-loading', 'render-loading-text', 'render-loading-bar', 'render-loading-time', 'render-loading-cancel', 'render-reload', 'render-stats', 'render-msg', 'render-live', 'render-viewsync', 'render-sync',
      'rd-view', 'rd-side', 'rd-left', 'rd-lib', 'rd-out', 'rd-tab-out', 'rd-split-left', 'rd-split-side', 'rd-split-bar', 'rd-split-strip', 'rd-split-lib', 'rd-ov-left', 'rd-ov-right', 'rd-menu', 'rd-menu-btn', 'rd-stats-btn', 'rd-side-btn', 'rd-left-btn', 'rd-ov-btn', 'rd-lib-btn', 'rd-lib-close',
      'rd-mode-image', 'rd-mode-video', 'rd-pick-mat', 'rd-pick-model', 'rd-pop-camera', 'rd-pop-display', 'rd-pop-nav', 'rd-hdri-lib',
      'rd-mode-pano', 'rd-ltab-views', 'rd-ltab-objects', 'rd-scene-set', 'rd-scene-set-btn', 'rd-keyhint', 'rd-hint-btn',
      'rd-tab-props', 'rd-pane-props', 'rd-props-mat', 'rd-props-light', 'rd-props-scatter', 'rd-props-object', 'rd-obj-hint', 'rd-obj-edit', 'rd-obj-name', 'rd-obj-info',
      'rd-obj-select', 'rd-obj-msg', 'rd-obj-count', 'rd-pane-objects', 'rd-out-strip', 'rd-out-timeline',
      'rd-out-card-image', 'rd-out-card-channels', 'rd-out-card-pano', 'rd-out-card-video', 'rd-libcat-mats', 'rd-libcat-hdri',
      'rd-libcat-assets', 'rd-libpane-mats', 'rd-libpane-hdri', 'rd-libpane-assets', 'rd-nav-free', 'rd-nav-walk', 'rd-nav-back', 'rd-nav-lock', 'rd-lock-badge', 'rd-mm-num', 'rd-level-num', 'rd-persp', 'rd-twopoint', 'rd-speed-badge',
      'rd-pane-views', 'rd-view-add', 'rd-saved', 'rd-saved-empty', 'rd-pages', 'rd-look-separate', 'rd-view-fly',
      'rd-pages-empty', 'rd-mat-hint', 'rd-mat-edit', 'rd-mat-swatch', 'rd-mat-name', 'rd-mat-template',
      'rd-mat-fields', 'rd-mat-reset', 'rd-mat-writeback', 'rd-mat-list', 'rd-mat-empty', 'rd-mat-files', 'rd-mat-file',
      'rd-lib-source', 'rd-lib-q', 'rd-lib-search', 'rd-lib-list', 'rd-lib-more', 'rd-lib-status', 'rd-lib-fav', 'rd-hdri-fav', 'rd-asset-fav',
      'rd-tab-env', 'rd-pane-env', 'rd-sun-follow', 'rd-sun-custom', 'rd-sun-info', 'rd-geo-info', 'rd-sky-modes', 'rd-sky-hint', 'rd-sky-bg',
      'rd-hdri-name', 'rd-hdri-pick', 'rd-hdri-file', 'rd-hdri-q', 'rd-hdri-search', 'rd-hdri-list', 'rd-hdri-more', 'rd-hdri-status',
      'rd-fog-on', 'rd-light-add', 'rd-light-hint', 'rd-light-list', 'rd-light-empty', 'rd-light-edit',
      'rd-light-name', 'rd-light-on', 'rd-light-tool', 'rd-light-spot', 'rd-light-rect', 'rd-light-strip', 'rd-light-delete',
      'rd-tab-post', 'rd-pane-post', 'rd-autoexp-on', 'rd-flare-on', 'rd-chroma-on', 'rd-ao-on', 'rd-bounce-on', 'rd-bloom-on', 'rd-ssr-on', 'rd-smaa-on', 'rd-post-hint',
      'rd-dof-on', 'rd-dof-center', 'rd-vignette-on', 'rd-grade-reset',
      'rd-out-size', 'rd-out-aspect', 'rd-out-aspect-for', 'rd-out-aspect-clear', 'rd-frame', 'rd-out-samples', 'rd-out-engine', 'rd-out-spp', 'rd-out-denoise', 'rd-out-adaptive', 'rd-out-format', 'rd-out-info', 'rd-out-image',
      'rd-out-run', 'rd-out-progress', 'rd-out-bar', 'rd-out-time', 'rd-out-cancel', 'rd-out-hint', 'rd-out-source', 'rd-out-vsize', 'rd-out-fps',
      'rd-out-seconds', 'rd-out-vinfo', 'rd-out-video', 'rd-out-pinfo', 'rd-out-pano', 'rd-out-image-q', 'rd-out-pano-q', 'rd-out-video-q',
      'rd-queue-btn', 'rd-queue', 'rd-queue-close', 'rd-queue-list', 'rd-queue-empty', 'rd-queue-status', 'rd-queue-run', 'rd-queue-stop', 'rd-queue-clear', 'rd-asset-q', 'rd-asset-search', 'rd-asset-list',
      'rd-asset-more', 'rd-asset-status', 'rd-scatter-add', 'rd-scatter-list', 'rd-scatter-empty', 'rd-scatter-edit', 'rd-scatter-name',
      'rd-scatter-items', 'rd-scatter-rotate', 'rd-scatter-reseed', 'rd-scatter-info', 'rd-scatter-delete'].concat(VGDRenderOutput.CHANNELS.map((c) => 'rd-out-ch-' + c.id))
      .concat(...FOLDS.map((g) => ['rd-fold-' + g, 'rd-fold-body-' + g])).forEach((id) => { el[id] = stage.querySelector('#' + id); });

    shadowFit.patched = patchShadowChunk();
    renderer = new THREE.WebGLRenderer({ canvas: el['render-canvas'], antialias: true });
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.0;
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFShadowMap;

    scene = new THREE.Scene();
    // Khung sơ đồ tắt ColorManagement (giữ màu như three.js r150), nên màu hex ở đây phải tự đổi sang tuyến tính.
    scene.background = new THREE.Color(BACKGROUND).convertSRGBToLinear();
    pmrem = new THREE.PMREMGenerator(renderer);
    studioMap = pmrem.fromScene(new THREE.RoomEnvironment(), 0.04).texture;
    scene.environment = studioMap;
    scene.environmentIntensity = 0.5;
    hemi = new THREE.HemisphereLight(new THREE.Color(0xe8f0ff).convertSRGBToLinear(), new THREE.Color(0x8a7f72).convertSRGBToLinear(), 0.8);
    sun = new THREE.DirectionalLight(0xffffff, 2.5);
    sun.castShadow = true;
    sun.shadow.mapSize.set(4096, 4096);
    sun.shadow.bias = -0.0003;
    sun.shadow.normalBias = 0.02;
    sun.shadow.radius = 2;
    scene.add(hemi, sun, sun.target);
    applyQuality(readQuality());
    applyEnv();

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
    shownSpeed = nav.state.speed;

    stage.querySelector('#render-refresh').addEventListener('click', refresh);
    el['render-loading-cancel'].addEventListener('click', cancelRead);
    el['render-reload'].addEventListener('click', refresh);
    stage.querySelector('#render-fit').addEventListener('click', () => { pushBack(); fitView(); });
    stage.querySelector('#render-sketchup').addEventListener('click', () => {
      if (!sketchupCamera) return;
      pushBack();
      applySketchupCamera();
    });
    el['render-live'].addEventListener('click', () => { if (hooks.setLive) hooks.setLive(!sync.live); });
    el['render-viewsync'].addEventListener('click', () => { if (hooks.setViewSync) hooks.setViewSync(!sync.view); });
    el['render-live'].setAttribute('aria-pressed', sync.live ? 'true' : 'false');
    el['render-viewsync'].setAttribute('aria-pressed', sync.view ? 'true' : 'false');
    el['rd-nav-free'].addEventListener('click', () => nav.setMode('free'));
    el['rd-nav-walk'].addEventListener('click', () => nav.setMode('walk'));
    el['rd-nav-back'].addEventListener('click', backView);
    el['rd-nav-lock'].addEventListener('click', () => setNavLock(!nav.locked()));
    const numEnter = (input, commit) => {
      input.addEventListener('change', commit);
      input.addEventListener('keydown', (event) => { if (event.key === 'Enter') input.blur(); });
    };
    numEnter(el['rd-mm-num'], () => { if (!setFocal(el['rd-mm-num'].value)) syncPanel(); });
    numEnter(el['rd-level-num'], () => { if (!setEyeLevel(el['rd-level-num'].value)) syncLevel(); });
    el['rd-persp'].addEventListener('click', () => nav.setTwoPoint(false));
    el['rd-twopoint'].addEventListener('click', () => nav.setTwoPoint(true));
    ['stats', 'side', 'left', 'ov', 'hint'].forEach((name) => {
      const btn = el['rd-' + name + '-btn'];
      btn.addEventListener('click', () => setPanel(name, btn.getAttribute('aria-pressed') !== 'true'));
    });
    el['rd-menu-btn'].addEventListener('click', () => setPop(openPop === 'menu' ? null : 'menu'));
    stage.querySelectorAll('.rd-ov-btn').forEach((btn) => btn.addEventListener('click', () => setPop(openPop === btn.dataset.pop ? null : btn.dataset.pop)));
    // Bấm ra ngoài menu / bảng nổi thì đóng nó (như D5).
    document.addEventListener('pointerdown', (event) => {
      if (openPop && !event.target.closest('.rd-pop-wrap')) setPop(null);
    }, true);
    el['rd-lib-btn'].addEventListener('click', () => setLib(libOpen() ? null : libCat));
    el['rd-lib-close'].addEventListener('click', () => setLib(null));
    stage.querySelectorAll('.rd-lib-cats button').forEach((btn) => btn.addEventListener('click', () => setLib(btn.dataset.lib)));
    el['rd-hdri-lib'].addEventListener('click', () => setLib('hdri'));
    OUT_MODES.forEach((mode) => el['rd-mode-' + mode].addEventListener('click', () => setOutMode(outMode === mode ? null : mode)));
    // Chế độ 360° chỉ dùng Cỡ ảnh và Định dạng của thẻ Ảnh: các hàng còn lại ẩn đi (rd-not-pano).
    ['aspect', 'samples', 'engine', 'spp', 'denoise', 'adaptive'].forEach((key) => el['rd-out-' + key].closest('.rd-row').classList.add('rd-not-pano'));
    ['rd-out-aspect-for', 'rd-out-aspect-clear', 'rd-out-info', 'rd-out-image', 'rd-out-image-q'].forEach((id) => el[id].classList.add('rd-not-pano'));
    ['views', 'objects'].forEach((name) => el['rd-ltab-' + name].addEventListener('click', () => setLeftTab(name)));
    el['rd-scene-set-btn'].addEventListener('click', () => {
      const open = el['rd-scene-set'].hidden;
      el['rd-scene-set'].hidden = !open;
      el['rd-scene-set-btn'].setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    stage.querySelectorAll('.rd-fold-btn').forEach((b) => b.addEventListener('click', () => {
      folds[b.dataset.fold] = !foldOpen(b.dataset.fold);
      saveFolds();
      syncFolds();
    }));
    // Bấm công tắc trên tiêu đề nhóm: nhóm theo công tắc (bật thì mở, tắt thì gập), pha bắt chạy trước changeEnv.
    el['rd-pane-post'].addEventListener('click', (event) => {
      const sw = event.target.closest('.rd-fold-head .vgd-switch');
      if (!sw) return;
      delete folds[sw.closest('.rd-fold').id.slice('rd-card-'.length)];
      saveFolds();
    }, true);
    el['rd-pick-mat'].addEventListener('click', () => setPick('mat'));
    el['rd-pick-model'].addEventListener('click', () => setPick('model'));
    el['rd-obj-select'].addEventListener('click', () => {
      if (picked.pid === null || !hooks.objectSelect) return;
      picked.note = '';
      hooks.objectSelect({ pid: picked.pid, pids: picked.list.slice() });
    });
    el['rd-tab-props'].addEventListener('click', () => setTab('props'));
    el['rd-tab-out'].addEventListener('click', () => setTab('out'));
    el['rd-pane-out'] = el['rd-out']; // tab Xuất (từ 0.20.0-beta.55) là bảng xuất
    bindSplit('rd-split-left', 'left', 'x', 1);
    bindSplit('rd-split-side', 'side', 'x', -1);
    bindSplit('rd-split-bar', 'bar', 'y', 1);
    bindSplit('rd-split-strip', 'strip', 'y', -1);
    bindSplit('rd-split-lib', 'lib', 'x', 1);
    stage.querySelectorAll('#rd-quality button').forEach((btn) => btn.addEventListener('click', () => applyQuality(btn.dataset.quality)));
    el['rd-view-add'].addEventListener('click', addView);
    el['rd-look-separate'].addEventListener('click', () => setSceneMode(views.mode === 'separate' ? 'all' : 'separate'));
    el['rd-view-fly'].addEventListener('click', () => {
      views.flyOn = !views.flyOn;
      writeJson(FLY_KEY, views.flyOn ? 1 : 0);
      if (!views.flyOn) stopFly();
      renderViews();
    });
    views.flyOn = readJson(FLY_KEY) !== 0;
    el['rd-view-fly'].setAttribute('aria-checked', views.flyOn ? 'true' : 'false');
    el['rd-look-separate'].setAttribute('aria-checked', separate() ? 'true' : 'false');
    // Bay chuyển cảnh dừng khi người dùng tự điều khiển (chuột, lăn); phím đi xét trong stepFly.
    el['render-canvas'].addEventListener('pointerdown', stopFly, true);
    el['render-canvas'].addEventListener('wheel', stopFly, { capture: true, passive: true });
    el['rd-tab-env'].addEventListener('click', () => setTab('env'));
    el['rd-sun-follow'].addEventListener('click', () => changeSun('follow', true, true));
    el['rd-sun-custom'].addEventListener('click', () => changeSun('follow', false, true));
    stage.querySelectorAll(ENV_INPUTS).forEach((input) => {
      const key = input.dataset.env;
      const group = input.dataset.group;
      const commit = (done) => {
        const value = key === 'hour' && input.type !== 'range' ? VGDRenderEnv.parseHour(input.value) :
          Number(String(input.value).replace(',', '.'));
        if (!isFinite(value)) renderEnv();
        else if (group === 'sun') changeSun(key, value, done);
        else changeEnv(group, key, value, done);
      };
      input.addEventListener(input.type === 'range' ? 'input' : 'change', () => commit(input.type !== 'range'));
      if (input.type === 'range') input.addEventListener('change', () => commit(true));
      else input.addEventListener('keydown', (event) => { if (event.key === 'Enter') input.blur(); });
    });
    el['rd-sky-modes'].querySelectorAll('button').forEach((button) => button.addEventListener('click', () => chooseSky(button.dataset.sky)));
    el['rd-sky-bg'].addEventListener('click', () => changeEnv('sky', 'background', el['rd-sky-bg'].getAttribute('aria-checked') !== 'true', true));
    el['rd-fog-on'].addEventListener('click', () => changeEnv('fog', 'on', el['rd-fog-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-hdri-pick'].addEventListener('click', () => el['rd-hdri-file'].click());
    el['rd-hdri-file'].addEventListener('change', () => {
      const file = el['rd-hdri-file'].files[0];
      el['rd-hdri-file'].value = '';
      if (file) readHdriFile(file);
    });
    el['rd-asset-search'].addEventListener('click', () => assetSearch(0));
    el['rd-asset-q'].addEventListener('keydown', (event) => { if (event.key === 'Enter') assetSearch(0); });
    el['rd-asset-more'].addEventListener('click', () => assetSearch(assets.page + 1));
    el['rd-scatter-add'].addEventListener('click', () => {
      if (hooks.addScatter) hooks.addScatter(VGDRenderScatter.defaults());
    });
    el['rd-scatter-delete'].addEventListener('click', () => {
      if (!scatter.selected || !hooks.deleteScatter) return;
      hooks.deleteScatter(scatter.selected);
      scatter.selected = null;
      renderAssets();
    });
    el['rd-scatter-rotate'].addEventListener('click', () => changeScatter('rotate', el['rd-scatter-rotate'].getAttribute('aria-checked') !== 'true', true));
    el['rd-scatter-reseed'].addEventListener('click', () => {
      const entry = scatterEntry(scatter.selected);
      if (entry) changeScatter('seed', scatterSettings(entry).seed % VGDRenderScatter.FIELDS.seed[1] + 1, true);
    });
    stage.querySelectorAll('#rd-scatter-edit input[data-scatter]').forEach((input) => {
      const key = input.dataset.scatter;
      const commit = (done) => {
        const value = Number(String(input.value).replace(',', '.'));
        if (!isFinite(value)) renderAssets();
        else changeScatter(key, value, done);
      };
      input.addEventListener(input.type === 'range' ? 'input' : 'change', () => commit(input.type !== 'range'));
      if (input.type === 'range') input.addEventListener('change', () => commit(true));
      else input.addEventListener('keydown', (event) => { if (event.key === 'Enter') input.blur(); });
    });
    // Kéo một mô hình từ danh sách thả vào khung: đặt tại điểm thả (tải xong mới đặt).
    el['render-canvas'].addEventListener('dragover', (event) => {
      if (!assets.dragging) return;
      event.preventDefault();
      if (event.dataTransfer) event.dataTransfer.dropEffect = 'copy';
    });
    el['render-canvas'].addEventListener('drop', (event) => {
      const item = assets.dragging;
      assets.dragging = null;
      if (!item) return;
      event.preventDefault();
      assets.drop = { id: item.id, x: event.clientX, y: event.clientY };
      assets.placing = null;
      requestAsset(item.id, item.name);
      if (assets.loaded[item.id] && assets.loaded[item.id].template) placeDropped();
      renderAssets();
    });
    el['rd-tab-post'].addEventListener('click', () => setTab('post'));
    OUT_SELECTS.forEach((key) => {
      el['rd-out-' + key].addEventListener('change', () => {
        if (key === 'aspect' && activeView()) { // đang chọn góc nhìn: tỉ lệ lưu theo góc nhìn đó (như D5)
          setActiveAspect(el['rd-out-aspect'].value);
          return;
        }
        const next = outSettings();
        next[key] = OUT_NUMBERS.indexOf(key) >= 0 ? Number(el['rd-out-' + key].value) : el['rd-out-' + key].value;
        writeJson(OUT_KEY, VGDRenderOutput.normalize(next));
        renderOut();
        if (key === 'engine') { // chọn Path tracing: dựng sẵn cảnh phụ để lần xuất đầu khỏi chờ; về Thường thì thả
          if (next.engine === 'path') scheduleWarmPath();
          else releasePath();
        }
      });
    });
    VGDRenderOutput.CHANNELS.forEach((c) => {
      el['rd-out-ch-' + c.id].addEventListener('click', () => {
        const next = outSettings();
        const on = next.channels.indexOf(c.id) >= 0;
        next.channels = on ? next.channels.filter((id) => id !== c.id) : next.channels.concat(c.id);
        writeJson(OUT_KEY, VGDRenderOutput.normalize(next));
        renderOut();
      });
    });
    el['rd-out-aspect-clear'].addEventListener('click', () => {
      views.active = null;
      renderViews();
      renderOut();
    });
    el['rd-out-image'].addEventListener('click', () => startImage(null));
    el['rd-out-video'].addEventListener('click', () => startVideo(null));
    el['rd-out-pano'].addEventListener('click', () => startPanorama(null));
    el['rd-out-image-q'].addEventListener('click', () => addToQueue('image'));
    el['rd-out-pano-q'].addEventListener('click', () => addToQueue('panorama'));
    el['rd-out-video-q'].addEventListener('click', () => addToQueue('video'));
    el['rd-queue-btn'].addEventListener('click', () => setQueueOpen(el['rd-queue'].hidden));
    el['rd-queue-close'].addEventListener('click', () => setQueueOpen(false));
    el['rd-queue-run'].addEventListener('click', runQueue);
    el['rd-queue-stop'].addEventListener('click', () => {
      if (out.job && out.job.item) cancelOut('Đã dừng hàng chờ.');
      else stopQueue();
    });
    el['rd-queue-clear'].addEventListener('click', () => {
      queue.items = queue.items.filter((item) => item.status === 'wait' || item.status === 'run');
      renderQueue();
    });
    el['rd-out-cancel'].addEventListener('click', () => cancelOut('Đã hủy xuất.'));
    el['rd-ao-on'].addEventListener('click', () => changeEnv('ao', 'on', el['rd-ao-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-bounce-on'].addEventListener('click', () => changeEnv('bounce', 'on', el['rd-bounce-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-bloom-on'].addEventListener('click', () => changeEnv('bloom', 'on', el['rd-bloom-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-ssr-on'].addEventListener('click', () => changeEnv('ssr', 'on', el['rd-ssr-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-smaa-on'].addEventListener('click', () => changeEnv('smaa', 'on', el['rd-smaa-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-dof-on'].addEventListener('click', () => changeEnv('dof', 'on', el['rd-dof-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-vignette-on'].addEventListener('click', () => changeEnv('vignette', 'on', el['rd-vignette-on'].getAttribute('aria-checked') !== 'true', true));
    ['autoexp', 'flare', 'chroma'].forEach((group) => {
      el['rd-' + group + '-on'].addEventListener('click', () => changeEnv(group, 'on', el['rd-' + group + '-on'].getAttribute('aria-checked') !== 'true', true));
    });
    el['rd-dof-center'].addEventListener('click', focusCenter);
    el['rd-grade-reset'].addEventListener('click', () => {
      const next = envSettings();
      next.grade = {};
      commitEnv(next, true);
    });
    el['rd-light-add'].querySelectorAll('button').forEach((b) => b.addEventListener('click', () => {
      lights.placing = lights.placing === b.dataset.lightAdd ? null : b.dataset.lightAdd;
      lights.lastType = b.dataset.lightAdd;
      renderLights();
    }));
    el['rd-light-tool'].addEventListener('click', () => {
      if (hooks.lightTool) hooks.lightTool(lights.lastType);
      lights.placing = null;
      renderLights();
    });
    el['rd-light-on'].addEventListener('click', () => changeLight('on', el['rd-light-on'].getAttribute('aria-checked') !== 'true', true));
    el['rd-light-delete'].addEventListener('click', () => {
      if (!lights.selected || !hooks.deleteLight) return;
      hooks.deleteLight(lights.selected);
      lights.selected = null;
      renderLights();
    });
    stage.querySelectorAll('#rd-props-light input[data-light]').forEach((input) => {
      const key = input.dataset.light;
      const commit = (done) => {
        const value = Number(String(input.value).replace(',', '.'));
        if (!isFinite(value)) renderLights();
        else changeLight(key, value, done);
      };
      input.addEventListener(input.type === 'range' ? 'input' : 'change', () => commit(input.type !== 'range'));
      if (input.type === 'range') input.addEventListener('change', () => commit(true));
      else input.addEventListener('keydown', (event) => { if (event.key === 'Enter') input.blur(); });
    });
    // Pha bắt trên window: dialog.js chặn phím trước document khi đang ở Render.
    window.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && lights.placing) {
        lights.placing = null;
        renderLights();
      }
      if (event.key === 'Escape' && assets.placing) {
        assets.placing = null;
        renderAssets();
      }
    }, true);
    el['rd-hdri-search'].addEventListener('click', () => hdriSearch(0));
    el['rd-hdri-q'].addEventListener('keydown', (event) => { if (event.key === 'Enter') hdriSearch(0); });
    el['rd-hdri-more'].addEventListener('click', () => hdriSearch(hdriLib.page + 1));
    el['rd-mat-template'].replaceChildren(...[['', 'Theo SketchUp (chưa chỉnh)']].concat(VGDRenderMaterials.TEMPLATE_IDS.map((id) => [id, VGDRenderMaterials.label(id)])).map((pair) => {
      const option = document.createElement('option');
      option.value = pair[0];
      option.textContent = pair[1];
      return option;
    }));
    el['rd-mat-template'].addEventListener('change', () => chooseTemplate(el['rd-mat-template'].value));
    el['rd-mat-reset'].addEventListener('click', () => { if (mats.selected) commitMaterial(mats.selected, null); });
    el['rd-mat-writeback'].addEventListener('click', () => {
      if (!mats.selected || !canWriteBack(mats.selected) || !hooks.writebackMaterial) return;
      mats.seq += 1;
      hooks.writebackMaterial(mats.selected, mats.seq);
      setMsg('Đang ghi vào vật liệu SketchUp...', false);
    });
    el['rd-lib-search'].addEventListener('click', () => librarySearch(0));
    el['rd-lib-q'].addEventListener('keydown', (event) => { if (event.key === 'Enter') librarySearch(0); });
    el['rd-lib-source'].addEventListener('change', () => librarySearch(0));
    el['rd-lib-more'].addEventListener('click', () => librarySearch(lib.page + 1));
    el['rd-lib-fav'].addEventListener('click', () => setFavOnly('mats'));
    el['rd-hdri-fav'].addEventListener('click', () => setFavOnly('hdri'));
    el['rd-asset-fav'].addEventListener('click', () => setFavOnly('assets'));
    el['rd-mat-files'].addEventListener('change', () => {
      const files = Array.prototype.slice.call(el['rd-mat-files'].files || []);
      el['rd-mat-files'].value = '';
      if (files.length) addMapFiles(files, null);
    });
    el['rd-mat-file'].addEventListener('change', () => {
      const file = el['rd-mat-file'].files && el['rd-mat-file'].files[0];
      el['rd-mat-file'].value = '';
      if (file && el['rd-mat-file'].dataset.slot) addMapFiles([file], el['rd-mat-file'].dataset.slot);
    });
    // Bấm chuột trái (không kéo) lên khung: chọn vật liệu dưới con trỏ. Kéo chuột trái, giữ con lăn, chuột phải để điều
    // hướng (render_camera.js). Bấm đúp: phóng tới đối tượng dưới con trỏ (như D5).
    el['render-canvas'].addEventListener('dblclick', (event) => {
      if (event.button !== 0 || lights.placing || assets.placing) return;
      focusObjectAt(event.clientX, event.clientY);
    });
    el['render-canvas'].addEventListener('pointerdown', (event) => {
      pickStart = event.button === 0 ? { x: event.clientX, y: event.clientY } : null;
    });
    el['render-canvas'].addEventListener('pointerup', (event) => {
      if (event.button !== 0 || !pickStart) return;
      const moved = Math.hypot(event.clientX - pickStart.x, event.clientY - pickStart.y);
      pickStart = null;
      if (moved >= 5) return;
      if (lights.placing) placeLightAt(event.clientX, event.clientY);
      else if (assets.placing) placeAssetAt(event.clientX, event.clientY, assets.placing);
      else if (pickMode === 'model') pickModelAt(event.clientX, event.clientY, event);
      else pickMaterialAt(event.clientX, event.clientY);
    });
    stage.querySelector('#rd-reset').addEventListener('click', () => {
      const d = VGDRenderCamera.DEFAULTS;
      ['exposure', 'clip', 'speed', 'eye', 'mouse'].forEach((key) => nav.set(key, d[key]));
    });
    stage.querySelectorAll('.rd-slider input[type="range"][data-key]').forEach((input) => {
      input.addEventListener('input', () => nav.set(input.dataset.key, input.value));
    });
    stage.querySelectorAll('.rd-value input[data-key]').forEach((input) => {
      const commit = () => { if (!nav.set(input.dataset.key, input.value.replace(',', '.'))) syncPanel(); };
      input.addEventListener('change', commit);
      input.addEventListener('keydown', (event) => { if (event.key === 'Enter') input.blur(); });
    });
    const panels = readJson(PANEL_KEY) || {};
    Object.keys(SIZE_LIMITS).forEach((key) => setSize(key, panels.sizes && Number.isFinite(panels.sizes[key]) ? panels.sizes[key] : SIZE_LIMITS[key][2]));
    ['stats', 'side', 'left', 'ov', 'hint'].forEach((name) => setPanel(name, panels[name] !== false));
    if (panels.folds && typeof panels.folds === 'object') {
      FOLDS.forEach((g) => { if (typeof panels.folds[g] === 'boolean') folds[g] = panels.folds[g]; });
    }
    setLeftTab(panels.ltab === 'objects' ? 'objects' : 'views');
    setTab(TABS.indexOf(panels.tab) >= 0 && panels.tab !== 'props' ? panels.tab : 'env'); // Thuộc tính chỉ có khi đang chọn
    setLib(null);
    setOutMode(null);
    setPick('mat');
    window.addEventListener('keydown', onShortcut, true);
    syncPanel();
    renderEnv(); // ô số hiện giá trị mặc định ngay, không để trống trong lúc chờ Ruby trả thiết lập môi trường
    renderViews();
    if (hooks.requestQueue) hooks.requestQueue(); // hàng chờ đã lưu trong model (từ beta.33)
    else queue.loaded = true;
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

  // Bảng thông số, cột phải (phím ~), cột trái, các nút trên khung (Shift + H): bật / tắt, nhớ cho lần mở sau.
  // temp: không ghi nhớ (F9 ẩn tạm mọi bảng).
  function setPanel(name, on, temp) {
    el['rd-' + name + '-btn'].setAttribute('aria-pressed', on ? 'true' : 'false');
    if (name === 'stats') el['render-stats'].classList.toggle('off', !on);
    else if (name === 'side') el['rd-side'].hidden = !on;
    else if (name === 'left') el['rd-left'].hidden = !on;
    else if (name === 'hint') {
      hintOn = on;
      updateKeyHint();
    } else {
      el['rd-ov-left'].hidden = !on;
      el['rd-ov-right'].hidden = !on;
      if (!on && openPop && openPop !== 'menu') setPop(null);
    }
    if (name === 'side') sideForced = false; // người dùng tự bật / tắt cột phải
    if (!temp) panelsHidden = null;
    syncSplits();
    const panels = readJson(PANEL_KEY) || {};
    panels[name] = on;
    if (!temp) writeJson(PANEL_KEY, panels);
    if (name === 'side' && on) setTab(currentTab());
    if (name === 'left' && on) askViews();
  }

  // Cột phải như D5: Môi trường, Hiệu ứng, Thuộc tính (tự mở khi chọn vật liệu, đèn, vùng rải).
  const TABS = ['env', 'post', 'props', 'out']; // out: tab Xuất, chỉ có khi đang ở chế độ Ảnh / Video
  let sideForced = false; // cột phải đang ẩn thì chế độ Ảnh / Video tạm hiện nó, thoát thì ẩn lại
  let lastTab = 'env'; // tab trước khi vào tab Xuất
  let propsFrom = 'env'; // tab trước khi mở Thuộc tính: bỏ chọn thì về lại (từ 0.20.0-beta.57, như D5)
  const OUT_MODES = ['image', 'pano', 'video']; // chế độ xuất (nút bên phải thanh trên); 360° là nút riêng từ 0.20.0-beta.57
  const OUT_TABS = { image: 'Xuất ảnh', pano: 'Xuất 360°', video: 'Xuất video' };
  let leftTab = 'views'; // tab cột trái (từ 0.20.0-beta.57): 'views' Scene, 'objects' Đối tượng
  // Nhóm của tab Hiệu ứng: [nhóm, công tắc bật trong thiết lập môi trường hay null]. folds[nhóm] = true / false khi người dùng
  // tự mở / gập; không có thì nhóm có công tắc mở khi đang bật, nhóm không công tắc luôn mở. Nhớ trong PANEL_KEY.folds.
  const FOLD_SWITCH = { exposure: null, grade: null, bloom: 'bloom', flare: 'flare', vignette: 'vignette', chroma: 'chroma', ao: 'ao',
    bounce: 'bounce', ssr: 'ssr', smaa: 'smaa' };
  const FOLDS = Object.keys(FOLD_SWITCH);
  const folds = {};
  let hintOn = true; // dòng gợi ý phím ở đáy khung (Menu > Gợi ý phím)
  // Cỡ các thanh kéo được (từ 0.20.0-beta.55, như thanh tray): [nhỏ nhất, lớn nhất, mặc định] px. left / side / lib: rộng cột
  // trái, cột phải, thư viện; bar: cao thanh trên (nút to theo); strip: cao dải góc nhìn của Video. Nhớ trong PANEL_KEY.sizes.
  const SIZE_LIMITS = { left: [160, 480, 220], side: [220, 520, 260], bar: [30, 64, 36], strip: [64, 260, 104], lib: [240, 600, 310] };
  const VIEW_MIN = 320; // khung render luôn còn ít nhất chừng này khi kéo cột trái / phải
  const sizes = {};
  const ENV_INPUTS = '#rd-pane-env input[data-env], #rd-pane-post input[data-env], #rd-pop-camera input[data-env]';
  let openPop = null; // menu hay bảng nổi đang mở: 'menu', 'camera', 'display', 'nav'
  let libCat = 'mats'; // danh mục thư viện (nhớ khi đóng)
  let outMode = null; // chế độ xuất (tab Xuất ở cột phải): null, 'image', 'pano', 'video'
  let pickMode = 'mat'; // bấm lên khung: 'mat' chọn vật liệu, 'model' chọn đèn
  let markersOff = false; // phím L (từ 0.20.0-beta.56): ẩn mọi dấu đèn
  let rangesOn = false; // Alt + L: hiện tầm chiếu của đèn
  let panelsHidden = null; // F9: các bảng đang hiện trước khi ẩn hết
  let smoothFrom = null; // F2: mức chất lượng trước khi chuyển khung xem nhẹ
  let propsKind = 'mat'; // tab Thuộc tính đang hiện: 'mat', 'light', 'scatter', 'object'
  let envAsked = false; // đã xin Ruby thiết lập môi trường
  let viewsAsked = false; // đã xin Ruby danh sách góc nhìn

  function currentTab() {
    return TABS.filter((id) => !el['rd-pane-' + id].hidden)[0] || 'env';
  }

  function setTab(name) {
    let tab = TABS.indexOf(name) >= 0 ? name : 'env';
    if (tab === 'out' && !outMode) tab = lastTab;
    if (tab === 'props' && currentTab() !== 'props') propsFrom = currentTab();
    TABS.forEach((id) => {
      el['rd-tab-' + id].setAttribute('aria-selected', id === tab ? 'true' : 'false');
      el['rd-pane-' + id].hidden = id !== tab;
    });
    if (tab !== 'out') lastTab = tab;
    if (tab !== 'out' && tab !== 'props') { // tab Xuất, Thuộc tính (chỉ có khi đang chọn) không nhớ cho lần mở sau
      const panels = readJson(PANEL_KEY) || {};
      panels.tab = tab;
      writeJson(PANEL_KEY, panels);
    }
    renderLights();
    if (el['rd-side'].hidden) return;
    if (tab === 'props' && propsKind === 'mat' && !mats.loaded && hooks.requestMaterials) hooks.requestMaterials();
    if (tab === 'env' || tab === 'post') askEnv();
  }

  // Tab cột trái như D5: Scene (góc nhìn đã lưu, Scene SketchUp) hoặc Đối tượng (đèn, vùng rải). Nhớ cho lần mở sau.
  function setLeftTab(name) {
    leftTab = name === 'objects' ? 'objects' : 'views';
    ['views', 'objects'].forEach((id) => {
      el['rd-ltab-' + id].setAttribute('aria-selected', id === leftTab ? 'true' : 'false');
      el['rd-pane-' + id].hidden = id !== leftTab;
    });
    const panels = readJson(PANEL_KEY) || {};
    panels.ltab = leftTab;
    writeJson(PANEL_KEY, panels);
  }

  function foldOpen(group) {
    if (typeof folds[group] === 'boolean') return folds[group];
    const key = FOLD_SWITCH[group];
    return key ? !!envSettings()[key].on : true;
  }

  function saveFolds() {
    const panels = readJson(PANEL_KEY) || {};
    panels.folds = Object.assign({}, folds);
    writeJson(PANEL_KEY, panels);
  }

  function syncFolds() {
    FOLDS.forEach((group) => {
      const open = foldOpen(group);
      el['rd-fold-body-' + group].hidden = !open;
      el['rd-fold-' + group].setAttribute('aria-expanded', open ? 'true' : 'false');
    });
  }

  // Tab Thuộc tính chỉ hiện khi đang chọn thứ của bảng đang hiện (vật liệu, đèn, vùng rải, đối tượng), như D5. Bỏ chọn thì ẩn
  // tab và về tab trước đó (từ 0.20.0-beta.57).
  function propsShown() {
    if (propsKind === 'mat') return mats.selected != null;
    if (propsKind === 'light') return lights.selected !== null;
    if (propsKind === 'scatter') return scatter.selected != null;
    return picked.pid !== null;
  }

  function syncPropsTab() {
    if (!stage) return;
    const on = propsShown();
    el['rd-tab-props'].hidden = !on;
    if (!on && currentTab() === 'props') setTab(propsFrom === 'props' ? 'env' : propsFrom);
  }

  // Mở tab Thuộc tính với bảng của thứ vừa chọn (mở cột phải nếu đang ẩn). Gọi SAU khi đã đặt thứ được chọn.
  function showProps(kind) {
    propsKind = kind;
    el['rd-tab-props'].hidden = false;
    el['rd-props-mat'].hidden = kind !== 'mat';
    el['rd-props-light'].hidden = kind !== 'light';
    el['rd-props-scatter'].hidden = kind !== 'scatter';
    el['rd-props-object'].hidden = kind !== 'object';
    if (el['rd-side'].hidden) setPanel('side', true);
    setTab('props');
  }

  function setPop(name) {
    openPop = name;
    el['rd-menu'].hidden = name !== 'menu';
    el['rd-menu-btn'].setAttribute('aria-expanded', name === 'menu' ? 'true' : 'false');
    ['camera', 'display', 'nav'].forEach((id) => {
      el['rd-pop-' + id].hidden = name !== id;
      stage.querySelector('#rd-pop-' + id + '-btn').setAttribute('aria-expanded', name === id ? 'true' : 'false');
    });
    if (name === 'camera') askEnv(); // độ sâu trường ảnh nằm trong thiết lập môi trường
  }

  // Xin Ruby danh sách góc nhìn một lần (cột trái và video cùng dùng).
  function askViews() {
    if (views.loaded || viewsAsked || !hooks.requestViews) return;
    viewsAsked = true;
    hooks.requestViews();
  }

  // Xin Ruby thiết lập môi trường một lần (tab Môi trường, Hiệu ứng và bảng Camera cùng dùng).
  function askEnv() {
    if (env.loaded || envAsked || !hooks.requestEnv) return;
    envAsked = true;
    hooks.requestEnv();
  }

  function libOpen() {
    return !el['rd-lib'].hidden;
  }

  // Thư viện (phím M): cột riêng cạnh cột trái, danh mục Vật liệu / HDRI / Mô hình. null: đóng.
  function setLib(cat) {
    if (cat) libCat = cat;
    if (cat) askFavorites();
    el['rd-lib'].hidden = !cat;
    el['rd-view'].classList.toggle('rd-lib-on', !!cat);
    el['rd-lib-btn'].setAttribute('aria-pressed', cat ? 'true' : 'false');
    ['mats', 'hdri', 'assets'].forEach((id) => {
      el['rd-libcat-' + id].setAttribute('aria-selected', id === libCat ? 'true' : 'false');
      el['rd-libpane-' + id].hidden = id !== libCat;
    });
    if (!cat || libCat !== 'assets') assets.placing = null;
    renderAssets();
    renderLights();
  }

  // Chế độ Ảnh / Video (nút bên phải thanh trên). Từ 0.20.0-beta.55 như D5 2.9: thiết lập xuất là tab Xuất ảnh / Xuất video
  // ở cột phải (khung render không bị đẩy lên), Video thêm dải góc nhìn dưới khung. null: tắt, về tab trước đó.
  function setOutMode(mode) {
    const was = outMode;
    outMode = mode;
    el['rd-tab-out'].hidden = !mode;
    el['rd-tab-out'].textContent = OUT_TABS[mode] || OUT_TABS.image;
    if (mode) {
      if (el['rd-side'].hidden) {
        el['rd-side'].hidden = false;
        sideForced = true;
      }
      if (!was || currentTab() !== 'out') setTab('out');
    } else {
      if (currentTab() === 'out' || !el['rd-out'].hidden) setTab(lastTab);
      if (sideForced) el['rd-side'].hidden = true;
      sideForced = false;
    }
    OUT_MODES.forEach((m) => el['rd-mode-' + m].setAttribute('aria-pressed', mode === m ? 'true' : 'false'));
    el['rd-out-card-image'].classList.toggle('rd-pano-mode', mode === 'pano');
    el['rd-out-card-channels'].hidden = mode !== 'image';
    el['rd-out-card-pano'].hidden = mode !== 'pano';
    el['rd-out-card-video'].hidden = mode !== 'video';
    el['rd-out-strip'].hidden = mode !== 'video';
    syncSplits();
    resize(); // dải Video, cột phải đổi cỡ khung: tính lại ngay, không chờ ResizeObserver (xuất ngay sau đó vẫn đúng tỉ lệ)
    if (mode) askViews(); // video bay qua các góc nhìn
    if (mode) renderOut();
    if (mode === 'image' && outSettings().engine === 'path') scheduleWarmPath();
  }

  // Mép kéo chỉ hiện cạnh thanh đang hiện.
  function syncSplits() {
    el['rd-split-left'].hidden = el['rd-left'].hidden;
    el['rd-split-side'].hidden = el['rd-side'].hidden;
    el['rd-split-strip'].hidden = el['rd-out-strip'].hidden;
  }

  // Đặt cỡ một thanh (giới hạn theo SIZE_LIMITS; cột trái + cột phải chừa khung render ít nhất VIEW_MIN).
  function setSize(key, value) {
    const lim = SIZE_LIMITS[key];
    let max = lim[1];
    if (key === 'left' || key === 'side') {
      const other = key === 'left' ? 'side' : 'left';
      const free = stage.clientWidth - (sizes[other] || SIZE_LIMITS[other][2]) - VIEW_MIN;
      if (stage.clientWidth > 0) max = Math.max(lim[0], Math.min(max, free));
    }
    sizes[key] = Math.round(Math.min(max, Math.max(lim[0], Number(value) || lim[2])));
    stage.style.setProperty('--rd-' + key + '-size', sizes[key] + 'px');
  }

  function saveSizes() {
    const panels = readJson(PANEL_KEY) || {};
    panels.sizes = Object.assign({}, sizes);
    writeJson(PANEL_KEY, panels);
  }

  // Kéo mép (chuột trái) đổi cỡ, bấm đúp về mặc định. sign: kéo theo chiều dương làm thanh lớn (+1) hay nhỏ (-1).
  function bindSplit(id, key, axis, sign) {
    const handle = el[id];
    handle.addEventListener('pointerdown', (event) => {
      if (event.button !== 0) return;
      event.preventDefault();
      handle.setPointerCapture(event.pointerId);
      handle.classList.add('rd-dragging');
      const start = axis === 'x' ? event.clientX : event.clientY;
      const base = sizes[key];
      const move = (e) => setSize(key, base + sign * ((axis === 'x' ? e.clientX : e.clientY) - start));
      const up = () => {
        handle.removeEventListener('pointermove', move);
        handle.removeEventListener('pointerup', up);
        handle.removeEventListener('pointercancel', up);
        handle.classList.remove('rd-dragging');
        saveSizes();
      };
      handle.addEventListener('pointermove', move);
      handle.addEventListener('pointerup', up);
      handle.addEventListener('pointercancel', up);
    });
    handle.addEventListener('dblclick', () => {
      setSize(key, SIZE_LIMITS[key][2]);
      saveSizes();
    });
  }

  // Bấm lên khung: chọn vật liệu (như ống hút màu) hay chọn đối tượng (hiện dấu đèn, bấm để chọn đèn).
  function setPick(mode) {
    pickMode = mode === 'model' ? 'model' : 'mat';
    el['rd-pick-mat'].setAttribute('aria-pressed', pickMode === 'mat' ? 'true' : 'false');
    el['rd-pick-model'].setAttribute('aria-pressed', pickMode === 'model' ? 'true' : 'false');
    renderLights();
    markObject();
  }

  // Dấu đèn chỉ hiện trên khung xem: lúc xuất ảnh / video / 360° thì ẩn (không lọt vào file).
  function markersShown() {
    if (out.rendering || markersOff) return false;
    return pickMode === 'model' || lights.placing !== null || (propsKind === 'light' && !el['rd-pane-props'].hidden && !el['rd-side'].hidden);
  }

  // Phím tắt như D5 (khi đang ở Render, không gõ vào ô nhập): Shift + H nút trên khung, ~ cột phải, M thư viện, 1 / 2 / 3 thêm đèn.
  // Từ 0.20.0-beta.56 thêm phím còn lại của D5 2.9: Alt + V đổi Tự do / Đi bộ, Z phóng tới đối tượng đang chọn, I / G
  // chọn vật liệu / đối tượng, L ẩn / hiện dấu đèn, Alt + L tầm đèn, F9 ẩn / hiện mọi bảng, F2 khung xem nhẹ.
  function onShortcut(event) {
    if (!active || event.ctrlKey || event.metaKey || event.repeat) return;
    const t = event.target;
    if (t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.tagName === 'SELECT' || t.isContentEditable)) return;
    let done = true;
    if (event.altKey) {
      if (event.code === 'KeyV' && !event.shiftKey) nav.setMode(nav.state.mode === 'walk' ? 'free' : 'walk');
      else if (event.code === 'KeyL' && !event.shiftKey) setRanges(!rangesOn);
      else done = false;
      if (done) event.preventDefault();
      return;
    }
    if (event.code === 'KeyH' && event.shiftKey) setPanel('ov', el['rd-ov-left'].hidden);
    else if (event.shiftKey) done = false;
    else if (event.code === 'KeyZ') focusSelected();
    else if (event.code === 'KeyI') setPick('mat');
    else if (event.code === 'KeyG') setPick('model');
    else if (event.code === 'KeyL') setMarkersOff(!markersOff);
    else if (event.key === 'F9') togglePanels();
    else if (event.key === 'F2') toggleSmooth();
    else if (event.code === 'Backquote' && !event.shiftKey) setPanel('side', el['rd-side'].hidden);
    else if (event.code === 'KeyM' && !event.shiftKey) setLib(libOpen() ? null : libCat);
    else if (/^Digit[1-9]$/.test(event.code) && !event.shiftKey && VGDRenderLights.TYPES[Number(event.code.slice(5)) - 1]) {
      const type = VGDRenderLights.TYPES[Number(event.code.slice(5)) - 1];
      lights.placing = lights.placing === type ? null : type;
      lights.lastType = type;
      renderLights();
    } else done = false;
    if (done) event.preventDefault();
  }

  function setMarkersOff(on) {
    markersOff = on;
    showHelpers();
    dirty = true;
  }

  // F9: ẩn cột trái, cột phải, nút trên khung (không ghi nhớ); bấm lại thì hiện đúng các bảng đã hiện trước đó.
  function togglePanels() {
    const names = ['left', 'side', 'ov', 'hint'];
    if (panelsHidden) {
      names.forEach((name) => { if (panelsHidden[name]) setPanel(name, true, true); });
      panelsHidden = null;
      return;
    }
    const shown = { left: !el['rd-left'].hidden, side: !el['rd-side'].hidden, ov: !el['rd-ov-left'].hidden, hint: hintOn };
    names.forEach((name) => { if (shown[name]) setPanel(name, false, true); });
    panelsHidden = shown;
  }

  // Dòng gợi ý phím ở đáy khung như D5 (từ 0.20.0-beta.57): đổi theo việc đang làm; Menu > Gợi ý phím để ẩn. Không có khi
  // đang khóa điều hướng (nhãn khóa nằm cùng chỗ) và khi đang xuất.
  function keyHintText() {
    if (lights.placing) return 'Bấm lên một mặt để đặt đèn · Esc: thôi đặt';
    if (assets.placing) return 'Bấm lên một mặt để đặt mô hình · Esc: thôi đặt';
    if (nav.locked()) return '';
    if (nav.state.mode === 'walk') return 'Đi bộ: W A S D đi · Q / E hạ / nâng tầm mắt · Shift nhanh · Space chậm · Alt + V về Tự do';
    return 'Kéo trái: xoay · Kéo phải: nhìn quanh · Giữ con lăn: dời · Cuộn: tiến / lùi · W A S D Q E: bay · Bấm đúp: phóng tới vật';
  }

  function updateKeyHint() {
    if (!stage || !nav) return;
    const text = hintOn && !out.rendering ? keyHintText() : '';
    if (el['rd-keyhint'].textContent !== text) el['rd-keyhint'].textContent = text;
    el['rd-keyhint'].hidden = !text;
  }

  // F2 (như D5 Smooth): khung xem nhẹ là mức Thấp; bấm lại về mức trước đó.
  function toggleSmooth() {
    if (quality.level === 'low') {
      applyQuality(smoothFrom || VGDRenderQuality.DEFAULT);
      smoothFrom = null;
    } else {
      smoothFrom = quality.level;
      applyQuality('low');
    }
    dirty = true;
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
    if (post.composer) post.composer.setPixelRatio(next.pixelRatio);
    if (!old || old.shadows !== next.shadows) {
      renderer.shadowMap.enabled = next.shadows;
      sun.castShadow = next.shadows;
      lights.list.forEach(applyLight); // bóng của đèn rọi theo mức chất lượng
      eachMaterial((mat) => { mat.needsUpdate = true; }); // bật / tắt bóng phải dựng lại shader
    }
    if (!old || old.shadowMapSize !== next.shadowMapSize) {
      sun.shadow.mapSize.set(next.shadowMapSize, next.shadowMapSize);
      if (sun.shadow.map) {
        sun.shadow.map.dispose(); // three.js tạo lại bản đồ bóng theo cỡ mới ở lần vẽ sau
        sun.shadow.map = null;
      }
      fitShadow(); // cỡ điểm ảnh bóng đổi: tính lại độ nhòe
    }
    if (!old || old.anisotropy !== next.anisotropy) setAnisotropy(next.anisotropy);
    stage.querySelectorAll('#rd-quality button').forEach((btn) => {
      btn.setAttribute('aria-pressed', btn.dataset.quality === next.level ? 'true' : 'false');
    });
    try { window.localStorage.setItem(QUALITY_KEY, next.level); } catch (e) { /* trang không cho lưu: bỏ qua */ }
    if (camera) { // lần đầu (lúc dựng khung) chưa có máy ảnh: hậu kỳ tạo sau, khi vẽ
      applyPost(envSettings());
      if (!probeOn() && probe.saved.size) dropProbe(); // xuống Vừa / Thấp: vật liệu trả về môi trường ngay, không chờ khung sau
      applyBounce();
      renderEnv();
    }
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

  // Thiết lập đang dùng (môi trường, hậu kỳ, phơi sáng, mặt cắt gần) để lưu vào Scene.
  function currentLook() {
    return VGDRenderLook.capture(envSettings(), nav.state);
  }

  function separate() {
    return views.mode === 'separate';
  }

  function addView() {
    const r = VGDRenderViews.add(views.saved, currentView(), '', separate() ? currentLook() : undefined);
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
    const r = VGDRenderViews.update(views.saved, id, currentView(), separate() ? currentLook() : undefined);
    if (!r.ok) setMsg(r.reason, true);
    else saveViews(r.views, 'Đang cập nhật góc nhìn...');
  }

  function removeView(id) {
    const r = VGDRenderViews.remove(views.saved, id);
    if (!r.ok) setMsg(r.reason, true);
    else saveViews(r.views, 'Đang xóa góc nhìn...');
  }

  function goToView(view) {
    pushBack();
    useLook(view.look);
    moveTo(view.eye, view.target, view.fov, view.two_point);
    selectView(view.id);
    thumbNow = view.id;
  }

  // Lưu riêng từng scene: dùng thiết lập của Scene vừa bấm (chỉ trên khung xem, không ghi model). Scene chưa có thiết lập
  // riêng, hoặc Áp cho tất cả: giữ thiết lập đang dùng.
  function useLook(raw) {
    const look = separate() ? VGDRenderLook.clean(raw) : null;
    if (!look) return;
    env.scene = look.env;
    env.local = null;
    nav.set('exposure', look.exposure);
    nav.set('clip', look.clip);
    applyEnv();
    renderEnv();
  }

  // Lưu riêng từng scene / Áp cho tất cả: giữ trong model (Ruby), hiện ngay.
  function setSceneMode(mode) {
    views.mode = mode;
    if (hooks.saveSceneMode) hooks.saveSceneMode(mode);
    renderViews();
  }

  // Bay chuyển cảnh (như D5, từ 0.20.0-beta.51): máy ảnh đi dần tới góc mới trong FLY_MS; tắt công tắc, đang xuất, hoặc
  // khung render chưa mở thì nhảy ngay. Phép chiếu 2 điểm tụ đổi lúc tới nơi.
  function moveTo(eye, target, fov, twoPoint) {
    stopFly();
    if (!views.flyOn || !active || out.job || out.rendering) {
      applyCamera(eye, target, fov, twoPoint);
      return;
    }
    views.fly = { t0: performance.now(), from: currentView(), to: { eye: eye, target: target, fov: fov, two_point: twoPoint } };
    dirty = true;
  }

  function stopFly() {
    views.fly = null;
  }

  function stepFly(now) {
    const f = views.fly;
    if ('wasdqe'.split('').some((k) => nav.keys[k])) {
      stopFly(); // người dùng tự đi: dừng ở chỗ đang bay tới
      return;
    }
    const t = Math.min(1, Math.max(0, (now - f.t0) / FLY_MS));
    if (t >= 1) {
      stopFly();
      applyCamera(f.to.eye, f.to.target, f.to.fov, f.to.two_point);
      return;
    }
    const u = t * t * (3 - 2 * t);
    const lerp = (a, b) => a.map((v, i) => v + (b[i] - v) * u);
    applyCamera(lerp(f.from.eye, f.to.eye), lerp(f.from.target, f.to.target), f.from.fov + (f.to.fov - f.from.fov) * u, null, true);
  }

  // Góc nhìn đang chọn (từ 0.20.0-beta.45, như D5): giữ tới khi chọn góc khác, Bỏ chọn, hoặc góc đó không còn; đổi góc
  // xem bằng chuột vẫn giữ (vào Scene canh camera rồi xuất). Tỉ lệ của bảng Ảnh lưu theo góc nhìn này.
  function selectView(id) {
    views.active = id;
    renderViews();
    if (stage) renderOut();
  }

  function activeView() {
    if (!views.active) return null;
    return VGDRenderViews.find(views.saved, views.active) || VGDRenderViews.find(views.pages, views.active);
  }

  function setActiveAspect(aspect) {
    const v = activeView();
    if (!v) return;
    if (VGDRenderViews.find(views.saved, v.id)) {
      const r = VGDRenderViews.setAspect(views.saved, v.id, aspect);
      if (!r.ok) setMsg(r.reason, true);
      else {
        views.saved = r.views; // hiện ngay; Ruby ghi rồi gửi lại bản trong model
        saveViews(r.views, 'Đang lưu tỉ lệ khung hình của góc nhìn...');
      }
    } else if (hooks.savePageAspect) {
      v.aspect = aspect;
      setMsg('Đang lưu tỉ lệ khung hình theo Scene...');
      hooks.savePageAspect({ id: v.id, name: v.name, aspect: aspect });
    }
    renderOut();
  }

  // Scene SketchUp: góc theo SketchUp (đổi góc mở về chiều dọc), giữ kiểu phép chiếu đang chọn.
  function goToPage(page) {
    if (!page.camera) return;
    pushBack();
    useLook(page.look);
    moveTo(page.camera.eye, page.camera.target, verticalFov(page.camera, camera.aspect), null);
    selectView(page.id);
    thumbNow = page.id;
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
    markActive(li, view.id);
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
    li.appendChild(itemName(view, 'Nhảy tới góc nhìn này' + (view.two_point ? ' (2 điểm tụ)' : ''), () => goToView(view)));
    const tools = document.createElement('span');
    tools.className = 'rd-item-tools';
    tools.appendChild(button('Cập nhật', separate() ? 'Lưu góc đang xem và thiết lập đang dùng (môi trường, hậu kỳ, phơi sáng) vào góc này, giữ tên' :
      'Thay góc này bằng góc đang xem, giữ tên', () => updateView(view.id), 'rd-look-update'));
    tools.appendChild(button('Đổi tên', 'Đổi tên góc nhìn', () => { views.editing = view.id; renderViews(); }));
    if (separate()) lookTools(tools, view, (look) => pasteView(view.id, look));
    tools.appendChild(button('Xóa', 'Xóa góc nhìn này khỏi model (Ctrl+Z trong SketchUp để lấy lại)', () => removeView(view.id), 'rd-item-del'));
    li.appendChild(tools);
    return li;
  }

  // Ô ảnh thu nhỏ của góc / Scene id (chưa có ảnh: ô trống cùng cỡ). data-thumb để thay ảnh tại chỗ khi vẽ xong.
  function thumbEl(id) {
    const t = thumbs.get(id);
    let node;
    if (t) {
      node = document.createElement('img');
      node.src = t.url;
      node.alt = '';
      node.width = THUMB_W;
      node.height = THUMB_H;
    } else node = document.createElement('span');
    node.className = t ? 'rd-thumb' : 'rd-thumb rd-thumb-empty';
    node.dataset.thumb = id;
    return node;
  }

  // Góc chụp ảnh thu nhỏ (16:9) của góc đã lưu hay Scene có camera; null: không có camera.
  function thumbPose(item) {
    if (item.camera) return { eye: item.camera.eye, target: item.camera.target, fov: verticalFov(item.camera, THUMB_W / THUMB_H) };
    if (item.eye && item.target) return { eye: item.eye, target: item.target, fov: item.fov };
    return null;
  }

  function thumbSig(pose) {
    return JSON.stringify([pose.eye, pose.target, pose.fov]);
  }

  // Cắt phần giữa 16:9 của khung vẽ, thu về THUMB_W × THUMB_H (JPEG). Gọi ngay sau khi vẽ, cùng lượt chạy.
  function grabThumb() {
    const src = renderer.domElement;
    const w = src.width;
    const h = src.height;
    if (!w || !h) return null;
    const cw = Math.min(w, h * THUMB_W / THUMB_H);
    const ch = cw * THUMB_H / THUMB_W;
    const c = document.createElement('canvas');
    c.width = THUMB_W;
    c.height = THUMB_H;
    c.getContext('2d').drawImage(src, (w - cw) / 2, (h - ch) / 2, cw, ch, 0, 0, THUMB_W, THUMB_H);
    return c.toDataURL('image/jpeg', 0.75);
  }

  function setThumb(id, url, sig, src) {
    thumbs.set(id, { url: url, sig: sig, src: src });
    document.querySelectorAll('[data-thumb]').forEach((node) => {
      if (node.dataset.thumb === id) node.replaceWith(thumbEl(id));
    });
  }

  // Vẽ ngầm một ảnh thu nhỏ còn thiếu hoặc đã cũ (góc đổi) bằng camera riêng lên khung vẽ; khung xem vẽ lại ngay sau trong
  // cùng lượt nên không thấy chớp. true: đã vẽ.
  function makeThumb(now) {
    if (!modelRoot || out.job || out.rendering || views.fly || now - thumbLast < THUMB_GAP_MS) return false;
    const list = views.saved.concat(views.pages);
    for (let i = 0; i < list.length; i++) {
      const pose = thumbPose(list[i]);
      if (!pose) continue;
      const sig = thumbSig(pose);
      const t = thumbs.get(list[i].id);
      if (t && t.sig === sig) continue;
      thumbLast = now;
      const w = renderer.domElement.width;
      const h = renderer.domElement.height;
      const cam = camera.clone();
      cam.aspect = w / h;
      const cropH = Math.min(h, w * THUMB_H / THUMB_W); // phần giữa 16:9 đúng góc nhìn của Scene
      cam.fov = THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(pose.fov) / 2) * h / cropH));
      cam.clearViewOffset();
      cam.up.set(0, 1, 0);
      cam.position.fromArray(pose.eye);
      cam.lookAt(new THREE.Vector3().fromArray(pose.target));
      cam.updateProjectionMatrix();
      cam.updateMatrixWorld();
      renderer.render(scene, cam);
      const url = grabThumb();
      if (url) setThumb(list[i].id, url, sig, 'auto');
      return true;
    }
    return false;
  }

  // Vừa bấm góc / Scene và đã tới nơi: chụp khung đang xem (đủ hậu kỳ, thiết lập của Scene) làm ảnh thu nhỏ.
  function captureThumb() {
    const id = thumbNow;
    if (!id || views.fly) return;
    thumbNow = null;
    const item = VGDRenderViews.find(views.saved, id) || VGDRenderViews.find(views.pages, id);
    const pose = item && thumbPose(item);
    if (!pose) return;
    const url = grabThumb();
    if (url) setThumb(id, url, thumbSig(pose), 'view');
  }

  // Nút tên của một Scene, có dấu chấm khi Scene giữ thiết lập riêng (Lưu riêng từng scene).
  function itemName(item, title, onClick) {
    const btn = button(item.name, title, onClick, 'rd-item-name');
    btn.prepend(thumbEl(item.id));
    if (separate() && item.look) {
      const dot = document.createElement('span');
      dot.className = 'rd-look-dot';
      dot.title = 'Scene này có thiết lập riêng';
      btn.prepend(dot);
    }
    return btn;
  }

  // Chép / Dán thiết lập giữa các Scene (như D5).
  function lookTools(tools, item, paste) {
    const copy = button('Chép', 'Chép thiết lập của Scene này để dán sang Scene khác', () => {
      views.copied = JSON.parse(JSON.stringify(item.look));
      setMsg('Đã chép thiết lập của "' + item.name + '". Bấm Dán ở Scene khác.');
      renderViews();
    }, 'rd-look-copy');
    copy.disabled = views.pending || !item.look;
    const put = button('Dán', 'Dán thiết lập đã chép vào Scene này (môi trường, hậu kỳ, phơi sáng)', () => paste(views.copied), 'rd-look-paste');
    put.disabled = views.pending || !views.copied;
    tools.append(copy, put);
  }

  function pasteView(id, look) {
    const r = VGDRenderViews.setLook(views.saved, id, look);
    if (!r.ok) setMsg(r.reason, true);
    else saveViews(r.views, 'Đang dán thiết lập...');
  }

  // Lưu thiết lập vào Scene SketchUp (Cập nhật, Dán): Ruby ghi vào Scene rồi gửi lại danh sách.
  function savePageLook(page, look) {
    if (!hooks.savePageLook || !look) return;
    views.pending = true;
    renderViews();
    setMsg('Đang lưu thiết lập vào Scene...');
    hooks.savePageLook({ id: page.id, name: page.name, look: look });
  }

  // Nút Cập nhật của Scene đang chọn nhắc (rd-stale) khi thiết lập đang dùng khác thiết lập đã lưu của Scene đó; tạm khóa
  // trong lúc môi trường đang lưu (Ruby chưa xác nhận).
  function markLookState() {
    if (!stage) return;
    const look = separate() && views.active ? currentLook() : null;
    stage.querySelectorAll('#rd-saved .rd-look-update, #rd-pages .rd-look-update').forEach((btn) => {
      const id = btn.closest('.rd-item').dataset.id;
      const item = VGDRenderViews.find(views.saved, id) || VGDRenderViews.find(views.pages, id);
      btn.classList.toggle('rd-stale', !!(look && id === views.active && item && item.look && !VGDRenderLook.same(item.look, look)));
      btn.disabled = views.pending || !!env.pending;
    });
  }

  function markActive(li, id) {
    if (views.active !== id) return;
    li.classList.add('rd-active');
    li.setAttribute('aria-current', 'true');
  }

  function pageItem(page) {
    const li = document.createElement('li');
    li.className = 'rd-item';
    li.dataset.id = page.id;
    markActive(li, page.id);
    const btn = itemName(page, page.camera ? 'Nhảy tới góc nhìn của Scene này' : 'Scene này không lưu vị trí camera', () => goToPage(page));
    btn.disabled = !page.camera;
    li.appendChild(btn);
    if (separate()) {
      const tools = document.createElement('span');
      tools.className = 'rd-item-tools';
      tools.appendChild(button('Cập nhật', 'Lưu thiết lập đang dùng (môi trường, hậu kỳ, phơi sáng) vào Scene này, không đổi camera của Scene',
        () => savePageLook(page, currentLook()), 'rd-look-update'));
      lookTools(tools, page, (look) => savePageLook(page, look));
      li.appendChild(tools);
    }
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
    el['rd-look-separate'].setAttribute('aria-checked', separate() ? 'true' : 'false');
    el['rd-view-fly'].setAttribute('aria-checked', views.flyOn ? 'true' : 'false');
    markLookState();
    if (outMode) renderOut();
  }

  // ---- Vật liệu (như bảng Material của D5): chọn trên khung 3D, mẫu và thông số, áp ngay lên khung, lưu vào model.
  function materialInfo(key) {
    for (let i = 0; i < mats.list.length; i++) if (mats.list[i].key === key) return mats.list[i];
    return null;
  }

  // Thiết lập đang dùng cho một vật liệu: lần sửa chưa được Ruby xác nhận, nếu không thì bản trong model.
  function effective(key) {
    if (Object.prototype.hasOwnProperty.call(mats.local, key)) return mats.local[key];
    return mats.settings[key] || null;
  }

  function baseOf(mat) {
    return (mat.userData && mat.userData.base) || mat;
  }

  function physFor(base) {
    let phys = physByBase.get(base.uuid);
    if (!phys) {
      phys = new THREE.MeshPhysicalMaterial({ name: base.name, side: base.side });
      phys.userData = { vgd: base.userData.vgd, base: base, maps: {} };
      physByBase.set(base.uuid, phys);
    }
    return phys;
  }

  // Vật liệu theo thiết lập cùng các bản sao ảnh của nó (bản sao dùng chung dữ liệu ảnh với ảnh gốc).
  function disposePhys(phys) {
    Object.keys(phys.userData.maps).forEach((prop) => phys.userData.maps[prop].dispose());
    phys.dispose();
  }

  // Ảnh của vật liệu theo thiết lập: mỗi ô một bản sao ảnh (cách trải riêng của vật liệu này). Ô màu không có ảnh PBR thì
  // dùng texture SketchUp. Ảnh chưa tải xong thì để trống, tải xong vẽ lại (onImageLoaded).
  function applyMaps(phys, base, settings, p) {
    const c = VGDRenderMaterials.common(settings);
    const tr = VGDRenderMaterials.uvTransform(settings, !!base.map);
    const own = phys.userData.maps;
    let changed = false;
    MAP_PROPS.forEach((entry) => {
      const prop = entry[0];
      const slot = entry[1];
      const src = c.maps[slot] ? imgs.textures.get(c.maps[slot]) || null : (slot === 'color' ? base.map : null);
      let tex = own[prop];
      if (!src) {
        if (tex) tex.dispose();
        delete own[prop];
        if (phys[prop]) {
          phys[prop] = null;
          changed = true;
        }
        return;
      }
      if (!tex || tex.userData.src !== src) {
        if (tex) tex.dispose();
        tex = src.clone();
        tex.userData = { src: src };
        tex.colorSpace = entry[2] ? THREE.SRGBColorSpace : THREE.NoColorSpace;
        tex.wrapS = THREE.RepeatWrapping;
        tex.wrapT = THREE.RepeatWrapping;
        tex.needsUpdate = true;
        own[prop] = tex;
      }
      tex.repeat.set(tr.repeat, tr.repeat);
      tex.rotation = tr.rotation;
      tex.offset.set(tr.offset[0], tr.offset[1]);
      tex.center.set(0.5, 0.5);
      tex.anisotropy = quality.anisotropy;
      if (phys[prop] !== tex) {
        phys[prop] = tex;
        changed = true;
      }
    });
    phys.normalScale.set(p.normalScale[0], p.normalScale[1]);
    if (changed) phys.needsUpdate = true;
  }

  function applyParams(phys, p) {
    const flags = phys.transparent + '|' + phys.depthWrite;
    phys.color.setRGB(p.color[0], p.color[1], p.color[2]);
    phys.roughness = p.roughness;
    phys.metalness = p.metalness;
    phys.specularIntensity = p.specularIntensity;
    phys.opacity = p.opacity;
    phys.transparent = p.transparent;
    phys.depthWrite = p.depthWrite;
    phys.transmission = p.transmission;
    phys.ior = p.ior;
    phys.thickness = p.thickness;
    phys.sheen = p.sheen;
    phys.sheenRoughness = p.sheenRoughness;
    phys.sheenColor.setRGB(p.sheenColor[0], p.sheenColor[1], p.sheenColor[2]);
    phys.emissive.setRGB(p.emissive[0], p.emissive[1], p.emissive[2]);
    phys.emissiveIntensity = p.emissiveIntensity;
    phys.alphaTest = p.alphaTest;
    if (flags !== phys.transparent + '|' + phys.depthWrite) phys.needsUpdate = true;
  }

  // Đổi vật liệu của mọi mesh dùng vật liệu SketchUp key theo thiết lập (null: trả vật liệu gốc). Kính, nước không đổ
  // bóng đặc (bóng đặc làm cửa kính tối như tường).
  function updateMaterial(key) {
    if (!modelRoot) return;
    const settings = effective(key);
    const used = new Set();
    modelRoot.traverse((obj) => {
      if (!obj.isMesh || Array.isArray(obj.material)) return;
      const base = baseOf(obj.material);
      if (!base.userData || base.userData.vgd !== key) return;
      if (!Object.prototype.hasOwnProperty.call(obj.userData, 'vgdShadow')) obj.userData.vgdShadow = obj.castShadow;
      if (!settings) {
        obj.material = base;
        obj.castShadow = obj.userData.vgdShadow;
        return;
      }
      const phys = physFor(base);
      const params = VGDRenderMaterials.toThree(settings, { color: base.color.toArray(), opacity: base.opacity });
      applyParams(phys, params);
      applyMaps(phys, base, settings, params);
      obj.material = phys;
      obj.castShadow = settings.template === 'glass' || settings.template === 'water' ? false : obj.userData.vgdShadow;
      used.add(phys);
    });
    physByBase.forEach((phys, uuid) => {
      if (phys.userData.vgd === key && !used.has(phys)) {
        disposePhys(phys);
        physByBase.delete(uuid);
      }
    });
    probe.stale = true;
    dirty = true;
  }

  // Model mới nạp (đủ hoặc LiveSync): áp thiết lập cho mọi vật liệu có thiết lập.
  function applyAllMaterials() {
    const keys = new Set(Object.keys(mats.settings).concat(Object.keys(mats.local)));
    keys.forEach(updateMaterial);
  }

  function pickMaterialAt(clientX, clientY) {
    if (!modelRoot) return;
    const rect = el['render-canvas'].getBoundingClientRect();
    raycaster.setFromCamera(new THREE.Vector2((clientX - rect.left) / rect.width * 2 - 1, -(clientY - rect.top) / rect.height * 2 + 1), camera);
    raycaster.near = 0;
    raycaster.far = Infinity;
    const hit = raycaster.intersectObject(modelRoot, true).find((h) => h.object.isMesh && !Array.isArray(h.object.material));
    if (!hit) return;
    if (hit.object.userData.vgdAsset) {
      setMsg('Đây là mô hình thư viện: vật liệu của nó không sửa được ở đây.');
      return;
    }
    const key = baseOf(hit.object.material).userData.vgd;
    if (!key) {
      setMsg('Mặt này chưa gán vật liệu trong SketchUp. Gán một vật liệu trong SketchUp rồi chọn lại.');
      return;
    }
    selectMaterial(key);
    showProps('mat'); // sau khi chọn: tab Thuộc tính chỉ hiện khi đang chọn
  }

  function selectMaterial(key) {
    mats.selected = key;
    mats.shown = null;
    renderMaterials();
  }

  // Ghi ngược vào vật liệu SketchUp được khi thiết lập đã lưu (không còn lần sửa chờ Ruby) và có màu đặt hoặc ảnh màu.
  function canWriteBack(key) {
    const s = mats.settings[key];
    return !!s && !Object.prototype.hasOwnProperty.call(mats.local, key) && (s.color != null || !!(s.maps && s.maps.color));
  }

  // Lưu thiết lập của một vật liệu (settings null = về như SketchUp): áp ngay, gửi Ruby ghi model. Ảnh mới (Ruby chưa có)
  // gửi lên trước.
  function commitMaterial(key, settings) {
    mats.seq += 1;
    mats.edits[key] = mats.seq;
    mats.local[key] = settings;
    updateMaterial(key);
    renderMaterials();
    const maps = (settings && settings.maps) || {};
    Object.keys(maps).forEach((slot) => {
      const id = maps[slot];
      if (imgs.stored.indexOf(id) < 0 && imgs.urls[id] && hooks.uploadImage) hooks.uploadImage(id, imgs.urls[id]);
    });
    if (hooks.saveMaterial) hooks.saveMaterial(key, settings, mats.seq);
  }

  // ---- Ảnh PBR.
  // Mọi khóa vật liệu đang dùng ảnh id (để vẽ lại khi ảnh tải xong).
  function keysUsingImage(id) {
    const keys = new Set(Object.keys(mats.settings).concat(Object.keys(mats.local)));
    return Array.from(keys).filter((key) => {
      const s = effective(key);
      return s && s.maps && Object.keys(s.maps).some((slot) => s.maps[slot] === id);
    });
  }

  function loadImage(id) {
    if (imgs.textures.has(id) || !imgs.urls[id]) return;
    const image = new Image();
    image.onload = () => {
      if (!imgs.urls[id] || imgs.textures.has(id)) return;
      const texture = new THREE.Texture(image);
      texture.flipY = false; // như texture của GLB (tọa độ ảnh gốc ở góc trên trái)
      texture.needsUpdate = true;
      imgs.textures.set(id, texture);
      keysUsingImage(id).forEach(updateMaterial);
      mats.shown = null;
      renderMaterials();
    };
    image.onerror = () => setMsg('Không đọc được một ảnh vật liệu đã lưu trong model.', true);
    image.src = imgs.urls[id];
  }

  // Ảnh không còn thiết lập nào dùng: trả bộ nhớ.
  function pruneImages() {
    const keep = new Set(VGDRenderMaterials.imageIds(Object.assign({}, mats.settings, mats.local)));
    Object.keys(imgs.urls).forEach((id) => {
      if (keep.has(id)) return;
      delete imgs.urls[id];
      delete imgs.requested[id];
      if (imgs.textures.has(id)) {
        imgs.textures.get(id).dispose();
        imgs.textures.delete(id);
      }
    });
  }

  // Ảnh người dùng chọn: thu về cạnh dài ≤ MAP_MAX. Ảnh PNG có điểm trong suốt giữ PNG (lá cây cần kênh trong suốt),
  // còn lại JPEG cho nhẹ (ảnh lưu trong model).
  function readMapImage(file, done) {
    const start = (src) => {
      const image = new Image();
      image.onerror = () => done(null);
      image.onload = () => {
        const scale = Math.min(1, MAP_MAX / Math.max(image.width, image.height));
        const canvas = document.createElement('canvas');
        canvas.width = Math.max(1, Math.round(image.width * scale));
        canvas.height = Math.max(1, Math.round(image.height * scale));
        const ctx = canvas.getContext('2d');
        ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
        let alpha = false;
        if (/png/i.test(file.type)) {
          const data = ctx.getImageData(0, 0, canvas.width, canvas.height).data;
          for (let i = 3; i < data.length && !alpha; i += 4) alpha = data[i] < 250;
        }
        done(alpha ? canvas.toDataURL('image/png') : canvas.toDataURL('image/jpeg', 0.92));
      };
      image.src = src;
    };
    if (file.url) {
      start(file.url); // ảnh thư viện: data URL Ruby gửi
      return;
    }
    const reader = new FileReader();
    reader.onerror = () => done(null);
    reader.onload = () => start(reader.result);
    reader.readAsDataURL(file);
  }

  function newImageId() {
    return 'i' + Date.now().toString(36) + Math.floor(Math.random() * 46656).toString(36);
  }

  // Thêm ảnh cho vật liệu đang chọn: slot null = nhận ô theo tên file (bộ ảnh PBR), không thì gán vào ô đó. Vật liệu chưa
  // có mẫu thì lấy mẫu Chung.
  function addMapFiles(files, slot, source) {
    const key = mats.selected;
    if (!key) return;
    const found = slot ? { slots: {}, normalDx: undefined, unknown: [] } : VGDRenderMaterials.detectSlots(files.map((f) => f.name));
    if (slot) found.slots[slot] = 0;
    const indexes = Array.from(new Set(Object.keys(found.slots).map((s) => found.slots[s])));
    const skipped = found.unknown.map((i) => files[i].name);
    if (!indexes.length) {
      setMsg('Không nhận ra ảnh nào theo tên file (cần chữ như _color, _normal, _rough, _metal, _ao trong tên).', true);
      return;
    }
    const ids = {};
    let left = indexes.length;
    let failed = 0;
    indexes.forEach((index) => {
      readMapImage(files[index], (url) => {
        if (url) {
          const id = newImageId();
          imgs.urls[id] = url;
          ids[index] = id;
          loadImage(id);
        } else failed += 1;
        left -= 1;
        if (left) return;
        const patch = {};
        Object.keys(found.slots).forEach((s) => { if (ids[found.slots[s]]) patch[s] = ids[found.slots[s]]; });
        if (!Object.keys(patch).length) {
          setMsg('Không đọc được ảnh đã chọn.', true);
          return;
        }
        const info = materialInfo(key);
        const current = effective(key) || VGDRenderMaterials.create('generic', { alpha: info ? info.alpha : 1 }, null);
        const normalDx = patch.normal ? (slot ? undefined : found.normalDx) : undefined;
        const r = VGDRenderMaterials.setMaps(current, patch, normalDx);
        if (!r.ok) {
          setMsg(r.reason, true);
          return;
        }
        commitMaterial(key, r.settings);
        const names = Object.keys(patch).map((s) => VGDRenderMaterials.MAP_LABELS[s]).join(', ');
        const notes = [];
        if (skipped.length) notes.push('bỏ qua ' + skipped.join(', ') + ' (không nhận ra)');
        if (failed) notes.push(failed + ' ảnh không đọc được');
        setMsg('Đã gán ảnh: ' + names + (source ? ' (' + source + ')' : '') + (notes.length ? '; ' + notes.join('; ') : '') + '.', notes.length > 0);
      });
    });
  }

  function chooseMapFile(slot) {
    el['rd-mat-file'].dataset.slot = slot;
    el['rd-mat-file'].click();
  }

  function removeMap(slot) {
    const key = mats.selected;
    const patch = {};
    patch[slot] = null;
    const r = VGDRenderMaterials.setMaps(effective(key), patch);
    if (r.ok) commitMaterial(key, r.settings);
  }

  const LIB_NAMES = { polyhaven: 'Poly Haven', ambientcg: 'ambientCG' };

  function librarySearch(page) {
    if (!hooks.librarySearch) return;
    lib.seq = ++libSeq;
    lib.source = el['rd-lib-source'].value;
    lib.query = el['rd-lib-q'].value.trim();
    lib.page = page;
    if (!page) lib.items = [];
    lib.busy = true;
    lib.getting = null;
    el['rd-lib-status'].textContent = 'Đang tìm trên ' + LIB_NAMES[lib.source] + '...';
    renderLibrary();
    hooks.librarySearch({ seq: lib.seq, source: lib.source, query: lib.query, page: page });
  }

  function libraryGet(item) {
    if (!mats.selected) {
      setMsg('Chọn vật liệu trước (bấm lên vật thể hoặc chọn trong danh sách) rồi bấm Gán.', true);
      return;
    }
    if (!hooks.libraryGet) return;
    lib.seq = ++libSeq;
    const source = item.source || lib.source;
    lib.getting = { id: item.id, name: item.name, key: mats.selected, source: source };
    lib.files = [];
    lib.parts = '';
    el['rd-lib-status'].textContent = 'Đang tải ' + item.name + ' (' + LIB_NAMES[source] + ')...';
    renderLibrary();
    hooks.libraryGet({ seq: lib.seq, source: source, id: item.id, zip: item.zip || null });
  }

  function renderLibrary() {
    const list = el['rd-lib-list'];
    list.textContent = '';
    favShown('mats', lib.items).forEach((item) => {
      const li = document.createElement('li');
      li.className = 'rd-lib-item';
      const thumb = document.createElement('img');
      thumb.className = 'rd-lib-thumb';
      thumb.alt = '';
      thumb.loading = 'lazy';
      if (/^https:\/\//.test(item.thumb || '')) thumb.src = item.thumb;
      const name = document.createElement('span');
      name.className = 'rd-lib-name';
      name.textContent = item.name;
      const use = document.createElement('button');
      use.type = 'button';
      use.className = 'rd-reset rd-lib-use';
      use.textContent = lib.getting && lib.getting.id === item.id ? 'Đang tải...' : 'Gán';
      use.disabled = !!lib.getting;
      use.title = 'Tải bộ ảnh của ' + item.name + ' và gán cho vật liệu đang chọn';
      use.addEventListener('click', () => libraryGet(item));
      li.appendChild(thumb);
      li.appendChild(name);
      li.appendChild(use);
      li.appendChild(favButton(item.source || lib.source, item));
      list.appendChild(li);
    });
    el['rd-lib-more'].hidden = favs.only.mats || !lib.more || lib.busy;
    el['rd-lib-search'].disabled = lib.busy;
  }

  // ---- Yêu thích (như D5): sao trên từng mục của ba thư viện, nút lọc Yêu thích. Xin Ruby danh sách khi mở thư viện lần
  // đầu, mỗi lần đánh / bỏ sao gửi cả danh sách để Ruby ghi (favorites.json cạnh thư mục tải về).
  const FAV_KIND = { polyhaven: 'mats', ambientcg: 'mats', polyhaven_hdri: 'hdri', polyhaven_model: 'assets' };
  const FAV_STATUS = { mats: 'rd-lib-status', hdri: 'rd-hdri-status', assets: 'rd-asset-status' };

  function askFavorites() {
    if (favs.asked) return;
    favs.asked = true;
    if (hooks.requestFavorites) hooks.requestFavorites();
    else favs.loaded = true;
  }

  function isFav(source, id) {
    return favs.items.some((f) => f.source === source && f.id === id);
  }

  function favList(kind) {
    return favs.items.filter((f) => FAV_KIND[f.source] === kind);
  }

  function favShown(kind, items) {
    return favs.only[kind] ? favList(kind) : items;
  }

  function favStatus(kind) {
    const n = favList(kind).length;
    el[FAV_STATUS[kind]].textContent = n ? n + ' mục yêu thích.' : 'Chưa có mục yêu thích. Bấm ☆ cạnh một mục để thêm.';
  }

  function renderLibraries() {
    renderLibrary();
    renderHdriLibrary();
    renderAssets();
  }

  function favButton(source, item) {
    const on = isFav(source, item.id);
    const star = document.createElement('button');
    star.type = 'button';
    star.className = 'rd-lib-star';
    star.textContent = on ? '★' : '☆';
    star.setAttribute('aria-pressed', on ? 'true' : 'false');
    star.disabled = !favs.loaded;
    star.title = on ? 'Bỏ ' + item.name + ' khỏi Yêu thích' : 'Thêm ' + item.name + ' vào Yêu thích';
    star.addEventListener('click', () => toggleFav(source, item));
    return star;
  }

  function toggleFav(source, item) {
    if (isFav(source, item.id)) {
      favs.items = favs.items.filter((f) => !(f.source === source && f.id === item.id));
    } else {
      const fav = { source: source, id: item.id, name: item.name, thumb: item.thumb || '' };
      if (item.zip) fav.zip = item.zip;
      favs.items.push(fav);
    }
    if (hooks.saveFavorites) hooks.saveFavorites({ items: favs.items });
    if (favs.only[FAV_KIND[source]]) favStatus(FAV_KIND[source]);
    renderLibraries();
  }

  // Bật lọc: nhớ lời báo của kết quả tìm để trả lại khi tắt.
  function setFavOnly(kind) {
    favs.only[kind] = !favs.only[kind];
    el[kind === 'mats' ? 'rd-lib-fav' : kind === 'hdri' ? 'rd-hdri-fav' : 'rd-asset-fav'].setAttribute('aria-pressed', favs.only[kind] ? 'true' : 'false');
    if (favs.only[kind]) {
      favs.status[kind] = el[FAV_STATUS[kind]].textContent;
      favStatus(kind);
    } else if (favs.status[kind] !== undefined) {
      el[FAV_STATUS[kind]].textContent = favs.status[kind];
    }
    renderLibraries();
  }

  // Ruby gửi {items} (đọc từ máy) hoặc {error} (không ghi được).
  function onFavorites(data) {
    const d = data || {};
    if (d.error) {
      setMsg(String(d.error), true);
      return;
    }
    favs.loaded = true;
    favs.items = (Array.isArray(d.items) ? d.items : []).filter((f) => f && FAV_KIND[f.source] && typeof f.id === 'string').map((f) => {
      const fav = { source: f.source, id: f.id, name: String(f.name || f.id), thumb: String(f.thumb || '') };
      if (typeof f.zip === 'string') fav.zip = f.zip;
      return fav;
    });
    ['mats', 'hdri', 'assets'].forEach((kind) => { if (favs.only[kind]) favStatus(kind); });
    renderLibraries();
  }

  // Xem trước khi đang kéo thanh trượt / chọn màu: áp lên khung, chưa lưu (lưu khi nhả chuột).
  function previewMaterial(key, settings) {
    mats.local[key] = settings;
    updateMaterial(key);
  }

  function chooseTemplate(templateId) {
    const key = mats.selected;
    if (!key) return;
    if (!templateId) {
      commitMaterial(key, null);
      return;
    }
    const info = materialInfo(key);
    commitMaterial(key, VGDRenderMaterials.create(templateId, { alpha: info ? info.alpha : 1 }, effective(key)));
  }

  function changeField(name, value, commit) {
    const key = mats.selected;
    const r = VGDRenderMaterials.set(effective(key), name, value);
    if (!r.ok) {
      if (commit) {
        setMsg(r.reason, true);
        mats.shown = null;
        renderMaterials(); // ô số gõ sai: trả về giá trị đang dùng
      }
      return;
    }
    if (commit) commitMaterial(key, r.settings);
    else previewMaterial(key, r.settings);
  }

  function numberText(value) {
    return String(Math.round(value * 100) / 100).replace('.', ',');
  }

  function fieldRow(name, settings, info) {
    const field = VGDRenderMaterials.FIELDS[name] || VGDRenderMaterials.COMMON[name];
    const value = VGDRenderMaterials.COMMON[name] ? VGDRenderMaterials.common(settings)[name] : settings[name];
    const row = document.createElement('div');
    row.className = 'rd-row';
    row.title = field.tip;
    const label = document.createElement('span');
    label.className = 'rd-label';
    label.textContent = field.label;
    row.appendChild(label);
    if (field.type === 'color') {
      const line = document.createElement('span');
      line.className = 'rd-color';
      const picker = document.createElement('input');
      picker.type = 'color';
      picker.dataset.field = name;
      picker.setAttribute('aria-label', field.label);
      picker.value = value || (name === 'color' && info ? info.color : '#ffffff');
      picker.disabled = value === null;
      picker.addEventListener('input', () => changeField(name, picker.value, false));
      picker.addEventListener('change', () => changeField(name, picker.value, true));
      const follow = document.createElement('label');
      follow.className = 'rd-check';
      const box = document.createElement('input');
      box.type = 'checkbox';
      box.dataset.field = name + '-follow';
      box.checked = value === null;
      box.addEventListener('change', () => changeField(name, box.checked ? null : picker.value, true));
      follow.appendChild(box);
      follow.appendChild(document.createTextNode(name === 'color' ? ' Theo SketchUp' : ' Tự động'));
      line.appendChild(picker);
      line.appendChild(follow);
      row.appendChild(line);
      return row;
    }
    const line = document.createElement('span');
    line.className = 'rd-slider';
    const range = document.createElement('input');
    range.type = 'range';
    range.min = field.min;
    range.max = field.max;
    range.step = field.step;
    range.value = value;
    range.dataset.field = name;
    range.setAttribute('aria-label', field.label);
    range.addEventListener('input', () => { num.value = numberText(Number(range.value)); changeField(name, Number(range.value), false); });
    range.addEventListener('change', () => changeField(name, Number(range.value), true));
    const box = document.createElement('span');
    box.className = 'rd-value';
    const num = document.createElement('input');
    num.type = 'text';
    num.inputMode = 'decimal';
    num.dataset.field = name + '-num';
    num.setAttribute('aria-label', field.label + ' (số)');
    num.value = numberText(value);
    num.addEventListener('change', () => changeField(name, Number(num.value.replace(',', '.')), true));
    num.addEventListener('keydown', (event) => {
      event.stopPropagation(); // phím W A S D trong ô số không được điều khiển camera
      if (event.key === 'Enter') num.blur();
    });
    box.appendChild(num);
    line.appendChild(range);
    line.appendChild(box);
    row.appendChild(line);
    return row;
  }

  function groupLabel(text) {
    const label = document.createElement('span');
    label.className = 'group-label rd-mat-group';
    label.textContent = text;
    return label;
  }

  function smallButton(text, title, onClick) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.textContent = text;
    btn.title = title;
    btn.addEventListener('click', onClick);
    return btn;
  }

  // Bảng ảnh PBR và cách trải ảnh của vật liệu đang chọn.
  function mapRows(settings, info) {
    const c = VGDRenderMaterials.common(settings);
    const rows = [groupLabel('Ảnh vật liệu (PBR)')];
    const pickAll = smallButton('Chọn bộ ảnh...', 'Chọn nhiều ảnh cùng lúc (màu, normal, nhám, kim loại, AO...): tự nhận ô theo tên file',
                                () => el['rd-mat-files'].click());
    pickAll.className = 'rd-reset';
    pickAll.id = 'rd-mat-pickall';
    rows.push(pickAll);
    const list = document.createElement('ul');
    list.className = 'rd-maps';
    VGDRenderMaterials.MAP_SLOTS.forEach((slot) => {
      const li = document.createElement('li');
      li.dataset.slot = slot;
      const name = document.createElement('span');
      name.className = 'rd-map-name';
      name.textContent = VGDRenderMaterials.MAP_LABELS[slot];
      const state = document.createElement('span');
      state.className = 'rd-map-state';
      const id = c.maps[slot];
      state.textContent = id ? (imgs.textures.has(id) ? 'có ảnh' : imgs.urls[id] || imgs.requested[id] ? 'đang tải' : 'thiếu ảnh')
        : slot === 'color' && info.texture ? 'texture SketchUp' : 'chưa có';
      li.appendChild(name);
      li.appendChild(state);
      li.appendChild(smallButton('Chọn', 'Chọn ảnh cho ô ' + VGDRenderMaterials.MAP_LABELS[slot], () => chooseMapFile(slot)));
      if (id) li.appendChild(smallButton('Bỏ', 'Bỏ ảnh ở ô này', () => removeMap(slot)));
      list.appendChild(li);
    });
    rows.push(list);
    if (c.maps.normal) {
      rows.push(fieldRow('normalScale', settings, info));
      const dx = document.createElement('label');
      dx.className = 'rd-check';
      dx.title = 'Ảnh Normal xuất cho DirectX (tên thường có DX): đảo kênh xanh lá cho đúng chiều lồi lõm';
      const box = document.createElement('input');
      box.type = 'checkbox';
      box.dataset.field = 'normalDx';
      box.checked = c.normalDx;
      box.addEventListener('change', () => changeField('normalDx', box.checked, true));
      dx.appendChild(box);
      dx.appendChild(document.createTextNode(' Ảnh Normal kiểu DirectX'));
      rows.push(dx);
    }
    rows.push(groupLabel('Trải ảnh'));
    ['uvScale', 'uvRotate', 'uvOffsetX', 'uvOffsetY'].forEach((name) => rows.push(fieldRow(name, settings, info)));
    if (!info.texture) rows.push(fieldRow('boxSize', settings, info));
    return rows;
  }

  function materialItem(info) {
    const li = document.createElement('li');
    li.className = 'rd-item rd-mat-item';
    li.dataset.key = info.key;
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'rd-item-name';
    btn.setAttribute('aria-pressed', info.key === mats.selected ? 'true' : 'false');
    const settings = effective(info.key);
    btn.title = info.name + (settings ? ' · ' + VGDRenderMaterials.label(settings.template) : ' · chưa chỉnh');
    const swatch = document.createElement('span');
    swatch.className = 'rd-swatch' + (info.texture ? ' textured' : '');
    swatch.style.background = info.color;
    btn.appendChild(swatch);
    btn.appendChild(document.createTextNode(info.name));
    if (settings) {
      const tag = document.createElement('span');
      tag.className = 'rd-mat-tag';
      tag.textContent = VGDRenderMaterials.label(settings.template);
      btn.appendChild(tag);
    }
    btn.addEventListener('click', () => selectMaterial(info.key));
    li.appendChild(btn);
    return li;
  }

  function renderMaterials() {
    if (!stage) return;
    syncPropsTab();
    el['rd-mat-list'].replaceChildren(...mats.list.map(materialItem));
    el['rd-mat-empty'].hidden = mats.list.length > 0;
    el['rd-mat-empty'].textContent = mats.loaded ? 'Model chưa có vật liệu nào.' : 'Đang đọc danh sách...';
    const info = mats.selected ? materialInfo(mats.selected) : null;
    el['rd-mat-edit'].hidden = !info;
    el['rd-mat-hint'].hidden = !!info;
    if (!info) return;
    const settings = effective(info.key);
    el['rd-mat-writeback'].disabled = !canWriteBack(info.key);
    const shown = JSON.stringify([info, settings, imgs.textures.size, Object.keys(imgs.urls).length]);
    if (mats.shown === shown) return; // không vẽ lại bảng đang kéo
    mats.shown = shown;
    el['rd-mat-swatch'].className = 'rd-swatch' + (info.texture ? ' textured' : '');
    el['rd-mat-swatch'].style.background = info.color;
    el['rd-mat-name'].textContent = info.name;
    el['rd-mat-template'].value = settings ? settings.template : '';
    el['rd-mat-reset'].disabled = !settings;
    el['rd-mat-fields'].replaceChildren(...(settings ? VGDRenderMaterials.TEMPLATES[settings.template].fields.map((name) => fieldRow(name, settings, info))
      .concat(mapRows(settings, info)) : []));
  }

  function navSettingsChanged() {
    writeJson(NAV_KEY, nav.settings());
    applyExposure();
    updateClipping();
    syncPanel();
    // Chỉ hiện dấu Tốc độ khi tốc độ đổi (đổi góc mở, phơi sáng... không hiện, từ 0.20.0-beta.46).
    if (nav.state.speed !== shownSpeed) showSpeed();
    shownSpeed = nav.state.speed;
    markLookState();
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
      stage.querySelectorAll('.rd-slider input[type="range"][data-key="' + key + '"]').forEach((range) => {
        if (document.activeElement !== range) range.value = values[key];
      });
      stage.querySelectorAll('.rd-value input[data-key="' + key + '"]').forEach((num) => {
        if (document.activeElement !== num) num.value = formatValue(key, values[key]);
      });
    });
    const walk = nav.state.mode === 'walk';
    el['rd-nav-free'].setAttribute('aria-pressed', walk ? 'false' : 'true');
    el['rd-nav-walk'].setAttribute('aria-pressed', walk ? 'true' : 'false');
    el['rd-persp'].setAttribute('aria-pressed', nav.state.twoPoint ? 'false' : 'true');
    el['rd-twopoint'].setAttribute('aria-pressed', nav.state.twoPoint ? 'true' : 'false');
    if (document.activeElement !== el['rd-mm-num']) el['rd-mm-num'].value = (FOCAL_HALF / Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2)).toFixed(1).replace('.', ',');
    syncLevel();
  }

  // ---- Tiêu cự và tầm mắt (bảng Camera, từ 0.20.0-beta.56 như D5 2.9). Tiêu cự quy về máy full-frame 36 × 24 mm theo
  // chiều dọc (cùng chiều với Góc nhìn): mm = FOCAL_HALF / tan(FOV / 2).
  const FOCAL_HALF = 12; // nửa chiều cao khổ phim 24 mm

  function setFocal(text) {
    const mm = Number(String(text).replace(',', '.'));
    if (!isFinite(mm) || mm <= 0) return false;
    return nav.set('fov', THREE.MathUtils.radToDeg(2 * Math.atan(FOCAL_HALF / mm)));
  }

  // Tầm mắt: độ cao máy ảnh trên mặt thấp nhất của model (m); null khi chưa có model.
  function eyeLevel() {
    return bounds && !bounds.isEmpty() ? camera.position.y - bounds.min.y : null;
  }

  function syncLevel() {
    const level = eyeLevel();
    el['rd-level-num'].disabled = level === null;
    if (document.activeElement !== el['rd-level-num']) el['rd-level-num'].value = level === null ? '' : level.toFixed(2).replace('.', ',');
  }

  // Nâng / hạ máy ảnh tới tầm mắt mới, giữ hướng nhìn và vị trí ngang.
  function setEyeLevel(text) {
    const level = eyeLevel();
    const v = Number(String(text).replace(',', '.'));
    if (level === null || String(text).trim() === '' || !isFinite(v)) return false;
    pushBack();
    camera.position.y += v - level;
    nav.apply();
    updateClipping();
    syncLevel();
    dirty = true;
    return true;
  }

  // ---- Về góc trước (như D5 Back to Previous View): mỗi lần nhảy góc (Vừa khung, Scene, góc đã lưu, phóng tới vật, Góc
  // SketchUp, tầm mắt) giữ góc trước đó; tối đa BACK_LIMIT góc.
  const BACK_LIMIT = 20;
  const backStack = [];

  function pushBack() {
    if (!camera || !nav) return;
    const v = currentView();
    backStack.push(v);
    if (backStack.length > BACK_LIMIT) backStack.shift();
    if (el['rd-nav-back']) el['rd-nav-back'].disabled = false;
  }

  function backView() {
    const v = backStack.pop();
    el['rd-nav-back'].disabled = !backStack.length;
    if (!v) return;
    stopFly();
    applyCamera(v.eye, v.target, v.fov, v.two_point);
    dirty = true;
  }

  // Khóa điều hướng (không nhớ cho lần mở sau): dấu ở trên khung cho biết vì sao chuột không xoay.
  function setNavLock(on) {
    nav.setLocked(on);
    el['rd-nav-lock'].setAttribute('aria-pressed', on ? 'true' : 'false');
    el['rd-lock-badge'].hidden = !on;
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

  // ---- Môi trường: mặt trời theo ngày giờ và vị trí (VGDRenderEnv). Thiết lập đang dùng = bản đang chỉnh hoặc bản Ruby.
  function envSettings() {
    if (env.frame) return env.frame;
    return VGDRenderEnv.normalize(env.local || env.scene || env.settings);
  }

  function applyEnv() {
    if (!sun) return;
    const settings = envSettings();
    const r = VGDRenderEnv.resolveSun(settings, env.geo, env.sketchup);
    const look = VGDRenderEnv.sunLook(r.elevation, settings.sun.intensity);
    const skyLook = VGDRenderEnv.skyLook(settings.sky.mode);
    env.sun = { elevation: r.elevation, azimuth: r.azimuth, month: r.month, day: r.day, hour: r.hour, follow: r.follow, look: look };
    sunDir.fromArray(r.vector).normalize();
    sun.color.setRGB(look.color[0], look.color[1], look.color[2]).convertSRGBToLinear();
    sun.intensity = look.sun * skyLook.sun;
    sun.visible = look.up && sun.intensity > 0;
    shadowFit.soft = skyLook.shadowRadius;
    hemi.intensity = look.ambient * skyLook.ambient;
    applySky(settings, look, skyLook);
    applyFog(settings, look);
    applyPost(settings);
    applyExposure();
    fitShadow();
    probe.stale = true;
    dirty = true;
  }

  function backgroundColor() {
    return new THREE.Color(BACKGROUND).convertSRGBToLinear();
  }

  // Nền và môi trường (ánh sáng, phản chiếu) theo bầu trời đang chọn. HDRI chưa tải xong: tạm dùng Phòng chụp.
  function applySky(settings, look, skyLook) {
    const s = settings.sky;
    let map = studioMap;
    let bg = null;
    let strength = look.env * skyLook.env * s.strength;
    scene.environmentRotation.set(0, 0, 0);
    scene.backgroundRotation.set(0, 0, 0);
    sky.wanted = '';
    if (skyLook.sky) {
      sky.wanted = s.mode + '|' + sunDir.toArray().map((v) => v.toFixed(3)).join();
      if (sky.rt && sky.key.split('|')[0] === s.mode) {
        map = sky.rt.texture;
        bg = sky.cube.texture;
      }
    } else if (s.mode === 'hdri') {
      const tex = hdriTexture(s.hdri);
      if (tex) {
        map = tex;
        bg = tex;
        strength = s.strength; // HDRI đã có sáng tối riêng: không theo giờ
        const rot = s.rotation * Math.PI / 180;
        scene.environmentRotation.set(0, rot, 0);
        scene.backgroundRotation.set(0, rot, 0);
      }
    }
    envBase.map = map;
    envBase.strength = strength;
    envBase.rot = scene.environmentRotation.y;
    scene.background = bg && s.background ? bg : backgroundColor();
    scene.backgroundIntensity = s.mode === 'hdri' ? s.strength : 1;
    applyBounce(settings);
  }

  function bounceOn(settings) {
    return !!(settings.bounce.on && probe.rt && probeOn());
  }

  // Môi trường đang dùng: ảnh chụp tại máy ảnh (ánh sáng hắt) hoặc môi trường gốc.
  function applyBounce(settings) {
    if (!envBase.map) return;
    const s = settings || envSettings();
    if (bounceOn(s)) {
      scene.environment = probe.rt.texture;
      scene.environmentIntensity = s.bounce.strength; // ảnh chụp đã là độ sáng thật của cảnh
      scene.environmentRotation.set(0, 0, 0); // chụp theo hướng thế giới
    } else useBaseEnv();
    dirty = true;
  }

  function useBaseEnv() {
    scene.environment = envBase.map;
    scene.environmentIntensity = envBase.strength;
    scene.environmentRotation.set(0, envBase.rot, 0);
  }

  // Dựng lại bầu trời vật lý khi cần (gọi trong vòng vẽ, không dựng nhiều lần trong một khung).
  function updateSkyMaps() {
    if (!sky.wanted || sky.wanted === sky.key) return;
    const settings = envSettings();
    const params = VGDRenderEnv.skyLook(settings.sky.mode).sky;
    if (!params) return;
    if (!sky.mesh) {
      sky.mesh = new THREE.Sky();
      sky.mesh.scale.setScalar(400);
      sky.scene = new THREE.Scene();
      sky.scene.add(sky.mesh);
      sky.cube = new THREE.WebGLCubeRenderTarget(512, { type: THREE.HalfFloatType });
      sky.camera = new THREE.CubeCamera(1, 1000, sky.cube);
    }
    const u = sky.mesh.material.uniforms;
    Object.keys(params).forEach((key) => { if (u[key]) u[key].value = params[key]; });
    u.sunPosition.value.copy(sunDir);
    sky.camera.update(renderer, sky.scene);
    const old = sky.rt;
    sky.rt = pmrem.fromCubemap(sky.cube.texture);
    if (old) old.dispose();
    sky.key = sky.wanted;
    applyEnv();
  }

  // ---- Hậu kỳ: AO (GTAOPass) và tỏa sáng (UnrealBloomPass), tông màu và sRGB làm ở OutputPass cuối.
  function postOn(settings) {
    return !!(quality && quality.effects && (['ao', 'bloom', 'ssr', 'smaa', 'dof', 'vignette', 'flare', 'chroma'].some((key) => settings[key].on) ||
      VGDRenderEnv.gradeOn(settings.grade)));
  }

  function ensurePost() {
    if (post.composer) return;
    const size = renderer.getSize(new THREE.Vector2());
    // 4 mẫu khử răng cưa như khi vẽ thẳng (antialias), không thì bật hậu kỳ là cạnh bị răng cưa.
    const target = new THREE.WebGLRenderTarget(1, 1, { type: THREE.HalfFloatType, samples: 4 });
    post.composer = new THREE.EffectComposer(renderer, target);
    post.composer.setPixelRatio(renderer.getPixelRatio());
    post.composer.setSize(size.x, size.y);
    post.render = new THREE.RenderPass(scene, camera);
    post.gtao = new THREE.GTAOPass(scene, camera, size.x, size.y);
    post.bloom = new THREE.UnrealBloomPass(new THREE.Vector2(size.x, size.y), 0.3, 0.4, 0.85);
    post.output = new THREE.OutputPass();
    [post.render, post.gtao, post.bloom, post.output].forEach((pass) => post.composer.addPass(pass));
    post.composer.setSize(size.x, size.y); // đặt cỡ cho các lượt vừa thêm
  }

  function applyPost(settings) {
    // Đã có bộ hậu kỳ thì luôn cập nhật từng lượt (kể cả khi vừa tắt hết), để lần bật lại không còn lượt cũ đang bật.
    if (!camera || (!postOn(settings) && !post.composer)) return;
    ensurePost();
    post.gtao.enabled = settings.ao.on;
    post.gtao.blendIntensity = settings.ao.intensity;
    post.gtao.updateGtaoMaterial({ radius: settings.ao.radius, samples: quality.aoSamples });
    post.gtao.updatePdMaterial({ samples: quality.aoSamples });
    post.bloom.enabled = settings.bloom.on;
    post.bloom.strength = settings.bloom.strength;
    post.bloom.threshold = settings.bloom.threshold;
    post.bloom.radius = settings.bloom.radius;
    const size = renderer.getSize(new THREE.Vector2());
    const ratio = renderer.getPixelRatio();
    let added = false;
    const make = (key, on, create) => { // lượt nặng chỉ tạo khi lần đầu bật
      if (on && !post[key]) {
        post[key] = create();
        added = true;
      }
      if (post[key]) post[key].enabled = on;
      return post[key];
    };
    const ssr = make('ssr', settings.ssr.on, () => {
      const pass = new THREE.SSRPass({ renderer: renderer, scene: scene, camera: camera, width: size.x * ratio, height: size.y * ratio, selects: post.ssrSelects });
      pass.beautyRenderTarget.depthTexture.type = THREE.UnsignedIntType; // 16 bit không đủ cho mặt cắt 0,05 đến 5000 m
      return pass;
    });
    if (ssr) {
      ssr.opacity = settings.ssr.opacity;
      ssr.maxDistance = settings.ssr.distance;
      ssr.thickness = settings.ssr.thickness;
    }
    post.render.enabled = !settings.ssr.on; // SSR tự vẽ cảnh
    const dof = make('dof', settings.dof.on, () => new THREE.BokehPass(scene, camera, {}));
    if (dof) { // nhòe = (khoảng lấy nét - độ sâu) × aperture, tối đa maxblur (tỉ lệ khung)
      dof.uniforms.focus.value = settings.dof.focus;
      dof.uniforms.aperture.value = settings.dof.blur * DOF_APERTURE;
      dof.uniforms.maxblur.value = DOF_MAXBLUR[0] + settings.dof.blur * DOF_MAXBLUR[1];
    }
    const vignette = make('vignette', settings.vignette.on, () => new THREE.ShaderPass(VIGNETTE_SHADER));
    if (vignette) {
      vignette.uniforms.darkness.value = settings.vignette.darkness;
      vignette.uniforms.offset.value = settings.vignette.offset;
    }
    const grade = make('grade', VGDRenderEnv.gradeOn(settings.grade), () => new THREE.ShaderPass(GRADE_SHADER));
    if (grade) {
      ['contrast', 'saturation', 'highlights', 'shadows', 'sharpen'].forEach((key) => { grade.uniforms[key].value = settings.grade[key]; });
      grade.uniforms.balance.value.fromArray(VGDRenderEnv.whiteBalance(settings.grade.kelvin, settings.grade.tint));
    }
    const flare = make('flare', settings.flare.on, () => new THREE.ShaderPass(FLARE_SHADER));
    if (flare) flare.enabled = settings.flare.on && flareState.visible > 0; // draw() tính lại khi góc nhìn đổi
    const chroma = make('chroma', settings.chroma.on, () => new THREE.ShaderPass(CHROMA_SHADER));
    if (chroma) chroma.uniforms.amount.value = settings.chroma.strength * CHROMA_SCALE;
    make('smaa', settings.smaa.on, () => new THREE.SMAAPass());
    // Thứ tự cố định; chỉnh màu, lóa, lệch màu, tối viền và SMAA sau OutputPass (làm trên màu đã ra màn hình).
    post.composer.passes = [post.render, post.ssr, post.gtao, post.dof, post.bloom, post.output, post.grade, post.flare, post.chroma, post.vignette,
      post.smaa].filter(Boolean);
    if (added) post.composer.setSize(size.x, size.y); // đặt cỡ cho lượt vừa tạo
  }

  // Lấy nét theo vật ở giữa khung: khoảng cách theo hướng nhìn (như độ sâu BokehPass dùng), không phải theo tia.
  function focusCenter() {
    const dir = camera.getWorldDirection(new THREE.Vector3());
    raycaster.setFromCamera(new THREE.Vector2(0, 0), camera);
    raycaster.near = 0;
    raycaster.far = Infinity;
    const hit = modelRoot ? raycaster.intersectObject(modelRoot, true)[0] : null;
    if (!hit) {
      setMsg('Giữa khung không có vật nào để lấy nét.');
      return;
    }
    changeEnv('dof', 'focus', hit.point.clone().sub(camera.position).dot(dir), true);
  }

  // SSRPass chỉ đọc thông số máy ảnh lúc tạo / đổi cỡ: chép lại trước mỗi lần vẽ (góc nhìn, mặt cắt gần, 2 điểm tụ đổi được).
  // Mặt phản chiếu chọn lại mỗi lần (vật liệu đổi được bất cứ lúc nào).
  function prepareSsr() {
    const u = post.ssr.ssrMaterial.uniforms;
    u.cameraNear.value = camera.near;
    u.cameraFar.value = camera.far;
    u.cameraProjectionMatrix.value.copy(camera.projectionMatrix);
    u.cameraInverseProjectionMatrix.value.copy(camera.projectionMatrixInverse);
    post.ssrSelects.length = 0;
    if (!modelRoot) return;
    modelRoot.traverse((obj) => {
      if (!obj.isMesh || !obj.visible) return;
      if ([].concat(obj.material).some((m) => m && (m.roughness < SSR_ROUGHNESS || m.metalness > 0.5))) post.ssrSelects.push(obj);
    });
  }

  // Mặt trời trên khung (uv cả ảnh, theo uvOffset / uvScale của mảnh khi xuất) và phần không bị che: dò 5 tia từ máy ảnh
  // tới mặt trời (giữa và 4 điểm lệch cỡ đĩa mặt trời). Chỉ khi nền là bầu trời có mặt trời (Trời quang, Chiều tà), mặt trời
  // trên chân trời và trước máy ảnh. Tia chỉ dò lại khi máy ảnh hay mặt trời đổi.
  function updateFlare(settings) {
    const pass = post.flare;
    const skyOk = (settings.sky.mode === 'clear' || settings.sky.mode === 'sunset') && settings.sky.background && sun.visible && sunDir.y > 0;
    const far = camera.position.clone().addScaledVector(sunDir, 1000);
    const ndc = far.clone().project(camera);
    const front = camera.getWorldDirection(new THREE.Vector3()).dot(sunDir) > 0 && Math.abs(ndc.x) < 1.5 && Math.abs(ndc.y) < 1.5;
    const key = [settings.flare.on, skyOk, front, camera.position.toArray(), sunDir.toArray()].join();
    if (key !== flareState.key) {
      flareState.key = key;
      let seen = 0;
      if (settings.flare.on && skyOk && front) {
        const u = new THREE.Vector3(0, 1, 0).cross(sunDir);
        if (u.lengthSq() < 1e-8) u.set(1, 0, 0);
        u.normalize();
        const v = sunDir.clone().cross(u).normalize();
        [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]].forEach((o) => {
          const dir = sunDir.clone().addScaledVector(u, o[0] * 0.005).addScaledVector(v, o[1] * 0.005).normalize();
          if (!hitFirst(camera.position, dir, Infinity)) seen++;
        });
      }
      flareState.visible = seen / 5;
    }
    const tile = [(ndc.x + 1) / 2, (ndc.y + 1) / 2];
    const off = pass.uniforms.uvOffset.value;
    const scale = pass.uniforms.uvScale.value;
    flareState.sun = [off.x + tile[0] * scale.x, off.y + tile[1] * scale.y];
    pass.uniforms.sun.value.fromArray(flareState.sun);
    const buffer = renderer.getDrawingBufferSize(new THREE.Vector2());
    pass.uniforms.aspect.value = (buffer.x / scale.x) / (buffer.y / scale.y);
    pass.uniforms.strength.value = settings.flare.strength * flareState.visible;
    pass.enabled = settings.flare.on && flareState.visible > 0;
  }

  // Phơi sáng của khung: ô Phơi sáng (EV) cộng mức Tự phơi sáng khi bật.
  function applyExposure() {
    if (!renderer || !nav) return; // applyEnv có thể chạy trước khi tạo điều hướng (nav đặt phơi sáng lúc tạo)
    const settings = envSettings();
    renderer.toneMappingExposure = Math.pow(2, nav.state.exposure + (settings.autoexp.on ? autoExp.ev : 0));
  }

  // Đo khung vừa vẽ (cùng lượt chạy, chưa trình bày nên đọc được không cần preserveDrawingBuffer) rồi chỉnh mức Tự phơi sáng
  // một bước. Trả true khi còn phải chỉnh (cần vẽ lại).
  function measureExposure() {
    if (!autoExp.ctx) {
      const c = document.createElement('canvas');
      c.width = 32;
      c.height = 18;
      autoExp.ctx = c.getContext('2d');
    }
    autoExp.ctx.drawImage(renderer.domElement, 0, 0, 32, 18);
    const px = autoExp.ctx.getImageData(0, 0, 32, 18).data;
    const lin = (v) => { const c = v / 255; return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); };
    let sum = 0;
    for (let i = 0; i < px.length; i += 4) sum += Math.log(0.2126 * lin(px[i]) + 0.7152 * lin(px[i + 1]) + 0.0722 * lin(px[i + 2]) + 1e-4);
    autoExp.measured = Math.exp(sum / (px.length / 4));
    // Đích nhân 2^(ô Phơi sáng): ô Phơi sáng là bù trừ thêm, nên Tự phơi sáng không kéo ngược mức bù đó.
    const target = AUTO_TARGET * Math.pow(2, nav.state.exposure);
    const step = THREE.MathUtils.clamp(Math.log2(target / autoExp.measured), -1, 1) * AUTO_RATE;
    if (Math.abs(step) < 0.03) return false;
    const ev = THREE.MathUtils.clamp(autoExp.ev + step, -AUTO_RANGE, AUTO_RANGE);
    if (ev === autoExp.ev) return false;
    autoExp.ev = ev;
    applyExposure();
    return true;
  }

  // Trước khi xuất: vẽ và đo tới khi mức Tự phơi sáng đứng yên (tối đa 12 lần), để mọi mảnh và mọi khung dùng chung một mức.
  function settleExposure() {
    if (!envSettings().autoexp.on) return;
    for (let i = 0; i < 12; i++) {
      draw();
      if (!measureExposure()) break;
    }
  }

  function draw(light) {
    syncMove.light = !!light;
    if (light) {
      syncMove.draws.light++;
      renderer.shadowMap.autoUpdate = false;
      const radius = sun.shadow.radius;
      sun.shadow.radius = -radius; // bán kính âm: shader lọc 5 điểm như Vừa (đỡ nặng lúc quay), không phải dịch lại shader
      renderer.render(scene, camera);
      sun.shadow.radius = radius;
      renderer.shadowMap.autoUpdate = true;
      return;
    }
    syncMove.draws.full++;
    const settings = envSettings();
    if (postOn(settings)) {
      if (!post.composer) applyPost(settings);
      if (post.ssr && post.ssr.enabled) prepareSsr();
      if (post.grade && post.grade.enabled) {
        const buffer = renderer.getDrawingBufferSize(new THREE.Vector2());
        post.grade.uniforms.texel.value.set(1 / buffer.x, 1 / buffer.y);
      }
      if (post.flare) updateFlare(settings);
      post.composer.render();
    } else renderer.render(scene, camera);
  }

  function postDebug() {
    const on = postOn(envSettings());
    return { on: on, created: !!post.composer, effects: !!(quality && quality.effects),
      ao: post.gtao ? { enabled: post.gtao.enabled, intensity: post.gtao.blendIntensity, radius: post.gtao.gtaoMaterial.uniforms.radius.value,
        samples: post.gtao.gtaoMaterial.defines.SAMPLES, pdSamples: post.gtao.pdSamples } : null,
      bloom: post.bloom ? { enabled: post.bloom.enabled, strength: post.bloom.strength, threshold: post.bloom.threshold, radius: post.bloom.radius } : null,
      ssr: post.ssr ? { enabled: post.ssr.enabled, opacity: post.ssr.opacity, maxDistance: post.ssr.maxDistance, thickness: post.ssr.thickness,
        selects: post.ssrSelects.length, renderPass: post.render.enabled } : null,
      smaa: post.smaa ? { enabled: post.smaa.enabled, last: post.composer.passes[post.composer.passes.length - 1] === post.smaa } : null,
      grade: post.grade ? { enabled: post.grade.enabled, contrast: post.grade.uniforms.contrast.value, saturation: post.grade.uniforms.saturation.value,
        highlights: post.grade.uniforms.highlights.value, shadows: post.grade.uniforms.shadows.value,
        balance: post.grade.uniforms.balance.value.toArray(), sharpen: post.grade.uniforms.sharpen.value,
        afterOutput: post.composer.passes.indexOf(post.grade) > post.composer.passes.indexOf(post.output) } : null,
      dof: post.dof ? { enabled: post.dof.enabled, focus: post.dof.uniforms.focus.value, aperture: post.dof.uniforms.aperture.value,
        maxblur: post.dof.uniforms.maxblur.value } : null,
      vignette: post.vignette ? { enabled: post.vignette.enabled, darkness: post.vignette.uniforms.darkness.value, offset: post.vignette.uniforms.offset.value,
        afterOutput: post.composer.passes.indexOf(post.vignette) > post.composer.passes.indexOf(post.output) } : null,
      passes: post.composer ? post.composer.passes.length : 0,
      order: post.composer ? post.composer.passes.map((pass) => Object.keys(post).filter((k) => post[k] === pass)[0] || '?') : [],
      flare: { enabled: !!post.flare && post.flare.enabled, visible: flareState.visible, sun: flareState.sun.slice(),
        strength: post.flare ? post.flare.uniforms.strength.value : 0 },
      chroma: post.chroma ? { enabled: post.chroma.enabled, strength: post.chroma.uniforms.amount.value / CHROMA_SCALE } : { enabled: false } };
  }

  // ---- Xuất ảnh (tab Xuất): vẽ lại góc đang xem ở cỡ lớn, từng mảnh (setViewOffset), mỗi mảnh cộng dồn nhiều khung lệch
  // dưới điểm ảnh (khử răng cưa), ghép vào một canvas rồi gửi Ruby ghi file từng đoạn (chờ Ruby trả lời mới gửi đoạn kế).
  function outSettings() {
    return VGDRenderOutput.normalize(readJson(OUT_KEY));
  }

  // Thiết lập của lần xuất: như bảng Ảnh, Tỉ lệ theo góc nhìn đang chọn khi góc đó có tỉ lệ riêng (từ 0.20.0-beta.45).
  function jobSettings() {
    const s = outSettings();
    const v = activeView();
    if (v && v.aspect) s.aspect = v.aspect;
    return s;
  }

  // Khung tỉ lệ trên khung xem (từ 0.20.0-beta.45, như D5): phần ngoài khung tối đi; ảnh, video xuất đúng phần trong khung.
  function updateFrame() {
    if (!stage) return;
    const w = el['rd-view'].clientWidth;
    const h = el['rd-view'].clientHeight;
    const f = VGDRenderOutput.frameFit(jobSettings().aspect, w, h);
    const box = el['rd-frame'];
    box.hidden = outMode === 'pano' || (f.w >= 1 && f.h >= 1); // ảnh 360° không theo khung xem
    box.style.left = Math.round(f.x * w) + 'px';
    box.style.top = Math.round(f.y * h) + 'px';
    box.style.width = Math.round(f.w * w) + 'px';
    box.style.height = Math.round(f.h * h) + 'px';
  }

  function outSize() {
    return VGDRenderOutput.dimensions(jobSettings(), el['rd-view'].clientWidth, el['rd-view'].clientHeight);
  }

  function outTile() {
    return out.tile || VGDRenderOutput.TILE;
  }

  function renderOut() {
    const s = jobSettings();
    const busy = !!out.job;
    OUT_SELECTS.forEach((key) => {
      el['rd-out-' + key].value = String(s[key]);
      el['rd-out-' + key].disabled = busy;
    });
    const path = s.engine === 'path';
    el['rd-out-spp'].disabled = busy || !path; // số mẫu chỉ của path tracing
    el['rd-out-denoise'].disabled = busy || !path;
    el['rd-out-adaptive'].disabled = busy || !path;
    const av = activeView();
    el['rd-out-aspect-for'].textContent = av ? 'Tỉ lệ lưu theo góc nhìn: ' + av.name + (av.aspect ? '.' : ' (chưa đặt, đang theo tỉ lệ chung).') :
      'Tỉ lệ chung (chưa chọn góc nhìn nào ở cột trái).';
    el['rd-out-aspect-clear'].hidden = !av;
    el['rd-out-aspect-clear'].disabled = busy;
    updateFrame();
    el['rd-out-samples'].disabled = busy || path; // path tracing tự lệch tia trong điểm ảnh, không cộng khung
    VGDRenderOutput.CHANNELS.forEach((c) => {
      el['rd-out-ch-' + c.id].setAttribute('aria-checked', s.channels.indexOf(c.id) >= 0 ? 'true' : 'false');
      el['rd-out-ch-' + c.id].disabled = busy;
    });
    const d = outSize();
    const n = VGDRenderOutput.tiles(d.width, d.height, outTile()).length;
    el['rd-out-info'].textContent = d.width + ' × ' + d.height + ' điểm ảnh' + (n > 1 ? ', vẽ ' + n + ' mảnh' : '') +
      (path ? ', vẽ bằng path tracing ' + (VGDRenderOutput.adaptiveOn(s.adaptive, s.spp) ? 'tối đa ' + s.spp + ' mẫu, ô đủ mịn thì dừng sớm' : s.spp + ' mẫu') + (s.denoise !== 'off' ? ', khử nhiễu ' + (s.denoise === 'high' ? 'Mạnh' : 'Nhẹ') : '') +
        ' (lâu, Hủy được giữa chừng)' : '') +
      (s.channels.length ? ', kèm ' + s.channels.length + ' ảnh kênh' : '') + '.';
    el['rd-out-image'].disabled = busy || !modelRoot;
    const v = videoSize();
    const flight = VGDRenderOutput.videoPath(videoCams(s, v), s.seconds, s.fps);
    el['rd-out-vinfo'].textContent = v.width + ' × ' + v.height + ', ' + (flight ? Math.round(flight.duration) + ' giây, ' + flight.frames + ' khung.' :
      (s.source === 'pages' ? 'Cần ít nhất 2 Scene SketchUp có lưu camera.' : 'Cần ít nhất 2 góc nhìn đã lưu (cột trái).'));
    el['rd-out-video'].disabled = busy || !modelRoot || !flight;
    const p = VGDRenderOutput.panoramaSize(s);
    el['rd-out-pinfo'].textContent = p.width + ' × ' + p.height + ' (2:1), ' + s.format.toUpperCase() + ', quanh vị trí máy ảnh, không kèm hậu kỳ.';
    el['rd-out-pano'].disabled = busy || !modelRoot;
    el['rd-out-image-q'].disabled = !modelRoot || !!queue.picking;
    el['rd-out-pano-q'].disabled = !modelRoot || !!queue.picking;
    el['rd-out-video-q'].disabled = !modelRoot || !!queue.picking || !flight;
    el['rd-out-run'].hidden = !busy;
    renderTimeline(s);
    renderQueue();
  }

  // Dải góc nhìn của chế độ Video: các góc camera bay qua theo thứ tự (góc đã lưu hoặc Scene có camera); bấm để nhảy tới.
  function renderTimeline(s) {
    const items = s.source === 'pages' ? views.pages.filter((p) => p.camera).map((p) => [p.name, () => goToPage(p), p.id]) :
      views.saved.map((v) => [v.name, () => goToView(v), v.id]);
    el['rd-out-timeline'].replaceChildren(...items.map((item) => {
      const li = document.createElement('li');
      const btn = button(item[0], 'Nhảy tới góc này', item[1], 'rd-out-shot');
      btn.prepend(thumbEl(item[2]));
      li.appendChild(btn);
      return li;
    }));
  }

  function videoSize() {
    return VGDRenderOutput.videoDimensions(jobSettings(), el['rd-view'].clientWidth, el['rd-view'].clientHeight);
  }

  // Các góc của video theo thứ tự: góc nhìn đã lưu, hoặc Scene SketchUp có camera (góc nhìn đổi theo tỉ lệ video).
  // Lưu riêng từng scene (từ 0.20.0-beta.51): mỗi góc mang thiết lập của Scene đó (nếu có), video trộn dần giữa hai Scene.
  function videoCams(s, size) {
    const cams = s.source === 'pages' ?
      views.pages.filter((p) => p.camera).map((p) => ({ eye: p.camera.eye, target: p.camera.target,
        fov: verticalFov(p.camera, size.width / size.height), look: p.look })) :
      views.saved.map((v) => ({ eye: v.eye, target: v.target, fov: v.fov, look: v.look }));
    return cams.map((c) => {
      const look = separate() ? VGDRenderLook.clean(c.look) : null;
      delete c.look;
      if (look) c.look = look;
      return c;
    });
  }

  // Thiết lập của từng góc video (cùng thứ tự với đường bay), góc chưa có thì dùng base; không góc nào có: null (giữ
  // thiết lập đang dùng như trước).
  function videoLooks(cams, base) {
    const list = (cams || []).filter((c) => c && c.eye && c.target && c.fov > 0); // như VGDRenderOutput.videoPath
    if (!list.some((c) => VGDRenderLook.clean(c.look))) return null;
    const fallback = base || currentLook();
    return list.map((c) => VGDRenderLook.clean(c.look) || fallback);
  }

  // Thiết lập tạm khi xuất (việc hàng chờ, từng khung video): đè lên thiết lập đang dùng, nhớ phơi sáng và mặt cắt gần cũ để
  // clearFrameLook trả lại. Đổi thẳng nav.state (không lưu trên máy như khi người dùng kéo).
  function setFrameLook(look) {
    if (!look) return;
    if (!frameBack) frameBack = { exposure: nav.state.exposure, clip: nav.state.clip };
    env.frame = look.env;
    nav.state.exposure = look.exposure;
    nav.state.clip = look.clip;
    applyExposure();
    updateClipping();
    applyEnv();
    updateSkyMaps();
  }

  function clearFrameLook() {
    if (!frameBack) return;
    const back = frameBack;
    frameBack = null;
    env.frame = null;
    nav.state.exposure = back.exposure;
    nav.state.clip = back.clip;
    applyExposure();
    updateClipping();
    applyEnv();
    renderEnv();
    syncPanel();
  }

  // Ảnh HDRI các thiết lập cần đã nạp xong (hoặc không đọc được) chưa; chưa thì xin nạp.
  function looksReady(looks) {
    return VGDRenderLook.hdris(looks).every((id) => !!hdriTexture(id) || !!hdri.failed[id]);
  }

  // Chữ tiến độ của lần xuất đang chạy. frac (0..1, có thì hiện thanh tiến trình và phần trăm) và stage (khâu: 'path',
  // 'image', 'pano', 'video', 'mp4', 'write'...): đổi khâu thì ước thời gian còn lại tính lại từ đầu khâu đó.
  function setOutProgress(text, frac, stage) {
    el['rd-out-progress'].textContent = text;
    const job = out.job;
    if (job) {
      const has = typeof frac === 'number' && isFinite(frac);
      const prev = has && job.stage === stage && typeof job.frac === 'number' ? job.frac : 0; // cùng khâu thì thanh không lùi
      if (!has || stage !== job.stage) {
        job.anchor = null;
        job.stage = has ? stage : null;
      }
      job.frac = has ? Math.max(prev, Math.min(1, frac)) : null;
      if (has && !job.anchor && job.frac > 0) job.anchor = { t: performance.now(), f: job.frac };
    }
    showOutTime(text);
  }

  // Thanh tiến trình và dòng "25% · đã chạy 0:10 · còn khoảng 0:30" (gọi lại mỗi giây trong lúc xuất để đồng hồ chạy).
  function showOutTime(text) {
    const job = out.job;
    const has = !!job && job.frac !== null && job.frac !== undefined;
    el['rd-out-bar'].hidden = !has;
    if (has) el['rd-out-bar'].value = job.frac;
    const now = performance.now();
    const line = job && job.t0 ? VGDRenderOutput.progressLine(has ? job.frac : null, now - job.t0,
      has ? VGDRenderOutput.remaining(job.anchor, now, job.frac) : null) : '';
    el['rd-out-time'].textContent = line;
    const t = text === undefined ? el['rd-out-progress'].textContent : text;
    el['rd-queue-status'].textContent = queue.running ? t + (line ? ' (' + line + ')' : '') : '';
  }

  // Bắt đầu một lần xuất. item: việc trong hàng chờ (cỡ, thiết lập giữ lúc thêm; nơi lưu đã chọn, Ruby không hỏi lại).
  function beginOut(data, item) {
    setOutProgress(item ? 'Đang xuất ' + item.label + '...' : 'Chọn nơi lưu...');
    renderOut();
    hooks.outBegin(item ? Object.assign(data, { format: item.format, path: item.file }) : data);
  }

  function startImage(item) {
    if (out.job || !modelRoot || !hooks.outBegin) return;
    const s = item ? item.settings : jobSettings();
    const d = item || outSize();
    out.job = { kind: 'image', settings: s, width: d.width, height: d.height, cancelled: false, ack: null, fail: null, item: item };
    beginOut({ kind: 'image', format: s.format, width: d.width, height: d.height }, item);
  }

  // Plugin có ffmpeg đi kèm cho máy này (dùng chung với video Sơ đồ): dự phòng khi trình duyệt không mã hóa được H.264.
  function canFfmpeg() {
    return !!(hooks.ffmpeg && hooks.ffmpeg());
  }

  // Video: hỏi trước máy có mã hóa được H.264 ở cỡ này không (WebCodecs, SketchUp 2024 trở lên), rồi mới hỏi nơi lưu.
  // Không được mà có ffmpeg đi kèm thì vẫn xuất (dựng từng khung PNG, Ruby ghép).
  function startVideo(item) {
    if (out.job || !modelRoot || !hooks.outBegin) return;
    const s = item ? item.settings : jobSettings();
    const d = item || videoSize();
    const cams = item ? item.cams : videoCams(s, d);
    const path = item ? item.path : VGDRenderOutput.videoPath(cams, s.seconds, s.fps);
    if (!path) return;
    const looks = videoLooks(cams, item ? VGDRenderLook.clean(item.look) : null);
    if (!item && looks && !looksReady(looks) && (out.videoWait || 0) < 300) { // ảnh HDRI của Scene chưa nạp: chờ rồi xuất
      out.videoWait = (out.videoWait || 0) + 1;
      if (out.videoWait === 1) setMsg('Đang nạp ảnh HDRI của Scene...');
      setTimeout(() => { if (!out.job) startVideo(); }, 200);
      return;
    }
    out.videoWait = 0;
    const job = { kind: 'video', settings: s, width: d.width, height: d.height, path: path, looks: looks, cancelled: false, ack: null, fail: null, item: item };
    const spec = { width: d.width, height: d.height, fps: s.fps, bps: VGDRenderOutput.bitrate(d.width, d.height, s.fps) };
    out.job = job;
    setOutProgress('Đang dò bộ mã hóa video...');
    renderOut();
    Promise.resolve(hooks.h264Attempts ? hooks.h264Attempts(spec) : []).catch((error) => {
      if (canFfmpeg()) return [];
      throw error;
    }).then((attempts) => {
      if (out.job !== job || job.cancelled) return;
      if (!attempts.length && !canFfmpeg()) {
        endOut('Máy này không mã hóa được video H.264 ở ' + d.width + ' × ' + d.height + ', ' + s.fps + ' khung/giây' +
          (typeof window.VideoEncoder === 'function' ? '. Hãy chọn cỡ nhỏ hơn hoặc ít khung / giây hơn.' : ' (cần SketchUp 2024 trở lên).'), true);
        return;
      }
      job.attempts = attempts;
      job.spec = spec;
      job.ffmpeg = !attempts.length;
      beginOut({ kind: 'video', format: 'mp4', width: d.width, height: d.height }, item);
    }, (error) => endOut('Không dò được bộ mã hóa video: ' + (error && error.message ? error.message : error), true));
  }

  function startPanorama(item) {
    if (out.job || !modelRoot || !hooks.outBegin) return;
    const s = item ? item.settings : jobSettings();
    const d = item || VGDRenderOutput.panoramaSize(s);
    out.job = { kind: 'panorama', settings: s, width: d.width, height: d.height, cancelled: false, ack: null, fail: null, item: item };
    beginOut({ kind: 'panorama', format: s.format, width: d.width, height: d.height }, item);
  }

  // ---- Hàng chờ render (như D5): mỗi việc giữ loại, cỡ, thiết lập, góc nhìn lúc thêm và nơi lưu chọn ngay;
  // Chạy thì xuất lần lượt (việc lỗi ghi lại rồi chạy tiếp), Dừng hủy việc đang chạy, việc sau vẫn chờ.
  function queueItem(kind) {
    const s = jobSettings();
    if (kind === 'video') {
      const d = videoSize();
      const cams = videoCams(s, d);
      const path = VGDRenderOutput.videoPath(cams, s.seconds, s.fps);
      return path ? { kind: kind, settings: s, width: d.width, height: d.height, path: path, cams: cams, seconds: path.duration, format: 'mp4' } : null;
    }
    const d = kind === 'panorama' ? VGDRenderOutput.panoramaSize(s) : outSize();
    return { kind: kind, settings: s, width: d.width, height: d.height, format: s.format };
  }

  function addToQueue(kind) {
    if (queue.picking || !modelRoot || !hooks.outPick) return;
    const item = queueItem(kind);
    if (!item) return;
    queue.seq += 1;
    Object.assign(item, { id: queue.seq, view: currentView(), status: 'wait', note: '' });
    if (separate()) item.look = currentLook(); // Lưu riêng từng scene: việc giữ thiết lập lúc thêm
    item.label = VGDRenderOutput.queueLabel(item);
    queue.picking = item;
    renderOut();
    hooks.outPick({ kind: kind, format: item.format, id: item.id });
  }

  // Ruby đã chọn nơi lưu cho việc vừa thêm (hoặc người dùng bỏ).
  function queuePicked(data) {
    const item = queue.picking;
    if (!item || !data || data.id !== item.id) return;
    queue.picking = null;
    if (data.ok) {
      Object.assign(item, { file: data.path, name: data.name, format: data.format });
      queue.items.push(item);
      setQueueOpen(true);
      setMsg('Đã thêm vào hàng chờ: ' + item.label + ' (' + data.name + ').');
    } else if (data.error) {
      setMsg(String(data.error), true);
    }
    renderOut();
  }

  function runQueue() {
    if (out.job || queue.picking) return;
    const item = VGDRenderOutput.queueNext(queue.items);
    if (!item) {
      if (queue.running) {
        const ran = queue.ran;
        stopQueue();
        setMsg(VGDRenderOutput.queueSummary(ran), ran.some((it) => it.status === 'error'));
      }
      return;
    }
    if (!queue.running) Object.assign(queue, { running: true, ran: [], restore: currentView(), wait: 0 });
    // Thiết lập của việc (và của các góc video) cần ảnh HDRI chưa nạp: chờ nạp (tối đa khoảng 60 giây) rồi mới xuất.
    const look = VGDRenderLook.clean(item.look);
    const looks = [look].concat(item.kind === 'video' ? (item.cams || []).map((c) => VGDRenderLook.clean(c.look)) : []);
    if (!looksReady(looks) && queue.wait < 300) {
      queue.wait += 1;
      if (queue.wait === 1) {
        setMsg('Đang nạp ảnh HDRI của Scene...');
        renderOut();
      }
      setTimeout(() => { if (queue.running && !out.job) runQueue(); }, 200);
      return;
    }
    queue.wait = 0;
    item.status = 'run';
    queue.ran.push(item);
    applyCamera(item.view.eye, item.view.target, item.view.fov, item.view.two_point);
    if (look) setFrameLook(look);
    else clearFrameLook();
    if (item.kind === 'image') startImage(item);
    else if (item.kind === 'panorama') startPanorama(item);
    else startVideo(item);
    if (!out.job) queueDone(item, false, 'Chưa có model để xuất.', true);
  }

  // Một việc của hàng chờ kết thúc (endOut): ghi kết quả; người dùng dừng thì thôi, không thì chạy việc kế.
  function queueDone(item, stopped, message, isError) {
    item.status = stopped ? 'cancelled' : isError ? 'error' : 'done';
    item.note = message || '';
    if (stopped) stopQueue();
    else setTimeout(() => { if (queue.running) runQueue(); }, 0);
    renderQueue();
  }

  function stopQueue() {
    if (!queue.running) return;
    const view = queue.restore;
    Object.assign(queue, { running: false, restore: null });
    clearFrameLook();
    if (view) applyCamera(view.eye, view.target, view.fov, view.two_point);
    showOutTime();
    renderOut();
  }

  function setQueueOpen(open) {
    el['rd-queue'].hidden = !open;
    el['rd-queue-btn'].setAttribute('aria-pressed', open ? 'true' : 'false');
  }

  const QUEUE_STATES = { wait: 'Chờ', run: 'Đang xuất', done: 'Đã lưu', error: 'Lỗi', cancelled: 'Đã hủy' };

  function renderQueue() {
    const n = queue.items.length;
    el['rd-queue-btn'].textContent = n ? 'Hàng chờ (' + n + ')' : 'Hàng chờ';
    el['rd-queue-list'].replaceChildren(...queue.items.map((item) => {
      const li = document.createElement('li');
      li.className = 'rd-queue-item';
      const text = document.createElement('span');
      text.className = 'rd-queue-text';
      const name = document.createElement('span');
      name.className = 'rd-queue-name';
      name.textContent = item.label;
      const state = document.createElement('span');
      state.className = 'rd-queue-state';
      state.textContent = QUEUE_STATES[item.status] + ' · ' + item.name + ((item.status === 'error' || item.status === 'wait') && item.note ? ' · ' + item.note : '');
      state.title = item.file + (item.note ? '\n' + item.note : '');
      text.append(name, state);
      li.appendChild(text);
      if (item.status !== 'run') {
        const del = button('×', 'Bỏ việc này khỏi hàng chờ', () => {
          queue.items = queue.items.filter((it) => it !== item);
          renderQueue();
        }, 'rd-queue-del');
        del.disabled = false;
        del.setAttribute('aria-label', 'Bỏ ' + item.label + ' khỏi hàng chờ');
        li.appendChild(del);
      }
      return li;
    }));
    el['rd-queue-empty'].hidden = n > 0;
    el['rd-queue-run'].hidden = queue.running;
    el['rd-queue-run'].disabled = !!out.job || !!queue.picking || !modelRoot || !VGDRenderOutput.queueNext(queue.items);
    el['rd-queue-stop'].hidden = !queue.running;
    el['rd-queue-clear'].disabled = !queue.items.some((item) => item.status !== 'wait' && item.status !== 'run');
    saveQueue();
  }

  // ---- Hàng chờ giữ lại khi đóng cửa sổ (từ 0.20.0-beta.33): mỗi lần đổi gửi Ruby cả hàng chờ (bỏ phần tính lại được:
  // tên hiển thị, đường bay video); Ruby lưu trong model, đang chạy thì để dành tới lúc xong hoặc đóng cửa sổ.
  function queueSnapshot() {
    return queue.items.map((it) => {
      const s = { id: it.id, kind: it.kind, file: it.file, name: it.name, format: it.format, width: it.width, height: it.height,
        settings: it.settings, view: it.view, status: it.status, note: it.note || '' };
      if (it.look) s.look = it.look;
      if (it.kind === 'video') Object.assign(s, { cams: it.cams, seconds: it.seconds });
      return s;
    });
  }

  function saveQueue() {
    if (!queue.loaded || !hooks.saveQueue) return;
    const items = queueSnapshot();
    const text = JSON.stringify([queue.running, items]);
    if (text === queue.saved) return;
    queue.saved = text;
    hooks.saveQueue({ items: items, running: queue.running });
  }

  // Ruby gửi hàng chờ đã lưu (mở cửa sổ) hoặc báo lỗi lưu. Việc thêm trước khi kịp đọc thì giữ, việc đã lưu xếp sau.
  function onQueue(data) {
    if (!data) return;
    if (data.error) { setMsg(String(data.error), true); return; }
    if (queue.loaded) return;
    const restored = (Array.isArray(data.items) ? data.items : []).map((it) => {
      const item = Object.assign({}, it, { id: ++queue.seq, settings: VGDRenderOutput.normalize(it.settings) });
      if (item.kind === 'video') {
        item.path = VGDRenderOutput.videoPath(item.cams, item.settings.seconds, item.settings.fps);
        if (!item.path) return null;
      }
      item.label = VGDRenderOutput.queueLabel(item);
      return item;
    }).filter(Boolean);
    queue.items = queue.items.concat(restored);
    queue.saved = queue.items.length === restored.length ? JSON.stringify([queue.running, queueSnapshot()]) : null;
    queue.loaded = true;
    renderQueue();
  }

  // SketchUp mở file .skp khác khi cửa sổ đang mở (từ 0.20.0-beta.43): hàng chờ thuộc model, thay bằng hàng chờ của file
  // mới. Không gửi hàng chờ cũ đi lưu (Ruby sẽ ghi nhầm vào file mới); đang xuất thì dừng (model trong khung sắp đổi).
  // wait (từ 0.20.0-beta.52): khung đã có model của file cũ, Ruby không tự đọc file mới, chờ bấm Nhập model.
  function onModelSwitch(data) {
    env.scene = null; // thiết lập Scene của file cũ
    stopFly();
    const had = queue.items.length;
    const stopped = !!out.job;
    queue.loaded = false;
    queue.picking = null;
    if (stopped) cancelOut('');
    stopQueue();
    Object.assign(queue, { items: [], saved: null, ran: [] });
    onQueue({ items: data && data.items });
    if (data && data.wait) waitForImport();
    if (stopped || had || queue.items.length) {
      setMsg((stopped ? 'Đã dừng xuất. ' : '') + 'SketchUp vừa mở file khác: hàng chờ là của file đó (' + queue.items.length + ' việc).');
    }
    renderOut();
  }

  // Ruby đã chọn xong nơi lưu (hoặc người dùng bỏ).
  function outReady(data) {
    const job = out.job;
    if (!job) return;
    if (!data || !data.ok) {
      endOut(data && data.error ? data.error : '', !!(data && data.error));
      return;
    }
    job.t0 = performance.now(); // đồng hồ "đã chạy" tính từ lúc bắt đầu vẽ (không tính lúc chọn nơi lưu)
    clearInterval(out.tick);
    out.tick = setInterval(() => { if (out.job === job) showOutTime(); }, 1000);
    if (job.kind === 'video') {
      (job.ffmpeg ? Promise.reject(new Error('không có bộ mã hóa H.264')) : renderVideo(job))
        .then((bytes) => blobBase64(new Blob([bytes], { type: 'video/mp4' })).then((b64) => sendOut(job, '', 'mp4', b64)), (error) => {
          // Trình duyệt không mã hóa được (cỡ, số khung, SketchUp cũ): ghép bằng ffmpeg đi kèm, dùng chung với video Sơ đồ.
          if (job.cancelled || !canFfmpeg()) throw error;
          job.ffmpeg = true;
          return renderVideoFfmpeg(job);
        })
        .then(() => { if (hooks.outEnd) hooks.outEnd(); })
        .catch((error) => {
          if (job.cancelled) return;
          if (hooks.outCancel) hooks.outCancel();
          endOut('Xuất video thất bại: ' + (error && error.message ? error.message : error), true);
        });
      return;
    }
    job.format = data.format === 'jpg' ? 'jpg' : 'png';
    if (job.kind === 'panorama') {
      renderPanorama(job)
        .then((canvas) => canvasBase64(canvas, job.format))
        .then((b64) => sendOut(job, '', job.format, b64))
        .then(() => { if (hooks.outEnd) hooks.outEnd(); })
        .catch((error) => {
          if (job.cancelled) return;
          if (hooks.outCancel) hooks.outCancel();
          endOut('Xuất ảnh 360° thất bại: ' + (error && error.message ? error.message : error), true);
        });
      return;
    }
    // Ảnh chính rồi từng ảnh kênh (PNG, tên thêm đuôi key); mỗi ảnh vẽ xong gửi luôn để không giữ nhiều ảnh lớn.
    const layers = [null].concat(job.settings.channels.map((id) => VGDRenderOutput.channel(id)));
    layers.reduce((chain, layer) => chain
      .then(() => (layer || job.settings.engine !== 'path' ? renderImage(job, layer) : renderPathImage(job)))
      .then((canvas) => canvasBase64(canvas, layer ? 'png' : job.format))
      .then((b64) => sendOut(job, layer ? layer.key : '', layer ? 'png' : job.format, b64)), Promise.resolve())
      .then(() => { if (hooks.outEnd) hooks.outEnd(); })
      .catch((error) => {
        if (job.cancelled) return;
        if (hooks.outCancel) hooks.outCancel();
        endOut('Xuất ảnh thất bại: ' + (error && error.message ? error.message : error), true);
      });
  }

  // Ruby đã làm xong bước đang chờ (ghi một đoạn / một khung, sẵn sàng, ghép xong): chạy bước kế.
  function outAck() {
    const job = out.job;
    if (!job || !job.ack) return;
    const next = job.ack;
    job.ack = null;
    job.fail = null;
    next();
  }

  function endOut(message, isError) {
    const job = out.job;
    out.job = null;
    clearInterval(out.tick);
    out.tick = null;
    renderOut();
    if (message) setMsg(message, isError);
    dirty = true;
    if (job && job.item) queueDone(job.item, !!job.stopped, message, isError);
    else clearFrameLook(); // video trộn thiết lập Scene: trả lại thiết lập đang dùng
  }

  function cancelOut(message) {
    const job = out.job;
    if (!job) return;
    job.cancelled = true;
    job.stopped = true; // người dùng hủy (khác lỗi ghi): hàng chờ dừng theo
    if (job.fail) job.fail(new Error('cancelled'));
    if (hooks.outCancel) hooks.outCancel();
    endOut(message || '');
  }

  function canvasBase64(canvas, format) {
    return new Promise((resolve, reject) => {
      canvas.toBlob((blob) => {
        if (!blob) reject(new Error('trình duyệt không mã hóa được ảnh cỡ này'));
        else resolve(blob);
      }, format === 'jpg' ? 'image/jpeg' : 'image/png', 0.92);
    }).then(blobBase64);
  }

  function blobBase64(blob) {
    return new Promise((resolve, reject) => {
      const reader = new FileReader();
      reader.onerror = () => reject(new Error('không đọc được dữ liệu đã dựng'));
      reader.onload = () => resolve(String(reader.result).replace(/^data:[^,]*,/, ''));
      reader.readAsDataURL(blob);
    });
  }

  // Gửi một file từng đoạn; mỗi đoạn chờ Ruby trả lời (onOutAck) rồi mới gửi đoạn kế.
  function sendOut(job, key, ext, b64) {
    const parts = VGDRenderOutput.chunks(b64, OUT_CHUNK);
    return parts.reduce((chain, part, i) => chain.then(() => new Promise((resolve, reject) => {
      if (job.cancelled) {
        reject(new Error('cancelled'));
        return;
      }
      job.ack = resolve;
      job.fail = reject;
      setOutProgress('Đang ghi file...', i / parts.length, 'write:' + key);
      hooks.outPart({ key: key, ext: ext, index: i, data: part, done: i === parts.length - 1 });
    })), Promise.resolve());
  }

  // Mở một lần vẽ cỡ job.width × job.height (ảnh, ảnh kênh, video): cỡ khung vẽ, máy ảnh, hậu kỳ đổi tạm, close() trả lại.
  // Hậu kỳ: mỗi mảnh vẽ thêm lề rồi bỏ (hiệu ứng lấy điểm bên cạnh không lộ đường nối); độ nhòe DOF nhân theo tỉ lệ cả
  // ảnh / mảnh, tối viền tính theo vị trí trong cả ảnh. channel: ảnh kênh, một khung (màu vùng phải phẳng).
  function openSession(job, channel) {
    const W = job.width;
    const H = job.height;
    updateSkyMaps(); // bầu trời của thiết lập vừa đặt (việc hàng chờ) chưa kịp dựng ở vòng vẽ
    const settings = envSettings();
    // Video trộn thiết lập các Scene: chừa lề hậu kỳ khi có Scene nào bật hậu kỳ.
    const usePost = postOn(settings) || (job.looks || []).some((l) => postOn(l.env));
    if (usePost && !post.composer) applyPost(settings);
    if (probeOn() && (probe.stale || camera.position.distanceTo(probe.at) > PROBE_MOVE)) updateProbe(); // ảnh xuất phản chiếu đúng chỗ đang xem
    if (!channel) settleExposure(); // Tự phơi sáng: một mức cho cả ảnh / cả video
    const layer = channel ? (channel.id === 'path' ? { margin: 0, paint: draw } : channelLayer(channel.id)) :
      { margin: usePost ? VGDRenderOutput.MARGIN : 0, paint: draw };
    const view = camera.view && camera.view.enabled ? Object.assign({}, camera.view) : null;
    const saved = { ratio: renderer.getPixelRatio(), aspect: camera.aspect, view: view, pose: job.kind === 'video' ? currentView() : null };
    const canvas = document.createElement('canvas');
    canvas.width = W;
    canvas.height = H;
    // Ảnh là phần giữa khung xem theo tỉ lệ W / H (khung tỉ lệ, từ 0.20.0-beta.45): máy ảnh vẽ cả khung xem phóng lên cỡ
    // full, mỗi mảnh lấy phần (x, y) của nó; Theo khung thì full = W × H như trước.
    const fit = VGDRenderOutput.frameFit(W / H, el['rd-view'].clientWidth, el['rd-view'].clientHeight);
    const full = { W: W / fit.w, H: H / fit.h, x: fit.x * W / fit.w, y: fit.y * H / fit.h };
    const ses = { W: W, H: H, full: full, fit: fit, layer: layer, canvas: canvas, ctx: canvas.getContext('2d'), started: performance.now(), shift: 0,
      tiles: VGDRenderOutput.tiles(W, H, outTile()), jit: channel ? [[0, 0]] : VGDRenderOutput.jitter(job.settings.samples),
      sunBase: sunDir.clone(), suns: null, spread: 0, settings: settings };
    if (!channel && ses.jit.length > 1 && sun.visible && sun.castShadow) {
      ses.spread = shadowFit.soft * SUN_SPREAD;
      ses.suns = VGDRenderOutput.sunOffsets(ses.jit.length, ses.spread);
    }
    // Dời ống kính của góc 2 điểm tụ (đọc từ máy ảnh trước khi vẽ mảnh; video gọi lại sau mỗi lần đổi góc).
    ses.aim = () => {
      const v = camera.view && camera.view.enabled ? camera.view : null;
      ses.shift = v ? v.offsetY / v.fullHeight * full.H : 0;
    };
    ses.tile = (i) => drawTile(ses.tiles[i], W, H, ses.shift, ses.jit, ses.settings, ses.ctx, layer, ses.suns && ((k) => aimSun(ses.sunBase, ses.suns[k])), full);
    ses.frame = () => ses.tiles.forEach((t, i) => ses.tile(i));
    ses.close = () => {
      if (layer.stop) layer.stop();
      if (ses.suns) aimSun(ses.sunBase, null);
      camera.aspect = saved.aspect;
      if (saved.view) camera.setViewOffset(saved.view.fullWidth, saved.view.fullHeight, saved.view.offsetX, saved.view.offsetY, saved.view.width, saved.view.height);
      else camera.clearViewOffset();
      camera.updateProjectionMatrix();
      renderer.setPixelRatio(saved.ratio);
      if (post.composer) post.composer.setPixelRatio(saved.ratio);
      [post.vignette, post.flare, post.chroma].filter(Boolean).forEach((pass) => {
        pass.uniforms.uvOffset.value.set(0, 0);
        pass.uniforms.uvScale.value.set(1, 1);
      });
      out.rendering = false;
      showHelpers();
      setLoading('');
      resize();
      applyPost(envSettings()); // trả độ nhòe DOF về như khung xem
      if (saved.pose) applyCamera(saved.pose.eye, saved.pose.target, saved.pose.fov, null);
    };
    ses.aim();
    out.rendering = true;
    showHelpers();
    out.helpers = helpersShown();
    setLoading(job.kind === 'video' ? 'Đang xuất video...' : 'Đang xuất ảnh...'); // che khung xem (chuột không đổi góc nhìn giữa chừng)
    renderer.setPixelRatio(1);
    if (post.composer) post.composer.setPixelRatio(1);
    if (layer.start) layer.start();
    return ses;
  }

  function renderImage(job, channel) {
    const ses = openSession(job, channel);
    const title = channel ? channel.label : 'ảnh';
    const n = ses.tiles.length;
    let i = 0;
    return new Promise((resolve, reject) => {
      const step = () => {
        if (job.cancelled) {
          ses.close();
          reject(new Error('cancelled'));
          return;
        }
        if (i >= n) {
          ses.close();
          out.last = { kind: job.kind, channel: channel ? channel.id : null, width: ses.W, height: ses.H, tiles: n, samples: ses.jit.length,
            margin: ses.layer.margin, ms: Math.round(performance.now() - ses.started), sunSamples: ses.suns ? ses.suns.length : 0, sunSpread: ses.spread,
            fit: ses.fit };
          resolve(ses.canvas);
          return;
        }
        try {
          ses.tile(i);
        } catch (error) {
          ses.close();
          reject(error);
          return;
        }
        i += 1;
        setOutProgress('Đang vẽ ' + title + ': mảnh ' + i + ' / ' + n + (ses.jit.length > 1 ? ' (' + ses.jit.length + ' khung mỗi mảnh)' : '') + '...',
          i / n, 'image:' + title);
        setTimeout(step, 0); // nhường để chữ tiến độ và nút Hủy còn chạy
      };
      setOutProgress('Đang vẽ ' + title + '...', 0, 'image:' + title);
      setTimeout(step, 0);
    });
  }

  // ---- Path tracing khi xuất ảnh (0.20.0-beta.41, three-gpu-pathtracer bản WebGL): dò tia sáng dội nhiều lần như thật.
  // Dựng một cảnh phụ (bản sao nhẹ dùng chung hình và vật liệu: model, mô hình, mô hình rải tách từng cái, nắng và đèn đang
  // bật, môi trường gốc), rồi mỗi mảnh vẽ từng phần nhỏ một mẫu, nhường sau mỗi lượt khoảng PATH_SLICE ms để chữ tiến độ
  // và nút Hủy vẫn chạy. Không có hậu kỳ, ánh sáng bầu trời (hemi) thay bằng môi trường; bóng, phản chiếu, ánh sáng hắt do
  // chính các tia tính. pathTest: hook kiểm thử (số mẫu, cạnh dài ảnh thu nhỏ cho máy CI vẽ bằng CPU).
  const PATH_SLICE = 60;
  const PATH_BOUNCES = 6;
  const pathCtx = { tracer: null, studio: null, sky: null, skyKey: '', test: null, dn: null, acc: null, lastGuide: null, cache: null, warm: 0, warmTimer: null };
  // Khối lập phương → ảnh trải (equirect, số thực) theo đúng quy ước hướng của thư viện (equirectUvToDirection); tự làm vì
  // bộ đổi sẵn của thư viện gọi một đoạn shader three.js r187 không còn.
  const PATH_EQUIRECT_FRAGMENT = [
    'uniform samplerCube envMap;',
    'uniform float flipEnvMap;',
    'varying vec2 vUv;',
    'void main() {',
    '  vec2 uv = vec2(vUv.x - 0.5, 1.0 - vUv.y);',
    '  float theta = uv.x * 6.283185307;',
    '  float phi = uv.y * 3.141592654;',
    '  vec3 dir = vec3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta));',
    '  dir.x *= flipEnvMap;',
    '  gl_FragColor = vec4(textureCube(envMap, dir).rgb, 1.0);',
    '}'
  ].join('\n');

  function pathTracer() {
    if (!THREE.WebGLPathTracer) throw new Error('thiếu thư viện path tracing');
    if (!pathCtx.tracer) {
      const warn = console.warn;
      console.warn = () => {}; // thư viện báo "sắp bỏ bản WebGL": bản WebGPU không chạy được trong SketchUp
      try { pathCtx.tracer = new THREE.WebGLPathTracer(renderer); } finally { console.warn = warn; }
      const t = pathCtx.tracer;
      t.renderToCanvas = false; // chép lên khung vẽ một lần khi mảnh xong (pathBlit), không chép sau mỗi lượt vẽ (từ 0.20.0-beta.48)
      t.rasterizeScene = false;
      t.minSamples = 0;
      t.renderDelay = 0;
      t.fadeDuration = 0;
      t.dynamicLowRes = false;
      t.bounces = PATH_BOUNCES;
    }
    return pathCtx.tracer;
  }

  function cubeToEquirect(cube) {
    const H = Math.min(512, cube.image && cube.image[0] ? cube.image[0].height || 256 : 256);
    const W = 2 * H;
    const target = new THREE.WebGLRenderTarget(W, H, { type: THREE.FloatType });
    const material = new THREE.ShaderMaterial({ uniforms: { envMap: { value: cube }, flipEnvMap: { value: cube.isRenderTargetTexture ? 1 : -1 } },
      vertexShader: PANO_VERTEX, fragmentShader: PATH_EQUIRECT_FRAGMENT, depthTest: false, depthWrite: false });
    const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), material);
    quad.frustumCulled = false;
    const flat = new THREE.Scene();
    flat.add(quad);
    const old = renderer.getRenderTarget();
    renderer.setRenderTarget(target);
    renderer.render(flat, new THREE.Camera());
    const data = new Float32Array(W * H * 4);
    renderer.readRenderTargetPixels(target, 0, 0, W, H, data);
    renderer.setRenderTarget(old);
    target.dispose();
    material.dispose();
    quad.geometry.dispose();
    const tex = new THREE.DataTexture(data, W, H, THREE.RGBAFormat, THREE.FloatType);
    tex.mapping = THREE.EquirectangularReflectionMapping;
    tex.wrapS = THREE.RepeatWrapping;
    tex.minFilter = THREE.LinearFilter;
    tex.magFilter = THREE.LinearFilter;
    tex.needsUpdate = true;
    return tex;
  }

  // Môi trường cho path tracing: cần ảnh trải (equirect) có dữ liệu đọc được, không dùng được bản PMREM của khung xem.
  // Phòng chụp và bầu trời vật lý chụp khối lập phương rồi trải ra (giữ lại tới khi bầu trời đổi); HDRI dùng thẳng.
  function pathEnvironment() {
    if (envBase.map === studioMap) {
      if (!pathCtx.studio) {
        const rt = new THREE.WebGLCubeRenderTarget(256, { type: THREE.HalfFloatType });
        new THREE.CubeCamera(0.05, 100, rt).update(renderer, new THREE.RoomEnvironment());
        pathCtx.studio = cubeToEquirect(rt.texture);
        rt.dispose();
      }
      return pathCtx.studio;
    }
    if (sky.rt && envBase.map === sky.rt.texture) {
      if (!pathCtx.sky || pathCtx.skyKey !== sky.key) {
        if (pathCtx.sky) pathCtx.sky.dispose();
        pathCtx.sky = cubeToEquirect(sky.cube.texture);
        pathCtx.skyKey = sky.key;
      }
      return pathCtx.sky;
    }
    return envBase.map;
  }

  // Dấu hình của cảnh phụ path tracing: mesh đang hiện của model (hình, vị trí, vật liệu gắn vào). Dấu không đổi thì giữ cảnh
  // phụ và BVH đã dựng (từ 0.20.0-beta.48); vật liệu, đèn, môi trường thì lần nào cũng đọc lại (nhẹ, không dựng BVH).
  function pathKey() {
    const parts = [];
    modelRoot.updateMatrixWorld(true);
    modelRoot.traverseVisible((o) => {
      if (!o.isMesh) return;
      const g = o.geometry;
      const a = g.attributes;
      parts.push(o.id + ':' + g.id + ':' + (a.position ? a.position.version : -1) + ':' + (a.normal ? a.normal.version : -1) + ':' +
        (g.index ? g.index.version : -1) + ':' + [].concat(o.material).map((m) => m.id).join('/') + ':' + o.matrixWorld.elements.join(',') +
        (o.isInstancedMesh ? ':' + o.count + ':' + o.instanceMatrix.version : ''));
    });
    return parts.join(';');
  }

  // Cảnh phụ cho path tracing (dùng lại khi dấu hình không đổi). Trả { scene, meshes, lights, reused, buildMs }.
  function pathScene() {
    const t0 = performance.now();
    const tracer = pathTracer();
    const key = pathKey();
    let c = pathCtx.cache;
    const reused = !!c && c.key === key;
    if (!reused) {
      const ps = new THREE.Scene();
      let meshes = 0;
      modelRoot.traverseVisible((o) => {
        if (o.isInstancedMesh) {
          const m = new THREE.Matrix4();
          for (let i = 0; i < o.count; i++) {
            o.getMatrixAt(i, m);
            pathPlace(ps, new THREE.Mesh(o.geometry, o.material), m.premultiply(o.matrixWorld).clone());
            meshes++;
          }
        } else if (o.isMesh) {
          pathPlace(ps, new THREE.Mesh(o.geometry, o.material), o.matrixWorld);
          meshes++;
        }
      });
      c = { key: key, scene: ps, meshes: meshes, lights: [] };
    }
    pathLights(c);
    pathEnvironmentOf(c.scene);
    if (reused) {
      c.scene.updateMatrixWorld(true);
      tracer.updateMaterials();
      tracer.updateLights();
      tracer.updateEnvironment();
    } else {
      pathCtx.cache = null; // dựng hỏng giữa chừng thì lần sau dựng lại
      tracer.setScene(c.scene, camera);
      pathCtx.cache = c;
    }
    return { scene: c.scene, meshes: c.meshes, lights: c.lights.length, reused: reused, buildMs: Math.round(performance.now() - t0) };
  }

  function pathPlace(ps, obj, matrix) {
    obj.matrixAutoUpdate = false;
    obj.matrix.copy(matrix);
    ps.add(obj);
  }

  // Nắng và đèn đang bật (bản sao đặt đúng chỗ) cho cảnh phụ c; bỏ bản sao lần trước.
  function pathLights(c) {
    c.lights.forEach((l) => {
      c.scene.remove(l);
      if (l.target && l.target.parent) l.target.parent.remove(l.target);
    });
    c.lights = [];
    const addLight = (l) => {
      const copy = l.clone(false);
      pathPlace(c.scene, copy, l.matrixWorld);
      if (l.target) {
        const t = new THREE.Object3D();
        pathPlace(c.scene, t, l.target.matrixWorld);
        copy.target = t;
      }
      c.lights.push(copy);
    };
    if (sun && sun.visible) {
      sun.updateMatrixWorld();
      sun.target.updateMatrixWorld();
      addLight(sun);
    }
    if (lights.group) {
      lights.group.updateMatrixWorld(true);
      lights.group.traverseVisible((o) => { if (o.isLight && !o.isHemisphereLight && !o.isAmbientLight) addLight(o); });
    }
  }

  function pathEnvironmentOf(ps) {
    ps.environment = pathEnvironment();
    ps.environmentIntensity = envBase.strength;
    ps.environmentRotation.set(0, envBase.rot, 0);
    ps.background = scene.background && (scene.background === envBase.map || scene.background.isCubeTexture) ? ps.environment : scene.background;
    ps.backgroundIntensity = scene.backgroundIntensity;
    ps.backgroundRotation.copy(scene.backgroundRotation);
  }

  // Thả cảnh phụ (về cách vẽ Thường): BVH và ảnh vật liệu trên card đồ họa.
  function releasePath() {
    clearTimeout(pathCtx.warmTimer);
    pathCtx.warmTimer = null;
    if (!pathCtx.cache) return;
    pathCtx.cache = null;
    try { pathCtx.tracer.setScene(new THREE.Scene(), camera); } catch (e) { /* bỏ qua: chỉ để thả cảnh phụ */ }
  }

  // Dựng sẵn cảnh phụ (và để thư viện dịch shader) khi chọn Path tracing, để lần xuất đầu khỏi chờ. Model lớn có thể khựng
  // vài giây như lúc bắt đầu xuất; kết quả dùng luôn cho lần xuất.
  function scheduleWarmPath() {
    clearTimeout(pathCtx.warmTimer);
    pathCtx.warmTimer = setTimeout(() => {
      pathCtx.warmTimer = null;
      if (out.job || !modelRoot || outSettings().engine !== 'path' || !THREE.WebGLPathTracer) return;
      try {
        pathScene();
        pathCtx.warm += 1;
      } catch (error) {
        pathCtx.cache = null; // lỗi thì để lần xuất báo
      }
    }, 300);
  }

  // Chép ảnh dò tia của mảnh lên khung vẽ (tông màu, hệ màu của thư viện), không vẽ thêm mẫu.
  function pathBlit(tracer) {
    tracer.renderToCanvas = true;
    tracer.pausePathTracing = true;
    try { tracer.renderSample(); } finally {
      tracer.pausePathTracing = false;
      tracer.renderToCanvas = false;
    }
  }

  // ---- Khử nhiễu path tracing (từ 0.20.0-beta.44): lọc à-trous có dẫn hướng (kiểu SVGF, không có phương sai theo thời gian).
  // Vẽ thêm một lượt "dẫn hướng" (hướng mặt + độ sâu theo máy ảnh) của cảnh phụ, rồi mỗi lượt lọc lấy trung bình 5 × 5 điểm
  // cách nhau step điểm ảnh (1, 2, 4...), chỉ trộn điểm cùng mặt phẳng, cùng độ sâu và màu gần nhau, nên cạnh vật và đường
  // nét vẫn giữ. Lọc trên ảnh số thực trước tông màu, rồi đưa lên khung vẽ qua đúng bộ chép của thư viện (cùng tông màu).
  const DN_GUIDE_VERTEX = [
    'varying vec3 vNormal;',
    'varying float vDepth;',
    'void main() {',
    '  vec4 mv = modelViewMatrix * vec4(position, 1.0);',
    '  vNormal = normalMatrix * normal;',
    '  vDepth = -mv.z;',
    '  gl_Position = projectionMatrix * mv;',
    '}'
  ].join('\n');
  const DN_GUIDE_FRAGMENT = [
    'varying vec3 vNormal;',
    'varying float vDepth;',
    'void main() {',
    '  vec3 n = length(vNormal) > 1e-6 ? normalize(vNormal) : vec3(0.0, 0.0, 1.0);',
    '  if (!gl_FrontFacing) n = -n;',
    '  gl_FragColor = vec4(n, vDepth);',
    '}'
  ].join('\n');
  const DN_ATROUS_FRAGMENT = [
    'uniform sampler2D tColor;',
    'uniform sampler2D tGuide;',
    'uniform vec2 texel;',
    'uniform float stride;',
    'uniform float cPhi;',
    'uniform float nPhi;',
    'uniform float zPhi;',
    'varying vec2 vUv;',
    'void main() {',
    '  vec4 c0 = texture2D(tColor, vUv);',
    '  vec4 g0 = texture2D(tGuide, vUv);',
    '  bool bg0 = g0.w <= 0.0;',
    '  vec3 t0 = c0.rgb / (1.0 + c0.rgb);',
    '  float h[5];',
    '  h[0] = 0.0625; h[1] = 0.25; h[2] = 0.375; h[3] = 0.25; h[4] = 0.0625;',
    '  vec3 sum = vec3(0.0);',
    '  float wsum = 0.0;',
    '  for (int y = 0; y < 5; y++) {',
    '    for (int x = 0; x < 5; x++) {',
    '      vec2 uv = vUv + vec2(float(x - 2), float(y - 2)) * stride * texel;',
    '      if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) continue;',
    '      vec4 c = texture2D(tColor, uv);',
    '      vec4 g = texture2D(tGuide, uv);',
    '      bool bg = g.w <= 0.0;',
    '      if (bg != bg0) continue;',
    '      float wn = 1.0;',
    '      float wz = 1.0;',
    '      if (!bg0) {',
    '        wn = pow(max(dot(g0.xyz, g.xyz), 0.0), nPhi);',
    '        wz = exp(-abs(g0.w - g.w) / (zPhi * g0.w * stride));',
    '      }',
    '      vec3 d = c.rgb / (1.0 + c.rgb) - t0;',
    '      float wc = exp(-dot(d, d) / (cPhi * cPhi));',
    '      float w = h[x] * h[y] * wn * wz * wc;',
    '      sum += c.rgb * w;',
    '      wsum += w;',
    '    }',
    '  }',
    '  gl_FragColor = vec4(wsum > 0.0 ? sum / wsum : c0.rgb, c0.a);',
    '}'
  ].join('\n');

  function denoiseKit() {
    if (!pathCtx.dn) {
      const opts = { type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false };
      const guideMat = new THREE.ShaderMaterial({ vertexShader: DN_GUIDE_VERTEX, fragmentShader: DN_GUIDE_FRAGMENT, side: THREE.DoubleSide });
      const atrous = new THREE.ShaderMaterial({
        vertexShader: PANO_VERTEX, fragmentShader: DN_ATROUS_FRAGMENT, depthTest: false, depthWrite: false,
        uniforms: { tColor: { value: null }, tGuide: { value: null }, texel: { value: new THREE.Vector2() }, stride: { value: 1 },
          cPhi: { value: 0.2 }, nPhi: { value: 32 }, zPhi: { value: 0.05 } }
      });
      const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), atrous);
      quad.frustumCulled = false;
      const flat = new THREE.Scene();
      flat.add(quad);
      pathCtx.dn = {
        guide: new THREE.WebGLRenderTarget(1, 1, Object.assign({}, opts, { depthBuffer: true })),
        ping: [new THREE.WebGLRenderTarget(1, 1, opts), new THREE.WebGLRenderTarget(1, 1, opts)],
        guideMat: guideMat, atrous: atrous, flat: flat, cam: new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1)
      };
    }
    return pathCtx.dn;
  }

  // Thả bộ đệm số thực của bộ khử nhiễu (mảnh 2048 tốn vài trăm MB bộ nhớ card đồ họa); giữ shader để lần sau dùng lại.
  function releaseDenoise() {
    const dn = pathCtx.dn;
    if (!dn) return;
    dn.guide.setSize(1, 1);
    dn.ping.forEach((rt) => rt.setSize(1, 1));
  }

  // Khử nhiễu mảnh vừa dò xong rồi vẽ lại lên khung vẽ. passes: VGDRenderOutput.denoisePasses. measure: đọc lại lượt dẫn
  // hướng để đếm tỉ lệ điểm ảnh có vật (kiểm thử). source: ảnh số thực cần lọc (bỏ trống = ảnh dò của thư viện; dừng sớm thì
  // là ảnh ghép các ô). Trả { ms, guide }.
  function denoiseTile(tracer, ps, passes, measure, source) {
    const t0 = performance.now();
    const dn = denoiseKit();
    const src = source || tracer.target;
    const w = src.width;
    const h = src.height;
    [dn.guide].concat(dn.ping).forEach((rt) => { if (rt.width !== w || rt.height !== h) rt.setSize(w, h); });
    const keep = { target: renderer.getRenderTarget(), autoClear: renderer.autoClear, alpha: renderer.getClearAlpha(),
      color: renderer.getClearColor(new THREE.Color()), bg: ps.background, override: ps.overrideMaterial };
    let guide = null;
    try {
      ps.background = null;
      ps.overrideMaterial = dn.guideMat;
      renderer.setClearColor(new THREE.Color(0, 0, 0), 0);
      renderer.autoClear = true;
      renderer.setRenderTarget(dn.guide);
      renderer.clear();
      renderer.render(ps, camera);
      if (measure) {
        const px = new Float32Array(w * h * 4);
        renderer.readRenderTargetPixels(dn.guide, 0, 0, w, h, px);
        let hit = 0;
        for (let k = 3; k < px.length; k += 4) if (px[k] > 0) hit++;
        guide = hit / (w * h);
        pathCtx.lastGuide = { w: w, h: h, px: px }; // kiểm thử: đo độ hạt chỉ trong lòng mặt phẳng (pathTest)
      }
      const u = dn.atrous.uniforms;
      u.tGuide.value = dn.guide.texture;
      u.texel.value.set(1 / w, 1 / h);
      let input = src.texture;
      passes.forEach((p, k) => {
        const rt = dn.ping[k % 2];
        u.tColor.value = input;
        u.stride.value = p.step;
        u.cPhi.value = p.color;
        u.nPhi.value = p.normal;
        u.zPhi.value = p.depth;
        renderer.setRenderTarget(rt);
        renderer.render(dn.flat, dn.cam);
        input = rt.texture;
      });
      renderer.setRenderTarget(null);
      if (!passes.length) return { ms: 0, guide: guide }; // Tắt khử nhiễu: chỉ đo lượt dẫn hướng (kiểm thử)
      quadBlit(tracer, input);
    } finally {
      ps.background = keep.bg;
      ps.overrideMaterial = keep.override;
      renderer.setClearColor(keep.color, keep.alpha);
      renderer.autoClear = keep.autoClear;
      renderer.setRenderTarget(keep.target);
    }
    const probe = new Uint8Array(4);
    renderer.getContext().readPixels(0, 0, 1, 1, renderer.getContext().RGBA, renderer.getContext().UNSIGNED_BYTE, probe); // chờ vẽ xong để đo
    return { ms: performance.now() - t0, guide: guide };
  }

  // Chép ảnh số thực lên khung vẽ qua bộ chép của thư viện (tông màu, hệ màu như ảnh dò).
  function quadBlit(tracer, texture) {
    const quad = tracer._quad;
    const map = quad.material.map;
    const autoClear = renderer.autoClear;
    quad.material.map = texture;
    quad.material.opacity = 1;
    renderer.autoClear = false;
    try { quad.render(renderer); } finally {
      quad.material.map = map;
      renderer.autoClear = autoClear;
    }
  }

  // Ảnh số thực cỡ mảnh để ghép các ô khi dừng sớm (0.20.0-beta.49): mỗi ô xong thì chép ảnh dò của ô vào đúng chỗ, rồi
  // khử nhiễu và chép lên khung vẽ cả mảnh một lần (bộ lọc nhìn qua đường chia ô, không lộ đường nối).
  function accKit(w, h) {
    if (!pathCtx.acc) {
      const mat = new THREE.ShaderMaterial({ vertexShader: PANO_VERTEX, depthTest: false, depthWrite: false, blending: THREE.NoBlending,
        fragmentShader: 'uniform sampler2D tSrc; varying vec2 vUv; void main() { gl_FragColor = texture2D(tSrc, vUv); }',
        uniforms: { tSrc: { value: null } } });
      const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat);
      quad.frustumCulled = false;
      const flat = new THREE.Scene();
      flat.add(quad);
      pathCtx.acc = { mat: mat, flat: flat, cam: new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1),
        rt: new THREE.WebGLRenderTarget(1, 1, { type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false }) };
    }
    const acc = pathCtx.acc;
    if (acc.rt.width !== w || acc.rt.height !== h) acc.rt.setSize(w, h);
    return acc;
  }

  // Chép ảnh dò của ô r (toạ độ trong mảnh, gốc trên trái) vào ảnh ghép cao h (gốc dưới trái).
  function accPut(acc, texture, r, h) {
    const keep = renderer.getRenderTarget();
    const autoClear = renderer.autoClear;
    acc.mat.uniforms.tSrc.value = texture;
    acc.rt.viewport.set(r.x, h - r.y - r.h, r.w, r.h);
    renderer.autoClear = false;
    try {
      renderer.setRenderTarget(acc.rt);
      renderer.render(acc.flat, acc.cam);
    } finally {
      acc.rt.viewport.set(0, 0, acc.rt.width, acc.rt.height);
      acc.mat.uniforms.tSrc.value = null;
      renderer.autoClear = autoClear;
      renderer.setRenderTarget(keep);
    }
  }

  // Vẽ ảnh job.width × job.height bằng path tracing; trả Promise canvas. info: điền số mẫu, số mesh, thời gian từng khâu.
  // Mỗi mảnh: gom vài lượt vẽ phần nhỏ rồi mới chờ card đồ họa một lần (số lượt theo thời gian đo được, nhường khoảng
  // PATH_SLICE ms để chữ tiến độ và nút Hủy còn chạy); xong mảnh mới chép lên khung vẽ, khử nhiễu, đọc ảnh.
  function renderPathImage(job, info) {
    const test = pathCtx.test || {};
    const legacy = !!test.legacy; // chỉ để test đo: chạy như trước 0.20.0-beta.48 (dựng lại cảnh, chép lên khung và chờ card sau mỗi lượt vẽ)
    const spp = test.spp > 0 ? test.spp : job.settings.spp;
    const bounces = test.bounces > 0 ? test.bounces : PATH_BOUNCES; // chỉ test: đo số lần dội khác mặc định
    // Dừng sớm khi đủ mịn (0.20.0-beta.49): chia mảnh thành ô, ô nào đủ mịn thì thôi lấy mẫu (xem VGDRenderOutput.ADAPTIVE).
    const stopLevel = test.adaptive || job.settings.adaptive;
    const adaptive = !legacy && VGDRenderOutput.adaptiveOn(stopLevel, spp);
    const thr = test.thr > 0 ? test.thr : VGDRenderOutput.adaptiveThreshold(stopLevel);
    let W = job.width;
    let H = job.height;
    if (test.long > 0) {
      const k = test.long / Math.max(W, H);
      W = Math.max(1, Math.round(W * k));
      H = Math.max(1, Math.round(H * k));
    }
    const ses = openSession(Object.assign({}, job, { width: W, height: H }), { id: 'path' });
    const gl = renderer.getContext();
    const n = ses.tiles.length;
    const eps = 1e-6; // số mẫu cộng dồn từng phần (1 / số phần) có thể lệch rất nhỏ
    let tracer = null;
    let built = null;
    let i = 0;
    let started = false;
    const level = VGDRenderOutput.DENOISE.indexOf(job.settings.denoise) >= 0 ? job.settings.denoise : 'low';
    const passes = VGDRenderOutput.denoisePasses(level);
    const m = { compileMs: 0, sampleMs: 0, denoiseMs: 0, readMs: 0, checkMs: 0, calls: 0, syncs: 0, blits: 0 };
    const st = { regions: 0, stopped: 0, min: Infinity, max: 0, pixelSamples: 0 }; // số ô, ô dừng sớm, mẫu ít / nhiều nhất, tổng điểm × mẫu
    let msPerCall = null;
    let waitFrom = null;
    let guide = null;
    const probe = new Uint8Array(4);
    // Mảnh đang vẽ khi dừng sớm: các ô, ô thứ j, mốc đo kế tiếp, ảnh chụp ở mốc trước, số mẫu ước cần.
    let regs = null;
    let j = 0;
    let check = 0;
    let snap = null;
    let goal = spp;
    let acc = null;
    const finish = () => {
      if (tracer) {
        tracer.renderToCanvas = false;
        tracer.bounces = PATH_BOUNCES;
      }
      if (passes.length) releaseDenoise();
      if (pathCtx.acc) pathCtx.acc.rt.setSize(1, 1); // thả ảnh ghép (mảnh 2048 tốn vài chục MB)
      ses.close();
    };
    // Cỡ khung vẽ và máy ảnh lệch theo phần (x, y, w, h) trong ảnh; chia phần nhỏ, xóa mẫu cũ.
    const aim = (x, y, w, h) => {
      renderer.setSize(w, h, false);
      camera.setViewOffset(ses.full.W, ses.full.H, ses.full.x + x, ses.full.y + y + ses.shift, w, h);
      camera.updateProjectionMatrix();
      const parts = VGDRenderOutput.pathTiles(w, h);
      tracer.tiles.set(parts[0], parts[1]);
      tracer.updateCamera();
    };
    // Vẽ mẫu tới đủ `limit` hoặc hết lượt PATH_SLICE ms: gom vài lượt vẽ phần nhỏ rồi mới chờ card đồ họa một lần.
    const sample = (limit) => {
      const t0 = performance.now();
      while (tracer.samples < limit - eps && !tracer.isCompiling && performance.now() - t0 < PATH_SLICE) {
        const k = legacy ? 1 : VGDRenderOutput.pathBatch(msPerCall, PATH_SLICE);
        const s0 = performance.now();
        let done = 0;
        while (done < k && tracer.samples < limit - eps && !tracer.isCompiling) {
          tracer.renderSample();
          done += 1;
        }
        gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, probe); // chờ card đồ họa vẽ xong cả lô để đo thời gian thật
        m.calls += done;
        m.syncs += 1;
        if (legacy) m.blits += done;
        const per = (performance.now() - s0) / Math.max(1, done);
        msPerCall = msPerCall === null ? per : 0.5 * msPerCall + 0.5 * per;
      }
      m.sampleMs += performance.now() - t0;
      return tracer.samples >= limit - eps;
    };
    const count = (area, samples) => {
      st.min = Math.min(st.min, samples);
      st.max = Math.max(st.max, samples);
      st.pixelSamples += area * samples;
    };
    // Mảnh t đã có ảnh số thực (ảnh dò của thư viện, hoặc ảnh ghép các ô): khử nhiễu, chép lên khung vẽ, đọc vào ảnh.
    const store = (t, source) => {
      const r0 = performance.now();
      let dnMs = 0;
      if (passes.length || job.measureGuide) {
        const r = denoiseTile(tracer, built.scene, passes, !!job.measureGuide, source);
        dnMs = r.ms;
        if (r.guide !== null) guide = guide === null ? r.guide : Math.min(guide, r.guide);
      }
      if (!passes.length && !legacy) { // khử nhiễu đã tự chép ảnh đã lọc lên khung vẽ
        if (source) quadBlit(tracer, source.texture);
        else pathBlit(tracer);
      }
      if (!legacy) m.blits += 1;
      const px = new Uint8Array(t.w * t.h * 4);
      gl.readPixels(0, 0, t.w, t.h, gl.RGBA, gl.UNSIGNED_BYTE, px);
      const image = ses.ctx.createImageData(t.w, t.h);
      for (let r = 0; r < t.h; r++) image.data.set(px.subarray((t.h - 1 - r) * t.w * 4, (t.h - r) * t.w * 4), r * t.w * 4);
      for (let k = 3; k < image.data.length; k += 4) image.data[k] = 255;
      ses.ctx.putImageData(image, t.x, t.y);
      m.denoiseMs += dnMs;
      m.readMs += performance.now() - r0 - dnMs;
    };
    // Một lượt của mảnh t khi dừng sớm: vẽ ô thứ j tới mốc đo; ở mốc đo chụp ảnh ô, so với mốc trước, đủ mịn thì xong ô.
    const stepRegions = (t) => {
      if (!started) {
        regs = VGDRenderOutput.tiles(t.w, t.h, VGDRenderOutput.REGION);
        acc = accKit(t.w, t.h);
        j = 0;
        started = true;
      }
      const r = regs[j];
      if (check === 0) { // ô mới: ước số mẫu cần theo các ô đã xong (để tiến độ sát hơn)
        aim(t.x + r.x, t.y + r.y, r.w, r.h);
        check = VGDRenderOutput.nextCheck(0);
        snap = null;
        const prev = regs.slice(0, j);
        goal = j > 0 ? Math.max(1, Math.round(prev.reduce((a, q) => a + q.w * q.h * q.samples, 0) / prev.reduce((a, q) => a + q.w * q.h, 0))) : spp;
      }
      const limit = Math.min(spp, check);
      if (!sample(limit)) return;
      const have = Math.round(tracer.samples);
      let done = limit >= spp;
      if (!done) {
        const c0 = performance.now();
        pathBlit(tracer);
        const cur = new Uint8Array(r.w * r.h * 4);
        gl.readPixels(0, 0, r.w, r.h, gl.RGBA, gl.UNSIGNED_BYTE, cur);
        if (snap && have >= VGDRenderOutput.CHECK_MIN) {
          const err = VGDRenderOutput.noiseError(cur, snap, r.w, r.h);
          if (err <= thr) {
            done = true;
            st.stopped += 1;
          } else {
            goal = VGDRenderOutput.samplesGoal(have, err, thr, spp);
          }
        }
        snap = cur;
        check = VGDRenderOutput.nextCheck(limit);
        m.checkMs += performance.now() - c0;
      }
      if (!done) return;
      accPut(acc, tracer.target.texture, r, t.h);
      r.samples = have;
      st.regions += 1;
      count(r.w * r.h, have);
      check = 0;
      snap = null;
      j += 1;
      if (j < regs.length) return;
      renderer.setSize(t.w, t.h, false); // cả mảnh: máy ảnh lệch theo mảnh để khử nhiễu (lượt dẫn hướng) khớp ảnh ghép
      camera.setViewOffset(ses.full.W, ses.full.H, ses.full.x + t.x, ses.full.y + t.y + ses.shift, t.w, t.h);
      camera.updateProjectionMatrix();
      store(t, acc.rt);
      i += 1;
      started = false;
    };
    const progress = () => {
      if (!started) return VGDRenderOutput.pathProgress(ses.tiles, i, 0, spp);
      if (!adaptive) return VGDRenderOutput.pathProgress(ses.tiles, i, tracer.samples, spp);
      const frac = VGDRenderOutput.regionProgress(regs, j, check === 0 ? 0 : tracer.samples, goal);
      return VGDRenderOutput.pathProgress(ses.tiles, i, frac * spp, spp);
    };
    return new Promise((resolve, reject) => {
      const fail = (error) => {
        finish();
        reject(error);
      };
      const step = () => {
        if (job.cancelled) {
          fail(new Error('cancelled'));
          return;
        }
        try {
          if (!tracer) { // cảnh phụ: dùng lại nếu model không đổi, không thì dựng (BVH; có thể mất vài giây với model lớn)
            tracer = pathTracer();
            tracer.stableNoise = !!test.stable; // chỉ test: mẫu ngẫu nhiên như nhau mỗi lần (so Tắt / Mạnh trên cùng một ảnh nhiễu)
            tracer.bounces = bounces;
            if (legacy) pathCtx.cache = null;
            built = pathScene();
          } else if (tracer.isCompiling) { // thư viện đang dịch shader: chờ, đếm thời gian
            if (waitFrom === null) waitFrom = performance.now();
          } else if (i >= n) {
            finish();
            const min = st.min === Infinity ? 0 : st.min;
            out.last = Object.assign({ kind: job.kind, channel: null, engine: 'path', spp: spp, width: W, height: H, tiles: n,
              samples: min, meshes: built.meshes, lights: built.lights, reused: built.reused, buildMs: built.buildMs,
              bounces: bounces, fit: ses.fit, denoise: level, denoised: passes.length,
              adaptive: adaptive, threshold: adaptive ? thr : 0, regions: st.regions, stopped: st.stopped,
              samplesMin: min, samplesMax: st.max, samplesAvg: W * H > 0 ? st.pixelSamples / (W * H) : 0, pixelSamples: st.pixelSamples }, m,
              { compileMs: Math.round(m.compileMs), sampleMs: Math.round(m.sampleMs), denoiseMs: Math.round(m.denoiseMs), readMs: Math.round(m.readMs),
                checkMs: Math.round(m.checkMs), ms: Math.round(performance.now() - ses.started) });
            if (guide !== null) out.last.guide = guide;
            if (info) Object.assign(info, out.last);
            resolve(ses.canvas);
            return;
          } else {
            if (waitFrom !== null) {
              m.compileMs += performance.now() - waitFrom;
              waitFrom = null;
            }
            const t = ses.tiles[i];
            if (adaptive) {
              stepRegions(t);
            } else {
              if (!started) {
                aim(t.x, t.y, t.w, t.h);
                tracer.renderToCanvas = legacy;
                started = true;
              }
              if (sample(spp)) {
                tracer.renderToCanvas = false;
                store(t, null);
                count(t.w * t.h, Math.round(tracer.samples));
                i += 1;
                started = false;
              }
            }
          }
        } catch (error) {
          fail(error);
          return;
        }
        const compiling = tracer && tracer.isCompiling;
        const shown = started && (!adaptive || check > 0) ? Math.floor(tracer.samples + eps) : 0;
        setOutProgress(compiling ? 'Path tracing: đang dịch shader...' :
          'Path tracing: mảnh ' + Math.min(i + 1, n) + ' / ' + n + (adaptive && started ? ', ô ' + (j + 1) + ' / ' + regs.length : '') +
          ', mẫu ' + shown + ' / ' + spp + '...', progress(), 'path');
        setTimeout(step, compiling ? 20 : 0); // nhường để chữ tiến độ và nút Hủy còn chạy
      };
      setOutProgress('Path tracing: đang dựng cảnh...', 0, 'path');
      setTimeout(step, 0);
    });
  }

  // ---- Ảnh 360° (equirect 2:1): chụp 6 mặt khối lập phương quanh máy ảnh (CubeCamera, giữ HDR), rồi trải ra từng mảnh
  // bằng một shader phủ cả khung (tông màu và hệ màu như khung xem). Giữa ảnh là hướng máy ảnh đang nhìn, trên là trời.
  // Không có hậu kỳ: các hiệu ứng tính trên ảnh phẳng, ghép 6 mặt sẽ lộ đường nối.
  const PANO_VERTEX = 'varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }';
  const PANO_FRAGMENT = [
    'uniform samplerCube tCube;',
    'uniform float yaw;',
    'uniform vec2 uvOffset;',
    'uniform vec2 uvScale;',
    'varying vec2 vUv;',
    'void main() {',
    '  vec2 uv = uvOffset + vUv * uvScale;',
    '  float lon = yaw - (uv.x - 0.5) * 6.283185307;',
    '  float lat = (uv.y - 0.5) * 3.141592654;',
    '  vec3 dir = vec3(-sin(lon) * cos(lat), sin(lat), -cos(lon) * cos(lat));',
    '  gl_FragColor = vec4(textureCube(tCube, dir).rgb, 1.0);',
    '  #include <tonemapping_fragment>',
    '  #include <colorspace_fragment>',
    '}'
  ].join('\n');

  function renderPanorama(job) {
    const W = job.width;
    const H = job.height;
    const face = VGDRenderOutput.cubeFace(W, renderer.capabilities.maxCubemapSize);
    const tiles = VGDRenderOutput.tiles(W, H, outTile());
    const started = performance.now();
    const ratio = renderer.getPixelRatio();
    const cube = new THREE.WebGLCubeRenderTarget(face, { type: THREE.HalfFloatType, generateMipmaps: false, minFilter: THREE.LinearFilter });
    const eye = new THREE.CubeCamera(camera.near, camera.far, cube);
    const look = camera.getWorldDirection(new THREE.Vector3());
    const material = new THREE.ShaderMaterial({
      uniforms: { tCube: { value: cube.texture }, yaw: { value: Math.atan2(-look.x, -look.z) },
        uvOffset: { value: new THREE.Vector2(0, 0) }, uvScale: { value: new THREE.Vector2(1, 1) } },
      vertexShader: PANO_VERTEX, fragmentShader: PANO_FRAGMENT, depthTest: false, depthWrite: false
    });
    const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), material);
    quad.frustumCulled = false;
    const flat = new THREE.Scene();
    flat.add(quad);
    const flatCamera = new THREE.Camera();
    const canvas = document.createElement('canvas');
    canvas.width = W;
    canvas.height = H;
    const ctx = canvas.getContext('2d');
    const gl = renderer.getContext();
    const close = () => {
      cube.dispose();
      material.dispose();
      quad.geometry.dispose();
      renderer.setPixelRatio(ratio);
      out.rendering = false;
      showHelpers();
      setLoading('');
      resize();
    };
    out.rendering = true;
    showHelpers();
    out.helpers = helpersShown();
    setLoading('Đang xuất ảnh 360°...');
    renderer.setPixelRatio(1);
    let i = -1; // -1: chụp 6 mặt; 0..: trải từng mảnh
    return new Promise((resolve, reject) => {
      const step = () => {
        if (job.cancelled) {
          close();
          reject(new Error('cancelled'));
          return;
        }
        if (i >= tiles.length) {
          close();
          out.last = { kind: 'panorama', width: W, height: H, face: face, tiles: tiles.length, ms: Math.round(performance.now() - started) };
          resolve(canvas);
          return;
        }
        try {
          if (i < 0) {
            camera.getWorldPosition(eye.position);
            eye.update(renderer, scene);
          } else {
            const t = tiles[i];
            const uv = VGDRenderOutput.tileUv(t, 0, W, H);
            material.uniforms.uvOffset.value.fromArray(uv.offset);
            material.uniforms.uvScale.value.fromArray(uv.scale);
            renderer.setSize(t.w, t.h, false);
            renderer.setRenderTarget(null);
            renderer.render(flat, flatCamera);
            const px = new Uint8Array(t.w * t.h * 4);
            gl.readPixels(0, 0, t.w, t.h, gl.RGBA, gl.UNSIGNED_BYTE, px);
            const image = ctx.createImageData(t.w, t.h);
            for (let r = 0; r < t.h; r++) image.data.set(px.subarray((t.h - 1 - r) * t.w * 4, (t.h - r) * t.w * 4), r * t.w * 4);
            for (let k = 3; k < image.data.length; k += 4) image.data[k] = 255;
            ctx.putImageData(image, t.x, t.y);
          }
        } catch (error) {
          close();
          reject(error);
          return;
        }
        i += 1;
        setOutProgress(i === 0 ? 'Đang trải ảnh 360°...' : 'Đang trải ảnh 360°: mảnh ' + i + ' / ' + tiles.length + '...', i / tiles.length, 'pano');
        setTimeout(step, 0);
      };
      setOutProgress('Đang chụp 6 mặt quanh máy ảnh...');
      setTimeout(step, 0);
    });
  }

  // Video: vẽ từng khung theo đường bay (job.path) rồi mã hóa H.264 (WebCodecs), ghép MP4. Cách mã hóa đầu báo lỗi thì thử
  // cách kế (như video của Sơ đồ lắp ráp). Trả về Promise các byte MP4.
  function renderVideo(job) {
    const attempt = (index) => encodeVideo(job, job.attempts[index]).catch((error) => {
      if (job.cancelled || index + 1 >= job.attempts.length) throw error;
      return attempt(index + 1);
    });
    return attempt(0).then((result) => {
      const mux = hooks.muxMp4(job.spec, result);
      out.last = Object.assign(out.last || {}, { bytes: mux.bytes.length, avcFormat: mux.avcFormat });
      return mux.bytes;
    });
  }

  // Đặt máy ảnh theo khung i của đường bay rồi vẽ khung đó vào ses.canvas.
  function videoFrame(ses, job, i) {
    const pose = job.path.at(i);
    if (job.looks && !job.cancelled) {
      setFrameLook(VGDRenderLook.mix(job.looks[pose.seg], job.looks[pose.seg + 1], pose.u));
      ses.settings = envSettings();
      ses.sunBase.copy(sunDir);
    }
    camera.fov = THREE.MathUtils.clamp(pose.fov, VGDRenderCamera.LIMITS.fov[0], VGDRenderCamera.LIMITS.fov[1]);
    nav.lookAt(new THREE.Vector3().fromArray(pose.eye), new THREE.Vector3().fromArray(pose.target));
    ses.aim();
    ses.frame();
  }

  // Video bằng ffmpeg đi kèm (mp4_export.rb, dùng chung với video Sơ đồ): vẽ từng khung, gửi PNG; chờ Ruby ghi xong khung
  // (onMp4Ack) rồi mới vẽ khung sau (không dồn ảnh lớn); đủ khung thì Ruby ghép nền, báo tiến độ, xong hoặc lỗi.
  // File về nơi đã chọn ở tab Xuất (Ruby chuyển vào lần xuất đang mở), không gửi lại qua sendOut.
  function renderVideoFfmpeg(job) {
    const total = job.path.frames;
    const fps = job.settings.fps;
    const wait = () => new Promise((resolve, reject) => {
      if (job.cancelled) {
        reject(new Error('cancelled'));
        return;
      }
      job.ack = resolve;
      job.fail = reject;
    });
    let ses = null;
    const close = () => {
      if (ses) ses.close();
      ses = null;
    };
    setOutProgress('Đang chuẩn bị ghép video bằng ffmpeg...');
    const ready = wait();
    hooks.mp4Begin({ width: job.width, height: job.height, fps: fps, bps: job.spec.bps, total: total });
    let chain = ready.then(() => { ses = openSession(job, null); });
    for (let i = 0; i < total; i += 1) {
      chain = chain.then(() => {
        if (job.cancelled) throw new Error('cancelled');
        videoFrame(ses, job, i);
        const saved = wait();
        hooks.mp4Frame({ index: i, data: ses.canvas.toDataURL('image/png') });
        setOutProgress('Đang dựng video: khung ' + (i + 1) + ' / ' + total + ' (' + ses.W + ' × ' + ses.H + ', ghép bằng ffmpeg)...', (i + 1) / total, 'video');
        return saved;
      });
    }
    return chain.then(() => {
      out.last = { kind: 'video', width: ses.W, height: ses.H, frames: total, fps: fps, codec: 'ffmpeg', samples: ses.jit.length,
        ms: Math.round(performance.now() - ses.started) };
      close();
      setOutProgress('Đang ghép video MP4...');
      const done = wait();
      hooks.mp4Encode();
      return done;
    }).catch((error) => {
      close();
      throw error;
    });
  }

  function encodeVideo(job, choice) {
    return new Promise((resolve, reject) => {
      const chunks = [];
      let description = null;
      let failure = null;
      const encoder = new window.VideoEncoder({
        output: (chunk, meta) => {
          const data = new Uint8Array(chunk.byteLength);
          chunk.copyTo(data);
          chunks.push({ data: data, time: chunk.timestamp, key: chunk.type === 'key' });
          if (!description && meta && meta.decoderConfig && meta.decoderConfig.description) {
            description = new Uint8Array(meta.decoderConfig.description.slice ? meta.decoderConfig.description.slice(0) : meta.decoderConfig.description);
          }
        },
        error: (error) => { failure = error; }
      });
      try {
        encoder.configure(choice.config);
      } catch (error) {
        reject(error);
        return;
      }
      const ses = openSession(job, null);
      const fps = job.settings.fps;
      const total = job.path.frames;
      const frameMicro = Math.round(1e6 / fps);
      let i = 0;
      const fail = (error) => {
        try { encoder.close(); } catch (e) { /* đã đóng */ }
        ses.close();
        reject(error);
      };
      const step = () => {
        if (job.cancelled) return fail(new Error('cancelled'));
        if (failure) return fail(failure);
        if (encoder.encodeQueueSize > 4) { // bộ mã hóa chưa theo kịp: chờ, đừng dồn khung
          setTimeout(step, 4);
          return undefined;
        }
        if (i >= total) {
          ses.close();
          encoder.flush().then(() => {
            if (failure) throw failure;
            encoder.close();
            out.last = { kind: 'video', width: ses.W, height: ses.H, frames: total, fps: fps, codec: choice.config.codec,
              samples: ses.jit.length, chunks: chunks.length, ms: Math.round(performance.now() - ses.started) };
            resolve({ chunks: chunks, description: description, frameMicro: frameMicro });
          }).catch((error) => {
            try { encoder.close(); } catch (e) { /* đã đóng */ }
            reject(error);
          });
          return undefined;
        }
        try {
          videoFrame(ses, job, i);
          const frame = new window.VideoFrame(ses.canvas, { timestamp: Math.round(i * 1e6 / fps), duration: frameMicro });
          encoder.encode(frame, { keyFrame: i % (2 * fps) === 0 });
          frame.close();
        } catch (error) {
          return fail(error);
        }
        i += 1;
        setOutProgress('Đang dựng video: khung ' + i + ' / ' + total + ' (' + ses.W + ' × ' + ses.H + ')...', i / total, 'video');
        setTimeout(step, 0);
        return undefined;
      };
      setOutProgress('Đang dựng video...');
      setTimeout(step, 0);
    });
  }

  // layer: { margin, paint, target? } (target: vẽ vào đích riêng không khử răng cưa rồi đọc từ đó).
  // Hướng nắng = base lệch off [x, y] radian (null: đúng base); dựng lại khung bóng theo hướng mới.
  function aimSun(base, off) {
    sunDir.copy(base);
    if (off) {
      const u = new THREE.Vector3(0, 1, 0).cross(base);
      if (u.lengthSq() < 1e-8) u.set(1, 0, 0);
      u.normalize();
      const v = base.clone().cross(u).normalize();
      sunDir.addScaledVector(u, off[0]).addScaledVector(v, off[1]).normalize();
    }
    fitShadow();
  }

  function drawTile(t, W, H, shift, jit, settings, ctx, layer, sunAt, full) {
    const margin = layer.margin;
    const tw = t.w + 2 * margin;
    const th = t.h + 2 * margin;
    renderer.setSize(tw, th, false);
    if (post.composer) post.composer.setSize(tw, th);
    if (layer.target) layer.target.setSize(tw, th);
    if (layer.paint === draw && post.dof && post.dof.enabled) {
      const k = W / tw;
      post.dof.uniforms.aperture.value = settings.dof.blur * DOF_APERTURE * k;
      post.dof.uniforms.maxblur.value = (DOF_MAXBLUR[0] + settings.dof.blur * DOF_MAXBLUR[1]) * k;
    }
    const uv = VGDRenderOutput.tileUv(t, margin, W, H);
    [post.vignette, post.flare, post.chroma].filter(Boolean).forEach((pass) => {
      pass.uniforms.uvOffset.value.fromArray(uv.offset);
      pass.uniforms.uvScale.value.fromArray(uv.scale);
    });
    const gl = renderer.getContext();
    const px = new Uint8Array(tw * th * 4);
    const sum = jit.length > 1 ? new Uint16Array(t.w * t.h * 4) : null;
    const image = ctx.createImageData(t.w, t.h);
    jit.forEach((j, k) => {
      if (sunAt) sunAt(k);
      camera.setViewOffset(full.W, full.H, full.x + t.x - margin + j[0], full.y + t.y - margin + shift + j[1], tw, th);
      camera.updateProjectionMatrix();
      if (layer.target) {
        renderer.setRenderTarget(layer.target);
        layer.paint();
        renderer.readRenderTargetPixels(layer.target, 0, 0, tw, th, px);
        renderer.setRenderTarget(null);
      } else {
        layer.paint();
        renderer.setRenderTarget(null);
        gl.readPixels(0, 0, tw, th, gl.RGBA, gl.UNSIGNED_BYTE, px);
      }
      for (let r = 0; r < t.h; r++) { // readPixels đọc từ dưới lên; bỏ lề
        const src = ((th - 1 - margin - r) * tw + margin) * 4;
        const dst = r * t.w * 4;
        if (sum) for (let k = 0; k < t.w * 4; k++) sum[dst + k] += px[src + k];
        else image.data.set(px.subarray(src, src + t.w * 4), dst);
      }
    });
    if (sunAt) sunAt(-1); // trả hướng nắng (mảnh sau, hoặc khung xem)
    if (sum) for (let k = 0; k < sum.length; k++) image.data[k] = Math.round(sum[k] / jit.length);
    for (let k = 3; k < image.data.length; k += 4) image.data[k] = 255;
    ctx.putImageData(image, t.x, t.y);
  }

  // ---- Ảnh kênh. AO: lượt GTAO của hậu kỳ, chỉ ra phần che khuất (đã khử nhiễu). Độ sâu, vùng vật liệu, vùng đối tượng:
  // tạm thay vật liệu của model bằng shader màu phẳng (không ánh sáng, không tông màu), vẽ riêng model lên nền đen vào
  // đích không khử răng cưa, xong trả vật liệu cũ.
  const FLAT_VERTEX = [
    'uniform vec3 idColor;',
    'varying vec3 vColor;',
    'varying float vDepth;',
    'void main() {',
    '  vec4 p = vec4(position, 1.0);',
    '#ifdef USE_INSTANCING',
    '  p = instanceMatrix * p;',
    '#endif',
    '  vColor = idColor;',
    '#ifdef USE_INSTANCING_COLOR',
    '  vColor = instanceColor;',
    '#endif',
    '  vec4 mv = modelViewMatrix * p;',
    '  vDepth = -mv.z;',
    '  gl_Position = projectionMatrix * mv;',
    '}'
  ].join('\n');
  const FLAT_FRAGMENT = [
    'uniform float depthMode;',
    'uniform float nearDepth;',
    'uniform float farDepth;',
    'varying vec3 vColor;',
    'varying float vDepth;',
    'void main() {',
    '  float d = clamp((farDepth - vDepth) / max(farDepth - nearDepth, 1e-6), 0.0, 1.0);', // trắng gần, đen xa
    '  gl_FragColor = vec4(depthMode > 0.5 ? vec3(d) : vColor, 1.0);',
    '}'
  ].join('\n');

  function channelLayer(id) {
    if (id === 'ao') {
      ensurePost();
      return {
        margin: VGDRenderOutput.MARGIN,
        start: () => {
          post.composer.passes = [post.render, post.gtao];
          post.render.enabled = true;
          post.gtao.enabled = true;
          post.gtao.output = THREE.GTAOPass.OUTPUT.Denoise;
        },
        paint: () => post.composer.render(),
        stop: () => {
          post.gtao.output = THREE.GTAOPass.OUTPUT.Default;
          applyPost(envSettings()); // các lượt về như khung xem trước khi trả cỡ khung
        }
      };
    }
    const target = new THREE.WebGLRenderTarget(1, 1);
    const swaps = [];
    const clear = { color: renderer.getClearColor(new THREE.Color()), alpha: renderer.getClearAlpha() };
    return {
      margin: 0,
      target: target,
      start: () => swaps.push.apply(swaps, flatMaterials(id)),
      paint: () => {
        renderer.setClearColor(0, 1); // nền đen
        renderer.render(modelRoot, camera);
      },
      stop: () => {
        swaps.forEach((sw) => {
          sw.obj.material = sw.material;
          if (sw.obj.isInstancedMesh) sw.obj.instanceColor = sw.instanceColor;
        });
        const made = new Set();
        swaps.forEach((sw) => {
          [].concat(sw.flat).forEach((m) => made.add(m));
          if (sw.color) sw.color.dispose();
        });
        made.forEach((m) => m.dispose());
        renderer.setClearColor(clear.color, clear.alpha);
        target.dispose();
      }
    };
  }

  // Thay vật liệu từng mesh của model, trả danh sách để trả lại. Màu theo thứ tự cố định (khóa vật liệu xếp chữ cái;
  // đối tượng theo thứ tự trong model), nên xuất lại cùng model ra cùng màu.
  function flatMaterials(id) {
    const swaps = [];
    const depth = id === 'depth';
    const shared = { depthMode: { value: depth ? 1 : 0 }, nearDepth: { value: 0 }, farDepth: { value: 1 } };
    const make = (rgb) => new THREE.ShaderMaterial({ vertexShader: FLAT_VERTEX, fragmentShader: FLAT_FRAGMENT, side: THREE.DoubleSide,
      uniforms: Object.assign({ idColor: { value: new THREE.Vector3(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255) } }, shared) });
    if (depth) {
      const range = depthRange();
      shared.nearDepth.value = range[0];
      shared.farDepth.value = range[1];
    }
    const meshes = [];
    modelRoot.traverse((obj) => { if (obj.isMesh && obj.visible) meshes.push(obj); });
    if (id === 'object') {
      const tops = topObjects();
      const plain = new Map(); // chỉ số đối tượng → vật liệu
      const byIndex = (i) => {
        if (!plain.has(i)) plain.set(i, make(VGDRenderOutput.idColor(i)));
        return plain.get(i);
      };
      meshes.forEach((obj) => {
        const sw = { obj: obj, material: obj.material, instanceColor: obj.instanceColor || null };
        if (obj.isInstancedMesh) {
          const objects = obj.userData.objects || [];
          const color = new THREE.InstancedBufferAttribute(new Float32Array(obj.count * 3), 3);
          for (let i = 0; i < obj.count; i++) {
            const c = VGDRenderOutput.idColor(tops.has(objects[i]) ? tops.get(objects[i]) : 0);
            color.setXYZ(i, c[0] / 255, c[1] / 255, c[2] / 255);
          }
          obj.instanceColor = color;
          sw.color = color;
          sw.flat = byIndex(0);
        } else {
          const top = topObject(obj, modelRoot);
          sw.flat = byIndex(tops.has(top) ? tops.get(top) : 0);
        }
        obj.material = Array.isArray(sw.material) ? sw.material.map(() => sw.flat) : sw.flat;
        swaps.push(sw);
      });
      return swaps;
    }
    const keyOf = (m) => (baseOf(m).userData && baseOf(m).userData.vgd) || baseOf(m).name || baseOf(m).uuid;
    const keys = new Set();
    meshes.forEach((obj) => [].concat(obj.material).forEach((m) => keys.add(keyOf(m))));
    const sorted = Array.from(keys).sort();
    const byKey = new Map(sorted.map((key, i) => [key, make(depth ? [255, 255, 255] : VGDRenderOutput.idColor(i))]));
    meshes.forEach((obj) => {
      const sw = { obj: obj, material: obj.material, instanceColor: obj.instanceColor || null };
      sw.flat = Array.isArray(obj.material) ? obj.material.map((m) => byKey.get(keyOf(m))) : byKey.get(keyOf(obj.material));
      if (obj.isInstancedMesh) obj.instanceColor = null; // dùng màu của vật liệu
      obj.material = sw.flat;
      swaps.push(sw);
    });
    return swaps;
  }

  // Số mesh còn mang vật liệu ảnh kênh (kiểm thử: phải về 0 sau khi xuất).
  function flatCount() {
    let n = 0;
    if (modelRoot) modelRoot.traverse((obj) => {
      if (obj.isMesh && [].concat(obj.material).some((m) => m && m.vertexShader === FLAT_VERTEX)) n++;
    });
    return n;
  }

  // Khoảng độ sâu (theo hướng nhìn) của hộp bao model: gần nhất (không nhỏ hơn mặt cắt gần) đến xa nhất.
  function depthRange() {
    camera.updateMatrixWorld();
    let near = Infinity;
    let far = 0;
    const p = new THREE.Vector3();
    for (let i = 0; i < 8; i++) {
      p.set(i & 1 ? bounds.max.x : bounds.min.x, i & 2 ? bounds.max.y : bounds.min.y, i & 4 ? bounds.max.z : bounds.min.z);
      const d = -p.applyMatrix4(camera.matrixWorldInverse).z;
      near = Math.min(near, d);
      far = Math.max(far, d);
    }
    near = Math.max(near, camera.near);
    if (!(far > near)) far = near + 1;
    return [near, far];
  }

  // Đối tượng ngoài cùng chứa obj: con trực tiếp của node gốc model (group, component, hoặc hình rời của model).
  function topObject(obj, root) {
    let o = obj;
    while (o.parent && o.parent.parent && o.parent.parent !== root) o = o.parent;
    return o;
  }

  // Thứ tự các đối tượng ngoài cùng trong model (bỏ nhóm InstancedMesh gom lại).
  function topObjects() {
    const tops = new Map();
    modelRoot.children.forEach((node) => {
      if (node.name === 'instanced') return;
      node.children.forEach((child) => tops.set(child, tops.size));
    });
    return tops;
  }

  // Sương mù kiểu hàm mũ bình phương: ở tầm nhìn d, vật chìm 95% (mật độ = căn 3 / d). Màu theo nền, tối dần ban đêm.
  function applyFog(settings, look) {
    if (!settings.fog.on) {
      scene.fog = null;
      return;
    }
    const color = new THREE.Color(FOG_COLORS[settings.sky.mode] || BACKGROUND).convertSRGBToLinear().multiplyScalar(0.15 + 0.85 * look.ambient / 0.8);
    if (!scene.fog) scene.fog = new THREE.FogExp2(color, 1);
    scene.fog.color.copy(color);
    scene.fog.density = Math.sqrt(3) / settings.fog.distance;
  }

  // Sửa một thông số bầu trời / sương mù (group sky | fog). done: lưu; không thì chỉ xem trước.
  function changeEnv(group, key, value, done) {
    const next = envSettings();
    next[group][key] = value;
    commitEnv(next, done);
  }

  function commitEnv(next, done) {
    env.local = VGDRenderEnv.normalize(next);
    env.scene = null; // từ đây là thiết lập chung (bấm Cập nhật để lưu vào Scene)
    applyEnv();
    renderEnv();
    if (!done || !hooks.saveEnv) return;
    env.seq += 1;
    env.pending = env.seq;
    const id = env.local.sky.hdri;
    if (id && hdri.urls[id] && !hdri.sent[id] && hooks.uploadImage) { // ảnh mới: gửi trước lần lưu
      hooks.uploadImage(id, hdri.urls[id]);
      hdri.sent[id] = true;
    }
    hooks.saveEnv(env.local, env.seq);
  }

  // Chọn bầu trời. HDRI chưa có ảnh: chỉ nhắc chọn ảnh. Chiều tà khi mặt trời còn cao: tự chỉnh giờ về lúc mặt trời thấp.
  function chooseSky(mode) {
    const next = envSettings();
    if (mode === 'hdri' && !next.sky.hdri) {
      el['rd-sky-hint'].textContent = 'Chọn file .hdr hoặc một ảnh trong thư viện bên dưới.';
      return;
    }
    next.sky.mode = mode;
    if (mode === 'sunset' && env.sun && env.sun.elevation > 12) {
      const g = env.geo || {};
      next.sun.follow = false;
      next.sun.month = env.sun.month;
      next.sun.day = env.sun.day;
      next.sun.hour = VGDRenderEnv.sunsetHour(g.lat || 0, g.lon || 0, g.tz || 0, env.sun.month, env.sun.day);
    }
    commitEnv(next, true);
  }

  // ---- Ảnh HDRI: texture theo mã (đọc data URL bằng HDRLoader). Chưa có thì xin Ruby (ảnh đã lưu trong model).
  function hdriTexture(id) {
    if (!id) return null;
    if (hdri.textures[id]) return hdri.textures[id];
    if (hdri.urls[id]) loadHdri(id);
    else if (!hdri.requested[id] && !hdri.failed[id] && hooks.requestHdri) {
      hdri.requested[id] = true;
      hooks.requestHdri(id);
    }
    return null;
  }

  function loadHdri(id) {
    if (hdri.loading[id] || hdri.failed[id]) return;
    hdri.loading[id] = true;
    new THREE.HDRLoader().load(hdri.urls[id], (tex) => {
      delete hdri.loading[id];
      tex.mapping = THREE.EquirectangularReflectionMapping;
      hdri.textures[id] = tex;
      Object.keys(hdri.textures).forEach((other) => { // chỉ giữ ảnh đang dùng (ảnh HDR chiếm nhiều bộ nhớ)
        if (other !== id && other !== envSettings().sky.hdri) {
          hdri.textures[other].dispose();
          delete hdri.textures[other];
        }
      });
      applyEnv();
      renderEnv();
    }, undefined, () => {
      delete hdri.loading[id];
      hdri.failed[id] = true;
      setMsg('Không đọc được ảnh HDRI (cần file .hdr dạng Radiance).', true);
      renderEnv();
    });
  }

  // Ảnh HDRI mới (file trên máy hoặc tải từ thư viện): đọc, đặt mã mới, dùng ngay và lưu (ảnh gửi Ruby trước).
  function useHdri(url, name) {
    const match = /^data:[^;,]*;base64,/.exec(url);
    if (!match) {
      setMsg('Không đọc được ảnh HDRI.', true);
      return;
    }
    const fixed = 'data:image/vnd.radiance;base64,' + url.slice(match[0].length);
    if (!/^data:image\/vnd\.radiance;base64,Iz9/.test(fixed)) {
      setMsg('File này không phải ảnh HDR (Radiance .hdr).', true);
      return;
    }
    const id = 'i' + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36);
    hdri.urls[id] = fixed;
    const next = envSettings();
    next.sky.mode = 'hdri';
    next.sky.hdri = id;
    next.sky.hdriName = String(name || 'HDRI').slice(0, 80);
    commitEnv(next, true);
  }

  function readHdriFile(file) {
    if (!/\.hdr$/i.test(file.name)) {
      setMsg('Chọn file .hdr (ảnh HDR dạng Radiance).', true);
      return;
    }
    const reader = new FileReader();
    reader.onload = () => useHdri(String(reader.result), file.name.replace(/\.hdr$/i, ''));
    reader.onerror = () => setMsg('Không đọc được file ' + file.name + '.', true);
    reader.readAsDataURL(file);
  }

  // ---- Thư viện HDRI (Poly Haven, CC0): tìm và tải như thư viện vật liệu (nguồn polyhaven_hdri).
  function hdriSearch(page) {
    if (!hooks.librarySearch) return;
    hdriLib.seq = ++libSeq;
    hdriLib.query = el['rd-hdri-q'].value.trim();
    hdriLib.page = page;
    if (!page) hdriLib.items = [];
    hdriLib.busy = true;
    hdriLib.getting = null;
    el['rd-hdri-status'].textContent = 'Đang tìm trên Poly Haven...';
    renderHdriLibrary();
    hooks.librarySearch({ seq: hdriLib.seq, source: 'polyhaven_hdri', query: hdriLib.query, page: page });
  }

  function hdriGet(item) {
    if (!hooks.libraryGet) return;
    hdriLib.seq = ++libSeq;
    hdriLib.getting = { id: item.id, name: item.name };
    hdriLib.parts = '';
    el['rd-hdri-status'].textContent = 'Đang tải ' + item.name + ' (Poly Haven)...';
    renderHdriLibrary();
    hooks.libraryGet({ seq: hdriLib.seq, source: 'polyhaven_hdri', id: item.id, zip: null });
  }

  function renderHdriLibrary() {
    const list = el['rd-hdri-list'];
    list.textContent = '';
    favShown('hdri', hdriLib.items).forEach((item) => {
      const li = document.createElement('li');
      li.className = 'rd-lib-item';
      const thumb = document.createElement('img');
      thumb.className = 'rd-lib-thumb';
      thumb.alt = '';
      thumb.loading = 'lazy';
      if (/^https:\/\//.test(item.thumb || '')) thumb.src = item.thumb;
      const name = document.createElement('span');
      name.className = 'rd-lib-name';
      name.textContent = item.name;
      const use = document.createElement('button');
      use.type = 'button';
      use.className = 'rd-reset rd-lib-use';
      use.textContent = hdriLib.getting && hdriLib.getting.id === item.id ? 'Đang tải...' : 'Dùng';
      use.disabled = !!hdriLib.getting;
      use.title = 'Tải ảnh HDRI ' + item.name + ' và dùng làm bầu trời';
      use.addEventListener('click', () => hdriGet(item));
      li.appendChild(thumb);
      li.appendChild(name);
      li.appendChild(use);
      li.appendChild(favButton('polyhaven_hdri', item));
      list.appendChild(li);
    });
    el['rd-hdri-more'].hidden = favs.only.hdri || !hdriLib.more || hdriLib.busy;
    el['rd-hdri-search'].disabled = hdriLib.busy;
  }

  function onHdriLibrary(d) {
    hdriLib.busy = false;
    if (d.error) {
      hdriLib.more = false;
      el['rd-hdri-status'].textContent = String(d.error);
    } else {
      const items = (Array.isArray(d.items) ? d.items : []).filter((i) => i && typeof i.id === 'string')
        .map((i) => ({ id: i.id, name: String(i.name || i.id), thumb: String(i.thumb || '') }));
      hdriLib.items = hdriLib.items.concat(items);
      hdriLib.more = !!d.more;
      el['rd-hdri-status'].textContent = hdriLib.items.length ? hdriLib.items.length + ' ảnh HDRI từ Poly Haven (CC0).' : 'Không tìm thấy ảnh HDRI nào.';
    }
    renderHdriLibrary();
  }

  function onHdriLibraryFile(d) {
    const getting = hdriLib.getting;
    if (d.error) {
      hdriLib.getting = null;
      el['rd-hdri-status'].textContent = String(d.error).replace('vật liệu', 'ảnh HDRI');
      renderHdriLibrary();
      return;
    }
    hdriLib.parts += typeof d.data === 'string' ? d.data : '';
    if (!d.done) return;
    const url = hdriLib.parts;
    hdriLib.parts = '';
    hdriLib.getting = null;
    el['rd-hdri-status'].textContent = 'Đã tải ' + getting.name + '.';
    renderHdriLibrary();
    useHdri(url, getting.name + ' (Poly Haven, CC0)');
  }

  // ---- Mô hình thư viện (Poly Haven, CC0; tab Mô hình): tìm như thư viện HDRI (nguồn polyhaven_model). Ruby gửi một
  // file .gltf tự chứa; hộp bao của mô hình (gốc ở giữa đáy, mét) là cỡ hộp thay thế đặt trong SketchUp.
  function assetSearch(page) {
    if (!hooks.librarySearch) return;
    assets.seq = ++libSeq;
    assets.query = el['rd-asset-q'].value.trim();
    assets.page = page;
    if (!page) assets.items = [];
    assets.busy = true;
    el['rd-asset-status'].textContent = 'Đang tìm trên Poly Haven...';
    renderAssets();
    hooks.librarySearch({ seq: assets.seq, source: 'polyhaven_model', query: assets.query, page: page });
  }

  function onAssetList(d) {
    assets.busy = false;
    if (d.error) {
      assets.more = false;
      el['rd-asset-status'].textContent = String(d.error);
    } else {
      const items = (Array.isArray(d.items) ? d.items : []).filter((i) => i && typeof i.id === 'string')
        .map((i) => ({ id: i.id, name: String(i.name || i.id), thumb: String(i.thumb || '') }));
      assets.items = assets.items.concat(items);
      assets.more = !!d.more;
      el['rd-asset-status'].textContent = assets.items.length ? assets.items.length + ' mô hình từ Poly Haven (CC0).' : 'Không tìm thấy mô hình nào.';
    }
    renderAssets();
  }

  function renderAssets() {
    if (!stage) return;
    const list = el['rd-asset-list'];
    list.textContent = '';
    favShown('assets', assets.items).forEach((item) => {
      const li = document.createElement('li');
      li.className = 'rd-lib-item';
      li.draggable = true;
      li.title = 'Kéo thả vào khung render để đặt ' + item.name;
      li.addEventListener('dragstart', (event) => {
        assets.dragging = item;
        if (event.dataTransfer) {
          event.dataTransfer.effectAllowed = 'copy';
          event.dataTransfer.setData('text/plain', item.name);
        }
      });
      li.addEventListener('dragend', () => { assets.dragging = null; });
      const thumb = document.createElement('img');
      thumb.className = 'rd-lib-thumb';
      thumb.alt = '';
      thumb.loading = 'lazy';
      thumb.draggable = false;
      if (/^https:\/\//.test(item.thumb || '')) thumb.src = item.thumb;
      const name = document.createElement('span');
      name.className = 'rd-lib-name';
      name.textContent = item.name;
      const use = document.createElement('button');
      use.type = 'button';
      use.className = 'rd-reset rd-lib-use';
      use.dataset.assetId = item.id;
      use.setAttribute('aria-pressed', assets.placing === item.id ? 'true' : 'false');
      use.textContent = assets.waiting[item.id] ? 'Đang tải...' : 'Đặt';
      use.title = 'Tải ' + item.name + ' rồi bấm lên một mặt trong khung render để đặt';
      use.addEventListener('click', () => {
        assets.placing = assets.placing === item.id ? null : item.id;
        if (assets.placing) requestAsset(item.id, item.name);
        renderAssets();
      });
      li.appendChild(thumb);
      li.appendChild(name);
      li.appendChild(use);
      li.appendChild(favButton('polyhaven_model', item));
      const area = scatterEntry(scatter.selected);
      if (area) {
        const inArea = scatterSettings(area).items.some((i) => i.id === item.id);
        const add = document.createElement('button');
        add.type = 'button';
        add.className = 'rd-reset rd-lib-use';
        add.dataset.scatterId = item.id;
        add.setAttribute('aria-pressed', inArea || (scatter.adding && scatter.adding.id === item.id) ? 'true' : 'false');
        add.disabled = inArea;
        add.textContent = 'Rải';
        add.title = 'Thêm ' + item.name + ' vào vùng rải đang chọn';
        add.addEventListener('click', () => addScatterItem(item.id, item.name));
        li.appendChild(add);
      }
      list.appendChild(li);
    });
    el['rd-asset-more'].hidden = favs.only.assets || !assets.more || assets.busy;
    el['rd-asset-search'].disabled = assets.busy;
    el['render-canvas'].classList.toggle('rd-placing', lights.placing !== null || assets.placing !== null);
    if (assets.placing) {
      const item = assets.items.concat(favList('assets')).find((i) => i.id === assets.placing);
      el['rd-asset-status'].textContent = (assets.waiting[assets.placing] ? 'Đang tải mô hình. ' : '') + 'Bấm lên một mặt trong khung render để đặt ' +
        (item ? item.name : 'mô hình') + ' (Esc để thôi).';
    }
    renderScatter();
  }

  function requestAsset(id, name) {
    if (!hooks.assetGet || assets.waiting[id] || (assets.loaded[id] && assets.loaded[id].template)) return;
    assets.waiting[id] = name || id;
    assets.parts[id] = '';
    delete assets.loaded[id]; // thử lại sau lỗi
    hooks.assetGet({ id: id });
  }

  function assetFailed(id, message) {
    assets.loaded[id] = { error: message };
    delete assets.waiting[id];
    delete assets.parts[id];
    if (assets.placing === id) assets.placing = null;
    if (assets.drop && assets.drop.id === id) assets.drop = null;
    if (scatter.adding && scatter.adding.id === id) scatter.adding = null;
    setMsg(message, true);
    el['rd-asset-status'].textContent = message;
    renderAssets();
  }

  // Đọc file .gltf tự chứa, dời mô hình về gốc ở giữa đáy hộp bao; xong thì vẽ lại các bản đặt đang chờ, đặt bản vừa thả.
  function parseAsset(id) {
    const name = assets.waiting[id];
    const text = assets.parts[id];
    delete assets.parts[id];
    const fail = (error) => assetFailed(id, 'Không đọc được mô hình ' + name + ': ' + (error && error.message ? error.message : error));
    try {
      new THREE.GLTFLoader().parse(text, '', (gltf) => {
        const root = gltf.scene;
        root.updateMatrixWorld(true);
        const box = new THREE.Box3().setFromObject(root);
        if (box.isEmpty()) {
          fail('mô hình rỗng');
          return;
        }
        const size = box.getSize(new THREE.Vector3());
        const center = box.getCenter(new THREE.Vector3());
        root.position.sub(new THREE.Vector3(center.x, box.min.y, center.z));
        const template = new THREE.Group();
        template.add(root);
        template.traverse((obj) => {
          if (!obj.isMesh) return;
          obj.castShadow = true;
          obj.receiveShadow = true;
          obj.userData.vgdAsset = id;
          if (obj.material && obj.material.map) obj.material.map.anisotropy = quality.anisotropy;
        });
        const round = (v) => Math.max(0.001, Math.round(v * 10000) / 10000);
        assets.loaded[id] = { template: template, size: [round(size.x), round(size.y), round(size.z)], name: name };
        delete assets.waiting[id];
        if (modelRoot) {
          rebuildAssets(modelRoot);
          rebuildScatter();
          bounds = new THREE.Box3().setFromObject(modelRoot);
          fitShadow();
          dirty = true;
        }
        if (assets.drop && assets.drop.id === id) placeDropped();
        if (scatter.adding && scatter.adding.id === id) addScatterItem(id, name);
        el['rd-asset-status'].textContent = 'Đã tải ' + name + '.';
        renderAssets();
      }, fail);
    } catch (error) {
      fail(error); // GLTFLoader ném lỗi ngay khi dữ liệu không phải glTF
    }
  }

  function placeDropped() {
    const drop = assets.drop;
    assets.drop = null;
    if (drop) placeAssetAt(drop.x, drop.y, drop.id);
  }

  // Điểm bấm trên mặt của model (không trúng mặt nào thì mặt phẳng đáy của model), gửi Ruby đặt hộp thay thế.
  function placeAssetAt(clientX, clientY, id) {
    const got = assets.loaded[id];
    if (!got || !got.template) {
      setMsg('Mô hình đang tải, chờ xong rồi bấm lại.');
      return;
    }
    if (!modelRoot || !hooks.addAsset) return;
    screenRay(clientX, clientY);
    const hit = raycaster.intersectObject(modelRoot, true).find((h) => h.object.isMesh && h.face);
    let point = hit ? hit.point : null;
    if (!point) {
      const floor = new THREE.Plane(new THREE.Vector3(0, 1, 0), -(bounds && !bounds.isEmpty() ? bounds.min.y : 0));
      point = raycaster.ray.intersectPlane(floor, new THREE.Vector3());
    }
    if (!point) {
      setMsg('Bấm lên một mặt của model để đặt mô hình.');
      return;
    }
    assets.placing = null;
    assets.added = got.name;
    hooks.addAsset({ id: id, name: got.name, size: got.size, point: point.toArray() });
    setMsg('Đang thêm ' + got.name + ' vào model...');
    renderAssets();
  }

  function clearAssets() {
    assets.wrappers.forEach((g) => {
      if (g.parent) g.parent.remove(g);
      g.traverse((obj) => {
        if (!obj.userData.placeholder) return;
        obj.geometry.dispose();
        obj.material.dispose();
      });
    });
    assets.wrappers = [];
  }

  // Gắn mô hình vào từng node hộp thay thế (cùng vị trí, hướng, tỉ lệ của bản đặt). Node ở hệ SketchUp (inch, Z lên):
  // đổi mét sang inch và Y lên thành Z lên. Mô hình chưa tải thì vẽ tạm khung hộp và xin Ruby.
  function rebuildAssets(root) {
    clearAssets();
    const nodes = [];
    root.traverse((obj) => {
      const d = obj.userData;
      if (d && d.asset && typeof d.pid === 'number' && typeof d.asset.id === 'string') nodes.push(obj);
    });
    nodes.forEach((node) => {
      const a = node.userData.asset;
      const got = assets.loaded[a.id];
      let shape;
      if (got && got.template) {
        shape = got.template.clone();
      } else {
        const s = Array.isArray(a.size) && a.size.length === 3 ? a.size : [1, 1, 1];
        shape = new THREE.LineSegments(new THREE.EdgesGeometry(new THREE.BoxGeometry(s[0], s[1], s[2])),
          new THREE.LineBasicMaterial({ color: new THREE.Color(0.55, 0.6, 0.65), toneMapped: false }));
        shape.position.y = s[1] / 2;
        shape.userData.placeholder = true;
        shape.raycast = () => {};
        if (!got || !got.error) requestAsset(a.id, a.name);
      }
      const g = new THREE.Group();
      g.scale.setScalar(1 / 0.0254);
      g.rotation.x = Math.PI / 2;
      g.userData.assetPid = node.userData.pid;
      g.userData.assetId = a.id;
      g.userData.real = !shape.userData.placeholder;
      g.add(shape);
      node.add(g);
      assets.wrappers.push(g);
    });
    root.updateMatrixWorld(true);
  }

  // ---- Vùng rải: đọc tam giác của từng vùng trước khi gom instancing (nhóm lặp lại có thể bị gom), rải bằng
  // VGDRenderScatter.sample, mỗi mesh của mô hình một InstancedMesh. Mô hình chưa tải thì xin Ruby, tải xong vẽ lại.
  function scatterEntry(pid) {
    for (let i = 0; i < scatter.list.length; i++) if (scatter.list[i].pid === pid) return scatter.list[i];
    return null;
  }

  function scatterSettings(entry) {
    const raw = Object.prototype.hasOwnProperty.call(scatter.local, entry.pid) ? scatter.local[entry.pid] : entry.base;
    return VGDRenderScatter.normalize(raw);
  }

  function areaTriangles(node) {
    const out = [];
    const v = new THREE.Vector3();
    node.traverse((obj) => {
      if (!obj.isMesh || !obj.geometry || !obj.geometry.attributes.position) return;
      const pos = obj.geometry.attributes.position;
      const index = obj.geometry.index;
      const n = index ? index.count : pos.count;
      for (let i = 0; i + 2 < n; i += 3) {
        for (let k = 0; k < 3; k++) {
          v.fromBufferAttribute(pos, index ? index.getX(i + k) : i + k).applyMatrix4(obj.matrixWorld);
          out.push(v.x, v.y, v.z);
        }
      }
    });
    return new Float32Array(out);
  }

  function collectScatter(root) {
    root.updateMatrixWorld(true);
    const list = [];
    root.traverse((obj) => {
      const d = obj.userData;
      if (d && d.scatter && typeof d.pid === 'number') {
        list.push({ pid: d.pid, base: VGDRenderScatter.normalize(d.scatter), tris: areaTriangles(obj), area: 0, wanted: 0, count: 0, drawn: 0 });
      }
    });
    scatter.list = list;
    if (scatter.want !== null && scatterEntry(scatter.want)) {
      scatter.selected = scatter.want;
      scatter.want = null;
      showProps('scatter');
    }
    if (!scatterEntry(scatter.selected)) scatter.selected = null;
  }

  function clearScatter() {
    if (!scatter.group) return;
    scatter.group.children.forEach((inst) => inst.dispose()); // hình, vật liệu là của mô hình đã tải: giữ lại
    if (scatter.group.parent) scatter.group.parent.remove(scatter.group);
    scatter.group = null;
  }

  function rebuildScatter() {
    clearScatter();
    if (!modelRoot) return;
    const group = new THREE.Group();
    group.name = 'scatter';
    group.matrixAutoUpdate = false;
    group.matrix.copy(modelRoot.matrixWorld).invert();
    const up = new THREE.Vector3(0, 1, 0);
    const q = new THREE.Quaternion();
    const pos = new THREE.Vector3();
    const size = new THREE.Vector3();
    const place = new THREE.Matrix4();
    const m = new THREE.Matrix4();
    scatter.list.forEach((entry) => {
      const s = scatterSettings(entry);
      const r = VGDRenderScatter.sample(entry.tris, s);
      entry.area = r.area;
      entry.wanted = r.wanted;
      entry.count = r.points.length;
      entry.drawn = 0;
      s.items.forEach((item, index) => {
        const points = r.points.filter((p) => p.item === index);
        if (!points.length) return;
        const got = assets.loaded[item.id];
        if (!got || !got.template) {
          if (!got || !got.error) requestAsset(item.id, item.name);
          return;
        }
        got.template.updateMatrixWorld(true);
        got.template.traverse((mesh) => {
          if (!mesh.isMesh) return;
          const inst = new THREE.InstancedMesh(mesh.geometry, mesh.material, points.length);
          points.forEach((p, i) => {
            q.setFromAxisAngle(up, p.rotation);
            place.compose(pos.set(p.x, p.y, p.z), q, size.setScalar(p.scale));
            inst.setMatrixAt(i, m.multiplyMatrices(place, mesh.matrixWorld));
          });
          inst.instanceMatrix.needsUpdate = true;
          inst.computeBoundingSphere();
          inst.castShadow = true;
          inst.receiveShadow = true;
          inst.userData.vgdAsset = item.id;
          inst.userData.scatterPid = entry.pid;
          group.add(inst);
        });
        entry.drawn += points.length;
      });
    });
    if (!group.children.length) return;
    modelRoot.add(group);
    group.updateMatrixWorld(true);
    scatter.group = group;
  }

  // Vẽ lại sau khi đổi thiết lập (hộp bao đổi theo: bóng đổ ôm cả mô hình rải).
  function refreshScatter() {
    rebuildScatter();
    if (modelRoot) {
      bounds = new THREE.Box3().setFromObject(modelRoot);
      fitShadow();
    }
    dirty = true;
  }

  // Sửa một thông số của vùng đang chọn. done: lưu (Ruby ghi vào nhóm); không thì chỉ xem trước.
  function changeScatter(key, value, done) {
    const entry = scatterEntry(scatter.selected);
    if (!entry) return;
    const next = scatterSettings(entry);
    next[key] = value;
    scatter.local[entry.pid] = VGDRenderScatter.normalize(next);
    refreshScatter();
    renderAssets();
    if (!done || !hooks.saveScatter) return;
    scatter.seq += 1;
    scatter.pending[entry.pid] = scatter.seq;
    hooks.saveScatter(entry.pid, scatter.local[entry.pid], scatter.seq);
  }

  // Thêm một mô hình thư viện vào vùng đang chọn (cần cỡ của mô hình: chưa tải thì tải xong mới thêm).
  function addScatterItem(id, name) {
    const entry = scatterEntry(scatter.selected);
    const pending = scatter.adding;
    scatter.adding = null;
    if (!entry || (pending && pending.pid !== entry.pid)) { // không còn vùng, hoặc đã chọn vùng khác trong lúc tải
      renderAssets();
      return;
    }
    const got = assets.loaded[id];
    if (!got || !got.template) {
      scatter.adding = { id: id, pid: entry.pid };
      requestAsset(id, name);
      el['rd-asset-status'].textContent = 'Đang tải ' + name + ' để rải.';
      renderAssets();
      return;
    }
    const items = scatterSettings(entry).items;
    if (items.some((i) => i.id === id)) return;
    if (items.length >= VGDRenderScatter.MAX_ITEMS) {
      setMsg('Mỗi vùng rải tối đa ' + VGDRenderScatter.MAX_ITEMS + ' loại mô hình.', true);
      return;
    }
    changeScatter('items', items.concat([{ id: id, name: got.name, size: got.size }]), true);
  }

  function renderScatter() {
    syncPropsTab();
    const names = VGDRenderScatter.names(scatter.list);
    el['rd-scatter-list'].replaceChildren(...scatter.list.map((entry, i) => {
      const li = document.createElement('li');
      li.className = 'rd-item';
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'rd-item-name';
      btn.textContent = names[i] + ' (' + entry.count + ' mô hình)';
      btn.setAttribute('aria-pressed', entry.pid === scatter.selected ? 'true' : 'false');
      btn.addEventListener('click', () => {
        scatter.selected = scatter.selected === entry.pid ? null : entry.pid;
        if (scatter.selected) showProps('scatter');
        renderAssets();
      });
      li.appendChild(btn);
      return li;
    }));
    el['rd-scatter-empty'].hidden = scatter.list.length > 0;
    const entry = scatterEntry(scatter.selected);
    el['rd-scatter-edit'].hidden = !entry;
    if (!entry) return;
    const s = scatterSettings(entry);
    el['rd-scatter-name'].textContent = names[scatter.list.indexOf(entry)];
    el['rd-scatter-items'].replaceChildren(...s.items.map((item) => {
      const li = document.createElement('li');
      li.className = 'rd-item';
      const label = document.createElement('span');
      label.className = 'rd-item-name';
      label.textContent = item.name;
      const remove = document.createElement('button');
      remove.type = 'button';
      remove.className = 'rd-reset';
      remove.dataset.scatterRemove = item.id;
      remove.textContent = 'Bỏ';
      remove.title = 'Bỏ ' + item.name + ' khỏi vùng rải';
      remove.addEventListener('click', () => changeScatter('items', scatterSettings(entry).items.filter((i) => i.id !== item.id), true));
      li.appendChild(label);
      li.appendChild(remove);
      return li;
    }));
    el['rd-scatter-rotate'].setAttribute('aria-checked', s.rotate ? 'true' : 'false');
    stage.querySelectorAll('#rd-scatter-edit input[data-scatter]').forEach((input) => {
      const value = s[input.dataset.scatter];
      if (value === undefined || document.activeElement === input) return;
      input.value = input.type === 'range' ? value : String(value).replace('.', ',');
    });
    const area = String(Math.round(entry.area * 10) / 10).replace('.', ',');
    let info;
    if (!(entry.area > 0)) info = 'Nhóm này không có mặt nằm ngang để rải.';
    else if (!s.items.length) info = 'Mặt rải được ' + area + ' m². Bấm Rải ở một mô hình trong danh sách trên để thêm vào vùng.';
    else {
      info = entry.count + ' mô hình trên ' + area + ' m².';
      if (entry.wanted > entry.count) info += ' Khung render vẽ tối đa ' + VGDRenderScatter.MAX_POINTS + ' mô hình một vùng.';
      if (entry.drawn < entry.count) info += ' Đang tải mô hình...';
    }
    el['rd-scatter-info'].textContent = info;
  }

  function countMeshes(obj) {
    let n = 0;
    obj.traverse((o) => { if (o.isMesh) n++; });
    return n;
  }

  // ---- Đèn: dựng đèn three.js theo node đèn của model (vị trí, hướng của bản đặt; chiếu theo trục -Z của bản đặt).
  function lightSettings(entry) {
    const raw = Object.prototype.hasOwnProperty.call(lights.local, entry.pid) ? lights.local[entry.pid] : entry.base;
    return VGDRenderLights.normalize(raw, entry.type);
  }

  function lightEntry(pid) {
    for (let i = 0; i < lights.list.length; i++) if (lights.list[i].pid === pid) return lights.list[i];
    return null;
  }

  function clearLights() {
    if (!lights.group) return;
    lights.list.forEach((entry) => {
      entry.obj.dispose(); // gồm cả bản đồ bóng của đèn rọi
      entry.marker.material.dispose();
    });
    scene.remove(lights.group);
    lights.group = null;
    lights.list = [];
  }

  function rebuildLights(root) {
    clearLights();
    const found = [];
    root.traverse((obj) => {
      const d = obj.userData;
      if (d && d.light && typeof d.pid === 'number' && VGDRenderLights.TYPES.indexOf(d.light.type) >= 0) found.push(obj);
    });
    lights.group = new THREE.Group();
    lights.group.name = 'lights';
    if (!markerGeometry) markerGeometry = new THREE.SphereGeometry(0.04, 16, 12);
    lights.skipped = Math.max(0, found.length - VGDRenderLights.MAX_LIGHTS);
    found.slice(0, VGDRenderLights.MAX_LIGHTS).forEach((node) => {
      const type = node.userData.light.type;
      const pos = new THREE.Vector3();
      const quat = new THREE.Quaternion();
      const scl = new THREE.Vector3();
      node.matrixWorld.decompose(pos, quat, scl);
      let obj;
      if (type === 'spot') {
        obj = new THREE.SpotLight(0xffffff, 1, 0, Math.PI / 6, 0, 2);
        obj.target.position.copy(pos).add(new THREE.Vector3(0, 0, -1).applyQuaternion(quat));
        lights.group.add(obj.target);
        obj.shadow.mapSize.set(1024, 1024);
        obj.shadow.bias = -0.0002;
        obj.shadow.camera.near = 0.05;
      } else if (type === 'rect' || type === 'strip') { // đèn dải: mảng sáng rất hẹp (three.js không có đèn dạng đường)
        if (!lights.rectReady) {
          THREE.RectAreaLightUniformsLib.init();
          lights.rectReady = true;
        }
        obj = new THREE.RectAreaLight(0xffffff, 1, 1, 1);
      } else {
        obj = new THREE.PointLight(0xffffff, 1, 0, 2);
      }
      obj.position.copy(pos);
      obj.quaternion.copy(quat);
      const marker = new THREE.Mesh(markerGeometry, new THREE.MeshBasicMaterial({ toneMapped: false }));
      marker.position.copy(pos);
      marker.userData.pid = node.userData.pid;
      lights.group.add(obj);
      lights.group.add(marker);
      // Cỡ đèn mảng, đèn dải theo tỉ lệ của bản đặt (node gốc đã đổi inch sang mét: bỏ phần đó).
      const entry = { pid: node.userData.pid, type: type, base: VGDRenderLights.normalize(node.userData.light, type), obj: obj, marker: marker,
        factor: { x: scl.x / 0.0254, y: scl.y / 0.0254 } };
      lights.list.push(entry);
    });
    let spots = 0;
    lights.list.forEach((entry) => {
      entry.shadowSlot = entry.type === 'spot' && spots < 4; // tối đa 4 đèn rọi đổ bóng (mỗi bóng một bản đồ)
      if (entry.type === 'spot') spots++;
      applyLight(entry);
    });
    scene.add(lights.group);
    if (lights.want !== null && lightEntry(lights.want)) {
      lights.selected = lights.want;
      lights.want = null;
      showProps('light');
    }
    if (lights.selected !== null && !lightEntry(lights.selected)) lights.selected = null;
    renderLights();
  }

  function applyLight(entry) {
    probe.stale = true;
    const s = lightSettings(entry);
    const rgb = VGDRenderLights.kelvinRgb(s.temperature);
    entry.obj.color.setRGB(rgb[0], rgb[1], rgb[2]).convertSRGBToLinear();
    entry.obj.intensity = VGDRenderLights.intensity(s);
    entry.obj.visible = s.on;
    if (entry.type === 'spot') {
      const cone = VGDRenderLights.spotCone(s);
      entry.obj.angle = cone.angle;
      entry.obj.penumbra = cone.penumbra;
      entry.obj.castShadow = !!(quality && quality.shadows && entry.shadowSlot);
    } else if (entry.type === 'rect') {
      entry.obj.width = s.width * entry.factor.x;
      entry.obj.height = s.height * entry.factor.y;
    } else if (entry.type === 'strip') {
      entry.obj.width = s.length * entry.factor.x;
      entry.obj.height = VGDRenderLights.STRIP_WIDTH * entry.factor.y;
    }
    entry.marker.material.color.setRGB(rgb[0], rgb[1], rgb[2]);
    entry.marker.scale.setScalar(entry.pid === lights.selected ? 1.8 : 1);
    entry.marker.visible = markersShown();
    showRange(entry);
    dirty = true;
  }

  // Sửa một thông số của đèn đang chọn. done: lưu (Ruby ghi vào bản đặt); không thì chỉ xem trước.
  function changeLight(key, value, done) {
    const entry = lightEntry(lights.selected);
    if (!entry) return;
    const next = lightSettings(entry);
    next[key] = value;
    lights.local[entry.pid] = VGDRenderLights.normalize(next, entry.type);
    applyLight(entry);
    renderLights();
    if (!done || !hooks.saveLight) return;
    lights.seq += 1;
    lights.pending[entry.pid] = lights.seq;
    hooks.saveLight(entry.pid, lights.local[entry.pid], lights.seq);
  }

  function screenRay(clientX, clientY) {
    const rect = el['render-canvas'].getBoundingClientRect();
    raycaster.setFromCamera(new THREE.Vector2((clientX - rect.left) / rect.width * 2 - 1, -(clientY - rect.top) / rect.height * 2 + 1), camera);
    raycaster.near = 0;
    raycaster.far = Infinity;
  }

  // Đặt đèn: điểm bấm trên mặt và pháp tuyến của mặt (quay về phía máy ảnh), gửi Ruby thêm bản đặt vào model.
  function placeLightAt(clientX, clientY) {
    if (!modelRoot || !hooks.addLight) return;
    screenRay(clientX, clientY);
    const hit = raycaster.intersectObject(modelRoot, true).find((h) => h.object.isMesh && h.face);
    if (!hit) {
      setMsg('Bấm lên một mặt của model để đặt đèn.');
      return;
    }
    const m = new THREE.Matrix4();
    if (hit.object.isInstancedMesh && hit.instanceId !== undefined) {
      hit.object.getMatrixAt(hit.instanceId, m);
      m.premultiply(hit.object.matrixWorld);
    } else {
      m.copy(hit.object.matrixWorld);
    }
    const normal = hit.face.normal.clone().applyNormalMatrix(new THREE.Matrix3().getNormalMatrix(m)).normalize();
    if (normal.dot(raycaster.ray.direction) > 0) normal.negate();
    hooks.addLight({ type: lights.placing, point: hit.point.toArray(), normal: normal.toArray() });
    lights.placing = null;
    renderLights();
  }

  function pickLightAt(clientX, clientY) {
    if (!lights.group) return false;
    screenRay(clientX, clientY);
    const hit = raycaster.intersectObjects(lights.list.map((entry) => entry.marker), false)[0];
    if (!hit) return false;
    lights.selected = hit.object.userData.pid;
    showProps('light');
    renderLights();
    return true;
  }

  // Công cụ Chọn đối tượng: dấu đèn trước, rồi nhóm / component ngoài cùng dưới con trỏ (bấm chỗ trống: bỏ chọn).
  // Chọn nhiều như SketchUp (từ 0.20.0-beta.42): Ctrl + bấm thêm, Shift + bấm thêm / bớt, Ctrl + Shift + bấm bớt;
  // có phím mà bấm chỗ trống thì giữ nguyên.
  function pickModelAt(clientX, clientY, keys) {
    const ctrl = !!keys && (keys.ctrlKey || keys.metaKey);
    const shift = !!keys && keys.shiftKey;
    if ((!ctrl && !shift && pickLightAt(clientX, clientY)) || !modelRoot) return;
    screenRay(clientX, clientY);
    const hit = raycaster.intersectObject(modelRoot, true).find((h) => (h.object.isMesh || h.object.isLine) && shownInModel(h.object));
    const pid = hit ? objectPid(hit.object, hit.instanceId) : null;
    if (!ctrl && !shift) {
      selectObject(pid);
      return;
    }
    if (pid === null) return;
    const has = picked.list.indexOf(pid) >= 0;
    const without = picked.list.filter((p) => p !== pid);
    if (ctrl && shift) setPicked(without, picked.pid === pid ? without[without.length - 1] : picked.pid);
    else if (ctrl || !has) setPicked(has ? picked.list : picked.list.concat(pid), pid);
    else setPicked(without, picked.pid === pid ? without[without.length - 1] : picked.pid);
  }

  // Bấm đúp lên vật (từ 0.20.0-beta.46, như D5): giữ hướng nhìn, đưa camera tới sao cho cả đối tượng ngoài cùng đó (mặt
  // rời: chỉ phần hình đó) vừa khung, tâm ở giữa. Đi bộ thì không làm (chân phải bám sàn).
  function focusObjectAt(clientX, clientY) {
    if (!modelRoot || nav.state.mode === 'walk') return;
    screenRay(clientX, clientY);
    const hit = raycaster.intersectObject(modelRoot, true).find((h) => (h.object.isMesh || h.object.isLine) && shownInModel(h.object));
    if (!hit) return;
    const pid = objectPid(hit.object, hit.instanceId);
    focusBox(pid === null ? partBox(hit.object, hit.instanceId, new THREE.Box3()) : objectBox(pid), pid);
  }

  // Phím Z (như D5, từ 0.20.0-beta.56): phóng tới đối tượng đang chọn, không có thì tới đèn đang chọn.
  function focusSelected() {
    if (!modelRoot || nav.state.mode === 'walk') return false;
    if (picked.pid !== null) return focusBox(objectBox(picked.pid), picked.pid);
    const entry = lightEntry(lights.selected);
    if (!entry) return false;
    return focusBox(new THREE.Box3().setFromCenterAndSize(entry.marker.position, new THREE.Vector3(1, 1, 1)), null);
  }

  // Đưa cả hộp box vào khung, tâm ở giữa, giữ hướng nhìn.
  function focusBox(box, pid) {
    if (box.isEmpty() || nav.locked()) return false;
    pushBack();
    const center = box.getCenter(new THREE.Vector3());
    const radius = Math.max(box.getSize(new THREE.Vector3()).length() / 2, 0.05);
    const half = Math.min(THREE.MathUtils.degToRad(camera.fov) / 2, Math.atan(Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2) * camera.aspect));
    const dir = camera.position.clone().sub(nav.target());
    if (dir.lengthSq() < 1e-9) dir.set(1, 0.7, 1);
    updateClipping();
    nav.lookAt(center.clone().add(dir.normalize().multiplyScalar(radius / Math.sin(half))), center);
    lastFocus = { pid: pid, center: center.toArray(), radius: radius };
    dirty = true;
    return true;
  }

  // Hộp bao (tọa độ khung render) của một phần hình; InstancedMesh thì của bản instanceId.
  function partBox(obj, instanceId, out) {
    if (!obj.geometry) return out.makeEmpty();
    if (!obj.geometry.boundingBox) obj.geometry.computeBoundingBox();
    out.copy(obj.geometry.boundingBox);
    if (obj.isInstancedMesh && typeof instanceId === 'number') {
      const m = new THREE.Matrix4();
      obj.getMatrixAt(instanceId, m);
      out.applyMatrix4(m);
    }
    return out.applyMatrix4(obj.matrixWorld);
  }

  // Hộp bao mọi phần hình đang hiện thuộc đối tượng pid (gồm các bản nằm trong InstancedMesh).
  function objectBox(pid) {
    const box = new THREE.Box3();
    const part = new THREE.Box3();
    modelRoot.updateMatrixWorld();
    modelRoot.traverse((obj) => {
      if (!(obj.isMesh || obj.isLine) || !shownInModel(obj)) return;
      if (obj.isInstancedMesh) {
        for (let i = 0; i < obj.count; i++) if (objectPid(obj, i) === pid) box.union(partBox(obj, i, part));
      } else if (objectPid(obj) === pid) {
        box.union(partBox(obj, null, part));
      }
    });
    return box;
  }

  function shownInModel(obj) {
    for (let o = obj; o; o = o.parent) if (!o.visible) return false;
    return true;
  }

  // pid của đối tượng SketchUp ngoài cùng chứa phần hình obj (bản instanceId của InstancedMesh), null nếu là mặt rời.
  function objectPid(obj, instanceId) {
    for (let o = obj; o && o !== modelRoot; o = o.parent) {
      if (typeof o.userData.scatterPid === 'number') return o.userData.scatterPid;
      if (typeof o.userData.assetPid === 'number') return o.userData.assetPid;
    }
    const top = obj.isInstancedMesh && obj.userData.objects ? obj.userData.objects[instanceId] : topObject(obj, modelRoot);
    return top && typeof top.userData.pid === 'number' && !top.userData.light ? top.userData.pid : null;
  }

  function selectObject(pid) {
    setPicked(pid === null ? [] : [pid], pid);
  }

  // Đặt danh sách đang chọn và đối tượng chính (Thuộc tính hiện thông tin của nó; đổi đối tượng chính thì xin lại thông tin).
  function setPicked(list, primary) {
    const next = list.filter((p, i) => list.indexOf(p) === i);
    const pid = next.length ? (next.indexOf(primary) >= 0 ? primary : next[next.length - 1]) : null;
    const changed = pid !== picked.pid;
    picked.list = next;
    picked.pid = pid;
    picked.note = '';
    if (changed) {
      picked.info = null;
      picked.error = null;
    }
    if (pid !== null) {
      if (lights.selected !== null) {
        lights.selected = null;
        renderLights();
      }
      showProps('object');
      if (changed && hooks.objectInfo) hooks.objectInfo({ pid: pid });
    }
    renderObject();
    markObject();
  }

  // Chọn hai chiều (từ 0.20.0-beta.34, chọn nhiều từ beta.42): Ruby báo pid các đối tượng ngoài cùng đang chọn trong
  // SketchUp ({pid, pids}; rỗng: bỏ chọn). Một đèn thì chọn đèn; nhóm / component có trong khung thì bật Chọn đối tượng,
  // viền và Thuộc tính như bấm trong khung (đèn lẫn trong nhiều thứ, cái không có trong khung thì bỏ qua).
  function onSelection(data) {
    const d = data || {};
    const pids = (Array.isArray(d.pids) ? d.pids : typeof d.pid === 'number' ? [d.pid] : []).filter((p) => typeof p === 'number');
    if (!stage || !modelRoot) return;
    if (!pids.length) {
      if (picked.pid !== null) selectObject(null);
      return;
    }
    if (pids.length === 1 && lightEntry(pids[0])) {
      const pid = pids[0];
      if (lights.selected === pid) return;
      if (picked.pid !== null) selectObject(null);
      lights.selected = pid;
      showProps('light');
      setPick('model');
      return;
    }
    const boxes = objectBoxes(pids.filter((p) => !lightEntry(p)));
    const shown = pids.filter((p) => boxes.has(p));
    if (!shown.length) return; // không có trong khung (ẩn, chưa nhập)
    if (pickMode === 'model' && shown.join() === picked.list.join()) return;
    setPick('model');
    setPicked(shown, shown.indexOf(d.pid) >= 0 ? d.pid : shown[0]);
  }

  // Khung viền quanh đối tượng đang chọn: hộp bao mọi phần hình của nó (kể cả các bản trong InstancedMesh).
  function objectBox(pid) {
    return objectBoxes(pid === null ? [] : [pid]).get(pid) || new THREE.Box3();
  }

  // Hộp bao của nhiều đối tượng trong một lượt duyệt model: Map pid → Box3 (chỉ cái có hình đang hiện).
  function objectBoxes(pids) {
    const boxes = new Map();
    if (!modelRoot || !pids.length) return boxes;
    const want = new Set(pids);
    const grow = (pid, box) => {
      if (!want.has(pid) || box.isEmpty()) return;
      if (!boxes.has(pid)) boxes.set(pid, new THREE.Box3());
      boxes.get(pid).union(box);
    };
    modelRoot.updateMatrixWorld(true);
    const part = new THREE.Box3();
    const m = new THREE.Matrix4();
    modelRoot.traverse((o) => {
      if (!(o.isMesh || o.isLine) || !shownInModel(o)) return;
      if (!o.isInstancedMesh) {
        const pid = objectPid(o);
        if (want.has(pid)) grow(pid, part.setFromObject(o));
        return;
      }
      if (!o.geometry.boundingBox) o.geometry.computeBoundingBox();
      for (let i = 0; i < o.count; i += 1) {
        const pid = objectPid(o, i);
        if (!want.has(pid)) continue;
        o.getMatrixAt(i, m);
        grow(pid, part.copy(o.geometry.boundingBox).applyMatrix4(m.premultiply(o.matrixWorld)));
      }
    });
    return boxes;
  }

  // Hiện khung viền (mỗi đối tượng đang chọn một khung) khi công cụ Chọn đối tượng đang bật; ẩn khi xuất ảnh / video
  // (không lẫn vào file).
  function markObject() {
    if (!stage) return;
    const show = pickMode === 'model' && !out.rendering;
    const boxes = show ? objectBoxes(picked.list) : new Map();
    const list = picked.list.filter((p) => boxes.has(p));
    while (picked.helpers.length < list.length) {
      const helper = new THREE.Box3Helper(new THREE.Box3(), new THREE.Color(1, 0.62, 0.1));
      helper.material.depthTest = false;
      helper.material.toneMapped = false;
      helper.renderOrder = 999;
      helper.raycast = () => {};
      scene.add(helper);
      picked.helpers.push(helper);
    }
    picked.helpers.forEach((helper, i) => {
      helper.visible = i < list.length;
      if (helper.visible) helper.box.copy(boxes.get(list[i]));
    });
    picked.shown = list;
    dirty = true;
  }

  function shownHelpers() {
    return picked.helpers.filter((h) => h.visible);
  }

  // Khung viền của đối tượng chính đang hiện (kiểm thử đọc), hoặc null.
  function primaryBox() {
    const i = (picked.shown || []).indexOf(picked.pid);
    const h = i >= 0 ? picked.helpers[i] : null;
    return h && h.visible ? [h.box.min.toArray(), h.box.max.toArray()] : null;
  }

  // Dấu đèn và viền chọn theo trạng thái hiện tại (gọi khi bắt đầu / xong một lần xuất).
  function showHelpers() {
    lights.list.forEach((e) => {
      e.marker.visible = markersShown();
      showRange(e);
    });
    markObject();
  }

  // ---- Tầm chiếu của đèn (Alt + L, như D5 2.9): khung lưới tới chỗ độ rọi còn RANGE_LUX (đèn rọi: hình nón theo góc
  // chiếu; đèn điểm, mảng, dải: hình cầu). Chỉ trên khung xem, ẩn khi xuất như dấu đèn.
  const RANGE_LUX = 5;
  let rangeKit = null;

  function setRanges(on) {
    rangesOn = on;
    showHelpers();
    dirty = true;
  }

  function rangeGeometry() {
    if (!rangeKit) {
      const cone = new THREE.ConeGeometry(1, 1, 24, 1, true);
      cone.translate(0, -0.5, 0); // đỉnh ở gốc, mở về phía -y
      rangeKit = { sphere: new THREE.SphereGeometry(1, 24, 12), cone: cone,
        material: new THREE.MeshBasicMaterial({ wireframe: true, transparent: true, opacity: 0.35, toneMapped: false, depthWrite: false }) };
    }
    return rangeKit;
  }

  function showRange(entry) {
    const s = lightSettings(entry);
    const on = rangesOn && s.on && !out.rendering;
    if (!on) {
      if (entry.range) entry.range.visible = false;
      return;
    }
    const kit = rangeGeometry();
    const spot = entry.type === 'spot';
    if (!entry.range) {
      entry.range = new THREE.Mesh(spot ? kit.cone : kit.sphere, kit.material.clone());
      entry.range.userData.range = true;
      lights.group.add(entry.range);
    }
    const reach = Math.sqrt(s.power / (spot ? Math.PI : 4 * Math.PI) / RANGE_LUX); // m: cd / d² = RANGE_LUX
    entry.range.position.copy(entry.obj.position);
    entry.range.material.color.copy(entry.marker.material.color);
    if (spot) {
      const r = reach * Math.tan(entry.obj.angle);
      entry.range.scale.set(r, reach, r);
      const dir = entry.obj.target.position.clone().sub(entry.obj.position).normalize();
      entry.range.quaternion.setFromUnitVectors(new THREE.Vector3(0, -1, 0), dir);
    } else entry.range.scale.setScalar(reach);
    entry.range.visible = true;
  }

  // Số thứ phụ trợ đang hiện trong cảnh (dấu đèn, viền chọn): lúc xuất phải là 0 (kiểm thử đọc out.helpers).
  function helpersShown() {
    return lights.list.filter((e) => e.marker.visible).length + rangesShown() + shownHelpers().length;
  }

  function rangesShown() {
    return lights.list.filter((e) => e.range && e.range.visible).length;
  }

  const OBJECT_KINDS = { group: 'Nhóm', component: 'Component' };

  function renderObject() {
    if (!stage) return;
    syncPropsTab();
    const info = picked.info;
    el['rd-obj-hint'].hidden = picked.pid !== null;
    el['rd-obj-edit'].hidden = picked.pid === null || !info;
    el['rd-obj-msg'].hidden = picked.pid === null || !(picked.error || picked.note || !info);
    el['rd-obj-msg'].textContent = picked.error || picked.note || (info ? '' : 'Đang đọc thông tin...');
    el['rd-obj-msg'].classList.toggle('rd-obj-error', !!picked.error);
    el['rd-obj-count'].hidden = picked.list.length < 2;
    el['rd-obj-count'].textContent = 'Đang chọn ' + picked.list.length + ' đối tượng. Thông tin dưới đây là đối tượng bấm sau cùng.';
    if (!info) return;
    el['rd-obj-name'].textContent = info.name || info.definition || OBJECT_KINDS[info.kind] || '';
    const size = Array.isArray(info.size) ? info.size.join(' × ') + ' mm' : '';
    const rows = [['Loại', OBJECT_KINDS[info.kind] || ''], ['Định nghĩa', info.definition], ['Tag', info.tag || 'Không có tag'],
      ['Vật liệu', info.material || 'Mặc định'], ['Kích thước', size], ['Số bản trong model', String(info.copies)]];
    el['rd-obj-info'].replaceChildren(...rows.flatMap(([label, value]) => {
      const dt = document.createElement('dt');
      dt.textContent = label;
      const dd = document.createElement('dd');
      dd.className = 'vgd-selectable';
      dd.textContent = value === undefined || value === null ? '' : String(value);
      return [dt, dd];
    }));
  }

  function renderLights() {
    if (!stage) return;
    syncPropsTab();
    el['rd-light-add'].querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', b.dataset.lightAdd === lights.placing ? 'true' : 'false'));
    el['render-canvas'].classList.toggle('rd-placing', lights.placing !== null || assets.placing !== null);
    el['rd-light-hint'].textContent = lights.placing ?
      'Bấm lên một mặt trong khung render để đặt ' + VGDRenderLights.LABELS[lights.placing].toLowerCase() + ' (Esc để thôi).' :
      'Bấm loại đèn rồi bấm lên một mặt trong khung render: đèn chiếu ra từ mặt đó (trần: chiếu xuống). Đèn là component trong model SketchUp, Ctrl+Z được.';
    const names = VGDRenderLights.names(lights.list);
    el['rd-light-list'].replaceChildren(...lights.list.map((entry, i) => {
      const li = document.createElement('li');
      li.className = 'rd-item';
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'rd-item-name';
      btn.textContent = names[i] + (lightSettings(entry).on ? '' : ' (tắt)');
      btn.setAttribute('aria-pressed', entry.pid === lights.selected ? 'true' : 'false');
      btn.addEventListener('click', () => {
        lights.selected = entry.pid;
        showProps('light');
        renderLights();
      });
      li.appendChild(btn);
      return li;
    }));
    el['rd-light-empty'].hidden = lights.list.length > 0 && !lights.skipped;
    el['rd-light-empty'].textContent = lights.skipped ? 'Khung render chỉ bật ' + VGDRenderLights.MAX_LIGHTS + ' đèn đầu, ' + lights.skipped + ' đèn còn lại không sáng.' :
      'Model chưa có đèn.';
    const entry = lightEntry(lights.selected);
    el['rd-light-edit'].hidden = !entry;
    lights.list.forEach((e) => {
      e.marker.scale.setScalar(e.pid === lights.selected ? 1.8 : 1);
      e.marker.visible = markersShown();
    });
    dirty = true;
    if (!entry) return;
    const s = lightSettings(entry);
    el['rd-light-name'].textContent = names[lights.list.indexOf(entry)];
    el['rd-light-on'].setAttribute('aria-checked', s.on ? 'true' : 'false');
    el['rd-light-spot'].hidden = entry.type !== 'spot';
    el['rd-light-rect'].hidden = entry.type !== 'rect';
    el['rd-light-strip'].hidden = entry.type !== 'strip';
    stage.querySelectorAll('#rd-props-light input[data-light]').forEach((input) => {
      const value = s[input.dataset.light];
      if (value === undefined || document.activeElement === input) return;
      input.value = input.type === 'range' ? value : String(value).replace('.', ',');
    });
  }

  // Sửa một thông số mặt trời. done: lưu (nhả thanh kéo, nhập số, bấm nút); không thì chỉ xem trước.
  function changeSun(key, value, done) {
    const next = envSettings();
    const toCustom = (key === 'follow' && value === false) || (key !== 'follow' && key !== 'intensity');
    if (toCustom && next.sun.follow && env.sun && env.sun.follow) {
      // Bỏ theo SketchUp: bắt đầu từ ngày giờ đang thấy, không nhảy về ngày giờ cũ.
      ['month', 'day', 'hour'].forEach((k) => { if (typeof env.sun[k] === 'number') next.sun[k] = env.sun[k]; });
    }
    next.sun[key] = value;
    if (toCustom) next.sun.follow = false; // kéo ngày giờ = tự chỉnh
    env.local = VGDRenderEnv.normalize(next);
    env.scene = null;
    applyEnv();
    renderEnv();
    if (!done || !hooks.saveEnv) return;
    env.seq += 1;
    env.pending = env.seq;
    hooks.saveEnv(env.local, env.seq);
  }

  function renderEnv() {
    if (!stage) return;
    const settings = envSettings();
    const s = env.sun || {};
    const follow = settings.sun.follow;
    el['rd-sun-follow'].setAttribute('aria-pressed', follow ? 'true' : 'false');
    el['rd-sun-custom'].setAttribute('aria-pressed', follow ? 'false' : 'true');
    const shown = { month: s.month || settings.sun.month, day: s.day || settings.sun.day,
      hour: typeof s.hour === 'number' ? s.hour : settings.sun.hour, intensity: settings.sun.intensity };
    stage.querySelectorAll(ENV_INPUTS).forEach((input) => {
      const key = input.dataset.env;
      const value = input.dataset.group === 'sun' ? shown[key] : settings[input.dataset.group][key];
      if (document.activeElement === input && input.type !== 'range') return;
      input.value = input.type === 'range' ? value : (key === 'hour' ? VGDRenderEnv.hourText(value) : numberText(value));
    });
    const sk = settings.sky;
    el['rd-sky-modes'].querySelectorAll('button').forEach((button) => button.setAttribute('aria-pressed', button.dataset.sky === sk.mode ? 'true' : 'false'));
    el['rd-sky-bg'].setAttribute('aria-checked', sk.background ? 'true' : 'false');
    el['rd-fog-on'].setAttribute('aria-checked', settings.fog.on ? 'true' : 'false');
    el['rd-ao-on'].setAttribute('aria-checked', settings.ao.on ? 'true' : 'false');
    el['rd-bloom-on'].setAttribute('aria-checked', settings.bloom.on ? 'true' : 'false');
    el['rd-bounce-on'].setAttribute('aria-checked', settings.bounce.on ? 'true' : 'false');
    stage.querySelector('#rd-bounce-strength').disabled = stage.querySelector('#rd-bounce-strength-num').disabled = !settings.bounce.on;
    el['rd-ssr-on'].setAttribute('aria-checked', settings.ssr.on ? 'true' : 'false');
    el['rd-smaa-on'].setAttribute('aria-checked', settings.smaa.on ? 'true' : 'false');
    el['rd-dof-on'].setAttribute('aria-checked', settings.dof.on ? 'true' : 'false');
    el['rd-vignette-on'].setAttribute('aria-checked', settings.vignette.on ? 'true' : 'false');
    ['autoexp', 'flare', 'chroma'].forEach((group) => el['rd-' + group + '-on'].setAttribute('aria-checked', settings[group].on ? 'true' : 'false'));
    ['flare', 'chroma'].forEach((group) => {
      stage.querySelector('#rd-' + group + '-strength').disabled = stage.querySelector('#rd-' + group + '-strength-num').disabled = !settings[group].on;
    });
    ['focus', 'blur'].forEach((k) => { stage.querySelector('#rd-dof-' + k).disabled = stage.querySelector('#rd-dof-' + k + '-num').disabled = !settings.dof.on; });
    el['rd-dof-center'].disabled = !settings.dof.on;
    el['rd-grade-reset'].disabled = !VGDRenderEnv.gradeOn(settings.grade);
    syncFolds();
    ['darkness', 'offset'].forEach((k) => { stage.querySelector('#rd-vignette-' + k).disabled = stage.querySelector('#rd-vignette-' + k + '-num').disabled = !settings.vignette.on; });
    ['opacity', 'distance', 'thickness'].forEach((k) => { stage.querySelector('#rd-ssr-' + k).disabled = stage.querySelector('#rd-ssr-' + k + '-num').disabled = !settings.ssr.on; });
    ['intensity', 'radius'].forEach((k) => { stage.querySelector('#rd-ao-' + k).disabled = stage.querySelector('#rd-ao-' + k + '-num').disabled = !settings.ao.on; });
    ['strength', 'threshold', 'radius'].forEach((k) => { stage.querySelector('#rd-bloom-' + k).disabled = stage.querySelector('#rd-bloom-' + k + '-num').disabled = !settings.bloom.on; });
    el['rd-post-hint'].textContent = quality && !quality.effects ? 'Mức chất lượng Thấp không chạy hậu kỳ. Chọn Vừa hoặc Cao để thấy AO và tỏa sáng.' :
      'Hậu kỳ làm khung render chậm hơn một chút. Máy yếu thì tắt bớt hoặc chọn chất lượng Thấp.';
    el['rd-hdri-name'].textContent = sk.hdri ? sk.hdriName || 'Ảnh HDRI' : 'Chưa chọn';
    el['rd-hdri-name'].title = el['rd-hdri-name'].textContent;
    stage.querySelector('#rd-sky-rotation').disabled = stage.querySelector('#rd-sky-rotation-num').disabled = sk.mode !== 'hdri';
    stage.querySelector('#rd-fog-distance').disabled = stage.querySelector('#rd-fog-distance-num').disabled = !settings.fog.on;
    el['rd-sky-hint'].textContent = sk.mode === 'hdri' && sk.hdri && !hdri.textures[sk.hdri] ?
      (hdri.failed[sk.hdri] ? 'Không đọc được ảnh HDRI này, đang dùng Phòng chụp.' : 'Đang nạp ảnh HDRI...') :
      sk.mode === 'sunset' ? 'Bầu trời chiều ấm và mờ. Mặt trời theo giờ đặt ở thẻ Mặt trời.' :
      sk.mode === 'overcast' ? 'Trời nhiều mây: nắng yếu, bóng mềm.' : '';
    const geo = env.geo;
    if (typeof s.elevation === 'number') {
      el['rd-sun-info'].textContent = s.elevation > -2 ?
        'Mặt trời cao ' + Math.round(s.elevation) + '°, hướng ' + VGDRenderEnv.compass(s.azimuth) + ' (' + Math.round(s.azimuth) + '°), ngày ' +
        shown.day + '/' + shown.month + ' lúc ' + VGDRenderEnv.hourText(shown.hour) + '.' :
        'Mặt trời đã lặn (' + shown.day + '/' + shown.month + ' lúc ' + VGDRenderEnv.hourText(shown.hour) + '): chỉ còn ánh sáng nền.';
    }
    if (!geo) el['rd-geo-info'].textContent = 'Đang đọc vị trí của model...';
    else {
      const place = [geo.city, geo.country].filter(Boolean).join(', ');
      const where = (place ? place + ' ' : '') + '(' + numberText(geo.lat) + '°, ' + numberText(geo.lon) + '°), múi giờ ' +
        (geo.tz >= 0 ? '+' : '') + numberText(geo.tz) + ', hướng Bắc lệch ' + numberText(geo.north) + '°.';
      el['rd-geo-info'].textContent = (geo.located ? 'Vị trí: ' : 'Model chưa đặt vị trí địa lý (Window > Model Info > Geo-location), đang dùng: ') + where;
    }
    markLookState();
  }

  function setMsg(text, error) {
    el['render-msg'].textContent = text || '';
    el['render-msg'].classList.toggle('error', !!error);
  }

  function setLoading(text) {
    reading = false;
    el['render-loading'].hidden = !text;
    el['render-loading-text'].textContent = text || '';
    ['render-loading-bar', 'render-loading-time', 'render-loading-cancel', 'render-reload'].forEach((id) => { el[id].hidden = true; });
  }

  // Màn chờ đọc model: logo, chữ, thanh tiến trình (cả quá trình: đọc 0-85%, nhận 90%, dựng khung 97%), thời gian đã
  // chạy và còn lại (ms của khâu đọc, Ruby báo), nút Hủy.
  function setReadProgress(text, frac, read, ms) {
    setLoading(text);
    reading = true;
    el['render-loading-bar'].hidden = false;
    el['render-loading-bar'].value = Math.max(0, Math.min(1, frac));
    el['render-loading-cancel'].hidden = false;
    if (ms === undefined) return;
    const secs = (t) => Math.max(1, Math.round(t / 1000)) + ' giây';
    el['render-loading-time'].hidden = false;
    el['render-loading-time'].textContent = 'Đã chạy ' + secs(ms) +
      (read > 0.05 && read < 1 ? ' · còn khoảng ' + secs(ms * (1 - read) / read) : '');
  }

  // Nút Hủy: báo Ruby dừng đọc (Ruby bỏ hết phần đã đọc), bỏ model đang nhận / dựng dở, giữ model đang xem.
  function cancelRead() {
    loadSeq++;
    incoming = null;
    cancelAsked = true;
    if (hooks.cancel) hooks.cancel();
    showCancelled();
  }

  function showCancelled() {
    el['render-sync'].hidden = true;
    if (modelRoot) {
      setLoading('');
      setMsg('Đã hủy đọc model. Khung đang giữ model cũ; bấm Nhập model (hoặc Đồng bộ trong SketchUp) để đọc lại.');
      return;
    }
    setLoading('Đã hủy đọc model.');
    el['render-reload'].textContent = 'Đọc lại model';
    el['render-reload'].hidden = false;
  }

  // Mở file .skp khác khi khung đã có model (từ 0.20.0-beta.52, anh chọn chờ bấm Nhập): không tự đọc file mới. Bỏ model
  // của file cũ (đèn, cây rải, đối tượng đang chọn là của file cũ, sửa nữa sẽ ghi nhầm vào file mới), hiện màn chờ có nút
  // Nhập model. Đang ở Sơ đồ thì lúc bật Render khung không có model nên tự đọc như lần mở đầu.
  function waitForImport() {
    loadSeq++;
    incoming = null;
    cancelAsked = false;
    const empty = new THREE.Group();
    clearAssets();
    clearScatter();
    disposeModel();
    meshCache = new Map();
    missingMeshes = 0;
    bounds = null;
    collectScatter(empty);
    rebuildLights(empty);
    renderScatter();
    setPicked([], null);
    el['render-sync'].hidden = true;
    setLoading('SketchUp vừa mở file khác. Bấm Nhập model để đọc file này.');
    el['render-reload'].textContent = 'Nhập model';
    el['render-reload'].hidden = false;
    dirty = true;
  }

  function resize() {
    if (!active || out.rendering) {
      resizeLater = true;
      return;
    }
    resizeLater = false;
    const w = Math.max(1, el['rd-view'].clientWidth);
    const h = Math.max(1, el['rd-view'].clientHeight);
    renderer.setSize(w, h, false);
    if (post.composer) post.composer.setSize(w, h);
    camera.aspect = w / h;
    nav.setSize(w, h);
    updateFrame();
    dirty = true;
  }

  function refresh() {
    setReadProgress('Đang đọc model...', 0);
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
    // Vật liệu theo thiết lập dùng chung ảnh với vật liệu gốc: trả vật liệu gốc cho mesh rồi mới dọn, để ảnh của vật
    // liệu gốc còn giữ (LiveSync) không bị trả nhầm.
    physByBase.forEach(disposePhys);
    physByBase = new Map();
    modelRoot.traverse((obj) => {
      if (!obj.isMesh) return;
      if (!Array.isArray(obj.material)) obj.material = baseOf(obj.material);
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
      inst.castShadow = first.castShadow; // InstancedMesh mới mặc định không đổ / nhận bóng (lỗi trước 0.20.0-beta.12)
      inst.receiveShadow = first.receiveShadow;
      inst.userData.objects = meshes.map((mesh) => topObject(mesh, root)); // ảnh kênh vùng đối tượng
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
    loads++;
    probe.stale = true;
    const resolved = resolveMeshes(root);
    missingMeshes = resolved.missing;
    clearAssets();
    clearScatter();
    disposeModel(cacheResources(resolved.cache));
    meshCache = resolved.cache;
    modelRoot = root;
    thumbs.clear(); // model mới: vẽ lại ảnh thu nhỏ
    backStack.length = 0;
    prepareMaterials(modelRoot);
    collectScatter(modelRoot);
    const inst = buildInstances(modelRoot);
    applyAllMaterials();
    scene.add(modelRoot);
    modelRoot.updateMatrixWorld(true);
    rebuildLights(modelRoot);
    rebuildAssets(modelRoot);
    rebuildScatter();
    renderAssets();
    if (picked.list.length) {
      const still = objectBoxes(picked.list);
      setPicked(picked.list.filter((p) => still.has(p)), picked.pid);
    } else {
      markObject();
    }
    bounds = new THREE.Box3().setFromObject(modelRoot);
    fitShadow();
    stats = Object.assign({}, stats, inst);
    if (update) updateClipping();
    else if (sketchupCamera) applySketchupCamera();
    else fitView();
    dirty = true;
  }

  // Mặt trời chiếu theo hướng sunDir (applyEnv), hộp bóng ôm vừa model.
  // Khung bóng mặt trời ôm sát hộp bao model nhìn theo tia nắng (từ 0.20.0-beta.37; trước là cầu bao, rộng hơn nên mỗi điểm
  // ảnh bóng to hơn, bóng nhòe). Máy ảnh bóng đặt như three.js tự đặt lúc vẽ (vị trí nắng, nhìn về tâm), nên hộp chiếu đối
  // xứng quanh trục nhìn. Độ nhòe và normalBias theo cỡ điểm ảnh bóng.
  function fitShadow() {
    if (!bounds || bounds.isEmpty()) return;
    const center = bounds.getCenter(new THREE.Vector3());
    const radius = Math.max(bounds.getSize(new THREE.Vector3()).length() / 2, 0.5);
    sun.target.position.copy(center);
    sun.position.copy(center).add(sunDir.clone().multiplyScalar(radius * 2));
    sun.updateMatrixWorld();
    sun.target.updateMatrixWorld();
    const cam = sun.shadow.camera;
    cam.position.copy(sun.position);
    cam.lookAt(center);
    cam.updateMatrixWorld();
    let hx = 0;
    let hy = 0;
    let zMin = Infinity;
    let zMax = -Infinity;
    const p = new THREE.Vector3();
    boxCorners(bounds).forEach((corner) => {
      p.copy(corner).applyMatrix4(cam.matrixWorldInverse);
      hx = Math.max(hx, Math.abs(p.x));
      hy = Math.max(hy, Math.abs(p.y));
      zMin = Math.min(zMin, p.z);
      zMax = Math.max(zMax, p.z);
    });
    const margin = radius * 0.01 + 0.01;
    cam.left = -(hx + margin);
    cam.right = hx + margin;
    cam.bottom = -(hy + margin);
    cam.top = hy + margin;
    cam.near = Math.max(-zMax - margin, 0.01);
    cam.far = -zMin + margin;
    cam.updateProjectionMatrix();
    shadowFit.sphere = radius;
    shadowFit.texel = 2 * (Math.max(hx, hy) + margin) / sun.shadow.mapSize.x;
    sun.shadow.radius = VGDRenderQuality.shadowRadius(shadowFit.soft * SHADOW_SOFT, shadowFit.texel, quality.shadowSoftMax);
    sun.shadow.normalBias = THREE.MathUtils.clamp(shadowFit.texel * 1.5, 0.002, 0.05);
  }

  function probeOn() {
    return !!(quality && quality.probe && modelRoot && camera);
  }

  // Gọi mỗi khung: máy ảnh đứng yên đủ lâu mà ảnh chụp cũ (cảnh đổi, hoặc máy ảnh đã dời) thì chụp lại.
  function trackProbe(now) {
    if (!probeOn()) {
      if (probe.saved.size) dropProbe();
      if (envBase.map && scene.environment !== envBase.map) applyBounce();
      return;
    }
    if (!probe.last.equals(camera.position)) {
      probe.last.copy(camera.position);
      probe.moved = now;
      return;
    }
    if (now - probe.moved < PROBE_IDLE) return;
    if (probe.stale || camera.position.distanceTo(probe.at) > PROBE_MOVE) updateProbe();
  }

  function updateProbe() {
    const started = performance.now();
    if (!probe.cube) {
      probe.cube = new THREE.WebGLCubeRenderTarget(PROBE_SIZE, { type: THREE.HalfFloatType });
      probe.camera = new THREE.CubeCamera(0.05, 1000, probe.cube);
    }
    probe.camera.children.forEach((cam) => {
      cam.near = camera.near;
      cam.far = camera.far;
      cam.updateProjectionMatrix();
    });
    probe.camera.position.copy(camera.position);
    probe.camera.updateMatrixWorld();
    const hidden = [];
    lights.list.forEach((e) => { if (e.marker.visible) hidden.push(e.marker); });
    hidden.push(...shownHelpers());
    hidden.forEach((obj) => { obj.visible = false; });
    probe.helpers = helpersShown();
    useBaseEnv(); // chụp với môi trường gốc: ánh sáng hắt chỉ dội một lần
    probe.base = scene.environment === envBase.map;
    renderer.shadowMap.autoUpdate = false; // bóng không đổi theo máy ảnh: vẽ bản đồ bóng một lần cho cả 6 hướng
    renderer.shadowMap.needsUpdate = true;
    probe.camera.update(renderer, scene);
    renderer.shadowMap.autoUpdate = true;
    hidden.forEach((obj) => { obj.visible = true; });
    const old = probe.rt;
    probe.rt = pmrem.fromCubemap(probe.cube.texture);
    probe.at.copy(camera.position);
    probe.stale = false;
    probe.updates++;
    probe.ms = Math.round(performance.now() - started);
    applyProbe();
    applyBounce();
    if (old) old.dispose();
    dirty = true;
  }

  // Gán ảnh chụp cho vật liệu bóng; vật liệu hết bóng (đổi thiết lập) thì trả envMap cũ.
  function applyProbe() {
    const using = new Set();
    eachMaterial((mat) => {
      if (!mat.isMeshStandardMaterial || !(mat.roughness < PROBE_ROUGHNESS || mat.metalness > 0.5)) return;
      using.add(mat);
      if (!probe.saved.has(mat)) probe.saved.set(mat, { envMap: mat.envMap, intensity: mat.envMapIntensity });
      mat.envMap = probe.rt.texture;
      mat.envMapIntensity = 1; // ảnh chụp đã là độ sáng thật của cảnh
    });
    probe.saved.forEach((old, mat) => {
      if (using.has(mat)) return;
      mat.envMap = old.envMap;
      mat.envMapIntensity = old.intensity;
      probe.saved.delete(mat);
    });
  }

  function dropProbe() {
    probe.saved.forEach((old, mat) => {
      mat.envMap = old.envMap;
      mat.envMapIntensity = old.intensity;
    });
    probe.saved.clear();
    probe.stale = true;
    applyBounce();
  }

  function boxCorners(box) {
    const list = [];
    [box.min.x, box.max.x].forEach((x) => [box.min.y, box.max.y].forEach((y) => [box.min.z, box.max.z].forEach((z) => {
      list.push(new THREE.Vector3(x, y, z));
    })));
    return list;
  }

  // Lọc bóng PCF của three.js r187 lấy 5 điểm (vogel disk); bản đồ bóng mức Cao lấy SHADOW_TAPS điểm cho viền bóng mịn, các
  // bản đồ nhỏ hơn giữ đúng 5 điểm như cũ. Sửa chuỗi shader dùng chung trước khi dịch shader nào; không khớp (three.js đổi)
  // thì để nguyên và báo false.
  function patchShadowChunk() {
    const chunk = THREE.ShaderChunk.shadowmap_pars_fragment;
    if (chunk.indexOf('vgdTaps') >= 0) return true;
    const pattern = /shadow = \(\s*texture\( shadowMap, vec3\( shadowCoord\.xy \+ vogelDiskSample\( 0, 5, phi \)[\s\S]*?\) \* 0\.2;/g;
    const found = chunk.match(pattern);
    if (!found || found.length !== 1 || (found[0].match(/vogelDiskSample/g) || []).length !== 5) return false;
    THREE.ShaderChunk.shadowmap_pars_fragment = chunk.replace(pattern, [
      'int vgdTaps = shadowMapSize.x > ' + SHADOW_TAPS_SIZE.toFixed(1) + ' && shadowRadius > 0.0 ? ' + SHADOW_TAPS + ' : 5;',
      'float vgdSum = 0.0;',
      'for ( int i = 0; i < ' + SHADOW_TAPS + '; i ++ ) {',
      '  if ( i >= vgdTaps ) break;',
      '  vgdSum += texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( i, vgdTaps, phi ) * radius, shadowCoord.z ) );',
      '}',
      'shadow = vgdSum / float( vgdTaps );'].join('\n'));
    return true;
  }

  function bounceDebug() {
    const settings = envSettings();
    const isProbe = !!(probe.rt && scene.environment === probe.rt.texture);
    return { on: settings.bounce.on, active: bounceOn(settings), envIsProbe: isProbe, intensity: isProbe ? scene.environmentIntensity : null,
      capturedBase: probe.base };
  }

  function shadowDebug() {
    const cam = sun.shadow.camera;
    let inside = 0;
    if (bounds && !bounds.isEmpty()) {
      boxCorners(bounds).forEach((corner) => {
        const p = corner.applyMatrix4(cam.matrixWorldInverse);
        if (p.x >= cam.left && p.x <= cam.right && p.y >= cam.bottom && p.y <= cam.top && -p.z >= cam.near && -p.z <= cam.far) inside++;
      });
    }
    return { patched: shadowFit.patched, taps: sun.shadow.mapSize.x > SHADOW_TAPS_SIZE ? SHADOW_TAPS : 5, radius: sun.shadow.radius,
      texel: shadowFit.texel, max: quality.shadowSoftMax, normalBias: sun.shadow.normalBias, inside: inside,
      area: (cam.right - cam.left) * (cam.top - cam.bottom), sphereArea: 4 * shadowFit.sphere * shadowFit.sphere };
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
    applyCamera(cam.eye, cam.target, verticalFov(cam, camera.aspect), null, true);
  }

  // Đặt camera (tọa độ khung render). fov: góc theo chiều dọc. twoPoint: true / false đổi phép chiếu, null giữ nguyên.
  // quiet: chỉ cập nhật bảng Camera khi góc nhìn (fov) đổi (đồng bộ góc nhìn gửi tới 60 lần / giây).
  function applyCamera(eye, target, fov, twoPoint, quiet) {
    const fovBefore = camera.fov;
    camera.fov = THREE.MathUtils.clamp(fov, VGDRenderCamera.LIMITS.fov[0], VGDRenderCamera.LIMITS.fov[1]);
    if (twoPoint !== null && twoPoint !== undefined && !!twoPoint !== nav.state.twoPoint) nav.setTwoPoint(!!twoPoint);
    updateClipping();
    nav.lookAt(new THREE.Vector3().fromArray(eye), new THREE.Vector3().fromArray(target));
    if (!quiet || camera.fov !== fovBefore) syncPanel();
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

  function finishLoad(buffer, receiveMs, update, seq) {
    if (seq !== loadSeq) return; // đã bấm Hủy trong lúc nhận / chờ dựng
    const started = performance.now();
    const fail = (error) => {
      setLoading('');
      el['render-sync'].hidden = true;
      setMsg('Không đọc được model: ' + (error && error.message ? error.message : error), true);
    };
    try {
      new THREE.GLTFLoader().parse(buffer, '', (gltf) => {
        if (seq !== loadSeq) return;
        setModel(gltf.scene, update);
        stats.load_ms = Math.round(performance.now() - started + receiveMs);
        setLoading('');
        el['render-sync'].hidden = true;
        setMsg('');
        if (update) updates++;
        // Khung render thiếu hình mà Ruby tưởng đã có (ví dụ trang vừa nạp lại): xin gửi đủ.
        if (missingMeshes && hooks.request) hooks.request(true);
        renderStats();
        renderOut(); // nút Xuất ảnh chỉ bật khi có model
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
    if (active) updateKeyHint();
    if (out.rendering) return; // đang xuất: khung vẽ dùng cho từng mảnh ảnh
    if (active && resizeLater) resize();
    if (active && dt) nav.update(dt);
    if (active && views.fly) stepFly(now);
    if (active) updateSkyMaps();
    if (active) trackProbe(now);
    if (syncMove.pending && now >= syncMove.until) {
      syncMove.pending = false; // vừa dừng quay: vẽ lại đủ chất lượng
      dirty = true;
    }
    if (active && !dirty && !syncMove.pending && makeThumb(now)) dirty = true; // vẽ lại khung xem ngay sau ảnh thu nhỏ
    if (!active || !dirty) return;
    dirty = false;
    const light = !syncMove.off && now < syncMove.until;
    if (light) syncMove.pending = true;
    draw(light);
    if (!light && thumbNow) captureThumb();
    if (!light && envSettings().autoexp.on && measureExposure()) dirty = true; // còn chỉnh: vẽ lại khung sau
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

  // Hook kiểm thử: vật liệu đang vẽ theo từng khóa (loại vật liệu three.js, thông số chính), bóng đổ.
  function materialsDebug() {
    const byKey = {};
    if (modelRoot) {
      modelRoot.traverse((obj) => {
        if (!obj.isMesh || Array.isArray(obj.material)) return;
        const key = baseOf(obj.material).userData.vgd;
        if (!key || byKey[key]) return;
        const m = obj.material;
        byKey[key] = { type: m.type, color: m.color.toArray().map((v) => Math.round(v * 1000) / 1000), roughness: m.roughness,
          metalness: m.metalness, transmission: m.transmission || 0, opacity: m.opacity, transparent: m.transparent,
          alphaTest: m.alphaTest, emissiveIntensity: m.emissiveIntensity, sheen: m.sheen || 0, castShadow: obj.castShadow,
          envProbe: !!(probe.rt && m.envMap === probe.rt.texture),
          maps: ['map', 'normalMap', 'roughnessMap', 'metalnessMap', 'aoMap', 'emissiveMap', 'alphaMap'].filter((prop) => !!m[prop]),
          repeat: m.map ? Math.round(m.map.repeat.x * 1000) / 1000 : null, normalScale: m.normalScale ? m.normalScale.toArray() : null };
      });
    }
    return { list: mats.list.map((m) => m.key), settings: Object.keys(mats.settings), local: Object.keys(mats.local),
      selected: mats.selected, loaded: mats.loaded, byKey: byKey, phys: physByBase.size,
      images: { loaded: Array.from(imgs.textures.keys()), urls: Object.keys(imgs.urls), stored: imgs.stored.slice(), requested: Object.keys(imgs.requested) },
      tab: !!el['rd-pane-props'] && !el['rd-pane-props'].hidden && !el['rd-props-mat'].hidden && !el['rd-side'].hidden };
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
      incoming = { parts: [], started: performance.now(), update: update, seq: ++loadSeq };
      cancelAsked = false;
      stats = Object.assign({}, data.stats);
      if (data.camera) sketchupCamera = data.camera;
      if (update) {
        if (reading) setLoading(''); // cập nhật đọc lâu đã hiện màn chờ: đọc xong thì bỏ
        el['render-sync'].hidden = false; // cập nhật nhỏ: không che khung, chỉ hiện chữ ở thanh công cụ
      } else setReadProgress('Đang nhận model (' + (data.stats.bytes / 1048576).toFixed(1) + ' MB)...', 0.9);
    },
    onChunk: function (text) {
      if (incoming) incoming.parts.push(decodeBase64(text));
    },
    // Ruby đang đọc model từng lượt (Dialog#render_step): stage 'read', frac 0..1, faces / total, ms đã chạy, full.
    onProgress: function (data) {
      if (!stage || cancelAsked) return;
      const frac = Math.max(0, Math.min(1, +data.frac || 0));
      setReadProgress('Đang ' + (data.full ? 'đọc' : 'cập nhật') + ' model... ' + Math.floor(frac * 100) + '%', frac * 0.85, frac, data.ms);
    },
    // Ruby đã dừng đọc theo nút Hủy.
    onCancelled: function () {
      if (!stage) return;
      if (cancelAsked) {
        cancelAsked = false;
        return;
      }
      loadSeq++;
      incoming = null;
      showCancelled();
    },
    onEnd: function () {
      if (!incoming) return;
      const receiveMs = performance.now() - incoming.started;
      const buffer = joinParts(incoming.parts);
      const update = incoming.update;
      const seq = incoming.seq;
      incoming = null;
      if (update) {
        finishLoad(buffer, receiveMs, true, seq);
        return;
      }
      setReadProgress('Đang dựng khung render...', 0.97);
      setTimeout(() => finishLoad(buffer, receiveMs, false, seq), 30); // nhường một khung để chữ "Đang dựng" kịp hiện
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
      if (!stage) return;
      syncMove.until = performance.now() + SYNC_IDLE;
      applySketchupCamera();
    },
    // Danh sách góc nhìn từ Ruby: {pages, saved, message?, error?}. Gửi sau mỗi lần nạp đủ model, lưu, Scene đổi.
    onViews: function (data) {
      const d = data || {};
      views.pages = VGDRenderViews.pages(d.pages);
      views.saved = VGDRenderViews.normalize(d.saved);
      views.mode = d.mode === 'all' ? 'all' : 'separate';
      views.loaded = true;
      views.pending = false;
      if (views.editing && !VGDRenderViews.find(views.saved, views.editing)) views.editing = null;
      if (views.active && !activeView()) views.active = null; // góc đang chọn đã bị xóa, hoặc Scene không còn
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
      if (!out.job) renderOut(); // số góc của video
    },
    // Môi trường từ Ruby: {settings, geo, sketchup, seq?, error?}. Gửi sau mỗi lần nạp đủ model, lưu, hoàn tác, đổi
    // Shadows / Geo-location trong SketchUp.
    onEnv: function (data) {
      const d = data || {};
      env.settings = VGDRenderEnv.normalize(d.settings);
      env.geo = d.geo && typeof d.geo === 'object' ? d.geo : null;
      env.sketchup = d.sketchup && Array.isArray(d.sketchup.direction) ? d.sketchup : null;
      env.loaded = true;
      const seq = typeof d.seq === 'number' ? d.seq : null;
      if (env.pending === null || (seq !== null && seq >= env.pending)) {
        env.local = null;
        env.pending = null;
      }
      applyEnv();
      if (!stage) return;
      renderEnv();
      if (d.error) setMsg(d.error, true);
    },
    // Ảnh HDRI đã lưu trong model, từng đoạn: {id, data, done} | {id, error}.
    onEnvHdri: function (data) {
      const d = data || {};
      const id = String(d.id);
      if (!VGDRenderEnv.IMAGE_ID.test(id)) return;
      if (d.error) {
        hdri.failed[id] = true;
        delete hdri.parts[id];
        renderEnv();
        return;
      }
      if (typeof d.data !== 'string') return;
      hdri.parts[id] = (hdri.parts[id] || '') + d.data;
      if (!d.done) return;
      hdri.urls[id] = hdri.parts[id];
      hdri.sent[id] = true;
      delete hdri.parts[id];
      delete hdri.requested[id];
      applyEnv();
    },
    // Kết quả thêm / xóa đèn: {pid} (đèn vừa thêm: chọn khi tới cùng model) | {error}.
    // Mô hình thư viện từng đoạn: {id, data, done} (file .gltf tự chứa) hoặc {id, error}.
    onAsset: function (data) {
      const d = data || {};
      if (!stage || typeof d.id !== 'string' || !assets.waiting[d.id]) return;
      if (d.error) {
        assetFailed(d.id, String(d.error));
        return;
      }
      assets.parts[d.id] = (assets.parts[d.id] || '') + (typeof d.data === 'string' ? d.data : '');
      if (d.done) parseAsset(d.id);
    },
    // Thông tin đối tượng đang chọn: {pid, name, kind, definition, tag, material, size, copies[, selected]} | {pid, error}.
    onObject: function (data) {
      const d = data || {};
      if (d.pid !== picked.pid) return; // trả lời cho lần chọn cũ
      if (d.error) {
        picked.error = String(d.error);
      } else {
        picked.info = d;
        picked.error = null;
        picked.note = !d.selected ? '' : (d.count > 1 ? 'Đã chọn ' + d.count + ' đối tượng trong SketchUp.' : 'Đã chọn trong SketchUp.') +
          (d.missing ? ' ' + d.missing + ' đối tượng không còn trong model.' : '');
      }
      renderObject();
    },
    // Kết quả tạo / bỏ vùng rải: {pid} (vùng vừa tạo: chọn khi tới cùng model) | {} | {error}.
    onScatterResult: function (data) {
      const d = data || {};
      if (d.error) setMsg(String(d.error), true);
      else if (typeof d.pid === 'number') scatter.want = d.pid;
    },
    // Ruby đã ghi thiết lập vùng rải: {pid, seq, settings} | {pid, seq, error}. Lỗi thì bỏ lần sửa, về bản trong model.
    onScatterSaved: function (data) {
      const d = data || {};
      const entry = scatterEntry(d.pid);
      const latest = scatter.pending[d.pid] === undefined || (typeof d.seq === 'number' && d.seq >= scatter.pending[d.pid]);
      if (latest) {
        delete scatter.pending[d.pid];
        delete scatter.local[d.pid];
      }
      if (entry && d.settings && !d.error) entry.base = VGDRenderScatter.normalize(d.settings);
      if (d.error) setMsg(String(d.error), true);
      if (stage) {
        refreshScatter();
        renderAssets();
      }
    },
    onAssetResult: function (data) {
      const d = data || {};
      const added = assets.added;
      assets.added = null;
      if (d.error) setMsg(String(d.error), true);
      else if (added) setMsg('Đã thêm ' + added + ' (hộp thay thế trong SketchUp, Ctrl+Z được).');
    },
    onLightResult: function (data) {
      const d = data || {};
      if (d.error) setMsg(String(d.error), true);
      else if (typeof d.pid === 'number') lights.want = d.pid;
    },
    // Ruby đã ghi thiết lập đèn: {pid, seq, settings} | {pid, seq, error}. Lỗi thì bỏ lần sửa, về bản trong model.
    onOut: outReady,
    onOutAck: outAck,
    onQueuePick: queuePicked,
    onQueue: onQueue,
    onModelSwitch: onModelSwitch,
    onSelection: onSelection,
    onFavorites: onFavorites,
    // Video ghép bằng ffmpeg đi kèm: Ruby sẵn sàng, đã ghi một khung, đang ghép, xong, lỗi.
    onMp4Ready: outAck,
    onMp4Ack: outAck,
    onMp4Progress: function (data) {
      if (out.job && out.job.ffmpeg) setOutProgress('Đang ghép video MP4...', (data && data.fraction) || 0, 'mp4');
    },
    onMp4Done: outAck,
    onMp4Failed: function (data) {
      const job = out.job;
      if (!job || !job.fail) return;
      const fail = job.fail;
      job.ack = null;
      job.fail = null;
      fail(new Error((data && data.message) || 'ffmpeg không ghép được video'));
    },
    onOutDone: function (data) {
      if (!out.job) return;
      const files = (data && data.files) || [];
      endOut(files.length ? 'Đã lưu ' + files.join(', ') + ' vào ' + data.folder + '.' : '');
    },
    onOutFailed: function (data) {
      const job = out.job;
      if (!job) return;
      job.cancelled = true;
      if (job.fail) job.fail(new Error('failed'));
      endOut('Không ghi được file: ' + ((data && data.message) || ''), true);
    },
    // Hook kiểm thử: cạnh mảnh khi xuất (0 = mặc định).
    setOutTile: function (n) { out.tile = Math.max(0, Math.floor(n) || 0); if (stage) renderOut(); },
    // Path tracing (kiểm thử): { spp, long } đặt số mẫu / cạnh dài ảnh thu nhỏ cho lần xuất sau; adaptive ('off'...), thr (ngưỡng
    // dừng sớm), bounces (số lần dội), legacy (cách trước beta.48), stable (mẫu ngẫu nhiên cố định); null bỏ.
    setPathTest: function (cfg) { pathCtx.test = cfg || null; },
    // Vẽ thử path tracing w × h với spp mẫu (không lưu file): số mẫu, số màu, số mesh / đèn của cảnh phụ, thời gian.
    // denoise ('off' / 'low' / 'high', bỏ trống = theo ô Khử nhiễu): thêm rough (độ lởm chởm, chênh sáng trung bình giữa hai
    // điểm ảnh kề), mean (độ sáng trung bình 0-255), guide (tỉ lệ điểm ảnh có vật trong lượt dẫn hướng).
    // opts (kiểm thử): thêm vào pathCtx.test, ví dụ { thr } ngưỡng dừng sớm, { adaptive: 'off' }.
    pathTest: function (w, h, spp, denoise, opts) {
      const info = {};
      const settings = Object.assign(outSettings(), { spp: spp }, denoise ? { denoise: denoise } : {});
      const job = { kind: 'image', width: w, height: h, settings: settings, cancelled: false, measureGuide: true };
      const saved = pathCtx.test;
      pathCtx.test = Object.assign({ stable: true }, opts);
      return renderPathImage(job, info).then((canvas) => {
        pathCtx.test = saved;
        const d = canvas.getContext('2d').getImageData(0, 0, canvas.width, canvas.height).data;
        const set = new Set();
        for (let k = 0; k < d.length; k += 4 * 7) set.add((d[k] >> 3) << 10 | (d[k + 1] >> 3) << 5 | (d[k + 2] >> 3));
        const luma = (k) => 0.2126 * d[k] + 0.7152 * d[k + 1] + 0.0722 * d[k + 2];
        let sum = 0;
        let rough = 0;
        let pairs = 0;
        for (let y = 0; y < canvas.height; y++) {
          for (let x = 0; x < canvas.width; x++) {
            const k = (y * canvas.width + x) * 4;
            sum += luma(k);
            if (x > 0) { rough += Math.abs(luma(k) - luma(k - 4)); pairs++; }
          }
        }
        // Độ hạt trong lòng mặt phẳng: chỉ cặp điểm kề nhau mà cả hai và bốn điểm quanh mỗi điểm cùng một mặt (lượt dẫn
        // hướng: cùng hướng mặt, cùng độ sâu), để cạnh vật không tính là hạt.
        const g = pathCtx.lastGuide;
        let roughIn = 0;
        let pairsIn = 0;
        if (g && g.w === canvas.width && g.h === canvas.height) {
          const at = (x, y) => ((g.h - 1 - y) * g.w + x) * 4; // ảnh dẫn đọc từ dưới lên
          const same = (a, b) => g.px[a + 3] > 0 && g.px[b + 3] > 0 && Math.abs(g.px[a + 3] - g.px[b + 3]) < g.px[a + 3] * 0.01 &&
            g.px[a] * g.px[b] + g.px[a + 1] * g.px[b + 1] + g.px[a + 2] * g.px[b + 2] > 0.99;
          const inner = (x, y) => x > 0 && y > 0 && x < g.w - 1 && y < g.h - 1 &&
            [[1, 0], [-1, 0], [0, 1], [0, -1]].every((o) => same(at(x, y), at(x + o[0], y + o[1])));
          for (let y = 1; y < g.h - 1; y++) {
            for (let x = 2; x < g.w - 1; x++) {
              if (!inner(x, y) || !inner(x - 1, y)) continue;
              const k = (y * canvas.width + x) * 4;
              roughIn += Math.abs(luma(k) - luma(k - 4));
              pairsIn++;
            }
          }
        }
        return Object.assign(info, { ok: true, colors: set.size, mean: sum / (canvas.width * canvas.height), rough: pairs ? rough / pairs : 0,
          roughIn: pairsIn ? roughIn / pairsIn : 0, pairsIn: pairsIn });
      }, (error) => {
        pathCtx.test = saved;
        return { ok: false, error: String(error && error.message || error) };
      });
    },
    onLightSaved: function (data) {
      const d = data || {};
      const entry = lightEntry(d.pid);
      const latest = lights.pending[d.pid] === undefined || (typeof d.seq === 'number' && d.seq >= lights.pending[d.pid]);
      if (latest) {
        delete lights.pending[d.pid];
        delete lights.local[d.pid];
      }
      if (entry && d.settings && !d.error) entry.base = VGDRenderLights.normalize(d.settings, entry.type);
      if (d.error) setMsg(String(d.error), true);
      if (entry) applyLight(entry);
      renderLights();
    },
    // Vật liệu từ Ruby: {materials, settings, seq?, error?}. Gửi sau mỗi lần nạp model, lưu, hoàn tác trong SketchUp.
    onMaterials: function (data) {
      const d = data || {};
      const incomingMap = VGDRenderMaterials.normalizeMap(d.settings);
      const seq = typeof d.seq === 'number' ? d.seq : null;
      const keys = new Set(Object.keys(mats.settings).concat(Object.keys(incomingMap), Object.keys(mats.local)));
      const before = {};
      keys.forEach((key) => { before[key] = JSON.stringify(effective(key)); });
      mats.list = VGDRenderMaterials.materials(d.materials).sort((a, b) => a.name.localeCompare(b.name, 'vi'));
      mats.settings = incomingMap;
      imgs.stored = Array.isArray(d.images) ? d.images.filter((id) => VGDRenderMaterials.IMAGE_ID.test(String(id))) : [];
      mats.loaded = true;
      // Bản này đã gồm lần sửa cuối (seq đủ lớn), hoặc lần sửa đó lỗi: bỏ bản tạm. Còn lần sửa chưa tới: giữ bản tạm.
      Object.keys(mats.local).forEach((key) => {
        const pending = mats.edits[key];
        if (pending === undefined || (seq !== null && seq >= pending)) {
          delete mats.local[key];
          delete mats.edits[key];
        }
      });
      if (mats.selected && !materialInfo(mats.selected)) mats.selected = null;
      keys.forEach((key) => { if (before[key] !== JSON.stringify(effective(key))) updateMaterial(key); });
      pruneImages();
      const missing = VGDRenderMaterials.imageIds(Object.assign({}, mats.settings, mats.local))
        .filter((id) => !imgs.urls[id] && !imgs.requested[id] && imgs.stored.indexOf(id) >= 0);
      missing.forEach((id) => { imgs.requested[id] = true; });
      if (missing.length && hooks.requestImages) hooks.requestImages(missing);
      if (!stage) return;
      renderMaterials();
      if (d.error) setMsg(d.error, true);
      else if (d.notice) setMsg(String(d.notice), false);
    },
    // Ảnh vật liệu đã lưu trong model, từng đoạn: {id, data, done}.
    onImage: function (data) {
      const d = data || {};
      const id = String(d.id);
      if (!VGDRenderMaterials.IMAGE_ID.test(id) || typeof d.data !== 'string') return;
      imgs.parts[id] = (imgs.parts[id] || '') + d.data;
      if (!d.done) return;
      if (/^data:image\/(png|jpeg);base64,/.test(imgs.parts[id])) imgs.urls[id] = imgs.parts[id];
      delete imgs.parts[id];
      delete imgs.requested[id];
      loadImage(id);
    },
    // Kết quả tìm thư viện: {seq, source, items [{id, name, thumb, zip?}], more} hoặc {seq, error}.
    onLibrary: function (data) {
      const d = data || {};
      if (stage && d.seq === hdriLib.seq) return onHdriLibrary(d);
      if (stage && d.seq === assets.seq) return onAssetList(d);
      if (d.seq !== lib.seq || !stage) return;
      lib.busy = false;
      if (d.error) {
        lib.more = false;
        el['rd-lib-status'].textContent = String(d.error);
      } else {
        const items = (Array.isArray(d.items) ? d.items : []).filter((i) => i && typeof i.id === 'string')
          .map((i) => ({ id: i.id, name: String(i.name || i.id), thumb: String(i.thumb || ''), zip: i.zip || null, source: lib.source }));
        lib.items = lib.items.concat(items);
        lib.more = !!d.more;
        el['rd-lib-status'].textContent = lib.items.length ? lib.items.length + ' kết quả từ ' + LIB_NAMES[lib.source] + ' (CC0).' :
          'Không tìm thấy vật liệu nào.';
      }
      renderLibrary();
    },
    // Ảnh của vật liệu thư viện, từng đoạn: {seq, index, count, name, data, done} hoặc {seq, error}. Đủ ảnh thì gán cho
    // vật liệu đã chọn lúc bấm Gán (nhận ô theo tên file).
    onLibraryFile: function (data) {
      const d = data || {};
      if (stage && hdriLib.getting && d.seq === hdriLib.seq) return onHdriLibraryFile(d);
      if (d.seq !== lib.seq || !lib.getting || !stage) return;
      const getting = lib.getting;
      if (d.error) {
        lib.getting = null;
        el['rd-lib-status'].textContent = String(d.error);
        setMsg(String(d.error), true);
        renderLibrary();
        return;
      }
      lib.parts += typeof d.data === 'string' ? d.data : '';
      if (!d.done) return;
      const match = /^data:(image\/(?:png|jpeg));base64,/.exec(lib.parts);
      if (match) lib.files.push({ name: String(d.name), type: match[1], url: lib.parts });
      lib.parts = '';
      if (d.index < d.count - 1) return;
      lib.getting = null;
      el['rd-lib-status'].textContent = 'Đã tải ' + getting.name + '.';
      renderLibrary();
      if (mats.selected !== getting.key) {
        mats.selected = getting.key;
        renderMaterials();
      }
      if (lib.files.length) addMapFiles(lib.files, null, LIB_NAMES[getting.source || lib.source] + ', CC0');
      else setMsg('Không đọc được ảnh của ' + getting.name + '.', true);
    },
    onError: function (message) {
      incoming = null;
      setLoading('');
      el['render-sync'].hidden = true;
      setMsg(message, true);
    },
    // Hook kiểm thử: tia dò từ điểm màn hình (như bấm chọn vật liệu) trúng gì.
    pickInfo: function (clientX, clientY) {
      if (!modelRoot) return null;
      const rect = el['render-canvas'].getBoundingClientRect();
      raycaster.setFromCamera(new THREE.Vector2((clientX - rect.left) / rect.width * 2 - 1, -(clientY - rect.top) / rect.height * 2 + 1), camera);
      raycaster.near = 0;
      raycaster.far = Infinity;
      const hits = raycaster.intersectObject(modelRoot, true);
      const top = document.elementFromPoint(clientX, clientY);
      return { hits: hits.length, top: top ? top.id || top.tagName : null, rect: [rect.left, rect.top, rect.width, rect.height],
        first: hits.slice(0, 3).map((h) => ({ type: h.object.type, array: Array.isArray(h.object.material), instanced: !!h.object.isInstancedMesh,
          pid: objectPid(h.object, h.instanceId),
          key: Array.isArray(h.object.material) ? null : baseOf(h.object.material).userData.vgd || null })) };
    },
    // Hook kiểm thử: quên hình đã nhận (giả lập trang nạp lại trong khi Ruby tưởng giao diện còn giữ hình).
    forgetMeshes: function () { meshCache = new Map(); },
    // Hook kiểm thử: dời vật đầu tiên của model dx (như sửa model trong SketchUp) để thử cảnh path tracing dựng lại.
    nudgeModel: function (dx) {
      const hasMesh = (c) => { let found = false; c.traverseVisible((x) => { found = found || !!x.isMesh; }); return found; };
      const o = modelRoot && modelRoot.children.find(hasMesh);
      if (!o) return;
      o.position.x += dx;
      o.updateMatrix();
      modelRoot.updateMatrixWorld(true);
      dirty = true;
    },
    // Hook kiểm thử: bật / tắt vẽ nhẹ khi đồng bộ góc nhìn (tắt = vẽ đủ mỗi khung như bản trước, để đo so sánh).
    syncLight: function (on) { syncMove.off = !on; },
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
        loads: loads,
        missing: missingMeshes,
        sync: { live: sync.live, view: sync.view },
        view: { light: syncMove.light, draws: Object.assign({}, syncMove.draws) },
        focus: lastFocus,
        camera: { position: camera.position.toArray(), target: nav.target().toArray(), fov: camera.fov, near: camera.near, aspect: camera.aspect,
          lookY: camera.getWorldDirection(new THREE.Vector3()).y, offset: !!(camera.view && camera.view.enabled) },
        nav: Object.assign({ twoPoint: nav.state.twoPoint, yaw: nav.state.yaw, pitch: nav.state.pitch, factor: nav.factor(), locked: nav.locked() }, nav.settings()),
        eyeLevel: eyeLevel(),
        exposure: renderer.toneMappingExposure,
        autoexp: { on: envSettings().autoexp.on, ev: autoExp.ev, measured: autoExp.measured, target: AUTO_TARGET, range: AUTO_RANGE },
        panels: { stats: !el['render-stats'].classList.contains('off'), side: !el['rd-side'].hidden, left: !el['rd-left'].hidden,
          ov: !el['rd-ov-left'].hidden, tab: currentTab(), props: propsKind, pop: openPop, lib: libOpen() ? libCat : null, out: outMode, pick: pickMode,
          ltab: leftTab, hint: el['rd-keyhint'].hidden ? null : el['rd-keyhint'].textContent, propsTab: !el['rd-tab-props'].hidden,
          folds: Object.fromEntries(FOLDS.map((g) => [g, !el['rd-fold-body-' + g].hidden])),
          sizes: Object.assign({}, sizes) },
        quality: { level: quality.level, pixelRatio: renderer.getPixelRatio(), shadows: renderer.shadowMap.enabled,
          shadowMapSize: sun.shadow.mapSize.x, anisotropy: quality.anisotropy },
        views: { pages: views.pages.length, saved: views.saved.map((v) => ({ id: v.id, name: v.name, two_point: v.two_point, aspect: v.aspect, look: v.look })),
          active: views.active, pending: views.pending, editing: views.editing, mode: views.mode, fly: !!views.fly, flyOn: views.flyOn,
          copied: !!views.copied, scene: !!env.scene, frame: !!env.frame,
          thumbs: Object.fromEntries(Array.from(thumbs, (e) => [e[0], e[1].src])) },
        materials: materialsDebug(),
        picked: { pid: picked.pid, list: picked.list.slice(), name: picked.info ? picked.info.name : null, error: picked.error, note: picked.note,
          box: primaryBox() },
        env: { loaded: env.loaded, settings: envSettings(), sun: env.sun, dir: sunDir.toArray(), sunIntensity: sun.intensity,
          sunVisible: sun.visible, ambient: hemi.intensity, envIntensity: envBase.strength, pending: env.pending,
          sky: { key: sky.key, wanted: sky.wanted, envIsSky: !!(sky.rt && envBase.map === sky.rt.texture), envIsStudio: envBase.map === studioMap,
            background: scene.background && scene.background.isColor ? 'color' : scene.background ? 'texture' : null,
            rotation: envBase.rot, shadowRadius: shadowFit.soft },
          hdri: { textures: Object.keys(hdri.textures), urls: Object.keys(hdri.urls), sent: Object.keys(hdri.sent), failed: Object.keys(hdri.failed) },
          fog: scene.fog ? { density: scene.fog.density } : null,
          instancedShadow: meshes.filter((m) => m.isInstancedMesh).every((m) => m.castShadow && m.receiveShadow) },
        post: postDebug(),
        shadow: shadowDebug(),
        probe: { on: probeOn(), updates: probe.updates, mats: probe.saved.size, at: probe.at.toArray(), ms: probe.ms, size: PROBE_SIZE,
          helpers: probe.helpers },
        bounce: bounceDebug(),
        helpers: { markers: lights.list.filter((e) => e.marker.visible).length, box: shownHelpers().length > 0, boxes: shownHelpers().length,
          ranges: rangesShown() },
        out: { busy: !!out.job, rendering: out.rendering, helpers: out.helpers, settings: outSettings(), size: outSize(), last: out.last,
          progress: el['rd-out-progress'].textContent, flat: flatCount(),
          path: { ready: !!(pathCtx.cache && modelRoot && pathCtx.cache.key === pathKey()), warm: pathCtx.warm,
            compiling: !!(pathCtx.tracer && pathCtx.tracer.isCompiling) } },
        queue: { running: queue.running, seq: queue.seq, loaded: queue.loaded, picking: queue.picking ? queue.picking.id : null, open: !el['rd-queue'].hidden,
          items: queue.items.map((it) => ({ id: it.id, kind: it.kind, status: it.status, label: it.label, note: it.note, file: it.file,
            width: it.width, height: it.height, look: it.look || null })) },
        scatter: { selected: scatter.selected, pending: Object.keys(scatter.pending).length, adding: scatter.adding ? scatter.adding.id : null,
          meshes: scatter.group ? scatter.group.children.length : 0,
          list: scatter.list.map((e) => ({ pid: e.pid, settings: scatterSettings(e), tris: e.tris.length / 9, area: e.area, wanted: e.wanted,
            count: e.count, drawn: e.drawn })),
          points: scatter.group ? scatter.group.children.map((inst) => { const mm = new THREE.Matrix4(); const p = new THREE.Vector3(); inst.getMatrixAt(0, mm);
            p.setFromMatrixPosition(mm).applyMatrix4(inst.matrixWorld); return { id: inst.userData.vgdAsset, count: inst.count, first: p.toArray() }; }) : [] },
        assets: { placing: assets.placing, waiting: Object.keys(assets.waiting), items: assets.items.length,
          loaded: Object.keys(assets.loaded).filter((id) => assets.loaded[id].template).map((id) => ({ id: id, size: assets.loaded[id].size })),
          failed: Object.keys(assets.loaded).filter((id) => assets.loaded[id].error),
          placed: assets.wrappers.map((g) => { const p = new THREE.Vector3(); g.getWorldPosition(p);
            const b = new THREE.Box3().setFromObject(g);
            return { pid: g.userData.assetPid, id: g.userData.assetId, real: g.userData.real, position: p.toArray(), meshes: countMeshes(g),
              size: b.getSize(new THREE.Vector3()).toArray(), bottom: b.min.y }; }) },
        lights: { selected: lights.selected, placing: lights.placing, pending: Object.keys(lights.pending).length, skipped: lights.skipped,
          list: lights.list.map((e) => ({ pid: e.pid, type: e.type, settings: lightSettings(e), intensity: e.obj.intensity, visible: e.obj.visible,
            color: e.obj.color.toArray(), position: e.obj.position.toArray(), angle: e.obj.angle, width: e.obj.width, height: e.obj.height,
            castShadow: e.obj.castShadow, direction: e.type === 'point' ? null : new THREE.Vector3(0, 0, -1).applyQuaternion(e.obj.quaternion).toArray(),
            marker: e.marker.visible })) }
      };
    },
    // Đặt máy ảnh nhìn từ eye tới target (test lóa ống kính).
    aimTest: function (eye, target) {
      applyCamera(eye, target, camera.fov, null);
    },
    // Vẽ rồi đọc ngay một lưới điểm ảnh (cùng lượt chạy, không cần preserveDrawingBuffer): số màu khác nhau.
    colors: function () {
      const set = new Set();
      eachGridPixel((px, i) => set.add((px[i] >> 3) << 10 | (px[i + 1] >> 3) << 5 | (px[i + 2] >> 3)));
      return set.size;
    },
    // Độ sáng trung bình (0..255) của lưới điểm ảnh vừa vẽ.
    luma: function () {
      let sum = 0;
      let n = 0;
      eachGridPixel((px, i) => {
        sum += 0.2126 * px[i] + 0.7152 * px[i + 1] + 0.0722 * px[i + 2];
        n++;
      });
      return n ? sum / n : 0;
    }
  };

  function eachGridPixel(fn) {
    draw();
    const gl = renderer.getContext();
    const w = gl.drawingBufferWidth;
    const h = gl.drawingBufferHeight;
    const px = new Uint8Array(w * h * 4);
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, px);
    for (let y = 0; y < h; y += 8) {
      for (let x = 0; x < w; x += 8) fn(px, (y * w + x) * 4);
    }
  }
})();
