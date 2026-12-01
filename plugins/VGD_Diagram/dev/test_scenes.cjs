// Kiểm thử danh sách Scene của Diagram (runtime/vgd_diagram/anim/scenes.js, thuần: không DOM, không SketchUp).
// Chạy: node dev/test_scenes.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const S = require('../runtime/vgd_diagram/anim/scenes.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try { fn(); passed += 1; console.log('OK   ' + name); } catch (error) { failed += 1; console.log('FAIL ' + name + '\n     ' + error.message); }
}

const cam = (over) => Object.assign({ theta: 0.8, phi: 1.1, dist: 5000, target: [10, 20, 30] }, over || {});
const THUMB = 'data:image/jpeg;base64,AAAA';
const three = () => {
  let list = [];
  ['a', 'b', 'c'].forEach((name) => {
    const r = S.add(list, cam(), [], THUMB);
    list = S.rename(r.scenes, r.id, name).scenes;
  });
  return list;
};
const names = (list) => list.map((s) => s.name).join(',');

check('thêm: scene mới nhớ góc nhìn, nhóm đang ẩn, ảnh thu nhỏ; tên tự đặt "Scene N", id duy nhất', () => {
  const r = S.add([], cam({ theta: 2 }), [5, 'g100-101'], THUMB);
  assert.ok(r.ok, r.reason);
  const s = S.find(r.scenes, r.id);
  assert.deepStrictEqual([s.name, s.theta, s.phi, s.dist, s.target, s.hidden, s.thumb], ['Scene 1', 2, 1.1, 5000, [10, 20, 30], [5, 'g100-101'], THUMB]);
  const r2 = S.add(r.scenes, cam(), [], '');
  assert.strictEqual(S.find(r2.scenes, r2.id).name, 'Scene 2');
  assert.notStrictEqual(r.id, r2.id);
});

check('thêm: tên tự đặt không trùng tên đã có (kể cả khi người dùng đã đổi tên một scene thành "Scene 2")', () => {
  let r = S.add([], cam(), [], '');
  r = S.rename(r.scenes, r.id, 'Scene 2');
  const r2 = S.add(r.scenes, cam(), [], '');
  assert.notStrictEqual(S.find(r2.scenes, r2.id).name, 'Scene 2');
});

check('thêm: góc nhìn sai (không phải số, độ xa ≤ 0, tâm thiếu) bị từ chối, danh sách không đổi', () => {
  const list = three();
  const before = JSON.stringify(list);
  [cam({ theta: NaN }), cam({ phi: 'x' }), cam({ dist: 0 }), cam({ dist: -5 }), cam({ target: [1, 2] }), cam({ target: [1, 2, Infinity] }), null].forEach((bad, i) => {
    assert.strictEqual(S.add(list, bad, [], '').ok, false, 'trường hợp ' + i);
  });
  assert.strictEqual(JSON.stringify(list), before);
});

check('cập nhật: ghi đè góc nhìn, nhóm ẩn và ảnh thu nhỏ nhưng giữ tên, id và vị trí trong danh sách', () => {
  const list = three();
  const id = list[1].id;
  const r = S.update(list, id, cam({ theta: 3, dist: 9000 }), [7], 'data:image/jpeg;base64,BBBB');
  assert.ok(r.ok, r.reason);
  const s = S.find(r.scenes, id);
  assert.deepStrictEqual([s.name, s.theta, s.dist, s.hidden, s.thumb], ['b', 3, 9000, [7], 'data:image/jpeg;base64,BBBB']);
  assert.strictEqual(names(r.scenes), 'a,b,c');
  assert.strictEqual(S.update(list, 'khong-co', cam(), [], '').ok, false);
});

