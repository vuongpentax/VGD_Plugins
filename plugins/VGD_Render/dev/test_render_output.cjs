// Kiểm thử xuất ảnh, video, ảnh kênh, ảnh 360 của khung Render (anim/render_output.js).
// Thuần: không DOM, không SketchUp. Chạy: node dev/test_render_output.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const O = require('../runtime/vgd_render/anim/render_output.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try { fn(); passed += 1; console.log('OK   ' + name); } catch (error) { failed += 1; console.log('FAIL ' + name + '\n     ' + error.message); }
}

check('mặc định: 4K, theo khung, 8 khung cộng dồn, PNG', () => {
  assert.deepStrictEqual(O.normalize(null), { size: '4k', aspect: 'frame', samples: 8, format: 'png', channels: [],
    vsize: '1080', fps: 30, seconds: 4, source: 'saved', engine: 'raster', spp: 256, denoise: 'low', adaptive: 'fine' });
});

check('giá trị lạ về mặc định, giá trị đúng giữ nguyên', () => {
  assert.deepStrictEqual(O.normalize({ size: '9k', aspect: '2:1', samples: 5, format: 'gif' }), O.DEFAULTS);
  assert.deepStrictEqual(O.normalize({ size: '8k', aspect: '1:1', samples: 16, format: 'jpg' }), Object.assign({}, O.DEFAULTS, { size: '8k', aspect: '1:1', samples: 16, format: 'jpg' }));
  assert.deepStrictEqual(O.normalize({ samples: '4' }).samples, 8); // chữ số không phải số
});

check('cỡ ảnh: 4K theo khung 16:9 = 3840 × 2160; 8K 16:9 = 7680 × 4320', () => {
  assert.deepStrictEqual(O.dimensions({ size: '4k' }, 1600, 900), { width: 3840, height: 2160 });
  assert.deepStrictEqual(O.dimensions({ size: '8k', aspect: '16:9' }, 500, 500), { width: 7680, height: 4320 });
});

check('cỡ ảnh: khung đứng và tỉ lệ đứng lấy cạnh dài theo chiều cao', () => {
  assert.deepStrictEqual(O.dimensions({ size: 'fhd' }, 600, 1200), { width: 960, height: 1920 });
  assert.deepStrictEqual(O.dimensions({ size: '4k', aspect: '9:16' }, 1600, 900), { width: 2160, height: 3840 });
  assert.deepStrictEqual(O.dimensions({ size: '2k', aspect: '1:1' }, 1600, 900), { width: 2560, height: 2560 });
});

check('cỡ ảnh: khung chưa có cỡ (0) thì theo 16:9', () => {
  assert.deepStrictEqual(O.dimensions({ size: 'fhd' }, 0, 0), { width: 1920, height: 1080 });
});

check('chia mảnh: phủ kín ảnh, không chồng, mảnh cuối nhỏ hơn', () => {
  const list = O.tiles(5000, 3000, 2048);
  assert.strictEqual(list.length, 6);
  assert.deepStrictEqual(list[0], { x: 0, y: 0, w: 2048, h: 2048 });
  assert.deepStrictEqual(list[5], { x: 4096, y: 2048, w: 904, h: 952 });
  assert.strictEqual(list.reduce((s, t) => s + t.w * t.h, 0), 5000 * 3000);
});

check('chia mảnh: ảnh nhỏ hơn mảnh là một mảnh; cạnh mảnh tối thiểu 16', () => {
  assert.deepStrictEqual(O.tiles(800, 600, 2048), [{ x: 0, y: 0, w: 800, h: 600 }]);
  assert.strictEqual(O.tiles(64, 64, 1).length, 16);
});

check('lệch dưới điểm ảnh: 1 khung không lệch; nhiều khung khác nhau, trong [-0,5; 0,5)', () => {
  assert.deepStrictEqual(O.jitter(1), [[0, 0]]);
  const j = O.jitter(16);
  assert.strictEqual(j.length, 16);
  j.forEach(([x, y]) => assert.ok(x >= -0.5 && x < 0.5 && y >= -0.5 && y < 0.5));
  assert.strictEqual(new Set(j.map((p) => p.join())).size, 16);
  const mean = j.reduce((s, p) => [s[0] + p[0], s[1] + p[1]], [0, 0]).map((v) => Math.abs(v / 16));
  assert.ok(mean[0] < 0.1 && mean[1] < 0.1, 'rải đều quanh tâm điểm ảnh');
});

