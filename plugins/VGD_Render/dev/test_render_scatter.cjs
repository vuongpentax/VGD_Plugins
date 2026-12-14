// Kiểm thử anim/render_scatter.js (rải mô hình trên vùng, thuần). Chạy từ plugins/VGD_Render: node dev/test_render_scatter.cjs.
// Thêm --write-cases để sinh lại dev/render_scatter_cases.json (dữ liệu chung với Ruby) sau khi đổi giới hạn, rồi chạy
// lại cả hai test.
'use strict';
const fs = require('fs');
const path = require('path');
const S = require(path.join(__dirname, '..', 'runtime', 'vgd_render', 'anim', 'render_scatter.js'));
const casesFile = path.join(__dirname, 'render_scatter_cases.json');

const tree = { id: 'cay_a', name: 'Cây A', size: [1.2, 3.5, 1.1] };
const INPUTS = [
  null, {}, 'x',
  { items: [tree], density: 3.33, scaleMin: 50, scaleMax: 150, rotate: false, seed: 42 },
  { items: [tree, tree, { id: 'da', size: [0.3, 0.2, 0.3] }, { id: '../x', size: [1, 1, 1] }, { id: 'bad', size: [0, 1, 1] }, { id: 'x2', size: [1, 1] }],
    density: 0, scaleMin: 400, scaleMax: 10, seed: 0.4 },
  { items: [{ id: 'co', name: '  Cỏ  ', size: [0.123456, 0.4, 2000] }, { id: 'co2', name: 5, size: [0.1, 0.2, 0.3] }], density: 'a', scaleMin: NaN, seed: 123456 },
  { items: [1, 2, 3, 4, 5, 6, 7].map((i) => ({ id: 'm' + i, size: [i, i, i] })), density: 25, scaleMax: 77, rotate: 0 }
];
if (process.argv.includes('--write-cases')) {
  const cases = INPUTS.map((input) => ({ input: input, expected: S.normalize(input) }));
  fs.writeFileSync(casesFile, JSON.stringify({ cases: cases }, null, 2) + '\n');
  console.log('Đã ghi ' + casesFile);
}
const shared = JSON.parse(fs.readFileSync(casesFile, 'utf8'));

let pass = 0;
const fail = [];
function check(name, ok) {
  if (ok) { pass++; console.log('OK   ' + name); } else { fail.push(name); console.log('FAIL ' + name); }
}
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const near = (a, b, tol) => Math.abs(a - b) < (tol || 1e-6);

// --- Bộ dữ liệu chung với Ruby (dev/test_render_scatter.rb đọc cùng file)
check('bộ chung: đủ trường hợp', shared.cases.length === INPUTS.length);
shared.cases.forEach((c, i) => check('bộ chung #' + i + ': normalize khớp', same(S.normalize(c.input), c.expected)));

// --- normalize
check('mặc định: chưa có mô hình, 2 cái / m², cỡ 80–120 %, xoay, kiểu 1',
      same(S.defaults(), { items: [], rotate: true, density: 2, scaleMin: 80, scaleMax: 120, seed: 1 }));
let n = S.normalize(INPUTS[4]);
check('mô hình: bỏ trùng, mã lạ, cỡ sai; tên trống lấy mã', same(n.items.map((i) => i.id), ['cay_a', 'da']) && n.items[1].name === 'da');
check('kẹp: mật độ 0 thành 0,05; cỡ lớn nhất nhỏ hơn nhỏ nhất thì bằng nhỏ nhất; kiểu làm tròn',
      n.density === 0.05 && n.scaleMin === 300 && n.scaleMax === 300 && n.seed === 1);
n = S.normalize(INPUTS[5]);
check('cỡ quá 1000 bỏ; tên không phải chữ lấy mã', same(n.items.map((i) => [i.id, i.name]), [['co2', 'co2']]));
check('tên cắt khoảng trắng', S.normalize({ items: [{ id: 'co', name: '  Cỏ  ', size: [1, 1, 1] }] }).items[0].name === 'Cỏ');
check('tối đa 6 loại, mật độ tối đa 20, rotate 0 vẫn là xoay (chỉ false mới tắt)', S.normalize(INPUTS[6]).items.length === 6 &&
      S.normalize(INPUTS[6]).density === 20 && S.normalize(INPUTS[6]).rotate === true && S.normalize(INPUTS[6]).scaleMax === 80);

