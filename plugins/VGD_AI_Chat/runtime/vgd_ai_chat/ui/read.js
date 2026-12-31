// Bot đọc câu trả lời thành tiếng (mcp/VGD_AI_Chat_Panel/app/doc_room.rb gửi lời đã rút gọn, tách sẵn từng đoạn). Nạp trước phần mã trong index.html, dùng chung $ và các biến ở đó.
// Chỉ dùng giọng tiếng Việt nằm trên máy này: giọng nào của Windows báo là gọi ra mạng (localService false) thì bỏ qua.
let readOn = null, readings = 0;
const vietVoice = () => (window.speechSynthesis ? speechSynthesis.getVoices().find(v => v.localService && /^vi\b/i.test(v.lang)) : null);
const VOICE_MISSING = 'Windows máy này chưa có giọng đọc tiếng Việt. Mở Settings > Time & language > Speech > Manage voices > Add voices, tìm Vietnamese, bấm Add, rồi tắt mở lại khung chat.';

function showRead(e) {
  readOn = e.on;
  drawRead();
}

// Chưa có giọng thì nút hiện là tắt tiếng, bấm vào có lời chỉ cách thêm
const canRead = () => !!readOn && !!vietVoice();

function drawRead() {
  const b = $('read'), on = canRead();
  b.hidden = readOn === null;
  b.setAttribute('aria-pressed', on);
  b.classList.toggle('on', readings > 0);
  b.title = on ? 'Bot đọc trả lời thành tiếng. Bấm để tắt tiếng' : 'Đang tắt tiếng. Bấm để bot đọc trả lời';
  b.setAttribute('aria-label', on ? 'Tắt tiếng bot' : 'Bật tiếng bot');
}
// Trình duyệt nạp danh sách giọng trễ
if (window.speechSynthesis && speechSynthesis.addEventListener) speechSynthesis.addEventListener('voiceschanged', () => { if (readOn !== null) drawRead(); });

// Đang nói vào micro thì không đọc, để micro khỏi nghe lại tiếng bot
function readAloud(e) {
  if (!canRead() || take) return;
  stopReading();
  const voice = vietVoice();
  e.parts.forEach(text => {
    const said = new SpeechSynthesisUtterance(text);
    said.voice = voice; said.lang = voice.lang;
    said.onend = said.onerror = () => { if (said.mine === reading) { readings -= 1; drawRead(); } };
    said.mine = reading;
    readings += 1;
    speechSynthesis.speak(said);
  });
  drawRead();
}

// Lần đọc hiện tại, để tiếng của lần đã dừng không tính vào lần sau
let reading = 0;
function stopReading() {
  reading += 1; readings = 0;
  if (window.speechSynthesis) speechSynthesis.cancel();
  if (readOn !== null) drawRead();
}

function pressRead() {
  // Đang đọc mà bấm là im ngay và tắt tiếng luôn
  stopReading();
  if (canRead()) return sketchup.read_on(false);
  if (!readOn) sketchup.read_on(true);
  if (!vietVoice() && !take) { voiceBox = 'text'; voiceStrip(VOICE_MISSING, '', 'Ẩn'); }
}
