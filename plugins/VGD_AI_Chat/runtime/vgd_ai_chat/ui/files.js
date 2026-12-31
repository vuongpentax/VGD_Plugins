// Tệp gửi kèm tin nhắn: nhận tệp từ nút, kéo thả, dán; lấy chữ từ PDF và tệp chữ; vẽ trang PDF thành ảnh khi bot cần.
// Word, Excel, PowerPoint, DXF do attachments.rb đọc. Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
const FILE_LIMIT = 30e6, FILE_COUNT = 10, PART = 900000;
// Số trang PDF lấy chữ ngay lúc thêm; trang sau vẫn xem được bằng hình
const PDF_PAGES = 300;
const PLAIN_IMAGES = ['image/png', 'image/jpeg', 'image/gif', 'image/webp'];
const SKETCHUP_FILES = ['skp', 'layout', 'dwg', 'dae', '3ds', 'stl', 'ifc', 'ifczip', 'kmz'];
const REFUSED = {
  doc: 'Word bản cũ, mở ra rồi lưu lại thành .docx.', xls: 'Excel bản cũ, mở ra rồi lưu lại thành .xlsx.', ppt: 'PowerPoint bản cũ, mở ra rồi lưu lại thành .pptx.',
  xlsb: 'Mở bằng Excel rồi lưu lại thành .xlsx.', zip: 'Giải nén rồi thêm từng tệp.', rar: 'Giải nén rồi thêm từng tệp.', '7z': 'Giải nén rồi thêm từng tệp.',
  heic: 'Đổi sang JPG hoặc PNG rồi thêm lại.', heif: 'Đổi sang JPG hoặc PNG rồi thêm lại.', tif: 'Đổi sang JPG hoặc PNG rồi thêm lại.', tiff: 'Đổi sang JPG hoặc PNG rồi thêm lại.',
  psd: 'Xuất ra JPG hoặc PNG rồi thêm lại.', ai: 'Xuất ra PDF rồi thêm lại.', mp4: 'Bot không xem được video.', mov: 'Bot không xem được video.', mp3: 'Bot không nghe được âm thanh.', wav: 'Bot không nghe được âm thanh.', m4a: 'Bot không nghe được âm thanh.'
};
const OFFICE = { docx: 'docx', docm: 'docx', xlsx: 'xlsx', xlsm: 'xlsx', pptx: 'pptx', pptm: 'pptx' };

// files: tệp trong ô nhắn, { id, ten, note, tep } hoặc đang đọc (busy), hoặc không nhận được (error)
let files = [], fileQueue = Promise.resolve();
const fileWaits = {};
const ending = name => (/\.([^.]+)$/.exec(name) || [, ''])[1].toLowerCase();
const filesBusy = () => files.some(f => f.busy);
const readyFiles = () => files.filter(f => f.tep);
// Tệp đang đọc mà đổi tab hay đóng khung thì coi như chưa thêm được, và nói rõ
const draftFiles = () => files.map(f => f.busy ? { id: f.id, ten: f.ten, error: 'Chưa đọc xong thì khung chat bị đổi hoặc đóng, thêm lại tệp này.' } : f);

function addFiles(list) {
  list.forEach(file => {
    if (images.length + files.length >= FILE_COUNT) return addMessage('note', `Mỗi tin gửi tối đa ${FILE_COUNT} tệp, chưa thêm ${file.name}.`);
    if (PLAIN_IMAGES.includes(file.type)) return addImage(file);
    const item = { id: [...crypto.getRandomValues(new Uint8Array(4))].map(b => b.toString(16).padStart(2, '0')).join(''), ten: file.name || 'tệp dán', busy: true };
    files.push(item);
    showFiles(); keepDraft();
    fileQueue = fileQueue.then(() => takeFile(item, file)).catch(e => refuseFile(item, e.message));
  });
}

function addImage(file) {
  const reader = new FileReader();
  reader.onload = () => { images.push(reader.result); showImages(); keepDraft(); };
  reader.readAsDataURL(file);
}

