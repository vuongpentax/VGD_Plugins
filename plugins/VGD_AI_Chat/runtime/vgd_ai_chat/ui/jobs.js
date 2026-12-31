// Bảng chia việc của bot điều phối (mcp/VGD_AI_Chat_Panel/app/jobs_room.rb): nằm trong đoạn chat, đổi tại chỗ khi có việc đổi tình trạng.
// Nạp trước phần mã trong index.html, dùng chung $ và các hàm ở đó. Nơi chạy khung chat không có bot điều phối thì không gửi tin board, nút cũng không hiện.
let board = null, boardBox = null;
// Các dòng đang mở chi tiết, để vẽ lại khỏi bị đóng
const openJobs = new Set();
// moi: chưa bấm Chạy. phep: đang có câu xin phép
const JOB_MARKS = { xong: '✓', bo: '–', hong: '!', hoi: '?', phep: '?' };

function jobButton(name, label, run, main) {
  const b = document.createElement('button');
  b.type = 'button'; b.dataset.do = name; b.textContent = label; b.onclick = run;
  if (main) b.className = 'main';
  return b;
}

function jobPart(title, body) {
  const part = document.createElement('div'), head = document.createElement('small');
  head.textContent = title;
  part.append(head, body);
  return part;
}

function jobText(text) { const p = document.createElement('p'); p.textContent = text; return p; }

function jobSheet(rows) {
  const table = document.createElement('table');
  rows.forEach(row => {
    const line = table.insertRow();
    line.insertCell().textContent = row.ten;
    line.insertCell().textContent = row.gia_tri + (row.don_vi === 'không' ? '' : ' ' + row.don_vi);
    line.title = [row.tep, row.mon].filter(Boolean).join(', ');
  });
  return table;
}

function jobMore(job) {
  const more = document.createElement('div');
  more.className = 'more';
  if (job.tom_tat) more.append(jobPart('Đã làm', jobText(job.tom_tat)));
  if (job.phieu.length) more.append(jobPart('Phiếu số liệu', jobSheet(job.phieu)));
  if (job.tep.length) {
    const files = document.createElement('p');
    files.innerHTML = job.tep.map(file => spot(escapeHtml(file), escapeHtml(file))).join('\n');
    more.append(jobPart('File làm ra', files));
  }
  more.append(jobPart('Lời giao', jobText(job.lam)));
  if (job.cho.length) more.append(jobPart('Chờ', jobText('việc ' + job.cho.join(', '))));
  if (job.giao.length && !job.phieu.length) more.append(jobPart('Phải giao', jobText(job.giao.join(', '))));
  const buttons = document.createElement('div');
  buttons.className = 'row';
  if (job.state === 'cho' || job.state === 'moi') buttons.append(skipButton(job));
  if (buttons.children.length) more.append(buttons);
  return more;
}

function skipButton(job) {
  const skip = jobButton('skip', 'Bỏ', () => {
    if (skip.classList.contains('sure')) return sketchup.board_skip(job.so);
    skip.classList.add('sure'); skip.textContent = 'Bỏ thật?';
  });
  skip.title = 'Không làm việc này. Việc nào chờ nó thì cũng đứng lại';
  skip.onblur = () => { skip.classList.remove('sure'); skip.textContent = 'Bỏ'; };
  return skip;
}

// Nằm ngoài phần xổ, để bấm được ngay khi dòng đang thu gọn
function chatButton(job) {
  const chat = jobButton('open', '', () => goJob(job.so));
  chat.className = 'chat';
  chat.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 4.5h14A1.5 1.5 0 0 1 20.5 6v9a1.5 1.5 0 0 1-1.5 1.5h-7L7.5 20v-3.5H5A1.5 1.5 0 0 1 3.5 15V6A1.5 1.5 0 0 1 5 4.5z"/></svg><span>Chat</span>';
  chat.title = `Xem đoạn chat của việc ${job.so}`;
  chat.setAttribute('aria-label', chat.title);
  return chat;
}

function goJob(number) { leaveDraft(() => sketchup.board_open(number)); }