check('đổi tên: cắt khoảng trắng, tối đa 60 ký tự; tên trống hoặc trùng tên scene khác (không phân biệt hoa thường) bị từ chối', () => {
  const list = three();
  const id = list[0].id;
  assert.strictEqual(S.find(S.rename(list, id, '  Mặt trước  ').scenes, id).name, 'Mặt trước');
  assert.strictEqual(S.find(S.rename(list, id, 'x'.repeat(80)).scenes, id).name.length, 60);
  assert.strictEqual(S.rename(list, id, '   ').ok, false);
  assert.strictEqual(S.rename(list, id, 'B').ok, false, 'trùng "b"');
  assert.strictEqual(S.rename(list, id, 'a').ok, true, 'giữ nguyên tên của chính nó thì được');
  assert.strictEqual(S.rename(list, 'khong-co', 'z').ok, false);
});

check('xóa: bỏ đúng scene; id lạ bị từ chối', () => {
  const list = three();
  assert.strictEqual(names(S.remove(list, list[1].id).scenes), 'a,c');
  assert.strictEqual(S.remove(list, 'khong-co').ok, false);
});

check('nhân bản: bản sao nằm ngay sau bản gốc, giữ góc nhìn, nhóm ẩn, ảnh; tên thêm "(2)" và không trùng', () => {
  let list = three();
  list = S.update(list, list[0].id, cam({ theta: 4 }), [9], THUMB).scenes;
  const r = S.duplicate(list, list[0].id);
  assert.ok(r.ok, r.reason);
  assert.strictEqual(names(r.scenes), 'a,a (2),b,c');
  const copy = S.find(r.scenes, r.id);
  assert.deepStrictEqual([copy.theta, copy.hidden, copy.thumb], [4, [9], THUMB]);
  assert.notStrictEqual(copy.id, list[0].id);
  const r2 = S.duplicate(r.scenes, list[0].id);
  assert.strictEqual(S.find(r2.scenes, r2.id).name, 'a (3)');
  copy.hidden.push(1);
  assert.deepStrictEqual(list[0].hidden, [9], 'bản sao không dùng chung mảng với bản gốc');
});

check('sắp xếp: dời lên / xuống một bậc, không vượt hai đầu; dời tới vị trí chỉ định', () => {
  const list = three();
  assert.strictEqual(names(S.move(list, list[2].id, -1).scenes), 'a,c,b');
  assert.strictEqual(names(S.move(list, list[0].id, 1).scenes), 'b,a,c');
  assert.strictEqual(names(S.move(list, list[0].id, -1).scenes), 'a,b,c', 'đã ở đầu thì giữ nguyên');
  assert.strictEqual(names(S.move(list, list[2].id, 1).scenes), 'a,b,c');
  assert.strictEqual(names(S.moveTo(list, list[0].id, 2).scenes), 'b,c,a');
  assert.strictEqual(names(S.moveTo(list, list[2].id, 0).scenes), 'c,a,b');
  assert.strictEqual(names(S.moveTo(list, list[1].id, 99).scenes), 'a,c,b', 'quá cuối thì về cuối');
  assert.strictEqual(S.move(list, 'khong-co', 1).ok, false);
});

check('chuẩn hóa dữ liệu đọc từ model: giá trị lạ về mặc định, không ném lỗi; ảnh thu nhỏ không phải data:image hoặc quá lớn bị bỏ', () => {
  const s = S.normalize({ id: 7, name: '', theta: 'x', phi: null, dist: -1, target: 'abc', hidden: 'no', thumb: 'http://x/y.png' });
  assert.strictEqual(s.id, '7');
  assert.strictEqual(s.name, 'Scene');
  assert.ok(isFinite(s.theta) && isFinite(s.phi) && s.dist > 0 && s.target.length === 3);
  assert.deepStrictEqual(s.hidden, []);
  assert.strictEqual(s.thumb, '');
  assert.strictEqual(S.normalize({ thumb: 'data:image/jpeg;base64,' + 'A'.repeat(200000) }).thumb, '');
  assert.deepStrictEqual(S.normalize({ hidden: [1, 'g2-3', 1, null, NaN, {}] }).hidden, [1, 'g2-3'], 'bỏ phần tử lạ và trùng');
});