check('cộng dồn (beta.40): có 32 và 64 khung', () => {
  assert.deepStrictEqual(O.SAMPLES, [1, 4, 8, 16, 32, 64]);
  assert.strictEqual(O.normalize({ samples: 64 }).samples, 64);
});

check('lệch nắng mỗi khung (beta.40): 1 khung không lệch; nhiều khung rải trong đĩa bán kính spread, quanh tâm', () => {
  assert.deepStrictEqual(O.sunOffsets(1, 0.01), [[0, 0]]);
  assert.deepStrictEqual(O.sunOffsets(4, 0), [[0, 0], [0, 0], [0, 0], [0, 0]]);
  const s = O.sunOffsets(16, 0.01);
  assert.strictEqual(s.length, 16);
  s.forEach(([x, y]) => assert.ok(Math.hypot(x, y) <= 0.01 + 1e-12));
  assert.strictEqual(new Set(s.map((p) => p.join())).size, 16);
  const mean = s.reduce((t, p) => [t[0] + p[0], t[1] + p[1]], [0, 0]).map((v) => Math.abs(v / 16));
  assert.ok(mean[0] < 0.002 && mean[1] < 0.002, 'rải đều quanh hướng nắng');
  assert.ok(Math.max(...s.map((p) => Math.hypot(p[0], p[1]))) > 0.007, 'phủ tới mép đĩa');
});

check('path tracing (beta.41): cách vẽ Thường / Path tracing, số mẫu 64..1024; giá trị lạ về mặc định', () => {
  assert.deepStrictEqual(O.ENGINES, ['raster', 'path']);
  assert.deepStrictEqual(O.SPP, [64, 128, 256, 512, 1024]);
  const s = O.normalize({ engine: 'path', spp: 512 });
  assert.ok(s.engine === 'path' && s.spp === 512);
  const bad = O.normalize({ engine: 'rtx', spp: 300 });
  assert.ok(bad.engine === 'raster' && bad.spp === 256);
});

check('khử nhiễu path tracing (beta.44): Tắt / Nhẹ / Mạnh, mặc định Nhẹ; giá trị lạ về mặc định', () => {
  assert.deepStrictEqual(O.DENOISE, ['off', 'low', 'high']);
  assert.strictEqual(O.normalize({ denoise: 'high' }).denoise, 'high');
  assert.strictEqual(O.normalize({ denoise: 'off' }).denoise, 'off');
  assert.strictEqual(O.normalize({ denoise: 'ai' }).denoise, 'low');
  assert.strictEqual(O.normalize({}).denoise, 'low');
});

check('khử nhiễu: các lượt lọc à-trous (bước nhảy gấp đôi, ngưỡng màu giảm dần); Tắt thì không lọc', () => {
  assert.deepStrictEqual(O.denoisePasses('off'), []);
  const low = O.denoisePasses('low');
  const high = O.denoisePasses('high');
  assert.deepStrictEqual(low.map((p) => p.step), [1, 2, 4]);
  assert.deepStrictEqual(high.map((p) => p.step), [1, 2, 4, 8, 16]);
  [low, high].forEach((list) => list.forEach((p, i) => {
    assert.ok(p.color > 0 && p.normal > 0 && p.depth > 0, JSON.stringify(p));
    if (i > 0) assert.ok(p.color < list[i - 1].color, 'ngưỡng màu phải giảm dần');
  }));
  assert.ok(high[0].color >= low[0].color, 'Mạnh lọc mạnh hơn Nhẹ');
  assert.deepStrictEqual(O.denoisePasses('lạ'), low, 'mức lạ: như mặc định');
});

check('path tracing: chia mỗi lượt thành phần nhỏ (cạnh tối đa 512) để không treo máy', () => {
  assert.deepStrictEqual(O.pathTiles(160, 90), [1, 1]);
  assert.deepStrictEqual(O.pathTiles(1920, 1080), [4, 3]);
  assert.deepStrictEqual(O.pathTiles(2048, 2048), [4, 4]);
  assert.deepStrictEqual(O.pathTiles(0, 0), [1, 1]);
});

