// Rải mô hình thư viện trên một vùng (cây, cỏ, đá; giai đoạn 6 kế hoạch VGD Render, từ 0.20.0-beta.25). Thuần: không
// DOM, không three.js. Vùng rải là một nhóm (hoặc component) trong model SketchUp; thiết lập ghi ở thuộc tính của bản
// đặt đó (core/render_scatter.rb, cùng giới hạn); dev/render_scatter_cases.json là dữ liệu chung cho test hai bên, sinh
// từ normalize ở đây: đổi giới hạn thì sinh lại (node dev/test_render_scatter.cjs --write-cases).
// Mô hình chỉ vẽ trong khung render (instancing), model SketchUp chỉ giữ mặt của vùng. Kiểm thử: node dev/test_render_scatter.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderScatter = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // [nhỏ nhất, lớn nhất, bước, mặc định]. density: số mô hình trên mỗi m² mặt của vùng; scaleMin, scaleMax: cỡ ngẫu
  // nhiên theo % cỡ thật; seed: kiểu rải (cùng số thì cùng chỗ, đổi số thì rải chỗ khác).
  var FIELDS = {
    density: [0.05, 20, 0.05, 2],
    scaleMin: [20, 300, 5, 80],
    scaleMax: [20, 300, 5, 120],
    seed: [1, 9999, 1, 1]
  };
  var MAX_ITEMS = 6; // số loại mô hình trong một vùng
  var MAX_POINTS = 10000; // số mô hình tối đa của một vùng (giữ khung render chạy được)
  var UP = 0.5; // chỉ rải trên mặt gần nằm ngang (pháp tuyến lệch trục đứng dưới 60°), mặt ngửa hay úp đều được
  var ID = /^[A-Za-z0-9_-]{1,80}$/;

  function round(value, step) {
    return Math.round(value / step) * step;
  }

  function clampField(range, value) {
    if (typeof value !== 'number' || !isFinite(value)) return range[3];
    var v = Math.min(range[1], Math.max(range[0], value));
    return Math.round(round(v - range[0], range[2]) * 1e6) / 1e6 + range[0];
  }

  // Cỡ mô hình (mét, rộng / cao / sâu như RenderAssets): ba số dương tới 1000, làm tròn 4 chữ số; sai thì null.
  function size(raw) {
    if (!Array.isArray(raw) || raw.length !== 3) return null;
    var out = [];
    for (var i = 0; i < 3; i++) {
      var v = raw[i];
      if (typeof v !== 'number' || !isFinite(v)) return null;
      v = Math.round(v * 10000) / 10000;
      if (v <= 1e-4 || v > 1000) return null;
      out.push(v);
    }
    return out;
  }

  function items(raw) {
    var out = [];
    var seen = {};
    (Array.isArray(raw) ? raw : []).forEach(function (item) {
      if (out.length >= MAX_ITEMS || !item || typeof item !== 'object' || typeof item.id !== 'string' || !ID.test(item.id)) return;
      if (seen[item.id]) return;
      var s = size(item.size);
      if (!s) return;
      var name = typeof item.name === 'string' ? item.name.trim().slice(0, 80) : '';
      seen[item.id] = true;
      out.push({ id: item.id, name: name || item.id, size: s });
    });
    return out;
  }

  function defaults() {
    var out = { items: [], rotate: true };
    Object.keys(FIELDS).forEach(function (key) { out[key] = FIELDS[key][3]; });
    return out;
  }

  // Thiết lập hợp lệ từ dữ liệu bất kỳ (thiếu, sai kiểu, ngoài khoảng thì về mặc định hoặc kẹp vào khoảng).
  function normalize(raw) {
    var src = raw && typeof raw === 'object' ? raw : {};
    var out = defaults();
    out.items = items(src.items);
    out.rotate = src.rotate !== false;
    Object.keys(FIELDS).forEach(function (key) { out[key] = clampField(FIELDS[key], src[key]); });
    if (out.scaleMax < out.scaleMin) out.scaleMax = out.scaleMin;
    return out;
  }

  // Số ngẫu nhiên có hạt giống (mulberry32): cùng seed thì cùng dãy, để khung render vẽ lại đúng chỗ cũ.
  function random(seed) {
    var a = seed >>> 0;
    return function () {
      a = (a + 0x6d2b79f5) >>> 0;
      var t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // Chỗ đặt mô hình trên các tam giác của vùng (tọa độ khung render: mét, Y lên; mỗi tam giác 9 số). Chọn tam giác
  // theo diện tích, điểm đều trong tam giác. Trả về {area (m² mặt rải được), wanted (số theo mật độ), points: [{x, y,
  // z, rotation (rad quanh trục đứng), scale (lần), item (chỉ số trong items)}]}. Không có mô hình nào thì không rải.
  function sample(tris, settings) {
    var s = normalize(settings);
    var n = Math.floor((tris && tris.length ? tris.length : 0) / 9);
    var cum = [];
    var keep = [];
    var area = 0;
    for (var i = 0; i < n; i++) {
      var o = i * 9;
      var ux = tris[o + 3] - tris[o], uy = tris[o + 4] - tris[o + 1], uz = tris[o + 5] - tris[o + 2];
      var vx = tris[o + 6] - tris[o], vy = tris[o + 7] - tris[o + 1], vz = tris[o + 8] - tris[o + 2];
      var cx = uy * vz - uz * vy, cy = uz * vx - ux * vz, cz = ux * vy - uy * vx;
      var len = Math.sqrt(cx * cx + cy * cy + cz * cz);
      if (!(len > 1e-12) || Math.abs(cy) / len < UP) continue;
      area += len / 2;
      cum.push(area);
      keep.push(o);
    }
    var wanted = s.items.length ? Math.round(area * s.density) : 0;
    var count = Math.min(wanted, MAX_POINTS);
    var rand = random(s.seed);
    var points = [];
    for (var k = 0; k < count; k++) {
      var pick = rand() * area;
      var lo = 0, hi = cum.length - 1;
      while (lo < hi) {
        var mid = (lo + hi) >> 1;
        if (cum[mid] < pick) lo = mid + 1;
        else hi = mid;
      }
      var b = keep[lo];
      var r1 = Math.sqrt(rand()), r2 = rand();
      var wa = 1 - r1, wb = r1 * (1 - r2), wc = r1 * r2;
      var rotation = rand() * Math.PI * 2; // luôn lấy để bật / tắt xoay không làm đổi chỗ
      var scale = (s.scaleMin + (s.scaleMax - s.scaleMin) * rand()) / 100;
      var item = Math.min(s.items.length - 1, Math.floor(rand() * s.items.length));
      points.push({
        x: tris[b] * wa + tris[b + 3] * wb + tris[b + 6] * wc,
        y: tris[b + 1] * wa + tris[b + 4] * wb + tris[b + 7] * wc,
        z: tris[b + 2] * wa + tris[b + 5] * wb + tris[b + 8] * wc,
        rotation: s.rotate ? rotation : 0,
        scale: scale,
        item: item
      });
    }
    return { area: area, wanted: wanted, points: points };
  }

  // Tên hiện trong danh sách theo thứ tự: Vùng rải 1, 2...
  function names(list) {
    return (list || []).map(function (_entry, i) { return 'Vùng rải ' + (i + 1); });
  }

  return { FIELDS: FIELDS, MAX_ITEMS: MAX_ITEMS, MAX_POINTS: MAX_POINTS, UP: UP, defaults: defaults, normalize: normalize,
    random: random, sample: sample, names: names };
});
