// Ghi chú đánh số ngay trên ảnh trong khung xem (viewer.js): bấm vào chỗ cần sửa rồi ghi. Ảnh là khung nhìn vừa chụp của SketchUp, 3ds Max, AutoCAD, ảnh dán, hoặc trang PDF.
// Các ghi chú gửi đi một lần cùng tin nhắn; bot làm xong số nào thì số đó được đánh dấu trong đoạn chat (notes.rb).
const NOTE_MOST = 99, NOTE_NARROW = 620, STILL = 5;
// Ảnh trong ô nhắn => { nguon, app, nhin, pins }. nhin: mã khung nhìn đã chụp, để hỏi món nằm dưới chỗ chấm. pin: { key, x, y, chu, cho, tai }
const marks = new Map();
// Các tin đã gửi có ghi chú: mã => { things, box }
const noteSets = new Map();
let noting = false, noteKey = 0, taking = null;

const pinsOf = src => (marks.get(src) || { pins: [] }).pins;
const sentPins = things => things.flatMap(thing => thing.ghi ? thing.ghi.pins : []);

// Số đếm liền qua các ảnh trong cùng một tin
function firstNumber(src) {
  let n = 1;
  for (const one of images) { if (one === src) break; n += pinsOf(one).length; }
  return n;
}

// Theo đúng thứ tự ảnh, để gửi đi hoặc giữ nháp
const noteList = () => images.map(src => { const m = marks.get(src); return m && { nguon: m.nguon, app: m.app, nhin: m.nhin, pins: m.pins.map(({ x, y, chu, cho, tai }) => ({ x, y, chu, cho, tai })) }; }).map(m => m || null);

function takeNotes(list) {
  marks.clear();
  (list || []).forEach((m, i) => { if (m && images[i]) marks.set(images[i], { ...m, pins: (m.pins || []).map(pin => ({ ...pin, key: ++noteKey })) }); });
}

const part = (tag, name, text) => { const el = document.createElement(tag); if (name) el.className = name; if (text) el.textContent = text; return el; };

// ---- trong khung xem

const lookItem = () => looking && looking.list[looking.at];
const shownPins = () => { const item = lookItem(); return !item ? [] : item.src ? pinsOf(item.src) : item.ghi ? item.ghi.pins : []; };
const numberOf = (pin, i) => pin.n || firstNumber(lookItem().src) + i;

// Vẽ lại các số và danh sách. pick: ghi chú cần đưa con trỏ tới
function showNotes(pick) {
  const item = lookItem(), layer = $('viewer-pins'), pins = picture ? shownPins() : [], writing = Boolean(item && item.src && noting && picture);
  layer.textContent = '';
  $('viewer-note').hidden = !picture;
  $('viewer-note').setAttribute('aria-pressed', writing);
  $('viewer-space').classList.toggle('noting', writing);
  pins.forEach((pin, i) => {
    const b = part('button', 'mark' + (pin.xong === true ? ' done' : ''), String(numberOf(pin, i)));
    b.type = 'button'; b.title = pin.chu || (writing ? 'Kéo để dời' : ''); b.setAttribute('aria-label', `Ghi chú ${numberOf(pin, i)}${pin.chu ? ': ' + pin.chu : ''}`);
    if (writing) holdPin(b, pin); else b.onclick = () => pickRow(i);
    layer.appendChild(b);
  });
  placePins();
  const side = $('viewer-side'), before = side.hidden;
  side.hidden = !(writing || pins.length);
  if (!side.hidden) fillSide(item, pins, writing);
  if (before !== side.hidden && picture && picture.whole) fitPicture();
  if (pick !== undefined && pins[pick]) pickRow(pick);
}

