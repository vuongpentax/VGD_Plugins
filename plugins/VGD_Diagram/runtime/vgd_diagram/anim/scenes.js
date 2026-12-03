// Danh sách Scene của Diagram (thuần: không DOM, không SketchUp). Scene = góc nhìn 3D + các nhóm đang ẩn + ảnh thu nhỏ.
// Mỗi thao tác trả về danh sách MỚI (không sửa mảng cũ) hoặc {ok: false, reason}. Kiểm thử: node dev/test_scenes.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDScenes = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var NAME_LIMIT = 60;
  var THUMB_LIMIT = 60000;      // ký tự: ảnh thu nhỏ lớn hơn thì bỏ (dữ liệu trong model phải gọn)
  var ANGLE_EPS = 1e-6;         // radian
  var TWO_PI = Math.PI * 2;

  function isNumber(value) {
    return typeof value === 'number' && isFinite(value);
  }

  function find(scenes, id) {
    for (var i = 0; i < scenes.length; i += 1) if (scenes[i].id === id) return scenes[i];
    return null;
  }

  function cleanHidden(list) {
    var seen = {};
    return (Array.isArray(list) ? list : []).filter(function (key) {
      if (!isNumber(key) && typeof key !== 'string') return false;
      if (seen[String(key)]) return false;
      seen[String(key)] = true;
      return true;
    });
  }

  // Tên tag đang ẩn trong Diagram (theo tên; tag không còn trong model thì không có tác dụng).
  function cleanTags(list) {
    var seen = {};
    return (Array.isArray(list) ? list : []).filter(function (name) {
      if (typeof name !== 'string' || name === '' || seen[name]) return false;
      seen[name] = true;
      return true;
    }).slice(0, 500).map(function (name) { return name.slice(0, NAME_LIMIT); });
  }

  function cleanThumb(thumb) {
    return typeof thumb === 'string' && /^data:image\//.test(thumb) && thumb.length <= THUMB_LIMIT ? thumb : '';
  }

  // Chuẩn hóa một scene (dữ liệu trong model có thể cũ hoặc bị sửa tay): giá trị lạ thì về mặc định, không ném lỗi.
  function normalize(raw) {
    var src = raw || {};
    var target = Array.isArray(src.target) && src.target.length === 3 && src.target.every(isNumber) ? src.target.slice() : [0, 0, 0];
    return {
      id: src.id === undefined || src.id === null ? '' : String(src.id),
      name: (src.name === undefined || src.name === null ? '' : String(src.name)).trim().slice(0, NAME_LIMIT) || 'Scene',
      theta: isNumber(src.theta) ? src.theta : 0.8,
      phi: isNumber(src.phi) ? src.phi : 1.1,
      dist: isNumber(src.dist) && src.dist > 0 ? src.dist : 5000,
      target: target,
      hidden: cleanHidden(src.hidden),
      hiddenTags: cleanTags(src.hiddenTags),
      thumb: cleanThumb(src.thumb)
    };
  }

  function refused(message) {
    return { ok: false, reason: message, scenes: null };
  }

  function validCamera(camera) {
    return !!camera && isNumber(camera.theta) && isNumber(camera.phi) && isNumber(camera.dist) && camera.dist > 0 &&
      Array.isArray(camera.target) && camera.target.length === 3 && camera.target.every(isNumber);
  }

  function nextId(scenes) {
    var max = 0;
    scenes.forEach(function (scene) {
      var match = /^sc(\d+)$/.exec(scene.id);
      if (match) max = Math.max(max, Number(match[1]));
    });
    return 'sc' + (max + 1);
  }

  function taken(scenes, name, exceptId) {
    var lower = name.toLowerCase();
    return scenes.some(function (scene) { return scene.id !== exceptId && scene.name.toLowerCase() === lower; });
  }

  // Tên "Scene N" nhỏ nhất chưa dùng.
  function freeName(scenes) {
    var n = scenes.length + 1;
    while (taken(scenes, 'Scene ' + n, '')) n += 1;
    return 'Scene ' + n;
  }

  // Bản sao: "tên (2)", "tên (3)"... chưa dùng.
  function copyName(scenes, name) {
    var base = name.replace(/ \(\d+\)$/, '');
    var n = 2;
    while (taken(scenes, (base + ' (' + n + ')').slice(0, NAME_LIMIT), '')) n += 1;
    return (base + ' (' + n + ')').slice(0, NAME_LIMIT);
  }

  function add(scenes, camera, hidden, thumb, tags) {
    if (!validCamera(camera)) return refused('Góc nhìn không hợp lệ.');
    var scene = normalize({
      id: nextId(scenes), name: freeName(scenes), theta: camera.theta, phi: camera.phi, dist: camera.dist,
      target: camera.target, hidden: hidden, hiddenTags: tags, thumb: thumb
    });
    return { ok: true, reason: '', scenes: scenes.concat([scene]), id: scene.id };
  }

  function update(scenes, id, camera, hidden, thumb, tags) {
    var scene = find(scenes, id);
    if (!scene) return refused('Không tìm thấy scene.');
    if (!validCamera(camera)) return refused('Góc nhìn không hợp lệ.');
    var next = normalize({
      id: id, name: scene.name, theta: camera.theta, phi: camera.phi, dist: camera.dist,
      target: camera.target, hidden: hidden, hiddenTags: tags, thumb: thumb
    });
    return { ok: true, reason: '', scenes: scenes.map(function (s) { return s.id === id ? next : s; }) };
  }

  function rename(scenes, id, name) {
    var scene = find(scenes, id);
    if (!scene) return refused('Không tìm thấy scene.');
    var text = String(name === undefined || name === null ? '' : name).trim().slice(0, NAME_LIMIT);
    if (!text) return refused('Tên không được để trống.');
    if (taken(scenes, text, id)) return refused('Đã có scene tên "' + text + '".');
    return { ok: true, reason: '', scenes: scenes.map(function (s) { return s.id === id ? normalize(Object.assign({}, s, { name: text })) : s; }) };
  }

  function remove(scenes, id) {
    if (!find(scenes, id)) return refused('Không tìm thấy scene.');
    return { ok: true, reason: '', scenes: scenes.filter(function (s) { return s.id !== id; }) };
  }

  // Nhân bản: bản sao nằm ngay sau bản gốc.
  function duplicate(scenes, id) {
    var scene = find(scenes, id);
    if (!scene) return refused('Không tìm thấy scene.');
    var copy = normalize(Object.assign({}, scene, { id: nextId(scenes), name: copyName(scenes, scene.name) }));
    var out = [];
    scenes.forEach(function (s) {
      out.push(s);
      if (s.id === id) out.push(copy);
    });
    return { ok: true, reason: '', scenes: out, id: copy.id };
  }

  function moveTo(scenes, id, index) {
    var scene = find(scenes, id);
    if (!scene) return refused('Không tìm thấy scene.');
    var rest = scenes.filter(function (s) { return s.id !== id; });
    var at = Math.max(0, Math.min(rest.length, Math.round(index)));
    return { ok: true, reason: '', scenes: rest.slice(0, at).concat([scene], rest.slice(at)) };
  }

  // Dời lên (-1) hoặc xuống (+1) một bậc.
  function move(scenes, id, delta) {
    var index = -1;
    scenes.forEach(function (s, i) { if (s.id === id) index = i; });
    if (index === -1) return refused('Không tìm thấy scene.');
    return moveTo(scenes, id, index + delta);
  }

  // Các khóa nhóm (số) đang ẩn; chuỗi "g..." là nhóm ngoài phạm vi, chỉ giữ để ghi lại.
  function hiddenKeys(scene) {
    return scene.hidden.filter(isNumber);
  }

  function angleSame(a, b) {
    var d = Math.abs(a - b) % TWO_PI;
    return Math.min(d, TWO_PI - d) < ANGLE_EPS;
  }

  // Góc nhìn và nhóm ẩn hiện tại có đúng là của scene này không (để tô sáng scene đang áp dụng).
  function matches(scene, camera, hidden, tags) {
    if (!validCamera(camera)) return false;
    if (!angleSame(scene.theta, camera.theta) || !angleSame(scene.phi, camera.phi)) return false;
    if (Math.abs(scene.dist - camera.dist) > scene.dist * 1e-6) return false;
    for (var i = 0; i < 3; i += 1) if (Math.abs(scene.target[i] - camera.target[i]) > 1e-3) return false;
    var mine = hiddenKeys(scene).slice().sort();
    var now = (hidden || []).slice().sort();
    if (mine.length !== now.length || !mine.every(function (key, k) { return key === now[k]; })) return false;
    var myTags = scene.hiddenTags.slice().sort();
    var nowTags = (tags || []).slice().sort();
    return myTags.length === nowTags.length && myTags.every(function (name, k) { return name === nowTags[k]; });
  }

  return {
    normalize: normalize, find: find, add: add, update: update, rename: rename, remove: remove,
    duplicate: duplicate, move: move, moveTo: moveTo, hiddenKeys: hiddenKeys, matches: matches
  };
});
