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

  // Thông số chung của mọi mẫu (từ 0.20.0-beta.8): ảnh PBR và cách trải ảnh. Chỉ lưu khi khác mặc định (giữ thiết lập gọn
  // và bản cũ đọc được). uvScale: ảnh to ra bao nhiêu lần; boxSize: cỡ một ô ảnh (mm) khi trải kiểu hộp lên mặt không có
  // tọa độ ảnh của SketchUp (vật liệu không có texture).
  var COMMON = {
    uvScale: { min: 0.01, max: 100, step: 0.01, def: 1, label: 'Tỉ lệ ảnh', tip: 'Lớn hơn 1 thì vân ảnh to ra, nhỏ hơn 1 thì nhỏ lại' },
    uvRotate: { min: -180, max: 180, step: 1, def: 0, label: 'Xoay ảnh (độ)', tip: 'Xoay vân ảnh quanh tâm ô ảnh' },
    uvOffsetX: { min: -10, max: 10, step: 0.01, def: 0, label: 'Dời ngang', tip: 'Dời vân ảnh theo chiều ngang, 1 = một ô ảnh' },
    uvOffsetY: { min: -10, max: 10, step: 0.01, def: 0, label: 'Dời dọc', tip: 'Dời vân ảnh theo chiều dọc, 1 = một ô ảnh' },
    boxSize: { min: 10, max: 100000, step: 10, def: 1000, label: 'Cỡ ô ảnh (mm)', tip: 'Vật liệu SketchUp không có texture: ảnh trải phẳng theo từng mặt, mỗi ô ảnh rộng bấy nhiêu mm' },
    normalScale: { min: 0, max: 5, step: 0.01, def: 1, label: 'Độ gồ ghề', tip: 'Độ mạnh của ảnh Normal: 0 là phẳng, 1 là đúng như ảnh' }
  };
  var COMMON_IDS = ['uvScale', 'uvRotate', 'uvOffsetX', 'uvOffsetY', 'boxSize', 'normalScale'];
  // Ô ảnh PBR (như D5). color thay texture SketchUp; ao, roughness, metalness đọc kênh R, G, B nên một ảnh ARM (AO, nhám,
  // kim loại gộp) gán cho cả ba ô.
  var MAP_SLOTS = ['color', 'normal', 'roughness', 'metalness', 'ao', 'emissive', 'opacity'];
  var MAP_LABELS = { color: 'Màu', normal: 'Normal', roughness: 'Độ nhám', metalness: 'Kim loại', ao: 'Bóng khe (AO)',
    emissive: 'Phát sáng', opacity: 'Độ đục' };
  var IMAGE_ID = /^i[a-z0-9]{1,24}$/;
  // Chữ trong tên file cho biết ảnh thuộc ô nào (Poly Haven: _diff, _nor_gl, _rough, _arm; ambientCG: _Color, _NormalGL,
  // _Roughness, _Metalness, _AmbientOcclusion, _Opacity; Quixel / Substance: _BaseColor, _Normal, _AO). Ảnh độ cao
  // (Displacement, Height) chưa dùng.
  var NAME_TOKENS = {
    color: ['diff', 'diffuse', 'albedo', 'basecolor', 'color', 'col', 'colour'],
    normal: ['nor', 'nrm', 'normal', 'normalgl', 'normaldx', 'norgl', 'nordx'],
    roughness: ['rough', 'roughness', 'rgh'],
    metalness: ['metal', 'metallic', 'metalness', 'met'],
    ao: ['ao', 'ambientocclusion', 'occlusion', 'occ'],
    emissive: ['emissive', 'emission', 'emit', 'glow'],
    opacity: ['opacity', 'alpha', 'mask', 'transparency'],
    arm: ['arm', 'orm']
  };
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

  function cleanCommon(name, value) {
    var field = COMMON[name];
    if (!isNumber(value) || value < field.min || value > field.max) return undefined;
    return round(value);
  }

  // Ô ảnh -> id ảnh. Ô lạ, id sai bị bỏ; rỗng thì null.
  function cleanMaps(maps) {
    if (!maps || typeof maps !== 'object' || Array.isArray(maps)) return null;
    var out = {};
    var any = false;
    MAP_SLOTS.forEach(function (slot) {
      if (typeof maps[slot] === 'string' && IMAGE_ID.test(maps[slot])) {
        out[slot] = maps[slot];
        any = true;
      }
    });
    return any ? out : null;
  }

  // Thiết lập sạch từ dữ liệu bất kỳ: mẫu sai thì null (bỏ cả thiết lập); thông số thiếu hoặc sai lấy mặc định của mẫu;
  // chỉ giữ thông số của mẫu đó. Thông số chung (ảnh, trải ảnh) chỉ giữ khi đúng và khác mặc định.
  function normalize(input) {
    if (!input || typeof input !== 'object' || !TEMPLATES[input.template]) return null;
    var template = TEMPLATES[input.template];
    var out = { template: input.template };
    template.fields.forEach(function (name) {
      var value = Object.prototype.hasOwnProperty.call(input, name) ? cleanField(name, input[name]) : undefined;
      out[name] = value === undefined ? template.defaults[name] : value;
    });
    COMMON_IDS.forEach(function (name) {
      var value = cleanCommon(name, input[name]);
      if (value !== undefined && value !== COMMON[name].def) out[name] = value;
    });
    var maps = cleanMaps(input.maps);
    if (maps) out.maps = maps;
    if (input.normalDx === true && maps && maps.normal) out.normalDx = true;
    return out;
  }

  // Thông số chung đủ mặc định (để vẽ / hiện bảng).
  function common(settings) {
    var out = {};
    COMMON_IDS.forEach(function (name) {
      out[name] = settings && isNumber(settings[name]) ? settings[name] : COMMON[name].def;
    });
    out.maps = (settings && settings.maps) || {};
    out.normalDx = !!(settings && settings.normalDx);
    return out;
  }

  // Id các ảnh một bảng thiết lập đang dùng (không trùng).
  function imageIds(map) {
    var seen = {};
    Object.keys(map || {}).forEach(function (key) {
      var maps = map[key] && map[key].maps;
      if (maps) Object.keys(maps).forEach(function (slot) { seen[maps[slot]] = true; });
    });
    return Object.keys(seen).sort();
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

  // Đổi một thông số (của mẫu, hoặc thông số chung). Trả {ok, settings} (bản MỚI) hoặc {ok: false, reason}.
  function set(settings, name, value) {
    var current = normalize(settings);
    if (!current) return { ok: false, reason: 'Vật liệu chưa có mẫu.' };
    var next = Object.assign({}, current);
    if (COMMON[name]) {
      var c = cleanCommon(name, value);
      if (c === undefined) return { ok: false, reason: 'Giá trị không hợp lệ.' };
      if (c === COMMON[name].def) delete next[name];
      else next[name] = c;
      return { ok: true, settings: next };
    }
    if (name === 'normalDx') {
      if (value === true && next.maps && next.maps.normal) next.normalDx = true;
      else delete next.normalDx;
      return { ok: true, settings: next };
    }
    if (TEMPLATES[current.template].fields.indexOf(name) < 0) return { ok: false, reason: 'Mẫu này không có thông số đó.' };
    var clean = cleanField(name, value);
    if (clean === undefined) return { ok: false, reason: 'Giá trị không hợp lệ.' };
    next[name] = clean;
    return { ok: true, settings: next };
  }

  // Gán ảnh cho các ô: patch {ô: id ảnh | null (bỏ)}. Bỏ ảnh Normal thì bỏ luôn cờ DirectX.
  function setMaps(settings, patch, normalDx) {
    var current = normalize(settings);
    if (!current) return { ok: false, reason: 'Vật liệu chưa có mẫu.' };
    var maps = Object.assign({}, current.maps || {});
    var bad = Object.keys(patch || {}).some(function (slot) {
      return MAP_SLOTS.indexOf(slot) < 0 || (patch[slot] !== null && !IMAGE_ID.test(String(patch[slot])));
    });
    if (bad) return { ok: false, reason: 'Ảnh không hợp lệ.' };
    Object.keys(patch || {}).forEach(function (slot) {
      if (patch[slot] === null) delete maps[slot];
      else maps[slot] = patch[slot];
    });
    var next = Object.assign({}, current, { maps: maps });
    if (normalDx !== undefined) next.normalDx = normalDx;
    // Ảnh nhám / kim loại nhân với thanh trượt: mới gán ảnh thì đưa thanh về 1 để ảnh quyết định (như D5).
    ['roughness', 'metalness'].forEach(function (slot) {
      if (maps[slot] && !(current.maps && current.maps[slot]) && TEMPLATES[current.template].fields.indexOf(slot) >= 0) next[slot] = 1;
    });
    return { ok: true, settings: normalize(next) };
  }

  // Tên file -> ô ảnh. files: danh sách tên. Trả {slots: {ô: chỉ số file}, normalDx, unknown: [chỉ số]}. Ảnh ARM gán cho AO,
  // nhám, kim loại (ô nào đã có ảnh riêng thì giữ ảnh riêng). Có cả Normal GL và DX thì lấy GL.
  function detectSlots(files) {
    var slots = {};
    var dx = {};
    var arm = -1;
    var unknown = [];
    (files || []).forEach(function (file, index) {
      var base = String(file).toLowerCase().replace(/^.*[\\/]/, '').replace(/\.[a-z0-9]+$/, '');
      var tokens = base.split(/[^a-z0-9]+/).filter(Boolean);
      var found = null;
      for (var i = tokens.length - 1; i >= 0 && !found; i--) {
        var t = tokens[i];
        var pair = i > 0 ? tokens[i - 1] + t : '';
        Object.keys(NAME_TOKENS).some(function (slot) {
          if (NAME_TOKENS[slot].indexOf(pair) >= 0 || NAME_TOKENS[slot].indexOf(t) >= 0 ||
              (slot === 'normal' && t === 'n' && i === tokens.length - 1)) {
            found = slot;
            if (slot === 'normal') dx[index] = /dx|directx/.test(pair + t) || tokens.indexOf('dx') >= 0 || tokens.indexOf('directx') >= 0;
            return true;
          }
          return false;
        });
      }
      if (!found) unknown.push(index);
      else if (found === 'arm') arm = arm < 0 ? index : arm;
      else if (found === 'normal' && slots.normal !== undefined && dx[slots.normal] && !dx[index]) {
        unknown.push(slots.normal); // ưu tiên Normal GL
        slots.normal = index;
      } else if (slots[found] === undefined) slots[found] = index;
      else unknown.push(index);
    });
    if (arm >= 0) ['ao', 'roughness', 'metalness'].forEach(function (slot) { if (slots[slot] === undefined) slots[slot] = arm; });
    return { slots: slots, normalDx: slots.normal !== undefined ? !!dx[slots.normal] : false, unknown: unknown };
  }

  // Cách trải ảnh cho three.js: {repeat, rotation (rad), offset}, tâm xoay giữa ô ảnh. textured: vật liệu SketchUp có
  // texture (tọa độ ảnh theo SketchUp). Không có texture thì mỗi mặt đã có tọa độ ảnh phẳng theo trục của mặt, 1 ô = 1 m
  // (ModelExport.planar_uv, gần như trải kiểu hộp): đổi theo cỡ ô boxSize.
  function uvTransform(settings, textured) {
    var c = common(settings);
    var repeat = (textured ? 1 : 1000 / c.boxSize) / c.uvScale;
    return { repeat: round(repeat * 1e6) / 1e6, rotation: c.uvRotate * Math.PI / 180, offset: [c.uvOffsetX, c.uvOffsetY] };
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
    // Ảnh PBR: ảnh màu thay màu SketchUp (màu "Theo SketchUp" thành trắng, không nhuộm ảnh); ảnh phát sáng cần màu phát
    // sáng khác đen; ảnh độ đục cần vẽ trong suốt (Lá cây đã cắt theo ngưỡng).
    var maps = s.maps || {};
    if (maps.color && !s.color) out.color = [1, 1, 1];
    if (maps.emissive && s.template !== 'emissive') {
      out.emissive = [1, 1, 1];
      out.emissiveIntensity = 1;
    }
    if (maps.opacity && s.template !== 'foliage') {
      out.transparent = true;
      out.depthWrite = false;
    }
    var c = common(s);
    out.normalScale = [c.normalScale, s.normalDx ? -c.normalScale : c.normalScale];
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
    label: label, materials: materials,
    COMMON: COMMON, COMMON_IDS: COMMON_IDS, MAP_SLOTS: MAP_SLOTS, MAP_LABELS: MAP_LABELS, IMAGE_ID: IMAGE_ID,
    common: common, imageIds: imageIds, setMaps: setMaps, detectSlots: detectSlots, uvTransform: uvTransform
  };
});
