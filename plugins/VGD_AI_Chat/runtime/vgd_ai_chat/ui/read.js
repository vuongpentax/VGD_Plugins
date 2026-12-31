// Bot đọc câu trả lời thành tiếng: máy này tự đọc (mcp/VGD_AI_Chat_Panel/app/doc_room.rb), trang nhận từng đoạn tiếng rồi phát nối nhau. Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
// Đang nói vào micro thì không phát, để micro khỏi nghe lại tiếng bot.
let readSet = null, speaker = null, playing = [], playEnd = 0, readTurn = 0;

function showRead(e) {
  const before = readSet;
  readSet = e;
  drawRead();
  if (e.error) return readStrip(e.error, 'Thử lại');
  if (before && before.stage === 'tai' && e.stage === 'san') readChoice();
}

function drawRead() {
  const b = $('read'), on = readSet.on;
  b.hidden = !readSet.able;
  b.setAttribute('aria-pressed', on);
  b.classList.toggle('on', playing.length > 0);
  b.title = on ? 'Bot đọc trả lời thành tiếng. Bấm để tắt tiếng' : 'Đang tắt tiếng. Bấm để bot đọc trả lời';
  b.setAttribute('aria-label', on ? 'Tắt tiếng bot' : 'Bật tiếng bot');
}

function readStrip(text, go, ...more) {
  $('read-bar').hidden = false;
  $('read-bar').firstElementChild.replaceChildren(text, ...more);
  $('read-go').hidden = !go; $('read-go').textContent = go || '';
  $('read-close').textContent = go ? 'Thôi' : 'Ẩn';
}

// Chọn giọng: hiện khi vừa bật, chọn xong thì đọc thử một câu
function readChoice() {
  const pick = document.createElement('select');
  pick.setAttribute('aria-label', 'Giọng đọc');
  readSet.voices.forEach(([name, label]) => pick.add(new Option(label, name, false, name === readSet.voice)));
  pick.onchange = () => { stopReading(); sketchup.read_voice(pick.value); };
  readStrip('Bot sẽ đọc trả lời thành tiếng. ', '', pick);
}

async function readAloud(e) {
  if (!readSet || !readSet.on || take) return;
  if (e.first) quiet();
  const turn = readTurn, bytes = Uint8Array.from(atob(e.sound), c => c.charCodeAt(0));
  speaker = speaker || new AudioContext();
  try {
    if (speaker.state === 'suspended') await speaker.resume();
    const sound = await speaker.decodeAudioData(bytes.buffer);
    if (turn !== readTurn || take) return;
    const one = speaker.createBufferSource(), at = Math.max(speaker.currentTime + 0.05, playEnd);
    one.buffer = sound; one.connect(speaker.destination); one.start(at);
    playEnd = at + sound.duration;
    playing.push(one);
    one.onended = () => { playing = playing.filter(p => p !== one); drawRead(); };
    drawRead();
  } catch (error) { console.error(error); }
}

function quiet() {
  readTurn += 1; playEnd = 0;
  const old = playing;
  playing = [];
  old.forEach(one => one.stop());
}

// Im ngay, và thôi làm các đoạn sau
function stopReading() {
  if (!readSet || !readSet.on) return;
  quiet();
  sketchup.read_stop();
  drawRead();
}

function pressRead() {
  if (readSet.on) { quiet(); $('read-bar').hidden = true; return sketchup.read_on(false); }
  if (readSet.stage === 'san') { sketchup.read_on(true); return readChoice(); }
  if (readSet.stage === 'tai') return readStrip(`Đang tải giọng đọc, ${readSet.mb} MB. Xong thì bot tự đọc.`, '');
  readStrip(`Bot đọc trả lời ngay trên máy này, chữ không gửi đi đâu. Lần đầu phải tải giọng tiếng Việt, ${readSet.mb} MB, một lần thôi.`, 'Tải giọng đọc');
}

function readGo() {
  sketchup.read_on(true, true);
  readStrip(`Đang tải giọng đọc, ${readSet.mb} MB. Xong thì bot tự đọc.`, '');
}
