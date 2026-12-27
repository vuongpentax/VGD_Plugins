// Chạy trước mọi thứ khác trong trang: cho trang gọi sketchup.<việc>(...) và nhận tin như khi nằm trong SketchUp
(() => {
  const start = __DAU__;
  history.replaceState(null, '', '/');
  const key = 'vgd.claude_chat.theme';
  try { if (start.theme) localStorage.setItem(key, start.theme); } catch (_) { /* không lưu được thì theo mặc định */ }
  const ask = (path, body) => fetch(path, { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-VGD': start.khoa }, body: JSON.stringify(body) });
  // Gọi lần lượt, để việc trước tới trước
  let queue = Promise.resolve();
  const send = (ten, gui) => { queue = queue.then(() => ask('/goi', { ten, gui })).catch(() => {}); };
  window.sketchup = new Proxy({}, { get: (_, name) => (...args) => send(name, args) });
  const keep = Storage.prototype.setItem;
  Storage.prototype.setItem = function (name, value) { keep.call(this, name, value); if (name === key) send('theme', [value]); };
  // Lời báo mất kết nối, khi chương trình khung chat đã tắt
  const lost = () => {
    if (document.getElementById('mat-noi') || !document.body) return;
    const el = document.createElement('div');
    el.id = 'mat-noi'; el.setAttribute('role', 'alert');
    el.style.cssText = 'position:fixed;top:0;right:0;bottom:0;left:0;z-index:99;display:flex;align-items:center;justify-content:center;padding:24px;text-align:center;background:var(--vgd-bg);color:var(--vgd-text)';
    el.textContent = 'Khung chat vừa tắt. Mở lại bằng nút hoặc lệnh VGD AI Chat; đoạn chat vẫn còn.';
    document.body.appendChild(el);
  };
  let seen = start.toi, misses = 0;
  const listen = async () => {
    for (;;) {
      try {
        const got = await (await ask('/doi', { toi: seen })).json();
        misses = 0;
        seen = got.toi;
        got.tin.forEach(event => { try { window.receive(event); } catch (error) { console.error(error); } });
      } catch (_) {
        misses += 1;
        if (misses > 5) return lost();
        await new Promise(next => setTimeout(next, 500));
      }
    }
  };
  // Trình duyệt trong 3ds Max 2022 tới 2024 (Chromium 80 tới 83) chưa hiểu gap trong flex, nên các nút dính nhau: đổi gap thành lề
  const spaced = () => {
    const box = document.createElement('div');
    box.style.cssText = 'display:flex;flex-direction:column;row-gap:1px;position:absolute;visibility:hidden';
    box.append(document.createElement('i'), document.createElement('i'));
    document.body.appendChild(box);
    const known = box.scrollHeight === 1;
    box.remove();
    return known;
  };
  const space = () => {
    const added = [];
    for (const sheet of document.styleSheets) for (const { style, selectorText } of sheet.cssRules) {
      if (!style || !style.gap || style.display === 'grid') continue;
      const all = selectorText.split(',');
      const each = all.map(one => `${one} > *`).join(',');
      if (style.flexWrap === 'wrap') added.push(`${each} { margin-right:${style.gap}; margin-bottom:${style.gap}; }`);
      else added.push(`${all.map(one => `${one} > * + *`).join(',')} { margin-${style.flexDirection === 'column' ? 'top' : 'left'}:${style.gap}; }`);
      if (style.flexDirection !== 'column') added.push(`${all.map(one => `${one}::before`).join(',')} { margin-right:${style.gap}; } ${all.map(one => `${one}::after`).join(',')} { margin-left:${style.gap}; }`);
    }
    const sheet = document.createElement('style');
    sheet.id = 'thay-gap';
    sheet.textContent = added.join('\n');
    document.head.appendChild(sheet);
  };
  addEventListener('DOMContentLoaded', () => { if (!spaced()) space(); setTimeout(listen, 0); });
})();
