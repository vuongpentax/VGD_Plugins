// Kiểm thử làn Shot (runtime/vgd_diagram/anim/shots.js, thuần: không DOM, không SketchUp): shot = một scene đặt lên timeline, camera bay mượt giữa các shot.
// Chạy: node dev/test_shots.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const H = require('../runtime/vgd_diagram/anim/shots.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try { fn(); passed += 1; console.log('OK   ' + name); } catch (error) { failed += 1; console.log('FAIL ' + name + '\n     ' + error.message); }
}
const near = (a, b, eps) => Math.abs(a - b) <= (eps || 1e-9);

const sc = (id, theta, dist, target) => ({ id, name: id, theta, phi: 1, dist, target: target || [0, 0, 0], hidden: [], hiddenTags: [], thumb: '' });
const scenes = [sc('a', 0, 1000, [0, 0, 0]), sc('b', 1, 3000, [100, 200, 300]), sc('c', 2, 2000, [0, 0, 0])];
const three = () => {
  let list = [];
  ['a', 'b', 'c'].forEach((id) => { list = H.add(list, id).shots; });
  return list;
};

check('thêm: shot mới nối ngay sau shot cuối, thời lượng 4 giây, thời gian chuyển 2 giây, id duy nhất', () => {
  const r = H.add([], 'a');
  assert.ok(r.ok);
  const s1 = H.find(r.shots, r.id);
  assert.deepStrictEqual([s1.scene, s1.start, s1.duration, s1.move], ['a', 0, 4, 2]);
  const r2 = H.add(r.shots, 'b');
  const s2 = H.find(r2.shots, r2.id);
  assert.deepStrictEqual([s2.start, s2.scene], [4, 'b']);
  assert.notStrictEqual(r.id, r2.id);
  assert.strictEqual(H.add(r.shots, '').ok, false, 'phải có scene');
});

check('thêm tại vị trí (vạch chạy): chỗ trống thì đặt đúng chỗ đó; âm thì về 0; không truyền thì nối đuôi', () => {
  const r = H.add([], 'a', 2.5);
  assert.strictEqual(H.find(r.shots, r.id).start, 2.5);
  assert.strictEqual(H.find(H.add([], 'a', -3).shots, 'sh1').start, 0);
  assert.strictEqual(H.find(H.add(three(), 'a').shots, 'sh4').start, 12);
  assert.strictEqual(H.find(H.add(three(), 'a', 'x').shots, 'sh4').start, 12, 'giá trị không phải số: nối đuôi');
});

check('thêm tại vị trí: trùng shot khác thì đẩy tới chỗ trống đủ 4 giây gần nhất phía sau; khoảng trống nhỏ hơn thì bỏ qua', () => {
  let list = three(); // a 0-4, b 4-8, c 8-12
  assert.strictEqual(H.find(H.add(list, 'a', 5).shots, 'sh4').start, 12, 'giữa b: sang sau c');
  list = H.move(list, 'sh3', 20).shots; // c ở 20-24; trống 8-20
  assert.strictEqual(H.find(H.add(list, 'a', 5).shots, 'sh4').start, 8, 'vạch chạy giữa b: sang sau b');
  assert.strictEqual(H.find(H.add(list, 'a', 17).shots, 'sh4').start, 24, 'chỗ trống 17-20 chỉ 3 giây: sang sau c');
  assert.strictEqual(H.find(H.add(list, 'a', 10).shots, 'sh4').start, 10, 'chỗ trống đủ 4 giây thì giữ nguyên');
});

check('chuẩn hóa: giá trị lạ về mặc định; thời lượng tối thiểu 0,5 giây; thời gian chuyển không quá thời lượng', () => {
  const s = H.normalize({ id: 7, scene: 5, start: -3, duration: 0.1, move: 99 });
  assert.deepStrictEqual([s.id, s.scene, s.start, s.duration, s.move], ['7', '5', 0, 0.5, 0.5]);
  const t = H.normalize({ scene: 'a', start: 'x', duration: 'y', move: 'z' });
  assert.deepStrictEqual([t.start, t.duration, t.move], [0, 4, 2]);
  assert.strictEqual(H.normalize({ scene: 'a', move: -1 }).move, 0);
});

