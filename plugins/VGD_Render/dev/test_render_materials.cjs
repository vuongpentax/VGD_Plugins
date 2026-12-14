// Kiểm thử anim/render_materials.js (thiết lập vật liệu của Render, thuần). Chạy từ plugins/VGD_Render:
// node dev/test_render_materials.cjs
'use strict';
const path = require('path');
const M = require(path.join(__dirname, '..', 'runtime', 'vgd_render', 'anim', 'render_materials.js'));
const shared = require(path.join(__dirname, 'render_material_cases.json'));

let pass = 0;
const fail = [];
function check(name, ok) {
  if (ok) { pass++; console.log('OK   ' + name); } else { fail.push(name); console.log('FAIL ' + name); }
}
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const near = (a, b) => Math.abs(a - b) < 1e-6;

// --- Bộ dữ liệu chung với Ruby (dev/test_render_materials.rb đọc cùng file)
shared.cases.forEach((c, i) => check('bộ chung #' + i + ': normalize khớp kết quả mong đợi', same(M.normalize(c.input), c.expected)));
check('bộ chung: normalizeMap bỏ khóa sai và mẫu sai', same(M.normalizeMap(shared.map.input), shared.map.expected) &&
  same(Object.keys(shared.map.expected), ['p101', 'n:abc_0020']));

// --- Mẫu
check('đủ 7 mẫu như D5, mỗi mẫu có nhãn tiếng Việt và thông số', M.TEMPLATE_IDS.length === 7 &&
  M.TEMPLATE_IDS.every((id) => M.TEMPLATES[id].label && M.TEMPLATES[id].fields.length >= 3));
check('mọi thông số của mẫu đều có định nghĩa và mặc định hợp lệ', M.TEMPLATE_IDS.every((id) => {
  const t = M.TEMPLATES[id];
  return t.fields.every((f) => M.FIELDS[f] && Object.prototype.hasOwnProperty.call(t.defaults, f)) && same(M.normalize({ template: id }), Object.assign({ template: id }, t.defaults));
}));
check('nhãn mẫu', M.label('glass') === 'Kính' && M.label('x') === '');

// --- create: đổi mẫu giữ màu, mẫu Chung lấy độ đục của SketchUp
const fresh = M.create('generic', { alpha: 0.35 });
check('create Chung: độ đục theo SketchUp', fresh.opacity === 0.35 && fresh.color === null);
const toMetal = M.create('metal', { alpha: 1 }, { template: 'generic', color: '#123456' });
check('create: đổi mẫu giữ màu đã chọn, lấy mặc định của mẫu mới', toMetal.color === '#123456' && toMetal.metalness === 1 && toMetal.roughness === 0.3);
check('create: mẫu sai trả null', M.create('x', {}) === null);

// --- set
const r1 = M.set(fresh, 'roughness', 0.2);
check('set: trả bản mới, không sửa bản cũ', r1.ok && r1.settings.roughness === 0.2 && fresh.roughness === 0.6);
check('set: ngoài khoảng bị từ chối', !M.set(fresh, 'roughness', 1.5).ok && !M.set(fresh, 'opacity', NaN).ok);
check('set: thông số không thuộc mẫu bị từ chối', !M.set(fresh, 'ior', 1.4).ok);
check('set: màu nhận #rrggbb và null', M.set(fresh, 'color', '#FF0000').settings.color === '#ff0000' &&
  M.set(r1.settings, 'color', null).settings.color === null && !M.set(fresh, 'color', 'đỏ').ok);
check('set: thiết lập sai thì từ chối', !M.set(null, 'roughness', 0.2).ok);

// --- linear
const lin = M.linear('#ffffff');
check('linear: trắng = 1, đen = 0, xám 50% ≈ 0,214', same(lin, [1, 1, 1]) && same(M.linear('#000000'), [0, 0, 0]) && near(M.linear('#808080')[0], 0.2158605));

