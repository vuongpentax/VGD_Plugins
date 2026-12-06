'use strict';
document.addEventListener('DOMContentLoaded', () => {
  const $ = id => document.getElementById(id);
  const SIDES = ['top', 'bottom', 'left', 'right'];
  const SIDE_IDS = { top: 'mTop', bottom: 'mBottom', left: 'mLeft', right: 'mRight' };
  const SCALES = [1, 2, 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200];
  const PX_PER_MM = 96 / 25.4;          // LayOut shows 100% as real size on a 96 dpi screen
  let state = null, plan = null, page = 0, stale = false, busy = false, exported = false;
  let zones = [], selected = null;      // selected: { type: 'view', id } or { type: 'zone', index }
  let views = {}, geoms = {}, requested = new Set(), redrawTimer = null;
  let tool = 'select', zoomK = null, ui = null;    // zoomK: pixels per paper mm, null = fit the page
  VGDTheme.start({ key: 'VGD.Scenes.Theme', button: $('theme') });

  const status = (text, error) => { $('status').textContent = text || 'Thao tác không thành công.'; $('status').classList.toggle('error', !!error); };
  const paperSize = () => (state && state.papers[$('paper').value]) || [420, 297];
  const margins = () => Object.fromEntries(SIDES.map(side => [side, Number($(SIDE_IDS[side]).value) || 0]));
  const selectedIds = () => [...document.querySelectorAll('#scenes input:checked')].map(box => box.value);
  const entries = () => (plan && plan.sheets[page]) || [];
  const round1 = value => Math.round(value * 10) / 10;

  function collectDoc() {
    return { v: 1, paper: $('paper').value, margins: margins(), scale_set: $('scaleSet').value, one_per_sheet: $('onePer').checked, zones: zones.map(z => ({ ...z })),
      ids: selectedIds(), project: $('project').value, page_names: pageNames(), name: $('name').value, pdf: $('pdf').checked, dims: $('dims').checked, render: $('render').value };
  }
  function pageNames() { return [...document.querySelectorAll('#texts [data-page-name]')].map(input => input.value); }
  function send(action, extra) {
    if (!state || busy) return;
    if (!window.sketchup) { status('Bản xem trước: thao tác thực hiện trong SketchUp.'); return; }
    busy = true; enable();
    window.sketchup.action(JSON.stringify({ action, model: state.model, ...extra }));
  }
  function enable() {
    $('plan').disabled = busy || !state || selectedIds().length === 0;
    $('save').disabled = busy || !state;
    $('export').disabled = busy || !plan || stale;
    $('openPdf').hidden = $('openLayout').hidden = !exported;
  }
  function markStale() { if (plan) { stale = true; $('stale').hidden = false; } exported = false; enable(); drawStage(); }

  function applyDoc(doc) {
    $('paper').value = doc.paper; $('scaleSet').value = doc.scale_set; $('onePer').checked = doc.one_per_sheet;
    SIDES.forEach(side => { $(SIDE_IDS[side]).value = doc.margins[side]; });
    syncPreset();
    $('project').value = doc.project; $('name').value = doc.name; $('pdf').checked = doc.pdf; $('dims').checked = doc.dims; $('render').value = doc.render;
    zones = doc.zones.map(z => ({ ...z }));
    drawScenes(doc.ids); drawZones();
  }
  function syncPreset() {
    const iso = state.presets.iso, now = margins();
    $('preset').value = SIDES.every(side => iso[side] === now[side]) ? 'iso' : 'custom';
  }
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
        const caption = document.createElement('span'); caption.className = 'cap'; text.className = ''; const name = document.createElement('em'); name.textContent = scene.name;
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
    zones.splice(index, 1);
    if (selected && selected.type === 'zone') selected = null;
    drawZones(); markStale();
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
    const frame = document.createElement('div'); frame.className = 'frame';
    frame.style.left = m.left * k + 'px'; frame.style.top = m.top * k + 'px'; frame.style.width = Math.max(0, paper[0] - m.left - m.right) * k + 'px'; frame.style.height = Math.max(0, paper[1] - m.top - m.bottom) * k + 'px';
    stage.append(frame);
    const list = entries();
    zones.forEach((zone, index) => {
      const box = document.createElement('div'); box.className = 'zone-box' + (list.some(entry => overlap(entry, zone)) ? ' warn' : '') + (selected && selected.type === 'zone' && selected.index === index ? ' sel' : ''); box.textContent = zone.name;
      place(box, zone, k); stage.append(box);
      box.addEventListener('pointerdown', event => pick(event, { type: 'zone', index }, zone, box, k));
    });
    list.forEach(entry => {
      const box = document.createElement('div'); box.className = 'view-box' + (selected && selected.type === 'view' && selected.id === entry.id ? ' sel' : ''); box.textContent = entry.label + ' 1:' + entry.scale;
      place(box, entry, k); stage.append(box);
      if (!drawModel(box, entry)) try {
        const rect = VGDOrtho.objectRect(entry), obj = document.createElement('div'); obj.className = 'obj';
        obj.style.left = (rect.x - entry.x) * k + 'px'; obj.style.top = (rect.y - entry.y) * k + 'px'; obj.style.width = rect.w * k + 'px'; obj.style.height = rect.h * k + 'px'; box.append(obj);
      } catch (error) { /* the view has no recorded size: only its frame is drawn */ }
      box.addEventListener('pointerdown', event => pick(event, { type: 'view', id: entry.id }, entry, box, k));
    });
    drawPages(); drawViewTray(); drawTexts(); drawMeasure(); fetchGeometry(list);
    $('zoom').value = zoomK ? (['0.5', '0.75', '1', '1.5', '2'].find(v => Math.abs(Number(v) * PX_PER_MM - zoomK) < 0.01) || 'fit') : 'fit';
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
    event.preventDefault(); event.stopPropagation(); box.setPointerCapture(event.pointerId);
    const first = !(selected && JSON.stringify(selected) === JSON.stringify(what));
    selected = what; document.querySelectorAll('.sel').forEach(el => el.classList.remove('sel')); box.classList.add('sel'); drawMeasure(); drawViewTray();
    const sx = event.clientX, sy = event.clientY, bx = item.x, by = item.y; let moved = false;
    const clamp = what.type === 'zone' ? () => clampZone(item) : () => clampEntry(item);
    const move = e => {
      if (!moved && Math.hypot(e.clientX - sx, e.clientY - sy) < 3) return;
      item.x = bx + (e.clientX - sx) / k; item.y = by + (e.clientY - sy) / k; clamp(); place(box, item, k); moved = true; drawMeasure();
    };
    const up = () => {
      box.removeEventListener('pointermove', move); box.removeEventListener('pointerup', up); box.removeEventListener('pointercancel', up);
      if (moved) { if (what.type === 'zone') { drawZones(); markStale(); } else drawStage(); }
      else if (first) drawStage();
    };
    box.addEventListener('pointermove', move); box.addEventListener('pointerup', up); box.addEventListener('pointercancel', up);
  }
  function setTool(name) {
    tool = name;
    document.querySelectorAll('#tools [data-tool]').forEach(button => button.classList.toggle('active', button.dataset.tool === name));
    $('work').classList.toggle('pan', name === 'pan'); $('work').classList.toggle('tool-select', name === 'select');
    status(name === 'pan' ? 'Pan: kéo để dịch tờ giấy, lăn chuột để zoom.' : 'Select: nhấp để chọn, kéo để di chuyển, phím mũi tên dịch 1 mm (Shift: 10 mm), Delete xóa vùng chừa.');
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
    } else if (tool === 'select' && event.target === $('work') || event.target === $('board')) {
      if (selected) { selected = null; drawStage(); }
    }
  });
  // Wheel zooms around the pointer, as in LayOut.
  let wheelFrame = null;
  $('work').addEventListener('wheel', event => {
    event.preventDefault();
    const k = currentK(), rect = $('stage').getBoundingClientRect(), px = (event.clientX - rect.left) / k, py = (event.clientY - rect.top) / k;
    zoomK = Math.min(Math.max(k * Math.pow(1.0015, -event.deltaY), 0.4), 12);
    cancelAnimationFrame(wheelFrame);
    wheelFrame = requestAnimationFrame(() => {
      drawStage();
      const after = $('stage').getBoundingClientRect(), work = $('work');
      work.scrollLeft += after.left + px * zoomK - event.clientX; work.scrollTop += after.top + py * zoomK - event.clientY;
    });
  }, { passive: false });
  $('zoom').addEventListener('change', () => { zoomK = $('zoom').value === 'fit' ? null : Number($('zoom').value) * PX_PER_MM; drawStage(); });
  window.addEventListener('resize', drawStage);

  // ---- Keyboard like LayOut: V select, H pan, arrows nudge, Delete, Esc.
  document.addEventListener('keydown', event => {
    if (/^(INPUT|SELECT|TEXTAREA)$/.test(event.target.tagName) || event.ctrlKey || event.metaKey) return;
    const key = event.key.toLowerCase();
    if (key === 'v') setTool('select');
    else if (key === 'h') setTool('pan');
    else if (key === 'escape') { selected = null; drawStage(); }
    else if (key === 'delete' && selected && selected.type === 'zone') { removeZone(selected.index); event.preventDefault(); }
    else if (key.startsWith('arrow') && selectedItem()) {
      const item = selectedItem(), step = event.shiftKey ? 10 : 1;
      item.x += key === 'arrowleft' ? -step : key === 'arrowright' ? step : 0; item.y += key === 'arrowup' ? -step : key === 'arrowdown' ? step : 0;
      if (selected.type === 'zone') { clampZone(item); drawZones(); markStale(); } else { clampEntry(item); drawStage(); }
      event.preventDefault();
    }
  });

  // ---- Measurements box (below left): position of the selection; zones can also be sized here.
  function drawMeasure() {
    const item = selectedItem(), zone = selected && selected.type === 'zone';
    [['mx', 'x', true], ['my', 'y', true], ['mw', 'w', zone], ['mh', 'h', zone]].forEach(([id, key, editable]) => {
      $(id).disabled = !item || !editable; $(id).value = item ? round1(item[key]) : '';
    });
  }
  [['mx', 'x'], ['my', 'y'], ['mw', 'w'], ['mh', 'h']].forEach(([id, key]) => $(id).addEventListener('change', () => {
    const item = selectedItem(); if (!item) return;
    item[key] = Number($(id).value) || 0;
    if (selected.type === 'zone') { clampZone(item); drawZones(); markStale(); } else { clampEntry(item); drawStage(); }
  }));

  // ---- Trays on the right: Pages and SketchUp Model (the selected view).
  function drawPages() {
    const box = $('pages'); box.replaceChildren();
    $('noPages').hidden = !!plan; $('pageCount').textContent = plan ? '(' + plan.sheets.length + ')' : '';
    if (!plan) return;
    const paper = paperSize(), m = margins(), pct = (value, total) => (value / total * 100) + '%';
    plan.sheets.forEach((sheet, index) => {
      const card = document.createElement('button'); card.className = 'page-card' + (index === page ? ' active' : ''); card.type = 'button';
      card.title = 'Trang ' + (index + 1) + ': ' + sheet.length + ' view';
      const thumb = document.createElement('div'); thumb.className = 'thumb'; thumb.style.aspectRatio = paper[0] + ' / ' + paper[1];
      const add = (item, extra) => { const el = document.createElement('i'); if (extra) el.className = extra; el.style.left = pct(item.x, paper[0]); el.style.top = pct(item.y, paper[1]); el.style.width = pct(item.w, paper[0]); el.style.height = pct(item.h, paper[1]); thumb.append(el); };
      zones.forEach(zone => add(zone, 'z')); sheet.forEach(entry => add(entry));
      const name = document.createElement('small'); name.textContent = (index + 1) + '/' + plan.sheets.length + ' · ' + sheet.length + ' view';
      card.append(thumb, name); card.addEventListener('click', () => { page = index; selected = null; drawStage(); });
      box.append(card);
    });
  }
  function drawViewTray() {
    const entry = selected && selected.type === 'view' ? entries().find(item => item.id === selected.id) : null;
    $('noView').hidden = !!entry; $('viewTray').hidden = !entry;
    if (!entry) return;
    $('vName').textContent = entry.label; $('vName').title = entry.label;
    const options = SCALES.includes(entry.scale) ? SCALES : [...SCALES, entry.scale].sort((a, b) => a - b);
    $('vScale').replaceChildren(...options.map(value => new Option(String(value), String(value)))); $('vScale').value = String(entry.scale);
    const view = views[entry.id];
    $('vNote').textContent = view && view.perspective ? 'Camera phối cảnh: LayOut không có tỷ lệ cho kiểu này; ở đây vẽ song song.' : '';
  }
  $('vScale').addEventListener('change', () => {
    const entry = selectedItem(); if (!entry || !plan) return;
    const denominator = Number($('vScale').value), pad = plan.pad_model_mm || 450, paper = paperSize();
    entry.scale = denominator; entry.w = Math.round((entry.extent_mm[0] + 2 * pad) / denominator * 100) / 100; entry.h = Math.round((entry.extent_mm[1] + 2 * pad) / denominator * 100) / 100;
    if (entry.w > paper[0] || entry.h > paper[1]) status(entry.label + ': ở 1:' + denominator + ' không vừa khổ giấy.', true);
    clampEntry(entry); drawStage();
  });
  function drawTexts() {
    const box = $('texts'), kept = pageNames(); box.replaceChildren();
    $('saveReminder').hidden = !(state && state.needs_save); $('saveReminder').textContent = state ? state.save_reminder : '';
    if (!plan || !plan.texts) return;
    plan.texts.forEach((text, index) => {
      const label = document.createElement('label'), input = document.createElement('input');
      label.append(document.createTextNode('Tờ ' + text.sheet)); input.dataset.pageName = '1'; input.maxLength = 80; input.placeholder = text.page_name;
      input.value = kept[index] !== undefined ? kept[index] : (plan.typed_names && plan.typed_names[index]) || ''; label.append(input); box.append(label);
    });
  }
  function showPlan(next) {
    plan = next; stale = false; $('stale').hidden = true; page = 0; selected = null; exported = false;
    drawStage(); enable();
  }

  // ---- Arrange: align the selected view or zone to the printable area (inside the margins).
  function align(kind) {
    const item = selectedItem(); if (!item) return;
    const paper = paperSize(), m = margins(), left = m.left, top = m.top, right = paper[0] - m.right, bottom = paper[1] - m.bottom;
    if (kind === 'left') item.x = left; else if (kind === 'right') item.x = right - item.w; else if (kind === 'hcenter') item.x = (left + right - item.w) / 2;
    else if (kind === 'top') item.y = top; else if (kind === 'bottom') item.y = bottom - item.h; else if (kind === 'vcenter') item.y = (top + bottom - item.h) / 2;
    if (selected.type === 'zone') { clampZone(item); drawZones(); markStale(); } else { clampEntry(item); drawStage(); }
  }
  document.querySelectorAll('[data-align]').forEach(button => button.addEventListener('click', () => align(button.dataset.align)));

  // ---- Trays: placed in the left or right dock, moved by dragging or the ⇄ button, hidden with ×, docks resized by their edge.
  const TRAY_IDS = [...document.querySelectorAll('[data-tray]')].map(el => el.dataset.tray);
  const UI_KEY = 'VGD.Scenes.Layout.Ui.v1';
  function loadUi() {
    let saved = null;
    try { saved = JSON.parse(localStorage.getItem(UI_KEY)); } catch (error) { saved = null; }
    return VGDDock.normalize(saved, TRAY_IDS);
  }
  function saveUi() { try { localStorage.setItem(UI_KEY, JSON.stringify(ui)); } catch (error) { /* private mode: the layout is just not remembered */ } }
  const TRAY_EL = Object.fromEntries(TRAY_IDS.map(id => [id, document.querySelector('[data-tray="' + id + '"]')]));
  const trayEl = id => TRAY_EL[id];
  const trayTitle = id => trayEl(id).querySelector('.tt').firstChild.textContent.trim();
  function decorateTrays() {
    TRAY_IDS.forEach(id => {
      const tray = trayEl(id), summary = tray.querySelector('summary'), tools = document.createElement('span'); tools.className = 'tray-tools';
      const move = document.createElement('button'), hide = document.createElement('button'); move.type = hide.type = 'button';
      move.className = 'tmove'; move.textContent = '⇄'; move.title = 'Chuyển sang bên kia'; move.setAttribute('aria-label', 'Chuyển bảng ' + trayTitle(id) + ' sang bên kia');
      hide.className = 'thide'; hide.textContent = '×'; hide.title = 'Tắt bảng (bật lại ở nút Bảng)'; hide.setAttribute('aria-label', 'Tắt bảng ' + trayTitle(id));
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
      const dock = $(side === 'left' ? 'dockLeft' : 'dockRight'); dock.replaceChildren();
      ui.docks[side].forEach(id => { const tray = trayEl(id); tray.open = ui.open[id]; dock.append(tray); });
      $('app').classList.toggle('no-' + side, ui.docks[side].length === 0);
      if (ui.docks[side].length) $('app').style.setProperty(side === 'left' ? '--dl' : '--dr', ui.widths[side] + 'px'); else $('app').style.removeProperty(side === 'left' ? '--dl' : '--dr');
    });
    ui.docks.hidden.forEach(id => $('trayStore').append(trayEl(id)));
    drawTrayMenu();
    if (state) drawStage();
  }
  function drawTrayMenu() {
    const list = $('trayList'); list.replaceChildren();
    TRAY_IDS.forEach(id => {
      const label = document.createElement('label'), input = document.createElement('input'), text = document.createElement('span');
      input.type = 'checkbox'; input.className = 'vgd-checkbox'; input.checked = VGDDock.dockOf(ui, id) !== 'hidden'; text.textContent = trayTitle(id);
      input.addEventListener('change', () => { ui = VGDDock.toggle(ui, id); saveUi(); applyUi(); });
      label.append(input, text); list.append(label);
    });
  }
  $('trayReset').addEventListener('click', () => { ui = VGDDock.normalize(null, TRAY_IDS); saveUi(); applyUi(); });
  document.addEventListener('click', event => { const menu = $('trayMenu'); if (menu.open && !menu.contains(event.target)) menu.open = false; });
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
    const up = () => { split.classList.remove('drag'); split.removeEventListener('pointermove', move); split.removeEventListener('pointerup', up); saveUi(); drawStage(); };
    split.addEventListener('pointermove', move); split.addEventListener('pointerup', up);
  }));
  $('zoomIn').addEventListener('click', () => { zoomK = Math.min(currentK() * 1.25, 12); drawStage(); });
  $('zoomOut').addEventListener('click', () => { zoomK = Math.max(currentK() / 1.25, 0.4); drawStage(); });
  $('zoomFit').addEventListener('click', () => { zoomK = null; drawStage(); });

  // ---- Messages from Ruby.
  window.VGDDesigner = { receive(event, data) {
    if (event === 'state') {
      state = data; $('paper').replaceChildren(...Object.keys(data.papers).map(key => new Option(key.replace('_L', ' ngang').replace('_P', ' đứng'), key)));
      views = {}; geoms = {}; requested.clear(); if (window.VGDViewer) VGDViewer.clear();
      plan = null; selected = null; applyDoc(data.doc); drawStage(); enable(); status('Chọn scene rồi bấm Dàn tự động.'); return;
    }
    if (data && data.views) {
      Object.assign(views, data.views); Object.assign(geoms, data.geoms || {});
      if (data.warnings && data.warnings.length) status(data.warnings.join(' '), true);
      clearTimeout(redrawTimer); redrawTimer = setTimeout(() => { drawStage(); if (ui.scenes === 'thumb') drawScenes(); }, 30); return;
    }
    busy = false;
    if (data && data.plan) showPlan(data.plan);
    if (data && data.sheet) exported = true;
    status(data && data.message, !(data && data.success)); enable();
  } };

  // ---- Document setup and export controls.
  const changed = () => { syncPreset(); markStale(); };
  ['paper', 'scaleSet', 'onePer'].forEach(id => $(id).addEventListener('change', () => { if (id === 'paper') { zones.forEach(clampZone); drawZones(); } markStale(); }));
  SIDES.forEach(side => $(SIDE_IDS[side]).addEventListener('change', changed));
  $('preset').addEventListener('change', () => { if ($('preset').value === 'iso') { SIDES.forEach(side => { $(SIDE_IDS[side]).value = state.presets.iso[side]; }); markStale(); } });
  $('addZone').addEventListener('click', () => {
    const paper = paperSize(), m = margins(), w = Math.min(180, paper[0] - m.left - m.right), h = Math.min(60, paper[1] - m.top - m.bottom);
    if (zones.length >= 20) { status('Tối đa 20 vùng chừa.', true); return; }
    const zone = { name: 'Khung tên', x: paper[0] - m.right - w, y: paper[1] - m.bottom - h, w, h }; clampZone(zone); zones.push(zone); drawZones(); markStale();
  });
  $('project').addEventListener('change', () => { if (plan) drawTexts(); });
  $('plan').addEventListener('click', () => send('plan', { doc: collectDoc() }));
  $('save').addEventListener('click', () => send('save', { doc: collectDoc() }));
  $('export').addEventListener('click', () => { if (plan && !stale) send('export', { plan, name: $('name').value, pdf: $('pdf').checked, dims: $('dims').checked, render: $('render').value }); });
  $('openPdf').addEventListener('click', () => send('open', { what: 'pdf' }));
  $('openLayout').addEventListener('click', () => send('open', { what: 'layout' }));
  if (window.VGDViewer) VGDViewer.onTexture(() => { clearTimeout(redrawTimer); redrawTimer = setTimeout(drawStage, 60); });
  ui = loadUi(); decorateTrays(); applyUi();
  setTool('select');
  if (window.sketchup) window.sketchup.ready();
});
