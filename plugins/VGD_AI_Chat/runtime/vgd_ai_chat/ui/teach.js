// Dạy bot: quy tắc, kinh nghiệm, kỹ năng. Người dùng tự viết, hoặc đưa file .md vào rồi xem từng mục trước khi thêm (teach.rb, rules.rb, experience.rb, skills.rb).
// Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
const MD_FILES = ['md', 'markdown', 'txt'], MD_BYTES = 200000, MD_COUNT = 40;
const TEACH = {
  rules: { box: 'rules', one: 'quy tắc' },
  notes: { box: 'know', one: 'kinh nghiệm' },
  skills: { box: 'skills', one: 'kỹ năng' }
};

const make = (tag, css, text) => { const el = document.createElement(tag); if (css) el.className = css; if (text !== undefined) el.textContent = text; return el; };

function smallButton(row, label, action) {
  const b = make('button', '', label);
  b.onclick = () => action(b);
  row.appendChild(b);
  return b;
}

// Xoá là mất hẳn nên phải bấm hai lần
function deleteButton(row, action) {
  smallButton(row, 'Xoá', b => { if (b.className === 'sure') return action(); b.className = 'sure'; b.textContent = 'Xoá hẳn?'; })
    .onblur = e => { e.target.className = ''; e.target.textContent = 'Xoá'; };
}

// Ô sửa ngay tại chỗ. topic: có thêm ô ghi tên việc
function editor(el, words, topic, most, label, save, close) {
  const text = make('textarea'), row = make('div', 'row'), field = make('input', 'line');
  text.value = words; text.maxLength = most; text.rows = 3; text.setAttribute('aria-label', label);
  field.value = topic || ''; field.maxLength = 40; field.placeholder = 'Việc gì (Tủ bếp, Mặt bằng...)'; field.setAttribute('aria-label', 'Việc gì');
  smallButton(row, 'Lưu', () => { if (!text.value.trim()) return text.focus(); close(); save(text.value, field.value); });
  smallButton(row, 'Thôi', close);
  el.textContent = '';
  el.append(...(topic === undefined ? [text, row] : [text, field, row]));
  text.focus();
}

// ---- file .md
let mdKind = 'rules', taught = null;

function pickMd(kind) {
  mdKind = kind;
  $('pick-md').click();
}

async function readMd(kind, list) {
  const good = [], bad = [];
  if (list.length > MD_COUNT) bad.push(`Mỗi lần tối đa ${MD_COUNT} file, chỉ đọc ${MD_COUNT} file đầu.`);
  for (const file of list.slice(0, MD_COUNT)) {
    if (!MD_FILES.includes(ending(file.name))) { bad.push(`${file.name}: không phải file .md.`); continue; }
    if (file.size > MD_BYTES) { bad.push(`${file.name}: nặng quá ${MD_BYTES / 1000} KB.`); continue; }
    const text = plainText(new Uint8Array(await file.arrayBuffer()));
    if (text === null) bad.push(`${file.name}: không phải file chữ.`); else good.push([file.name, text]);
  }
  mdKind = kind;
  if (!good.length) return showTaught({ kind, items: [], errors: bad });
  taught = { errors: bad, from: good.length === 1 ? good[0][0] : `${good.length} file` };
  sketchup.teach(kind, good);
}

// Kéo file .md vào đúng mục đang mở thì là dạy bot; thả chỗ khác thì vẫn là gửi kèm tin nhắn
function teachDrop(target, list) {
  const box = target.closest && target.closest('[data-teach]');
  if (!box || !list.length || !list.every(f => MD_FILES.includes(ending(f.name)))) return false;
  readMd(box.dataset.teach, list);
  return true;
}

// Xem trước: mỗi mục một ô tick, mục không nhận được thì nói lý do
function showTaught(e) {
  const { box, one } = TEACH[e.kind], el = $(box).querySelector('.taught'), before = taught || { errors: [], from: '' };
  const errors = [...before.errors, ...e.errors], fine = e.items.filter(i => !i.no).length;
  taught = null;
  el.textContent = '';
  $(box).classList.add('teaching');
  el.hidden = false;
  if (e.items.length) el.append(make('p', 'found', `${e.items.length} ${one} trong ${before.from}`),
    make('p', '', 'File người khác gửi thì đọc qua trước khi thêm. Bỏ tick mục không muốn lấy. Không mục nào đổi được cấp độ quyền.'));
  errors.forEach(words => el.appendChild(make('p', 'bad', words)));
  e.items.forEach((item, i) => el.appendChild(e.kind === 'skills' ? taughtSkill(item, i) : taughtLine(item, i)));
  const row = make('div', 'row stay'), add = smallButton(row, '', () => {
    const picks = [...el.querySelectorAll('[data-at]')].filter(b => b.checked).map(b => [+b.dataset.at, (b.closest('.rule').querySelector('.about') || {}).value || '']);
    const empty = [...el.querySelectorAll('.about')].find(a => !a.value.trim() && a.closest('.rule').querySelector('[data-at]').checked);
    if (empty) { empty.classList.add('need'); return empty.focus(); }
    add.disabled = true;
    sketchup.teach_add(e.kind, picks);
  });
  const count = () => { const n = el.querySelectorAll('[data-at]:checked').length; add.textContent = `Thêm ${n} ${one}`; add.disabled = !n; };
  add.className = 'main';
  add.hidden = !fine;
  smallButton(row, fine ? 'Thôi' : 'Đóng', () => closeTaught(box));
  el.appendChild(row);
  el.onchange = count;
  count();
  $('log').scrollTop = 0;
}

