// Mục Điện thoại (Telegram) của bong bóng chung: dán mã bot, quét mã QR để ghép, bật tắt, ngắt (phone.rb). Mã bot chỉ đi một chiều từ đây sang phần chat, không bao giờ hiện lại.

// ---- mã QR: kiểu byte, mức sửa lỗi M, cỡ 1 tới 6 (tối đa 106 ký tự), đủ cho địa chỉ t.me. Theo ISO/IEC 18004
const QR_SIZES = [null, [10, 1, 16], [16, 1, 28], [26, 1, 44], [18, 2, 32], [24, 2, 43], [16, 4, 27]];
const QR_EXP = [], QR_LOG = [];
for (let i = 0, x = 1; i < 255; i += 1) { QR_EXP[i] = x; QR_LOG[x] = i; x *= 2; if (x > 255) x ^= 285; }
const qrTimes = (a, b) => (a && b ? QR_EXP[(QR_LOG[a] + QR_LOG[b]) % 255] : 0);

function qrCheck(data, count) {
  let gen = [1];
  for (let i = 0; i < count; i += 1) {
    const next = new Array(gen.length + 1).fill(0);
    gen.forEach((g, j) => { next[j] ^= g; next[j + 1] ^= qrTimes(g, QR_EXP[i]); });
    gen = next;
  }
  const rest = data.concat(new Array(count).fill(0));
  for (let i = 0; i < data.length; i += 1) { const lead = rest[i]; if (lead) gen.forEach((g, j) => { rest[i + j] ^= qrTimes(g, lead); }); }
  return rest.slice(data.length);
}

function qrCells(text) {
  const bytes = [...new TextEncoder().encode(text)];
  const version = QR_SIZES.findIndex(one => one && one[1] * one[2] - 2 >= bytes.length);
  if (version < 0) return null;
  const [checks, blocks, each] = QR_SIZES[version], size = 17 + 4 * version, room = blocks * each;
  // Dữ liệu: 0100, độ dài 8 bit, chữ, 0000, rồi 236, 17 xen nhau cho đầy
  const bits = [];
  const put = (value, count) => { for (let i = count - 1; i >= 0; i -= 1) bits.push((value >> i) & 1); };
  put(4, 4); put(bytes.length, 8); bytes.forEach(b => put(b, 8)); put(0, 4);
  while (bits.length % 8) bits.push(0);
  const data = [];
  for (let i = 0; i < bits.length; i += 8) data.push(parseInt(bits.slice(i, i + 8).join(''), 2));
  for (let pad = 236; data.length < room; pad = pad === 236 ? 17 : 236) data.push(pad);
  const parts = Array.from({ length: blocks }, (_, i) => data.slice(i * each, (i + 1) * each)), tails = parts.map(part => qrCheck(part, checks)), stream = [];
  for (let i = 0; i < each; i += 1) parts.forEach(part => stream.push(part[i]));
  for (let i = 0; i < checks; i += 1) tails.forEach(tail => stream.push(tail[i]));

  const cells = Array.from({ length: size }, () => new Array(size).fill(null));
  const square = (row, col, reach, dark) => {
    for (let r = -reach; r <= reach; r += 1) for (let c = -reach; c <= reach; c += 1) {
      if (cells[row + r] && cells[row + r][col + c] !== undefined) cells[row + r][col + c] = dark(Math.max(Math.abs(r), Math.abs(c)));
    }
  };
  [[3, 3], [3, size - 4], [size - 4, 3]].forEach(([r, c]) => square(r, c, 4, far => far !== 2 && far !== 4));
  if (version > 1) square(size - 7, size - 7, 2, far => far !== 1);
  for (let i = 8; i < size - 8; i += 1) cells[6][i] = cells[i][6] = i % 2 === 0;
  // Chừa chỗ cho phần ghi kiểu mặt nạ
  const format = [];
  for (let i = 0; i < 15; i += 1) {
    const one = i < 6 ? [i, 8] : i < 8 ? [i + 1, 8] : i === 8 ? [8, 7] : [8, 14 - i], two = i < 8 ? [8, size - 1 - i] : [size - 15 + i, 8];
    format.push([one, two]);
    [one, two].forEach(([r, c]) => { cells[r][c] = false; });
  }
  cells[size - 8][8] = true;
  const free = cells.map(row => row.map(cell => cell === null));
  let at = 0;
  for (let right = size - 1, up = true; right > 0; right -= 2, up = !up) {
    if (right === 6) right = 5;
    for (let i = 0; i < size; i += 1) {
      const r = up ? size - 1 - i : i;
      [right, right - 1].forEach(c => { if (free[r][c]) { cells[r][c] = at < stream.length * 8 && ((stream[at >> 3] >> (7 - (at & 7))) & 1) === 1; at += 1; } });
    }
  }
  // Mặt nạ nào cũng đọc được, nhưng chọn cái ít mảng đặc nhất cho máy ảnh dễ bắt
  const masks = [(r, c) => (r + c) % 2, r => r % 2, (r, c) => c % 3, (r, c) => (r + c) % 3, (r, c) => ((r >> 1) + Math.floor(c / 3)) % 2, (r, c) => (r * c) % 2 + (r * c) % 3, (r, c) => ((r * c) % 2 + (r * c) % 3) % 2, (r, c) => ((r + c) % 2 + (r * c) % 3) % 2];
  return masks.map((mask, number) => {
    const made = cells.map((row, r) => row.map((cell, c) => (free[r][c] && mask(r, c) === 0 ? !cell : cell)));
    // 00 là mức M
    let rest = number << 10;
    for (let i = 14; i >= 10; i -= 1) if ((rest >> i) & 1) rest ^= 1335 << (i - 10);
    const word = ((number << 10) | rest) ^ 21522;
    format.forEach((places, i) => places.forEach(([r, c]) => { made[r][c] = ((word >> i) & 1) === 1; }));
    return [qrNoise(made), made];
  }).sort((a, b) => a[0] - b[0])[0][1];
}

