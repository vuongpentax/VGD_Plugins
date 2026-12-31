// Mục Nhật ký màn hình của bong bóng chung (app/nhat_ky.rb): bật tắt, xem lại các bước bot đã làm. Chỉ người dùng thấy, không gửi cho bot.
// Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
function showDiary(e) {
  $('diary-on').checked = e.on;
  $('diary-about').textContent = e.list.length ? `Đang chiếm ${e.total}, tối đa ${e.most}, đầy thì bỏ cuốn cũ nhất.` : 'Chưa có cuốn nào.';
  $('diary-said').textContent = e.said || '';
  $('diary-said').hidden = !e.said;
  const opened = new Set([...document.querySelectorAll('#diary-list details[open]')].map(one => one.dataset.id));
  $('diary-list').textContent = '';
  e.list.forEach(one => {
    const row = make('div', 'rule'), line = make('div', 'row');
    row.append(make('b', '', one.ten || 'Không tên'), make('small', '', ` ${one.luc}, ${one.buoc} bước, ${one.app.join(', ')}, ${one.co}`));
    if (one.loi) row.appendChild(make('small', 'where bad', one.loi + '. Xem từng ảnh được.'));
    if (one.dang) row.appendChild(make('small', 'where', 'Đang ghi hoặc đang ghép video.'));
    else smallButton(line, one.phim ? 'Xem video' : 'Xem ảnh', () => sketchup.diary_show(one.ma));
    const steps = make('details'), list = make('ol');
    steps.dataset.id = one.ma;
    steps.open = opened.has(one.ma);
    steps.append(make('summary', '', 'Các bước'), list);
    one.dong.forEach(step => list.appendChild(make('li', '', step)));
    row.append(line, steps);
    $('diary-list').appendChild(row);
  });
}

function openDiary(open) {
  $('diary').hidden = !open;
  $('diary-open').setAttribute('aria-expanded', open);
  if (!open) return;
  openRules(false); openKnow(false); openSkills(false); openOutside(false); openCraft(false); openPhone(false); openKept(false); openUpdate(false);
  $('log').scrollTop = 0;
  sketchup.diary();
}

function startDiary() {
  $('diary-open').onclick = () => { openDrawer(false); openDiary($('diary').hidden); };
  $('diary-on').onchange = e => sketchup.diary_on(e.target.checked);
  $('diary-folder').onclick = () => sketchup.diary_folder();
  $('diary-close').onclick = () => openDiary(false);
}