check('dời: không chồng shot khác; dời về trước 0 thì về 0; làm tròn 0,01', () => {
  const list = three(); // a 0-4, b 4-8, c 8-12
  assert.strictEqual(H.move(list, list[2].id, 5).ok, false, 'c vào chỗ của b');
  const r = H.move(list, list[2].id, 12.345);
  assert.strictEqual(H.find(r.shots, list[2].id).start, 12.35);
  assert.strictEqual(H.find(H.move(list, list[0].id, -5).shots, list[0].id).start, 0);
  assert.strictEqual(H.move(list, 'khong-co', 1).ok, false);
});

check('đổi thời lượng: không kéo vào shot kế tiếp; thời gian chuyển bị kẹp theo thời lượng mới', () => {
  const list = three();
  assert.strictEqual(H.resize(list, list[0].id, 5).ok, false);
  const r = H.resize(list, list[0].id, 1);
  const a = H.find(r.shots, list[0].id);
  assert.deepStrictEqual([a.duration, a.move], [1, 1]);
  assert.strictEqual(H.find(H.resize(list, list[2].id, 0.1).shots, list[2].id).duration, 0.5);
});

check('thời gian chuyển: từ 0 đến thời lượng; sai thì từ chối', () => {
  const list = three();
  assert.strictEqual(H.find(H.setMove(list, list[1].id, 3).shots, list[1].id).move, 3);
  assert.strictEqual(H.find(H.setMove(list, list[1].id, 0).shots, list[1].id).move, 0);
  [-1, 5, 'x', NaN, ''].forEach((bad) => assert.strictEqual(H.setMove(list, list[1].id, bad).ok, false, String(bad)));
});

check('đổi scene của shot; xóa shot; xóa mọi shot của một scene', () => {
  let list = three();
  assert.strictEqual(H.find(H.setScene(list, list[0].id, 'c').shots, list[0].id).scene, 'c');
  assert.strictEqual(H.setScene(list, list[0].id, '').ok, false);
  assert.strictEqual(H.remove(list, list[1].id).shots.length, 2);
  assert.strictEqual(H.remove(list, 'khong-co').ok, false);
  list = H.add(list, 'a').shots;
  assert.deepStrictEqual(H.removeScene(list, 'a').map((s) => s.scene), ['b', 'c']);
});

check('đối chiếu với danh sách scene: shot trỏ tới scene không còn thì bị bỏ', () => {
  const list = three();
  assert.deepStrictEqual(H.reconcile(list, [sc('a', 0, 1), sc('c', 0, 1)]).map((s) => s.scene), ['a', 'c']);
});

check('kết thúc: mốc cuối của shot muộn nhất; không có shot thì 0', () => {
  assert.strictEqual(H.end([]), 0);
  assert.strictEqual(H.end(three()), 12);
});

check('camera: chưa có shot thì không có camera (dùng góc nhìn hiện tại)', () => {
  assert.strictEqual(H.evaluate([], scenes, 3), null);
  assert.strictEqual(H.evaluate(three(), [], 3), null, 'shot không còn scene nào cũng vậy');
});

check('camera: trước shot đầu và trong shot đầu giữ đúng góc của shot đầu', () => {
  const list = H.add([], 'a').shots;
  list[0].start = 2; // shot đầu bắt đầu ở giây 2
  [0, 1, 2, 3].forEach((t) => {
    const e = H.evaluate(list, scenes, t);
    assert.deepStrictEqual([e.camera.theta, e.camera.dist, e.sceneId], [0, 1000, 'a'], 't=' + t);
  });
});

