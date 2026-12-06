// Layout: tray placement rules (pure). Run: node test_designer_dock.cjs
const path = require('path');
const dock = require(path.resolve(__dirname, '../runtime/vgd_scenes/designer/dock.js'));
const assert = (ok, text) => { if (!ok) throw Error(text); };
const throws = (fn, label) => { try { fn(); } catch (e) { return; } throw Error('Did not reject: ' + label); };
const known = ['pages', 'scenes', 'model', 'setup', 'arrange', 'zones', 'texts', 'export'];

const d = dock.normalize(null, known);
assert(JSON.stringify(d.docks.left) === '["pages","scenes"]' && d.docks.right.length === 6 && d.docks.hidden.length === 0, 'Default placement: ' + JSON.stringify(d.docks));
assert(d.scenes === 'list' && d.widths.left === 260 && d.widths.right === 320 && d.open.pages === true && d.open.export === false, 'Default modes: ' + JSON.stringify(d));
assert(dock.normalize(undefined, known).docks.left.length === 2 && dock.normalize('x', known).docks.left.length === 2 && dock.normalize([], known).docks.left.length === 2, 'Junk saved data gives the defaults');

// Saved data from another version: unknown trays dropped, duplicates keep the first place, missing trays return to their dock.
const odd = dock.normalize({ docks: { left: ['setup', 'ghost', 'setup'], right: ['pages'], hidden: ['texts'] }, widths: { left: 9999, right: 'abc' }, scenes: 'weird', open: { setup: false, pages: 'yes' } }, known);
assert(JSON.stringify(odd.docks.left) === '["setup","scenes"]' && odd.docks.right.indexOf('pages') === 0 && odd.docks.hidden[0] === 'texts', 'Normalized placement: ' + JSON.stringify(odd.docks));
assert([].concat(odd.docks.left, odd.docks.right, odd.docks.hidden).sort().join() === known.slice().sort().join(), 'Every tray exactly once');
assert(odd.widths.left === dock.WIDTH_MAX && odd.widths.right === 320 && odd.scenes === 'list' && odd.open.setup === false && odd.open.pages === true, 'Bad widths, modes and flags fall back: ' + JSON.stringify(odd));

assert(dock.normalize({ scenes: 'thumb' }, known).scenes === 'thumb', 'The scene thumbnail mode is kept');

// Moves.
let c = dock.move(d, 'export', 'left', 'pages');
assert(c.docks.left[0] === 'export' && c.docks.right.indexOf('export') < 0 && d.docks.right.indexOf('export') >= 0, 'Move before another tray, original untouched');
c = dock.move(d, 'model', 'left');
assert(c.docks.left[c.docks.left.length - 1] === 'model', 'Move to the end of a dock');
c = dock.move(d, 'pages', 'right', 'model');
assert(c.docks.right[0] === 'pages' && dock.dockOf(c, 'pages') === 'right', 'Move across docks');
throws(() => dock.move(d, 'pages', 'top'), 'unknown dock');
throws(() => dock.move(d, 'ghost', 'left'), 'unknown tray');

// Show / hide.
c = dock.toggle(d, 'zones');
assert(dock.dockOf(c, 'zones') === 'hidden', 'Hide a shown tray');
assert(dock.dockOf(dock.toggle(c, 'zones'), 'zones') === 'right' && dock.dockOf(dock.toggle(c, 'zones', 'left'), 'zones') === 'left', 'Show a hidden tray on the asked dock, right by default');
assert(dock.otherDock('left') === 'right' && dock.otherDock('right') === 'left', 'other dock');

// Widths are kept between 220 and 520 px.
assert(dock.withWidth(d, 'left', 100).widths.left === 220 && dock.withWidth(d, 'right', 900).widths.right === 520 && dock.withWidth(d, 'right', 400).widths.right === 400, 'Width clamp');
throws(() => dock.withWidth(d, 'hidden', 300), 'width of the hidden dock');

console.log('PASS: Layout tray placement — defaults, damaged/old saved data, move between docks, show/hide, width limits');
