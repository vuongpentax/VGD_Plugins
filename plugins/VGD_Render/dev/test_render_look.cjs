// Kiểm thử thiết lập theo Scene (anim/render_look.js, từ 0.20.0-beta.51, như danh sách Scene của D5): làm sạch như Ruby
// (core/render_look.rb), chụp từ thiết lập đang dùng, so khác, trộn giữa hai Scene cho video; góc nhìn đã lưu mang
// thiết lập (anim/render_views.js); đường bay video báo đoạn đang bay (anim/render_output.js).
// Thuần: không DOM, không SketchUp. Chạy: node dev/test_render_look.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const E = require('../runtime/vgd_render/anim/render_env.js');
global.VGDRenderEnv = E; // trong khung render render_look.js dùng VGDRenderEnv có sẵn
const L = require('../runtime/vgd_render/anim/render_look.js');
const V = require('../runtime/vgd_render/anim/render_views.js');
const O = require('../runtime/vgd_render/anim/render_output.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try { fn(); passed += 1; console.log('OK   ' + name); } catch (error) { failed += 1; console.log('FAIL ' + name + '\n     ' + error.message); }
}

const sunset = { sun: { follow: false, month: 6, day: 21, hour: 17, intensity: 1 }, sky: { mode: 'sunset' }, fog: { on: true, distance: 100 } };

check('làm sạch: môi trường như VGDRenderEnv.normalize, phơi sáng làm tròn 3 số, mặt cắt kẹp 0..20', () => {
  const l = L.clean({ env: sunset, exposure: 1.23456, clip: 2 });
  assert.deepStrictEqual(l.env, E.normalize(sunset));
  assert.deepStrictEqual([l.exposure, l.clip], [1.235, 2]);
  assert.deepStrictEqual([L.clean({ env: {}, exposure: 9, clip: -1 }).exposure, L.clean({ env: {}, clip: 50 }).clip], [3, 20]);
  assert.deepStrictEqual([L.clean({ env: {}, exposure: 'x' }).exposure, L.clean({ env: {}, clip: NaN }).clip], [0, 0]);
});

check('làm sạch: không phải object hoặc thiếu env thì null', () => {
  [null, 'x', { exposure: 1 }, { env: 'x' }].forEach((raw) => assert.strictEqual(L.clean(raw), null));
});

check('chụp: từ môi trường đang dùng và bảng Camera (phơi sáng, mặt cắt gần)', () => {
  const l = L.capture(sunset, { exposure: -0.5, clip: 1.5, speed: 30 });
  assert.deepStrictEqual(l, { env: E.normalize(sunset), exposure: -0.5, clip: 1.5 });
});

check('so: giống nhau kể cả khác thứ tự khóa; khác một số là khác; null khác mọi thiết lập', () => {
  const a = L.capture(sunset, { exposure: 0, clip: 0 });
  const b = L.clean(JSON.parse(JSON.stringify({ clip: 0, exposure: 0, env: a.env })));
  assert.ok(L.same(a, b));
  assert.ok(!L.same(a, L.capture(Object.assign({}, sunset, { fog: { on: true, distance: 105 } }), { exposure: 0, clip: 0 })));
  assert.ok(!L.same(a, null) && !L.same(null, a) && L.same(null, null));
});

check('trộn: số đi dần (giờ, cường độ, phơi sáng), bật tắt / bầu trời / tháng ngày đổi ở giữa đoạn', () => {
  const a = L.clean({ env: { sun: { follow: false, month: 3, day: 1, hour: 8 }, fog: { on: false, distance: 100 }, sky: { mode: 'clear' } }, exposure: 0, clip: 0 });
  const b = L.clean({ env: { sun: { follow: false, month: 9, day: 30, hour: 18 }, fog: { on: true, distance: 300 }, sky: { mode: 'sunset' } }, exposure: 2, clip: 1 });
  const m = L.mix(a, b, 0.25);
  assert.strictEqual(m.env.sun.hour, 10.5); // không làm tròn theo bước 0,25 giờ: video đi mượt
  assert.strictEqual(m.env.fog.distance, 150);
  assert.strictEqual(m.exposure, 0.5);
  assert.strictEqual(m.clip, 0.25);
  assert.deepStrictEqual([m.env.sun.month, m.env.sun.day, m.env.fog.on, m.env.sky.mode], [3, 1, false, 'clear']);
  const n = L.mix(a, b, 0.5);
  assert.deepStrictEqual([n.env.sun.month, n.env.sun.day, n.env.fog.on, n.env.sky.mode], [9, 30, true, 'sunset']);
  assert.deepStrictEqual(L.mix(a, b, 0), a);
  assert.deepStrictEqual(L.mix(a, b, 1), b);
});

