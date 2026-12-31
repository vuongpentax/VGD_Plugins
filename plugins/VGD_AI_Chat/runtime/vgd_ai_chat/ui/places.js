// File, thư mục bot nhắc tới trong câu trả lời: bấm để mở, nút nhỏ bên cạnh mở thư mục chứa nó.
// Trang chỉ đoán chữ nào giống đường dẫn rồi hỏi places.rb; có thật trên máy thì mới thành nút. Nạp trước phần vẽ chữ của index.html.
const PLACE_ENDINGS = 'pdf|xlsx?|csv|docx?|pptx?|txt|md|skp|skb|layout|dwg|dxf|dwt|max|obj|fbx|dae|3ds|stl|ifc|pln|pla|png|jpe?g|gif|webp|tiff?|bmp|psd|ai|cdr|eps|svg|mp4|zip|rar|rb|lsp|ms|json';
// Chữ đã qua escapeHtml nên < > " là &lt; &gt; &quot;
const PLACE_CHAR = '(?:(?!&(?:lt|gt|quot);|\\*\\*)[^|?*:\\n])';
const PLACE_START = '(?:file:\\/\\/\\/(?:[A-Za-z]:)?|\\b[A-Za-z]:[\\\\/])';
// Theo thứ tự: [tên](<đường dẫn>), [tên](đường dẫn), đường dẫn có đuôi, đường dẫn tới hết dòng, tên file trơ
const PLACE_PARTS = new RegExp('(\\[[^\\]\\n]+\\]\\(&lt;(?:(?!&gt;).)+&gt;\\)|\\[[^\\]\\n]+\\]\\(' + PLACE_START + '[^\\n()]*(?:\\([^\\n()]*\\)[^\\n()]*)*\\)|'
  + PLACE_START + PLACE_CHAR + '*?\\.(?:' + PLACE_ENDINGS + ')(?![\\w.]*\\w)|' + PLACE_START + PLACE_CHAR + '+|[\\w\\u00C0-\\u1EF9][\\w\\u00C0-\\u1EF9.\\-]*\\.(?:' + PLACE_ENDINGS + ')(?!\\w))', 'i');
const PLACE_WHOLE = new RegExp('^(?:' + PLACE_START + '.+|[^\\\\/:|?*\\n]+\\.(?:' + PLACE_ENDINGS + '))$', 'i');

const spot = (path, label, more = '') => `<span class="spot" data-path="${path}">${label}${more}</span>`;
// piece: phần khớp PLACE_PARTS
function placeIn(piece) {
  const named = piece.match(/^\[([^\]]+)\]\((?:&lt;(.+)&gt;|(.+))\)$/);
  if (!named) { const tail = piece.match(/[\s.,;:!)\]]*$/)[0]; return spot(piece.slice(0, piece.length - tail.length), piece.slice(0, piece.length - tail.length)) + tail; }
  const path = named[2] || named[3];
  return /&(?:lt|gt|quot);|[*|?]/.test(path) || !new RegExp('^' + PLACE_START, 'i').test(path) ? piece : spot(path, named[1], ` <small>(${path})</small>`);
}
// Chữ thường, không có định dạng nào khác
const placesOnly = escaped => escaped.split(PLACE_PARTS).map((piece, i) => i % 2 ? placeIn(piece) : piece).join('');

// Chỗ đã biết là có thật: chữ => { path, folder, opens }
const placesFound = new Map();
const FOLDER_ICON = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3.5 6.5h6l2 2.5h9v9.5h-17z"/></svg>';
function dressSpots() {
  document.querySelectorAll('#messages .spot:not(.ok)').forEach(el => {
    const place = placesFound.get(el.dataset.path);
    if (!place) return;
    el.classList.add('ok');
    const more = el.querySelector('small'), open = document.createElement('button');
    if (more) more.remove();
    open.type = 'button'; open.className = 'link'; open.innerHTML = el.innerHTML.trim();
    open.title = (place.folder ? 'Mở thư mục ' : place.opens ? 'Mở ' : 'Chỉ chỗ nằm của ') + place.path;
    open.onclick = () => sketchup.open_place(place.path, false);
    el.textContent = ''; el.appendChild(open);
    if (place.folder || !place.opens) return;
    const beside = document.createElement('button');
    beside.type = 'button'; beside.className = 'beside'; beside.innerHTML = FOLDER_ICON; beside.title = 'Mở thư mục chứa file này';
    beside.setAttribute('aria-label', beside.title);
    beside.onclick = () => sketchup.open_place(place.path, true);
    el.appendChild(beside);
  });
}
let spotTimer = null;
function askSpots() {
  clearTimeout(spotTimer);
  // Câu đang chạy ra dần thì chờ một nhịp rồi mới hỏi
  spotTimer = setTimeout(() => {
    const left = [...document.querySelectorAll('#messages .spot:not(.ok)')].map(el => el.dataset.path);
    if (left.length) sketchup.places([...new Set(left)].slice(-100));
  }, 300);
}
function showPlaces(e) {
  Object.keys(e.list).forEach(text => placesFound.set(text, e.list[text]));
  dressSpots();
}
new MutationObserver(() => { dressSpots(); askSpots(); }).observe(document.getElementById('messages'), { childList: true, subtree: true });