check('camera: sang shot sau bay mượt trong thời gian chuyển rồi đứng yên (giữa thời gian chuyển là giữa hai góc, dist và tâm cũng vậy)', () => {
  const list = three(); // b bắt đầu ở 4, chuyển 2 giây
  const before = H.evaluate(list, scenes, 3.99);
  assert.strictEqual(before.sceneId, 'a');
  const start = H.evaluate(list, scenes, 4);
  assert.ok(near(start.camera.theta, 0) && near(start.camera.dist, 1000), 'bắt đầu chuyển từ góc a');
  const mid = H.evaluate(list, scenes, 5);
  assert.strictEqual(mid.sceneId, 'b');
  assert.ok(near(mid.camera.theta, 0.5) && near(mid.camera.dist, 2000) && near(mid.camera.target[0], 50) && near(mid.camera.target[2], 150), JSON.stringify(mid.camera));
  const end = H.evaluate(list, scenes, 6);
  assert.ok(near(end.camera.theta, 1) && near(end.camera.dist, 3000));
  assert.ok(near(H.evaluate(list, scenes, 7).camera.dist, 3000), 'đứng yên phần còn lại của shot');
});

check('camera: đường bay có easing (chậm đầu, chậm cuối): 25 % thời gian chuyển chưa tới 25 % quãng đường', () => {
  const list = three();
  const quarter = H.evaluate(list, scenes, 4.5).camera.dist; // 25 % của 2 giây
  assert.ok(quarter > 1000 && quarter < 1000 + 2000 * 0.25, String(quarter));
});

check('camera: thời gian chuyển 0 thì nhảy thẳng sang góc của shot sau', () => {
  let list = three();
  list = H.setMove(list, list[1].id, 0).shots;
  assert.ok(near(H.evaluate(list, scenes, 4).camera.dist, 3000));
});

check('camera: sau shot cuối giữ góc shot cuối; có khoảng trống giữa hai shot thì giữ góc shot trước rồi mới bay khi shot sau bắt đầu', () => {
  let list = three();
  assert.ok(near(H.evaluate(list, scenes, 100).camera.dist, 2000));
  list = H.move(list, list[2].id, 20).shots; // c ở 20-24, b kết thúc ở 8
  assert.ok(near(H.evaluate(list, scenes, 15).camera.dist, 3000), 'giữ góc b trong khoảng trống');
  assert.ok(near(H.evaluate(list, scenes, 21).camera.dist, 2500), 'đang bay từ b sang c');
  assert.strictEqual(H.evaluate(list, scenes, 15).sceneId, 'b');
});

check('camera: góc quay đi đường ngắn (từ 3 sang −3 rad qua π, không quay gần một vòng ngược lại)', () => {
  const two = [sc('x', 3, 1000), sc('y', -3, 1000)];
  let list = H.add(H.add([], 'x').shots, 'y').shots;
  const mid = H.evaluate(list, two, 5).camera.theta; // giữa thời gian chuyển
  assert.ok(Math.abs(Math.abs(mid) - Math.PI) < 1e-9, 'qua ±π: ' + mid);
});

check('camera: scene bị thiếu trong giữa chuỗi thì bỏ qua shot đó, không lỗi', () => {
  const list = three();
  const e = H.evaluate(list, [scenes[0], scenes[2]], 5); // b không còn
  assert.strictEqual(e.sceneId, 'a');
});

check('easing camera: mặc định ease_in_out; giá trị lạ về mặc định; setEase nhận bốn kiểu, từ chối kiểu lạ', () => {
  const list = three();
  assert.strictEqual(H.find(list, list[0].id).ease, 'ease_in_out');
  assert.strictEqual(H.normalize({ scene: 'a', ease: 'bay_vu_vu' }).ease, 'ease_in_out');
  ['linear', 'ease_in', 'ease_out', 'ease_in_out'].forEach((name) => assert.strictEqual(H.find(H.setEase(list, list[1].id, name).shots, list[1].id).ease, name, name));
  assert.strictEqual(H.setEase(list, list[1].id, 'x').ok, false);
  assert.strictEqual(H.setEase(list, 'khong-co', 'linear').ok, false);
});