check('trộn: hai thiết lập giống nhau thì trả đúng thiết lập đó (không đổi gì từng khung)', () => {
  const a = L.capture(sunset, { exposure: 1, clip: 0 });
  assert.ok(L.same(L.mix(a, a, 0.37), a));
});

check('ảnh HDRI: danh sách mã ảnh mà các thiết lập dùng, bỏ trùng', () => {
  const h = (id) => L.clean({ env: { sky: { mode: 'hdri', hdri: id } } });
  assert.deepStrictEqual(L.hdris([h('ia'), null, h('ib'), h('ia'), L.clean({ env: {} })]), ['ia', 'ib']);
});

check('góc nhìn đã lưu: thêm và Cập nhật kèm thiết lập; không có thì như cũ (không có khóa look)', () => {
  const cam = { eye: [3, 1.6, 4], target: [0, 1.2, 0], fov: 50, two_point: false };
  const look = L.capture(sunset, { exposure: 1, clip: 0 });
  const a = V.add([], cam, '', look);
  assert.deepStrictEqual(a.views[0].look, look);
  assert.ok(!('look' in V.add([], cam).views[0]));
  const look2 = L.capture({}, { exposure: 0, clip: 0 });
  const u = V.update(a.views, 'v1', cam, look2);
  assert.deepStrictEqual(u.views[0].look, look2);
  assert.deepStrictEqual(V.update(a.views, 'v1', cam).views[0].look, look, 'Cập nhật không kèm thiết lập: giữ thiết lập cũ');
  assert.deepStrictEqual(V.rename(a.views, 'v1', 'Bếp').views[0].look, look, 'đổi tên giữ thiết lập');
  assert.deepStrictEqual(V.setAspect(a.views, 'v1', '1:1').views[0].look, look, 'đổi tỉ lệ giữ thiết lập');
});

check('góc nhìn đã lưu: Dán thiết lập (setLook); thiết lập sai bỏ; góc không có thì báo', () => {
  const cam = { eye: [3, 1.6, 4], target: [0, 1.2, 0], fov: 50 };
  const list = V.add([], cam).views;
  const look = L.capture(sunset, { exposure: 0, clip: 0 });
  assert.deepStrictEqual(V.setLook(list, 'v1', look).views[0].look, look);
  assert.ok(!V.setLook(list, 'v9', look).ok);
  assert.ok(!('look' in V.normalize([Object.assign({}, list[0], { look: 'hỏng' })])[0]));
});

check('Scene SketchUp: mang thiết lập Ruby gửi (hoặc null)', () => {
  const look = L.capture(sunset, { exposure: 0, clip: 0 });
  const p = V.pages([{ id: 'su-0', name: 'A', camera: null, look: look }, { id: 'su-1', name: 'B', camera: null }]);
  assert.deepStrictEqual([p[0].look, p[1].look], [look, null]);
});

check('đường bay video: mỗi khung báo đang ở đoạn nào (seg) và đã bay được bao nhiêu (u, chậm dần ở hai đầu)', () => {
  const cams = [{ eye: [0, 0, 0], target: [1, 0, 0], fov: 50 }, { eye: [1, 0, 0], target: [2, 0, 0], fov: 50 }, { eye: [2, 0, 0], target: [3, 0, 0], fov: 50 }];
  const path = O.videoPath(cams, 1, 10);
  assert.deepStrictEqual([path.at(0).seg, path.at(0).u], [0, 0]);
  const mid = path.at(5);
  assert.deepStrictEqual([mid.seg, mid.u], [0, 0.5]);
  const last = path.at(path.frames - 1);
  assert.deepStrictEqual([last.seg, last.u], [1, 1]);
});

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
process.exit(failed ? 1 : 0);