// --- toThree
const base = { color: [0.5, 0.25, 0.125], opacity: 1 };
let t = M.toThree({ template: 'generic', opacity: 0.4 }, base);
check('toThree Chung: màu theo SketchUp (tuyến tính), trong suốt khi độ đục < 1', same(t.color, base.color) && t.transparent && !t.depthWrite && t.opacity === 0.4 && t.transmission === 0);
t = M.toThree({ template: 'generic', color: '#ffffff' }, base);
check('toThree Chung: màu chọn riêng thay màu SketchUp, đục thì ghi độ sâu', same(t.color, [1, 1, 1]) && !t.transparent && t.depthWrite);
t = M.toThree({ template: 'glass' }, base);
check('toThree Kính: trong (transmission 1), chiết suất 1,5, không dùng độ đục', t.transmission === 1 && t.ior === 1.5 && t.opacity === 1 && !t.transparent && same(t.color, [1, 1, 1]));
t = M.toThree({ template: 'water' }, base);
check('toThree Nước: chiết suất 1,33', t.ior === 1.33 && t.transmission === 0.9);
t = M.toThree({ template: 'metal' }, base);
check('toThree Kim loại: metalness 1', t.metalness === 1 && t.roughness === 0.3);
t = M.toThree({ template: 'fabric', sheenColor: '#000000' }, base);
check('toThree Vải: có ánh vải, màu ánh', t.sheen === 0.6 && same(t.sheenColor, [0, 0, 0]));
t = M.toThree({ template: 'emissive' }, base);
check('toThree Phát sáng: màu phát sáng theo màu vật liệu khi chưa chọn', same(t.emissive, base.color) && t.emissiveIntensity === 5);
t = M.toThree({ template: 'foliage', alphaCut: 0.3 }, base);
check('toThree Lá cây: cắt theo ngưỡng, không trong suốt kiểu hòa trộn', t.alphaTest === 0.3 && !t.transparent && t.depthWrite);
check('toThree: không có màu gốc thì trắng; thiết lập sai thì null', same(M.toThree({ template: 'metal' }, null).color, [1, 1, 1]) && M.toThree({ template: 'x' }, base) === null);

// --- materials (danh sách Ruby gửi)
const list = M.materials([
  { key: 'p1', name: 'Gỗ', color: '#AA8866', alpha: 1, texture: true },
  { key: 'p1', name: 'Trùng' },
  { key: 'có dấu', name: 'Sai' },
  { key: 'p2', name: '', color: 'x', alpha: 5 },
  null
]);
check('materials: bỏ khóa trùng / sai, tên trống có chữ thay, màu sai thành xám, alpha kẹp 0..1',
  list.length === 2 && list[0].texture === true && list[0].color === '#aa8866' && list[1].name === '(không tên)' &&
  list[1].color === '#cccccc' && list[1].alpha === 1 && list[1].texture === false);
check('materials: không phải mảng thì rỗng', same(M.materials(null), []));

// --- Ảnh PBR và trải ảnh (0.20.0-beta.8)
let d = M.detectSlots(['brick_diff_2k.jpg', 'brick_nor_dx_2k.jpg', 'brick_nor_gl_2k.jpg', 'brick_arm_2k.jpg', 'brick_rough_2k.jpg', 'brick_disp_2k.png']);
check('nhận ô theo tên (Poly Haven): màu, Normal GL (bỏ DX), nhám riêng giữ, ARM cho AO và kim loại, ảnh độ cao bỏ qua',
  same(d.slots, { color: 0, normal: 2, roughness: 4, ao: 3, metalness: 3 }) && d.normalDx === false && same(d.unknown.sort(), [1, 5]));
d = M.detectSlots(['Wood049_2K-JPG_Color.jpg', 'Wood049_2K-JPG_NormalDX.jpg', 'Wood049_2K-JPG_Roughness.jpg',
  'Wood049_2K-JPG_AmbientOcclusion.jpg', 'Wood049_2K-JPG_Metalness.jpg', 'Leaf_Opacity.png', 'glow_emissive.png']);
check('nhận ô theo tên (ambientCG): Normal DX đánh dấu DirectX, độ đục, phát sáng',
  same(d.slots, { color: 0, normal: 1, roughness: 2, ao: 3, metalness: 4, opacity: 5, emissive: 6 }) && d.normalDx === true && d.unknown.length === 0);
d = M.detectSlots(['Tile_BaseColor.png', 'Tile_Normal.png', 'Tile_Metallic.png', 'tile_n.png', 'anh.jpg', 'C:\\a\\x_ao.jpg']);
check('nhận ô theo tên: BaseColor, Normal, Metallic, đuôi _n, đường dẫn Windows; ảnh lạ và ảnh trùng ô vào danh sách bỏ qua',
  same(d.slots, { color: 0, normal: 1, metalness: 2, ao: 5 }) && same(d.unknown.sort(), [3, 4]));
