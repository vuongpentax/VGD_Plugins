// Hàng chờ: tin gửi lúc bot đang làm dở, bot xong việc trước thì tự làm tới (mcp/VGD_AI_Chat_Panel/app/queue_room.rb).
// Dừng, hoặc lượt đang chạy bị lỗi, thì tin bị giữ lại chờ bấm Làm tiếp. Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
// null: nơi chạy khung chat không có hàng chờ, đang làm thì chưa gửi thêm được
let queue = null;
const queueMoving = () => !!queue && queue.list.some(one => !one.held);
const typedSome = () => !!($('text').value.trim() || images.length || files.length);

function queueButton(name, label, run) {
  const b = document.createElement('button');
  b.type = 'button'; b.dataset.do = name; b.textContent = label; b.onclick = run;
  return b;
}

function queueRow(one) {
  const row = document.createElement('div'), words = document.createElement('div'), text = document.createElement('span'), more = document.createElement('small');
  row.dataset.queued = one.id;
  text.textContent = one.text; text.title = one.text; more.textContent = one.more;
  if (one.text.trim()) words.appendChild(text);
  if (one.more) words.appendChild(more);
  const edit = queueButton('edit', 'Sửa', () => {
    if (typedSome()) return addMessage('note', 'Ô nhắn đang có chữ hoặc tệp. Gửi hay xoá phần đó trước rồi bấm Sửa.');
    sketchup.queue_edit(one.id); $('text').focus();
  }), drop = queueButton('drop', 'Bỏ', () => sketchup.queue_drop(one.id));
  edit.title = 'Đưa tin này về ô nhắn để sửa'; drop.title = 'Không làm tin này nữa';
  row.append(words, edit, drop);
  return row;
}

function showQueue(e) {
  const at = document.activeElement, row = at && at.closest('[data-queued]'), again = row && [row.dataset.queued, at.dataset.do];
  const follow = atBottom();
  queue = e;
  $('queue').hidden = !e.list.length;
  $('queue').textContent = '';
  const held = e.list.filter(one => one.held), waits = e.list.filter(one => !one.held);
  if (waits.length) {
    const title = document.createElement('p');
    title.id = 'queue-title';
    $('queue').append(title, ...waits.map(queueRow));
    tellQueue();
  }
  if (held.length) {
    const title = document.createElement('p'), buttons = document.createElement('div'), go = queueButton('go', 'Làm tiếp', () => sketchup.queue_go()), drop = queueButton('clear', 'Bỏ hết', () => {
      // Bỏ là mất hẳn nên phải bấm hai lần
      if (drop.classList.contains('sure')) return sketchup.queue_clear();
      drop.classList.add('sure'); drop.textContent = 'Bỏ thật?';
    });
    drop.onblur = () => { drop.classList.remove('sure'); drop.textContent = 'Bỏ hết'; };
    title.textContent = (e.why === 'loi' ? 'Lượt vừa rồi bị lỗi' : 'Đã dừng') + `, còn giữ ${held.length} tin chưa làm.`;
    go.className = 'main'; buttons.className = 'row'; buttons.append(go, drop);
    $('queue').append(title, ...held.map(queueRow), buttons);
  }
  const back = again && $('queue').querySelector(`[data-queued="${again[0]}"] [data-do=${again[1]}]`);
  if (back) back.focus();
  if (follow) toBottom();
  refreshSend();
  showStrip();
}

// Đang có câu xin phép thì nói rõ tin chờ không trả lời thay được
function tellQueue() {
  if (!$('queue-title')) return;
  const n = queue.list.filter(one => !one.held).length;
  $('queue-title').textContent = document.querySelector('#messages .question') ? `${n} tin chờ. Bot đang chờ bấm ở câu hỏi phía trên, tin chờ không tính là trả lời.` : `${n} tin chờ, bot xong việc này sẽ làm tới.`;
}
