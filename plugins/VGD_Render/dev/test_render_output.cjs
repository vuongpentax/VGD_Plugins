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
  assert.deepStrictEqual(O.normalize(null), { size: '4k', aspect: 'frame', samples: 8, format: 'png', channels: [] });
});

check('giá trị lạ về mặc định, giá trị đúng giữ nguyên', () => {
  assert.deepStrictEqual(O.normalize({ size: '9k', aspect: '2:1', samples: 5, format: 'gif' }), O.DEFAULTS);
  assert.deepStrictEqual(O.normalize({ size: '8k', aspect: '1:1', samples: 16, format: 'jpg' }), { size: '8k', aspect: '1:1', samples: 16, format: 'jpg', channels: [] });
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

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
process.exit(failed ? 1 : 0);