function qrNoise(cells) {
  const size = cells.length;
  let bad = 0, dark = 0;
  const line = get => {
    let run = 0, last = null, words = '';
    for (let i = 0; i < size; i += 1) {
      const cell = get(i);
      words += cell ? 1 : 0;
      run = cell === last ? run + 1 : 1; last = cell;
      if (run === 5) bad += 3; else if (run > 5) bad += 1;
    }
    ['10111010000', '00001011101'].forEach(mark => { for (let i = words.indexOf(mark); i >= 0; i = words.indexOf(mark, i + 1)) bad += 40; });
  };
  for (let i = 0; i < size; i += 1) { line(c => cells[i][c]); line(r => cells[r][i]); }
  for (let r = 0; r < size; r += 1) for (let c = 0; c < size; c += 1) {
    if (cells[r][c]) dark += 1;
    if (r && c && cells[r][c] === cells[r - 1][c] && cells[r][c] === cells[r][c - 1] && cells[r][c] === cells[r - 1][c - 1]) bad += 3;
  }
  return bad + 10 * Math.floor(Math.abs(dark * 20 / (size * size) - 10));
}

function drawQr(text) {
  const cells = qrCells(text), size = cells.length + 8;
  const path = cells.map((row, r) => row.map((cell, c) => (cell ? `M${c + 4} ${r + 4}h1v1h-1z` : '')).join('')).join('');
  // Luôn đen trên trắng, giao diện tối thì máy ảnh vẫn đọc được
  return `<svg viewBox="0 0 ${size} ${size}" shape-rendering="crispEdges" role="img" aria-label="Mã QR để ghép điện thoại"><path fill="#fff" d="M0 0h${size}v${size}H0z"/><path fill="#000" d="${path}"/></svg>`;
}

// ---- mục trong khung chat
let phone = { stage: 'chua' }, phoneClock = null, phoneUntil = 0;
const PHONE_NET = { sai_ma: 'Telegram không nhận mã bot này nữa. Bấm Ngắt điện thoại rồi nối lại bằng mã mới.', may_khac: 'Có máy khác hoặc chương trình khác đang dùng bot này. Mỗi máy tính cần một bot riêng.',
  mat_mang: 'Chưa tới được Telegram, đang tự thử lại. Máy có mạng mà cứ báo vậy thì nhà mạng có thể đang chặn Telegram.' };

