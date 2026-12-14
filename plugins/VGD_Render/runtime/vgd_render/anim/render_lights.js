// Đèn của chế độ Render (giai đoạn 3 kế hoạch VGD Render, như Light của D5, từ 0.20.0-beta.14). Thuần: không DOM, không
// three.js. Mỗi đèn là một bản đặt (component) trong model SketchUp; thiết lập ghi ở thuộc tính của bản đặt
// (core/render_lights.rb, cùng giới hạn); dev/render_lights_cases.json là dữ liệu chung cho test hai bên, sinh từ
// normalize ở đây: đổi giới hạn thì sinh lại (node dev/test_render_lights.cjs --write-cases).
// Đèn chiếu theo trục -Z của bản đặt (đèn rọi, đèn mảng, đèn dải). Kiểm thử: node dev/test_render_lights.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderLights = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var TYPES = ['point', 'spot', 'rect', 'strip'];
  var LABELS = { point: 'Đèn điểm', spot: 'Đèn rọi', rect: 'Đèn mảng', strip: 'Đèn dải' };
  // [nhỏ nhất, lớn nhất, bước, mặc định]. power: quang thông (lm); temperature: nhiệt độ màu (K); angle: góc chiếu của
  // đèn rọi (độ, cả hình nón); softness: độ mềm mép vệt sáng (0 sắc, 1 mềm nhất); width, height: cỡ đèn mảng (m);
  // length: chiều dài đèn dải (m, như Strip Light của D5: dải LED hắt trần, khe tủ, từ 0.20.0-beta.29).
  var COMMON = { power: [0, 20000, 10, 800], temperature: [1500, 12000, 100, 4000] };
  var FIELDS = {
    point: {},
    spot: { angle: [5, 170, 1, 60], softness: [0, 1, 0.05, 0.3] },
    rect: { width: [0.05, 10, 0.05, 1], height: [0.05, 10, 0.05, 0.2] },
    strip: { length: [0.1, 20, 0.05, 1] }
  };
  var POWER = { point: 800, spot: 600, rect: 1500, strip: 1000 }; // công suất mặc định theo loại
  // Đèn dải vẽ bằng một mảng sáng rất hẹp (three.js không có đèn dạng đường): dài theo length, ngang cố định (m).
  var STRIP_WIDTH = 0.02;
  // Đổi quang thông sang độ mạnh của three.js: cùng thang với mặt trời của khung render (độ mạnh khoảng 2,5), không
  // theo đúng vật lý (nắng thật sáng gấp hàng nghìn lần đèn). Chưa chỉnh theo mắt trong SketchUp thật.
  var LIGHT_SCALE = 0.05;
  var MAX_LIGHTS = 32; // khung render bật tối đa chừng này đèn (mỗi đèn làm chậm mọi vật liệu)

  function round(value, step) {
    return Math.round(value / step) * step;
  }

  function clampField(range, value) {
    if (typeof value !== 'number' || !isFinite(value)) return range[3];
    var v = Math.min(range[1], Math.max(range[0], value));
    return Math.round(round(v - range[0], range[2]) * 1e6) / 1e6 + range[0];
  }

  function ranges(type) {
    var out = {};
    Object.keys(COMMON).forEach(function (key) { out[key] = COMMON[key]; });
    Object.keys(FIELDS[type]).forEach(function (key) { out[key] = FIELDS[type][key]; });
    out.power = [COMMON.power[0], COMMON.power[1], COMMON.power[2], POWER[type]];
    return out;
  }

  function defaults(type) {
    var t = TYPES.indexOf(type) >= 0 ? type : 'point';
    var r = ranges(t);
    var out = { type: t, on: true };
    Object.keys(r).forEach(function (key) { out[key] = r[key][3]; });
    return out;
  }

  // Thiết lập hợp lệ của một đèn loại type (loại theo bản đặt, không theo dữ liệu): giá trị sai về mặc định.
  function normalize(raw, type) {
    var out = defaults(type);
    var src = raw && typeof raw === 'object' ? raw : {};
    var r = ranges(out.type);
    out.on = src.on !== false;
    Object.keys(r).forEach(function (key) { out[key] = clampField(r[key], src[key]); });
    return out;
  }

  // Màu của nhiệt độ màu (K), sRGB 0..1 (xấp xỉ của Tanner Helland, sai lệch nhỏ hơn mắt thấy được ở 1500..12000 K).
  function kelvinRgb(kelvin) {
    var t = Math.min(40000, Math.max(1000, kelvin)) / 100;
    var r = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
    var g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
    var b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
    return [r, g, b].map(function (v) { return Math.round(Math.min(255, Math.max(0, v))) / 255; });
  }

  // Độ mạnh cho three.js: đèn điểm (cd) = lm / 4π; đèn rọi theo quy ước của three.js (lm / π); đèn mảng (nit) =
  // lm / (rộng × cao × π); đèn dải như đèn mảng với cao = STRIP_WIDTH. Nhân LIGHT_SCALE. Đèn tắt: 0.
  function intensity(settings) {
    var s = normalize(settings, settings && settings.type);
    if (!s.on) return 0;
    var lm = s.power * LIGHT_SCALE;
    if (s.type === 'spot') return lm / Math.PI;
    if (s.type === 'rect') return lm / (s.width * s.height * Math.PI);
    if (s.type === 'strip') return lm / (s.length * STRIP_WIDTH * Math.PI);
    return lm / (4 * Math.PI);
  }

  // Góc nửa hình nón (radian) và penumbra cho SpotLight.
  function spotCone(settings) {
    var s = normalize(settings, 'spot');
    return { angle: s.angle / 2 * Math.PI / 180, penumbra: s.softness };
  }

  // Tên hiện trong danh sách: "Đèn rọi 2" theo thứ tự trong cùng loại.
  function names(list) {
    var count = {};
    return list.map(function (light) {
      var type = TYPES.indexOf(light.type) >= 0 ? light.type : 'point';
      count[type] = (count[type] || 0) + 1;
      return LABELS[type] + ' ' + count[type];
    });
  }

  return {
    TYPES: TYPES, LABELS: LABELS, COMMON: COMMON, FIELDS: FIELDS, POWER: POWER, LIGHT_SCALE: LIGHT_SCALE, MAX_LIGHTS: MAX_LIGHTS, STRIP_WIDTH: STRIP_WIDTH,
    ranges: ranges, defaults: defaults, normalize: normalize, kelvinRgb: kelvinRgb, intensity: intensity, spotCone: spotCone, names: names
  };
});
