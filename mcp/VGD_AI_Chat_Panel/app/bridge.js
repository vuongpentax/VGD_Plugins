// Chạy trước mọi thứ khác trong trang: cho trang gọi sketchup.<việc>(...) và nhận tin như khi nằm trong SketchUp
(() => {
  const start = __DAU__;
  // Cửa sổ trong suốt: trang ẩn cho tới khi biết phải vẽ ở đâu
  document.documentElement.classList.add('clear');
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
  addEventListener('DOMContentLoaded', () => setTimeout(listen, 0));
})();
