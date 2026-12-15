// Xuất ảnh của khung Render (tab Xuất, giai đoạn 5 kế hoạch VGD Render; thuần: không DOM, không three.js).
// Cỡ ảnh, tỉ lệ khung, số khung cộng dồn (khử răng cưa), ảnh kênh, màu vùng, chia mảnh để vẽ ảnh lớn hơn khung vẽ, độ lệch dưới điểm ảnh.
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
  var SAMPLES = [1, 4, 8, 16, 32, 64];
  // Ảnh kênh xuất kèm ảnh chính (để hậu kỳ, ví dụ Photoshop): luôn PNG, tên file thêm đuôi key.
  var CHANNELS = [
    { id: 'depth', key: 'do-sau', label: 'Độ sâu', tip: 'Trắng là gần, đen là xa (theo khoảng của model)' },
    { id: 'material', key: 'vat-lieu', label: 'Vùng vật liệu', tip: 'Mỗi vật liệu một màu phẳng, để chọn vùng' },
    { id: 'object', key: 'doi-tuong', label: 'Vùng đối tượng', tip: 'Mỗi group, component ngoài cùng một màu phẳng' },
    { id: 'ao', key: 'ao', label: 'Che khuất (AO)', tip: 'Góc, khe tối; nhân (Multiply) lên ảnh chính' }
  ];
  var FORMATS = ['png', 'jpg'];
  // Video MP4 bay qua các góc nhìn (giai đoạn 5 phần 3): cạnh dài, khung / giây, giây cho mỗi đoạn giữa hai góc, nguồn góc nhìn.
  var VIDEO_SIZES = [
    { id: '720', label: 'HD 720p', long: 1280 },
    { id: '1080', label: 'Full HD 1080p', long: 1920 },
    { id: '4k', label: '4K', long: 3840 }
  ];
  var FPS = [24, 30, 60];
  var SECONDS = [2, 3, 4, 5, 8, 12];
  var SOURCES = ['saved', 'pages']; // góc nhìn đã lưu trong Render, Scene SketchUp
  // Cách vẽ ảnh xuất (0.20.0-beta.41): Thường (như khung xem) hoặc Path tracing (dò tia nhiều lần dội, chậm, đẹp nhất);
  // SPP: số mẫu mỗi điểm ảnh của path tracing (càng nhiều càng ít hạt, thời gian tăng theo).
  var ENGINES = ['raster', 'path'];
  var SPP = [64, 128, 256, 512, 1024];
  // Khử nhiễu ảnh path tracing (0.20.0-beta.44): lọc à-trous dựa theo ảnh dẫn (pháp tuyến, độ sâu) nên giữ cạnh vật.
  // Mỗi lượt bước nhảy gấp đôi (lọc rộng dần mà không tốn thêm), ngưỡng màu giảm một nửa (lượt sau chỉ làm mịn chỗ
  // màu đã gần nhau, không nhòe chi tiết). Nhẹ 3 lượt (tầm ~14 điểm ảnh), Mạnh 5 lượt (tầm ~62 điểm ảnh).
  var DENOISE = ['off', 'low', 'high'];
  var DENOISE_LEVELS = { low: { passes: 3, color: 0.2 }, high: { passes: 5, color: 0.4 } };
  // Dừng sớm khi đủ mịn (0.20.0-beta.49): chia mảnh thành ô REGION, mỗi ô đo độ hạt ở các mốc 4, 8, 16... mẫu (chênh sáng
  // trung bình giữa hai mốc trên thang 0..255, lấy ô con CHECK_BLOCK tệ nhất), dưới ngưỡng của mức thì thôi lấy mẫu ô đó.
  // Chênh giữa mốc n và n/2 xấp xỉ độ hạt còn lại ở n mẫu. Số mẫu đã chọn là mức tối đa.
  var ADAPTIVE = ['off', 'normal', 'fine', 'ultra'];
  var ADAPTIVE_LEVELS = { normal: 2.5, fine: 1.5, ultra: 0.8 };
  var REGION = 256;
  var CHECK_FIRST = 4; // mốc chụp đầu tiên (chưa so)
  var CHECK_MIN = 8; // mốc so đầu tiên: ít hơn thì chưa đủ tin để dừng
  var CHECK_BLOCK = 32;
  var PATH_TILE = 512; // cạnh tối đa mỗi phần path tracing vẽ trong một lượt (nhường giữa các phần, không treo máy)
  var DEFAULTS = { size: '4k', aspect: 'frame', samples: 8, format: 'png', channels: [], vsize: '1080', fps: 30, seconds: 4, source: 'saved',
    engine: 'raster', spp: 256, denoise: 'low', adaptive: 'fine' };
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
      format: FORMATS.indexOf(src.format) >= 0 ? src.format : DEFAULTS.format,
      channels: Array.isArray(src.channels) ? CHANNELS.map(function (c) { return c.id; })
        .filter(function (id) { return src.channels.indexOf(id) >= 0; }) : [],
      vsize: find(VIDEO_SIZES, src.vsize) ? src.vsize : DEFAULTS.vsize,
      fps: FPS.indexOf(src.fps) >= 0 ? src.fps : DEFAULTS.fps,
      seconds: SECONDS.indexOf(src.seconds) >= 0 ? src.seconds : DEFAULTS.seconds,
      source: SOURCES.indexOf(src.source) >= 0 ? src.source : DEFAULTS.source,
      engine: ENGINES.indexOf(src.engine) >= 0 ? src.engine : DEFAULTS.engine,
      spp: SPP.indexOf(src.spp) >= 0 ? src.spp : DEFAULTS.spp,
      denoise: DENOISE.indexOf(src.denoise) >= 0 ? src.denoise : DEFAULTS.denoise,
      adaptive: ADAPTIVE.indexOf(src.adaptive) >= 0 ? src.adaptive : DEFAULTS.adaptive
    };
  }

  // Các lượt lọc khử nhiễu theo mức: step (điểm ảnh giữa hai mẫu lọc), color (ngưỡng khác màu, trên màu đã nén về 0..1),
  // normal (mũ độ lệch pháp tuyến: lớn thì giữ cạnh gấp gắt hơn), depth (độ lệch sâu tương đối cho phép mỗi bước).
  function denoisePasses(level) {
    if (level === 'off') return [];
    var cfg = DENOISE_LEVELS[level] || DENOISE_LEVELS[DEFAULTS.denoise];
    var list = [];
    for (var i = 0; i < cfg.passes; i++) list.push({ step: 1 << i, color: cfg.color / (1 << i), normal: 32, depth: 0.05 });
    return list;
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

  // Khung tỉ lệ trên khung xem (từ 0.20.0-beta.45, như D5): phần của khung xem (x, y, rộng, cao từ 0 tới 1) mà ảnh xuất
  // lấy đúng phần đó, đặt giữa. aspect: mã trong ASPECTS hoặc một số (rộng / cao). Hẹp hơn khung xem thì cắt hai bên, rộng
  // hơn thì cắt trên dưới (ảnh xuất thu góc mở dọc tương ứng), Theo khung hay số lạ thì cả khung.
  function frameFit(aspect, frameW, frameH) {
    var ratio = typeof aspect === 'number' ? aspect : (find(ASPECTS, aspect) || ASPECTS[0]).ratio;
    var view = frameW > 0 && frameH > 0 ? frameW / frameH : 0;
    if (!(ratio > 0) || !isFinite(ratio) || !view || Math.abs(ratio - view) <= view * 1e-3) return { x: 0, y: 0, w: 1, h: 1 };
    if (ratio < view) return { x: (1 - ratio / view) / 2, y: 0, w: ratio / view, h: 1 };
    return { x: 0, y: (1 - view / ratio) / 2, w: 1, h: view / ratio };
  }

  // Cỡ video: như ảnh nhưng theo cỡ video, hai cạnh chẵn (H.264 cần cạnh chẵn).
  function videoDimensions(settings, frameW, frameH) {
    var s = normalize(settings);
    var d = dimensions({ size: 'fhd', aspect: s.aspect }, frameW, frameH);
    var k = find(VIDEO_SIZES, s.vsize).long / Math.max(d.width, d.height);
    var even = function (v) { return Math.max(2, Math.round(v * k / 2) * 2); };
    return { width: even(d.width), height: even(d.height) };
  }

  // Ảnh 360° (equirect, giai đoạn 5 phần 4): rộng = cạnh dài của Cỡ ảnh, cao = nửa rộng.
  function panoramaSize(settings) {
    var long = find(SIZES, normalize(settings).size).long;
    return { width: long, height: long / 2 };
  }

  // Cạnh mỗi mặt khối lập phương chụp quanh máy ảnh: một mặt phủ 90° (một phần tư bề rộng ảnh), lấy dư 1,5 lần cho
  // nét; trong 256 và min(2048, giới hạn của card đồ họa).
  function cubeFace(width, maxCube) {
    var cap = Math.min(2048, maxCube > 0 ? maxCube : 2048);
    return Math.max(Math.min(256, cap), Math.min(cap, Math.round(width / 4 * 1.5)));
  }

  // Tốc độ bit gợi ý: khoảng 0,1 bit mỗi điểm ảnh mỗi khung, trong 2 đến 60 Mbit/s.
  function bitrate(width, height, fps) {
    return Math.min(60e6, Math.max(2e6, Math.round(width * height * fps * 0.1)));
  }

  function ease(t) {
    return t * t * (3 - 2 * t);
  }

  function mix(a, b, t) {
    return a.map(function (v, i) { return v + (b[i] - v) * t; });
  }

  // Đường bay qua các góc nhìn cams [{eye, target, fov}] (ít nhất 2): mỗi đoạn seconds giây, chậm dần khi tới mỗi góc
  // rồi nhanh dần khi rời đi. Trả { duration, frames, at(i) } với khung i (0..frames-1); khung cuối đúng góc cuối.
  function videoPath(cams, seconds, fps) {
    var list = (cams || []).filter(function (c) { return c && c.eye && c.target && c.fov > 0; });
    if (list.length < 2) return null;
    var duration = (list.length - 1) * seconds;
    var frames = Math.max(2, Math.round(duration * fps) + 1);
    function at(i) {
      var t = Math.min(Math.max(i / (frames - 1), 0), 1) * (list.length - 1);
      var k = Math.min(Math.floor(t), list.length - 2);
      var u = ease(t - k);
      var a = list[k];
      var b = list[k + 1];
      // seg, u: đang bay đoạn seg (từ góc seg tới góc seg + 1), được u (0..1); video trộn thiết lập hai Scene theo đó.
      return { eye: mix(a.eye, b.eye, u), target: mix(a.target, b.target, u), fov: a.fov + (b.fov - a.fov) * u, seg: k, u: u };
    }
    return { duration: duration, frames: frames, at: at };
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

  // Số phần [ngang, dọc] chia một mảnh khi path tracing (mỗi phần cạnh tối đa PATH_TILE, trong 1..8 mỗi chiều).
  function pathTiles(width, height) {
    var n = function (v) { return Math.min(8, Math.max(1, Math.ceil(v / PATH_TILE))); };
    return [n(width), n(height)];
  }

  function adaptiveThreshold(level) { return ADAPTIVE_LEVELS[level] || 0; }

  // Có dừng sớm không: mức khác Tắt và số mẫu tối đa vượt mốc so đầu tiên.
  function adaptiveOn(level, spp) { return adaptiveThreshold(level) > 0 && spp > CHECK_MIN; }

  // Mốc đo kế tiếp sau n mẫu: 4, 8, 16, 32...
  function nextCheck(n) {
    var c = CHECK_FIRST;
    while (c <= n) c *= 2;
    return c;
  }

  // Độ hạt giữa hai lần chụp RGBA 8 bit (w × h): mỗi ô con block × block lấy chênh độ sáng trung bình, trả ô tệ nhất.
  function noiseError(a, b, w, h, block) {
    var size = block || CHECK_BLOCK;
    var worst = 0;
    for (var y0 = 0; y0 < h; y0 += size) {
      for (var x0 = 0; x0 < w; x0 += size) {
        var sum = 0;
        var n = 0;
        for (var y = y0; y < Math.min(h, y0 + size); y++) {
          for (var x = x0; x < Math.min(w, x0 + size); x++) {
            var k = (y * w + x) * 4;
            sum += Math.abs(0.2126 * (a[k] - b[k]) + 0.7152 * (a[k + 1] - b[k + 1]) + 0.0722 * (a[k + 2] - b[k + 2]));
            n++;
          }
        }
        if (n) worst = Math.max(worst, sum / n);
      }
    }
    return worst;
  }

  // Số mẫu ước cần để độ hạt err (đo ở n mẫu) xuống dưới ngưỡng thr: hạt giảm theo căn bậc hai số mẫu; tối đa max.
  function samplesGoal(n, err, thr, max) {
    if (!(thr > 0)) return max;
    if (err <= thr) return n;
    return Math.min(max, Math.ceil(n * (err / thr) * (err / thr)));
  }

  // Tiến độ 0..1 của một mảnh chia ô: các ô trước index xong, ô index đã có samples / goal mẫu.
  function regionProgress(regions, index, samples, goal) {
    var total = 0;
    var done = 0;
    for (var k = 0; k < regions.length; k++) {
      var a = regions[k].w * regions[k].h;
      total += a;
      if (k < index) done += a;
      else if (k === index && goal > 0) done += a * Math.min(1, Math.max(0, samples) / goal);
    }
    return total > 0 ? done / total : 0;
  }

  // Tiến độ path tracing 0..1: diện tích các mảnh đã xong cộng phần mẫu đã vẽ của mảnh đang vẽ (mảnh index).
  function pathProgress(tiles, index, samples, spp) {
    var total = 0;
    var done = 0;
    for (var k = 0; k < tiles.length; k++) {
      var a = tiles[k].w * tiles[k].h;
      total += a;
      if (k < index) done += a;
      else if (k === index && spp > 0) done += a * Math.min(1, Math.max(0, samples) / spp);
    }
    return total > 0 ? done / total : 0;
  }

  // Số lượt vẽ path tracing gom lại trước khi chờ card đồ họa một lần: vừa khoảng 3/4 lượt nhường sliceMs theo thời gian mỗi
  // lượt đo được (msPerCall), trong 1..32. Chưa đo thì 1 lượt.
  function pathBatch(msPerCall, sliceMs) {
    if (!(msPerCall > 0)) return 1;
    return Math.max(1, Math.min(32, Math.floor(sliceMs * 0.75 / msPerCall)));
  }

  // Đồng hồ m:ss (quá một giờ thì h:mm:ss) cho số mili giây.
  function clock(ms) {
    var t = ms > 0 ? Math.floor(ms / 1000) : 0;
    var two = function (v) { return (v < 10 ? '0' : '') + v; };
    var h = Math.floor(t / 3600);
    var m = Math.floor(t / 60) % 60;
    return h > 0 ? h + ':' + two(m) + ':' + two(t % 60) : m + ':' + two(t % 60);
  }

  // Ước thời gian còn lại (ms) theo tốc độ từ mốc anchor {t, f} tới lúc now với tiến độ frac; null khi chưa đủ số liệu
  // (mốc mới dưới 1,5 giây hoặc nhích chưa tới 2 %).
  function remaining(anchor, now, frac) {
    if (frac >= 1) return 0;
    if (!anchor || now - anchor.t < 1500 || frac - anchor.f < 0.02) return null;
    return Math.round((now - anchor.t) * (1 - frac) / (frac - anchor.f));
  }

  // Dòng dưới thanh tiến trình: "25% · đã chạy 0:10 · còn khoảng 0:30"; thiếu số nào thì bỏ phần đó.
  function progressLine(frac, elapsedMs, remainingMs) {
    var parts = [];
    if (typeof frac === 'number' && isFinite(frac)) parts.push(Math.floor(Math.max(0, Math.min(1, frac)) * 100) + '%');
    parts.push('đã chạy ' + clock(elapsedMs));
    if (typeof remainingMs === 'number') parts.push('còn khoảng ' + clock(Math.ceil(remainingMs / 1000) * 1000));
    return parts.join(' · ');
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

  // Lệch hướng nắng của từng khung cộng dồn (từ 0.20.0-beta.40), [x, y] radian trong đĩa bán kính spread (dãy Halton cơ số
  // 5 và 7, căn bậc hai cho đều diện tích): cộng trung bình ra bóng có vùng nửa tối như nắng thật. Một khung thì không lệch.
  function sunOffsets(count, spread) {
    var n = Math.max(1, Math.floor(count) || 1);
    var r0 = spread > 0 ? spread : 0;
    if (n === 1) return [[0, 0]];
    var out = [];
    for (var i = 1; i <= n; i++) {
      var r = r0 * Math.sqrt(halton(i, 5));
      var a = 2 * Math.PI * halton(i, 7);
      out.push(r0 ? [r * Math.cos(a), r * Math.sin(a)] : [0, 0]);
    }
    return out;
  }

  // Vị trí của mảnh (đã cộng lề) trong cả ảnh, theo tọa độ vUv của shader (gốc ở dưới trái): uv cả ảnh = offset + vUv × scale.
  function tileUv(tile, margin, width, height) {
    var tw = tile.w + 2 * margin;
    var th = tile.h + 2 * margin;
    return { offset: [(tile.x - margin) / width, (height - (tile.y - margin) - th) / height], scale: [tw / width, th / height] };
  }

  // Màu phẳng thứ index (0, 1, 2...) cho ảnh vùng: bước màu theo tỉ lệ vàng để hai vùng kề số khác hẳn nhau; độ sáng
  // đổi theo 3 mức. Không có màu đen (nền). Trả [r, g, b] 0..255.
  function idColor(index) {
    var i = Math.max(0, Math.floor(index) || 0);
    var h = (i * 0.6180339887) % 1;
    var l = [0.5, 0.35, 0.68][i % 3];
    var s = 0.85;
    var q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    var p = 2 * l - q;
    function hue(t) {
      t = (t + 1) % 1;
      if (t < 1 / 6) return p + (q - p) * 6 * t;
      if (t < 1 / 2) return q;
      if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
      return p;
    }
    return [hue(h + 1 / 3), hue(h), hue(h - 1 / 3)].map(function (v) { return Math.round(v * 255); });
  }

  function channel(id) {
    return find(CHANNELS, id);
  }

  // Cắt chuỗi base64 thành các đoạn dài bội số của 4 (mỗi đoạn giải mã riêng được).
  function chunks(text, size) {
    var step = Math.max(4, Math.floor((size || 1048576) / 4) * 4);
    var out = [];
    for (var i = 0; i < text.length; i += step) out.push(text.slice(i, i + step));
    if (!out.length) out.push('');
    return out;
  }

  // Hàng chờ render (từ 0.20.0-beta.30): mỗi việc giữ loại, cỡ, thiết lập và góc nhìn lúc thêm; chạy lần lượt.
  var QUEUE_KINDS = { image: 'Ảnh', panorama: 'Ảnh 360°', video: 'Video' };

  function queueLabel(item) {
    var text = QUEUE_KINDS[item.kind] + ' ' + item.width + ' × ' + item.height;
    return item.kind === 'video' ? text + ', ' + Math.round(item.seconds) + ' giây' : text;
  }

  function queueNext(items) {
    for (var i = 0; i < items.length; i++) if (items[i].status === 'wait') return items[i];
    return null;
  }

  function queueSummary(items) {
    var done = items.filter(function (it) { return it.status === 'done'; }).length;
    var errors = items.filter(function (it) { return it.status === 'error'; }).length;
    var parts = [];
    if (done) parts.push(done + ' việc đã lưu');
    if (errors) parts.push(errors + ' việc lỗi');
    return 'Hàng chờ xong: ' + parts.join(', ') + '.';
  }

  return { SIZES: SIZES, ASPECTS: ASPECTS, SAMPLES: SAMPLES, FORMATS: FORMATS, CHANNELS: CHANNELS, VIDEO_SIZES: VIDEO_SIZES, FPS: FPS,
    SECONDS: SECONDS, SOURCES: SOURCES, ENGINES: ENGINES, SPP: SPP, DENOISE: DENOISE, denoisePasses: denoisePasses,
    ADAPTIVE: ADAPTIVE, REGION: REGION, CHECK_MIN: CHECK_MIN, adaptiveThreshold: adaptiveThreshold, adaptiveOn: adaptiveOn, nextCheck: nextCheck,
    noiseError: noiseError, samplesGoal: samplesGoal, regionProgress: regionProgress, DEFAULTS: DEFAULTS, TILE: TILE, MARGIN: MARGIN, pathTiles: pathTiles,
    pathProgress: pathProgress, pathBatch: pathBatch, clock: clock, remaining: remaining, progressLine: progressLine,
    normalize: normalize, dimensions: dimensions, frameFit: frameFit, tiles: tiles, jitter: jitter, sunOffsets: sunOffsets, tileUv: tileUv, chunks: chunks, idColor: idColor, channel: channel,
    videoDimensions: videoDimensions, bitrate: bitrate, videoPath: videoPath, panoramaSize: panoramaSize, cubeFace: cubeFace,
    queueLabel: queueLabel, queueNext: queueNext, queueSummary: queueSummary };
});