check('easing camera: giữa thời gian chuyển (shot b: dist 1000 -> 3000, chuyển 2 giây từ giây 4): linear 2000 (đều), ease_in 1500 (chậm đầu), ease_out 2500 (chậm cuối), ease_in_out 2000', () => {
  const at = (name, t) => H.evaluate(H.setEase(three(), 'sh2', name).shots, scenes, t).camera.dist;
  assert.ok(near(at('linear', 5), 2000) && near(at('linear', 4.5), 1500));
  assert.ok(near(at('ease_in', 5), 1500));
  assert.ok(near(at('ease_out', 5), 2500));
  assert.ok(near(at('ease_in_out', 5), 2000));
  ['linear', 'ease_in', 'ease_out', 'ease_in_out'].forEach((name) => { assert.ok(near(at(name, 4), 1000), name + ' đầu'); assert.ok(near(at(name, 6), 3000), name + ' cuối'); });
});

check('chuyển động camera: mặc định none; lạ về none; setMotion nhận 7 kiểu, từ chối kiểu lạ', () => {
  const list = three();
  assert.strictEqual(list[0].motion, 'none');
  assert.strictEqual(H.normalize({ scene: 'a', motion: 'xoay' }).motion, 'none');
  H.MOTIONS.forEach((m) => assert.strictEqual(H.find(H.setMotion(list, list[0].id, m).shots, list[0].id).motion, m));
  assert.strictEqual(H.setMotion(list, list[0].id, 'x').ok, false);
  assert.strictEqual(H.setMotion(list, 'khong-co', 'none').ok, false);
});

check('chuyển động camera: shot đầu quay quanh trái 40 độ từ đầu tới hết shot; tiến gần 30 %; nâng lên 15 độ; không chuyển động thì như cũ', () => {
  const one = (motion) => [H.normalize({ id: 'sh1', scene: 'a', start: 0, duration: 4, move: 2, motion })];
  const deg = Math.PI / 180;
  assert.ok(near(H.evaluate(one('orbit_left'), scenes, 0).camera.theta, 0));
  assert.ok(near(H.evaluate(one('orbit_left'), scenes, 4).camera.theta, -40 * deg));
  assert.ok(near(H.evaluate(one('orbit_left'), scenes, 2).camera.theta, -20 * deg), 'giữa shot đi được nửa');
  assert.ok(near(H.evaluate(one('orbit_right'), scenes, 9).camera.theta, 40 * deg), 'sau shot cuối giữ chỗ dừng');
  assert.ok(near(H.evaluate(one('push_in'), scenes, 4).camera.dist, 700));
  assert.ok(near(H.evaluate(one('pull_out'), scenes, 4).camera.dist, 1300));
  assert.ok(near(H.evaluate(one('rise'), scenes, 4).camera.phi, 1 - 15 * deg));
  assert.ok(near(H.evaluate(one('lower'), scenes, 4).camera.phi, 1 + 15 * deg));
  assert.ok(near(H.evaluate(one('none'), scenes, 3).camera.theta, 0) && near(H.evaluate(one('none'), scenes, 3).camera.dist, 1000));
});

check('chuyển động camera: shot sau chỉ chạy sau thời gian chuyển; camera bay vào từ chỗ shot trước dừng lại (không giật)', () => {
  const list = [H.normalize({ id: 'sh1', scene: 'a', start: 0, duration: 4, move: 2, motion: 'push_in' }),
    H.normalize({ id: 'sh2', scene: 'b', start: 4, duration: 4, move: 2, motion: 'pull_out' })];
  assert.ok(near(H.evaluate(list, scenes, 4).camera.dist, 700), 'đầu shot 2 = chỗ shot 1 dừng (700), không nhảy về 1000');
  assert.ok(near(H.evaluate(list, scenes, 6).camera.dist, 3000), 'hết thời gian chuyển: đúng góc scene b, chưa chạy');
  assert.ok(near(H.evaluate(list, scenes, 8).camera.dist, 3900), 'cuối shot 2: lùi 30 %');
});

console.log('\n' + (failed === 0 ? 'TẤT CẢ ĐẠT (' + passed + ')' : 'CÓ ' + failed + ' LỖI / ' + passed + ' đạt'));
process.exit(failed === 0 ? 0 : 1);
