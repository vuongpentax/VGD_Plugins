// Layout: page and view edits on a plan, as in LayOut's Pages panel and Edit menu. Pure (no DOM), returns new objects.
// Run its test: node dev/test_designer_sheet_ops.cjs
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDSheetOps = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';
  var MAX_PAGES = 20, MAX_ITEMS = 60;

  function copy(value) { return JSON.parse(JSON.stringify(value)); }
  function check(plan, index) {
    if (!plan || !Array.isArray(plan.sheets)) throw new Error('Chưa có bản dàn trang.');
    if (index !== undefined && !(index >= 0 && index < plan.sheets.length)) throw new Error('Trang không tồn tại.');
  }
  // Notes (text, dimensions) are kept per page in plan.items, always one list per page.
  function withItems(plan) {
    var next = copy(plan);
    next.items = plan.sheets.map(function (sheet, index) { return plan.items && plan.items[index] ? copy(plan.items[index]) : []; });
    return next;
  }
  // Page names travel with their page; missing names stay empty (the automatic name is used).
  function names(list, count) { var out = Array.isArray(list) ? list.slice(0, count) : []; while (out.length < count) out.push(''); return out; }

  // A blank page after `index`. Returns { plan, names, page } (page = index of the new page).
  function addPage(plan, pageNames, index) {
    check(plan, index);
    if (plan.sheets.length >= MAX_PAGES) throw new Error('Tối đa ' + MAX_PAGES + ' trang.');
    var next = withItems(plan), list = names(pageNames, plan.sheets.length);
    next.sheets.splice(index + 1, 0, []); next.items.splice(index + 1, 0, []); list.splice(index + 1, 0, '');
    return { plan: next, names: list, page: index + 1 };
  }

  // Removes a page and its views. The last page cannot be removed.
  function deletePage(plan, pageNames, index) {
    check(plan, index);
    if (plan.sheets.length <= 1) throw new Error('Bản vẽ cần ít nhất một trang.');
    var next = withItems(plan), list = names(pageNames, plan.sheets.length);
    next.sheets.splice(index, 1); next.items.splice(index, 1); list.splice(index, 1);
    return { plan: next, names: list, page: Math.min(index, next.sheets.length - 1) };
  }

  // Moves a page up (-1) or down (+1); at either end nothing changes.
  function movePage(plan, pageNames, index, step) {
    check(plan, index);
    var to = index + step, list = names(pageNames, plan.sheets.length);
    if (to < 0 || to >= plan.sheets.length) return { plan: plan, names: list, page: index };
    var next = withItems(plan);
    var sheet = next.sheets.splice(index, 1)[0]; next.sheets.splice(to, 0, sheet);
    var notes = next.items.splice(index, 1)[0]; next.items.splice(to, 0, notes);
    var name = list.splice(index, 1)[0]; list.splice(to, 0, name);
    return { plan: next, names: list, page: to };
  }

  // Takes a view off its page. Returns { plan, entry } (entry for the clipboard).
  function removeView(plan, index, id) {
    check(plan, index);
    var at = plan.sheets[index].findIndex(function (entry) { return entry.id === id; });
    if (at < 0) throw new Error('View không có trên trang này.');
    var next = copy(plan), entry = next.sheets[index].splice(at, 1)[0];
    return { plan: next, entry: entry };
  }

  // Puts a view on a page at its old position, kept on the paper. A scene can only be on the drawing once.
  function pasteView(plan, index, entry, paper) {
    check(plan, index);
    var taken = plan.sheets.some(function (sheet) { return sheet.some(function (item) { return item.id === entry.id; }); });
    if (taken) throw new Error(entry.label + ' đã có trên bản vẽ.');
    var next = copy(plan), item = copy(entry);
    item.x = Math.round(Math.min(Math.max(0, item.x), Math.max(0, paper[0] - item.w)) * 10) / 10;
    item.y = Math.round(Math.min(Math.max(0, item.y), Math.max(0, paper[1] - item.h)) * 10) / 10;
    item.sheet = index + 1;
    next.sheets[index].push(item);
    return { plan: next };
  }

  // The next free code for a note ('n1', 'n2', ...), unique over the whole drawing.
  function newItemId(plan) {
    var top = 0;
    (plan.items || []).forEach(function (list) { list.forEach(function (item) { var m = /^n(\d+)$/.exec(item.id); if (m) top = Math.max(top, Number(m[1])); }); });
    return 'n' + (top + 1);
  }

  // Puts a note on a page. Returns { plan }.
  function addItem(plan, index, item) {
    check(plan, index);
    var next = withItems(plan);
    if (next.items[index].length >= MAX_ITEMS) throw new Error('Tối đa ' + MAX_ITEMS + ' ghi chú mỗi trang.');
    next.items[index].push(copy(item));
    return { plan: next };
  }

  // Takes a note off a page. Returns { plan, item } (item for the clipboard).
  function removeItem(plan, index, id) {
    check(plan, index);
    var next = withItems(plan), at = next.items[index].findIndex(function (item) { return item.id === id; });
    if (at < 0) throw new Error('Ghi chú không có trên trang này.');
    return { plan: next, item: next.items[index].splice(at, 1)[0] };
  }

  // A frame dragged by one corner ('nw', 'ne', 'sw', 'se') by dx, dy paper mm: the opposite corner stays put,
  // the size stays at least `min` mm and the frame stays on the paper. Returns { x, y, w, h } rounded to 0.1 mm.
  function resizeBox(box, corner, dx, dy, min, paper) {
    var left = box.x, top = box.y, right = box.x + box.w, bottom = box.y + box.h;
    if (corner.indexOf('w') >= 0) left = Math.min(Math.max(0, left + dx), right - min); else right = Math.max(Math.min(paper[0], right + dx), left + min);
    if (corner.indexOf('n') >= 0) top = Math.min(Math.max(0, top + dy), bottom - min); else bottom = Math.max(Math.min(paper[1], bottom + dy), top + min);
    var r = function (v) { return Math.round(v * 10) / 10; };
    return { x: r(left), y: r(top), w: r(right - left), h: r(bottom - top) };
  }

  // Shows another scene in a view frame, as LayOut's scene list for a viewport: the frame and scale stay, the scene changes.
  function swapScene(plan, index, id, item) {
    check(plan, index);
    if (item.id !== id && plan.sheets.some(function (sheet) { return sheet.some(function (e) { return e.id === item.id; }); })) throw new Error(item.label + ' đã có trên bản vẽ.');
    var next = copy(plan), entry = next.sheets[index].find(function (e) { return e.id === id; });
    if (!entry) throw new Error('View không có trên trang này.');
    ['id', 'name', 'role', 'label', 'extent_mm'].forEach(function (key) { entry[key] = item[key]; });
    if (item.caption !== undefined) entry.caption = item.caption;
    return { plan: next };
  }

  return { withItems: withItems, newItemId: newItemId, addItem: addItem, removeItem: removeItem, MAX_ITEMS: MAX_ITEMS, resizeBox: resizeBox, swapScene: swapScene, MAX_PAGES: MAX_PAGES, addPage: addPage, deletePage: deletePage, movePage: movePage, removeView: removeView, pasteView: pasteView };
});