// --- sample
// Mặt 10 × 2 m nằm ngang (hai tam giác, một ngửa một úp) + mặt đứng 10 × 3 m (không rải).
const flat = [0, 0, 0, 10, 0, 0, 10, 0, 2, 0, 0, 0, 0, 0, 2, 10, 0, 2];
const wall = [0, 0, 0, 0, 3, 0, 10, 3, 0, 0, 0, 0, 10, 3, 0, 10, 0, 0];
const settings = { items: [tree, { id: 'da', size: [0.3, 0.2, 0.3] }], density: 2.5, seed: 7 };
const r = S.sample(new Float32Array(flat.concat(wall)), settings);
check('diện tích chỉ tính mặt nằm ngang (ngửa và úp): 20 m²', near(r.area, 20, 1e-4));
check('số mô hình = diện tích × mật độ: 50', r.wanted === 50 && r.points.length === 50);
check('mọi điểm nằm trên mặt ngang trong vùng', r.points.every((p) => near(p.y, 0) && p.x >= -1e-6 && p.x <= 10 + 1e-6 && p.z >= -1e-6 && p.z <= 2 + 1e-6));
check('cỡ trong 80–120 %, góc xoay trong 0–2π, cả hai loại đều có', r.points.every((p) => p.scale >= 0.8 && p.scale <= 1.2 && p.rotation >= 0 && p.rotation < Math.PI * 2) &&
      new Set(r.points.map((p) => p.item)).size === 2);
check('rải đều hai nửa (mỗi nửa 15–35 điểm)', (() => { const left = r.points.filter((p) => p.x < 5).length; return left >= 15 && left <= 35; })());
const again = S.sample(flat.concat(wall), settings);
check('cùng kiểu rải: đúng chỗ cũ (mảng thường hay Float32Array như nhau)', same(again.points.map((p) => [p.x, p.z].map((v) => v.toFixed(4))), r.points.map((p) => [p.x, p.z].map((v) => v.toFixed(4)))));
const other = S.sample(flat, Object.assign({}, settings, { seed: 8 }));
check('đổi kiểu rải: chỗ khác', other.points.length === 50 && !near(other.points[0].x, r.points[0].x));
const still = S.sample(flat, Object.assign({}, settings, { rotate: false }));
check('tắt xoay: góc 0, chỗ giữ nguyên', still.points.every((p) => p.rotation === 0) && near(still.points[3].x, r.points[3].x) && near(still.points[3].z, r.points[3].z));
check('chưa có mô hình: không rải, vẫn báo diện tích', (() => { const e = S.sample(flat, { density: 5 }); return e.points.length === 0 && e.wanted === 0 && near(e.area, 20, 1e-4); })());
const big = S.sample([0, 0, 0, 1000, 0, 0, 1000, 0, 1000], { items: [tree], density: 20 });
check('giới hạn ' + S.MAX_POINTS + ' mô hình một vùng (báo số theo mật độ)', big.points.length === S.MAX_POINTS && big.wanted === 10000000);
check('không có tam giác / dữ liệu sai: rỗng', S.sample(null, settings).points.length === 0 && S.sample([1, 2], settings).area === 0);
check('nghiêng 45°: vẫn rải; dốc 70°: không', near(S.sample([0, 0, 0, 1, 1, 0, 0, 0, 1], settings).area, Math.SQRT2 / 2, 1e-6) &&
      S.sample([0, 0, 0, 0.3, 1, 0, 0, 0, 1], settings).area === 0);
check('tên vùng theo thứ tự', same(S.names([{}, {}]), ['Vùng rải 1', 'Vùng rải 2']));

console.log('\n' + pass + ' đạt, ' + fail.length + ' lỗi');
process.exit(fail.length ? 1 : 0);