check('vị trí mảnh trong cả ảnh (uv gốc dưới trái), kể cả lề', () => {
  const uv = O.tileUv({ x: 0, y: 0, w: 100, h: 50 }, 0, 200, 100);
  assert.deepStrictEqual(uv, { offset: [0, 0.5], scale: [0.5, 0.5] }); // mảnh trên trái
  const m = O.tileUv({ x: 100, y: 50, w: 100, h: 50 }, 10, 200, 100);
  assert.deepStrictEqual(m.offset, [90 / 200, -10 / 100]);
  assert.deepStrictEqual(m.scale, [120 / 200, 70 / 100]);
});

check('cắt base64: mỗi đoạn dài bội số 4, ghép lại đúng như cũ', () => {
  const text = 'QUJD'.repeat(1000) + 'RA==';
  const parts = O.chunks(text, 1001);
  parts.slice(0, -1).forEach((p) => assert.strictEqual(p.length % 4, 0));
  assert.strictEqual(parts.join(''), text);
  assert.deepStrictEqual(O.chunks('', 8), ['']);
});

check('ảnh kênh: chỉ giữ kênh biết, không trùng, theo thứ tự cố định', () => {
  assert.deepStrictEqual(O.normalize({ channels: ['ao', 'depth', 'x', 'ao'] }).channels, ['depth', 'ao']);
  assert.deepStrictEqual(O.normalize({ channels: 'depth' }).channels, []);
  assert.deepStrictEqual(O.CHANNELS.map((c) => c.key), ['do-sau', 'vat-lieu', 'doi-tuong', 'ao']);
  O.CHANNELS.forEach((c) => assert.ok(/^[a-z0-9]+(-[a-z0-9]+)*$/.test(c.key), 'key hợp với RenderOutput::KEY'));
  assert.strictEqual(O.channel('object').key, 'doi-tuong');
  assert.strictEqual(O.channel('nope'), null);
});

check('màu vùng: 0..255, không đen, 200 màu đầu không trùng, hai màu kề khác xa', () => {
  const seen = new Set();
  for (let i = 0; i < 200; i++) {
    const c = O.idColor(i);
    assert.strictEqual(c.length, 3);
    c.forEach((v) => assert.ok(Number.isInteger(v) && v >= 0 && v <= 255));
    assert.ok(c[0] + c[1] + c[2] > 60, 'không gần đen');
    seen.add(c.join());
    if (i) {
      const p = O.idColor(i - 1);
      assert.ok(Math.abs(c[0] - p[0]) + Math.abs(c[1] - p[1]) + Math.abs(c[2] - p[2]) > 60, 'màu ' + i + ' khác màu trước');
    }
  }
  assert.strictEqual(seen.size, 200);
  assert.deepStrictEqual(O.idColor(-3), O.idColor(0));
});

check('video: thiết lập lạ về mặc định, cỡ theo tỉ lệ, cạnh chẵn', () => {
  const v = O.normalize({ vsize: '8k', fps: 25, seconds: 7, source: 'x' });
  assert.deepStrictEqual([v.vsize, v.fps, v.seconds, v.source], ['1080', 30, 4, 'saved']);
  assert.deepStrictEqual(O.normalize({ vsize: '4k', fps: 60, seconds: 2, source: 'pages' }).source, 'pages');
  assert.deepStrictEqual(O.videoDimensions({ vsize: '1080' }, 1600, 900), { width: 1920, height: 1080 });
  assert.deepStrictEqual(O.videoDimensions({ vsize: '4k', aspect: '1:1' }, 1600, 900), { width: 3840, height: 3840 });
  const odd = O.videoDimensions({ vsize: '720' }, 1001, 777);
  assert.strictEqual(odd.width, 1280);
  assert.strictEqual(odd.height % 2, 0);
  assert.ok(Math.abs(odd.height - 1280 * 777 / 1001) <= 2);
  const tall = O.videoDimensions({ vsize: '720', aspect: '9:16' }, 1, 1);
  assert.deepStrictEqual(tall, { width: 720, height: 1280 });
  assert.strictEqual(O.bitrate(1920, 1080, 30), 6220800);
  assert.strictEqual(O.bitrate(10, 10, 24), 2e6);
  assert.strictEqual(O.bitrate(7680, 4320, 60), 60e6);
});

