// Kiểm thử góc nhìn đã lưu (anim/render_views.js) và mức chất lượng (anim/render_quality.js) của khung Render.
// Thuần: không DOM, không SketchUp. Chạy: node dev/test_render_views.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const V = require('../runtime/vgd_render/anim/render_views.js');
const Q = require('../runtime/vgd_render/anim/render_quality.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try { fn(); passed += 1; console.log('OK   ' + name); } catch (error) { failed += 1; console.log('FAIL ' + name + '\n     ' + error.message); }
}

const cam = (over) => Object.assign({ eye: [3, 1.6, 4], target: [0, 1.2, 0], fov: 50, two_point: true }, over || {});

check('thêm: tên tự đặt "Góc nhìn N", id v1, v2; giữ camera và hai điểm tụ', () => {
  const a = V.add([], cam());
  assert.ok(a.ok, a.reason);
  assert.deepStrictEqual(a.views[0], { id: 'v1', name: 'Góc nhìn 1', eye: [3, 1.6, 4], target: [0, 1.2, 0], fov: 50, two_point: true });
  const b = V.add(a.views, cam({ two_point: false }));
  assert.deepStrictEqual([b.id, b.views[1].name, b.views[1].two_point], ['v2', 'Góc nhìn 2', false]);
});

check('thêm: không sửa mảng cũ; tên gõ sẵn được dùng', () => {
  const list = V.add([], cam()).views;
  const copy = JSON.stringify(list);
  const r = V.add(list, cam(), '  Bếp nhìn ra  ');
  assert.strictEqual(JSON.stringify(list), copy);
  assert.strictEqual(r.views[1].name, 'Bếp nhìn ra');
});

check('thêm: id không dùng lại sau khi xóa; tên tự đặt lấp chỗ trống', () => {
  let list = V.add([], cam()).views;
  list = V.add(list, cam()).views;
  list = V.remove(list, 'v1').views;
  const r = V.add(list, cam());
  assert.deepStrictEqual([r.id, r.views[1].name], ['v3', 'Góc nhìn 1']);
});

check('thêm: camera sai bị từ chối (mắt trùng điểm nhìn, góc mở ngoài khoảng, thiếu điểm)', () => {
  assert.strictEqual(V.add([], cam({ eye: [0, 1.2, 0] })).ok, false);
  assert.strictEqual(V.add([], cam({ fov: 0 })).ok, false);
  assert.strictEqual(V.add([], cam({ fov: 180 })).ok, false);
  assert.strictEqual(V.add([], cam({ target: [1, 2] })).ok, false);
  assert.strictEqual(V.add([], cam({ eye: [NaN, 0, 0] })).ok, false);
});

check('thêm: đủ 200 thì báo, không thêm', () => {
  let list = [];
  for (let i = 0; i < V.MAX_VIEWS; i++) list.push({ id: 'v' + (i + 1), name: 'n' + i, eye: [1, 1, 1], target: [0, 0, 0], fov: 40 });
  const r = V.add(list, cam());
  assert.strictEqual(r.ok, false);
  assert.ok(/200/.test(r.reason));
});

check('đổi tên: cắt khoảng trắng, tối đa 60 ký tự; tên trống bị từ chối; id lạ báo', () => {
  const list = V.add([], cam()).views;
  assert.strictEqual(V.rename(list, 'v1', '  Phòng ngủ  ').views[0].name, 'Phòng ngủ');
  assert.strictEqual(V.rename(list, 'v1', 'á'.repeat(80)).views[0].name.length, 60);
  assert.strictEqual(V.rename(list, 'v1', '   ').ok, false);
  assert.strictEqual(V.rename(list, 'x', 'a').ok, false);
});

check('cập nhật: thay camera, giữ id và tên', () => {
  const list = V.rename(V.add([], cam()).views, 'v1', 'Bếp').views;
  const r = V.update(list, 'v1', cam({ eye: [5, 2, 5], fov: 35, two_point: false }));
  assert.deepStrictEqual(r.views[0], { id: 'v1', name: 'Bếp', eye: [5, 2, 5], target: [0, 1.2, 0], fov: 35, two_point: false });
  assert.strictEqual(V.update(list, 'v9', cam()).ok, false);
});

check('xóa: bỏ đúng mục; id lạ báo', () => {
  let list = V.add([], cam()).views;
  list = V.add(list, cam()).views;
  assert.deepStrictEqual(V.remove(list, 'v1').views.map((v) => v.id), ['v2']);
  assert.strictEqual(V.remove(list, 'zz').ok, false);
});

check('làm sạch dữ liệu từ model: bỏ mục sai, id trùng giữ cái đầu, làm tròn số', () => {
  const raw = [
    { id: 'v1', name: 'A', eye: [1.123456789, 0, 0], target: [0, 0, 0], fov: 40.12345 },
    { id: 'v1', name: 'trùng', eye: [1, 0, 0], target: [0, 0, 0], fov: 40 },
    { id: 'có dấu', name: 'B', eye: [1, 0, 0], target: [0, 0, 0], fov: 40 },
    { id: 'v3', name: '', eye: [1, 0, 0], target: [0, 0, 0], fov: 40 },
    null, 'x'
  ];
  const out = V.normalize(raw);
  assert.deepStrictEqual(out, [{ id: 'v1', name: 'A', eye: [1.12346, 0, 0], target: [0, 0, 0], fov: 40.123, two_point: false }]);
  assert.deepStrictEqual(V.normalize('x'), []);
});

