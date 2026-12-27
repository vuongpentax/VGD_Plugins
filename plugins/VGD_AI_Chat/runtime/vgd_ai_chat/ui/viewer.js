// Xem lại ảnh, tệp ngay trong khung chat: ảnh thì phóng to, kéo được; PDF lật từng trang; Word, Excel, bản vẽ chữ thì hiện phần chữ bot đã đọc.
// Tệp đã gửi do sent_files.rb giữ trên máy. Nạp sau files.js, dùng chung $ và phần đọc PDF ở đó.
const LOOK_KEPT = 5, LOOK_MOST = 8, PDF_SIDE = 2200;
const IMAGE_TYPES = { png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', gif: 'image/gif', webp: 'image/webp' };
// list: các món xem được từ chỗ vừa bấm, { src, ten } là ảnh chưa gửi, { id, ten, loai } là món đã nhận. back: nút vừa bấm, đóng thì trả con trỏ về đó
let looking = null;
// Vài món mới xem, để lật qua lại khỏi tải lại
const looked = new Map();

// pick: ghi chú cần chỉ ra trên ảnh
function openViewer(list, at, back, pick) {
  if (!looking) sketchup.widen(true);
  looking = { list, at, back, page: 1, pick };
  $('viewer').hidden = false;
  $('viewer-close').focus();
  showLook();
}

function closeViewer() {
  if (!looking) return;
  const back = looking.back;
  looking = null; picture = null; noting = false;
  $('viewer').hidden = true;
  $('viewer-stage').textContent = $('viewer-pins').textContent = '';
  sketchup.widen(false);
  if (back && back.isConnected) back.focus();
}

function moveLook(step) {
  const at = looking.at + step;
  if (at < 0 || at >= looking.list.length) return;
  Object.assign(looking, { at, page: 1, pick: undefined });
  showLook();
}

function showLook() {
  const item = looking.list[looking.at], many = looking.list.length > 1;
  $('viewer-name').textContent = item.ten; $('viewer-name').title = item.ten;
  $('viewer-count').textContent = many ? `${looking.at + 1}/${looking.list.length}` : '';
  $('viewer-back').hidden = $('viewer-next').hidden = !many;
  $('viewer-back').disabled = !looking.at; $('viewer-next').disabled = looking.at === looking.list.length - 1;
  $('viewer-open').hidden = $('viewer-pages').hidden = true;
  if (item.taking) return sayLook(`Đang chụp ${item.ten}…`);
  if (item.src) return showPicture(item.src, item.ten);
  const known = looked.get(item.id);
  if (known) return showKnown(item, known);
  sayLook('Đang mở…');
  sketchup.look(item.id);
}

const lookingAt = id => looking && looking.list[looking.at].id === id;

function keepLook(id, value) {
  looked.delete(id);
  looked.set(id, value);
  if (looked.size > LOOK_KEPT) looked.delete(looked.keys().next().value);
}

// Ảnh, PDF thì ruột tệp tới sau, theo từng khúc
function lookResult(e) {
  if (e.gone) return lookingAt(e.id) && sayLook('Không còn tệp này trên máy.');
  keepLook(e.id, { ...e, parts: [], done: !['anh', 'pdf'].includes(e.loai) });
  if (lookingAt(e.id)) showKnown(looking.list[looking.at], looked.get(e.id));
}

function lookData(e) {
  const known = looked.get(e.id);
  if (!known || known.done) return;
  known.parts.push(e.data);
  if (!e.last) return;
  known.done = true;
  if (lookingAt(e.id)) showKnown(looking.list[looking.at], known);
}

function showKnown(item, known) {
  $('viewer-open').hidden = !known.mo;
  if (!known.done) return sayLook('Đang mở…');
  if (known.loai === 'anh') return showPicture(`data:${IMAGE_TYPES[ending(known.ten)] || 'image/png'};base64,${known.parts.join('')}`, item.ten);
  if (known.loai === 'pdf') return showPdf(item, known);
  if (!known.phan.length) return sayLook(known.mo ? 'Loại tệp này không hiện được ở đây. Bấm Mở bằng phần mềm của máy.' : 'Loại tệp này không hiện được ở đây.');
  const box = document.createElement('div');
  box.className = 'look-text vgd-selectable'; box.tabIndex = 0;
  known.phan.forEach(part => {
    if (known.phan.length > 1) { const title = document.createElement('strong'); title.textContent = part.ten; box.appendChild(title); }
    const text = document.createElement('pre'); text.textContent = part.chu; box.appendChild(text);
  });
  stage(box);
}

async function showPdf(item, known) {
  const page = looking.page;
  const still = () => lookingAt(item.id) && looking.page === page;
  try {
    if (!known.doc) { sayLook('Đang mở…'); known.doc = await openPdf(Uint8Array.from(atob(known.parts.join('')), c => c.charCodeAt(0))); known.parts = []; }
    if (!still()) return;
    $('viewer-pages').hidden = known.doc.numPages < 2;
    $('viewer-page').textContent = `Trang ${page}/${known.doc.numPages}`;
    $('viewer-up').disabled = page === 1; $('viewer-down').disabled = page === known.doc.numPages;
    const drawn = await known.doc.getPage(page), base = drawn.getViewport({ scale: 1 }), viewport = drawn.getViewport({ scale: PDF_SIDE / Math.max(base.width, base.height) });
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(viewport.width); canvas.height = Math.round(viewport.height);
    await drawn.render({ canvasContext: canvas.getContext('2d'), viewport }).promise;
    drawn.cleanup();
    if (still()) showPicture(canvas.toDataURL('image/jpeg', 0.9), `${item.ten}, trang ${page}`);
  } catch (error) { if (still()) sayLook(error.message); }
}

function turnPage(step) {
  const known = looking && looked.get(looking.list[looking.at].id), page = looking ? looking.page + step : 0;
  if (!known || !known.doc || page < 1 || page > known.doc.numPages) return;
  looking.page = page;
  showPdf(looking.list[looking.at], known);
}

function stage(el) {
  picture = null;
  $('viewer-stage').textContent = '';
  $('viewer-stage').appendChild(el);
  $('viewer-zoom').hidden = true;
  showNotes();
}
function sayLook(text) {
  const el = document.createElement('p');
  el.textContent = text; el.setAttribute('role', 'status');
  stage(el);
}

// ---- phóng to, kéo. scale 1 là đúng cỡ điểm ảnh; mới mở thì thu cho vừa khung
let picture = null;

function showPicture(src, name) {
  const img = new Image();
  img.alt = name; img.draggable = false; img.className = 'look-image';
  img.onload = () => { if (img.parentNode) { picture = { img, wide: img.naturalWidth, tall: img.naturalHeight }; $('viewer-zoom').hidden = false; fitPicture(); showNotes(looking.pick); } };
  img.onerror = () => { if (img.parentNode) sayLook('Không mở được ảnh này.'); };
  stage(img);
  img.src = src;
}

function fitPicture() {
  if (!picture) return;
  const box = $('viewer-stage');
  picture.fit = Math.min(1, box.clientWidth / picture.wide, box.clientHeight / picture.tall);
  Object.assign(picture, { scale: picture.fit, x: 0, y: 0, whole: true });
  placePicture();
}

// x, y: tâm ảnh lệch khỏi tâm khung. Không cho kéo mất ảnh ra ngoài
function placePicture() {
  const box = $('viewer-stage'), { img, wide, tall, scale } = picture;
  const [sideways, down] = [[wide, box.clientWidth], [tall, box.clientHeight]].map(([size, room]) => Math.max(0, (size * scale - room) / 2));
  picture.x = Math.max(-sideways, Math.min(sideways, picture.x)); picture.y = Math.max(-down, Math.min(down, picture.y));
  img.style.width = wide + 'px'; img.style.height = tall + 'px';
  img.style.transform = `translate(-50%,-50%) translate(${picture.x}px,${picture.y}px) scale(${scale})`;
  box.classList.toggle('loose', sideways > 0 || down > 0);
  $('viewer-size').textContent = Math.round(scale * 100) + '%';
  placePins();
}

// Chỗ dưới con trỏ đứng yên khi phóng
function zoomPicture(times, at) {
  if (!picture) return;
  const box = $('viewer-stage').getBoundingClientRect(), before = picture.scale;
  const [x, y] = at ? [at.clientX - box.left - box.width / 2, at.clientY - box.top - box.height / 2] : [0, 0];
  picture.scale = Math.max(Math.min(picture.fit, 1), Math.min(LOOK_MOST, before * times));
  const change = picture.scale / before;
  picture.x = x - (x - picture.x) * change; picture.y = y - (y - picture.y) * change;
  picture.whole = picture.scale === picture.fit;
  placePicture();
}

function startViewer() {
  const box = $('viewer-space');
  let held = null;
  box.addEventListener('wheel', e => { if (picture) { e.preventDefault(); zoomPicture(e.deltaY < 0 ? 1.2 : 1 / 1.2, e); } }, { passive: false });
  box.addEventListener('pointerdown', e => { if (picture && e.button === 0 && !e.target.closest('.mark')) { held = { x: e.clientX - picture.x, y: e.clientY - picture.y, from: [e.clientX, e.clientY], still: true }; box.setPointerCapture(e.pointerId); } });
  box.addEventListener('pointermove', e => { 
    if (!held || !picture) return;
    if (held.still && Math.hypot(e.clientX - held.from[0], e.clientY - held.from[1]) < STILL) return;
    held.still = false;
    picture.x = e.clientX - held.x; picture.y = e.clientY - held.y; placePicture();
  });
  // Thả ra tại chỗ là bấm: đang ghi chú thì đặt một số ở đó
  box.addEventListener('pointerup', e => { const click = held && held.still; held = null; if (click) addPin(e); });
  box.addEventListener('pointercancel', () => { held = null; });
  box.addEventListener('dblclick', e => { if (picture && !noting) { if (picture.whole) zoomPicture((picture.fit < 1 ? 1 : 2) / picture.scale, e); else fitPicture(); } });
  // Khung rộng ra thì ảnh đang vừa khung vẫn vừa khung
  new ResizeObserver(() => { if (picture) { if (picture.whole) fitPicture(); else placePicture(); } }).observe(box);
  $('viewer-close').onclick = closeViewer;
  $('viewer-back').onclick = () => moveLook(-1);
  $('viewer-next').onclick = () => moveLook(1);
  $('viewer-up').onclick = () => turnPage(-1);
  $('viewer-down').onclick = () => turnPage(1);
  $('viewer-in').onclick = () => zoomPicture(1.4);
  $('viewer-out').onclick = () => zoomPicture(1 / 1.4);
  $('viewer-size').onclick = fitPicture;
  $('viewer-open').onclick = () => sketchup.look_open(looking.list[looking.at].id);
  // Nút đang chọn có thể vừa ẩn đi, nên nghe ở cả trang
  document.addEventListener('keydown', e => {
    if (!looking) return;
    // Đang gõ ghi chú thì Esc chỉ thôi gõ, các phím khác là của ô chữ
    const typing = e.target.tagName === 'TEXTAREA' && $('viewer').contains(e.target);
    if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); return typing ? $('viewer-note').focus() : closeViewer(); }
    if (e.key === 'Tab') {
      // Con trỏ ở lại trong khung xem
      const all = [...$('viewer').querySelectorAll('button, textarea, [tabindex="0"]')].filter(b => !b.disabled && b.offsetParent), end = e.shiftKey ? all[0] : all[all.length - 1];
      if (document.activeElement === end || !$('viewer').contains(document.activeElement)) { e.preventDefault(); all[e.shiftKey ? all.length - 1 : 0].focus(); }
      return;
    }
    if (typing) return;
    const go = { ArrowLeft: () => moveLook(-1), ArrowRight: () => moveLook(1), PageUp: () => turnPage(-1), PageDown: () => turnPage(1), '+': () => zoomPicture(1.4), '=': () => zoomPicture(1.4), '-': () => zoomPicture(1 / 1.4), 0: fitPicture }[e.key];
    if (go && !e.ctrlKey) { e.preventDefault(); e.stopPropagation(); go(); }
  }, true);
}