function tick(item, i) {
  const box = make('input', 'vgd-checkbox');
  box.type = 'checkbox'; box.checked = !item.no; box.disabled = !!item.no; box.dataset.at = i;
  return box;
}

function taughtLine(item, i) {
  const el = make('label', 'rule pickable'), words = make('span', '', item.text);
  if (item.topic) words.prepend(make('b', 'topic', item.topic));
  if (item.no) { el.classList.add('no'); words.appendChild(make('small', 'bad', item.no)); }
  el.append(tick(item, i), words);
  return el;
}

function taughtSkill(item, i) {
  const el = make('div', 'rule pickable'), side = make('div'), name = make('label', '', item.title), about = make('textarea', 'about');
  const box = tick(item, i);
  box.id = `taught-${i}`; name.htmlFor = box.id;
  about.value = item.about; about.rows = 2; about.maxLength = 500; about.placeholder = 'Dùng khi nào? Ví dụ: dựng hoặc sửa tủ bếp'; about.setAttribute('aria-label', `Dùng ${item.title} khi nào`);
  about.oninput = () => about.classList.remove('need');
  side.append(name, about);
  if (item.no || item.note) side.appendChild(make('small', item.no ? 'bad' : '', item.no || item.note));
  if (item.no) el.classList.add('no');
  el.append(box, side);
  return el;
}

function closeTaught(box) {
  $(box).classList.remove('teaching');
  $(box).querySelector('.taught').hidden = true;
}

function taughtDone(e) {
  const { box, one } = TEACH[e.kind], el = $(box).querySelector('.taught');
  closeTaught(box);
  el.textContent = '';
  el.appendChild(make('p', 'found', e.count ? `Đã thêm ${e.count} ${one}. Áp dụng từ tin nhắn sau.` : `Chưa thêm ${one} nào.`));
  e.errors.forEach(words => el.appendChild(make('p', 'bad', words)));
  el.hidden = false;
}

// Mỗi lúc một mục mở
function openTeach(box, button, open, load) {
  $(box).hidden = !open;
  $(button).setAttribute('aria-expanded', open);
  if (!open) return closeTaught(box);
  [[openRules, 'rules'], [openKnow, 'know'], [openSkills, 'skills'], [openOutside, 'outside'], [openCraft, 'craft'], [openPhone, 'phone'], [openKept, 'kept'], [openDiary, 'diary'], [openUpdate, 'update']].forEach(([shut, other]) => { if (other !== box) shut(false); });
  $('log').scrollTop = 0;
  load();
}

// ---- quy tắc
let ruleData = { list: [] }, ruleEditing = null, ruleAdding = false;

function showRules(e) {
  ruleData = e;
  $('rules-open').lastElementChild.textContent = 'Quy tắc' + (e.list.length ? ` (${e.list.length})` : '');
  $('rule-error').hidden = !e.error;
  $('rule-error').textContent = e.error || '';
  if (ruleAdding && !e.error) $('rule-text').value = '';
  ruleAdding = false;
  $('rule-size').textContent = e.list.length ? `Gửi kèm ${e.size.toLocaleString('vi-VN')} ký tự ở tin đầu của mỗi đoạn chat, lúc đổi quy tắc, và lặp lại sau mỗi 10 tin. Áp dụng từ tin nhắn sau.` : 'Nhắn "từ nay nhớ là..." thì bot cũng đề nghị lưu vào đây, bấm Lưu mới tính.';
  // Đang sửa chữ thì chưa vẽ lại, để không mất phần đang gõ
  if (!ruleEditing) drawRules();
}

function drawRules() {
  $('rule-list').textContent = '';
  ruleData.list.forEach((r, i) => {
    const el = make('div', 'rule'), row = make('div', 'row');
    smallButton(row, 'Sửa', () => {
      if (ruleEditing) return;
      ruleEditing = r.id;
      editor(el, r.text, undefined, 500, 'Sửa quy tắc', text => { if (text.trim() !== r.text) sketchup.rule_edit(r.id, text); }, () => { ruleEditing = null; drawRules(); });
    });
    deleteButton(row, () => sketchup.rule_delete(r.id));
    el.append(make('div', '', `${i + 1}. ${r.text}`), row);
    $('rule-list').appendChild(el);
  });
}

function addRule() {
  if (!$('rule-text').value.trim()) return $('rule-text').focus();
  ruleAdding = true;
  sketchup.rule_add($('rule-text').value);
}

const openRules = open => openTeach('rules', 'rules-open', open, () => sketchup.rules());