function refuseFile(item, why) {
  Object.assign(item, { busy: false, error: why });
  showFiles();
}

async function takeFile(item, file) {
  if (!files.includes(item)) return;
  const end = ending(file.name || '');
  if (REFUSED[end]) return refuseFile(item, REFUSED[end]);
  if (!file.size) return refuseFile(item, 'Tệp trống, hoặc đây là thư mục.');
  if (file.size > FILE_LIMIT) return refuseFile(item, `Tệp ${Math.round(file.size / 1e6)} MB, khung chat nhận tối đa ${FILE_LIMIT / 1e6} MB. Tệp SketchUp, AutoCAD thì để trong thư mục dự án rồi nhắn tên tệp cho bot.`);
  if (/^image\//.test(file.type) && end !== 'dwg' && end !== 'dxf') return otherImage(item, file);
  const bytes = new Uint8Array(await file.arrayBuffer());
  let kind = OFFICE[end] || (SKETCHUP_FILES.includes(end) ? 'su' : null), pages = null, total = null;
  if (end === 'pdf' || String.fromCharCode(...bytes.subarray(0, 5)) === '%PDF-') [kind, pages, total] = ['pdf', ...await pdfText(item.id, bytes)];
  if (!kind) {
    const text = plainText(bytes);
    if (text === null) return refuseFile(item, end === 'dxf' ? 'DXF dạng nhị phân, lưu lại thành DXF dạng chữ (ASCII).' : 'Khung chat chưa đọc được loại tệp này.');
    kind = end === 'dxf' ? 'dxf' : 'chu';
    pages = [{ ten: 'Nội dung', chu: text }];
  }
  if (kind !== 'chu' && !await sendParts(item, 'tep', bytes)) return;
  if (pages && !await sendParts(item, 'chu', new TextEncoder().encode(JSON.stringify(pages)))) return;
  await new Promise(done => { fileWaits[item.id] = done; sketchup.file_done(item.id, item.ten, kind, total); });
}

// BMP, SVG, AVIF: trình duyệt mở được thì đổi thành PNG, vì các hãng không nhận thẳng
async function otherImage(item, file) {
  const url = URL.createObjectURL(file), img = new Image();
  try {
    img.src = url;
    await img.decode();
    const width = img.naturalWidth || 1000, height = img.naturalHeight || 1000, scale = Math.min(1, 2000 / Math.max(width, height)), canvas = document.createElement('canvas');
    canvas.width = Math.max(1, Math.round(width * scale)); canvas.height = Math.max(1, Math.round(height * scale));
    const pen = canvas.getContext('2d');
    pen.fillStyle = 'white'; pen.fillRect(0, 0, canvas.width, canvas.height);
    pen.drawImage(img, 0, 0, canvas.width, canvas.height);
    if (!files.includes(item)) return;
    files.splice(files.indexOf(item), 1);
    images.push(canvas.toDataURL('image/png'));
    showImages(); showFiles(); keepDraft();
  } catch (e) { refuseFile(item, 'Không mở được ảnh này. Đổi sang JPG hoặc PNG rồi thêm lại.'); } finally { URL.revokeObjectURL(url); }
}

// Chữ UTF-8, UTF-16, hoặc bảng mã Windows tiếng Việt mà Excel, AutoCAD bản cũ hay dùng. null là tệp không phải chữ
function plainText(bytes) {
  const mark = bytes[0] === 0xFF && bytes[1] === 0xFE ? 'utf-16le' : bytes[0] === 0xFE && bytes[1] === 0xFF ? 'utf-16be' : null;
  if (mark) return new TextDecoder(mark).decode(bytes);
  if (bytes.subarray(0, 8000).includes(0)) return null;
  try { return new TextDecoder('utf-8', { fatal: true }).decode(bytes); } catch (e) { return new TextDecoder('windows-1258').decode(bytes).normalize('NFC'); }
}

function base64(bytes) {
  let out = '';
  for (let i = 0; i < bytes.length; i += 0x8000) out += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  return btoa(out);
}

// Gửi từng khúc, SketchUp nhận xong khúc này mới gửi khúc sau. false là tệp đã bị bỏ hoặc bị từ chối
async function sendParts(item, slot, bytes) {
  for (let i = 0; i < bytes.length; i += PART) {
    if (!files.includes(item)) return false;
    const ok = await new Promise(done => { fileWaits[item.id] = done; sketchup.file_part(item.id, slot, base64(bytes.subarray(i, i + PART))); });
    if (!ok) return false;
  }
  return true;
}

function answerWait(id, value) {
  const done = fileWaits[id];
  delete fileWaits[id];
  if (done) done(value);
}

function fileResult(e) {
  const item = files.find(f => f.id === e.id);
  if (item) {
    if (e.error) refuseFile(item, e.error);
    else {
      Object.assign(item, e.value, { busy: false });
      if (pdfs[e.id]) { pdfs[e.value.tep] = pdfs[e.id]; }
      showFiles(); keepDraft();
    }
  }
  delete pdfs[e.id];
  answerWait(e.id, !e.error);
}

function showFiles() {
  $('files').textContent = '';
  files.forEach(f => {
    const el = document.createElement('div'), text = document.createElement('div'), name = document.createElement('strong'), note = document.createElement('span'), b = document.createElement('button');
    el.className = 'file' + (f.error ? ' bad' : '');
    name.textContent = f.ten; name.title = f.ten;
    note.textContent = f.busy ? 'Đang đọc...' : f.error || f.note;
    b.className = 'icon'; b.title = 'Bỏ tệp này'; b.setAttribute('aria-label', 'Bỏ tệp ' + f.ten); b.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>';
    b.onclick = () => { files = files.filter(x => x !== f); answerWait(f.id, false); showFiles(); keepDraft(); };
    text.append(name, note);
    if (f.tep) {
      const look = document.createElement('button'), all = readyFiles();
      look.type = 'button'; look.className = 'look'; look.title = 'Bấm để xem ' + f.ten;
      look.onclick = () => openViewer(all.map(x => ({ id: x.tep, ten: x.ten, loai: x.loai })), all.indexOf(f), look);
      look.append(...text.childNodes); text.replaceWith(look); el.append(look, b);
    } else el.append(text, b);
     $('files').appendChild(el);
  });
  const long = files.filter(f => f.long);
  $('files-long').hidden = !long.length;
  $('files-long').textContent = long.length ? `Tệp dài, bot đọc hết ${long.reduce((n, f) => n + f.dai, 0).toLocaleString('vi-VN')} ký tự thì tốn nhiều token. Nhắn rõ trang, sheet hay phần cần xem cho đỡ.` : '';
  refreshSend();
}

// ---- PDF: pdf.js chỉ nạp khi có tệp PDF đầu tiên
let pdfLibrary = null;
const pdfs = {}, pdfData = {};

function loadPdfLibrary() {
  if (!pdfLibrary) pdfLibrary = new Promise((done, fail) => {
    const script = document.createElement('script');
    script.src = 'vendor/pdf.bundle.js';
    const broken = () => { pdfLibrary = null; fail(new Error('Không nạp được phần đọc PDF.')); };
    script.onload = () => window.vgdPdf ? window.vgdPdf.then(done, broken) : broken();
    script.onerror = broken;
    document.head.appendChild(script);
  });
  return pdfLibrary;
}

// isEvalSupported false: không cho font trong PDF lạ biến thành mã chạy trong khung chat
async function openPdf(bytes) {
  const library = await loadPdfLibrary();
  try { return await library.getDocument({ data: bytes.slice(), isEvalSupported: false, enableXfa: false, verbosity: 0 }).promise; } catch (e) {
    throw new Error(e.name === 'PasswordException' ? 'PDF có mật khẩu. Lưu lại bản không mật khẩu rồi thêm.' : `PDF bị hỏng, không mở được (${e.message}).`);
  }
}

async function pdfText(id, bytes) {
  const doc = pdfs[id] = await openPdf(bytes), pages = [];
  for (let n = 1; n <= Math.min(doc.numPages, PDF_PAGES); n++) {
    const page = await doc.getPage(n);
    pages.push({ ten: `Trang ${n}`, chu: joinWords((await page.getTextContent()).items) });
    page.cleanup();
  }
  if (doc.numPages > PDF_PAGES) pages.push({ ten: 'Chưa đọc', chu: `Tệp có ${doc.numPages} trang, mới lấy chữ của ${PDF_PAGES} trang đầu. Trang sau xem bằng hinh.` });
  return [pages, doc.numPages];
}

// Chữ cùng hàng cách xa nhau là hai cột của bảng
function joinWords(items) {
  let out = '', last = null;
  items.forEach(i => {
    if (i.str.trim()) {
      const [a, b, , , x, y] = i.transform, size = Math.hypot(a, b) || 1, flat = Math.abs(b) < 0.01;
      if (last && !out.endsWith('\n')) {
        if (!flat || !last.flat) out += ' ';
        else if (Math.abs(y - last.y) > size * 0.5) out += '\n';
        else if (x - last.end > size * 1.5) out += ' | ';
        else if (x - last.end > size * 0.15) out += ' ';
      }
      out += i.str;
      last = { y, flat, end: x + i.width };
    }
    if (i.hasEOL && out && !out.endsWith('\n')) out += '\n';
  });
  return out.trim();
}

function keepPdfData(e) {
  if (e.first) pdfData[e.tep] = [];
  pdfData[e.tep].push(e.data);
}

// area: vùng cần xem, tính theo phần của trang từ 0 tới 1
async function drawPage(e) {
  const answer = (data, reason) => sketchup.page_drawn(e.id, data, reason);
  try {
    if (!pdfs[e.tep] && !pdfData[e.tep]) return answer('', 'missing');
    if (!pdfs[e.tep]) {
      const raw = atob(pdfData[e.tep].join(''));
      delete pdfData[e.tep];
      pdfs[e.tep] = await openPdf(Uint8Array.from(raw, c => c.charCodeAt(0)));
    }
    const page = await pdfs[e.tep].getPage(e.page), [left, top, right, bottom] = e.area, base = page.getViewport({ scale: 1 });
    // Trang dài và hẹp thì giữ chiều cao vừa phải
    const scale = Math.min(e.width / (base.width * (right - left)), e.width * 1.5 / (base.height * (bottom - top)));
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(base.width * (right - left) * scale); canvas.height = Math.round(base.height * (bottom - top) * scale);
    const viewport = page.getViewport({ scale, offsetX: -left * base.width * scale, offsetY: -top * base.height * scale });
    await page.render({ canvasContext: canvas.getContext('2d'), viewport }).promise;
    page.cleanup();
    answer(canvas.toDataURL('image/jpeg', 0.85).split(',')[1], '');
  } catch (error) { answer('', 'không vẽ được trang (' + error.message + ').'); }
}

// ---- kéo thả. Chặn mặc định ở cả trang, không thì thả tệp là trang của khung chat bị thay bằng tệp đó
const hasFiles = e => !!e.dataTransfer && [...e.dataTransfer.types].includes('Files');
// Thả file .md vào mục Quy tắc, Kinh nghiệm, Kỹ năng đang mở là dạy bot (teach.js), còn lại là gửi kèm tin nhắn
const dropMark = place => document.querySelectorAll('#composer, [data-teach]').forEach(el => el.classList.toggle('drop', el === place));
document.addEventListener('dragover', e => { if (hasFiles(e)) { e.preventDefault(); dropMark(e.target.closest('[data-teach]') || $('composer')); } });
document.addEventListener('dragleave', e => { if (!e.relatedTarget) dropMark(null); });
document.addEventListener('drop', e => { if (!hasFiles(e)) return; e.preventDefault(); dropMark(null); const list = [...e.dataTransfer.files]; if (!teachDrop(e.target, list)) addFiles(list); });