// ---- ảnh, tệp trong một tin đã gửi
function sentThings(things) {
  const box = document.createElement('div');
  box.className = 'sent';
  things.forEach((thing, i) => {
    const b = document.createElement('button');
    b.type = 'button'; b.title = `Xem ${thing.ten}`;
    if (thing.nho) { const img = document.createElement('img'); img.src = thing.nho; img.alt = thing.ten; b.className = 'thumb'; b.appendChild(img); }
    else { b.className = 'chip'; b.innerHTML = FILE_ICON; b.appendChild(document.createTextNode(thing.ten)); }
    b.setAttribute('aria-label', b.title);
    b.onclick = () => openViewer(things, i, b);
    box.appendChild(b);
  });
  return box;
}
const FILE_ICON = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 3.5h7l4 4v13H7zM14 3.5v4h4"/></svg>';

// Hình nhỏ gửi kèm để hiện trong đoạn chat, vẽ từ ảnh đang hiện ở ô nhắn
function smallPicture(img) {
  const [wide, tall] = 'naturalWidth' in img ? [img.naturalWidth, img.naturalHeight] : [img.width, img.height];
  if (!wide) return '';
  const scale = Math.min(1, 240 / wide, 180 / tall), canvas = document.createElement('canvas');
  canvas.width = Math.max(1, Math.round(wide * scale)); canvas.height = Math.max(1, Math.round(tall * scale));
  const pen = canvas.getContext('2d');
  pen.fillStyle = 'white'; pen.fillRect(0, 0, canvas.width, canvas.height);
  pen.drawImage(img, 0, 0, canvas.width, canvas.height);
  return canvas.toDataURL('image/jpeg', 0.72);
}
