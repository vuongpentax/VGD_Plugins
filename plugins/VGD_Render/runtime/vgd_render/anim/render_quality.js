// Mức chất lượng của khung Render (thuần: không DOM, không three.js). Thấp / Vừa / Cao đổi độ phân giải vẽ, bóng đổ
// và độ nét vân vật liệu nhìn nghiêng; probe: chụp cảnh quanh máy ảnh cho phản chiếu (từ 0.20.0-beta.38, chỉ Cao); aoSamples: số mẫu AO và khử nhiễu AO (beta.39, Cao 32); effects: có chạy hậu kỳ (AO, bloom...) không, mức Thấp tắt cho nhẹ máy. Cao = đúng như 0.20.0-beta.5 (mặc định). Kiểm thử: node dev/test_render_views.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDRenderQuality = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var LEVELS = ['low', 'medium', 'high'];
  var DEFAULT = 'high';
  var LABELS = { low: 'Thấp', medium: 'Vừa', high: 'Cao' };

  function normalize(level) {
    return LEVELS.indexOf(level) >= 0 ? level : DEFAULT;
  }

  // Thông số cụ thể cho máy hiện tại. dpr: devicePixelRatio; maxAniso: renderer.capabilities.getMaxAnisotropy().
  function settings(level, dpr, maxAniso) {
    var ratio = typeof dpr === 'number' && isFinite(dpr) && dpr > 0 ? dpr : 1;
    var aniso = typeof maxAniso === 'number' && isFinite(maxAniso) && maxAniso >= 1 ? maxAniso : 1;
    switch (normalize(level)) {
      case 'low':
        return { level: 'low', pixelRatio: Math.min(ratio, 1) * 0.75, shadows: false, shadowMapSize: 1024, anisotropy: 1, effects: false, shadowSoftMax: 1, probe: false, aoSamples: 16 };
      case 'medium':
        return { level: 'medium', pixelRatio: Math.min(ratio, 1), shadows: true, shadowMapSize: 2048, anisotropy: Math.min(4, aniso), effects: true, shadowSoftMax: 3, probe: false, aoSamples: 16 };
      default:
        return { level: 'high', pixelRatio: Math.min(ratio, 2), shadows: true, shadowMapSize: 4096, anisotropy: aniso, effects: true, shadowSoftMax: 8, probe: true, aoSamples: 32 };
    }
  }

  // Độ nhòe bóng (từ 0.20.0-beta.37): soft là bán kính nhòe theo mét, texel là cỡ một điểm ảnh của bản đồ bóng (mét); trả
  // về số điểm ảnh, kẹp trong [1, max] (max = shadowSoftMax của mức: lọc 5 điểm mà nhòe rộng quá thì lấm tấm).
  function shadowRadius(soft, texel, max) {
    var limit = typeof max === 'number' && max >= 1 ? max : 1;
    if (!(soft > 0) || !(texel > 0)) return 1;
    return Math.min(Math.max(soft / texel, 1), limit);
  }

  return { LEVELS: LEVELS, DEFAULT: DEFAULT, LABELS: LABELS, normalize: normalize, settings: settings, shadowRadius: shadowRadius };
});