function showPhone(e) {
  phone = e;
  const linked = e.stage === 'bat' || e.stage === 'tat', shown = { chua: 'phone-new', kiem: 'phone-new', ghep: 'phone-pair', xac: 'phone-who', bat: 'phone-linked', tat: 'phone-linked' }[e.stage];
  ['phone-new', 'phone-pair', 'phone-who', 'phone-linked'].forEach(id => { $(id).hidden = id !== shown; });
  $('phone-error').textContent = e.error || PHONE_NET[e.net] || '';
  $('phone-error').hidden = !$('phone-error').textContent;
  $('phone-go').disabled = e.stage === 'kiem';
  $('phone-go').textContent = e.stage === 'kiem' ? 'Đang hỏi Telegram…' : 'Nối';
  if (e.stage === 'ghep') {
    $('phone-token').value = '';
    $('phone-code-box').hidden = !e.code;
    $('phone-qr').innerHTML = e.code ? drawQr(e.link) : '';
    $('phone-bot').textContent = '@' + e.bot;
    $('phone-code').textContent = e.code ? e.code.replace(/(\d{4})/, '$1 ') : '';
    phoneUntil = Date.now() + (e.left || 0) * 1000;
  }
  clearInterval(phoneClock);
  if (e.stage === 'ghep' && e.code) { tellLeft(); phoneClock = setInterval(tellLeft, 1000); }
  if (e.stage === 'xac') $('phone-name').textContent = e.who;
  if (linked) {
    $('phone-on').checked = e.stage === 'bat';
    $('phone-folder').textContent = e.thu_muc || 'Google Drive trên máy (chưa thấy, bấm nút dưới để chỉ chỗ)';
    $('phone-now').textContent = e.stage === 'bat' ? `Đang nghe ${e.who}, nhắn qua @${e.bot}.` : `Đang tắt. ${e.who} nhắn thì máy không nhận.`;
  }
  sureUnpair(false);
  $('phone-top').hidden = e.stage !== 'bat';
  $('phone-top').title = $('phone-now').textContent + ' Bấm để tắt hoặc ngắt';
  $('phone-top').setAttribute('aria-label', $('phone-top').title);
  $('phone-top').classList.toggle('bad', Boolean(e.net));
}
function tellLeft() {
  const left = Math.max(0, Math.ceil((phoneUntil - Date.now()) / 1000));
  $('phone-left').textContent = `Mã dùng được ${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')} nữa.`;
}
function sureUnpair(asking) {
  $('phone-unpair').textContent = asking ? 'Bấm lần nữa để ngắt' : 'Ngắt điện thoại';
  $('phone-unpair').classList.toggle('sure', asking);
}
function openPhone(open) {
  $('phone').hidden = !open;
  $('phone-item').setAttribute('aria-expanded', open);
  $('phone-top').setAttribute('aria-expanded', open);
  if (!open) return;
  openRules(false); openKnow(false); openSkills(false); openOutside(false); openCraft(false); openKept(false); openDiary(false); openUpdate(false);
  $('log').scrollTop = 0;
  sketchup.phone();
}
function startPhone() {
  $('phone-item').onclick = () => { openDrawer(false); openPhone($('phone').hidden); };
  $('phone-top').onclick = () => openPhone($('phone').hidden);
  document.querySelectorAll('[data-phone-open]').forEach(b => { b.onclick = () => sketchup.phone_open(b.dataset.phoneOpen); });
  const go = () => { if ($('phone-token').value.trim()) sketchup.phone_link($('phone-token').value); };
  $('phone-go').onclick = go;
  $('phone-token').addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); go(); } });
  $('phone-again').onclick = () => sketchup.phone_code();
  $('phone-cancel').onclick = () => sketchup.phone_cancel();
  $('phone-yes').onclick = () => sketchup.phone_sure(true);
  $('phone-no').onclick = () => sketchup.phone_sure(false);
  $('phone-on').onchange = () => sketchup.phone_on($('phone-on').checked);
  $('phone-unpair').onclick = () => { if ($('phone-unpair').classList.contains('sure')) sketchup.phone_unpair(); else sureUnpair(true); };
  $('phone-pick').onclick = () => sketchup.phone_folder();
  $('phone-close').onclick = () => openPhone(false);
}