function fillSide(item, pins, writing) {
  const list = $('viewer-list');
  list.textContent = '';
  $('viewer-hint').textContent = !pins.length ? 'Bấm vào chỗ cần sửa trên hình rồi ghi.' : writing ? 'Bấm chỗ khác để thêm số, kéo số để dời.' : '';
  $('viewer-hint').hidden = !$('viewer-hint').textContent;
  pins.forEach((pin, i) => {
    const row = part('div', 'row-note'), n = numberOf(pin, i), body = part('div', 'body');
    row.appendChild(part('b', 'num' + (pin.xong === true ? ' done' : ''), String(n)));
    if (writing) {
      const text = part('textarea'), remove = part('button', 'icon');
      text.rows = 1; text.maxLength = 1000; text.spellcheck = false; text.value = pin.chu; text.placeholder = 'Cần sửa chi ở đây'; text.setAttribute('aria-label', `Ghi chú ${n}`);
      const tall = () => { text.style.height = 'auto'; text.style.height = text.scrollHeight + 2 + 'px'; };
      text.oninput = () => { pin.chu = text.value; tall(); keepDraft(); };
      text.onfocus = () => lightPin(i); text.onblur = () => lightPin(-1);
      text.onkeydown = e => { if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { e.preventDefault(); $('viewer-send').focus(); } };
      remove.type = 'button'; remove.title = 'Bỏ ghi chú này'; remove.setAttribute('aria-label', `Bỏ ghi chú ${n}`); remove.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>';
      remove.onclick = () => { pins.splice(i, 1); showNotes(); showImages(); keepDraft(); };
      body.append(text, part('small', 'spot', pin.cho)); row.append(body, remove);
      list.appendChild(row); tall();
    } else {
      body.append(part('span', '', pin.chu || 'Chỗ đã đánh dấu'), part('small', 'spot', pin.cho));
      if (pin.dap) body.appendChild(part('small', 'said', 'Bot: ' + pin.dap));
      row.append(body); list.appendChild(row);
    }
  });
  $('viewer-done').hidden = !writing;
}

function pickRow(i) {
  const row = $('viewer-list').children[i], text = row && row.querySelector('textarea');
  if (!row) return;
  row.scrollIntoView({ block: 'nearest' });
  if (text) text.focus(); else lightPin(i);
}

function lightPin(at) {
  [...$('viewer-pins').children].forEach((b, i) => b.classList.toggle('light', i === at));
  [...$('viewer-list').children].forEach((row, i) => row.classList.toggle('light', i === at));
}

// Số nằm đúng chỗ trên ảnh dù đang phóng hay kéo
function placePins() {
  const layer = $('viewer-pins');
  if (!picture) { layer.textContent = ''; return; }
  const pins = shownPins();
  [...layer.children].forEach((b, i) => {
    const pin = pins[i];
    if (!pin) return;
    b.style.left = layer.clientWidth / 2 + picture.x + (pin.x - 0.5) * picture.wide * picture.scale + 'px';
    b.style.top = layer.clientHeight / 2 + picture.y + (pin.y - 0.5) * picture.tall * picture.scale + 'px';
  });
}

// Chỗ con trỏ trên ảnh, từ 0 tới 1. null là ngoài ảnh
function onPicture(e, clamp) {
  const box = picture.img.getBoundingClientRect(), x = (e.clientX - box.left) / box.width, y = (e.clientY - box.top) / box.height;
  if (clamp) return [x, y].map(v => Math.max(0, Math.min(1, v)));
  return x < 0 || y < 0 || x > 1 || y > 1 ? null : [x, y];
}

// Bấm lên ảnh mà không kéo
function addPin(e) {
  const item = lookItem(), at = noting && item && item.src && picture && onPicture(e);
  if (!at) return;
  if (images.reduce((n, src) => n + pinsOf(src).length, 0) >= NOTE_MOST) return;
  if (!marks.has(item.src)) marks.set(item.src, { nguon: '', app: null, nhin: null, pins: [] });
  const pin = { key: ++noteKey, x: at[0], y: at[1], chu: '', cho: '', tai: '' };
  pinsOf(item.src).push(pin);
  askSpot(item.src, pin);
  showImages();
  showNotes(pinsOf(item.src).length - 1);
  keepDraft();
}

function holdPin(b, pin) {
  let from = null, moved = false;
  b.addEventListener('pointerdown', e => { if (e.button) return; from = [e.clientX, e.clientY]; moved = false; b.setPointerCapture(e.pointerId); });
  b.addEventListener('pointermove', e => {
    if (!from || (!moved && Math.hypot(e.clientX - from[0], e.clientY - from[1]) < STILL)) return;
    moved = true;
    [pin.x, pin.y] = onPicture(e, true);
    placePins();
  });
  b.addEventListener('pointerup', () => { if (moved) { Object.assign(pin, { cho: '', tai: '' }); askSpot(lookItem().src, pin); saySpot(pin); showImages(); keepDraft(); } from = null; });
  b.addEventListener('pointercancel', () => { from = null; });
  b.onclick = () => { if (!moved) pickRow(shownPins().indexOf(pin)); };
  b.onkeydown = e => { if (e.key === 'Delete') { shownPins().splice(shownPins().indexOf(pin), 1); showNotes(); showImages(); keepDraft(); } };
}

