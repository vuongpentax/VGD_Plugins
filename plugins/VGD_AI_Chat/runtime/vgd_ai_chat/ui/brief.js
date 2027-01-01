// Rút gọn đoạn chat dài (mcp/VGD_AI_Chat_Panel/app/brief_room.rb): phiếu tóm tắt nằm ngay chỗ rút gọn, bấm mới xổ ra; phần chat phía trên còn nguyên để xem lại.
// Nạp trước phần mã trong index.html, dùng chung $ và các hàm ở đó. Nơi chạy khung chat không rút gọn được thì không gửi tin brief.
let brief = null;
// Phiếu đang sửa dở: vẽ lại đoạn chat không được làm mất chữ đang gõ
let briefDraft = null;
// Đang tự rút gọn thì lời nhắc chat dài không cần hiện
const briefOn = () => !!brief && (brief.auto || brief.writing);

function briefButton(name, label, run, main) {
  const b = document.createElement('button');
  b.type = 'button'; b.dataset.do = name; b.textContent = label; b.onclick = run;
  if (main) b.className = 'main';
  return b;
}

function placeBrief(text, more) {
  const follow = atBottom(), el = document.createElement('details');
  el.className = 'msg phieu'; el.dataset.ma = more.ma;
  el.open = !!briefDraft && briefDraft.ma === more.ma;
  $('messages').appendChild(el);
  $('welcome').hidden = true;
  drawBrief(el, text, more);
  if (follow) toBottom();
  return el;
}

function drawBrief(el, text, more) {
  const head = document.createElement('summary'), about = document.createElement('p'), buttons = document.createElement('div'), latest = !!brief && brief.ma === el.dataset.ma, cost = more.ton;
  el.briefText = text; el.briefMore = more;
  el.textContent = '';
  head.textContent = `Đã rút gọn phần trên${more.dai ? ` (${count(more.dai)} token)` : ''} thành phiếu tóm tắt, bot làm tiếp từ phiếu`;
  about.textContent = 'Kèm theo phiếu: các tin anh/chị đã nhắn và hai lượt cuối, chép nguyên văn (dài quá thì cắt bớt). Phần chat phía trên vẫn còn để xem, bot cũng tìm lại được.' + (cost ? ` Lập phiếu tốn: gửi mới ${count(cost.new || 0)}${cost.cached ? ', đọc lại ' + count(cost.cached) : ''}, trả lời ${count(cost.out || 0)} token.` : '');
  buttons.className = 'row';
  if (briefDraft && briefDraft.ma === el.dataset.ma && latest) {
    const box = document.createElement('textarea');
    box.value = briefDraft.text; box.setAttribute('aria-label', 'Phiếu tóm tắt'); box.oninput = () => { briefDraft.text = box.value; };
    buttons.append(briefButton('save', 'Lưu', () => { const words = box.value; briefDraft = null; sketchup.brief_save(el.dataset.ma, words); }, true),
      briefButton('cancel', 'Thôi', () => { briefDraft = null; drawBrief(el, text, more); }));
    return el.append(head, box, buttons);
  }
  const body = document.createElement('div');
  body.className = 'body vgd-selectable'; body.innerHTML = markdown(text);
  if (latest) {
    buttons.append(briefButton('edit', 'Sửa phiếu', () => { briefDraft = { ma: el.dataset.ma, text: el.briefText }; drawBrief(el, el.briefText, more); el.querySelector('textarea').focus(); }));
    if (brief.back) buttons.append(briefButton('back', 'Nối lại đoạn đầy đủ', () => sketchup.brief_back(el.dataset.ma)));
  }
  el.append(head, body, about);
  if (buttons.children.length) el.append(buttons);
}

function showBrief(e) {
  brief = e;
  $('briefing').hidden = !e.writing;
  $('brief-set').hidden = false;
  $('brief-auto').checked = e.auto;
  $('brief-now').disabled = !e.can || e.writing;
  document.querySelectorAll('.msg.phieu').forEach(el => {
    const mine = el.dataset.ma === e.ma;
    // Đang gõ sửa thì để yên
    if (briefDraft && briefDraft.ma === el.dataset.ma && mine) return;
    drawBrief(el, mine && e.text ? e.text : el.briefText, el.briefMore);
  });
  tellLong();
}