check('nhóm ẩn: chỉ phần tử khóa nhóm (số) tính là ẩn trong phạm vi; chuỗi "g..." giữ nguyên để ghi lại', () => {
  const s = S.normalize({ hidden: [4, 'g9-10', 5] });
  assert.deepStrictEqual(S.hiddenKeys(s), [4, 5]);
});

check('so khớp góc nhìn: scene đang áp dụng được nhận ra khi góc nhìn và nhóm ẩn trùng (sai số nhỏ), khác thì không', () => {
  const list = S.add([], cam(), [3], THUMB).scenes;
  const s = list[0];
  assert.strictEqual(S.matches(s, cam(), [3]), true);
  assert.strictEqual(S.matches(s, cam({ theta: 0.8 + 1e-9 }), [3]), true);
  assert.strictEqual(S.matches(s, cam({ theta: 0.9 }), [3]), false);
  assert.strictEqual(S.matches(s, cam(), []), false);
  assert.strictEqual(S.matches(s, cam({ target: [10, 20, 31] }), [3]), false);
  assert.strictEqual(S.matches(s, cam({ phi: 1.1 + 2 * Math.PI }), [3]), true, 'góc dọc cách nhau đúng một vòng là cùng góc');
});

check('tag ẩn: scene nhớ danh sách tag đang ẩn (theo tên); bỏ phần tử lạ, trống và trùng; mặc định rỗng', () => {
  const r = S.add([], cam(), [], THUMB, ['Tường', 'Sàn', 'Tường', '', null, 5]);
  assert.deepStrictEqual(S.find(r.scenes, r.id).hiddenTags, ['Tường', 'Sàn']);
  const r2 = S.add([], cam(), [], THUMB);
  assert.deepStrictEqual(S.find(r2.scenes, r2.id).hiddenTags, []);
  assert.deepStrictEqual(S.normalize({ hiddenTags: 'no' }).hiddenTags, []);
  assert.strictEqual(S.normalize({ hiddenTags: ['x'.repeat(100)] }).hiddenTags[0].length, 60, 'tên tag dài bị cắt ở 60 ký tự');
});

check('tag ẩn: cập nhật scene ghi đè danh sách tag ẩn; nhân bản giữ nguyên và không dùng chung mảng', () => {
  let list = S.add([], cam(), [], THUMB, ['A']).scenes;
  list = S.update(list, list[0].id, cam(), [], THUMB, ['B', 'C']).scenes;
  assert.deepStrictEqual(list[0].hiddenTags, ['B', 'C']);
  const r = S.duplicate(list, list[0].id);
  const copy = S.find(r.scenes, r.id);
  assert.deepStrictEqual(copy.hiddenTags, ['B', 'C']);
  copy.hiddenTags.push('D');
  assert.deepStrictEqual(list[0].hiddenTags, ['B', 'C']);
});

check('tag ẩn: so khớp scene tính cả tag đang ẩn (thứ tự không quan trọng)', () => {
  const s = S.add([], cam(), [], THUMB, ['A', 'B']).scenes[0];
  assert.strictEqual(S.matches(s, cam(), [], ['B', 'A']), true);
  assert.strictEqual(S.matches(s, cam(), [], ['A']), false);
  assert.strictEqual(S.matches(s, cam(), []), false, 'không truyền tag nghĩa là không ẩn tag nào');
  const plain = S.add([], cam(), [], THUMB).scenes[0];
  assert.strictEqual(S.matches(plain, cam(), []), true, 'scene cũ (không có tag ẩn) vẫn khớp khi không ẩn tag nào');
});

console.log('\n' + (failed === 0 ? 'TẤT CẢ ĐẠT (' + passed + ')' : 'CÓ ' + failed + ' LỖI / ' + passed + ' đạt'));
process.exit(failed === 0 ? 0 : 1);
