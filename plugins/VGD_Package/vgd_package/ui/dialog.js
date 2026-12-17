/* global sketchup */
(function () {
  'use strict';
  const el = (id) => document.getElementById(id);
  const esc = (value) => String(value == null ? '' : value).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const channelNames = { diffuse: 'Màu nền', normal: 'Pháp tuyến', roughness: 'Độ nhám', ao: 'Che sáng môi trường', metallic: 'Kim loại', bump: 'Bump (Enscape)', mask: 'Mask (Enscape)' };
  const sourceNames = { sketchup: 'SketchUp', sketchup_pbr: 'SketchUp PBR', enscape: 'Enscape' };
  const statusNames = { OK: 'OK · Có', EMBEDDED: 'EMBEDDED · Trong SKP', MISSING: 'MISSING · Thiếu', UNKNOWN: 'UNKNOWN · Chưa rõ' };
  const summaryNames = { OK: 'Có', EMBEDDED: 'Trong SKP', MISSING: 'Thiếu', UNKNOWN: 'Chưa rõ' };
  const root = document.documentElement;
  const SWITCHES = ['relinkSwitch', 'selSwitch', 'skpSwitch', 'subSwitch'];
  const saved = (() => { try { return JSON.parse(localStorage.getItem('vgd-package-switches')) || {}; } catch (e) { return {}; } })();
  SWITCHES.forEach((id) => {
    const button = el(id);
    if (saved[id] != null) button.setAttribute('aria-checked', String(saved[id]));
    const toggle = () => {
      button.setAttribute('aria-checked', button.getAttribute('aria-checked') === 'true' ? 'false' : 'true');
      try { localStorage.setItem('vgd-package-switches', JSON.stringify(Object.fromEntries(SWITCHES.map((key) => [key, el(key).getAttribute('aria-checked') === 'true'])))); } catch (e) { /* bỏ qua: không lưu được */ }
    };
    button.addEventListener('click', (event) => { event.preventDefault(); toggle(); });
  });
  // Thông báo dài bị cắt một dòng ở chân hộp thoại: rê chuột để đọc đủ.
  const textContent = Object.getOwnPropertyDescriptor(Node.prototype, 'textContent');
  Object.defineProperty(el('message'), 'textContent', { get() { return textContent.get.call(this); }, set(value) { textContent.set.call(this, value); this.title = value; } });
  const flag = (id) => el(id).getAttribute('aria-checked');
  let lastAssets = [];
  let filter = '';
  const renderAssets = () => {
    const rows = lastAssets.filter((asset) => !filter || asset.status === filter);
    el('assets').innerHTML = rows.map((asset) => `<tr><td>${esc(asset.material_name)}</td><td>${esc(channelNames[asset.channel] || asset.channel)}</td><td>${esc(sourceNames[asset.source_type] || asset.source_type)}</td><td><span class="status ${esc(asset.status).toLowerCase()}">${esc(statusNames[asset.status] || asset.status)}</span></td><td class="path" title="${esc(asset.current_path)}">${esc(asset.current_path || '—')}</td></tr>`).join('');
  };
  document.querySelectorAll('.chip[data-filter]').forEach((chip) => chip.addEventListener('click', () => {
    filter = chip.dataset.filter;
    document.querySelectorAll('.chip[data-filter]').forEach((other) => other.setAttribute('aria-pressed', other === chip ? 'true' : 'false'));
    renderAssets();
  }));
  VGDTheme.start({ key: 'vgd-package-theme', button: el('themeButton') });
  window.VGDPack = {
    showScan(data) {
      const caps = data.capabilities || {};
      el('version').textContent = `SketchUp ${caps.sketchup_year || caps.sketchup_version || 'unknown'} · Model: ${data.model || 'chưa lưu'}`;
      el('capabilities').innerHTML = `<span>Texture SketchUp <b>${caps.native_texture ? 'Có' : 'Không'}</b></span><span>API PBR <b>${caps.native_pbr_api ? 'Có' : 'Không'}</b></span><span>Enscape <b>Map phụ</b></span>`;
      const counts = data.summary || {};
      el('summary').innerHTML = Object.keys(counts).length ? Object.entries(counts).map(([key, value]) => `<div class="count"><strong>${esc(value)}</strong><span>${esc(summaryNames[key] || key)}</span></div>`).join('') : '<span>Chưa tìm thấy texture trong các vật liệu.</span>';
      lastAssets = data.assets || [];
      renderAssets();
      el('message').textContent = `Đã quét ${data.assets.length} tài nguyên.`;
    },
    showResearch(result) { el('message').textContent = `Đã xuất báo cáo chỉ đọc gồm ${result.entries} mục: ${result.path}`; },
    collect(zip) { sketchup.collect(String(!!zip), flag('relinkSwitch'), flag('selSwitch'), flag('skpSwitch')); },
    resolve() { sketchup.resolve(flag('subSwitch')); },
    showMessage(message) { el('message').textContent = message; },
    showCollect(result) {
      el('message').textContent = `Đã gom ${result.copied} file vào ${result.maps_dir}` + (result.missing ? `; bỏ qua ${result.missing} file thiếu` : '') + (result.relinked != null ? `; đã đổi ${result.relinked} đường dẫn Enscape` : '') + (result.errors ? `; ${result.errors} lỗi (xem Nhật ký)` : '') + (result.skp ? `; .skp: ${result.skp}` : '') + (result.zip ? `; zip: ${result.zip}` : '') + '. Nhớ lưu model (Ctrl+S).';
    },
    showError(message) { el('message').textContent = `Có lỗi xảy ra: ${message}`; }
  };
}());
