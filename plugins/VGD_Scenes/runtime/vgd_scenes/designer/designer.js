'use strict';
// VGD Layout: arranged and named like LayOut (menus, main toolbar, Default Tray, Document Setup, Pages panel, status bar).
// Every [data-cmd] button (menus, toolbar, panel bars) runs through run(); Ruby is reached only by send().
document.addEventListener('DOMContentLoaded', () => {
  const $ = id => document.getElementById(id);
  const SIDES = ['top', 'bottom', 'left', 'right'];
  const SIDE_IDS = { top: 'mTop', bottom: 'mBottom', left: 'mLeft', right: 'mRight' };
  const SCALES = [1, 2, 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200];
  const PX_PER_MM = 96 / 25.4;          // LayOut shows 100% as real size on a 96 dpi screen
  const ZOOM_MIN = 0.4, ZOOM_MAX = 12;  // pixels per paper mm
  let state = null, plan = null, page = 0, stale = false, busy = false, exported = false;
  let edited = false, unsaved = false;
  let dimDraft = null, draftStart = null;       // Dimension tool: the line being drawn (paper mm) and where the pointer went down (screen px)
  let history = [], at = -1, swapping = null;   // Undo/Redo snapshots of the pages; swapping: the view whose scene is being changed  // edited: pages changed by hand since the auto layout; unsaved: changes not yet saved in the model
  let names = [], autos = [];           // per page: name typed by hand, automatic name from the last plan
  let zones = [], selected = null;      // selected: { type: 'view', id } or { type: 'zone', index }
  let clip = null;                      // Edit > Cut: { type: 'view', entry } or { type: 'zone', zone }
  let views = {}, geoms = {}, requested = new Set(), redrawTimer = null;
  let tool = 'select', zoomK = null, ui = null, showMargins = true;    // zoomK: pixels per paper mm, null = fit the page
  VGDTheme.start({ key: 'VGD.Scenes.Theme', button: $('theme') });

  const status = (text, error) => { $('status').textContent = text || 'Thao tác không thành công.'; $('status').classList.toggle('error', !!error); };
  const paperSize = () => (state && state.papers[$('paper').value]) || [420, 297];
  const margins = () => Object.fromEntries(SIDES.map(side => [side, Number($(SIDE_IDS[side]).value) || 0]));
  const selectedIds = () => [...document.querySelectorAll('#scenes input:checked')].map(box => box.value);
  const entries = () => (plan && plan.sheets[page]) || [];
  const round1 = value => Math.round(value * 10) / 10;
  const DEFAULT_COLOR = '#000000';
  const PT_MM = 25.4 / 72;              // one typographic point in mm
  const SVG_NS = 'http://www.w3.org/2000/svg';
  const itemsOf = () => (plan && plan.items && plan.items[page]) || [];
  const noteById = id => itemsOf().find(item => item.id === id) || null;
  const cmdButtons = cmd => document.querySelectorAll('[data-cmd="' + cmd + '"]');
  const pageName = index => names[index] || autos[index] || 'Trang ' + (index + 1);

  function collectDoc() {
    return { v: 1, paper: $('paper').value, margins: margins(), scale_set: $('scaleSet').value, one_per_sheet: $('onePer').checked, zones: zones.map(z => ({ ...z })),
      ids: selectedIds(), project: $('project').value, page_names: names.slice(0, 20), name: $('name').value, pdf: $('pdf').checked, dims: $('dims').checked, render: $('render').value,
      auto_dim: $('autoDim').value, dim_min_mm: Number($('dimMin').value) || 10, dim_exclude_tags: $('dimTags').value.split(',').map(t => t.trim()).filter(Boolean) };
  }
  function send(action, extra) {
    if (!state || busy) return;
    if (!window.sketchup) { status('Bản xem trước: thao tác thực hiện trong SketchUp.'); return; }
    busy = true; enable();
    window.sketchup.action(JSON.stringify({ action, model: state.model, ...extra }));
  }
  // Greys out what cannot run now, as LayOut does in its menus.
  function enable() {
    const item = selectedItem(), many = plan ? plan.sheets.length : 0, aligns = !!item && selected.type !== 'item';
    const can = {
      undo: at > 0, redo: at < history.length - 1,
      plan: !busy && !!state && selectedIds().length > 0, save: !busy && !!state, setup: !!state, export: !!plan && !stale,
      openPdf: exported && !busy, openLayout: exported && !busy, cut: !!item, delete: !!item, paste: !!clip && (clip.type === 'zone' || !!plan), selectNone: !!selected,
      addPage: !!plan && many < VGDSheetOps.MAX_PAGES, deletePage: many > 1, pageUp: !!plan && page > 0, pageDown: !!plan && page < many - 1,
      prevPage: !!plan && page > 0, nextPage: !!plan && page < many - 1,
      alignLeft: aligns, alignHcenter: aligns, alignRight: aligns, alignTop: aligns, alignVcenter: aligns, alignBottom: aligns
    };
    Object.entries(can).forEach(([cmd, ok]) => cmdButtons(cmd).forEach(button => { button.disabled = !ok; }));
    $('export').disabled = busy || !plan || stale;
  }
  function markStale() { if (plan) { stale = true; $('stale').hidden = false; } exported = false; dirty(); drawStage(); }
  function dirty() { unsaved = true; $('unsaved').hidden = false; commit(); }
  // ---- Undo/Redo (Edit menu): snapshots of the pages, names and zones after each change, at most 60.
  const snapshot = () => JSON.stringify({ plan, names, page, zones, edited });
  function commit() {
    const now = snapshot(); if (history[at] === now) return;
    history = history.slice(0, at + 1); history.push(now);
    if (history.length > 60) history.shift();
    at = history.length - 1;
  }
  function resetHistory() { history = [snapshot()]; at = 0; }
  function restore(index) {
    if (index < 0 || index >= history.length) return;
    // Undo shows the page where the undone change was made, Redo the page of the restored state.
    const shown = JSON.parse(history[index < at ? at : index]).page, data = JSON.parse(history[index]); at = index;
    plan = data.plan; names = data.names; zones = data.zones; edited = data.edited; page = Math.min(shown, plan ? plan.sheets.length - 1 : 0);
    selected = null; exported = false; unsaved = true; $('unsaved').hidden = false;
    drawZones(); drawStage();
  }
  function saved() { unsaved = false; $('unsaved').hidden = true; }
  function handEdit() { edited = true; exported = false; dirty(); }

  function applyDoc(doc) {
    $('paper').value = doc.paper; $('scaleSet').value = doc.scale_set; $('onePer').checked = doc.one_per_sheet;
    SIDES.forEach(side => { $(SIDE_IDS[side]).value = doc.margins[side]; });
    syncPreset();
    $('project').value = doc.project; $('name').value = doc.name; $('pdf').checked = doc.pdf; $('dims').checked = doc.dims; $('render').value = doc.render;
    $('autoDim').value = doc.auto_dim || 'off'; $('dimMin').value = doc.dim_min_mm || 10; $('dimTags').value = (doc.dim_exclude_tags || []).join(', ');
    zones = doc.zones.map(z => ({ ...z })); names = (doc.page_names || []).slice(); autos = [];
    drawScenes(doc.ids); drawZones();
  }
  function syncPreset() {
    const iso = state.presets.iso, now = margins();
    $('preset').value = SIDES.every(side => iso[side] === now[side]) ? 'iso' : 'custom';
  }

  // ---- Scenes panel: list or thumbnails (the scenes the auto layout uses).
  const THUMB_W = 180, THUMB_H = 120;
  function drawScenes(ids) {
    ids = ids || selectedIds();
    const box = $('scenes'), thumbs = ui.scenes === 'thumb'; box.replaceChildren(); box.classList.toggle('thumbs', thumbs);
    $('scList').classList.toggle('on', !thumbs); $('scThumb').classList.toggle('on', thumbs);
    state.scenes.forEach(scene => {
      const label = document.createElement('label'), input = document.createElement('input'), text = document.createElement('span');
      input.type = 'checkbox'; input.className = 'vgd-checkbox'; input.value = scene.id; input.checked = ids.includes(scene.id);
      text.textContent = scene.name;
      if (thumbs) {
        label.className = 'scene-card' + (input.checked ? ' on' : ''); label.title = scene.name;
        const view = views[scene.id], data = view && geoms[view.key], canvas = document.createElement('canvas');
        canvas.width = THUMB_W; canvas.height = THUMB_H;
        let drawn = false;
        try { drawn = !!(data && window.VGDViewer && VGDViewer.drawFit(canvas, view, view.key, data)); } catch (error) { drawn = false; }
        let picture = canvas;
        if (!drawn) { picture = document.createElement('div'); picture.className = 'blank'; picture.textContent = view || requested.has(scene.id) ? 'Không có hình' : '…'; }
        const caption = document.createElement('span'); caption.className = 'cap'; const name = document.createElement('em'); name.textContent = scene.name;
        caption.append(input, name); label.append(picture, caption);
      } else { label.append(input, text); }
      box.append(label);
      input.addEventListener('change', () => { label.classList.toggle('on', input.checked); $('sceneCount').textContent = '(' + selectedIds().length + ' đã chọn)'; markStale(); });
    });
    $('sceneCount').textContent = '(' + selectedIds().length + ' đã chọn)';
    if (!state.scenes.length) { const hint = document.createElement('p'); hint.className = 'hint'; hint.textContent = 'Chưa có scene do VGD tạo. Tạo scene ở bảng VGD Scenes trước.'; box.append(hint); }
    if (thumbs) fetchSceneViews();
  }
  // Thumbnails need the model of every listed scene: asked in groups of 20, only once per scene.
  function fetchSceneViews() {
    if (!state || !window.sketchup) return;
    const missing = state.scenes.map(scene => scene.id).filter(id => !views[id] && !requested.has(id));
    for (let i = 0; i < missing.length; i += 20) {
      const group = missing.slice(i, i + 20); group.forEach(id => requested.add(id));
      window.sketchup.action(JSON.stringify({ action: 'geometry', model: state.model, ids: group }));
    }
  }
  $('scList').addEventListener('click', () => { ui.scenes = 'list'; saveUi(); drawScenes(); });
  $('scThumb').addEventListener('click', () => { ui.scenes = 'thumb'; saveUi(); drawScenes(); });

  // ---- Free-space zones: numeric fields in the tray, boxes on the paper.
  function drawZones() {
    const list = $('zones'); list.replaceChildren();
    zones.forEach((zone, index) => {
      const row = document.createElement('div'); row.className = 'zone';
      const name = document.createElement('input'); name.className = 'zname'; name.value = zone.name; name.maxLength = 40;
      const del = document.createElement('button'); del.className = 'zdel'; del.textContent = '×'; del.title = 'Xóa vùng chừa'; del.setAttribute('aria-label', 'Xóa vùng chừa ' + zone.name);
      name.addEventListener('change', () => { zone.name = name.value; drawStage(); });
      del.addEventListener('click', () => removeZone(index));
      row.append(name, del);
      ['x', 'y', 'w', 'h'].forEach(key => {
        const input = document.createElement('input'); input.type = 'number'; input.step = '1'; input.value = zone[key]; input.title = { x: 'X (mm)', y: 'Y (mm)', w: 'Rộng (mm)', h: 'Cao (mm)' }[key];
        input.setAttribute('aria-label', input.title);
        input.addEventListener('change', () => { zone[key] = Number(input.value) || 0; clampZone(zone); input.value = zone[key]; markStale(); });
        row.append(input);
      });
      list.append(row);
    });
  }
  function removeZone(index) {
    const zone = zones.splice(index, 1)[0];
    if (selected && selected.type === 'zone') selected = null;
    drawZones(); markStale();
    return zone;
  }
  function clampZone(zone) {
    const paper = paperSize();
    zone.w = Math.min(Math.max(5, zone.w), paper[0]); zone.h = Math.min(Math.max(5, zone.h), paper[1]);
    zone.x = round1(Math.min(Math.max(0, zone.x), paper[0] - zone.w)); zone.y = round1(Math.min(Math.max(0, zone.y), paper[1] - zone.h));
  }
  function clampEntry(entry) {
    const paper = paperSize();
    entry.x = round1(Math.min(Math.max(0, entry.x), Math.max(0, paper[0] - entry.w))); entry.y = round1(Math.min(Math.max(0, entry.y), Math.max(0, paper[1] - entry.h)));
  }
  function overlap(a, b) { return a.x < b.x + b.w - 1e-6 && b.x < a.x + a.w - 1e-6 && a.y < b.y + b.h - 1e-6 && b.y < a.y + a.h - 1e-6; }
  function selectedItem() {
    if (!selected) return null;
    if (selected.type === 'view') return entries().find(entry => entry.id === selected.id) || null;
    if (selected.type === 'item') return noteById(selected.id);
    return zones[selected.index] || null;
  }

  // ---- The paper on the board.
  function fitK() {
    const work = $('work'), paper = paperSize();
    return Math.max(0.2, Math.min((work.clientWidth - 72) / paper[0], (work.clientHeight - 72) / paper[1]));
  }
  const currentK = () => zoomK || fitK();
  function drawStage() {
    const stage = $('stage'); stage.replaceChildren();
    const paper = paperSize(), m = margins(), k = currentK();
    stage.style.width = Math.round(paper[0] * k) + 'px'; stage.style.height = Math.round(paper[1] * k) + 'px';
    if (showMargins) {
      const frame = document.createElement('div'); frame.className = 'frame';
      frame.style.left = m.left * k + 'px'; frame.style.top = m.top * k + 'px'; frame.style.width = Math.max(0, paper[0] - m.left - m.right) * k + 'px'; frame.style.height = Math.max(0, paper[1] - m.top - m.bottom) * k + 'px';
      stage.append(frame);
    }
    const list = entries();
    zones.forEach((zone, index) => {
      const box = document.createElement('div'); box.className = 'zone-box' + (list.some(entry => overlap(entry, zone)) ? ' warn' : '') + (selected && selected.type === 'zone' && selected.index === index ? ' sel' : ''); box.textContent = zone.name;
      place(box, zone, k); stage.append(box);
      if (box.classList.contains('sel')) addHandles(box, { type: 'zone', index }, zone, k);
      box.addEventListener('pointerdown', event => pick(event, { type: 'zone', index }, zone, box, k));
    });
    list.forEach(entry => {
      if (!layerShown(entry.layer)) return;
      const box = document.createElement('div'); box.className = 'view-box' + (selected && selected.type === 'view' && selected.id === entry.id ? ' sel' : ''); box.textContent = entry.label + ' 1:' + entry.scale;
      box.dataset.id = entry.id; place(box, entry, k); stage.append(box);
      if (box.classList.contains('sel')) addHandles(box, { type: 'view', id: entry.id }, entry, k);
      if (!drawModel(box, entry)) try {
        const rect = VGDOrtho.objectRect(entry), obj = document.createElement('div'); obj.className = 'obj';
        obj.style.left = (rect.x - entry.x) * k + 'px'; obj.style.top = (rect.y - entry.y) * k + 'px'; obj.style.width = rect.w * k + 'px'; obj.style.height = rect.h * k + 'px'; box.append(obj);
      } catch (error) { /* the view has no recorded size: only its frame is drawn */ }
      box.addEventListener('pointerdown', event => pick(event, { type: 'view', id: entry.id }, entry, box, k));
    });
    list.forEach(entry => {
      const text = captionOf(entry); if (!text || !layerShown(entry.cap_layer)) return;
      const cap = document.createElement('div'); cap.className = 'cap-box'; cap.textContent = text; cap.style.color = entry.cap_color || DEFAULT_COLOR;
      cap.style.left = entry.x * k + 'px'; cap.style.top = Math.min(entry.y + entry.h + 1, paper[1] - 6) * k + 'px'; cap.style.maxWidth = Math.max(10, paper[0] - entry.x) * k + 'px';
      cap.style.fontSize = (entry.cap_size || 10) * PT_MM * k + 'px'; stage.append(cap);
    });
    itemsOf().filter(item => item.type === 'text' && layerShown(item.layer)).forEach(item => {
      const box = document.createElement('div'); box.className = 'note-box' + (selected && selected.type === 'item' && selected.id === item.id ? ' sel' : ''); box.dataset.note = item.id;
      box.textContent = expandAuto(item.text, page); box.style.left = item.x * k + 'px'; box.style.top = item.y * k + 'px'; box.style.fontSize = item.size * PT_MM * k + 'px'; box.style.color = item.color || DEFAULT_COLOR;
      stage.append(box); box.addEventListener('pointerdown', event => pickNote(event, item, k));
    });
    renderDims(k);
    drawPages(); drawViewTray(); drawNoteTray(); drawLayers(); drawTexts(); drawMeasure(); fetchGeometry(list); enable();
    const match = [...$('zoom').options].find(option => option.value !== 'fit' && zoomK && Math.abs(Number(option.value) * PX_PER_MM - zoomK) < 0.01);
    $('zoom').value = match ? match.value : 'fit';
    if (zoomK && !match) $('zoom').options[0].textContent = Math.round(zoomK / PX_PER_MM * 100) + '%'; else $('zoom').options[0].textContent = 'Zoom to Fit';
  }
  function place(box, item, k) { box.style.left = item.x * k + 'px'; box.style.top = item.y * k + 'px'; box.style.width = item.w * k + 'px'; box.style.height = item.h * k + 'px'; }

  // The model of a scene inside its viewport, when its geometry is here. Pixels follow the box so the paper scale is exact.
  function drawModel(box, entry) {
    const view = views[entry.id], data = view && geoms[view.key];
    if (!data || !window.VGDViewer) return false;
    const canvas = document.createElement('canvas'), ratio = window.devicePixelRatio || 1, k = box.offsetWidth / entry.w;
    canvas.width = Math.max(1, Math.round(entry.w * k * ratio)); canvas.height = Math.max(1, Math.round(entry.h * k * ratio));
    canvas.style.cssText = 'position:absolute;left:0;top:0;width:100%;height:100%;pointer-events:none';
    let ok = false;
    try { ok = VGDViewer.draw(canvas, entry, view, view.key, data); } catch (error) { ok = false; }
    if (ok) box.prepend(canvas);
    return ok;
  }
  function fetchGeometry(list) {
    const missing = list.map(entry => entry.id).filter(id => !views[id] && !requested.has(id));
    if (!missing.length || !state || !window.sketchup) return;
    missing.forEach(id => requested.add(id));
    window.sketchup.action(JSON.stringify({ action: 'geometry', model: state.model, ids: missing }));
  }

  // ---- Selecting and moving (Select tool); the Pan tool drags the board instead.
  function pick(event, what, item, box, k) {
    if (tool !== 'select' || event.button !== 0) return;
    if (what.type === 'view' && layerLocked(item.layer)) { status('View nằm trên layer đã khóa.', true); return; }
    event.preventDefault(); event.stopPropagation(); box.setPointerCapture(event.pointerId);
    const first = !(selected && JSON.stringify(selected) === JSON.stringify(what));
    if (first) {
      document.querySelectorAll('#stage .sel').forEach(el => el.classList.remove('sel')); document.querySelectorAll('#stage .handle').forEach(el => el.remove());
      selected = what; box.classList.add('sel'); addHandles(box, what, item, k); renderDims(k); drawMeasure(); drawViewTray(); drawNoteTray(); enable();
    }
    const sx = event.clientX, sy = event.clientY, bx = item.x, by = item.y; let moved = false;
    const clamp = what.type === 'zone' ? () => clampZone(item) : () => clampEntry(item);
    const move = e => {
      if (!moved && Math.hypot(e.clientX - sx, e.clientY - sy) < 3) return;
      item.x = bx + (e.clientX - sx) / k; item.y = by + (e.clientY - sy) / k; clamp(); place(box, item, k); moved = true; drawMeasure();
    };
    const up = () => {
      box.removeEventListener('pointermove', move); box.removeEventListener('pointerup', up); box.removeEventListener('pointercancel', up);
      if (moved) { if (what.type === 'zone') { drawZones(); markStale(); } else { handEdit(); drawStage(); } }
    };
    box.addEventListener('pointermove', move); box.addEventListener('pointerup', up); box.addEventListener('pointercancel', up);
  }
  // Corner handles of the selection: drag to resize the frame (the model keeps its scale, as Preserve Scale on Resize).
  function addHandles(box, what, item, k) {
    ['nw', 'ne', 'sw', 'se'].forEach(corner => {
      const handle = document.createElement('i'); handle.className = 'handle ' + corner; handle.title = 'Kéo để đổi cỡ khung';
      handle.addEventListener('pointerdown', event => resize(event, corner, what, item, box, k));
      box.append(handle);
    });
  }
  function resize(event, corner, what, item, box, k) {
    if (tool !== 'select' || event.button !== 0) return;
    event.preventDefault(); event.stopPropagation(); event.target.setPointerCapture(event.pointerId);
    const handle = event.target, sx = event.clientX, sy = event.clientY, start = { x: item.x, y: item.y, w: item.w, h: item.h };
    const min = what.type === 'zone' ? 5 : 10;
    const move = e => { Object.assign(item, VGDSheetOps.resizeBox(start, corner, (e.clientX - sx) / k, (e.clientY - sy) / k, min, paperSize())); place(box, item, k); drawMeasure(); };
    const up = () => {
      handle.removeEventListener('pointermove', move); handle.removeEventListener('pointerup', up); handle.removeEventListener('pointercancel', up);
      if (item.x === start.x && item.y === start.y && item.w === start.w && item.h === start.h) return;
      if (what.type === 'zone') { drawZones(); markStale(); return; }
      handEdit(); drawStage();
      try {
        const rect = VGDOrtho.objectRect(item);
        if (rect.w > item.w + 0.05 || rect.h > item.h + 0.05) status(item.label + ': khung nhỏ hơn vật thể ở 1:' + item.scale + ', phần ngoài khung sẽ bị cắt.', true);
      } catch (error) { /* no recorded size: nothing to compare */ }
    };
    handle.addEventListener('pointermove', move); handle.addEventListener('pointerup', up); handle.addEventListener('pointercancel', up);
  }
  // Double-click a view: choose another scene for that frame.
  $('stage').addEventListener('dblclick', event => {
    const box = event.target.closest('.view-box'); if (!box || tool !== 'select' || !state) return;
    const taken = new Set(plan.sheets.flat().map(entry => entry.id)), id = box.dataset.id;
    const free = state.scenes.filter(scene => scene.id === id || !taken.has(scene.id));
    if (free.length < 2) { status('Không còn scene nào chưa có trên bản vẽ.', true); return; }
    $('swapScene').replaceChildren(...free.map(scene => new Option(scene.name, scene.id))); $('swapScene').value = id;
    swapping = { page, id }; openModal('sceneDlg');
  });
  $('swapCancel').addEventListener('click', () => { swapping = null; closeModal('sceneDlg'); });
  $('swapOk').addEventListener('click', () => {
    closeModal('sceneDlg');
    if (!swapping || $('swapScene').value === swapping.id) { swapping = null; return; }
    send('item', { id: $('swapScene').value });
  });
  // ---- Notes: captions, Text and Dimension.
  const CAPTION_NAMES = { FRONT: 'Mặt đứng trước', BACK: 'Mặt đứng sau', LEFT: 'Mặt đứng trái', RIGHT: 'Mặt đứng phải', TOP: 'Mặt bằng', BOTTOM: 'Mặt bằng trần', ISO: 'Phối cảnh' };
  const defaultCaption = (role, label) => role === 'SECTION' ? ('Mặt cắt ' + label).trim() : (CAPTION_NAMES[String(label).toUpperCase()] || String(label));
  // The text under a view, as SheetBuilder writes it: the typed caption and the scale, or the old "name  scale" when no caption was set.
  function captionOf(entry) {
    const scale = '1:' + entry.scale;
    if (entry.caption == null) return entry.label + '  ' + scale;
    return [entry.caption, entry.show_scale === false ? '' : scale].filter(Boolean).join('  ');
  }
  // LayOut fills auto-text words in; the dialog shows a trial value.
  function expandAuto(text, index) {
    const now = new Date(), date = [now.getDate(), now.getMonth() + 1, now.getFullYear()].map((v, i) => i < 2 ? String(v).padStart(2, '0') : v).join('/');
    const file = $('name').value.trim() || (state && state.title) || '';
    const values = { PageNumber: String(index + 1), PageCount: String(plan ? plan.sheets.length : 1), PageName: pageName(index), FileName: file, Date: date };
    return text.replace(/<(PageNumber|PageCount|PageName|FileName|Date)>/g, (whole, word) => values[word]);
  }
  const paperPoint = (event, k) => {
    const rect = $('stage').getBoundingClientRect(), paper = paperSize();
    return [round1(Math.min(Math.max(0, (event.clientX - rect.left) / k), paper[0])), round1(Math.min(Math.max(0, (event.clientY - rect.top) / k), paper[1]))];
  };
  // Dimensions catch the corners of a view's frame and of its object, within 10 screen pixels.
  function snapPoint(point, k) {
    let best = point, gap = 10 / k;
    entries().forEach(entry => {
      const spots = [[entry.x, entry.y], [entry.x + entry.w, entry.y], [entry.x, entry.y + entry.h], [entry.x + entry.w, entry.y + entry.h]];
      try { const r = VGDOrtho.objectRect(entry); spots.push([r.x, r.y], [r.x + r.w, r.y], [r.x, r.y + r.h], [r.x + r.w, r.y + r.h]); } catch (error) { /* no recorded size */ }
      spots.forEach(spot => { const d = Math.hypot(spot[0] - point[0], spot[1] - point[1]); if (d < gap) { gap = d; best = [round1(spot[0]), round1(spot[1])]; } });
    });
    return best;
  }
  const scaleAt = (x, y) => { const hit = entries().find(entry => x >= entry.x && x <= entry.x + entry.w && y >= entry.y && y <= entry.y + entry.h); return hit ? hit.scale : 1; };
  function svgEl(name, attrs) { const el = document.createElementNS(SVG_NS, name); Object.entries(attrs || {}).forEach(([key, value]) => el.setAttribute(key, value)); return el; }
  // One dimension: extension lines, the line at the offset with ticks, and the value (paper length x scale) along it.
  function dimGroup(item, kind, k) {
    const { x1, y1, x2, y2, offset } = item, dx = x2 - x1, dy = y2 - y1, len = Math.hypot(dx, dy) || 1, nx = -dy / len, ny = dx / len, ux = dx / len, uy = dy / len;
    const q1 = [x1 + nx * offset, y1 + ny * offset], q2 = [x2 + nx * offset, y2 + ny * offset], over = offset === 0 ? 0 : Math.sign(offset) * 1.5;
    const group = svgEl('g', { class: kind || '', style: '--dc:' + (item.color || DEFAULT_COLOR) + ';--dw:' + Math.max(1, (item.weight || 0.5) * PT_MM * k).toFixed(2) + 'px' }), line = (a, b, cls) => svgEl('line', { x1: a[0], y1: a[1], x2: b[0], y2: b[1], class: cls || 'ln' });
    group.append(line([x1, y1], [q1[0] + nx * over, q1[1] + ny * over]), line([x2, y2], [q2[0] + nx * over, q2[1] + ny * over]), line(q1, q2));
    [q1, q2].forEach(q => { const t = 1.4 / Math.SQRT2; group.append(line([q[0] - (ux + nx) * t, q[1] - (uy + ny) * t], [q[0] + (ux + nx) * t, q[1] + (uy + ny) * t])); });
    let angle = Math.atan2(dy, dx) * 180 / Math.PI; if (angle > 90) angle -= 180; else if (angle <= -90) angle += 180;
    const label = svgEl('text', { transform: 'translate(' + (q1[0] + q2[0]) / 2 + ' ' + (q1[1] + q2[1]) / 2 + ') rotate(' + angle + ')', dy: -0.8 });
    label.textContent = String(Math.round(len * item.scale)); label.style.fontSize = (item.size || 8) * PT_MM + 'px'; group.append(label);
    if (kind !== 'draft') {
      const hit = line(q1, q2, 'hit'); group.append(hit); hit.addEventListener('pointerdown', event => pickNote(event, item, k));
      const spine = line([x1, y1], [x2, y2], 'hit'); group.append(spine); spine.addEventListener('pointerdown', event => pickNote(event, item, k));
    }
    if (kind === 'on') [['1', x1, y1], ['2', x2, y2]].forEach(([end, x, y]) => {
      const dot = svgEl('circle', { cx: x, cy: y, r: 4 / k, class: 'end' }); group.append(dot); dot.addEventListener('pointerdown', event => dragEnd(event, item, end, k));
    });
    return group;
  }
  // Corners of a line, dimension or rectangle: the two ends that can be dragged.
  const endPoint = (item, end) => item.type === 'rect' ? (end === '1' ? [item.x, item.y] : [item.x + item.w, item.y + item.h]) : [item['x' + end], item['y' + end]];
  // Moves one end to p (a rectangle keeps the opposite corner and may not shrink below 1 mm). Returns false when it would be too small.
  function setEnd(item, end, p) {
    if (item.type === 'rect') {
      const fx = end === '1' ? item.x + item.w : item.x, fy = end === '1' ? item.y + item.h : item.y;
      if (Math.abs(p[0] - fx) < 1 || Math.abs(p[1] - fy) < 1) return false;
      item.x = round1(Math.min(p[0], fx)); item.y = round1(Math.min(p[1], fy)); item.w = round1(Math.abs(p[0] - fx)); item.h = round1(Math.abs(p[1] - fy)); return true;
    }
    const other = end === '1' ? '2' : '1';
    if (Math.hypot(p[0] - item['x' + other], p[1] - item['y' + other]) < 1) return false;
    item['x' + end] = p[0]; item['y' + end] = p[1]; return true;
  }
  // A line or a rectangle drawn on the page, in the colour and weight of the item (a rectangle is filled when it has a fill).
  function shapeGroup(item, kind, k) {
    const weight = Math.max(1, (item.weight || 0.5) * PT_MM * k).toFixed(2);
    const group = svgEl('g', { class: kind || '', style: '--dc:' + (item.color || DEFAULT_COLOR) + ';--dw:' + weight + 'px' });
    const shape = item.type === 'rect' || (kind === 'draft' && item.kind === 'rect');
    let a, b;
    if (shape) {
      const x = kind === 'draft' ? Math.min(item.x1, item.x2) : item.x, y = kind === 'draft' ? Math.min(item.y1, item.y2) : item.y;
      const w = kind === 'draft' ? Math.abs(item.x2 - item.x1) : item.w, h = kind === 'draft' ? Math.abs(item.y2 - item.y1) : item.h;
      const body = svgEl('rect', { x, y, width: w, height: h, class: 'ln' }); if (item.fill) body.style.fill = item.fill; group.append(body);
      a = [x, y]; b = [x + w, y + h];
      if (kind !== 'draft') { const hit = svgEl('rect', { x, y, width: w, height: h, class: item.fill ? 'hitfill' : 'hit' }); group.append(hit); hit.addEventListener('pointerdown', event => pickNote(event, item, k)); }
    } else {
      a = [item.x1, item.y1]; b = [item.x2, item.y2];
      group.append(svgEl('line', { x1: a[0], y1: a[1], x2: b[0], y2: b[1], class: 'ln' }));
      if (kind !== 'draft') { const hit = svgEl('line', { x1: a[0], y1: a[1], x2: b[0], y2: b[1], class: 'hit' }); group.append(hit); hit.addEventListener('pointerdown', event => pickNote(event, item, k)); }
    }
    if (kind === 'on') [['1', a], ['2', b]].forEach(([end, p]) => {
      const dot = svgEl('circle', { cx: p[0], cy: p[1], r: 4 / k, class: 'end' }); group.append(dot); dot.addEventListener('pointerdown', event => dragEnd(event, item, end, k));
    });
    return group;
  }
  function renderDims(k) {
    const old = $('stage').querySelector('.dims'); if (old) old.remove();
    const paper = paperSize(), svg = svgEl('svg', { class: 'dims', viewBox: '0 0 ' + paper[0] + ' ' + paper[1], preserveAspectRatio: 'none' });
    itemsOf().filter(item => item.type !== 'text' && layerShown(item.layer)).forEach(item => {
      const on = selected && selected.type === 'item' && selected.id === item.id ? 'on' : '';
      svg.append(item.type === 'dim' ? dimGroup(item, on, k) : shapeGroup(item, on, k));
    });
    if (dimDraft) svg.append(dimDraft.kind === 'dim' ? dimGroup({ ...dimDraft, offset: 0, scale: scaleAt(dimDraft.x1, dimDraft.y1) }, 'draft', k) : shapeGroup({ ...dimDraft, type: dimDraft.kind, color: DEFAULT_COLOR, weight: 0.5 }, 'draft', k));
    $('stage').append(svg);
  }
  // Moves a note by dx, dy mm from `from`, keeping every point on the paper.
  function moveNote(item, from, dx, dy) {
    const paper = paperSize();
    if (item.type === 'text') { item.x = round1(Math.min(Math.max(0, from.x + dx), paper[0] - 1)); item.y = round1(Math.min(Math.max(0, from.y + dy), paper[1] - 1)); return; }
    if (item.type === 'rect') { item.x = round1(Math.min(Math.max(0, from.x + dx), paper[0] - from.w)); item.y = round1(Math.min(Math.max(0, from.y + dy), paper[1] - from.h)); return; }
    dx = Math.min(Math.max(dx, -Math.min(from.x1, from.x2)), paper[0] - Math.max(from.x1, from.x2));
    dy = Math.min(Math.max(dy, -Math.min(from.y1, from.y2)), paper[1] - Math.max(from.y1, from.y2));
    item.x1 = round1(from.x1 + dx); item.x2 = round1(from.x2 + dx); item.y1 = round1(from.y1 + dy); item.y2 = round1(from.y2 + dy);
  }
  function pickNote(event, item, k) {
    if (tool !== 'select' || event.button !== 0) return;
    if (layerLocked(item.layer)) { status('Ghi chú nằm trên layer đã khóa.', true); return; }
    event.preventDefault(); event.stopPropagation();
    const stage = $('stage'), first = !(selected && selected.type === 'item' && selected.id === item.id);
    stage.setPointerCapture(event.pointerId);
    if (first) {
      selected = { type: 'item', id: item.id }; document.querySelectorAll('#stage .sel').forEach(el => el.classList.remove('sel')); document.querySelectorAll('#stage .handle').forEach(el => el.remove());
      document.querySelectorAll('.note-box').forEach(el => el.classList.toggle('sel', el.dataset.note === item.id));
      renderDims(k); drawMeasure(); drawViewTray(); drawNoteTray(); enable();
    }
    const from = { ...item }, sx = event.clientX, sy = event.clientY; let moved = false;
    const move = e => {
      if (!moved && Math.hypot(e.clientX - sx, e.clientY - sy) < 3) return;
      moved = true; moveNote(item, from, (e.clientX - sx) / k, (e.clientY - sy) / k);
      const box = document.querySelector('.note-box[data-note="' + item.id + '"]');
      if (box) { box.style.left = item.x * k + 'px'; box.style.top = item.y * k + 'px'; } else renderDims(k);
      drawMeasure();
    };
    const up = () => { stage.removeEventListener('pointermove', move); stage.removeEventListener('pointerup', up); stage.removeEventListener('pointercancel', up); if (moved) { handEdit(); drawStage(); } };
    stage.addEventListener('pointermove', move); stage.addEventListener('pointerup', up); stage.addEventListener('pointercancel', up);
  }
  // Drag one end of the selected dimension.
  function dragEnd(event, item, end, k) {
    if (tool !== 'select' || event.button !== 0) return;
    event.preventDefault(); event.stopPropagation();
    const stage = $('stage'); stage.setPointerCapture(event.pointerId);
    const before = { ...item }; let moved = false;
    const move = e => {
      const p = snapPoint(paperPoint(e, k), k);
      if (!setEnd(item, end, p)) return;
      moved = true; renderDims(k); drawMeasure(); drawNoteTray();
    };
    const up = () => { stage.removeEventListener('pointermove', move); stage.removeEventListener('pointerup', up); stage.removeEventListener('pointercancel', up); if (moved) { handEdit(); drawStage(); } else Object.assign(item, before); };
    stage.addEventListener('pointermove', move); stage.addEventListener('pointerup', up); stage.addEventListener('pointercancel', up);
  }
  function addNote(item) {
    plan = VGDSheetOps.addItem(plan, page, item).plan;
    selected = { type: 'item', id: item.id }; handEdit(); setTool('select'); drawStage();
  }
  $('stage').addEventListener('pointerdown', event => {
    if (event.button !== 0 || !['text', 'dim', 'line', 'rect'].includes(tool)) return;
    event.preventDefault(); event.stopPropagation();
    if (!plan) { status('Chưa có trang để ghi chú: bấm Dàn tự động trước.', true); return; }
    const k = currentK(), point = snapPoint(paperPoint(event, k), k);
    try {
      if (tool === 'text') {
        addNote({ id: VGDSheetOps.newItemId(plan), type: 'text', x: point[0], y: point[1], text: 'Ghi chú', size: 10, color: DEFAULT_COLOR, layer: newLayer('texts') });
        status('Đã thêm ghi chú: gõ nội dung ở bảng Ghi chú.'); $('nText').focus(); $('nText').select();
      } else if (!dimDraft) {
        dimDraft = { kind: tool, x1: point[0], y1: point[1], x2: point[0], y2: point[1] }; draftStart = { x: event.clientX, y: event.clientY }; renderDims(k);
        status({ dim: 'Dimension: nhấp điểm thứ hai', line: 'Line: nhấp điểm cuối', rect: 'Rectangle: nhấp góc đối diện' }[tool] + ' (Esc để hủy).');
      } else finishDim(point);
    } catch (error) { status(error.message, true); }
  });
  $('stage').addEventListener('pointermove', event => {
    if (!dimDraft || tool !== dimDraft.kind) return;
    const k = currentK(), point = snapPoint(paperPoint(event, k), k); dimDraft.x2 = point[0]; dimDraft.y2 = point[1]; renderDims(k);
  });
  $('stage').addEventListener('pointerup', event => {
    if (dimDraft && tool === dimDraft.kind && draftStart && Math.hypot(event.clientX - draftStart.x, event.clientY - draftStart.y) > 8) finishDim(snapPoint(paperPoint(event, currentK()), currentK()));
  });
  function finishDim(point) {
    const draft = dimDraft; dimDraft = null; draftStart = null;
    if (draft.kind === 'rect') {
      if (Math.abs(point[0] - draft.x1) < 1 || Math.abs(point[1] - draft.y1) < 1) { renderDims(currentK()); status('Khung cần rộng và cao hơn 1 mm.', true); return; }
      addNote({ id: VGDSheetOps.newItemId(plan), type: 'rect', x: round1(Math.min(draft.x1, point[0])), y: round1(Math.min(draft.y1, point[1])), w: round1(Math.abs(point[0] - draft.x1)), h: round1(Math.abs(point[1] - draft.y1)), color: DEFAULT_COLOR, weight: 0.5, fill: null, layer: newLayer('shapes') });
      status('Đã thêm khung: chỉnh màu, nét, màu tô ở bảng Ghi chú.'); return;
    }
    if (Math.hypot(point[0] - draft.x1, point[1] - draft.y1) < 1) { renderDims(currentK()); status((draft.kind === 'line' ? 'Đường' : 'Dim') + ' cần dài hơn 1 mm.', true); return; }
    if (draft.kind === 'line') {
      addNote({ id: VGDSheetOps.newItemId(plan), type: 'line', x1: draft.x1, y1: draft.y1, x2: point[0], y2: point[1], color: DEFAULT_COLOR, weight: 0.5, layer: newLayer('shapes') });
      status('Đã thêm đường: chỉnh màu và nét ở bảng Ghi chú.'); return;
    }
    try {
      addNote({ id: VGDSheetOps.newItemId(plan), type: 'dim', x1: draft.x1, y1: draft.y1, x2: point[0], y2: point[1], offset: 10, scale: scaleAt(draft.x1, draft.y1), color: DEFAULT_COLOR, size: 8, weight: 0.5, layer: newLayer('dims') });
      status('Đã thêm dim: chỉnh khoảng đặt và tỷ lệ ở bảng Ghi chú.');
    } catch (error) { status(error.message, true); renderDims(currentK()); }
  }
  // Ghi chú panel: the selected text or dimension.
  function drawNoteTray() {
    const item = selected && selected.type === 'item' ? noteById(selected.id) : null, text = !!item && item.type === 'text', dim = !!item && item.type === 'dim', shape = !!item && (item.type === 'line' || item.type === 'rect');
    $('noItem').hidden = !!item; $('textTray').hidden = !text; $('dimTray').hidden = !dim; $('shapeTray').hidden = !shape;
    if (shape) {
      $('sInfo').textContent = item.type === 'rect' ? Math.round(item.w * 10) / 10 + ' × ' + Math.round(item.h * 10) / 10 + ' mm' : Math.round(Math.hypot(item.x2 - item.x1, item.y2 - item.y1) * 10) / 10 + ' mm';
      $('sColor').value = item.color || DEFAULT_COLOR; fillLayers($('sLayer'), item.layer);
      if (document.activeElement !== $('sWeight')) $('sWeight').value = item.weight == null ? 0.5 : item.weight;
      $('sFillRow').hidden = item.type !== 'rect'; $('sFillOn').checked = !!item.fill; $('sFill').value = item.fill || '#dddddd'; $('sFill').disabled = !item.fill;
    }
    if (text) {
      if (document.activeElement !== $('nText')) $('nText').value = item.text; if (document.activeElement !== $('nSize')) $('nSize').value = item.size;
      $('nColor').value = item.color || DEFAULT_COLOR; fillLayers($('nLayer'), item.layer);
    }
    if (dim) {
      const options = [...new Set([1, ...SCALES, item.scale])].sort((a, b) => a - b);
      $('dScale').replaceChildren(...options.map(value => new Option('1:' + value, String(value)))); $('dScale').value = String(item.scale);
      if (document.activeElement !== $('dOffset')) $('dOffset').value = item.offset;
      $('dColor').value = item.color || DEFAULT_COLOR; fillLayers($('dLayer'), item.layer);
      if (document.activeElement !== $('dSize')) $('dSize').value = item.size == null ? 8 : item.size;
      if (document.activeElement !== $('dWeight')) $('dWeight').value = item.weight == null ? 0.5 : item.weight;
      $('dValue').textContent = Math.round(Math.hypot(item.x2 - item.x1, item.y2 - item.y1) * item.scale) + ' mm';
    }
  }
  const selectedNote = type => { const item = selected && selected.type === 'item' ? noteById(selected.id) : null; return item && item.type === type ? item : null; };
  // Typing shows in the box at once; the change is kept (and undoable) when the field is left.
  $('nText').addEventListener('input', () => {
    const item = selectedNote('text'); if (!item || !$('nText').value.trim()) return;
    item.text = $('nText').value; const box = document.querySelector('.note-box[data-note="' + item.id + '"]'); if (box) box.textContent = expandAuto(item.text, page); drawMeasure();
  });
  $('nText').addEventListener('change', () => {
    const item = selectedNote('text'); if (!item) return;
    if (!$('nText').value.trim()) { $('nText').value = item.text; status('Chữ ghi chú không được để trống (dùng Delete để xóa).', true); return; }
    item.text = $('nText').value; handEdit(); drawStage();
  });
  $('nSize').addEventListener('change', () => {
    const item = selectedNote('text'); if (!item) return;
    item.size = Math.min(Math.max(Number($('nSize').value) || 10, 6), 72); handEdit(); drawStage();
  });
  document.querySelectorAll('[data-token]').forEach(button => button.addEventListener('click', () => {
    const item = selectedNote('text'); if (!item) return;
    const field = $('nText'), at = field.selectionStart == null ? field.value.length : field.selectionStart, tag = '<' + button.dataset.token + '>';
    field.value = (field.value.slice(0, at) + tag + field.value.slice(field.selectionEnd == null ? at : field.selectionEnd)).slice(0, 300);
    item.text = field.value; handEdit(); drawStage(); field.focus(); field.setSelectionRange(at + tag.length, at + tag.length);
  }));
  $('dOffset').addEventListener('change', () => {
    const item = selectedNote('dim'); if (!item) return;
    item.offset = Math.min(Math.max(Number($('dOffset').value) || 0, -200), 200); handEdit(); drawStage();
  });
  $('dScale').addEventListener('change', () => { const item = selectedNote('dim'); if (!item) return; item.scale = Number($('dScale').value) || 1; handEdit(); drawStage(); });
  function setTool(name) {
    if (dimDraft && name !== dimDraft.kind) { dimDraft = null; draftStart = null; if (state) renderDims(currentK()); }
    tool = name;
    document.querySelectorAll('#tools [data-tool]').forEach(button => button.classList.toggle('active', button.dataset.tool === name));
    $('work').classList.toggle('pan', name === 'pan'); $('work').classList.toggle('tool-select', name === 'select'); $('work').classList.toggle('tool-draw', ['text', 'dim', 'line', 'rect'].includes(name));
    status({ pan: 'Pan: kéo để dịch tờ giấy, lăn chuột để zoom.', text: 'Text: nhấp lên trang để đặt ghi chú.', dim: 'Dimension: nhấp hai điểm để đo (tự bắt vào góc vật thể).', line: 'Line: nhấp hai điểm hoặc kéo để vẽ đường.', rect: 'Rectangle: nhấp hai góc hoặc kéo để vẽ khung.' }[name]
      || 'Select: nhấp để chọn, kéo để di chuyển, phím mũi tên dịch 1 mm (Shift: 10 mm).');
  }
  document.querySelectorAll('#tools [data-tool]').forEach(button => button.addEventListener('click', () => setTool(button.dataset.tool)));
  $('work').addEventListener('pointerdown', event => {
    if (tool === 'pan' || event.button === 1) {
      event.preventDefault();
      const work = $('work'), sx = event.clientX, sy = event.clientY, left = work.scrollLeft, top = work.scrollTop;
      work.classList.add('grabbing'); work.setPointerCapture(event.pointerId);
      const move = e => { work.scrollLeft = left - (e.clientX - sx); work.scrollTop = top - (e.clientY - sy); };
      const up = () => { work.classList.remove('grabbing'); work.removeEventListener('pointermove', move); work.removeEventListener('pointerup', up); };
      work.addEventListener('pointermove', move); work.addEventListener('pointerup', up);
    } else if (tool === 'select' && [$('work'), $('board'), $('stage')].includes(event.target) || event.target.classList.contains('frame')) {
      if (selected) { selected = null; drawStage(); }
    }
  });
  // Wheel zooms around the pointer, as in LayOut.
  let wheelFrame = null;
  $('work').addEventListener('wheel', event => {
    event.preventDefault();
    const k = currentK(), rect = $('stage').getBoundingClientRect(), px = (event.clientX - rect.left) / k, py = (event.clientY - rect.top) / k;
    zoomK = Math.min(Math.max(k * Math.pow(1.0015, -event.deltaY), ZOOM_MIN), ZOOM_MAX);
    cancelAnimationFrame(wheelFrame);
    wheelFrame = requestAnimationFrame(() => {
      drawStage();
      const after = $('stage').getBoundingClientRect(), work = $('work');
      work.scrollLeft += after.left + px * zoomK - event.clientX; work.scrollTop += after.top + py * zoomK - event.clientY;
    });
  }, { passive: false });
  $('zoom').addEventListener('change', () => { zoomK = $('zoom').value === 'fit' ? null : Number($('zoom').value) * PX_PER_MM; drawStage(); });
  window.addEventListener('resize', () => { if (state) drawStage(); });

  // ---- Measurements box (status bar, left): position of the selection; zones can also be sized here.
  function drawMeasure() {
    const item = selectedItem(), zone = selected && selected.type === 'zone', note = selected && selected.type === 'item';
    if (note && item) {
      // A note has no frame of its own: its box is measured, only a text can be placed by number.
      let box = { x: item.x, y: item.y, w: 0, h: 0 };
      if (item.type === 'rect') box = { x: item.x, y: item.y, w: item.w, h: item.h };
      else if (item.type === 'dim' || item.type === 'line') box = { x: Math.min(item.x1, item.x2), y: Math.min(item.y1, item.y2), w: Math.abs(item.x2 - item.x1), h: Math.abs(item.y2 - item.y1) };
      else { const el = document.querySelector('.note-box[data-note="' + item.id + '"]'), k = currentK(); if (el) box = { ...box, w: el.offsetWidth / k, h: el.offsetHeight / k }; }
      [['mx', 'x', item.type === 'text'], ['my', 'y', item.type === 'text'], ['mw', 'w', false], ['mh', 'h', false]].forEach(([id, key, editable]) => { $(id).disabled = !editable; $(id).value = round1(box[key]); });
      return;
    }
    [['mx', 'x', true], ['my', 'y', true], ['mw', 'w', zone], ['mh', 'h', zone]].forEach(([id, key, editable]) => {
      $(id).disabled = !item || !editable; $(id).value = item ? round1(item[key]) : '';
    });
  }
  [['mx', 'x'], ['my', 'y'], ['mw', 'w'], ['mh', 'h']].forEach(([id, key]) => $(id).addEventListener('change', () => {
    const item = selectedItem(); if (!item) return;
    if (selected.type === 'item') { if (item.type === 'text' && (key === 'x' || key === 'y')) { moveNote(item, { ...item, [key]: Number($(id).value) || 0 }, 0, 0); handEdit(); drawStage(); } return; }
    item[key] = Number($(id).value) || 0;
    if (selected.type === 'zone') { clampZone(item); drawZones(); markStale(); } else { clampEntry(item); handEdit(); drawStage(); }
  }));

  // ---- Pages panel: list rows (double-click renames, as in LayOut) or thumbnails.
  function drawPages() {
    const box = $('pages'), thumbs = ui.pages === 'thumb'; box.replaceChildren(); box.classList.toggle('thumbs', thumbs);
    $('pgList').classList.toggle('on', !thumbs); $('pgThumb').classList.toggle('on', thumbs);
    $('noPages').hidden = !!plan; $('pageCount').textContent = plan ? '(' + plan.sheets.length + ')' : '';
    if (!plan) return;
    const paper = paperSize(), pct = (value, total) => (value / total * 100) + '%';
    plan.sheets.forEach((sheet, index) => {
      const card = document.createElement('button'); card.type = 'button'; card.dataset.page = String(index);
      card.className = (thumbs ? 'page-card' : 'page-row') + (index === page ? ' active' : '');
      card.title = pageName(index) + ': ' + sheet.length + ' view' + (thumbs ? '' : '. Nhấp đúp để đổi tên.');
      const label = document.createElement('span'); label.className = 'pname'; label.textContent = (index + 1) + '. ' + pageName(index);
      if (thumbs) {
        const thumb = document.createElement('div'); thumb.className = 'thumb'; thumb.style.aspectRatio = paper[0] + ' / ' + paper[1];
        const add = (item, extra) => { const el = document.createElement('i'); if (extra) el.className = extra; el.style.left = pct(item.x, paper[0]); el.style.top = pct(item.y, paper[1]); el.style.width = pct(item.w, paper[0]); el.style.height = pct(item.h, paper[1]); thumb.append(el); };
        zones.forEach(zone => add(zone, 'z')); sheet.forEach(entry => add(entry));
        card.append(thumb, label);
      } else {
        const count = document.createElement('small'); count.textContent = sheet.length + ' view';
        card.append(label, count);
      }
      card.addEventListener('click', () => goPage(index));
      box.append(card);
    });
  }
  function renamePage(card, index) {
    const input = document.createElement('input'); input.maxLength = 80; input.value = names[index] || ''; input.placeholder = autos[index] || 'Trang ' + (index + 1);
    input.setAttribute('aria-label', 'Tên trang ' + (index + 1));
    card.replaceChildren(input); input.focus(); input.select();
    let done = false;
    const finish = keep => { if (done) return; done = true; if (keep && input.value.trim() !== (names[index] || '')) { while (names.length <= index) names.push(''); names[index] = input.value.trim(); dirty(); } drawStage(); };
    input.addEventListener('keydown', event => { event.stopPropagation(); if (event.key === 'Enter') finish(true); else if (event.key === 'Escape') finish(false); });
    input.addEventListener('blur', () => finish(true));
    input.addEventListener('click', event => event.stopPropagation());
  }
  // Rows are rebuilt on every draw, so the double-click is caught on the panel.
  $('pages').addEventListener('dblclick', event => {
    const row = event.target.closest('.page-row'); if (row) renamePage(row, Number(row.dataset.page));
  });
  function goPage(index) {
    if (!plan || index < 0 || index >= plan.sheets.length || index === page) return;
    if (index !== page) selected = null;
    page = index; drawStage();
  }
  // A page edit through VGDSheetOps: the plan, the typed names and the automatic names move together.
  function pageEdit(op, ...args) {
    if (!plan) return;
    try {
      const out = VGDSheetOps[op](plan, names, page, ...args);
      autos = VGDSheetOps[op](plan, autos, page, ...args).names;
      plan = out.plan; names = out.names; page = out.page; selected = null; handEdit();
      drawStage();
    } catch (error) { status(error.message, true); }
  }
  $('pgList').addEventListener('click', () => { ui.pages = 'list'; saveUi(); drawPages(); });
  $('pgThumb').addEventListener('click', () => { ui.pages = 'thumb'; saveUi(); drawPages(); });

  // ---- SketchUp Model panel: the selected view.
  function drawViewTray() {
    const entry = selected && selected.type === 'view' ? entries().find(item => item.id === selected.id) : null;
    $('noView').hidden = !!entry; $('viewTray').hidden = !entry;
    if (!entry) return;
    $('vName').textContent = entry.label; $('vName').title = entry.label;
    const options = SCALES.includes(entry.scale) ? SCALES : [...SCALES, entry.scale].sort((a, b) => a - b);
    $('vScale').replaceChildren(...options.map(value => new Option('1:' + value, String(value)))); $('vScale').value = String(entry.scale);
    fillLayers($('vLayer'), entry.layer); fillLayers($('vCapLayer'), entry.cap_layer); $('vCapColor').value = entry.cap_color || DEFAULT_COLOR; $('vCapSize').value = entry.cap_size || 10;
    $('vCaption').value = entry.caption == null ? '' : entry.caption; $('vCaption').placeholder = entry.label; $('vShowScale').checked = entry.show_scale !== false;
    const view = views[entry.id];
    $('vNote').textContent = view && view.perspective ? 'Camera phối cảnh: LayOut không có tỷ lệ cho kiểu này; ở đây vẽ song song.' : 'Ortho, Preserve Scale on Resize: luôn bật.';
  }
  $('vCaption').addEventListener('change', () => { const entry = selectedItem(); if (!entry || selected.type !== 'view') return; entry.caption = $('vCaption').value.trim(); handEdit(); drawStage(); });
  // Look and layer of the selected view or note: the change is kept (and undoable) as soon as the field changes.
  const setView = (key, value) => { const entry = selectedItem(); if (!entry || selected.type !== 'view') return; entry[key] = value; clearHidden(); handEdit(); drawStage(); };
  $('vLayer').addEventListener('change', () => setView('layer', $('vLayer').value));
  $('vCapLayer').addEventListener('change', () => setView('cap_layer', $('vCapLayer').value));
  $('vCapColor').addEventListener('change', () => setView('cap_color', $('vCapColor').value));
  $('vCapSize').addEventListener('change', () => setView('cap_size', clampNumber($('vCapSize').value, 6, 72, 10)));
  const setNote = (type, key, value) => { const item = selectedNote(type); if (!item) return; item[key] = value; clearHidden(); handEdit(); drawStage(); };
  $('nColor').addEventListener('change', () => setNote('text', 'color', $('nColor').value));
  $('nLayer').addEventListener('change', () => setNote('text', 'layer', $('nLayer').value));
  const shapeNote = () => selectedNote('line') || selectedNote('rect');
  const setShape = (key, value) => { const item = shapeNote(); if (!item) return; item[key] = value; clearHidden(); handEdit(); drawStage(); };
  $('sColor').addEventListener('change', () => setShape('color', $('sColor').value));
  $('sLayer').addEventListener('change', () => setShape('layer', $('sLayer').value));
  $('sWeight').addEventListener('change', () => setShape('weight', clampNumber($('sWeight').value, 0.1, 5, 0.5)));
  $('sFillOn').addEventListener('change', () => setShape('fill', $('sFillOn').checked ? $('sFill').value : null));
  $('sFill').addEventListener('change', () => setShape('fill', $('sFillOn').checked ? $('sFill').value : null));
  $('dColor').addEventListener('change', () => setNote('dim', 'color', $('dColor').value));
  $('dLayer').addEventListener('change', () => setNote('dim', 'layer', $('dLayer').value));
  $('dSize').addEventListener('change', () => setNote('dim', 'size', clampNumber($('dSize').value, 2, 72, 8)));
  $('dWeight').addEventListener('change', () => setNote('dim', 'weight', clampNumber($('dWeight').value, 0.1, 5, 0.5)));
  $('vShowScale').addEventListener('change', () => { const entry = selectedItem(); if (!entry || selected.type !== 'view') return; entry.show_scale = $('vShowScale').checked; handEdit(); drawStage(); });
  $('vScale').addEventListener('change', () => {
    const entry = selectedItem(); if (!entry || !plan) return;
    const denominator = Number($('vScale').value), pad = plan.pad_model_mm || 450, paper = paperSize();
    entry.scale = denominator; entry.w = Math.round((entry.extent_mm[0] + 2 * pad) / denominator * 100) / 100; entry.h = Math.round((entry.extent_mm[1] + 2 * pad) / denominator * 100) / 100;
    if (entry.w > paper[0] || entry.h > paper[1]) status(entry.label + ': ở 1:' + denominator + ' không vừa khổ giấy.', true);
    clampEntry(entry); handEdit(); drawStage();
  });

  // ---- Layers (LayOut's Layers panel): every view, caption, text and dimension sits on one. A hidden layer is not drawn (nor exported to
  // PDF); a locked one cannot be picked. Things on a deleted layer move to the first layer.
  let layerSel = null;
  const clampNumber = (value, low, high, fallback) => Math.min(Math.max(Number(value) || fallback, low), high);
  const layerList = () => (plan && plan.layers) || [];
  const layerOf = id => layerList().find(layer => layer.id === id) || layerList()[0] || { id: '', visible: true, locked: false };
  const layerShown = id => layerOf(id).visible !== false;
  const layerLocked = id => layerOf(id).locked === true;
  const newLayer = preferred => layerOf(layerList().some(layer => layer.id === preferred && !layer.locked) ? preferred : (layerList().find(layer => !layer.locked) || {}).id).id;
  const fillLayers = (select, value) => { select.replaceChildren(...layerList().map(layer => new Option(layer.name, layer.id))); select.value = layerOf(value).id; };
  const everyThing = () => plan ? [...plan.sheets.flat().flatMap(entry => [{ owner: entry, key: 'layer' }, { owner: entry, key: 'cap_layer' }]),
    ...(plan.items || []).flat().map(item => ({ owner: item, key: 'layer' }))] : [];
  // A selection on a layer that was just hidden or locked is let go.
  function clearHidden() {
    const thing = selected && selected.type !== 'zone' ? selectedItem() : null;
    if (thing && (selected.type === 'view' || selected.type === 'item') && (!layerShown(thing.layer) || layerLocked(thing.layer))) selected = null;
  }
  function drawLayers() {
    const box = $('layerList'); box.replaceChildren();
    $('noLayers').hidden = !!plan; $('layerCount').textContent = plan ? '(' + layerList().length + ')' : '';
    $('layerAdd').disabled = !plan || layerList().length >= 12; $('layerDel').disabled = !plan || layerList().length < 2 || !layerList().some(layer => layer.id === layerSel);
    layerList().forEach(layer => {
      const row = document.createElement('div'); row.className = 'layer-row' + (layerSel === layer.id ? ' active' : ''); row.dataset.layer = layer.id;
      const toggle = (title, on, path, apply) => {
        const button = document.createElement('button'); button.className = 'ib'; button.title = title; button.setAttribute('aria-label', title); button.setAttribute('aria-pressed', String(on));
        button.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="' + path + '"/></svg>';
        button.addEventListener('click', event => { event.stopPropagation(); apply(); clearHidden(); handEdit(); drawStage(); }); return button;
      };
      const eye = toggle('Hiện / ẩn layer', layer.visible !== false, layer.visible !== false ? 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 9.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z' : 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM4 4l16 16', () => { layer.visible = layer.visible === false; });
      const lock = toggle('Khóa / mở khóa layer', layer.locked === true, layer.locked ? 'M7 11V8a5 5 0 0 1 10 0v3M5 11h14v9H5z' : 'M7 11V8a5 5 0 0 1 9.5-1.6M5 11h14v9H5z', () => { layer.locked = !layer.locked; });
      lock.dataset.lock = '1'; eye.dataset.eye = '1';
      const name = document.createElement('input'); name.value = layer.name; name.maxLength = 40; name.setAttribute('aria-label', 'Tên layer');
      name.addEventListener('change', () => { layer.name = name.value.trim().slice(0, 40) || layer.name; handEdit(); drawStage(); });
      const count = document.createElement('small'); count.title = 'Số thứ trên layer này, ở trang đang xem';
      count.textContent = String(entries().filter(entry => layerOf(entry.layer).id === layer.id).length + entries().filter(entry => layerOf(entry.cap_layer).id === layer.id).length + itemsOf().filter(item => layerOf(item.layer).id === layer.id).length);
      row.append(eye, lock, name, count); row.addEventListener('click', () => { layerSel = layer.id; drawLayers(); }); box.append(row);
    });
  }
  $('layerAdd').addEventListener('click', () => {
    if (!plan || layerList().length >= 12) return;
    const taken = new Set(layerList().map(layer => layer.id)); let n = 1; while (taken.has('l' + n)) n++;
    plan.layers.push({ id: 'l' + n, name: 'Layer ' + (layerList().length + 1), visible: true, locked: false }); layerSel = 'l' + n; handEdit(); drawStage();
    status('Đã thêm layer. Chọn view hoặc ghi chú rồi đổi Layer ở bảng của nó.');
  });
  $('layerDel').addEventListener('click', () => {
    if (!plan || layerList().length < 2) return;
    const index = layerList().findIndex(layer => layer.id === layerSel); if (index < 0) return;
    const gone = layerList()[index].id; plan.layers.splice(index, 1); const first = plan.layers[0].id;
    everyThing().forEach(({ owner, key }) => { if (owner[key] === gone) owner[key] = first; });
    layerSel = null; clearHidden(); handEdit(); drawStage(); status('Đã xóa layer; đồ trên layer đó chuyển sang layer "' + plan.layers[0].name + '".');
  });

  // ---- Document Setup › Auto-Text: one name per page (the same names as the Pages panel).
  function drawTexts() {
    const box = $('texts'); box.replaceChildren();
    $('saveReminder').hidden = !(state && state.needs_save); $('saveReminder').textContent = state ? state.save_reminder : '';
    if (!plan) return;
    plan.sheets.forEach((sheet, index) => {
      const label = document.createElement('label'), input = document.createElement('input');
      label.append(document.createTextNode('<PageName> trang ' + (index + 1))); input.maxLength = 80; input.placeholder = autos[index] || 'Trang ' + (index + 1);
      input.value = names[index] || '';
      input.addEventListener('change', () => { while (names.length <= index) names.push(''); names[index] = input.value.trim(); dirty(); drawPages(); });
      label.append(input); box.append(label);
    });
  }
  // fromSave: pages saved earlier, possibly edited by hand, so a new auto layout asks first.
  function showPlan(next, fromSave) {
    if (!next.layers) next.layers = [{ id: 'views', name: 'Views', visible: true, locked: false }, { id: 'captions', name: 'Chú thích view', visible: true, locked: false },
      { id: 'dims', name: 'Dim', visible: true, locked: false }, { id: 'texts', name: 'Text', visible: true, locked: false }, { id: 'shapes', name: 'Hình', visible: true, locked: false }];
    plan = VGDSheetOps.withItems(next); layerSel = null; stale = !!fromSave && next.paper !== $('paper').value; $('stale').hidden = !stale; page = 0; selected = null; exported = false; edited = !!fromSave;
    names = (next.typed_names || []).slice(0, next.sheets.length); while (names.length < next.sheets.length) names.push('');
    autos = next.sheets.map((sheet, index) => (next.texts && next.texts[index] && next.texts[index].page_name) || '');
    drawStage();
  }

  // ---- Arrange: align the selected view or zone to the printable area (inside the margins).
  function align(kind) {
    const item = selectedItem(); if (!item) return;
    const paper = paperSize(), m = margins(), left = m.left, top = m.top, right = paper[0] - m.right, bottom = paper[1] - m.bottom;
    if (kind === 'Left') item.x = left; else if (kind === 'Right') item.x = right - item.w; else if (kind === 'Hcenter') item.x = (left + right - item.w) / 2;
    else if (kind === 'Top') item.y = top; else if (kind === 'Bottom') item.y = bottom - item.h; else if (kind === 'Vcenter') item.y = (top + bottom - item.h) / 2;
    if (selected.type === 'zone') { clampZone(item); drawZones(); markStale(); } else { clampEntry(item); handEdit(); drawStage(); }
  }

  // ---- Edit: Cut, Paste, Delete. A view taken off the drawing can be pasted on any page; a scene stays on the drawing once.
  function takeSelected(keep) {
    if (!selected) return;
    if (selected.type === 'zone') {
      const zone = removeZone(selected.index); if (keep) clip = { type: 'zone', zone };
    } else if (selected.type === 'item') {
      try {
        const out = VGDSheetOps.removeItem(plan, page, selected.id);
        plan = out.plan; selected = null; handEdit(); if (keep) clip = { type: 'item', item: out.item };
      } catch (error) { status(error.message, true); }
    } else {
      try {
        const out = VGDSheetOps.removeView(plan, page, selected.id);
        plan = out.plan; selected = null; handEdit(); if (keep) clip = { type: 'view', entry: out.entry };
      } catch (error) { status(error.message, true); }
    }
    drawStage();
  }
  function paste() {
    if (!clip) return;
    if (clip.type === 'zone') {
      if (zones.length >= 20) { status('Tối đa 20 vùng chừa.', true); return; }
      const zone = { ...clip.zone }; clampZone(zone); zones.push(zone); selected = { type: 'zone', index: zones.length - 1 }; drawZones(); markStale(); return;
    }
    if (clip.type === 'item') {
      try {
        const item = { ...clip.item, id: VGDSheetOps.newItemId(plan) }; moveNote(item, { ...item }, 5, 5);
        plan = VGDSheetOps.addItem(plan, page, item).plan; selected = { type: 'item', id: item.id }; handEdit(); drawStage();
      } catch (error) { status(error.message, true); }
      return;
    }
    try {
      plan = VGDSheetOps.pasteView(plan, page, clip.entry, paperSize()).plan;
      selected = { type: 'view', id: clip.entry.id }; clip = null; handEdit(); drawStage();
    } catch (error) { status(error.message, true); }
  }

  // ---- Dialogs: Document Setup (sections on the left) and Export.
  function openModal(id) { closeMenus(); $(id).hidden = false; const first = $(id).querySelector('select, input, button'); if (first) first.focus(); }
  function closeModal(id) { $(id).hidden = true; }
  const openModalId = () => ['setupDlg', 'exportDlg', 'replanDlg', 'sceneDlg'].find(id => !$(id).hidden);
  $('replanCancel').addEventListener('click', () => closeModal('replanDlg'));
  $('replanOk').addEventListener('click', () => { closeModal('replanDlg'); send('plan', { doc: collectDoc() }); });
  document.querySelectorAll('.setup-nav [data-sec]').forEach(tab => tab.addEventListener('click', () => {
    document.querySelectorAll('.setup-nav [data-sec]').forEach(other => { other.classList.toggle('on', other === tab); other.setAttribute('aria-selected', String(other === tab)); });
    document.querySelectorAll('.setup-body [data-sec]').forEach(section => { section.hidden = section.dataset.sec !== tab.dataset.sec; });
  }));
  $('setupClose').addEventListener('click', () => closeModal('setupDlg'));
  $('exportCancel').addEventListener('click', () => closeModal('exportDlg'));
  document.querySelectorAll('.modal').forEach(modal => modal.addEventListener('pointerdown', event => { if (event.target === modal) closeModal(modal.id); }));
  $('export').addEventListener('click', () => {
    if (!plan || stale) return;
    closeModal('exportDlg');
    send('export', { plan: { ...plan, page_names: plan.sheets.map((sheet, index) => pageName(index)) }, name: $('name').value, pdf: $('pdf').checked, dims: $('dims').checked, render: $('render').value });
  });

  // ---- Commands: one place for menus, toolbar and panel buttons.
  const zoomBy = factor => { zoomK = Math.min(Math.max(currentK() * factor, ZOOM_MIN), ZOOM_MAX); drawStage(); };
  const COMMANDS = {
    setup: () => openModal('setupDlg'),
    save: () => send('save', { doc: collectDoc(), plan }),
    export: () => { if (stale) { status('Đã đổi thiết lập: bấm Dàn tự động trước khi xuất.', true); return; } if (plan) openModal('exportDlg'); },
    openPdf: () => send('open', { what: 'pdf' }),
    openLayout: () => send('open', { what: 'layout' }),
    cut: () => takeSelected(true), paste, delete: () => takeSelected(false),
    undo: () => restore(at - 1), redo: () => restore(at + 1),
    selectNone: () => { selected = null; drawStage(); },
    zoomIn: () => zoomBy(1.25), zoomOut: () => zoomBy(1 / 1.25), zoomFit: () => { zoomK = null; drawStage(); }, zoom100: () => { zoomK = PX_PER_MM; drawStage(); },
    margins: () => { showMargins = !showMargins; cmdButtons('margins').forEach(button => button.setAttribute('aria-checked', String(showMargins))); drawStage(); },
    plan: () => { if (plan && edited) openModal('replanDlg'); else send('plan', { doc: collectDoc() }); },
    addPage: () => pageEdit('addPage'), deletePage: () => pageEdit('deletePage'),
    pageUp: () => pageEdit('movePage', -1), pageDown: () => pageEdit('movePage', 1),
    prevPage: () => goPage(page - 1), nextPage: () => goPage(page + 1),
    trayReset: () => { ui = VGDDock.normalize(null, TRAY_IDS); saveUi(); applyUi(); }
  };
  ['Left', 'Hcenter', 'Right', 'Top', 'Vcenter', 'Bottom'].forEach(kind => { COMMANDS['align' + kind] = () => align(kind); });
  function run(cmd) { if (COMMANDS[cmd]) COMMANDS[cmd](); }
  document.addEventListener('click', event => {
    const button = event.target.closest('[data-cmd]');
    if (!button || button.disabled) return;
    if (button.closest('.menu-pop')) closeMenus();
    run(button.dataset.cmd);
  });

  // ---- Menu bar: click a title to open; while one is open, hovering another title switches to it; outside click or Esc closes.
  const menus = [...document.querySelectorAll('#menus .menu')];
  function closeMenus() { menus.forEach(menu => menu.classList.remove('open')); }
  menus.forEach(menu => {
    const title = menu.querySelector('.menu-title');
    title.setAttribute('aria-haspopup', 'true');
    title.addEventListener('click', () => { const open = menu.classList.contains('open'); closeMenus(); if (!open) { enable(); menu.classList.add('open'); } });
    title.addEventListener('mouseenter', () => { if (menus.some(other => other !== menu && other.classList.contains('open'))) { closeMenus(); enable(); menu.classList.add('open'); } });
  });
  document.addEventListener('pointerdown', event => { if (!event.target.closest('#menus')) closeMenus(); });

  // ---- Keyboard as in LayOut: Space select, H pan, arrows nudge, Delete, Esc, Ctrl+X/V/S, PgUp/PgDn.
  document.addEventListener('keydown', event => {
    const key = event.key.toLowerCase(), typing = /^(INPUT|SELECT|TEXTAREA)$/.test(event.target.tagName) && event.target.type !== 'checkbox';
    if (key === 'escape') {
      if (menus.some(menu => menu.classList.contains('open'))) closeMenus();
      else if (openModalId()) closeModal(openModalId());
      else if (dimDraft) { dimDraft = null; draftStart = null; renderDims(currentK()); status('Đã hủy.'); }
      else if (!typing && selected) run('selectNone');
      return;
    }
    if (event.ctrlKey || event.metaKey) {
      const cmd = key === 'z' ? (event.shiftKey ? 'redo' : 'undo') : { s: 'save', x: 'cut', v: 'paste', y: 'redo' }[key];
      if (!cmd || (typing && cmd !== 'save') || openModalId()) return;
      event.preventDefault(); const button = cmdButtons(cmd)[0]; if (button && !button.disabled) run(cmd);
      return;
    }
    if (typing || openModalId()) return;
    if (key === ' ' || key === 'v') { setTool('select'); event.preventDefault(); }
    else if (key === 'h') setTool('pan');
    else if (key === 't') setTool('text');
    else if (key === 'd') setTool('dim');
    else if (key === 'l') setTool('line');
    else if (key === 'r') setTool('rect');
    else if (key === 'delete' || key === 'backspace') { if (selected) { run('delete'); event.preventDefault(); } }
    else if (key === 'pageup') { run('prevPage'); event.preventDefault(); }
    else if (key === 'pagedown') { run('nextPage'); event.preventDefault(); }
    else if (key.startsWith('arrow') && selectedItem()) {
      const item = selectedItem(), step = event.shiftKey ? 10 : 1;
      if (selected.type === 'item') {
        moveNote(item, { ...item }, key === 'arrowleft' ? -step : key === 'arrowright' ? step : 0, key === 'arrowup' ? -step : key === 'arrowdown' ? step : 0);
        handEdit(); drawStage(); event.preventDefault(); return;
      }
      item.x += key === 'arrowleft' ? -step : key === 'arrowright' ? step : 0; item.y += key === 'arrowup' ? -step : key === 'arrowdown' ? step : 0;
      if (selected.type === 'zone') { clampZone(item); drawZones(); markStale(); } else { clampEntry(item); handEdit(); drawStage(); }
      event.preventDefault();
    }
  });

  // ---- Trays: placed in the left or right dock, moved by dragging or the ⇄ button, hidden with × or the Window menu, docks resized by their edge.
  const TRAY_IDS = [...document.querySelectorAll('[data-tray]')].map(el => el.dataset.tray);
  const UI_KEY = 'VGD.Scenes.Layout.Ui.v1';
  function loadUi() {
    let saved = null;
    try { saved = JSON.parse(localStorage.getItem(UI_KEY)); } catch (error) { saved = null; }
    return VGDDock.normalize(saved, TRAY_IDS);
  }
  function saveUi() { try { localStorage.setItem(UI_KEY, JSON.stringify(ui)); } catch (error) { /* private mode: the layout is just not remembered */ } }
  // Kept here once: replaceChildren detaches trays, so they cannot be looked up in the document afterwards.
  const TRAY_EL = Object.fromEntries(TRAY_IDS.map(id => [id, document.querySelector('[data-tray="' + id + '"]')]));
  const trayEl = id => TRAY_EL[id];
  const trayTitle = id => trayEl(id).querySelector('.tt').firstChild.textContent.trim();
  function decorateTrays() {
    TRAY_IDS.forEach(id => {
      const tray = trayEl(id), summary = tray.querySelector('summary'), tools = document.createElement('span'); tools.className = 'tray-tools';
      const move = document.createElement('button'), hide = document.createElement('button'); move.type = hide.type = 'button';
      move.className = 'tmove'; move.textContent = '⇄'; move.title = 'Chuyển sang bên kia'; move.setAttribute('aria-label', 'Chuyển bảng ' + trayTitle(id) + ' sang bên kia');
      hide.className = 'thide'; hide.textContent = '×'; hide.title = 'Đóng bảng (mở lại ở menu Window)'; hide.setAttribute('aria-label', 'Đóng bảng ' + trayTitle(id));
      [move, hide].forEach(button => button.addEventListener('click', event => { event.preventDefault(); event.stopPropagation(); }));
      move.addEventListener('click', () => { ui = VGDDock.move(ui, id, VGDDock.otherDock(VGDDock.dockOf(ui, id))); saveUi(); applyUi(); });
      hide.addEventListener('click', () => { ui = VGDDock.toggle(ui, id); saveUi(); applyUi(); });
      tools.append(move, hide); summary.append(tools);
      summary.draggable = true;
      summary.addEventListener('dragstart', event => { event.dataTransfer.setData('text/plain', id); event.dataTransfer.effectAllowed = 'move'; tray.classList.add('dragged'); $('app').classList.add('dragging'); });
      summary.addEventListener('dragend', () => { tray.classList.remove('dragged'); $('app').classList.remove('dragging'); document.querySelectorAll('.dock.over').forEach(dock => dock.classList.remove('over')); });
      tray.addEventListener('toggle', () => { if (ui.open[id] !== tray.open) { ui.open[id] = tray.open; saveUi(); } });
    });
  }
  function applyUi() {
    ['left', 'right'].forEach(side => {
      const body = $(side === 'left' ? 'dockLeft' : 'dockRight').querySelector('.dock-body'); body.replaceChildren();
      ui.docks[side].forEach(id => { const tray = trayEl(id); tray.open = ui.open[id]; body.append(tray); });
      $('app').classList.toggle('no-' + side, ui.docks[side].length === 0);
      if (ui.docks[side].length) $('app').style.setProperty(side === 'left' ? '--dl' : '--dr', ui.widths[side] + 'px'); else $('app').style.removeProperty(side === 'left' ? '--dl' : '--dr');
    });
    ui.docks.hidden.forEach(id => $('trayStore').append(trayEl(id)));
    drawTrayMenu();
    if (state) { drawScenes(); drawStage(); }
  }
  // Window menu: one tick per tray, like LayOut's list of panels.
  function drawTrayMenu() {
    const list = $('trayList'); list.replaceChildren();
    TRAY_IDS.forEach(id => {
      const button = document.createElement('button'), shown = VGDDock.dockOf(ui, id) !== 'hidden';
      button.type = 'button'; button.setAttribute('role', 'menuitemcheckbox'); button.setAttribute('aria-checked', String(shown)); button.dataset.trayToggle = id;
      button.textContent = trayTitle(id);
      button.addEventListener('click', () => { ui = VGDDock.toggle(ui, id); saveUi(); applyUi(); });
      list.append(button);
    });
  }
  // Dropping a tray on a dock: before the first tray whose middle is below the pointer.
  ['dockLeft', 'dockRight'].forEach(id => {
    const dock = $(id), side = dock.dataset.dock;
    dock.addEventListener('dragover', event => { event.preventDefault(); event.dataTransfer.dropEffect = 'move'; dock.classList.add('over'); });
    dock.addEventListener('dragleave', event => { if (!dock.contains(event.relatedTarget)) dock.classList.remove('over'); });
    dock.addEventListener('drop', event => {
      event.preventDefault(); dock.classList.remove('over'); $('app').classList.remove('dragging');
      const id = event.dataTransfer.getData('text/plain'); if (!TRAY_IDS.includes(id)) return;
      const before = [...dock.querySelectorAll('[data-tray]')].find(tray => tray.dataset.tray !== id && event.clientY < tray.getBoundingClientRect().top + tray.getBoundingClientRect().height / 2);
      ui = VGDDock.move(ui, id, side, before ? before.dataset.tray : null); saveUi(); applyUi();
    });
  });
  document.querySelectorAll('[data-split]').forEach(split => split.addEventListener('pointerdown', event => {
    event.preventDefault(); split.setPointerCapture(event.pointerId); split.classList.add('drag');
    const side = split.dataset.split, start = ui.widths[side], sx = event.clientX;
    const move = e => { ui = VGDDock.withWidth(ui, side, start + (side === 'left' ? e.clientX - sx : sx - e.clientX)); $('app').style.setProperty(side === 'left' ? '--dl' : '--dr', ui.widths[side] + 'px'); };
    const up = () => { split.classList.remove('drag'); split.removeEventListener('pointermove', move); split.removeEventListener('pointerup', up); saveUi(); if (state) drawStage(); };
    split.addEventListener('pointermove', move); split.addEventListener('pointerup', up);
  }));

  // ---- Messages from Ruby.
  window.VGDDesigner = { receive(event, data) {
    if (event === 'state') {
      state = data; $('paper').replaceChildren(...Object.keys(data.papers).map(key => new Option(key.replace('_L', ' ngang').replace('_P', ' đứng'), key)));
      views = {}; geoms = {}; requested.clear(); clip = null; if (window.VGDViewer) VGDViewer.clear();
      plan = null; selected = null; edited = false; stale = false; $('stale').hidden = true; applyDoc(data.doc); saved();
      swapping = null;
      if (data.plan) { showPlan(data.plan, true); status('Đã mở bố cục đã lưu: ' + data.plan.sheets.length + ' trang.'); }
      else { drawStage(); status(data.plan_warning || 'Chọn scene rồi bấm Dàn tự động.', !!data.plan_warning); }
      resetHistory(); enable();
      return;
    }
    if (data && data.views) {
      Object.assign(views, data.views); Object.assign(geoms, data.geoms || {});
      if (data.warnings && data.warnings.length) status(data.warnings.join(' '), true);
      clearTimeout(redrawTimer); redrawTimer = setTimeout(() => { drawStage(); if (ui.scenes === 'thumb') drawScenes(); }, 30); return;
    }
    busy = false;
    if (data && data.plan) { showPlan(data.plan); dirty(); }
    if (data && data.saved) saved();
    if (data && data.item && swapping) {
      try {
        plan = VGDSheetOps.swapScene(plan, swapping.page, swapping.id, data.item).plan;
        if (swapping.page === page) selected = { type: 'view', id: data.item.id };
        handEdit(); drawStage();
      } catch (error) { data = { success: false, message: error.message }; }
      swapping = null;
    } else if (!(data && data.success)) swapping = null;
    if (data && data.sheet) exported = true;
    status(data && data.message, !(data && data.success)); enable();
  } };

  // ---- Document Setup fields.
  const changed = () => { syncPreset(); markStale(); };
  ['paper', 'scaleSet', 'onePer'].forEach(id => $(id).addEventListener('change', () => { if (id === 'paper') { zones.forEach(clampZone); drawZones(); } markStale(); }));
  SIDES.forEach(side => $(SIDE_IDS[side]).addEventListener('change', changed));
  $('preset').addEventListener('change', () => { if ($('preset').value === 'iso') { SIDES.forEach(side => { $(SIDE_IDS[side]).value = state.presets.iso[side]; }); markStale(); } });
  $('addZone').addEventListener('click', () => {
    const paper = paperSize(), m = margins(), w = Math.min(180, paper[0] - m.left - m.right), h = Math.min(60, paper[1] - m.top - m.bottom);
    if (zones.length >= 20) { status('Tối đa 20 vùng chừa.', true); return; }
    const zone = { name: 'Khung tên', x: paper[0] - m.right - w, y: paper[1] - m.bottom - h, w, h }; clampZone(zone); zones.push(zone); drawZones(); markStale();
  });
  if (window.VGDViewer) VGDViewer.onTexture(() => { clearTimeout(redrawTimer); redrawTimer = setTimeout(drawStage, 60); });
  ui = loadUi(); decorateTrays(); applyUi();
  setTool('select'); enable();
  if (window.sketchup) window.sketchup.ready();
});