check('video: đường bay qua các góc, đầu và cuối đúng góc, chậm lại ở mỗi góc', () => {
  assert.strictEqual(O.videoPath([{ eye: [0, 0, 0], target: [1, 0, 0], fov: 50 }], 4, 30), null);
  const a = { eye: [0, 0, 0], target: [0, 0, -1], fov: 40 };
  const b = { eye: [10, 0, 0], target: [10, 0, -1], fov: 60 };
  const c = { eye: [10, 0, 10], target: [10, 0, 9], fov: 60 };
  const p = O.videoPath([a, null, b, c], 2, 30);
  assert.strictEqual(p.duration, 4);
  assert.strictEqual(p.frames, 121);
  assert.deepStrictEqual(p.at(0), { eye: [0, 0, 0], target: [0, 0, -1], fov: 40, seg: 0, u: 0 }); // seg, u: đoạn đang bay (từ 0.20.0-beta.51)
  assert.deepStrictEqual(p.at(120), { eye: [10, 0, 10], target: [10, 0, 9], fov: 60, seg: 1, u: 1 });
  assert.deepStrictEqual(p.at(60).eye, [10, 0, 0]); // giữa video: đúng góc thứ hai
  const mid = p.at(30); // giữa đoạn đầu
  assert.ok(Math.abs(mid.eye[0] - 5) < 1e-9 && Math.abs(mid.fov - 50) < 1e-9);
  const step0 = p.at(1).eye[0] - p.at(0).eye[0];
  const stepMid = p.at(31).eye[0] - p.at(30).eye[0];
  assert.ok(step0 < stepMid / 5, 'đầu đoạn đi chậm');
  for (let i = 1; i <= 120; i++) assert.ok(p.at(i).eye[0] >= p.at(i - 1).eye[0] - 1e-9, 'không đi lùi');
});

check('ảnh 360°: rộng gấp đôi cao theo Cỡ ảnh, mặt khối vừa giới hạn card', () => {
  assert.deepStrictEqual(O.panoramaSize({ size: '8k', aspect: '9:16' }), { width: 7680, height: 3840 });
  assert.deepStrictEqual(O.panoramaSize({}), { width: 3840, height: 1920 });
  assert.strictEqual(O.cubeFace(3840, 16384), 1440);
  assert.strictEqual(O.cubeFace(7680, 16384), 2048);
  assert.strictEqual(O.cubeFace(7680, 1024), 1024);
  assert.strictEqual(O.cubeFace(100, 16384), 256);
  assert.strictEqual(O.cubeFace(1920, 0), 720);
});


check('hàng chờ render: tên việc, việc kế tiếp, tóm tắt khi xong', () => {
  assert.strictEqual(O.queueLabel({ kind: 'image', width: 3840, height: 2160 }), 'Ảnh 3840 × 2160');
  assert.strictEqual(O.queueLabel({ kind: 'panorama', width: 3840, height: 1920 }), 'Ảnh 360° 3840 × 1920');
  assert.strictEqual(O.queueLabel({ kind: 'video', width: 1920, height: 1080, seconds: 12.4 }), 'Video 1920 × 1080, 12 giây');
  const items = [{ id: 1, status: 'done' }, { id: 2, status: 'error' }, { id: 3, status: 'wait' }, { id: 4, status: 'wait' }];
  assert.strictEqual(O.queueNext(items).id, 3);
  assert.strictEqual(O.queueNext([{ id: 1, status: 'done' }]), null);
  assert.strictEqual(O.queueNext([]), null);
  assert.strictEqual(O.queueSummary([{ status: 'done' }, { status: 'done' }, { status: 'error' }]), 'Hàng chờ xong: 2 việc đã lưu, 1 việc lỗi.');
  assert.strictEqual(O.queueSummary([{ status: 'done' }]), 'Hàng chờ xong: 1 việc đã lưu.');
  assert.strictEqual(O.queueSummary([{ status: 'error' }]), 'Hàng chờ xong: 1 việc lỗi.');
});