// Nhờ phần mềm cho biết món nằm dưới chỗ chấm
function askSpot(src, pin) {
  const view = marks.get(src).nhin;
  if (view) sketchup.note_spot(view, pin.key, pin.x, pin.y);
}

function noteSpot(e) {
  for (const m of marks.values()) {
    const pin = m.pins.find(one => one.key === e.key);
    if (!pin) continue;
    Object.assign(pin, { cho: e.cho || '', tai: e.tai || '' });
    saySpot(pin); keepDraft();
  }
}

function saySpot(pin) {
  const row = looking && $('viewer-list').children[shownPins().indexOf(pin)];
  if (row && row.querySelector('.spot')) row.querySelector('.spot').textContent = pin.cho;
}

// Bật tắt ghi chú. Ảnh đã gửi hay trang PDF thì chép qua ô nhắn rồi ghi lên bản đó
function toggleNotes() {
  const item = lookItem();
  if (!item || !picture) return;
  if (item.src) { noting = !noting; return showNotes(); }
  if (images.length + files.length >= FILE_COUNT) return addMessage('note', `Mỗi tin gửi tối đa ${FILE_COUNT} tệp, bỏ bớt rồi ghi chú tiếp.`);
  const src = picture.img.src;
  if (!images.includes(src)) images.push(src);
  if (!marks.has(src)) marks.set(src, { nguon: picture.img.alt, app: null, nhin: null, pins: [] });
  showImages(); keepDraft();
  noteOn(src);
}

function noteOn(src) {
  noting = true;
  openViewer(imageItems(), images.indexOf(src), $('note'));
}

const imageItems = () => images.map((src, n) => ({ src, ten: (marks.get(src) || {}).nguon || `Ảnh ${n + 1}` }));

// ---- chụp khung nhìn của phần mềm đang mở

function noteMenu() {
  const open = programs ? programs.list.flatMap(p => (p.windows || []).map(w => ({ app: p.id, pid: w.pid, name: `${p.name}: ${w.name}` }))) : [];
  const items = [...open.map(w => ({ label: w.name, note: 'Chụp khung nhìn đang hiện rồi ghi lên', run: () => takeView(w) })),
    ...images.map((src, i) => ({ label: (marks.get(src) || {}).nguon || `Ảnh ${i + 1}`, note: pinsOf(src).length ? `Ghi tiếp, đang có ${pinsOf(src).length} ghi chú` : 'Ghi lên ảnh trong ô nhắn', run: () => noteOn(src) }))];
  if (items.length === 1) return items[0].run();
  openMenu($('note'), items.length ? items : [{ text: 'Chưa mở phần mềm nào. Mở phần mềm lên, hoặc dán ảnh vào ô nhắn, rồi bấm lại.' }]);
}

function takeView(w) {
  if (images.length + files.length >= FILE_COUNT) return addMessage('note', `Mỗi tin gửi tối đa ${FILE_COUNT} tệp, bỏ bớt rồi ghi chú tiếp.`);
  taking = `${w.app}-${w.pid}`;
  openViewer([{ ten: w.name, taking }], 0, $('note'));
  sketchup.note_view(w.app, w.pid);
}

function noteView(e) {
  // Đóng khung xem trong lúc chờ là thôi
  const item = lookItem();
  if (!item || !item.taking || item.taking !== `${e.app}-${e.pid}`) return;
  if (!e.src) return sayLook(e.error || 'Không chụp được khung nhìn.');
  images.push(e.src);
  marks.set(e.src, { nguon: e.ten, app: e.app, nhin: e.id, pins: [] });
  showImages(); keepDraft();
  noteOn(e.src);
}

