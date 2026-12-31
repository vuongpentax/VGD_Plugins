// Mục Bản cũ: các file bot đè, xoá, đổi tên ở cấp Toàn quyền, đã cất lại trước (stash.rb). Chỉ người dùng bấm lấy lại được.
// Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
const KEPT_WORDS = { write: 'Đè', delete: 'Xoá', rename: 'Đổi tên', doi: 'Dời thư mục', bo_qua: 'Bỏ qua', web: 'Sửa trên OneDrive', mu: 'Lệnh không soi được' };

function showKept(e) {
  $('kept-about').textContent = e.list.length ? `Đang chiếm ${e.total}. Không tự xoá bản nào, muốn dọn thì mở thư mục.` : 'Chưa có bản cũ nào. Bật cấp Toàn quyền thì file nào bị đè, xoá, đổi tên cũng được cất vào đây trước.';
  $('kept-said').textContent = e.said || '';
  $('kept-said').hidden = !e.said;
  $('kept-said').classList.toggle('bad', !!e.bad);
  $('kept-list').textContent = '';
  e.list.forEach(one => {
    const row = make('div', 'rule'), place = one.goc.replace(/\\/g, '/').split('/'), name = place.pop();
    row.append(make('b', '', name), make('small', '', ` ${KEPT_WORDS[one.viec] || one.viec} lúc ${one.luc}${one.co ? ', ' + one.co : ''}`), make('small', 'where', place.join('/')));
    if (one.vi) row.appendChild(make('small', 'where bad', one.vi));
    if (one.ban) { const line = make('div', 'row'); smallButton(line, 'Lấy lại', b => { b.disabled = true; sketchup.kept_back(one.id); }); row.appendChild(line); }
    $('kept-list').appendChild(row);
  });
}

function openKept(open) {
  $('kept').hidden = !open;
  $('kept-open').setAttribute('aria-expanded', open);
  if (!open) return;
  openRules(false); openKnow(false); openSkills(false); openOutside(false); openCraft(false); openPhone(false); openDiary(false); openUpdate(false);
  $('log').scrollTop = 0;
  sketchup.kept();
}

function startKept() {
  $('kept-open').onclick = () => { openDrawer(false); openKept($('kept').hidden); };
  $('kept-folder').onclick = () => sketchup.kept_folder();
  $('kept-close').onclick = () => openKept(false);
}
