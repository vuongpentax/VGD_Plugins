// Thiết lập theo Scene của chế độ Render (từ 0.20.0-beta.51, như danh sách Scene của D5). Thuần: không DOM, không
// three.js. Một thiết lập = môi trường và hậu kỳ (VGDRenderEnv) + phơi sáng và mặt cắt gần (bảng Camera). Góc nhìn đã
// lưu và Scene SketchUp mang nó; Ruby (core/render_look.rb) làm sạch lại với cùng giới hạn khi ghi.
// Cần VGDRenderEnv (anim/render_env.js) nạp trước. Kiểm thử: node dev/test_render_look.cjs.
(function (root, factory) {
  var api = factory(root);
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderLook = api;
})(typeof self !== 'undefined' ? self : this, function (root) {
  'use strict';

  var EXPOSURE = [-3, 3];
  var CLIP = [0, 20];
  // Phần đổi bậc (không đi dần) khi trộn hai thiết lập cho video: tháng / ngày là số nguyên, đổi ở giữa đoạn bay.
  var STEPPED = { month: true, day: true };

  function env() {
    return root.VGDRenderEnv || (typeof global !== 'undefined' && global.VGDRenderEnv);
  }

  function clamp(range, value) {
    if (typeof value !== 'number' || !isFinite(value)) return 0;
    return Math.round(Math.min(range[1], Math.max(range[0], value)) * 1000) / 1000;
  }

  // Thiết lập hợp lệ, hoặc null khi không phải object / thiếu phần môi trường (không đoán).
  function clean(raw) {
    if (!raw || typeof raw !== 'object' || !raw.env || typeof raw.env !== 'object') return null;
    return { env: env().normalize(raw.env), exposure: clamp(EXPOSURE, raw.exposure), clip: clamp(CLIP, raw.clip) };
  }

  // Chụp thiết lập đang dùng: môi trường (đã làm sạch) và phơi sáng, mặt cắt gần của bảng Camera.
  function capture(settings, cam) {
    var c = cam || {};
    return clean({ env: settings || {}, exposure: c.exposure, clip: c.clip });
  }

  function same(a, b) {
    if (!a || !b) return !a && !b;
    return JSON.stringify(clean(a)) === JSON.stringify(clean(b));
  }

  function mixValue(a, b, u, key) {
    if (typeof a === 'number' && typeof b === 'number' && !STEPPED[key]) return a + (b - a) * u;
    if (a && b && typeof a === 'object' && typeof b === 'object') {
      var out = {};
      Object.keys(a).forEach(function (k) { out[k] = mixValue(a[k], b[k], u, k); });
      return out;
    }
    return u < 0.5 ? a : b;
  }

  // Thiết lập giữa a và b (u 0..1) cho từng khung video: số đi dần (không làm tròn theo bước để video mượt), bật tắt,
  // kiểu bầu trời, ảnh HDRI, tháng, ngày đổi ở giữa đoạn. a, b đã làm sạch.
  function mix(a, b, u) {
    if (u <= 0) return a;
    if (u >= 1) return b;
    return mixValue(a, b, u, '');
  }

  // Mã ảnh HDRI mà các thiết lập dùng (bỏ trùng, giữ thứ tự).
  function hdris(list) {
    var out = [];
    (list || []).forEach(function (look) {
      var id = look && look.env && look.env.sky && look.env.sky.mode === 'hdri' ? look.env.sky.hdri : null;
      if (id && out.indexOf(id) < 0) out.push(id);
    });
    return out;
  }

  return { EXPOSURE: EXPOSURE, CLIP: CLIP, clean: clean, capture: capture, same: same, mix: mix, hdris: hdris };
});