check('Scene SketchUp: giữ thứ tự, Scene không camera thì camera null, tên trống có chữ thay', () => {
  const out = V.pages([
    { id: 'su-0', name: 'Khách', camera: { eye: [1, 1, 1], target: [0, 0, 0], fov: 35 } },
    { id: 'su-1', name: '', camera: null },
    null
  ]);
  assert.strictEqual(out.length, 2);
  assert.strictEqual(out[0].camera.fov, 35);
  assert.deepStrictEqual([out[1].name, out[1].camera], ['(không tên)', null]);
  assert.deepStrictEqual(V.pages(undefined), []);
});

check('chất lượng: mặc định Cao, giá trị lạ về Cao', () => {
  assert.strictEqual(Q.DEFAULT, 'high');
  assert.strictEqual(Q.normalize('ultra'), 'high');
  assert.strictEqual(Q.normalize(null), 'high');
  assert.strictEqual(Q.normalize('low'), 'low');
});

check('chất lượng Cao = như beta.5: tỉ lệ điểm ảnh tối đa 2, bóng 4096, độ nét vân tối đa', () => {
  assert.deepStrictEqual(Q.settings('high', 3, 16), { level: 'high', pixelRatio: 2, shadows: true, shadowMapSize: 4096, anisotropy: 16, effects: true, shadowSoftMax: 8, probe: true, aoSamples: 32 });
  assert.strictEqual(Q.settings('high', 1.25, 16).pixelRatio, 1.25);
});

check('chất lượng Vừa và Thấp: nhẹ dần, Thấp tắt bóng', () => {
  assert.deepStrictEqual(Q.settings('medium', 2, 16), { level: 'medium', pixelRatio: 1, shadows: true, shadowMapSize: 2048, anisotropy: 4, effects: true, shadowSoftMax: 3, probe: false, aoSamples: 16 });
  assert.deepStrictEqual(Q.settings('low', 2, 16), { level: 'low', pixelRatio: 0.75, shadows: false, shadowMapSize: 1024, anisotropy: 1, effects: false, shadowSoftMax: 1, probe: false, aoSamples: 16 });
  assert.strictEqual(Q.settings('medium', 1, 2).anisotropy, 2);
});

check('chất lượng: số lạ từ trình duyệt không làm hỏng', () => {
  const s = Q.settings('high', undefined, NaN);
  assert.deepStrictEqual([s.pixelRatio, s.anisotropy], [1, 1]);
});

// 0.20.0-beta.37: độ nhòe bóng tính theo mét rồi đổi ra số điểm ảnh của bản đồ bóng (trước: cố định 2 điểm ảnh, model lớn
// bóng nhòe quá, model nhỏ bóng sắc cạnh). Mức Cao lọc 16 điểm nên nhòe được rộng hơn mức Vừa (5 điểm).
check('độ nhòe bóng: mét chia cỡ điểm ảnh, kẹp trong [1, tối đa của mức]', () => {
  assert.strictEqual(Q.shadowRadius(0.02, 0.005, 8), 4);
  assert.strictEqual(Q.shadowRadius(0.1, 0.005, 8), 8);
  assert.strictEqual(Q.shadowRadius(0.1, 0.005, 3), 3);
  assert.strictEqual(Q.shadowRadius(0.02, 0.1, 8), 1);
});
check('độ nhòe bóng: số lạ không làm hỏng', () => {
  assert.strictEqual(Q.shadowRadius(0.02, 0, 8), 1);
  assert.strictEqual(Q.shadowRadius(NaN, 0.01, 8), 1);
  assert.strictEqual(Q.shadowRadius(0.02, 0.001, undefined), 1);
});

// 0.20.0-beta.45: tỉ lệ khung hình riêng từng góc nhìn (như D5: vào Scene canh camera để xuất).
check('tỉ lệ khung hình: giữ tỉ lệ hợp lệ, bỏ tỉ lệ lạ; góc nhìn cũ không có tỉ lệ', () => {
  const list = V.normalize([Object.assign({ id: 'v1', name: 'A', aspect: '1:1' }, cam()), Object.assign({ id: 'v2', name: 'B', aspect: '5:4' }, cam()),
    Object.assign({ id: 'v3', name: 'C' }, cam())]);
  assert.deepStrictEqual(list.map((v) => v.aspect), ['1:1', undefined, undefined]);
  assert.ok(!('aspect' in list[1]) && !('aspect' in list[2]));
  assert.deepStrictEqual(V.ASPECTS, ['frame', '16:9', '3:2', '4:3', '1:1', '9:16']);
});

check('tỉ lệ: setAspect đặt / bỏ; Cập nhật camera và đổi tên giữ tỉ lệ; không sửa mảng cũ', () => {
  const list = V.add([], cam()).views;
  const copy = JSON.stringify(list);
  const r = V.setAspect(list, 'v1', '9:16');
  assert.ok(r.ok, r.reason);
  assert.strictEqual(r.views[0].aspect, '9:16');
  assert.strictEqual(JSON.stringify(list), copy);
  assert.strictEqual(V.update(r.views, 'v1', cam({ fov: 40 })).views[0].aspect, '9:16');
  assert.strictEqual(V.rename(r.views, 'v1', 'Bếp').views[0].aspect, '9:16');
  assert.ok(!('aspect' in V.setAspect(r.views, 'v1', null).views[0]));
  assert.strictEqual(V.setAspect(list, 'v9', '1:1').ok, false);
  assert.strictEqual(V.setAspect(list, 'v1', '7:3').ok, false);
});

check('tỉ lệ: Scene SketchUp mang tỉ lệ lưu theo Scene, giá trị lạ thì null', () => {
  const p = V.pages([{ id: 'su-0', name: 'A', camera: cam(), aspect: '4:3' }, { id: 'su-1', name: 'B', camera: cam(), aspect: 'x' }, { id: 'su-2', name: 'C', camera: null }]);
  assert.deepStrictEqual(p.map((x) => x.aspect), ['4:3', null, null]);
});

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
process.exit(failed ? 1 : 0);
