// Layout Designer: orthographic viewport maths (pure, no DOM, no three.js). Run: node test_designer_ortho.cjs
const path = require('path');
const ortho = require(path.resolve(__dirname, '../runtime/vgd_scenes/designer/ortho.js'));
const assert = (ok, text) => { if (!ok) throw Error(text); };
const near = (a, b, eps = 1e-9) => Math.abs(a - b) < eps;
const throws = (fn, text) => { let thrown = false; try { fn(); } catch (e) { thrown = true; } assert(thrown, 'Expected an error: ' + text); };

// Paper length of a model length: 2000 mm at 1:20 is 100 mm on paper.
assert(near(ortho.paperMm(2000, 20), 100), 'paperMm');
assert(near(ortho.modelMm(100, 20), 2000), 'modelMm is the inverse of paperMm');
throws(() => ortho.paperMm(2000, 0), 'zero scale');
throws(() => ortho.paperMm(NaN, 20), 'NaN length');
throws(() => ortho.paperMm(2000, -5), 'negative scale');

// A viewport of 145 x 95 mm at 1:20 shows 2900 x 1900 mm of model: the camera half sizes are 1450 and 950.
const f = ortho.frustum([145, 95], 20);
assert(near(f.halfWidth, 1450) && near(f.halfHeight, 950) && near(f.aspect, 145 / 95), 'frustum: ' + JSON.stringify(f));
throws(() => ortho.frustum([0, 95], 20), 'viewport with no width');
throws(() => ortho.frustum([145], 20), 'viewport needs two numbers');

// Pixels per model millimetre for a canvas drawn at a given pixel width: 580 px for 145 mm at 1:20 is 4 px per paper mm, 0.2 px per model mm.
assert(near(ortho.pixelsPerModelMm(580, 145, 20), 0.2), 'pixelsPerModelMm');

// Object centred in its viewport: the same rectangle the Ruby side uses for the overall dimensions.
const rect = ortho.objectRect({ x: 15, y: 15, w: 145, h: 95, extent_mm: [2000, 1000], scale: 20 });
assert(near(rect.x, 15 + 22.5) && near(rect.y, 15 + 22.5) && near(rect.w, 100) && near(rect.h, 50), 'objectRect: ' + JSON.stringify(rect));
throws(() => ortho.objectRect({ x: 0, y: 0, w: 10, h: 10, extent_mm: null, scale: 20 }), 'no size');

// Smallest scale of a set at which a view fits a viewport (pad = dimension room in model mm per side).
const practical = [1, 2, 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200];
const isoSet = [1, 2, 5, 10, 20, 50, 100, 200];
assert(ortho.fitScale([1000, 800], 450, [390, 267], practical) === 10, 'fitScale practical: ' + ortho.fitScale([1000, 800], 450, [390, 267], practical));
assert(ortho.fitScale([4500, 2000], 450, [390, 267], practical) === 15 && ortho.fitScale([4500, 2000], 450, [390, 267], isoSet) === 20, 'fitScale picks from the chosen set');
assert(ortho.fitScale([1e9, 1e9], 450, [390, 267], isoSet) === 200, 'nothing fits: the largest denominator');
throws(() => ortho.fitScale([1000, 800], 450, [390, 267], []), 'empty scale set');

console.log('PASS: designer orthographic maths — paper/model length, camera frustum, pixels per mm, object rectangle, smallest fitting scale in either scale set');
