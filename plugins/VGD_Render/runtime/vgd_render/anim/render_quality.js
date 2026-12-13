// Mức chất lượng của khung Render (thuần: không DOM, không three.js). Thấp / Vừa / Cao đổi độ phân giải vẽ, bóng đổ
// và độ nét vân vật liệu nhìn nghiêng; effects: có chạy hậu kỳ (AO, bloom...) không, mức Thấp tắt cho nhẹ máy. Cao = đúng như 0.20.0-beta.5 (mặc định). Kiểm thử: node dev/test_render_views.cjs.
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
        return { level: 'low', pixelRatio: Math.min(ratio, 1) * 0.75, shadows: false, shadowMapSize: 1024, anisotropy: 1, effects: false };
      case 'medium':
        return { level: 'medium', pixelRatio: Math.min(ratio, 1), shadows: true, shadowMapSize: 2048, anisotropy: Math.min(4, aniso), effects: true };
      default:
        return { level: 'high', pixelRatio: Math.min(ratio, 2), shadows: true, shadowMapSize: 4096, anisotropy: aniso, effects: true };
    }
  }

  return { LEVELS: LEVELS, DEFAULT: DEFAULT, LABELS: LABELS, normalize: normalize, settings: settings };
});
