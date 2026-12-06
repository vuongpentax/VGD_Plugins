'use strict';
document.addEventListener('DOMContentLoaded', () => {
  const $ = id => document.getElementById(id);
  const SIDES = ['top', 'bottom', 'left', 'right'];
  const SIDE_IDS = { top: 'mTop', bottom: 'mBottom', left: 'mLeft', right: 'mRight' };
  const SCALES = [1, 2, 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200];
  let state = null, plan = null, page = 0, stale = false, busy = false, exported = false;
  let zones = [], active = null;
  let views = {}, geoms = {}, requested = new Set(), redrawTimer = null;
  VGDTheme.start({ key: 'VGD.Scenes.Theme', button: $('theme') });

  const status = (text, error) => { $('status').textContent = text || 'Thao tác không thành công.'; $('status').classList.toggle('error', !!error); };
  const paperSize = () => (state && state.papers[$('paper').value]) || [420, 297];
  const margins = () => Object.fromEntries(SIDES.map(side => [side, Number($(SIDE_IDS[side]).value) || 0]));
  const selectedIds = () => [...document.querySelectorAll('#scenes input:checked')].map(box => box.value);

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
  function drawScenes(ids) {
    const box = $('scenes'); box.replaceChildren();
    state.scenes.forEach(scene => {
      const label = document.createElement('label'), input = document.createElement('input'), text = document.createElement('span');
      input.type = 'checkbox'; input.className = 'vgd-checkbox'; input.value = scene.id; input.checked = ids.includes(scene.id);
      text.textContent = scene.name; label.append(input, text); box.append(label);
      input.addEventListener('change', () => { $('sceneCount').textContent = '(' + selectedIds().length + ' đã chọn)'; markStale(); });
    });
    $('sceneCount').textContent = '(' + selectedIds().length + ' đã chọn)';
    if (!state.scenes.length) { const hint = document.createElement('p'); hint.className = 'hint'; hint.textContent = 'Chưa có scene do VGD tạo. Tạo scene ở bảng VGD Scenes trước.'; box.append(hint); }
  }

  // ---- Zones (free space): list of numeric fields and boxes on the paper.
  function drawZones() {
    const list = $('zones'); list.replaceChildren();
    zones.forEach((zone, index) => {
      const row = document.createElement('div'); row.className = 'zone';
      const name = document.createElement('input'); name.className = 'zname'; name.value = zone.name; name.maxLength = 40;
      const del = document.createElement('button'); del.className = 'zdel'; del.textContent = '×'; del.title = 'Xóa vùng chừa'; del.setAttribute('aria-label', 'Xóa vùng chừa ' + zone.name);
      name.addEventListener('change', () => { zone.name = name.value; drawStage(); });
      del.addEventListener('click', () => { zones.splice(index, 1); drawZones(); markStale(); });
      row.append(name, del);
      ['x', 'y', 'w', 'h'].forEach(key => {
        const input = document.createElement('input'); input.type = 'number'; input.step = '1'; input.value = zone[key]; input.dataset.key = key; input.title = key === 'x' ? 'X (mm)' : key === 'y' ? 'Y (mm)' : key === 'w' ? 'Rộng (mm)' : 'Cao (mm)';
        input.setAttribute('aria-label', input.title);
        input.addEventListener('change', () => { zone[key] = Number(input.value) || 0; clampZone(zone); input.value = zone[key]; markStale(); });
        row.append(input);
      });
      list.append(row);
    });
  }
  function clampZone(zone) {
    const paper = paperSize();
    zone.w = Math.min(Math.max(5, zone.w), paper[0]); zone.h = Math.min(Math.max(5, zone.h), paper[1]);
    zone.x = Math.round(Math.min(Math.max(0, zone.x), paper[0] - zone.w) * 10) / 10; zone.y = Math.round(Math.min(Math.max(0, zone.y), paper[1] - zone.h) * 10) / 10;
  }
  function overlap(a, b) { return a.x < b.x + b.w - 1e-6 && b.x < a.x + a.w - 1e-6 && a.y < b.y + b.h - 1e-6 && b.y < a.y + a.h - 1e-6; }

  // ---- Paper: margin frame, free-space zones and the views of the chosen sheet.
  function drawStage() {
    const stage = $('stage'); stage.replaceChildren();
    const paper = paperSize(), m = margins();
    const k = Math.max(0.2, Math.min(($('wrap').clientWidth || 640) / paper[0], 520 / paper[1]));
    stage.style.width = Math.round(paper[0] * k) + 'px'; stage.style.height = Math.round(paper[1] * k) + 'px';
    const frame = document.createElement('div'); frame.className = 'frame';
    frame.style.left = m.left * k + 'px'; frame.style.top = m.top * k + 'px'; frame.style.width = Math.max(0, paper[0] - m.left - m.right) * k + 'px'; frame.style.height = Math.max(0, paper[1] - m.top - m.bottom) * k + 'px';
    stage.append(frame);
    const entries = plan && plan.sheets[page] ? plan.sheets[page] : [];
    zones.forEach(zone => {
      const box = document.createElement('div'); box.className = 'zone-box' + (entries.some(entry => overlap(entry, zone)) ? ' warn' : ''); box.textContent = zone.name;
      place(box, zone, k); stage.append(box);
      box.addEventListener('pointerdown', event => drag(event, zone, box, k, () => clampZone(zone), () => drawZones()));
    });
    entries.forEach(entry => {
      const box = document.createElement('div'); box.className = 'view-box' + (active === entry.id ? ' active' : ''); box.textContent = entry.label + ' 1:' + entry.scale;
      place(box, entry, k); stage.append(box);
      const drawn = drawModel(box, entry);
      if (!drawn) try {
        const rect = VGDOrtho.objectRect(entry), obj = document.createElement('div'); obj.className = 'obj';
        obj.style.left = (rect.x - entry.x) * k + 'px'; obj.style.top = (rect.y - entry.y) * k + 'px'; obj.style.width = rect.w * k + 'px'; obj.style.height = rect.h * k + 'px'; box.append(obj);
      } catch (error) { /* the view has no recorded size: only its frame is drawn */ }
      box.addEventListener('pointerdown', event => { active = entry.id; drag(event, entry, box, k, () => clampEntry(entry), () => drawRows()); });
    });
    drawRows(); drawTexts(); fetchGeometry(entries);
  }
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
  function fetchGeometry(entries) {
    const missing = entries.map(entry => entry.id).filter(id => !views[id] && !requested.has(id));
    if (!missing.length || !state || !window.sketchup) return;
    missing.forEach(id => requested.add(id));
    window.sketchup.action(JSON.stringify({ action: 'geometry', model: state.model, ids: missing }));
  }
  function place(box, item, k) { box.style.left = item.x * k + 'px'; box.style.top = item.y * k + 'px'; box.style.width = item.w * k + 'px'; box.style.height = item.h * k + 'px'; }
  function clampEntry(entry) {
    const paper = paperSize();
    entry.x = Math.round(Math.min(Math.max(0, entry.x), Math.max(0, paper[0] - entry.w)) * 10) / 10; entry.y = Math.round(Math.min(Math.max(0, entry.y), Math.max(0, paper[1] - entry.h)) * 10) / 10;
  }
  function drag(event, item, box, k, clamp, after) {
    event.preventDefault(); box.setPointerCapture(event.pointerId);
    const sx = event.clientX, sy = event.clientY, bx = item.x, by = item.y; let moved = false;
    const move = e => { item.x = bx + (e.clientX - sx) / k; item.y = by + (e.clientY - sy) / k; clamp(); place(box, item, k); moved = true; };
    const up = () => {
      box.removeEventListener('pointermove', move); box.removeEventListener('pointerup', up); box.removeEventListener('pointercancel', up);
      if (moved) { after(); if (item.id === undefined) markStale(); else drawStage(); }
    };
    box.addEventListener('pointermove', move); box.addEventListener('pointerup', up); box.addEventListener('pointercancel', up);
  }
  function drawRows() {
    const rows = $('rows'); rows.replaceChildren();
    const entries = plan && plan.sheets[page] ? plan.sheets[page] : [];
    if (!entries.length) return;
    const head = document.createElement('div'); head.className = 'vrow head';
    ['View', 'X (mm)', 'Y (mm)', 'Tỷ lệ 1:'].forEach(text => { const cell = document.createElement('span'); cell.textContent = text; head.append(cell); }); rows.append(head);
    entries.forEach(entry => {
      const row = document.createElement('div'); row.className = 'vrow'; row.dataset.id = entry.id;
      const name = document.createElement('span'), x = document.createElement('input'), y = document.createElement('input'), scale = document.createElement('select');
      name.textContent = entry.label; [x, y].forEach(input => { input.type = 'number'; input.step = '1'; }); x.value = entry.x; y.value = entry.y;
      (SCALES.includes(entry.scale) ? SCALES : [...SCALES, entry.scale].sort((a, b) => a - b)).forEach(value => scale.add(new Option(String(value), String(value)))); scale.value = String(entry.scale);
      x.addEventListener('change', () => { entry.x = Number(x.value) || 0; clampEntry(entry); drawStage(); });
      y.addEventListener('change', () => { entry.y = Number(y.value) || 0; clampEntry(entry); drawStage(); });
      scale.addEventListener('change', () => rescale(entry, Number(scale.value)));
      row.append(name, x, y, scale); rows.append(row);
    });
  }
  function rescale(entry, denominator) {
    const pad = plan.pad_model_mm || 450;
    entry.scale = denominator; entry.w = Math.round((entry.extent_mm[0] + 2 * pad) / denominator * 100) / 100; entry.h = Math.round((entry.extent_mm[1] + 2 * pad) / denominator * 100) / 100;
    const paper = paperSize();
    if (entry.w > paper[0] || entry.h > paper[1]) status(entry.label + ': ở 1:' + denominator + ' không vừa khổ giấy.', true);
    clampEntry(entry); drawStage();
  }
  function drawTexts() {
    const box = $('texts'); const kept = pageNames(); box.replaceChildren();
    $('saveReminder').hidden = !(state && state.needs_save); $('saveReminder').textContent = state ? state.save_reminder : '';
    if (!plan || !plan.texts) return;
    plan.texts.forEach((text, index) => {
      const label = document.createElement('label'), input = document.createElement('input');
      label.append(document.createTextNode('Tờ ' + text.sheet)); input.dataset.pageName = '1'; input.maxLength = 80; input.placeholder = text.page_name;
      input.value = kept[index] !== undefined ? kept[index] : (plan.typed_names && plan.typed_names[index]) || ''; label.append(input); box.append(label);
    });
  }
  function showPlan(next) {
    plan = next; stale = false; $('stale').hidden = true; page = 0; active = null; exported = false;
    $('page').replaceChildren(...plan.sheets.map((_, index) => new Option('Trang ' + (index + 1) + '/' + plan.sheets.length, String(index))));
    drawStage(); enable();
  }

  // ---- Messages from Ruby.
  window.VGDDesigner = { receive(event, data) {
    if (event === 'state') {
      state = data; $('paper').replaceChildren(...Object.keys(data.papers).map(key => new Option(key.replace('_L', ' ngang').replace('_P', ' đứng'), key)));
      views = {}; geoms = {}; requested.clear(); if (window.VGDViewer) VGDViewer.clear();
      plan = null; applyDoc(data.doc); drawStage(); enable(); status('Chọn scene rồi bấm Dàn tự động.'); return;
    }
    if (data && data.views) {
      Object.assign(views, data.views); Object.assign(geoms, data.geoms || {});
      if (data.warnings && data.warnings.length) status(data.warnings.join(' '), true);
      clearTimeout(redrawTimer); redrawTimer = setTimeout(drawStage, 30); return;
    }
    busy = false;
    if (data && data.plan) showPlan(data.plan);
    if (data && data.sheet) exported = true;
    if (data && data.doc && !data.plan) { /* saved */ }
    status(data && data.message, !(data && data.success)); enable();
  } };

  // ---- Controls.
  const changed = () => { syncPreset(); markStale(); };
  ['paper', 'scaleSet', 'onePer'].forEach(id => $(id).addEventListener('change', () => { if (id === 'paper') { zones.forEach(clampZone); drawZones(); } markStale(); }));
  SIDES.forEach(side => $(SIDE_IDS[side]).addEventListener('change', changed));
  $('preset').addEventListener('change', () => { if ($('preset').value === 'iso') { SIDES.forEach(side => { $(SIDE_IDS[side]).value = state.presets.iso[side]; }); markStale(); } });
  $('page').addEventListener('change', () => { page = Number($('page').value) || 0; drawStage(); });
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
  window.addEventListener('resize', drawStage);
  if (window.VGDViewer) VGDViewer.onTexture(() => { clearTimeout(redrawTimer); redrawTimer = setTimeout(drawStage, 60); });
  if (window.sketchup) window.sketchup.ready();
});
