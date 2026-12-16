// Môi trường của chế độ Render (giai đoạn 3 kế hoạch VGD Render, như Environment của D5). Thuần: không DOM, không
// three.js. Mặt trời theo ngày, giờ và vị trí địa lý của model (Geo-location của SketchUp); bầu trời dựng sẵn hoặc ảnh
// HDRI (từ 0.20.0-beta.13), sương mù.
// Thiết lập lưu trong model (core/render_env.rb, cùng giới hạn); dev/render_env_cases.json là dữ liệu chung cho test hai
// bên, sinh từ normalize ở đây: đổi giới hạn thì sinh lại (node dev/test_render_env.cjs --write-cases).
// Kiểm thử: node dev/test_render_env.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderEnv = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // Thông số mặt trời: [nhỏ nhất, lớn nhất, bước, mặc định]. follow = theo giờ đổ bóng của SketchUp (Shadows).
  var SUN = {
    month: [1, 12, 1, 6],
    day: [1, 31, 1, 21],
    hour: [0, 24, 0.25, 15],
    intensity: [0, 5, 0.05, 1]
  };
  // Bầu trời: chế độ và thông số [nhỏ nhất, lớn nhất, bước, mặc định]. rotation xoay ảnh HDRI (độ), strength độ sáng
  // của bầu trời (ánh sáng và phản chiếu nó đem lại), background: hiện bầu trời làm nền (tắt = nền màu trơn).
  var SKY_MODES = ['studio', 'clear', 'sunset', 'overcast', 'hdri'];
  var SKY_LABELS = { studio: 'Phòng chụp', clear: 'Trời quang', sunset: 'Chiều tà', overcast: 'U ám', hdri: 'Ảnh HDRI' };
  var SKY = { rotation: [0, 360, 1, 0], strength: [0, 3, 0.05, 1] };
  // Sương mù: tầm nhìn (m), quá tầm này vật gần như chìm hẳn trong sương.
  var FOG = { distance: [5, 5000, 5, 300] };
  // Hậu kỳ (giai đoạn 4, từ 0.20.0-beta.16). AO: che khuất môi trường (góc, khe tối hơn), intensity = độ đậm, radius = tầm
  // dò (m). Bloom: vùng sáng hơn ngưỡng tỏa ra xung quanh.
  var AO = { intensity: [0, 1, 0.05, 0.8], radius: [0.05, 2, 0.05, 0.5] };
  var BLOOM = { strength: [0, 3, 0.05, 0.3], threshold: [0, 2, 0.05, 0.85], radius: [0, 1, 0.05, 0.4] };
  // Phản chiếu màn hình (SSR, từ 0.20.0-beta.17): chỉ mặt bóng phản chiếu thứ đang thấy trên màn hình. opacity = độ rõ,
  // distance = tầm phản chiếu (m), thickness = độ dày coi như vật chắn (m). smaa: khử răng cưa cao (thêm SMAA sau cùng).
  var SSR = { opacity: [0, 1, 0.05, 0.5], distance: [0.5, 50, 0.5, 10], thickness: [0.005, 0.5, 0.005, 0.02] };
  // Ánh sáng hắt trong phòng (từ 0.20.0-beta.39, chỉ mức Cao): ảnh chụp tại máy ảnh làm ánh sáng môi trường. strength = cường độ.
  // Mặc định bật (không tốn thêm: dùng lại ảnh chụp của phản chiếu).
  var BOUNCE = { strength: [0, 2, 0.05, 1] };
  // Độ sâu trường ảnh (DOF, từ 0.20.0-beta.18): focus = khoảng lấy nét (m) theo hướng nhìn, blur = độ nhòe 0..1.
  // Tối viền (vignette): darkness = độ tối ở góc, offset = vùng tối lan vào (lớn: lan sâu hơn).
  var DOF = { focus: [0.2, 200, 0.1, 5], blur: [0, 1, 0.05, 0.3] };
  var VIGNETTE = { darkness: [0, 1.5, 0.05, 0.6], offset: [0.5, 2, 0.05, 1] };
  // Theo D5 2.9 (từ 0.20.0-beta.54), mặc định tắt: autoexp = tự phơi sáng (chỉ bật / tắt); flare = lóa ống kính khi thấy mặt
  // trời (strength = độ mạnh); chroma = lệch màu viền ở mép ảnh (strength = độ lệch, như số của D5).
  var FLARE = { strength: [0, 2, 0.05, 1] };
  var CHROMA = { strength: [0, 10, 0.1, 2.5] };
  // Chỉnh màu (từ 0.20.0-beta.19, theo D5 2.9 từ 0.20.0-beta.53): mặc định là không đổi. highlights / shadows: vùng sáng /
  // vùng tối (âm vùng sáng: kéo lại chi tiết chỗ cháy sáng; dương vùng tối: tối sâu hơn, âm: tối nhạt ra); kelvin: cân bằng
  // trắng (K, 6500 là giữ nguyên, cao hơn thì ấm hơn), tint: dương ngả hồng tím, âm ngả xanh lá; sharpen: độ nét thêm.
  // Không có công tắc: có thông số khác mặc định là chạy (gradeOn). Model cũ lưu temperature (-1..1): đổi sang kelvin (legacyKelvin).
  var GRADE = { contrast: [-1, 1, 0.05, 0], saturation: [-1, 1, 0.05, 0], highlights: [-1, 1, 0.05, 0], shadows: [-1, 1, 0.05, 0],
    kelvin: [2000, 12000, 50, 6500], tint: [-1, 1, 0.05, 0], sharpen: [0, 1, 0.05, 0] };
  var IMAGE_ID = /^i[a-z0-9]{1,24}$/;
  var DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  var DEG = Math.PI / 180;

  function round(value, step) {
    return Math.round(value / step) * step;
  }

  function clampField(range, value) {
    if (typeof value !== 'number' || !isFinite(value)) return range[3];
    var v = Math.min(range[1], Math.max(range[0], value));
    return Math.round(round(v - range[0], range[2]) * 1e6) / 1e6 + range[0];
  }

  function defaults() {
    return {
      sun: { follow: true, month: SUN.month[3], day: SUN.day[3], hour: SUN.hour[3], intensity: SUN.intensity[3] },
      sky: { mode: 'studio', hdri: null, hdriName: '', rotation: SKY.rotation[3], strength: SKY.strength[3], background: true },
      fog: { on: false, distance: FOG.distance[3] },
      ao: { on: false, intensity: AO.intensity[3], radius: AO.radius[3] },
      bloom: { on: false, strength: BLOOM.strength[3], threshold: BLOOM.threshold[3], radius: BLOOM.radius[3] },
      ssr: { on: false, opacity: SSR.opacity[3], distance: SSR.distance[3], thickness: SSR.thickness[3] },
      smaa: { on: false },
      bounce: { on: true, strength: BOUNCE.strength[3] },
      dof: { on: false, focus: DOF.focus[3], blur: DOF.blur[3] },
      vignette: { on: false, darkness: VIGNETTE.darkness[3], offset: VIGNETTE.offset[3] },
      grade: fieldDefaults(GRADE),
      autoexp: { on: false },
      flare: { on: false, strength: FLARE.strength[3] },
      chroma: { on: false, strength: CHROMA.strength[3] }
    };
  }

  function fieldDefaults(fields) {
    var out = {};
    Object.keys(fields).forEach(function (key) { out[key] = fields[key][3]; });
    return out;
  }

  function part(raw, key) {
    return raw && typeof raw === 'object' && raw[key] && typeof raw[key] === 'object' ? raw[key] : {};
  }

  // Thiết lập hợp lệ từ dữ liệu bất kỳ (giá trị sai về mặc định, ngày quá số ngày của tháng thì về ngày cuối tháng).
  function normalize(raw) {
    var out = defaults();
    var sun = part(raw, 'sun');
    out.sun.follow = sun.follow !== false;
    Object.keys(SUN).forEach(function (key) { out.sun[key] = clampField(SUN[key], sun[key]); });
    out.sun.day = Math.min(out.sun.day, DAYS[out.sun.month - 1]);
    var sky = part(raw, 'sky');
    out.sky.hdri = typeof sky.hdri === 'string' && IMAGE_ID.test(sky.hdri) ? sky.hdri : null;
    out.sky.hdriName = out.sky.hdri && typeof sky.hdriName === 'string' ? sky.hdriName.slice(0, 80) : '';
    out.sky.mode = SKY_MODES.indexOf(sky.mode) >= 0 && (sky.mode !== 'hdri' || out.sky.hdri) ? sky.mode : 'studio';
    Object.keys(SKY).forEach(function (key) { out.sky[key] = clampField(SKY[key], sky[key]); });
    out.sky.background = sky.background !== false;
    var fog = part(raw, 'fog');
    out.fog.on = fog.on === true;
    out.fog.distance = clampField(FOG.distance, fog.distance);
    var ao = part(raw, 'ao');
    out.ao.on = ao.on === true;
    Object.keys(AO).forEach(function (key) { out.ao[key] = clampField(AO[key], ao[key]); });
    var bloom = part(raw, 'bloom');
    out.bloom.on = bloom.on === true;
    Object.keys(BLOOM).forEach(function (key) { out.bloom[key] = clampField(BLOOM[key], bloom[key]); });
    var ssr = part(raw, 'ssr');
    out.ssr.on = ssr.on === true;
    Object.keys(SSR).forEach(function (key) { out.ssr[key] = clampField(SSR[key], ssr[key]); });
    out.smaa.on = part(raw, 'smaa').on === true;
    var bounce = part(raw, 'bounce');
    out.bounce.on = bounce.on !== false;
    out.bounce.strength = clampField(BOUNCE.strength, bounce.strength);
    var dof = part(raw, 'dof');
    out.dof.on = dof.on === true;
    Object.keys(DOF).forEach(function (key) { out.dof[key] = clampField(DOF[key], dof[key]); });
    var vignette = part(raw, 'vignette');
    out.vignette.on = vignette.on === true;
    Object.keys(VIGNETTE).forEach(function (key) { out.vignette[key] = clampField(VIGNETTE[key], vignette[key]); });
    out.autoexp.on = part(raw, 'autoexp').on === true;
    [['flare', FLARE], ['chroma', CHROMA]].forEach(function (pair) {
      var values = part(raw, pair[0]);
      out[pair[0]].on = values.on === true;
      out[pair[0]].strength = clampField(pair[1].strength, values.strength);
    });
    var grade = part(raw, 'grade');
    Object.keys(GRADE).forEach(function (key) { out.grade[key] = clampField(GRADE[key], grade[key]); });
    if (typeof grade.kelvin !== 'number' && typeof grade.temperature === 'number' && isFinite(grade.temperature)) {
      out.grade.kelvin = clampField(GRADE.kelvin, legacyKelvin(clampField([-1, 1, 0.05, 0], grade.temperature)));
    }
    return out;
  }

  function dayOfYear(month, day) {
    var n = day;
    for (var m = 1; m < month; m++) n += DAYS[m - 1];
    return n;
  }

  // Vị trí mặt trời (công thức của NOAA, sai khoảng 0,5°): độ cao (độ, âm = dưới chân trời) và phương vị (độ, tính từ
  // hướng Bắc theo chiều kim đồng hồ). lat / lon theo độ (Đông dương), tz giờ lệch so với UTC, hour giờ đồng hồ tại chỗ.
  function solarPosition(lat, lon, tz, month, day, hour) {
    var gamma = 2 * Math.PI / 365 * (dayOfYear(month, day) - 1 + (hour - 12) / 24);
    var eqtime = 229.18 * (0.000075 + 0.001868 * Math.cos(gamma) - 0.032077 * Math.sin(gamma) -
      0.014615 * Math.cos(2 * gamma) - 0.040849 * Math.sin(2 * gamma));
    var decl = 0.006918 - 0.399912 * Math.cos(gamma) + 0.070257 * Math.sin(gamma) - 0.006758 * Math.cos(2 * gamma) +
      0.000907 * Math.sin(2 * gamma) - 0.002697 * Math.cos(3 * gamma) + 0.00148 * Math.sin(3 * gamma);
    var solarMinutes = hour * 60 + eqtime + 4 * lon - 60 * tz;
    var ha = (solarMinutes / 4 - 180) * DEG;
    var phi = lat * DEG;
    var cosZen = Math.sin(phi) * Math.sin(decl) + Math.cos(phi) * Math.cos(decl) * Math.cos(ha);
    var elevation = 90 - Math.acos(Math.max(-1, Math.min(1, cosZen))) / DEG;
    var azimuth = Math.atan2(Math.sin(ha), Math.cos(ha) * Math.sin(phi) - Math.tan(decl) * Math.cos(phi)) / DEG + 180;
    return { elevation: elevation, azimuth: ((azimuth % 360) + 360) % 360 };
  }

  // Hướng tới mặt trời trong hệ của khung render (Y lên; trục X, -Z của khung = trục đỏ, xanh lá của SketchUp).
  // north: góc hướng Bắc của SketchUp (độ, lệch khỏi trục xanh lá theo chiều kim đồng hồ nhìn từ trên xuống).
  function sunVector(elevation, azimuth, north) {
    var a = (north || 0) * DEG;
    var az = azimuth * DEG;
    var el = elevation * DEG;
    var flat = Math.cos(el);
    // Hệ SketchUp: Bắc = (sin a, cos a), Đông = (cos a, -sin a).
    var x = flat * (Math.cos(az) * Math.sin(a) + Math.sin(az) * Math.cos(a));
    var y = flat * (Math.cos(az) * Math.cos(a) - Math.sin(az) * Math.sin(a));
    return [x, Math.sin(el), -y];
  }

  // Ngược lại: hướng tới mặt trời (khung render) ra độ cao và phương vị.
  function angles(vector, north) {
    var len = Math.sqrt(vector[0] * vector[0] + vector[1] * vector[1] + vector[2] * vector[2]) || 1;
    var x = vector[0] / len;
    var y = -vector[2] / len;
    var a = (north || 0) * DEG;
    var n = x * Math.sin(a) + y * Math.cos(a);
    var e = x * Math.cos(a) - y * Math.sin(a);
    var az = Math.atan2(e, n) / DEG;
    return { elevation: Math.asin(Math.max(-1, Math.min(1, vector[1] / len))) / DEG, azimuth: ((az % 360) + 360) % 360 };
  }

  function mix(a, b, t) {
    return a + (b - a) * t;
  }

  function clamp01(t) {
    return Math.max(0, Math.min(1, t));
  }

  // Ánh sáng theo độ cao mặt trời: thấp thì vàng cam và yếu, cao thì trắng; dưới chân trời thì tắt, ánh sáng nền còn ít.
  // Trả: color [r, g, b] 0..1 (sRGB), sun (cường độ đèn mặt trời), ambient (ánh sáng nền), env (độ phản chiếu môi trường).
  function sunLook(elevation, intensity) {
    var mult = typeof intensity === 'number' && isFinite(intensity) ? intensity : 1;
    var warm = clamp01(elevation / 30);
    var up = clamp01((elevation + 2) / 10);
    var day = clamp01((elevation + 8) / 20);
    return {
      color: [1, mix(0.62, 0.98, warm), mix(0.38, 0.94, warm)],
      sun: Math.round(2.5 * mult * up * up * (3 - 2 * up) * 1e4) / 1e4,
      ambient: Math.round(0.8 * mix(0.12, 1, day) * 1e4) / 1e4,
      env: Math.round(0.5 * mix(0.15, 1, day) * 1e4) / 1e4,
      up: elevation > -2
    };
  }

  // Cách mỗi bầu trời đổi ánh sáng: sky = thông số của bầu trời vật lý (Sky của three.js; null = không dùng), sun / ambient /
  // env nhân độ mạnh của nắng, ánh sáng nền, phản chiếu; shadowRadius độ nhòe của bóng (trời u ám bóng mềm).
  var SKY_LOOKS = {
    studio: { sky: null, sun: 1, ambient: 1, env: 1, shadowRadius: 2 },
    clear: { sky: { turbidity: 2, rayleigh: 1, mieCoefficient: 0.005, mieDirectionalG: 0.8, cloudCoverage: 0.15, cloudDensity: 0.4, showSunDisc: 1 },
      sun: 1, ambient: 0.7, env: 1, shadowRadius: 2 },
    sunset: { sky: { turbidity: 8, rayleigh: 2.5, mieCoefficient: 0.01, mieDirectionalG: 0.85, cloudCoverage: 0.3, cloudDensity: 0.5, showSunDisc: 1 },
      sun: 1, ambient: 0.7, env: 1, shadowRadius: 3 },
    overcast: { sky: { turbidity: 12, rayleigh: 0.6, mieCoefficient: 0.02, mieDirectionalG: 0.6, cloudCoverage: 0.95, cloudDensity: 0.9, showSunDisc: 0 },
      sun: 0.15, ambient: 1.3, env: 1.2, shadowRadius: 10 },
    hdri: { sky: null, sun: 1, ambient: 0.35, env: 1, shadowRadius: 2 }
  };
  function skyLook(mode) {
    return SKY_LOOKS[mode] || SKY_LOOKS.studio;
  }

  // Giờ mặt trời còn cao khoảng 6° buổi chiều (cho bầu trời Chiều tà), theo bước 15 phút; không lặn trong ngày thì 18 giờ.
  function sunsetHour(lat, lon, tz, month, day) {
    for (var h = 12; h <= 23.75; h += 0.25) {
      if (solarPosition(lat, lon, tz, month, day, h).elevation < 6) return Math.max(12, h - 0.25);
    }
    return 18;
  }

  // Hướng gần nhất trong 8 hướng (tiếng Việt).
  var COMPASS = ['Bắc', 'Đông Bắc', 'Đông', 'Đông Nam', 'Nam', 'Tây Nam', 'Tây', 'Tây Bắc'];
  function compass(azimuth) {
    return COMPASS[Math.round((((azimuth % 360) + 360) % 360) / 45) % 8];
  }

  function hourText(hour) {
    var minutes = Math.round(hour * 60);
    var h = Math.floor(minutes / 60);
    var m = minutes % 60;
    return (h < 10 ? '0' : '') + h + ':' + (m < 10 ? '0' : '') + m;
  }

  // Giờ gõ tay: "15:30", "15,5", "15.5" hoặc "15" ra số giờ (15.5); sai thì NaN.
  function parseHour(text) {
    var t = String(text).trim();
    var m = /^(\d{1,2})\s*[:hH]\s*(\d{1,2})?$/.exec(t);
    if (m) return Number(m[1]) + (m[2] ? Number(m[2]) / 60 : 0);
    return /^\d+([.,]\d+)?$/.test(t) ? Number(t.replace(',', '.')) : NaN;
  }

  // Mặt trời đang dùng: theo SketchUp (hướng SketchUp tính sẵn, ngày giờ để hiển thị) hoặc tự tính theo ngày giờ đặt.
  // geo: {lat, lon, tz, north}; sketchup: {month, day, hour, direction [x, y, z] khung render} hoặc null.
  function resolveSun(settings, geo, sketchup) {
    var s = normalize(settings).sun;
    var g = geo || {};
    var north = typeof g.north === 'number' ? g.north : 0;
    if (s.follow && sketchup && Array.isArray(sketchup.direction)) {
      var a = angles(sketchup.direction, north);
      return { follow: true, month: sketchup.month, day: sketchup.day, hour: sketchup.hour, elevation: a.elevation,
        azimuth: a.azimuth, vector: sunVector(a.elevation, a.azimuth, north) };
    }
    var pos = solarPosition(num(g.lat, 0), num(g.lon, 0), num(g.tz, 0), s.month, s.day, s.hour);
    return { follow: false, month: s.month, day: s.day, hour: s.hour, elevation: pos.elevation, azimuth: pos.azimuth,
      vector: sunVector(pos.elevation, pos.azimuth, north) };
  }

  function num(value, fallback) {
    return typeof value === 'number' && isFinite(value) ? value : fallback;
  }

  // Chỉnh màu có làm gì không (mọi thông số bằng mặc định thì bỏ qua lượt này).
  function gradeOn(grade) {
    return !!grade && Object.keys(GRADE).some(function (key) { return grade[key] !== GRADE[key][3]; });
  }

  // Màu của nhiệt độ màu K (0..255, chưa làm tròn), xấp xỉ của Tanner Helland như VGDRenderLights.kelvinRgb.
  function kelvinRgb(kelvin) {
    var t = kelvin / 100;
    var r = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
    var g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
    var b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
    return [r, g, b].map(function (v) { return Math.min(255, Math.max(1, v)); });
  }

  // Hệ số nhân R, G, B của cân bằng trắng (như máy ảnh): ảnh chụp dưới đèn kelvin thì bù về trắng 6500 K, nên K cao
  // hơn 6500 làm ảnh ấm hơn, thấp hơn làm ảnh lạnh hơn. Tint dương bớt xanh lá (ngả hồng tím). Chia theo độ sáng để
  // không đổi độ sáng chung. 6500 K, Tint 0 là [1, 1, 1].
  function whiteBalance(kelvin, tint) {
    var ref = kelvinRgb(6500);
    var cur = kelvinRgb(Math.min(GRADE.kelvin[1], Math.max(GRADE.kelvin[0], num(kelvin, 6500))));
    var m = [ref[0] / cur[0], ref[1] / cur[1], ref[2] / cur[2]];
    m[1] *= 1 - 0.15 * Math.min(1, Math.max(-1, num(tint, 0)));
    var luma = 0.2126 * m[0] + 0.7152 * m[1] + 0.0722 * m[2];
    return m.map(function (v) { return v / luma; });
  }

  // Độ K có cùng tỉ lệ đỏ / xanh dương với "Nhiệt độ màu" cũ (trước 0.20.0-beta.53: nhân R với 1 + 0,12t, B với 1 - 0,12t).
  // Chia đôi 40 lần trong 2000..12000 K (tỉ lệ tăng theo K); Ruby tính giống hệt (RenderEnv.legacy_kelvin).
  function legacyKelvin(temperature) {
    var target = (1 + 0.12 * temperature) / (1 - 0.12 * temperature);
    var lo = GRADE.kelvin[0];
    var hi = GRADE.kelvin[1];
    for (var i = 0; i < 40; i++) {
      var mid = (lo + hi) / 2;
      var c = whiteBalance(mid, 0);
      if (c[0] / c[2] < target) lo = mid; else hi = mid;
    }
    return (lo + hi) / 2;
  }

  return {
    SUN: SUN, SKY: SKY, FOG: FOG, AO: AO, BLOOM: BLOOM, SSR: SSR, BOUNCE: BOUNCE, DOF: DOF, VIGNETTE: VIGNETTE, GRADE: GRADE, FLARE: FLARE, CHROMA: CHROMA, gradeOn: gradeOn, whiteBalance: whiteBalance, SKY_MODES: SKY_MODES, SKY_LABELS: SKY_LABELS, IMAGE_ID: IMAGE_ID, DAYS: DAYS, defaults: defaults, normalize: normalize, dayOfYear: dayOfYear, solarPosition: solarPosition,
    sunVector: sunVector, angles: angles, sunLook: sunLook, skyLook: skyLook, sunsetHour: sunsetHour, compass: compass, hourText: hourText, parseHour: parseHour, resolveSun: resolveSun
  };
});
