// Xuất ảnh của khung Render (tab Xuất, giai đoạn 5 kế hoạch VGD Render; thuần: không DOM, không three.js).
// Cỡ ảnh, tỉ lệ khung, số khung cộng dồn (khử răng cưa), chia mảnh để vẽ ảnh lớn hơn khung vẽ, độ lệch dưới điểm ảnh.
// Kiểm thử: node dev/test_render_output.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderOutput = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // Cạnh dài của ảnh (cạnh ngang với ảnh ngang, cạnh đứng với ảnh đứng).
  var SIZES = [
    { id: 'fhd', label: 'Full HD', long: 1920 },
    { id: '2k', label: '2K', long: 2560 },
    { id: '4k', label: '4K', long: 3840 },
    { id: '6k', label: '6K', long: 5760 },
    { id: '8k', label: '8K', long: 7680 }
  ];
  // frame: theo khung đang xem (không cắt gì so với khung).
  var ASPECTS = [
    { id: 'frame', label: 'Theo khung', ratio: 0 },
    { id: '16:9', label: '16:9', ratio: 16 / 9 },
    { id: '3:2', label: '3:2', ratio: 3 / 2 },
    { id: '4:3', label: '4:3', ratio: 4 / 3 },
    { id: '1:1', label: '1:1', ratio: 1 },
    { id: '9:16', label: '9:16 (đứng)', ratio: 9 / 16 }
  ];
  var SAMPLES = [1, 4, 8, 16];
  var FORMATS = ['png', 'jpg'];
  var DEFAULTS = { size: '4k', aspect: 'frame', samples: 8, format: 'png' };
  var TILE = 2048; // cạnh mảnh vẽ mỗi lần (vừa bộ nhớ đồ họa của máy yếu)
  var MARGIN = 32; // phần vẽ thêm quanh mảnh rồi bỏ đi, để hiệu ứng hậu kỳ (AO, tỏa sáng...) không lộ đường nối

  function find(list, id) {
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i];
    return null;
  }

  // Thiết lập hợp lệ (giá trị lạ về mặc định).
  function normalize(raw) {
    var src = raw && typeof raw === 'object' ? raw : {};
    return {
      size: find(SIZES, src.size) ? src.size : DEFAULTS.size,
      aspect: find(ASPECTS, src.aspect) ? src.aspect : DEFAULTS.aspect,
      samples: SAMPLES.indexOf(src.samples) >= 0 ? src.samples : DEFAULTS.samples,
      format: FORMATS.indexOf(src.format) >= 0 ? src.format : DEFAULTS.format
    };
  }

  // Cỡ ảnh (điểm ảnh) theo thiết lập và cỡ khung đang xem (frameW × frameH, dùng khi tỉ lệ = Theo khung).
  function dimensions(settings, frameW, frameH) {
    var s = normalize(settings);
    var long = find(SIZES, s.size).long;
    var ratio = find(ASPECTS, s.aspect).ratio;
    if (!ratio) ratio = frameW > 0 && frameH > 0 ? frameW / frameH : 16 / 9;
    if (ratio >= 1) return { width: long, height: Math.max(1, Math.round(long / ratio)) };
    return { width: Math.max(1, Math.round(long * ratio)), height: long };
  }

  // Chia ảnh width × height thành các mảnh cạnh tối đa tile, theo hàng từ trên xuống, trái sang phải.
  function tiles(width, height, tile) {
    var size = Math.max(16, Math.floor(tile || TILE));
    var out = [];
    for (var y = 0; y < height; y += size) {
      for (var x = 0; x < width; x += size) out.push({ x: x, y: y, w: Math.min(size, width - x), h: Math.min(size, height - y) });
    }
    return out;
  }

  function halton(index, base) {
    var f = 1;
    var r = 0;
    for (var i = index; i > 0; i = Math.floor(i / base)) {
      f /= base;
      r += f * (i % base);
    }
    return r;
  }

  // Độ lệch dưới điểm ảnh của từng khung cộng dồn, trong khoảng [-0,5; 0,5) (dãy Halton cơ số 2 và 3: rải đều).
  // Một khung thì không lệch (đúng như khung đang xem).
  function jitter(count) {
    var n = Math.max(1, Math.floor(count) || 1);
    if (n === 1) return [[0, 0]];
    var out = [];
    for (var i = 1; i <= n; i++) out.push([halton(i, 2) - 0.5, halton(i, 3) - 0.5]);
    return out;
  }

  // Vị trí của mảnh (đã cộng lề) trong cả ảnh, theo tọa độ vUv của shader (gốc ở dưới trái): uv cả ảnh = offset + vUv × scale.
  function tileUv(tile, margin, width, height) {
    var tw = tile.w + 2 * margin;
    var th = tile.h + 2 * margin;
    return { offset: [(tile.x - margin) / width, (height - (tile.y - margin) - th) / height], scale: [tw / width, th / height] };
  }

  // Cắt chuỗi base64 thành các đoạn dài bội số của 4 (mỗi đoạn giải mã riêng được).
  function chunks(text, size) {
    var step = Math.max(4, Math.floor((size || 1048576) / 4) * 4);
    var out = [];
    for (var i = 0; i < text.length; i += step) out.push(text.slice(i, i + step));
    if (!out.length) out.push('');
    return out;
  }

  return { SIZES: SIZES, ASPECTS: ASPECTS, SAMPLES: SAMPLES, FORMATS: FORMATS, DEFAULTS: DEFAULTS, TILE: TILE, MARGIN: MARGIN,
    normalize: normalize, dimensions: dimensions, tiles: tiles, jitter: jitter, tileUv: tileUv, chunks: chunks };
});