// 0.20.0-beta.45: khung tỉ lệ trên khung xem (như D5), tính theo phần của khung xem; ảnh xuất đúng phần trong khung.
check('khung tỉ lệ: hẹp hơn khung xem thì cắt hai bên, rộng hơn thì cắt trên dưới, Theo khung thì cả khung', () => {
  const near = (a, b) => Object.keys(b).every((k) => Math.abs(a[k] - b[k]) < 1e-9);
  assert.ok(near(O.frameFit('1:1', 1600, 900), { x: 0.21875, y: 0, w: 0.5625, h: 1 }));
  assert.ok(near(O.frameFit('16:9', 1000, 1000), { x: 0, y: 0.21875, w: 1, h: 0.5625 }));
  assert.ok(near(O.frameFit('9:16', 1600, 900), { x: 0.341796875, y: 0, w: 0.31640625, h: 1 }));
  assert.ok(near(O.frameFit('frame', 1600, 900), { x: 0, y: 0, w: 1, h: 1 }));
  assert.ok(near(O.frameFit('lạ', 0, 0), { x: 0, y: 0, w: 1, h: 1 }));
});

// 0.20.0-beta.48: thanh tiến trình khi xuất (phần trăm, thời gian đã chạy, ước còn lại) và path tracing gom mẫu.
check('đồng hồ: m:ss, quá một giờ thì h:mm:ss, số lạ về 0:00', () => {
  assert.strictEqual(O.clock(0), '0:00');
  assert.strictEqual(O.clock(61000), '1:01');
  assert.strictEqual(O.clock(59999), '0:59');
  assert.strictEqual(O.clock(3725000), '1:02:05');
  assert.strictEqual(O.clock(-5), '0:00');
  assert.strictEqual(O.clock(NaN), '0:00');
});

check('tiến độ path tracing: theo diện tích mảnh đã xong cộng phần mẫu của mảnh đang vẽ', () => {
  const tiles = [{ w: 100, h: 100 }, { w: 100, h: 50 }];
  const near = (a, b) => Math.abs(a - b) < 1e-9;
  assert.ok(near(O.pathProgress(tiles, 0, 0, 256), 0));
  assert.ok(near(O.pathProgress(tiles, 0, 128, 256), 1 / 3));
  assert.ok(near(O.pathProgress(tiles, 1, 0, 256), 2 / 3));
  assert.ok(near(O.pathProgress(tiles, 1, 512, 256), 1)); // mẫu vượt số đặt: tính như đủ
  assert.ok(near(O.pathProgress(tiles, 2, 0, 256), 1));
  assert.ok(near(O.pathProgress([], 0, 0, 256), 0));
});

check('ước thời gian còn lại: theo tốc độ từ mốc đầu; chưa đủ số liệu thì chưa ước', () => {
  assert.strictEqual(O.remaining({ t: 0, f: 0 }, 10000, 0.25), 30000);
  assert.strictEqual(O.remaining({ t: 2000, f: 0.1 }, 12000, 0.6), 8000);
  assert.strictEqual(O.remaining({ t: 0, f: 0 }, 1000, 0.5), null); // mới chạy dưới 1,5 giây
  assert.strictEqual(O.remaining({ t: 0, f: 0.2 }, 9000, 0.21), null); // nhích chưa tới 2 %
  assert.strictEqual(O.remaining({ t: 0, f: 0 }, 9000, 1), 0);
  assert.strictEqual(O.remaining(null, 9000, 0.5), null);
});

check('dòng tiến độ: phần trăm, đã chạy, còn khoảng; thiếu số nào thì bỏ phần đó', () => {
  assert.strictEqual(O.progressLine(0.25, 10000, 30000), '25% · đã chạy 0:10 · còn khoảng 0:30');
  assert.strictEqual(O.progressLine(0.999, 65000, 400), '99% · đã chạy 1:05 · còn khoảng 0:01');
  assert.strictEqual(O.progressLine(0.25, 10000, null), '25% · đã chạy 0:10');
  assert.strictEqual(O.progressLine(null, 10000, null), 'đã chạy 0:10');
});

check('path tracing gom mẫu: số lượt vẽ mỗi lần chờ card đồ họa theo thời gian đo được, trong 1..32', () => {
  assert.strictEqual(O.pathBatch(null, 60), 1); // chưa đo: vẽ 1 lượt rồi đo
  assert.strictEqual(O.pathBatch(0, 60), 1);
  assert.strictEqual(O.pathBatch(2, 60), 22);
  assert.strictEqual(O.pathBatch(0.1, 60), 32);
  assert.strictEqual(O.pathBatch(100, 60), 1);
});

