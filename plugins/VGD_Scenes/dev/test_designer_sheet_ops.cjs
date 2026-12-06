// Layout: page and view edits (pure). Run: node test_designer_sheet_ops.cjs
const path = require('path');
const ops = require(path.resolve(__dirname, '../runtime/vgd_scenes/designer/sheet_ops.js'));
const assert = (ok, text) => { if (!ok) throw Error(text); };
const throws = (fn, label) => { try { fn(); } catch (e) { return; } throw Error('Did not reject: ' + label); };
const view = (id, x, y) => ({ id, label: 'V' + id, name: 'V' + id, x, y, w: 100, h: 80, scale: 20, sheet: 1, extent_mm: [1000, 700] });
const plan = { paper: 'A3_L', sheets: [[view('1', 20, 10), view('2', 150, 10)], [view('3', 20, 10)]] };

let r = ops.addPage(plan, ['Mặt bằng'], 0);
assert(r.plan.sheets.length === 3 && r.plan.sheets[1].length === 0 && r.page === 1 && r.names.join('|') === 'Mặt bằng||' && plan.sheets.length === 2, 'Add a blank page after the current one: ' + JSON.stringify(r.names));
r = ops.deletePage(plan, ['A', 'B'], 0);
assert(r.plan.sheets.length === 1 && r.plan.sheets[0][0].id === '3' && r.names.join() === 'B' && r.page === 0, 'Delete a page with its views and its name');
throws(() => ops.deletePage({ sheets: [[]] }, [], 0), 'the last page');
r = ops.movePage(plan, ['A', 'B'], 1, -1);
assert(r.plan.sheets[0][0].id === '3' && r.names.join() === 'B,A' && r.page === 0, 'Move a page up with its name');
r = ops.movePage(plan, ['A', 'B'], 0, -1);
assert(r.plan === plan && r.page === 0, 'Moving the first page up changes nothing');
throws(() => ops.addPage({ sheets: Array.from({ length: 20 }, () => []) }, [], 0), 'more than 20 pages');
throws(() => ops.movePage(plan, [], 5, 1), 'page that does not exist');

// Cut from page 1, paste on page 2: same position, kept on the paper, only once on the drawing.
const cut = ops.removeView(plan, 0, '2');
assert(cut.entry.id === '2' && cut.plan.sheets[0].length === 1 && plan.sheets[0].length === 2, 'Cut takes the view off its page');
const pasted = ops.pasteView(cut.plan, 1, cut.entry, [420, 297]);
assert(pasted.plan.sheets[1].length === 2 && pasted.plan.sheets[1][1].x === 150 && pasted.plan.sheets[1][1].sheet === 2, 'Paste puts it on the other page at the same position');
throws(() => ops.pasteView(plan, 1, view('1', 0, 0), [420, 297]), 'a scene already on the drawing');
const far = ops.pasteView(cut.plan, 1, Object.assign({}, cut.entry, { x: 400 }), [420, 297]);
assert(far.plan.sheets[1][1].x === 320, 'A pasted view is kept on the paper: ' + far.plan.sheets[1][1].x);
throws(() => ops.removeView(plan, 0, '3'), 'view not on that page');

// Corner resize: the opposite corner stays, minimum size, kept on the paper.
const box = { x: 100, y: 50, w: 60, h: 40 };
let rb = ops.resizeBox(box, 'se', 20, 10, 10, [420, 297]);
assert(rb.x === 100 && rb.y === 50 && rb.w === 80 && rb.h === 50, 'SE corner grows the frame: ' + JSON.stringify(rb));
rb = ops.resizeBox(box, 'nw', 20, 15, 10, [420, 297]);
assert(rb.x === 120 && rb.y === 65 && rb.w === 40 && rb.h === 25, 'NW corner moves its own corner only: ' + JSON.stringify(rb));
rb = ops.resizeBox(box, 'ne', -200, -200, 10, [420, 297]);
assert(rb.x === 100 && rb.y === 0 && rb.w === 10 && rb.h === 90, 'Minimum size and paper edge hold: ' + JSON.stringify(rb));
rb = ops.resizeBox(box, 'sw', -500, 500, 10, [420, 297]);
assert(rb.x === 0 && rb.w === 160 && rb.y + rb.h === 297, 'The frame stays on the paper: ' + JSON.stringify(rb));
// Another scene in a frame: frame and scale kept, a scene already on the drawing refused.
const swapped = ops.swapScene(plan, 0, '1', { id: '9', name: 'Tủ_LEFT', role: 'VIEW', label: 'Tủ_LEFT', extent_mm: [500, 700] });
const s1 = swapped.plan.sheets[0][0], o1 = plan.sheets[0][0];
assert(s1.id === '9' && s1.label === 'Tủ_LEFT' && s1.extent_mm[1] === 700 && s1.x === o1.x && s1.w === o1.w && s1.scale === o1.scale && o1.id === '1', 'Swap keeps the frame: ' + JSON.stringify(s1));
throws(() => ops.swapScene(plan, 0, '1', { id: '2', label: 'Tủ_TOP' }), 'a scene already on the drawing');

console.log('PASS: Layout page and view edits — add, delete, move pages with their names, cut and paste a view between pages, corner resize, scene swap, limits');
