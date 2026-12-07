// Layout: tray placement rules (pure). Run: node test_designer_dock.cjs
const path = require('path');
const dock = require(path.resolve(__dirname, '../runtime/vgd_scenes/designer/dock.js'));
const assert = (ok, text) => { if (!ok) throw Error(text); };
const throws = (fn, label) => { try { fn(); } catch (e) { return; } throw Error('Did not reject: ' + label); };
const known = ['model', 'layers', 'pages', 'scenes', 'zones'];

// Default: one tray on the right like LayOut's Default Tray (SketchUp Model, Pages, then the VGD panels).
const d = dock.normalize(null, known);
assert(d.docks.left.length === 0 && d.docks.right.join() === 'model,layers,pages,scenes,zones' && d.docks.hidden.length === 0, 'Default placement: ' + JSON.stringify(d.docks));
assert(d.scenes === 'list' && d.pages === 'list' && d.widths.left === 280 && d.widths.right === 300 && d.open.model === true && d.open.zones === false, 'Default modes: ' + JSON.stringify(d));
['x', [], undefined, 5].forEach(junk => assert(dock.normalize(junk, known).docks.right.length === 5, 'Junk saved data gives the defaults'));

// Saved data from an older version (trays that no longer exist) or damaged: unknown dropped, duplicates keep the first place,
// missing trays return to their default dock.
const odd = dock.normalize({ docks: { left: ['pages', 'setup', 'pages'], right: ['export', 'model'], hidden: ['zones'] }, widths: { left: 9999, right: 'abc' }, scenes: 'thumb', pages: 'weird', open: { pages: false, model: 'yes' } }, known);
assert(odd.docks.left.join() === 'pages' && odd.docks.right.join() === 'model,layers,scenes' && odd.docks.hidden.join() === 'zones', 'Normalized placement: ' + JSON.stringify(odd.docks));
assert(odd.widths.left === dock.WIDTH_MAX && odd.widths.right === 300 && odd.scenes === 'thumb' && odd.pages === 'list' && odd.open.pages === false && odd.open.model === true, 'Bad widths, modes and flags fall back: ' + JSON.stringify(odd));

// Moves.
let c = dock.move(d, 'scenes', 'left');
assert(c.docks.left.join() === 'scenes' && !c.docks.right.includes('scenes') && d.docks.right.includes('scenes'), 'Move to another dock, original untouched');
c = dock.move(d, 'zones', 'right', 'model');
assert(c.docks.right[0] === 'zones', 'Move before another tray');
throws(() => dock.move(d, 'pages', 'top'), 'unknown dock');
throws(() => dock.move(d, 'ghost', 'left'), 'unknown tray');

// Show / hide.
c = dock.toggle(d, 'zones');
assert(dock.dockOf(c, 'zones') === 'hidden' && dock.dockOf(dock.toggle(c, 'zones'), 'zones') === 'right' && dock.dockOf(dock.toggle(c, 'zones', 'left'), 'zones') === 'left', 'Hide and show');
assert(dock.otherDock('left') === 'right' && dock.otherDock('right') === 'left', 'other dock');

// Widths between 220 and 520 px.
assert(dock.withWidth(d, 'left', 100).widths.left === 220 && dock.withWidth(d, 'right', 900).widths.right === 520 && dock.withWidth(d, 'right', 400).widths.right === 400, 'Width clamp');
throws(() => dock.withWidth(d, 'hidden', 300), 'width of the hidden dock');

console.log('PASS: Layout tray placement — LayOut-style default tray, old or damaged saved data, move between docks, show/hide, width limits, list/thumbnail modes');
