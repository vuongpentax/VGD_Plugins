// Layout: orthographic viewport maths. Pure (no DOM, no three.js), so node can test it: node dev/test_designer_ortho.cjs
// Lengths are millimetres. A viewport at 1:d shows d model mm for every paper mm.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDOrtho = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  function positive(value, name) {
    if (typeof value !== 'number' || !isFinite(value) || value <= 0) throw new Error(name + ' phải là số lớn hơn 0.');
    return value;
  }

  function finite(value, name) {
    if (typeof value !== 'number' || !isFinite(value)) throw new Error(name + ' không hợp lệ.');
    return value;
  }

  function pair(value, name) {
    if (!Array.isArray(value) || value.length !== 2) throw new Error(name + ' cần hai số.');
    return [positive(value[0], name), positive(value[1], name)];
  }

  function paperMm(modelLength, denominator) {
    return finite(modelLength, 'Chiều dài') / positive(denominator, 'Tỷ lệ');
  }

  function modelMm(paperLength, denominator) {
    return finite(paperLength, 'Chiều dài') * positive(denominator, 'Tỷ lệ');
  }

  // Half sizes (model mm) of the orthographic camera that fills a viewport of viewportMm [w, h] paper mm at 1:denominator.
  function frustum(viewportMm, denominator) {
    var size = pair(viewportMm, 'Khung viewport');
    var d = positive(denominator, 'Tỷ lệ');
    return { halfWidth: size[0] * d / 2, halfHeight: size[1] * d / 2, aspect: size[0] / size[1] };
  }

  function pixelsPerModelMm(canvasWidthPx, viewportWidthMm, denominator) {
    return positive(canvasWidthPx, 'Độ rộng canvas') / positive(viewportWidthMm, 'Độ rộng viewport') / positive(denominator, 'Tỷ lệ');
  }

  // Where the object sits on paper: centred in its viewport (the same rectangle SheetLayout.dimensions uses on the Ruby side).
  function objectRect(entry) {
    var extent = entry.extent_mm;
    if (!Array.isArray(extent) || extent.length !== 2) throw new Error('Scene chưa có kích thước.');
    var w = paperMm(positive(extent[0], 'Kích thước'), entry.scale);
    var h = paperMm(positive(extent[1], 'Kích thước'), entry.scale);
    return { x: entry.x + (entry.w - w) / 2, y: entry.y + (entry.h - h) / 2, w: w, h: h };
  }

  // Smallest denominator of the set at which the object plus dimension room (padMm per side) fits the area [w, h] paper mm.
  // None fits: the largest one (the caller warns).
  function fitScale(extentMm, padMm, areaMm, scales) {
    var extent = pair(extentMm, 'Kích thước');
    var area = pair(areaMm, 'Vùng in');
    if (!Array.isArray(scales) || scales.length === 0) throw new Error('Dãy tỷ lệ trống.');
    var pad = finite(padMm, 'Phần chừa dim');
    for (var i = 0; i < scales.length; i += 1) {
      var d = scales[i];
      if ((extent[0] + 2 * pad) / d <= area[0] + 1e-6 && (extent[1] + 2 * pad) / d <= area[1] + 1e-6) return d;
    }
    return scales[scales.length - 1];
  }

  function sub(a, b) { return [a[0] - b[0], a[1] - b[1], a[2] - b[2]]; }
  function dot(a, b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; }
  function cross(a, b) { return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]; }
  function unit(a, name) {
    var length = Math.sqrt(dot(a, a));
    if (!(length > 1e-9)) throw new Error(name + ' không hợp lệ.');
    return [a[0] / length, a[1] / length, a[2] / length];
  }
  function triple(value, name) {
    if (!Array.isArray(value) || value.length !== 3 || !value.every(function (n) { return typeof n === 'number' && isFinite(n); })) throw new Error(name + ' cần ba số.');
    return value;
  }

  // Screen axes of a SketchUp camera: d looks into the scene, right to the right of the screen, up up the screen (all unit vectors).
  function viewBasis(camera) {
    var d = unit(sub(triple(camera.target, 'Điểm nhìn'), triple(camera.eye, 'Vị trí camera')), 'Hướng nhìn');
    var right = unit(cross(d, triple(camera.up, 'Hướng lên')), 'Hướng lên');
    return { d: d, right: right, up: cross(right, d) };
  }

  // Box [[minx,miny,minz],[maxx,maxy,maxz]] (model mm) as its eight corners.
  function corners(bounds) {
    var lo = triple(bounds[0], 'Hộp bao'), hi = triple(bounds[1], 'Hộp bao'), out = [];
    for (var i = 0; i < 8; i += 1) out.push([i & 1 ? hi[0] : lo[0], i & 2 ? hi[1] : lo[1], i & 4 ? hi[2] : lo[2]]);
    return out;
  }

  // Orthographic camera that shows the box centred in the viewport entry (x, y, w, h paper mm) at 1:entry.scale,
  // looking the way the SketchUp camera looks. Positions are model mm.
  function cameraSetup(camera, bounds, entry) {
    var basis = viewBasis(camera), points = corners(bounds);
    var range = function (axis) { var v = points.map(function (p) { return dot(p, axis); }); return [Math.min.apply(null, v), Math.max.apply(null, v)]; };
    var u = range(basis.right), v = range(basis.up), depth = range(basis.d);
    var middle = [(u[0] + u[1]) / 2, (v[0] + v[1]) / 2, (depth[0] + depth[1]) / 2];
    var target = [0, 1, 2].map(function (i) { return basis.right[i] * middle[0] + basis.up[i] * middle[1] + basis.d[i] * middle[2]; });
    var back = (depth[1] - depth[0]) / 2 + 1000;
    var f = frustum([entry.w, entry.h], entry.scale);
    return { position: [0, 1, 2].map(function (i) { return target[i] - basis.d[i] * back; }), target: target, up: basis.up, halfWidth: f.halfWidth, halfHeight: f.halfHeight, near: 1, far: 2 * back + 1000 };
  }

  // Camera that shows a whole box in a window of the given aspect ratio (w / h), 10% margin: for scene thumbnails.
  function fitSetup(camera, bounds, aspect) {
    var basis = viewBasis(camera), points = corners(bounds), ratio = positive(aspect, 'Tỷ lệ khung');
    var range = function (axis) { var v = points.map(function (p) { return dot(p, axis); }); return [Math.min.apply(null, v), Math.max.apply(null, v)]; };
    var u = range(basis.right), v = range(basis.up), depth = range(basis.d);
    var middle = [(u[0] + u[1]) / 2, (v[0] + v[1]) / 2, (depth[0] + depth[1]) / 2];
    var target = [0, 1, 2].map(function (i) { return basis.right[i] * middle[0] + basis.up[i] * middle[1] + basis.d[i] * middle[2]; });
    var halfWidth = Math.max((u[1] - u[0]) / 2 * 1.1, (v[1] - v[0]) / 2 * 1.1 * ratio, 1), halfHeight = halfWidth / ratio;
    var back = (depth[1] - depth[0]) / 2 + 1000;
    return { position: [0, 1, 2].map(function (i) { return target[i] - basis.d[i] * back; }), target: target, up: basis.up, halfWidth: halfWidth, halfHeight: halfHeight, near: 1, far: 2 * back + 1000 };
  }

  return { fitSetup: fitSetup, paperMm: paperMm, modelMm: modelMm, frustum: frustum, pixelsPerModelMm: pixelsPerModelMm, objectRect: objectRect, fitScale: fitScale, viewBasis: viewBasis, corners: corners, cameraSetup: cameraSetup };
});
