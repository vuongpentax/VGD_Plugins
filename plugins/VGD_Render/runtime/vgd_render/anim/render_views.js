// Góc nhìn đã lưu của chế độ Render (thuần: không DOM, không SketchUp, không three.js). Góc nhìn = mắt + điểm nhìn
// (tọa độ khung render, mét, Y lên) + góc mở + có dựng thẳng hai điểm tụ không. Ruby (core/render_views.rb) làm sạch
// lại lần nữa khi ghi vào model; ở đây giữ cùng giới hạn để giao diện không gửi thứ Ruby sẽ bỏ.
// Mỗi thao tác trả về danh sách MỚI (không sửa mảng cũ) hoặc {ok: false, reason}. Kiểm thử: node dev/test_render_views.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderViews = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var NAME_LIMIT = 60;
  var MAX_VIEWS = 200;
  var ID_PATTERN = /^[A-Za-z0-9_-]{1,40}$/;
  var FOV_MIN = 1;
  var FOV_MAX = 179;
  var EPS = 1e-6;
  // Tỉ lệ khung hình riêng của từng góc nhìn (từ 0.20.0-beta.45, như D5), cùng mã với VGDRenderOutput.ASPECTS. Không có
  // thì góc nhìn dùng tỉ lệ chung của bảng Ảnh.
  var ASPECTS = ['frame', '16:9', '3:2', '4:3', '1:1', '9:16'];

  // Giữ thêm thiết lập theo Scene (look, từ 0.20.0-beta.51: môi trường, hậu kỳ, phơi sáng, mặt cắt gần; render_look.js
  // làm sạch phần trong, ở đây chỉ xét đúng dạng). Không có thì góc nhìn dùng thiết lập đang dùng như trước.
  function withAspect(view, aspect, look) {
    var out = { id: view.id, name: view.name, eye: view.eye, target: view.target, fov: view.fov, two_point: view.two_point };
    if (ASPECTS.indexOf(aspect) >= 0) out.aspect = aspect;
    var l = look === undefined ? view.look : look;
    if (isLook(l)) out.look = l;
    return out;
  }

  function isLook(look) {
    return !!(look && typeof look === 'object' && look.env && typeof look.env === 'object');
  }

  function isNumber(value) {
    return typeof value === 'number' && isFinite(value);
  }

  function point(value) {
    if (!Array.isArray(value) || value.length !== 3 || !value.every(isNumber)) return null;
    return value.map(function (v) { return Math.round(v * 1e5) / 1e5; });
  }

  function cleanName(name) {
    return String(name == null ? '' : name).trim().slice(0, NAME_LIMIT);
  }

  // Phần camera của một góc nhìn, hoặc null nếu sai (thiếu điểm, góc mở ngoài khoảng, mắt trùng điểm nhìn).
  function camera(input) {
    if (!input || typeof input !== 'object') return null;
    var eye = point(input.eye);
    var target = point(input.target);
    if (!eye || !target || !isNumber(input.fov) || input.fov < FOV_MIN || input.fov > FOV_MAX) return null;
    var same = eye.every(function (v, i) { return Math.abs(v - target[i]) < EPS; });
    if (same) return null;
    return { eye: eye, target: target, fov: Math.round(input.fov * 1000) / 1000, two_point: input.two_point === true };
  }

  function normalizeOne(item) {
    if (!item || typeof item !== 'object') return null;
    var id = String(item.id == null ? '' : item.id);
    var name = cleanName(item.name);
    var cam = camera(item);
    if (!ID_PATTERN.test(id) || !name || !cam) return null;
    return withAspect({ id: id, name: name, eye: cam.eye, target: cam.target, fov: cam.fov, two_point: cam.two_point }, item.aspect, item.look);
  }

  // Danh sách hợp lệ từ dữ liệu bất kỳ: bỏ mục sai, id trùng giữ cái đầu, tối đa 200.
  function normalize(list) {
    if (!Array.isArray(list)) return [];
    var seen = {};
    var out = [];
    for (var i = 0; i < list.length && out.length < MAX_VIEWS; i++) {
      var view = normalizeOne(list[i]);
      if (!view || seen[view.id]) continue;
      seen[view.id] = true;
      out.push(view);
    }
    return out;
  }

  function find(list, id) {
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i];
    return null;
  }

  function nextNumber(list, pattern) {
    var max = 0;
    list.forEach(function (view) {
      var m = pattern.exec(view.id);
      if (m) max = Math.max(max, parseInt(m[1], 10));
    });
    return max + 1;
  }

  // Tên tự đặt "Góc nhìn N": N nhỏ nhất chưa có ai dùng (đếm cả tên người dùng tự gõ trùng mẫu).
  function autoName(list) {
    var used = {};
    list.forEach(function (view) {
      var m = /^Góc nhìn (\d+)$/.exec(view.name);
      if (m) used[m[1]] = true;
    });
    var n = 1;
    while (used[String(n)]) n += 1;
    return 'Góc nhìn ' + n;
  }

  function add(list, cam, name, look) {
    var views = normalize(list);
    if (views.length >= MAX_VIEWS) return { ok: false, reason: 'Đã đủ ' + MAX_VIEWS + ' góc nhìn, xóa bớt rồi lưu tiếp.' };
    var c = camera(cam);
    if (!c) return { ok: false, reason: 'Góc nhìn hiện tại không hợp lệ.' };
    var id = 'v' + nextNumber(views, /^v(\d+)$/);
    var view = { id: id, name: cleanName(name) || autoName(views), eye: c.eye, target: c.target, fov: c.fov, two_point: c.two_point };
    if (isLook(look)) view.look = look;
    return { ok: true, id: id, views: views.concat([view]) };
  }

  function rename(list, id, name) {
    var views = normalize(list);
    var clean = cleanName(name);
    if (!clean) return { ok: false, reason: 'Tên góc nhìn không được để trống.' };
    if (!find(views, id)) return { ok: false, reason: 'Không tìm thấy góc nhìn.' };
    return { ok: true, views: views.map(function (v) { return v.id === id ? withAspect(Object.assign({}, v, { name: clean }), v.aspect, v.look) : v; }) };
  }

  // Ghi đè camera của một góc nhìn bằng camera đang xem (nút Cập nhật), giữ tên. look: thiết lập đang dùng (không có
  // thì giữ thiết lập cũ của góc đó).
  function update(list, id, cam, look) {
    var views = normalize(list);
    var c = camera(cam);
    if (!c) return { ok: false, reason: 'Góc nhìn hiện tại không hợp lệ.' };
    if (!find(views, id)) return { ok: false, reason: 'Không tìm thấy góc nhìn.' };
    return {
      ok: true,
      views: views.map(function (v) {
        return v.id === id ? withAspect({ id: v.id, name: v.name, eye: c.eye, target: c.target, fov: c.fov, two_point: c.two_point }, v.aspect,
          isLook(look) ? look : v.look) : v;
      })
    };
  }

  // Đặt tỉ lệ khung hình cho một góc nhìn; aspect null / rỗng thì bỏ (dùng tỉ lệ chung).
  function setAspect(list, id, aspect) {
    var views = normalize(list);
    if (!find(views, id)) return { ok: false, reason: 'Không tìm thấy góc nhìn.' };
    if (aspect != null && aspect !== '' && ASPECTS.indexOf(aspect) < 0) return { ok: false, reason: 'Tỉ lệ khung hình không hợp lệ.' };
    return { ok: true, views: views.map(function (v) { return v.id === id ? withAspect(v, aspect) : v; }) };
  }

  // Đặt thiết lập theo Scene cho một góc nhìn (nút Dán), giữ camera.
  function setLook(list, id, look) {
    var views = normalize(list);
    if (!find(views, id)) return { ok: false, reason: 'Không tìm thấy góc nhìn.' };
    if (!isLook(look)) return { ok: false, reason: 'Thiết lập không hợp lệ.' };
    return { ok: true, views: views.map(function (v) { return v.id === id ? withAspect(v, v.aspect, look) : v; }) };
  }

  function remove(list, id) {
    var views = normalize(list);
    if (!find(views, id)) return { ok: false, reason: 'Không tìm thấy góc nhìn.' };
    return { ok: true, views: views.filter(function (v) { return v.id !== id; }) };
  }

  // Scene SketchUp gửi từ Ruby: {id, name, camera|null}. Giữ thứ tự; camera sai thì coi như không có (làm mờ).
  function pages(list) {
    if (!Array.isArray(list)) return [];
    return list.filter(function (p) { return p && typeof p === 'object'; }).map(function (p) {
      var cam = p.camera && camera(p.camera);
      return { id: String(p.id), name: String(p.name == null ? '' : p.name) || '(không tên)', camera: cam || null,
        aspect: ASPECTS.indexOf(p.aspect) >= 0 ? p.aspect : null, look: isLook(p.look) ? p.look : null };
    });
  }

  return {
    NAME_LIMIT: NAME_LIMIT, MAX_VIEWS: MAX_VIEWS, ASPECTS: ASPECTS,
    normalize: normalize, camera: camera, find: find, add: add, rename: rename, update: update, setAspect: setAspect, setLook: setLook, remove: remove,
    pages: pages, autoName: autoName
  };
});