// ---- ảnh có số vẽ sẵn, cho bot xem. size: cỡ số so với cạnh dài của ảnh; hình nhỏ trong đoạn chat thì số phải to mới đọc được
const NOTE_SMALL = 0.055;
function burn(img, pins, first, size = 0.013) {
  const canvas = document.createElement('canvas'), pen = canvas.getContext('2d');
  canvas.width = img.naturalWidth; canvas.height = img.naturalHeight;
  pen.fillStyle = 'white'; pen.fillRect(0, 0, canvas.width, canvas.height);
  pen.drawImage(img, 0, 0);
  const r = Math.max(11, Math.round(Math.max(canvas.width, canvas.height) * size));
  pen.textAlign = 'center'; pen.textBaseline = 'middle'; pen.font = `bold ${Math.round(r * 1.25)}px sans-serif`;
  pins.forEach((pin, i) => {
    const x = pin.x * canvas.width, y = pin.y * canvas.height;
    pen.beginPath(); pen.arc(x, y, r, 0, Math.PI * 2); pen.fillStyle = 'rgb(208,40,44)'; pen.fill();
    pen.lineWidth = Math.max(2, r / 7); pen.strokeStyle = 'white'; pen.stroke();
    pen.fillStyle = 'white'; pen.fillText(String(first + i), x, y + r * 0.06);
  });
  return canvas;
}

// Ảnh không có ghi chú thì để trống
const drawnNotes = size => [...document.querySelectorAll('#images img')].map((img, i) => pinsOf(images[i]).length && img.naturalWidth ? burn(img, pinsOf(images[i]), firstNumber(images[i]), size) : null);

// ---- trong tin đã gửi: mỗi số một dòng, xong số nào đánh dấu số đó
function noteSheet(things, gc) {
  const box = part('div', 'noted');
  noteSets.set(gc, { things, box });
  fillSheet(gc);
  return box;
}

function fillSheet(gc) {
  const { things, box } = noteSets.get(gc), pins = sentPins(things), done = pins.filter(pin => pin.xong === true).length;
  box.textContent = '';
  box.appendChild(part('strong', '', done === pins.length ? `Xong cả ${pins.length} ghi chú` : `${done}/${pins.length} ghi chú đã xong`));
  things.forEach((thing, at) => (thing.ghi ? thing.ghi.pins : []).forEach((pin, i) => {
    const row = part('div', 'row-note'), tick = part('input', 'vgd-checkbox'), go = part('button', 'body');
    tick.type = 'checkbox'; tick.checked = pin.xong === true; tick.title = tick.checked ? 'Bỏ dấu xong' : 'Đánh dấu xong'; tick.setAttribute('aria-label', `Ghi chú ${pin.n} đã xong`);
    tick.onchange = () => sketchup.note_check(gc, pin.n, tick.checked);
    go.type = 'button'; go.title = 'Xem chỗ này trên ảnh';
    go.append(part('span', '', pin.chu || 'Chỗ đã đánh dấu'), part('small', 'spot', pin.cho));
    if (pin.dap) go.appendChild(part('small', pin.xong === false ? 'said ask' : 'said', (pin.xong === false ? 'Chưa xong: ' : 'Bot: ') + pin.dap));
    go.onclick = () => { openViewer(things, at, go, i); };
    row.append(tick, part('b', 'num' + (pin.xong === true ? ' done' : ''), String(pin.n)), go);
    box.appendChild(row);
  }));
}

function noteState(e) {
  const set = noteSets.get(e.gc);
  if (!set) return;
  const pin = sentPins(set.things).find(one => one.n === e.n), follow = atBottom();
  if (!pin) return;
  if (e.xong === null || e.xong === undefined) delete pin.xong; else pin.xong = e.xong;
  if (e.dap) pin.dap = e.dap;
  fillSheet(e.gc);
  if (looking && shownPins().includes(pin)) showNotes();
  if (follow) toBottom();
}

function startNotes() {
  $('note').onclick = () => toggleMenu($('note'), noteMenu);
  $('viewer-note').onclick = toggleNotes;
  $('viewer-later').onclick = () => { closeViewer(); $('text').focus(); };
  $('viewer-send').onclick = () => { closeViewer(); send(); $('text').focus(); };
  new ResizeObserver(() => $('viewer').classList.toggle('narrow', $('viewer').clientWidth < NOTE_NARROW)).observe($('viewer'));
}
