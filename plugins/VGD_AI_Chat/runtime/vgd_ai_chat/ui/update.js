// Có bản mới và nút Cập nhật của bong bóng chung (mcp/VGD_AI_Chat_Panel/app/cap_nhat.rb). Trang chỉ hiện và chuyển lần bấm; không bao giờ tự bấm cập nhật.
// Nơi chạy khung chat không cập nhật được thì không gửi tin update, và mục này không hiện.
let update = null;
const UPDATE_BUSY = ['tai', 'hen', 'cai'];

function updateWords(e) {
  if (e.stage === 'do') return 'Đang xem trên GitHub có bản mới không…';
  if (e.stage === 'tai') return `Đang tải bản ${e.new.version}…`;
  if (e.stage === 'hen') return `Đã tải xong bản ${e.new.version}. Bot làm xong việc đang dở, hết tin chờ thì tự cập nhật. Muốn liền thì bấm Dừng.`;
  if (e.stage === 'cai') return 'Đang cập nhật. Khung chat tắt chừng một phút rồi tự mở lại.';
  if (e.new) return `Có bản ${e.new.version}${e.new.trial ? ' (bản thử)' : ''}, ${(e.new.size / 1e6).toFixed(1).replace('.', ',')} MB. Đang dùng ${e.now}.`;
  return e.stage === 'moi' ? `Đang là bản mới nhất, ${e.now}.` : `Đang dùng ${e.now}.`;
}

function showUpdate(e) {
  const first = !update;
  update = e;
  // Báo lại là trang chạy được: trình cài chờ tin này mới coi là lên bản xong
  if (first) sketchup.update_page();
  const busy = UPDATE_BUSY.includes(e.stage), ready = !!e.new && !busy;
  $('update-item').hidden = false;
  $('update-dot').hidden = !ready;
  $('update-item').title = e.new ? `Có bản ${e.new.version}` : `Đang dùng ${e.now}`;
  $('update-now').textContent = updateWords(e);
  $('update-error').textContent = e.error || '';
  $('update-error').hidden = !e.error;
  $('update-notes').textContent = '';
  // Lời phát hành là chữ từ mạng: chỉ đặt làm chữ, không bao giờ làm HTML
  (e.new ? e.new.notes : []).forEach(note => { const li = document.createElement('li'); li.textContent = note; $('update-notes').appendChild(li); });
  const wait = (e.waiting || []).join(', ');
  $('update-wait').hidden = !wait;
  $('update-wait').textContent = wait ? `Phần trong ${wait} còn bản cũ, vì lúc cập nhật phần mềm đang mở. Đóng rồi mở lại là lên bản mới.` : '';
  $('update-trial').checked = e.trial;
  $('update-trial').disabled = busy;
  $('update-go').hidden = !ready;
  $('update-check').hidden = busy || ready;
  $('update-check').disabled = e.stage === 'do';
  $('update-cancel').hidden = !['tai', 'hen'].includes(e.stage);
  showUpdateBar();
}

// Dòng nhắc phía trên ô nhắn: kết quả lần cập nhật vừa rồi, việc đang làm, hoặc có bản mới. Đang mở mục Cập nhật thì khỏi nhắc
function showUpdateBar() {
  const e = update, busy = UPDATE_BUSY.includes(e.stage), open = !$('update').hidden, fresh = e.new && !e.quiet;
  // Báo xong mà chưa bấm Đóng thì nhường chỗ cho bản mới hơn; báo hỏng thì giữ tới khi đọc
  const done = e.done && e.done.ok && (busy || fresh) ? null : e.done;
  const words = done ? done.text : busy ? updateWords(e) : fresh ? `Có bản mới ${e.new.version}` : '';
  $('update-bar').hidden = !words || (open && !done);
  $('update-bar').querySelector('span').textContent = words;
  $('update-bar').classList.toggle('bad', !!done && !done.ok);
  $('bar-seen').hidden = !done;
  $('bar-go').hidden = $('bar-more').hidden = $('bar-later').hidden = !!done || busy;
  $('bar-cancel').hidden = !!done || !['tai', 'hen'].includes(e.stage);
}

function openUpdate(open, check) {
  $('update').hidden = !open;
  $('update-item').setAttribute('aria-expanded', open);
  if (update) showUpdateBar();
  if (!open) return;
  openRules(false); openKnow(false); openSkills(false); openOutside(false); openCraft(false); openPhone(false); openKept(false); openDiary(false);
  $('log').scrollTop = 0;
  if (check && !update.new) sketchup.update_check();
}

function startUpdate() {
  $('update-item').onclick = () => { openDrawer(false); openUpdate($('update').hidden, true); };
  $('update-check').onclick = () => sketchup.update_check();
  $('update-go').onclick = $('bar-go').onclick = () => sketchup.update_go();
  $('update-cancel').onclick = $('bar-cancel').onclick = () => sketchup.update_cancel();
  $('bar-later').onclick = () => sketchup.update_later();
  $('bar-more').onclick = () => openUpdate(true);
  $('bar-seen').onclick = () => sketchup.update_seen();
  $('update-trial').onchange = () => sketchup.update_trial($('update-trial').checked);
  $('update-close').onclick = () => openUpdate(false);
}