check('dừng sớm khi đủ mịn (0.20.0-beta.49): mức Tắt / Mịn vừa / Mịn / Rất mịn, mặc định Mịn, giá trị lạ về mặc định', () => {
  assert.deepStrictEqual(O.ADAPTIVE, ['off', 'normal', 'fine', 'ultra']);
  assert.strictEqual(O.normalize({ adaptive: 'ultra' }).adaptive, 'ultra');
  assert.strictEqual(O.normalize({ adaptive: 'off' }).adaptive, 'off');
  assert.strictEqual(O.normalize({ adaptive: 'max' }).adaptive, 'fine');
  assert.strictEqual(O.adaptiveThreshold('off'), 0);
  assert.ok(O.adaptiveThreshold('normal') > O.adaptiveThreshold('fine') && O.adaptiveThreshold('fine') > O.adaptiveThreshold('ultra') && O.adaptiveThreshold('ultra') > 0);
  assert.strictEqual(O.adaptiveOn('fine', 256), true);
  assert.strictEqual(O.adaptiveOn('off', 256), false);
  assert.strictEqual(O.adaptiveOn('fine', 8), false); // ít mẫu quá: không có mốc nào để dừng sớm
});

check('mốc đo độ mịn: 4, 8, 16, 32... (gấp đôi, mốc sau số mẫu đang có)', () => {
  assert.strictEqual(O.nextCheck(0), 4);
  assert.strictEqual(O.nextCheck(3), 4);
  assert.strictEqual(O.nextCheck(4), 8);
  assert.strictEqual(O.nextCheck(8), 16);
  assert.strictEqual(O.nextCheck(100), 128);
});

check('độ hạt theo ô: chênh sáng trung bình giữa hai lần chụp, lấy ô tệ nhất (không bị nền trời phẳng làm loãng)', () => {
  const w = 64, h = 32;
  const a = new Uint8Array(w * h * 4);
  const b = new Uint8Array(w * h * 4);
  for (let k = 0; k < a.length; k += 4) { a[k] = a[k + 1] = a[k + 2] = 100; b[k] = b[k + 1] = b[k + 2] = 100; a[k + 3] = b[k + 3] = 255; }
  assert.strictEqual(O.noiseError(a, b, w, h, 32), 0);
  // ô phải (x 32..63) chênh 10 mỗi điểm, ô trái không chênh: kết quả là 10 (ô tệ nhất), không phải 5 (trung bình cả ảnh)
  for (let y = 0; y < h; y++) for (let x = 32; x < w; x++) { const k = (y * w + x) * 4; b[k] = b[k + 1] = b[k + 2] = 110; }
  assert.ok(Math.abs(O.noiseError(a, b, w, h, 32) - 10) < 1e-9);
  // ô lẻ ở rìa (cạnh không chia hết) vẫn được tính
  assert.ok(Math.abs(O.noiseError(a, b, w, h, 48) - 10) < 1e-9);
});

check('số mẫu cần: hạt giảm theo căn bậc hai số mẫu; đủ mịn thì dừng ngay, không vượt số mẫu tối đa', () => {
  assert.strictEqual(O.samplesGoal(16, 1, 1.5, 256), 16);
  assert.strictEqual(O.samplesGoal(16, 3, 1.5, 256), 64); // hạt gấp đôi ngưỡng: cần gấp 4 số mẫu
  assert.strictEqual(O.samplesGoal(16, 30, 1.5, 256), 256);
  assert.strictEqual(O.samplesGoal(16, 3, 0, 256), 256); // không có ngưỡng: vẽ đủ
});

check('tiến độ một mảnh chia ô: ô xong tính cả, ô đang vẽ tính theo số mẫu đã có / số mẫu ước cần', () => {
  const regs = [{ w: 10, h: 10 }, { w: 10, h: 10 }, { w: 20, h: 10 }];
  assert.ok(Math.abs(O.regionProgress(regs, 0, 0, 64) - 0) < 1e-9);
  assert.ok(Math.abs(O.regionProgress(regs, 1, 16, 64) - (100 + 25) / 400) < 1e-9);
  assert.ok(Math.abs(O.regionProgress(regs, 2, 32, 32) - 1) < 1e-9);
  assert.ok(Math.abs(O.regionProgress(regs, 3, 0, 64) - 1) < 1e-9);
});

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
process.exit(failed ? 1 : 0);
