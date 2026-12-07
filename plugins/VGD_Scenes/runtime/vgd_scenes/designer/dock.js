// Layout: where each tray (panel) sits. Pure (no DOM), so node can test it: node dev/test_designer_dock.cjs
// A config is { docks: { left: [ids], right: [ids], hidden: [ids] }, open: { id: bool }, widths: { left, right }, scenes: 'list' | 'thumb', pages: 'list' | 'thumb' }.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDDock = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';
  var DOCKS = ['left', 'right', 'hidden'];
  var WIDTH_MIN = 220, WIDTH_MAX = 520;

  function defaults() {
    return {
      // LayOut's Default Tray sits on the right, the left dock starts empty.
      docks: { left: [], right: ['model', 'notes', 'layers', 'pages', 'scenes', 'zones'], hidden: [] },
      open: { model: true, notes: true, layers: true, pages: true, scenes: true, zones: false },
      widths: { left: 280, right: 300 }, scenes: 'list', pages: 'list'
    };
  }
  function clone(value) { return JSON.parse(JSON.stringify(value)); }
  function clampWidth(value, fallback) {
    var n = Number(value);
    return isFinite(n) && n > 0 ? Math.min(WIDTH_MAX, Math.max(WIDTH_MIN, Math.round(n))) : fallback;
  }

  // Rebuilds a config from saved data (which may be old, damaged or from another version): unknown trays are dropped,
  // a tray listed twice keeps its first place, a tray the saved data lacks goes to its default dock.
  function normalize(saved, known) {
    var base = defaults(), out = { docks: { left: [], right: [], hidden: [] }, open: {}, widths: {}, scenes: 'list', pages: 'list' };
    var seen = {};
    var data = saved && typeof saved === 'object' ? saved : {};
    DOCKS.forEach(function (dock) {
      var list = data.docks && Array.isArray(data.docks[dock]) ? data.docks[dock] : [];
      list.forEach(function (id) {
        if (known.indexOf(id) >= 0 && !seen[id]) { seen[id] = true; out.docks[dock].push(id); }
      });
    });
    DOCKS.forEach(function (dock) {
      base.docks[dock].forEach(function (id) {
        if (known.indexOf(id) >= 0 && !seen[id]) { seen[id] = true; out.docks[dock].push(id); }
      });
    });
    known.forEach(function (id) {
      if (!seen[id]) { seen[id] = true; out.docks.right.push(id); }
      var saved_open = data.open && typeof data.open[id] === 'boolean' ? data.open[id] : base.open[id];
      out.open[id] = typeof saved_open === 'boolean' ? saved_open : false;
    });
    out.widths.left = clampWidth(data.widths && data.widths.left, base.widths.left);
    out.widths.right = clampWidth(data.widths && data.widths.right, base.widths.right);
    ['scenes', 'pages'].forEach(function (key) { out[key] = data[key] === 'list' || data[key] === 'thumb' ? data[key] : base[key]; });
    return out;
  }

  function dockOf(config, id) {
    for (var i = 0; i < DOCKS.length; i += 1) if (config.docks[DOCKS[i]].indexOf(id) >= 0) return DOCKS[i];
    return null;
  }

  // Moves a tray to a dock, before `beforeId` (or at the end). Returns a new config.
  function move(config, id, dock, beforeId) {
    if (DOCKS.indexOf(dock) < 0) throw new Error('Vị trí bảng không hợp lệ.');
    if (!dockOf(config, id)) throw new Error('Bảng không tồn tại.');
    var next = clone(config);
    DOCKS.forEach(function (name) { next.docks[name] = next.docks[name].filter(function (item) { return item !== id; }); });
    var list = next.docks[dock], at = beforeId ? list.indexOf(beforeId) : -1;
    if (at >= 0) list.splice(at, 0, id); else list.push(id);
    return next;
  }

  // Shows a hidden tray (on `dock`, default the right) or hides a shown one.
  function toggle(config, id, dock) {
    return dockOf(config, id) === 'hidden' ? move(config, id, dock || 'right') : move(config, id, 'hidden');
  }

  function otherDock(dock) { return dock === 'left' ? 'right' : 'left'; }

  function withWidth(config, dock, width) {
    if (dock !== 'left' && dock !== 'right') throw new Error('Cạnh không hợp lệ.');
    var next = clone(config);
    next.widths[dock] = clampWidth(width, config.widths[dock]);
    return next;
  }

  return { DOCKS: DOCKS, WIDTH_MIN: WIDTH_MIN, WIDTH_MAX: WIDTH_MAX, defaults: defaults, normalize: normalize, dockOf: dockOf, move: move, toggle: toggle, otherDock: otherDock, withWidth: withWidth };
});
