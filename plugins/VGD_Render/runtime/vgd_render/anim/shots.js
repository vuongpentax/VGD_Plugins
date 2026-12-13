// Làn Shot của Diagram (thuần: không DOM, không SketchUp). Shot = một scene đặt lên timeline: camera bay mượt từ shot trước sang
// shot này trong `move` giây rồi đứng yên tới hết shot; trước shot đầu và sau shot cuối giữ góc của shot đầu / cuối.
// Mỗi thao tác trả về danh sách MỚI hoặc {ok: false, reason}. Kiểm thử: node dev/test_shots.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDShots = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var EPS = 1e-9;
  var DEFAULT_DURATION = 4;
  var DEFAULT_MOVE = 2;
  var MIN_DURATION = 0.5;
  var TWO_PI = Math.PI * 2;
  var EASES = ['ease_in_out', 'linear', 'ease_in', 'ease_out']; // đường cong camera bay vào shot (tên giống easing của segment)
  var DEFAULT_EASE = 'ease_in_out';
  // Camera chuyển động theo mẫu (Camera Movement của D5): sau khi camera tới scene của shot, nó chạy tiếp một đoạn tới hết shot.
  // Lượng cố định, tương đối với góc của scene: quay quanh 40 độ, tiến / lùi 30 % khoảng cách, nâng / hạ 15 độ.
  var MOTIONS = ['none', 'orbit_left', 'orbit_right', 'push_in', 'pull_out', 'rise', 'lower'];
  var ORBIT_ANGLE = 40 * Math.PI / 180;
  var PUSH_RATIO = 0.3;
  var RISE_ANGLE = 15 * Math.PI / 180;

  function finiteOr(value, fallback) {
    if (value === null || value === undefined || value === '') return fallback;
    var number = Number(value);
    return isFinite(number) ? number : fallback;
  }

  function round(value) {
    return Math.round(value * 100) / 100;
  }

  function normalize(raw) {
    var src = raw || {};
    var duration = Math.max(MIN_DURATION, finiteOr(src.duration, DEFAULT_DURATION));
    return {
      id: src.id === undefined || src.id === null ? '' : String(src.id),
      scene: src.scene === undefined || src.scene === null ? '' : String(src.scene),
      start: Math.max(0, finiteOr(src.start, 0)),
      duration: duration,
      move: Math.min(duration, Math.max(0, finiteOr(src.move, DEFAULT_MOVE))),
      ease: EASES.indexOf(src.ease) !== -1 ? src.ease : DEFAULT_EASE,
      motion: MOTIONS.indexOf(src.motion) !== -1 ? src.motion : 'none',
      clip: typeof src.clip === 'string' && src.clip ? src.clip : 'c1' // clip chứa shot
    };
  }

  function find(shots, id) {
    for (var i = 0; i < shots.length; i += 1) if (shots[i].id === id) return shots[i];
    return null;
  }

  function refused(message) {
    return { ok: false, reason: message, shots: null };
  }

  function nextId(shots) {
    var max = 0;
    shots.forEach(function (shot) {
      var match = /^sh(\d+)$/.exec(shot.id);
      if (match) max = Math.max(max, Number(match[1]));
    });
    return 'sh' + (max + 1);
  }

  function end(shots) {
    return shots.reduce(function (last, shot) { return Math.max(last, shot.start + shot.duration); }, 0);
  }

  function fits(shots, id, start, duration) {
    return shots.every(function (shot) {
      return shot.id === id || shot.start + shot.duration <= start + EPS || shot.start >= start + duration - EPS;
    });
  }

  function replace(shots, id, patch) {
    return shots.map(function (shot) { return shot.id === id ? normalize(Object.assign({}, shot, patch)) : shot; });
  }

  // Chỗ trống đủ `length` giây gần nhất từ `from` trở về sau (bỏ qua khoảng trống nhỏ hơn).
  function freeSlot(shots, from, length) {
    var start = from;
    var moved = true;
    while (moved) {
      moved = false;
      for (var i = 0; i < shots.length; i += 1) {
        var shot = shots[i];
        if (shot.start < start + length - EPS && shot.start + shot.duration > start + EPS) {
          start = shot.start + shot.duration;
          moved = true;
        }
      }
    }
    return start;
  }

  // Thêm shot của scene `sceneId`: ngay sau shot cuối, hoặc (khi có `at`, ví dụ vạch chạy) tại `at`; trùng shot khác thì đẩy tới chỗ trống gần nhất phía sau.
  function add(shots, sceneId, at) {
    if (typeof sceneId !== 'string' || sceneId === '') return refused('Chọn scene cho shot.');
    var wanted = at === undefined || at === null || at === '' || !isFinite(Number(at)) ? end(shots) : Math.max(0, Number(at));
    var shot = normalize({ id: nextId(shots), scene: sceneId, start: 0 });
    shot.start = round(freeSlot(shots, round(wanted), shot.duration));
    return { ok: true, reason: '', shots: shots.concat([shot]), id: shot.id };
  }

  function move(shots, id, start) {
    var shot = find(shots, id);
    if (!shot) return refused('Không tìm thấy shot.');
    var at = Math.max(0, round(finiteOr(start, 0)));
    if (!fits(shots, id, at, shot.duration)) return refused('Chỗ này trùng với shot khác.');
    return { ok: true, reason: '', shots: replace(shots, id, { start: at }) };
  }

  function resize(shots, id, duration) {
    var shot = find(shots, id);
    if (!shot) return refused('Không tìm thấy shot.');
    var length = Math.max(MIN_DURATION, round(finiteOr(duration, shot.duration)));
    if (!fits(shots, id, shot.start, length)) return refused('Kéo dài sẽ trùng với shot khác.');
    return { ok: true, reason: '', shots: replace(shots, id, { duration: length, move: Math.min(shot.move, length) }) };
  }

  // Thời gian camera bay từ shot trước sang shot này (giây, 0 đến thời lượng; 0 = nhảy thẳng).
  function setMove(shots, id, seconds) {
    var shot = find(shots, id);
    if (!shot) return refused('Không tìm thấy shot.');
    var value = Number(seconds);
    if (seconds === '' || seconds === null || !isFinite(value) || value < 0 || value > shot.duration + EPS) return refused('Thời gian chuyển phải từ 0 đến ' + shot.duration + ' giây.');
    return { ok: true, reason: '', shots: replace(shots, id, { move: round(value) }) };
  }

  // Kiểu easing camera khi bay vào shot này.
  function setEase(shots, id, name) {
    if (!find(shots, id)) return refused('Không tìm thấy shot.');
    if (EASES.indexOf(name) === -1) return refused('Kiểu easing không có trong danh sách.');
    return { ok: true, reason: '', shots: replace(shots, id, { ease: name }) };
  }

  // Kiểu chuyển động camera trong shot ('none' = đứng yên như cũ).
  function setMotion(shots, id, name) {
    if (!find(shots, id)) return refused('Không tìm thấy shot.');
    if (MOTIONS.indexOf(name) === -1) return refused('Kiểu chuyển động camera không có trong danh sách.');
    return { ok: true, reason: '', shots: replace(shots, id, { motion: name }) };
  }

  function setScene(shots, id, sceneId) {
    if (!find(shots, id)) return refused('Không tìm thấy shot.');
    if (typeof sceneId !== 'string' || sceneId === '') return refused('Chọn scene cho shot.');
    return { ok: true, reason: '', shots: replace(shots, id, { scene: sceneId }) };
  }

  function remove(shots, id) {
    if (!find(shots, id)) return refused('Không tìm thấy shot.');
    return { ok: true, reason: '', shots: shots.filter(function (s) { return s.id !== id; }) };
  }

  // Bỏ mọi shot của một scene (khi xóa scene).
  function removeScene(shots, sceneId) {
    return shots.filter(function (s) { return s.scene !== sceneId; });
  }

  // Giữ các shot mà scene của nó còn trong danh sách.
  function reconcile(shots, scenes) {
    var ids = {};
    scenes.forEach(function (s) { ids[s.id] = true; });
    return shots.filter(function (s) { return ids[s.scene]; });
  }

  function ease(name, p) {
    if (name === 'linear') return p;
    if (name === 'ease_in') return p * p;                    // chậm đầu
    if (name === 'ease_out') return 1 - (1 - p) * (1 - p);   // chậm cuối
    return p * p * (3 - 2 * p);                              // ease_in_out: chậm đầu, chậm cuối
  }

  // Đi theo đường góc ngắn nhất (không quay gần một vòng khi hai góc cách nhau qua ±π).
  function lerpAngle(a, b, p) {
    var d = (b - a) % TWO_PI;
    if (d > Math.PI) d -= TWO_PI;
    else if (d < -Math.PI) d += TWO_PI;
    return a + d * p;
  }

  function mix(a, b, p) {
    return a + (b - a) * p;
  }

  function cameraOf(scene) {
    return { theta: scene.theta, phi: scene.phi, dist: scene.dist, target: scene.target.slice() };
  }

  // Camera của scene sau khi chạy kiểu chuyển động `motion` được k (0 = đúng góc scene, 1 = hết đoạn chạy).
  // Nâng / hạ đổi góc dọc phi (phi nhỏ = nhìn từ trên cao hơn), giữ trong (0,05; π − 0,05) để không lật camera.
  function applyMotion(camera, motion, k) {
    var out = { theta: camera.theta, phi: camera.phi, dist: camera.dist, target: camera.target.slice() };
    if (motion === 'orbit_left') out.theta = camera.theta - ORBIT_ANGLE * k;
    else if (motion === 'orbit_right') out.theta = camera.theta + ORBIT_ANGLE * k;
    else if (motion === 'push_in') out.dist = camera.dist * (1 - PUSH_RATIO * k);
    else if (motion === 'pull_out') out.dist = camera.dist * (1 + PUSH_RATIO * k);
    else if (motion === 'rise') out.phi = Math.max(0.05, camera.phi - RISE_ANGLE * k);
    else if (motion === 'lower') out.phi = Math.min(Math.PI - 0.05, camera.phi + RISE_ANGLE * k);
    return out;
  }

  // Tiến độ chuyển động camera trong shot tại t: chạy từ lúc camera tới nơi (start + move, shot đầu thì từ start) tới hết shot, êm hai đầu.
  function motionProgress(shot, t, first) {
    var from = shot.start + (first ? 0 : shot.move);
    var span = shot.start + shot.duration - from;
    if (span <= EPS) return t >= from ? 1 : 0;
    return ease('ease_in_out', Math.min(1, Math.max(0, (t - from) / span)));
  }

  // Camera và scene đang áp dụng ở thời điểm t: {camera, sceneId, shotId} hoặc null khi chưa có shot nào dùng được.
  // Shot hiện tại = shot bắt đầu muộn nhất mà start <= t (khoảng trống giữ shot trước; trước shot đầu thì shot đầu).
  function evaluate(shots, scenes, t) {
    var byId = {};
    scenes.forEach(function (s) { byId[s.id] = s; });
    var list = shots.filter(function (s) { return byId[s.scene]; }).sort(function (a, b) { return a.start - b.start; });
    if (list.length === 0) return null;
    var index = 0;
    list.forEach(function (shot, i) { if (shot.start <= t + EPS) index = i; });
    var cur = list[index];
    var scene = byId[cur.scene];
    var camera = applyMotion(cameraOf(scene), cur.motion, motionProgress(cur, t, index === 0));
    if (index > 0 && cur.move > EPS) {
      var p = Math.min(1, Math.max(0, (t - cur.start) / cur.move));
      if (p < 1) {
        var from = applyMotion(cameraOf(byId[list[index - 1].scene]), list[index - 1].motion, 1); // bay từ chỗ shot trước dừng lại (sau chuyển động của nó)
        var k = ease(cur.ease, p);
        camera = {
          theta: lerpAngle(from.theta, scene.theta, k),
          phi: lerpAngle(from.phi, scene.phi, k),
          dist: mix(from.dist, scene.dist, k),
          target: [mix(from.target[0], scene.target[0], k), mix(from.target[1], scene.target[1], k), mix(from.target[2], scene.target[2], k)]
        };
      }
    }
    return { camera: camera, sceneId: scene.id, shotId: cur.id };
  }

  return {
    EASES: EASES, MOTIONS: MOTIONS, normalize: normalize, find: find, setEase: setEase, setMotion: setMotion, applyMotion: applyMotion, add: add, move: move, resize: resize, setMove: setMove, setScene: setScene,
    remove: remove, removeScene: removeScene, reconcile: reconcile, end: end, evaluate: evaluate
  };
});
