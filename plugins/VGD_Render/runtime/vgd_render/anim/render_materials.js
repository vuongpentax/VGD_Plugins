// Thiết lập vật liệu của chế độ Render (giai đoạn 2 kế hoạch VGD Render, như bảng Material của D5). Thuần: không DOM,
// không SketchUp, không three.js. Một thiết lập = mẫu vật liệu (Chung, Kính, Kim loại, Nước, Vải, Phát sáng, Lá cây)
// + các thông số của mẫu đó. Màu null = theo màu của vật liệu SketchUp.
// Ruby (core/render_materials.rb) làm sạch lại lần nữa với cùng giới hạn khi ghi vào model (dev/render_material_cases.json
// là bộ dữ liệu chung cho test hai bên). Kiểm thử: node dev/test_render_materials.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderMaterials = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // Thông số chung của mọi mẫu: khoảng, bước, nhãn, lời giải thích. color: ô màu (null = theo SketchUp).
  var FIELDS = {
    color: { type: 'color', label: 'Màu', tip: 'Màu nền của vật liệu. Bỏ chọn ô "Theo SketchUp" để chọn màu khác' },
    roughness: { min: 0, max: 1, step: 0.01, label: 'Độ nhám', tip: '0 là bóng như gương, 1 là mờ hẳn' },
    metalness: { min: 0, max: 1, step: 0.01, label: 'Kim loại', tip: '0 là vật liệu thường, 1 là kim loại (phản chiếu mang màu vật liệu)' },
    specular: { min: 0, max: 1, step: 0.01, label: 'Phản xạ', tip: 'Độ mạnh của ánh phản chiếu trên vật liệu thường' },
    opacity: { min: 0, max: 1, step: 0.01, label: 'Độ đục', tip: '1 là đục hẳn, nhỏ hơn thì nhìn xuyên được (không khúc xạ, dùng Kính nếu cần)' },
    transmission: { min: 0, max: 1, step: 0.01, label: 'Độ trong', tip: 'Ánh sáng đi xuyên qua vật liệu: 1 là trong suốt như kính' },
    ior: { min: 1, max: 2.5, step: 0.01, label: 'Chiết suất', tip: 'Độ bẻ cong ánh sáng: nước 1,33, kính 1,5, kim cương 2,4' },
    sheen: { min: 0, max: 1, step: 0.01, label: 'Ánh vải', tip: 'Lớp ánh mịn trên bề mặt vải, nhung (rõ ở góc nghiêng)' },
    sheenColor: { type: 'color', label: 'Màu ánh vải', tip: 'Màu lớp ánh vải. Theo SketchUp = trắng' },
    emissive: { type: 'color', label: 'Màu phát sáng', tip: 'Màu ánh sáng vật liệu tự phát. Theo SketchUp = cùng màu vật liệu' },
    emissiveIntensity: { min: 0, max: 100, step: 0.1, label: 'Độ sáng', tip: 'Cường độ phát sáng (chưa chiếu sáng vật khác, quầng sáng có ở giai đoạn 4)' },
    alphaCut: { min: 0, max: 1, step: 0.01, label: 'Ngưỡng cắt', tip: 'Chỗ ảnh có độ trong suốt dưới ngưỡng này bị cắt bỏ hẳn (lá cây, hàng rào). Cần ảnh PNG có nền trong' }
  };

  // Mẫu vật liệu: thông số hiện trên bảng (theo thứ tự) và giá trị khi mới chọn mẫu.
  var TEMPLATES = {
    generic: { label: 'Chung', fields: ['color', 'roughness', 'metalness', 'specular', 'opacity'],
      defaults: { color: null, roughness: 0.6, metalness: 0, specular: 0.5, opacity: 1 } },
    glass: { label: 'Kính', fields: ['color', 'roughness', 'transmission', 'ior'],
      defaults: { color: '#ffffff', roughness: 0, transmission: 1, ior: 1.5 } },
    metal: { label: 'Kim loại', fields: ['color', 'roughness', 'metalness'],
      defaults: { color: null, roughness: 0.3, metalness: 1 } },
    water: { label: 'Nước', fields: ['color', 'roughness', 'transmission', 'ior'],
      defaults: { color: '#a9d2dc', roughness: 0.03, transmission: 0.9, ior: 1.33 } },
    fabric: { label: 'Vải', fields: ['color', 'roughness', 'sheen', 'sheenColor'],
      defaults: { color: null, roughness: 0.9, sheen: 0.6, sheenColor: null } },
    emissive: { label: 'Phát sáng', fields: ['color', 'emissive', 'emissiveIntensity'],
      defaults: { color: null, emissive: null, emissiveIntensity: 5 } },
    foliage: { label: 'Lá cây (ảnh cắt)', fields: ['color', 'roughness', 'alphaCut'],
      defaults: { color: null, roughness: 0.7, alphaCut: 0.5 } }
  };
  var TEMPLATE_IDS = ['generic', 'glass', 'metal', 'water', 'fabric', 'emissive', 'foliage'];
  var KEY_PATTERN = /^[A-Za-z0-9:_-]{1,80}$/;
  var COLOR_PATTERN = /^#[0-9a-f]{6}$/;
  var MAX_MATERIALS = 2000;

  function isNumber(value) {
    return typeof value === 'number' && isFinite(value);
  }

  function round(value) {
    return Math.round(value * 1000) / 1000;
  }

  function cleanColor(value) {
    if (value === null || value === undefined) return null;
    var text = String(value).toLowerCase();
    return COLOR_PATTERN.test(text) ? text : undefined; // undefined = sai (khác null = theo SketchUp)
  }

  // Một thông số: giá trị sạch, hoặc undefined khi sai.
  function cleanField(name, value) {
    var field = FIELDS[name];
    if (field.type === 'color') return cleanColor(value);
    if (!isNumber(value) || value < field.min || value > field.max) return undefined;
    return round(value);
  }

  // Thiết lập sạch từ dữ liệu bất kỳ: mẫu sai thì null (bỏ cả thiết lập); thông số thiếu hoặc sai lấy mặc định của mẫu;
  // chỉ giữ thông số của mẫu đó.
  function normalize(input) {
    if (!input || typeof input !== 'object' || !TEMPLATES[input.template]) return null;
    var template = TEMPLATES[input.template];
    var out = { template: input.template };
    template.fields.forEach(function (name) {
      var value = Object.prototype.hasOwnProperty.call(input, name) ? cleanField(name, input[name]) : undefined;
      out[name] = value === undefined ? template.defaults[name] : value;
    });
    return out;
  }

  // Bảng khóa vật liệu -> thiết lập (đọc từ model / Ruby gửi). Khóa sai hoặc thiết lập sai bị bỏ.
  function normalizeMap(map) {
    var out = {};
    if (!map || typeof map !== 'object' || Array.isArray(map)) return out;
    var count = 0;
    Object.keys(map).forEach(function (key) {
      if (count >= MAX_MATERIALS || !KEY_PATTERN.test(key)) return;
      var settings = normalize(map[key]);
      if (!settings) return;
      out[key] = settings;
      count += 1;
    });
    return out;
  }

  // Thiết lập mới khi chọn mẫu cho một vật liệu SketchUp. base: {alpha} của vật liệu SketchUp. Đang có thiết lập thì giữ
  // màu đã chọn (như D5: đổi mẫu không mất màu); mẫu Chung lấy độ đục theo SketchUp.
  function create(templateId, base, previous) {
    var template = TEMPLATES[templateId];
    if (!template) return null;
    var out = normalize({ template: templateId });
    if (previous && previous.color !== undefined && template.fields.indexOf('color') >= 0) out.color = previous.color;
    if (templateId === 'generic' && base && isNumber(base.alpha)) out.opacity = round(Math.min(1, Math.max(0, base.alpha)));
    return out;
  }

  // Đổi một thông số. Trả {ok, settings} (bản MỚI) hoặc {ok: false, reason}.
  function set(settings, name, value) {
    var current = normalize(settings);
    if (!current) return { ok: false, reason: 'Vật liệu chưa có mẫu.' };
    if (TEMPLATES[current.template].fields.indexOf(name) < 0) return { ok: false, reason: 'Mẫu này không có thông số đó.' };
    var clean = cleanField(name, value);
    if (clean === undefined) return { ok: false, reason: 'Giá trị không hợp lệ.' };
    var next = Object.assign({}, current);
    next[name] = clean;
    return { ok: true, settings: next };
  }

  function srgbToLinear(c) {
    return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
  }

  // '#rrggbb' -> [r, g, b] tuyến tính 0..1 (khung render tắt ColorManagement của three.js nên tự đổi).
  function linear(hex) {
    var n = parseInt(hex.slice(1), 16);
    return [srgbToLinear(((n >> 16) & 255) / 255), srgbToLinear(((n >> 8) & 255) / 255), srgbToLinear((n & 255) / 255)];
  }

  // Thông số cho MeshPhysicalMaterial của three.js. base: vật liệu gốc từ GLB {color: [r, g, b] tuyến tính, opacity}.
  // Màu trả về là tuyến tính. Không đụng tới ảnh (map) của vật liệu gốc.
  function toThree(settings, base) {
    var s = normalize(settings);
    if (!s) return null;
    var b = base || {};
    var baseColor = Array.isArray(b.color) && b.color.length === 3 ? b.color.slice() : [1, 1, 1];
    var color = s.color ? linear(s.color) : baseColor;
    var out = {
      color: color, roughness: 0.6, metalness: 0, specularIntensity: 0.5, opacity: 1, transparent: false, depthWrite: true,
      transmission: 0, ior: 1.5, thickness: 0, sheen: 0, sheenRoughness: 0.8, sheenColor: [1, 1, 1],
      emissive: [0, 0, 0], emissiveIntensity: 1, alphaTest: 0
    };
    switch (s.template) {
      case 'generic':
        out.roughness = s.roughness;
        out.metalness = s.metalness;
        out.specularIntensity = s.specular;
        out.opacity = s.opacity;
        out.transparent = s.opacity < 1;
        out.depthWrite = s.opacity >= 1;
        break;
      case 'glass':
      case 'water':
        out.roughness = s.roughness;
        out.transmission = s.transmission;
        out.ior = s.ior;
        out.specularIntensity = 1;
        break;
      case 'metal':
        out.roughness = s.roughness;
        out.metalness = s.metalness;
        out.specularIntensity = 1;
        break;
      case 'fabric':
        out.roughness = s.roughness;
        out.sheen = s.sheen;
        out.sheenColor = s.sheenColor ? linear(s.sheenColor) : [1, 1, 1];
        out.specularIntensity = 0.3;
        break;
      case 'emissive':
        out.roughness = 0.5;
        out.emissive = s.emissive ? linear(s.emissive) : color.slice();
        out.emissiveIntensity = s.emissiveIntensity;
        break;
      case 'foliage':
        out.roughness = s.roughness;
        out.alphaTest = s.alphaCut;
        break;
    }
    return out;
  }

  function label(templateId) {
    return TEMPLATES[templateId] ? TEMPLATES[templateId].label : '';
  }

  // Danh sách vật liệu của model Ruby gửi: [{key, name, color '#rrggbb', alpha, texture}]. Mục sai bị bỏ.
  function materials(list) {
    if (!Array.isArray(list)) return [];
    var seen = {};
    return list.filter(function (m) {
      if (!m || typeof m !== 'object' || !KEY_PATTERN.test(String(m.key)) || seen[m.key]) return false;
      seen[m.key] = true;
      return true;
    }).map(function (m) {
      return { key: String(m.key), name: String(m.name == null ? '' : m.name) || '(không tên)', color: cleanColor(m.color) || '#cccccc',
        alpha: isNumber(m.alpha) ? Math.min(1, Math.max(0, m.alpha)) : 1, texture: m.texture === true };
    });
  }

  return {
    FIELDS: FIELDS, TEMPLATES: TEMPLATES, TEMPLATE_IDS: TEMPLATE_IDS, KEY_PATTERN: KEY_PATTERN, MAX_MATERIALS: MAX_MATERIALS,
    normalize: normalize, normalizeMap: normalizeMap, create: create, set: set, toThree: toThree, linear: linear,
    label: label, materials: materials
  };
});
