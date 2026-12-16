// Kiểm thử anim/render_lights.js (đèn của Render, thuần). Chạy từ plugins/VGD_Render: node dev/test_render_lights.cjs.
// Thêm --write-cases để sinh lại dev/render_lights_cases.json (dữ liệu chung với Ruby) sau khi đổi giới hạn, rồi chạy lại
// cả hai test.
'use strict';
const fs = require('fs');
const path = require('path');
const L = require(path.join(__dirname, '..', 'runtime', 'vgd_render', 'anim', 'render_lights.js'));
const casesFile = path.join(__dirname, 'render_lights_cases.json');

const INPUTS = [
  [null, 'point'], [{}, 'spot'], [{}, 'rect'], ['x', 'bad'],
  [{ type: 'rect', on: false, power: 1234.4, temperature: 2712, angle: 40 }, 'point'],
  [{ power: -5, temperature: 99999, angle: 200, softness: 1.234 }, 'spot'],
  [{ power: 'a', angle: NaN, softness: null, on: 0 }, 'spot'],
  [{ width: 0.01, height: 12.345, power: 20001, temperature: 1549 }, 'rect'],
  [{ width: 2.37, height: 0.6, on: true }, 'rect'],
  [{}, 'strip'], [{ length: 0.01, power: 2345, width: 3 }, 'strip'], [{ length: 33.333, on: false }, 'strip']
];
if (process.argv.includes('--write-cases')) {
  const cases = INPUTS.map(([input, type]) => ({ input: input, type: type, expected: L.normalize(input, type) }));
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

// --- Bộ dữ liệu chung với Ruby (dev/test_render_lights.rb đọc cùng file)
check('bộ chung: đủ trường hợp', shared.cases.length === INPUTS.length);
shared.cases.forEach((c, i) => check('bộ chung #' + i + ': normalize khớp', same(L.normalize(c.input, c.type), c.expected)));

// --- normalize
check('mặc định đèn điểm: bật, 800 lm, 4000 K, không có góc hay cỡ', same(L.defaults('point'), { type: 'point', on: true, power: 800, temperature: 4000 }));
check('mặc định đèn rọi: 600 lm, góc 60°, mềm 0,3', same(L.defaults('spot'), { type: 'spot', on: true, power: 600, temperature: 4000, angle: 60, softness: 0.3 }));
check('mặc định đèn mảng: 1500 lm, 1 × 0,2 m', same(L.defaults('rect'), { type: 'rect', on: true, power: 1500, temperature: 4000, width: 1, height: 0.2 }));
check('có đèn dải (như Strip Light của D5, 0.20.0-beta.29), thứ tự trên thanh: điểm, rọi, mảng, dải',
  same(L.TYPES, ['point', 'spot', 'rect', 'strip']) && L.LABELS.strip === 'Đèn dải');
check('mặc định đèn dải: 1000 lm, dài 1 m, không có rộng / cao', same(L.defaults('strip'), { type: 'strip', on: true, power: 1000, temperature: 4000, length: 1 }));
check('đèn dải: dài 0,1 đến 20 m, làm tròn 5 cm', L.normalize({ length: 0.01 }, 'strip').length === 0.1 &&
  L.normalize({ length: 33 }, 'strip').length === 20 && near(L.normalize({ length: 2.37 }, 'strip').length, 2.35));
check('loại theo bản đặt, không theo dữ liệu', L.normalize({ type: 'rect', width: 3 }, 'spot').type === 'spot' && L.normalize({ type: 'rect', width: 3 }, 'spot').width === undefined);
check('loại lạ: đèn điểm', L.normalize({}, 'x').type === 'point');
const s = L.normalize({ power: 1234.4, temperature: 2712, angle: 41.6, softness: 0.33, on: false }, 'spot');
check('làm tròn theo bước, tắt khi on = false', s.power === 1230 && s.temperature === 2700 && s.angle === 42 && near(s.softness, 0.35) && !s.on);

// --- Màu theo nhiệt độ màu
const warm = L.kelvinRgb(2700);
const day = L.kelvinRgb(6500);
const cool = L.kelvinRgb(10000);
check('2700 K: vàng cam (đỏ > lục > lam)', warm[0] === 1 && warm[1] > warm[2] && warm[2] < 0.7);
check('6500 K: gần trắng', day.every((v) => v > 0.9));
check('10000 K: xanh nhạt (lam > đỏ)', cool[2] === 1 && cool[0] < 0.9);
check('màu luôn trong 0..1', [1500, 4000, 12000, -5, 1e9].every((k) => L.kelvinRgb(k).every((v) => v >= 0 && v <= 1)));

// --- Độ mạnh cho three.js
check('đèn điểm: lm / 4π × hệ số', near(L.intensity(L.defaults('point')), 800 * L.LIGHT_SCALE / (4 * Math.PI)));
check('đèn rọi: lm / π × hệ số', near(L.intensity(L.defaults('spot')), 600 * L.LIGHT_SCALE / Math.PI));
check('đèn mảng: lm / (rộng × cao × π) × hệ số', near(L.intensity(L.defaults('rect')), 1500 * L.LIGHT_SCALE / (0.2 * Math.PI)));
check('đèn dải: lm / (dài × bề ngang dải × π) × hệ số; bề ngang cố định', L.STRIP_WIDTH > 0 && L.STRIP_WIDTH <= 0.05 &&
  near(L.intensity(L.defaults('strip')), 1000 * L.LIGHT_SCALE / (1 * L.STRIP_WIDTH * Math.PI)));
check('đèn tắt: 0', L.intensity(Object.assign(L.defaults('point'), { on: false })) === 0);
const cone = L.spotCone({ angle: 90, softness: 0.5 });
check('đèn rọi: nửa góc (radian), độ mềm', near(cone.angle, Math.PI / 4) && cone.penumbra === 0.5);
check('tên trong danh sách: đếm theo loại', same(L.names([{ type: 'spot' }, { type: 'point' }, { type: 'spot' }, { type: 'x' }]),
  ['Đèn rọi 1', 'Đèn điểm 1', 'Đèn rọi 2', 'Đèn điểm 2']));

console.log('\n' + pass + ' đạt, ' + fail.length + ' lỗi');
process.exit(fail.length ? 1 : 0);