function jobRow(job) {
  const row = document.createElement('div'), box = document.createElement('details'), head = document.createElement('summary'), mark = document.createElement('i'), words = document.createElement('span');
  const name = document.createElement('b'), where = document.createElement('small'), said = document.createElement('small'), buttons = document.createElement('div');
  row.className = 'job ' + job.state; row.dataset.job = job.so;
  mark.textContent = JOB_MARKS[job.state] || job.so; mark.setAttribute('aria-hidden', 'true');
  name.textContent = `${job.so}. ${job.ten}`;
  where.textContent = [job.app, job.file].filter(Boolean).join(', ');
  said.className = 'said'; said.textContent = job.said;
  words.append(name, where, said); head.append(mark, words);
  box.open = openJobs.has(job.so);
  // Bấm là nhớ ngay: bảng có thể được vẽ lại trước khi trình duyệt báo là dòng đã xổ. Lúc bấm thì dòng còn ở tình trạng cũ
  head.onclick = () => { box.open ? openJobs.delete(job.so) : openJobs.add(job.so); };
  box.append(head, jobMore(job));
  buttons.className = 'row';
  if (job.state === 'phep' || job.state === 'hoi') buttons.append(jobButton('see', job.state === 'phep' ? 'Xem câu hỏi' : 'Trả lời', () => goJob(job.so), true));
  if (job.state === 'hong' || job.state === 'dung') buttons.append(jobButton('again', 'Làm lại', () => sketchup.board_again(job.so)));
  // Việc chưa tới lượt thì nút Bỏ nằm trong phần xổ ra, cho bảng gọn
  if (['hong', 'hoi', 'dung'].includes(job.state)) buttons.append(skipButton(job));
  row.append(box);
  if (job.chat) { row.classList.add('talks'); row.append(chatButton(job)); }
  if (buttons.children.length) row.append(buttons);
  return row;
}

function drawBoard() {
  if (!boardBox) return;
  const at = document.activeElement, held = at && boardBox.contains(at) && at.dataset.do && [at.closest('[data-job]') ? at.closest('[data-job]').dataset.job : '', at.dataset.do];
  boardBox.textContent = '';
  if (!board || !board.list.length) return;
  const title = document.createElement('strong'), about = document.createElement('p'), buttons = document.createElement('div'), done = board.list.filter(job => job.state === 'xong').length;
  title.textContent = 'Bảng chia việc';
  about.textContent = board.over ? `Xong ${done} trên ${board.list.length} việc.` : board.draft ? 'Xem rồi bấm Chạy. Muốn đổi chỗ nào thì nhắn.' : board.running ? `Đang chạy, xong ${done} trên ${board.list.length} việc.` : `Đang dừng, xong ${done} trên ${board.list.length} việc.`;
  buttons.className = 'row';
  if (board.draft || board.can) buttons.append(jobButton('go', board.draft ? 'Chạy' : 'Chạy tiếp', () => sketchup.board_go(board.dau), true));
  if (board.running) buttons.append(jobButton('stop', 'Dừng hết', () => sketchup.board_stop()));
  boardBox.append(title, about, ...board.list.map(jobRow), buttons);
  if (board.draft) {
    const note = document.createElement('p');
    note.className = 'fine'; note.textContent = 'Bấm Chạy là duyệt cách chia việc. Xoá, đổi tên, lưu đè file thì từng bot vẫn hỏi riêng.';
    boardBox.append(note);
  }
  const back = held && boardBox.querySelector(held[0] ? `[data-job="${held[0]}"] [data-do=${held[1]}]` : `:scope > .row [data-do=${held[1]}]`);
  if (back) back.focus();
}

// Đặt bảng xuống cuối đoạn chat
function placeBoard() {
  if (!boardBox) { boardBox = document.createElement('section'); boardBox.id = 'board'; boardBox.setAttribute('aria-label', 'Bảng chia việc'); }
  $('messages').appendChild(boardBox);
  $('welcome').hidden = true;
}

// Bong bóng đang thu gọn cũng phải biết: bảng còn chạy, hay có việc đang chờ người dùng
const boardMoving = () => !!board && !!board.moving;
function boardAsks() {
  const job = board && board.list.find(one => one.state === 'phep' || one.state === 'hoi');
  return job ? `Việc ${job.so} ${job.state === 'phep' ? 'chờ cho phép' : 'chờ trả lời'}` : '';
}

function showBoard(e) {
  const follow = atBottom();
  if (boardMoving() && !e.moving && tray.folded) unseen = true;
  board = e;
  $('boss').hidden = !e.able;
  $('boss').setAttribute('aria-pressed', e.on);
  if (!e.list.length) { if (boardBox) boardBox.remove(); }
  else if (!boardBox || !boardBox.isConnected) placeBoard();
  drawBoard();
  if (follow) toBottom();
  refreshSend();
  showStrip();
}

// Đổi qua đoạn chat khác: bảng của đoạn mới tới sau
function forgetBoard() { board = null; drawBoard(); }
const bossOn = () => !!board && board.on;