let ms = M.create('generic', { alpha: 1 }, null);
let r = M.setMaps(ms, { color: 'i1', roughness: 'i2', metalness: 'i2', normal: 'i3' }, true);
check('setMaps: gán ảnh, mới gán ảnh nhám / kim loại thì thanh về 1, cờ DirectX theo ảnh Normal', r.ok && same(r.settings.maps, { color: 'i1', normal: 'i3', roughness: 'i2', metalness: 'i2' }) &&
  r.settings.roughness === 1 && r.settings.metalness === 1 && r.settings.normalDx === true);
let r2 = M.setMaps(M.set(r.settings, 'roughness', 0.5).settings, { color: 'i9' });
check('setMaps: thay ảnh khác ô không đổi thanh nhám đã chỉnh', r2.ok && r2.settings.roughness === 0.5 && r2.settings.maps.color === 'i9');
r2 = M.setMaps(r.settings, { normal: null });
check('setMaps: bỏ ảnh Normal thì bỏ cờ DirectX; bỏ hết ảnh thì không còn maps', r2.ok && !r2.settings.normalDx && !r2.settings.maps.normal &&
  !('maps' in M.setMaps(r2.settings, { color: null, roughness: null, metalness: null }).settings));
check('setMaps: ô lạ hoặc id sai bị từ chối', !M.setMaps(ms, { bump: 'i1' }).ok && !M.setMaps(ms, { color: 'x y' }).ok && !M.setMaps(null, { color: 'i1' }).ok);
r2 = M.set(ms, 'uvScale', 2);
check('set thông số chung (mẫu nào cũng có): lưu khi khác mặc định, về mặc định thì bỏ khỏi thiết lập',
  r2.ok && r2.settings.uvScale === 2 && !('uvScale' in M.set(r2.settings, 'uvScale', 1).settings) && !M.set(ms, 'boxSize', 5).ok &&
  M.set({ template: 'glass' }, 'uvRotate', 90).ok);
check('set normalDx: chỉ bật khi có ảnh Normal', !M.set(ms, 'normalDx', true).settings.normalDx && M.set(M.setMaps(ms, { normal: 'i3' }).settings, 'normalDx', true).settings.normalDx === true);
check('common: đủ mặc định', same(M.common(null), { uvScale: 1, uvRotate: 0, uvOffsetX: 0, uvOffsetY: 0, boxSize: 1000, normalScale: 1, maps: {}, normalDx: false }));
check('imageIds: id ảnh không trùng, theo thứ tự', same(M.imageIds({ a: r.settings, b: { template: 'glass', maps: { color: 'i1', ao: 'i0' } }, c: null }), ['i0', 'i1', 'i2', 'i3']));
let tr = M.uvTransform({ template: 'generic', uvScale: 2, uvRotate: 90, uvOffsetX: 0.5 }, true);
check('uvTransform có texture SketchUp: ảnh to gấp đôi = lặp 0,5; xoay 90 độ; dời', tr.repeat === 0.5 && near(tr.rotation, Math.PI / 2) && same(tr.offset, [0.5, 0]));
tr = M.uvTransform({ template: 'generic', boxSize: 500 }, false);
check('uvTransform không texture: tọa độ phẳng 1 ô = 1 m, cỡ ô 500 mm thì lặp 2', tr.repeat === 2);
t = M.toThree(r.settings, base);
check('toThree có ảnh màu: màu "Theo SketchUp" thành trắng (không nhuộm ảnh); Normal DirectX đảo kênh xanh lá',
  same(t.color, [1, 1, 1]) && same(t.normalScale, [1, -1]));
t = M.toThree(M.setMaps({ template: 'generic' }, { emissive: 'i5', opacity: 'i6' }).settings, base);
check('toThree ảnh phát sáng và ảnh độ đục: bật màu phát sáng, vẽ trong suốt', same(t.emissive, [1, 1, 1]) && t.transparent && !t.depthWrite);
t = M.toThree(M.setMaps({ template: 'foliage' }, { opacity: 'i6' }).settings, base);
check('toThree Lá cây có ảnh độ đục: vẫn cắt theo ngưỡng, không hòa trộn', !t.transparent && t.alphaTest === 0.5);

console.log('\n' + pass + ' đạt, ' + fail.length + ' lỗi');
process.exit(fail.length ? 1 : 0);
