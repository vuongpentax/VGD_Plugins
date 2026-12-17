// Layout: orthographic viewport maths (pure, no DOM, no three.js). Run: node test_designer_ortho.cjs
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

// Camera set-up from a SketchUp camera: front view (looking along +Y, up +Z) of a 1000 x 600 x 800 box at 1:10 in a 145 x 95 mm viewport.
const b = ortho.viewBasis({ eye: [0, -5000, 400], target: [0, 0, 400], up: [0, 0, 1] });
assert(near(b.d[1], 1) && near(b.right[0], 1) && near(b.up[2], 1), 'viewBasis front: ' + JSON.stringify(b));
const box = [[0, 0, 0], [1000, 600, 800]];
assert(ortho.corners(box).length === 8, 'eight corners');
const cam = ortho.cameraSetup({ eye: [0, -5000, 400], target: [0, 0, 400], up: [0, 0, 1] }, box, { x: 0, y: 0, w: 145, h: 95, scale: 10 });
assert(near(cam.target[0], 500) && near(cam.target[2], 400) && near(cam.target[1], 300), 'camera aims at the box centre: ' + JSON.stringify(cam.target));
assert(near(cam.halfWidth, 725) && near(cam.halfHeight, 475) && cam.position[1] < cam.target[1] && cam.far > cam.near, 'camera frustum and position: ' + JSON.stringify(cam));
// An isometric look: the centre of the projected box still sits on the camera axis.
const iso = ortho.cameraSetup({ eye: [-3000, -3000, 3000], target: [500, 300, 400], up: [0, 0, 1] }, box, { x: 0, y: 0, w: 100, h: 100, scale: 20 });
const bi = ortho.viewBasis({ eye: [-3000, -3000, 3000], target: [500, 300, 400], up: [0, 0, 1] });
const off = [0, 1, 2].map(i => iso.target[i] - 0);
assert(Math.abs(off[0] * bi.right[0] + off[1] * bi.right[1] + off[2] * bi.right[2]) < 1000, 'isometric centre on axis');
throws(() => ortho.viewBasis({ eye: [0, 0, 0], target: [0, 0, 0], up: [0, 0, 1] }), 'camera looking at itself');
throws(() => ortho.viewBasis({ eye: [0, 0, 0], target: [0, 0, 5], up: [0, 0, 1] }), 'camera looking along its up vector');
throws(() => ortho.cameraSetup({ eye: [0, -1, 0], target: [0, 0, 0], up: [0, 0, 1] }, [[0, 0], [1, 1, 1]], { x: 0, y: 0, w: 10, h: 10, scale: 10 }), 'bad box');

// Thumbnail camera: the whole 1000 x 800 front of the box fits a 3:2 window with 10% margin, centred.
const fit = ortho.fitSetup({ eye: [0, -5000, 400], target: [0, 0, 400], up: [0, 0, 1] }, box, 1.5);
assert(near(fit.halfHeight * 1.5, fit.halfWidth) && fit.halfWidth >= 500 * 1.1 - 1e-6 && fit.halfHeight >= 400 * 1.1 - 1e-6, 'fitSetup covers the box: ' + JSON.stringify(fit));
assert(near(fit.target[0], 500) && near(fit.target[2], 400), 'fitSetup centres the box');
throws(() => ortho.fitSetup({ eye: [0, -1, 0], target: [0, 0, 0], up: [0, 0, 1] }, box, 0), 'zero aspect');

console.log('PASS: designer orthographic maths — paper/model length, camera frustum, pixels per mm, object rectangle, smallest fitting scale in either scale set, camera set-up from a SketchUp camera');
