// Kiểm thử anim/render_env.js (mặt trời theo ngày giờ và vị trí, thuần). Chạy từ plugins/VGD_Render:
// node dev/test_render_env.cjs. Thêm --write-cases để sinh lại dev/render_env_cases.json (dữ liệu chung với Ruby)
// sau khi đổi giới hạn, rồi chạy lại cả hai test.
'use strict';
const fs = require('fs');
const path = require('path');
const E = require(path.join(__dirname, '..', 'runtime', 'vgd_render', 'anim', 'render_env.js'));
const casesFile = path.join(__dirname, 'render_env_cases.json');

const INPUTS = [
  null, {}, { sun: 'x' }, { sun: { follow: false } },
  { sun: { follow: false, month: 2, day: 31, hour: 7.3, intensity: 1.234 } },
  { sun: { follow: 0, month: 13, day: 0, hour: 25, intensity: -1 } },
  { sun: { month: 'a', day: null, hour: NaN, intensity: 2 } },
  { sun: { follow: false, month: 4, day: 31, hour: 23.9, intensity: 4.99 } },
  { sky: { mode: 'clear', rotation: 12.4, strength: 0.33, background: false }, fog: { on: true, distance: 123 } },
  { sky: { mode: 'hdri', hdri: 'iabc123', hdriName: 'Phòng khách', rotation: 400, strength: 9 }, fog: { on: 1, distance: 1 } },
  { sky: { mode: 'hdri', hdri: null, hdriName: 'x' } },
  { sky: { mode: 'sunset', hdri: 'BAD id', rotation: -5, strength: -1 }, fog: { on: true, distance: 99999 } },
  { sky: { mode: 'x', hdri: 'i9', hdriName: 'a'.repeat(100) } },
  { ao: { on: false, intensity: 0.33, radius: 9 }, bloom: { on: true, strength: 1.234, threshold: -1, radius: 0.5 } },
  { ao: { on: 0, intensity: 'x' }, bloom: { on: 1, strength: 99, radius: 2 } },
  { ssr: { on: true, opacity: 0.333, distance: 0, thickness: 1 }, smaa: { on: true } },
  { ssr: { on: 'yes', distance: 12.3 }, smaa: { on: 1 } },
  { dof: { on: true, focus: 0, blur: 0.123 }, vignette: { on: true, darkness: 9, offset: 0.77 } },
  { dof: { on: 1, focus: 1234 }, vignette: { on: 'x', offset: -1 } },
  { grade: { contrast: 0.33, saturation: -2, temperature: -0.5, sharpen: 0.77 } },
  { grade: { contrast: 'x', sharpen: -1, temperature: 5 } },
  { grade: { kelvin: 4012, tint: 0.33, highlights: -2, shadows: 0.5, temperature: 1 } },
  { grade: { kelvin: 'x', tint: 9, shadows: -0.37 } },
  { grade: { kelvin: 99999, highlights: 0.37, temperature: -1 } },
  { autoexp: { on: true }, flare: { on: true, strength: 1.234 }, chroma: { on: 1, strength: 99 } },
  { autoexp: { on: 'yes' }, flare: { on: 0, strength: -1 }, chroma: { on: true, strength: 2.53 } },
  { bounce: { on: false, strength: 1.234 } },
  { bounce: { on: 0, strength: 9 } }
];
if (process.argv.includes('--write-cases')) {
  const cases = INPUTS.map((input) => ({ input: input, expected: E.normalize(input) }));
  // Đổi "Nhiệt độ màu" cũ (-1..1, bước 0,05) sang độ K: đủ 41 giá trị, Ruby phải ra đúng như vậy.
  const legacy = [];
  for (let i = -20; i <= 20; i++) legacy.push({ temperature: i / 20, kelvin: E.normalize({ grade: { temperature: i / 20 } }).grade.kelvin });
  fs.writeFileSync(casesFile, JSON.stringify({ cases: cases, legacy: legacy }, null, 2) + '\n');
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

// --- Bộ dữ liệu chung với Ruby (dev/test_render_env.rb đọc cùng file)
check('bộ chung: đủ trường hợp', shared.cases.length === INPUTS.length);
shared.cases.forEach((c, i) => check('bộ chung #' + i + ': normalize khớp', same(E.normalize(c.input), c.expected)));

// --- normalize
const d = E.defaults();
check('mặc định: theo SketchUp, 21/6 lúc 15:00, độ sáng 1', same(d.sun, { follow: true, month: 6, day: 21, hour: 15, intensity: 1 }));
check('mặc định: bầu trời Phòng chụp như trước, không sương mù', same(d.sky, { mode: 'studio', hdri: null, hdriName: '', rotation: 0, strength: 1, background: true }) &&
  same(d.fog, { on: false, distance: 300 }));
const n = E.normalize({ sun: { follow: false, month: 2, day: 31, hour: 7.3, intensity: 1.234 } });
check('normalize: ngày quá số ngày của tháng về ngày cuối tháng', n.sun.day === 28);
check('normalize: giờ theo bước 15 phút, độ sáng theo bước 0,05', n.sun.hour === 7.25 && n.sun.intensity === 1.25);
check('normalize: ngoài khoảng thì kẹp lại', same(E.normalize({ sun: { month: 13, hour: 25, intensity: -1 } }).sun,
  { follow: true, month: 12, day: 21, hour: 24, intensity: 0 }));
check('normalize: không sửa bản gốc', (() => { const raw = { sun: { month: 2, day: 30 } }; E.normalize(raw); return raw.sun.day === 30; })());

// --- Bầu trời, sương mù
let sk = E.normalize({ sky: { mode: 'hdri', hdri: 'iabc', hdriName: 'Sân' } }).sky;
check('HDRI có mã ảnh: giữ chế độ và tên', sk.mode === 'hdri' && sk.hdri === 'iabc' && sk.hdriName === 'Sân');
sk = E.normalize({ sky: { mode: 'hdri' } }).sky;
check('HDRI thiếu ảnh: về Phòng chụp', sk.mode === 'studio' && sk.hdri === null);
check('mã ảnh sai bị bỏ, tên theo ảnh', E.normalize({ sky: { hdri: '../x', hdriName: 'y' } }).sky.hdriName === '');
check('xoay theo bước 1°, độ sáng bầu trời 0..3', E.normalize({ sky: { rotation: 45.6, strength: 7 } }).sky.rotation === 46 &&
  E.normalize({ sky: { strength: 7 } }).sky.strength === 3);
check('sương mù chỉ bật khi đúng true; tầm nhìn 5..5000 m', !E.normalize({ fog: { on: 1 } }).fog.on &&
  E.normalize({ fog: { on: true, distance: 2 } }).fog.distance === 5);
check('hậu kỳ mặc định tắt cả AO và bloom (vẽ như trước)', same(d.ao, { on: false, intensity: 0.8, radius: 0.5 }) &&
  same(d.bloom, { on: false, strength: 0.3, threshold: 0.85, radius: 0.4 }));
check('AO, bloom chỉ bật khi đúng true; kẹp giới hạn', !E.normalize({ ao: { on: 1 } }).ao.on &&
  E.normalize({ ao: { on: true } }).ao.on && !E.normalize({ bloom: { on: 1 } }).bloom.on &&
  E.normalize({ ao: { radius: 9 } }).ao.radius === 2 && E.normalize({ bloom: { strength: 1.234 } }).bloom.strength === 1.25);
check('SSR và khử răng cưa cao mặc định tắt, chỉ bật khi đúng true', same(d.ssr, { on: false, opacity: 0.5, distance: 10, thickness: 0.02 }) &&
  !d.smaa.on && !E.normalize({ ssr: { on: 1 }, smaa: { on: 'x' } }).ssr.on && E.normalize({ smaa: { on: true } }).smaa.on &&
  E.normalize({ ssr: { distance: 12.3 } }).ssr.distance === 12.5);
check('DOF và tối viền mặc định tắt, chỉ bật khi đúng true, kẹp giới hạn', same(d.dof, { on: false, focus: 5, blur: 0.3 }) &&
  same(d.vignette, { on: false, darkness: 0.6, offset: 1 }) && !E.normalize({ dof: { on: 1 } }).dof.on &&
  E.normalize({ vignette: { on: true } }).vignette.on && E.normalize({ dof: { focus: 0 } }).dof.focus === 0.2 &&
  E.normalize({ dof: { focus: 999 } }).dof.focus === 200);
check('ánh sáng hắt (beta.39) mặc định bật, cường độ 1; chỉ tắt khi đúng false; kẹp 0..2', same(d.bounce, { on: true, strength: 1 }) &&
  !E.normalize({ bounce: { on: false } }).bounce.on && E.normalize({ bounce: { on: 0 } }).bounce.on &&
  E.normalize({ bounce: { strength: 9 } }).bounce.strength === 2 && E.normalize({ bounce: { strength: 1.234 } }).bounce.strength === 1.25);
check('chỉnh màu mặc định (6500 K, còn lại 0), không chạy; khác mặc định thì chạy; kẹp giới hạn',
  same(d.grade, { contrast: 0, saturation: 0, highlights: 0, shadows: 0, kelvin: 6500, tint: 0, sharpen: 0 }) &&
  !E.gradeOn(d.grade) && E.gradeOn(E.normalize({ grade: { kelvin: 6000 } }).grade) && E.gradeOn(E.normalize({ grade: { shadows: 0.2 } }).grade) &&
  !E.gradeOn(null) && E.normalize({ grade: { saturation: -2 } }).grade.saturation === -1 &&
  E.normalize({ grade: { sharpen: 0.77 } }).grade.sharpen === 0.75 && E.normalize({ grade: { kelvin: 99999 } }).grade.kelvin === 12000 &&
  E.normalize({ grade: { kelvin: 1 } }).grade.kelvin === 2000 && E.normalize({ grade: { kelvin: 4012 } }).grade.kelvin === 4000);
check('tự phơi sáng, lóa ống kính, lệch màu viền (beta.54): mặc định tắt, chỉ bật khi đúng true, kẹp giới hạn',
  same(d.autoexp, { on: false }) && same(d.flare, { on: false, strength: 1 }) && same(d.chroma, { on: false, strength: 2.5 }) &&
  E.normalize({ autoexp: { on: true } }).autoexp.on && !E.normalize({ autoexp: { on: 1 } }).autoexp.on &&
  E.normalize({ flare: { on: true, strength: 9 } }).flare.strength === 2 && E.normalize({ chroma: { strength: 2.53 } }).chroma.strength === 2.5 &&
  E.normalize({ chroma: { strength: 99 } }).chroma.strength === 10);
// Cân bằng trắng (0.20.0-beta.53, như D5): độ K của ảnh, mặc định 6500 K là giữ nguyên; K cao hơn thì ảnh ấm hơn, thấp hơn thì
// lạnh hơn; Tint dương ngả hồng tím (bớt xanh lá), âm ngả xanh lá. Độ sáng chung giữ nguyên.
const luma = (c) => 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
const wb0 = E.whiteBalance(6500, 0);
const warm = E.whiteBalance(9000, 0);
const cool = E.whiteBalance(4500, 0);
const pink = E.whiteBalance(6500, 0.5);
check('cân bằng trắng 6500 K, Tint 0: không đổi màu', wb0.every((v) => near(v, 1, 1e-9)));
check('cân bằng trắng 9000 K: ấm (đỏ hơn xanh dương); 4500 K: lạnh', warm[0] > 1 && warm[2] < 1 && cool[2] > 1 && cool[0] < 1);
check('Tint dương: bớt xanh lá; âm: thêm xanh lá', pink[1] < pink[0] && pink[1] < pink[2] && E.whiteBalance(6500, -0.5)[1] > E.whiteBalance(6500, -0.5)[0]);
check('cân bằng trắng giữ độ sáng chung', [warm, cool, pink, E.whiteBalance(2000, 1), E.whiteBalance(12000, -1)].every((c) => near(luma(c), 1, 1e-9)));
// Model cũ (trước beta.53) lưu "Nhiệt độ màu" -1..1: đổi sang độ K có cùng tỉ lệ đỏ / xanh dương, tròn 50 K.
const legacy = (t) => E.normalize({ grade: { temperature: t } }).grade;
const ratio = (c) => c[0] / c[2];
check('model cũ: nhiệt độ 0 là 6500 K, không còn khóa temperature', legacy(0).kelvin === 6500 && !('temperature' in legacy(0.5)));
check('model cũ: nhiệt độ dương (ấm) ra K cao hơn, âm (lạnh) ra K thấp hơn, tròn 50 K', legacy(0.5).kelvin > 6500 && legacy(-0.5).kelvin < 6500 &&
  [-1, -0.5, 0.25, 1].every((t) => legacy(t).kelvin % 50 === 0));
check('model cũ: màu gần như cũ (tỉ lệ đỏ / xanh dương lệch dưới 2%)', [-1, -0.5, 0.5, 1].every((t) => {
  const g = legacy(t);
  return Math.abs(ratio(E.whiteBalance(g.kelvin, 0)) / ((1 + 0.12 * t) / (1 - 0.12 * t)) - 1) < 0.02;
}));
check('đã có kelvin thì bỏ qua temperature cũ', E.normalize({ grade: { kelvin: 5000, temperature: 1 } }).grade.kelvin === 5000);
check('đủ 5 bầu trời, có nhãn', E.SKY_MODES.length === 5 && E.SKY_MODES.every((m) => E.SKY_LABELS[m] && E.skyLook(m)));
check('Phòng chụp và HDRI không dùng bầu trời vật lý; Trời quang, Chiều tà, U ám có', !E.skyLook('studio').sky && !E.skyLook('hdri').sky &&
  ['clear', 'sunset', 'overcast'].every((m) => E.skyLook(m).sky && E.skyLook(m).sky.turbidity > 0));
check('U ám: nắng yếu, bóng mềm, không vẽ đĩa mặt trời', E.skyLook('overcast').sun < 0.3 && E.skyLook('overcast').shadowRadius > 5 &&
  E.skyLook('overcast').sky.showSunDisc === 0);
check('bầu trời lạ: như Phòng chụp', E.skyLook('x') === E.skyLook('studio'));
const sh = E.sunsetHour(21.03, 105.85, 7, 6, 21);
const shPos = E.solarPosition(21.03, 105.85, 7, 6, 21, sh);
check('giờ chiều tà Hà Nội 21/6: khoảng 18 giờ, mặt trời còn thấp trên chân trời', sh > 17 && sh < 19 && shPos.elevation >= 6 && shPos.elevation < 10);
check('giờ chiều tà nơi không lặn: 18 giờ', E.sunsetHour(80, 0, 0, 6, 21) === 18);

// --- Vị trí mặt trời (so với bảng NOAA, sai dưới 1°)
let p = E.solarPosition(39.74, -105.18, -7, 12, 21, 12);
check('Denver 21/12 trưa: cao khoảng 26,6°, hướng Nam', near(p.elevation, 26.6, 1) && near(p.azimuth, 180, 3));
p = E.solarPosition(0, 0, 0, 3, 20, 12);
check('xích đạo, xuân phân, trưa: gần đỉnh đầu', p.elevation > 86);
p = E.solarPosition(10.78, 106.7, 7, 6, 21, 6.5);
check('TP.HCM 21/6 lúc 6:30: vừa mọc, hướng Đông Bắc', p.elevation > 0 && p.elevation < 15 && p.azimuth > 50 && p.azimuth < 80);
p = E.solarPosition(21.03, 105.85, 7, 12, 21, 17.5);
check('Hà Nội 21/12 lúc 17:30: đã lặn', p.elevation < 0);
p = E.solarPosition(-33.87, 151.21, 10, 6, 21, 12);
check('Sydney 21/6 trưa: mặt trời ở hướng Bắc', p.azimuth < 20 || p.azimuth > 340);

// --- Hướng trong khung render (X = trục đỏ, -Z = trục xanh lá, Y lên)
let v = E.sunVector(0, 0, 0);
check('Bắc khi North 0 = trục xanh lá (-Z)', near(v[0], 0) && near(v[1], 0) && near(v[2], -1));
v = E.sunVector(0, 90, 0);
check('Đông khi North 0 = trục đỏ (+X)', near(v[0], 1) && near(v[2], 0));
v = E.sunVector(90, 123, 40);
check('đỉnh đầu = trục Y', near(v[1], 1));
v = E.sunVector(0, 0, 90);
check('North 90: Bắc nằm theo trục đỏ', near(v[0], 1) && near(v[2], 0));
const okTrip = [[10, 30, 0], [45, 200, 15], [70, 300, -30], [5, 95, 123]].every((c) => {
  const a = E.angles(E.sunVector(c[0], c[1], c[2]), c[2]);
  return near(a.elevation, c[0], 1e-6) && near(a.azimuth, c[1], 1e-6);
});
check('angles là phép ngược của sunVector', okTrip);

// --- Màu và độ sáng
const noon = E.sunLook(60, 1);
const low = E.sunLook(5, 1);
const night = E.sunLook(-10, 1);
check('trưa: nắng trắng, mạnh 2,5', noon.sun === 2.5 && noon.color[2] > 0.9 && noon.up);
check('sáng sớm: vàng cam, yếu hơn', low.color[2] < 0.6 && low.sun < noon.sun && low.sun > 0);
check('ban đêm: tắt mặt trời, ánh sáng nền yếu nhưng còn', !night.up && night.sun === 0 && night.ambient > 0 && night.ambient < noon.ambient);
check('độ sáng nhân cường độ nắng', E.sunLook(60, 2).sun === 5);

// --- Chữ
check('8 hướng', E.compass(0) === 'Bắc' && E.compass(90) === 'Đông' && E.compass(200) === 'Nam' && E.compass(350) === 'Bắc' && E.compass(-45) === 'Tây Bắc');
check('giờ ra chữ', E.hourText(15) === '15:00' && E.hourText(7.25) === '07:15' && E.hourText(0) === '00:00');
check('giờ gõ tay', E.parseHour('15:30') === 15.5 && E.parseHour('7,25') === 7.25 && E.parseHour('9') === 9 &&
  E.parseHour('8h') === 8 && isNaN(E.parseHour('abc')) && isNaN(E.parseHour('')));

// --- resolveSun
const geo = { lat: 21.03, lon: 105.85, tz: 7, north: 0 };
const skp = { month: 1, day: 2, hour: 9.5, direction: E.sunVector(30, 120, 0) };
let r = E.resolveSun({ sun: { follow: true } }, geo, skp);
check('Theo SketchUp: dùng hướng SketchUp tính, ngày giờ của SketchUp', r.follow && near(r.elevation, 30) && near(r.azimuth, 120) &&
  r.month === 1 && r.day === 2 && r.hour === 9.5);
r = E.resolveSun({ sun: { follow: true } }, geo, null);
check('Theo SketchUp nhưng chưa có dữ liệu: tự tính theo ngày giờ đặt', !r.follow && r.month === 6);
r = E.resolveSun({ sun: { follow: false, month: 12, day: 21, hour: 12 } }, geo, skp);
const ex = E.solarPosition(21.03, 105.85, 7, 12, 21, 12);
check('Tự chỉnh: tính theo vị trí model', !r.follow && near(r.elevation, ex.elevation) && near(r.vector[1], Math.sin(ex.elevation * Math.PI / 180)));
r = E.resolveSun(null, null, null);
check('thiếu hết dữ liệu: vẫn ra hướng hợp lệ', r.vector.every((x) => isFinite(x)));

console.log('\n' + pass + ' đạt, ' + fail.length + ' lỗi');
process.exit(fail.length ? 1 : 0);