// ---- kinh nghiệm. offers: bot đề xuất, chưa lưu, đang chờ xem
let knowData = { list: [], offers: [] }, knowEditing = null, knowAdding = false;

function showKnow(e) {
  knowData = e;
  $('know-open').lastElementChild.textContent = 'Kinh nghiệm' + (e.list.length ? ` (${e.list.length})` : '');
  $('know-error').hidden = !e.error;
  $('know-error').textContent = e.error || '';
  if (knowAdding && !e.error) $('know-text').value = '';
  knowAdding = false;
  $('know-offering').checked = e.offering;
  $('know-size').textContent = !e.list.length ? 'Chưa có kinh nghiệm nào.'
    : e.all ? `Gửi kèm ${e.size.toLocaleString('vi-VN')} ký tự cùng lúc với quy tắc.` : 'Nhiều rồi nên chỉ gửi kèm phần mới nhất, phần còn lại bot tự tìm khi gặp đúng việc.';
  if (!knowEditing) drawKnow();
  showOffer();
}

function drawKnow() {
  $('know-offers').textContent = $('know-list').textContent = '';
  knowData.offers.forEach(n => $('know-offers').appendChild(offerRow(n)));
  knowData.list.forEach(n => {
    const el = make('div', 'rule'), row = make('div', 'row');
    smallButton(row, 'Sửa', () => editKnow(n, el, (text, topic) => sketchup.exp_edit(n.id, text, topic)));
    deleteButton(row, () => sketchup.exp_delete(n.id));
    el.append(knowWords(n), row);
    $('know-list').appendChild(el);
  });
}

function knowWords(n) {
  const words = make('div', '', n.text);
  if (n.topic) words.prepend(make('b', 'topic', n.topic));
  return words;
}

function offerRow(n) {
  const el = make('div', 'rule offered'), row = make('div', 'row');
  smallButton(row, 'Lưu', () => sketchup.offer_take(n.id, n.text, n.topic)).className = 'main';
  smallButton(row, 'Sửa', () => editKnow(n, el, (text, topic) => sketchup.offer_take(n.id, text, topic)));
  smallButton(row, 'Bỏ qua', () => sketchup.offer_skip(n.id));
  el.append(make('small', '', 'Bot đề xuất, chưa lưu'), knowWords(n), row);
  return el;
}

function editKnow(n, el, save) {
  if (knowEditing) return;
  knowEditing = n.id;
  editor(el, n.text, n.topic || '', 600, 'Sửa kinh nghiệm', save, () => { knowEditing = null; drawKnow(); });
}

function addKnow() {
  if (!$('know-text').value.trim()) return $('know-text').focus();
  knowAdding = true;
  sketchup.exp_add($('know-text').value, $('know-topic').value);
}

// Đề xuất mới nhất hiện ngay trên ô nhắn. Không chặn việc đang làm, bấm lúc nào cũng được
function showOffer() {
  const n = knowData.offers[knowData.offers.length - 1], more = knowData.offers.length - 1;
  $('offer').hidden = !n || !$('know').hidden;
  if (!n) return;
  const words = `Lưu kinh nghiệm này cho lần sau? ${n.topic ? n.topic + ': ' : ''}${n.text}${more ? ` (còn ${more} đề xuất nữa)` : ''}`;
  $('offer').firstElementChild.textContent = $('offer').title = words;
  $('offer-yes').onclick = () => sketchup.offer_take(n.id, n.text, n.topic);
  $('offer-no').onclick = () => sketchup.offer_skip(n.id);
}

function openKnow(open) {
  openTeach('know', 'know-open', open, () => sketchup.notes());
  showOffer();
}

// ---- kỹ năng
function showSkills(e) {
  $('skill-list').textContent = e.list.length ? '' : 'Chưa có kỹ năng nào.';
  e.list.forEach(s => {
    const el = make('div', 'rule'), label = make('label'), box = make('input', 'vgd-checkbox'), text = make('span', '', s.title || s.name), row = make('div', 'row');
    box.type = 'checkbox'; box.checked = s.on;
    box.onchange = () => sketchup.toggle_skill(s.name, box.checked);
    text.appendChild(make('small', '', s.description));
    label.title = s.description;
    label.append(box, text);
    smallButton(row, 'Xem', b => { const open = el.querySelector('.strange'); if (open) { open.remove(); b.textContent = 'Xem'; } else { b.textContent = 'Thu lại'; sketchup.skill_text(s.name); } });
    deleteButton(row, () => sketchup.skill_delete(s.name));
    el.dataset.name = s.name;
    el.append(label, row);
    $('skill-list').appendChild(el);
  });
}

function showSkillText(e) {
  const el = [...$('skill-list').children].find(c => c.dataset && c.dataset.name === e.name);
  if (el && !el.querySelector('.strange')) el.appendChild(make('div', 'strange vgd-selectable', e.text || 'Không đọc được kỹ năng này.'));
}

const openSkills = open => openTeach('skills', 'skills-open', open, () => sketchup.skills());
