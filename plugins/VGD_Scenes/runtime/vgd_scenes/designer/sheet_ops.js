// Layout: page and view edits on a plan, as in LayOut's Pages panel and Edit menu. Pure (no DOM), returns new objects.
// Run its test: node dev/test_designer_sheet_ops.cjs
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDSheetOps = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';
  var MAX_PAGES = 20;

  function copy(value) { return JSON.parse(JSON.stringify(value)); }
  function check(plan, index) {
    if (!plan || !Array.isArray(plan.sheets)) throw new Error('Chưa có bản dàn trang.');
    if (index !== undefined && !(index >= 0 && index < plan.sheets.length)) throw new Error('Trang không tồn tại.');
  }
  // Page names travel with their page; missing names stay empty (the automatic name is used).
  function names(list, count) { var out = Array.isArray(list) ? list.slice(0, count) : []; while (out.length < count) out.push(''); return out; }

  // A blank page after `index`. Returns { plan, names, page } (page = index of the new page).
  function addPage(plan, pageNames, index) {
    check(plan, index);
    if (plan.sheets.length >= MAX_PAGES) throw new Error('Tối đa ' + MAX_PAGES + ' trang.');
    var next = copy(plan), list = names(pageNames, plan.sheets.length);
    next.sheets.splice(index + 1, 0, []); list.splice(index + 1, 0, '');
    return { plan: next, names: list, page: index + 1 };
  }

  // Removes a page and its views. The last page cannot be removed.
  function deletePage(plan, pageNames, index) {
    check(plan, index);
    if (plan.sheets.length <= 1) throw new Error('Bản vẽ cần ít nhất một trang.');
    var next = copy(plan), list = names(pageNames, plan.sheets.length);
    next.sheets.splice(index, 1); list.splice(index, 1);
    return { plan: next, names: list, page: Math.min(index, next.sheets.length - 1) };
  }

  // Moves a page up (-1) or down (+1); at either end nothing changes.
  function movePage(plan, pageNames, index, step) {
    check(plan, index);
    var to = index + step, list = names(pageNames, plan.sheets.length);
    if (to < 0 || to >= plan.sheets.length) return { plan: plan, names: list, page: index };
    var next = copy(plan);
    var sheet = next.sheets.splice(index, 1)[0]; next.sheets.splice(to, 0, sheet);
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

  return { MAX_PAGES: MAX_PAGES, addPage: addPage, deletePage: deletePage, movePage: movePage, removeView: removeView, pasteView: pasteView };
});
