// Nút micro: thu ngay trong trang rồi gửi cho phần nghe trên máy này (mcp/VGD_AI_Chat_Panel/app/voice_room.rb), chữ hiện vào ô để người dùng soi, không tự gửi.
// Bản cài thiếu phần nghe thì khung chat trả lời bằng các trạng thái cũ của giọng nói Windows, xem showVoice trong index.html. Nạp trước phần mã đó, dùng chung $ và các biến ở đó.
const VOICE_RATE = 16000;
// Lần thu đang chạy: { id, box, stage: 'mo' | 'thu' | 'nghe', stream, audio, parts, size, timer }
let take = null;
const recording = () => !!take && take.stage !== 'nghe';

function voiceStrip(text, go, close, more) {
  (voiceBox === 'text' ? $('composer') : $(voiceBox).parentElement).after($('voice'));
  const words = $('voice').firstElementChild;
  words.textContent = text;
  if (more) words.append(...more);
  $('voice-go').hidden = !go; $('voice-go').textContent = go || '';
  $('voice-close').textContent = close;
  $('voice-bar').hidden = !recording();
  $('voice').hidden = false;
  document.querySelectorAll('.mic').forEach(b => { const on = recording() && b.dataset.for === take.box; b.classList.toggle('on', on); b.setAttribute('aria-pressed', on); });
}

const MIC_ERRORS = {
  NotAllowedError: 'Windows đang chặn micro. Mở Settings > Privacy & security > Microphone, bật Microphone access và Let desktop apps access your microphone, rồi bấm micro lại.',
  NotFoundError: 'Máy này chưa thấy micro nào. Cắm micro hoặc tai nghe có micro rồi bấm lại.',
  NotReadableError: 'Micro đang bị phần mềm khác giữ. Tắt phần mềm đó (Zoom, Teams, Zalo…) rồi bấm lại.'
};

async function startTake(seconds) {
  dropTake();
  if (typeof stopReading === 'function') stopReading();
  const mine = take = { id: String(Math.random()).slice(2), box: voiceBox, stage: 'mo', parts: [], size: 0 };
  voiceStrip('Đang mở micro…', '', 'Bỏ');
  try {
    mine.stream = await navigator.mediaDevices.getUserMedia({ audio: { channelCount: 1, echoCancellation: true, noiseSuppression: true, autoGainControl: true } });
    if (take !== mine) return closeTake(mine);
    mine.audio = new AudioContext({ sampleRate: VOICE_RATE });
    await mine.audio.resume();
    if (take !== mine) return closeTake(mine);
  } catch (error) {
    closeTake(mine);
    if (take !== mine) return;
    take = null;
    return voiceStrip(MIC_ERRORS[error.name] || 'Chưa mở được micro: ' + error.message, '', 'Ẩn');
  }
  const listen = mine.audio.createScriptProcessor(4096, 1, 1);
  listen.onaudioprocess = e => {
    if (take !== mine || mine.stage !== 'thu') return;
    const heard = e.inputBuffer.getChannelData(0), part = new Int16Array(heard.length);
    let top = 0;
    heard.forEach((v, i) => { top = Math.max(top, Math.abs(v)); part[i] = Math.max(-1, Math.min(1, v)) * 32767; });
    mine.parts.push(part); mine.size += part.length;
    $('voice-bar').firstElementChild.style.width = Math.min(100, Math.round(Math.sqrt(top) * 100)) + '%';
    if (mine.size > seconds * VOICE_RATE) endTake();
  };
  mine.audio.createMediaStreamSource(mine.stream).connect(listen);
  listen.connect(mine.audio.destination);
  mine.stage = 'thu';
  const draw = () => { const s = Math.floor(mine.size / VOICE_RATE); voiceStrip(`Đang nghe ${Math.floor(s / 60)}:${two(s % 60)}. Nói xong thì bấm Nói xong, hoặc Enter.`, 'Nói xong', 'Bỏ'); };
  mine.timer = setInterval(draw, 500);
  draw();
}

function closeTake(one) {
  clearInterval(one.timer);
  if (one.stream) one.stream.getTracks().forEach(track => track.stop());
  if (one.audio && one.audio.state !== 'closed') one.audio.close();
}

// Nói xong: gửi phần đã thu cho máy nghe ra chữ
function endTake() {
  if (!take || take.stage !== 'thu') return;
  const { id, parts, size } = take, whole = new Uint8Array(size * 2);
  let at = 0;
  parts.forEach(part => { whole.set(new Uint8Array(part.buffer), at); at += part.byteLength; });
  closeTake(take);
  if (size < VOICE_RATE / 3) { take = null; return voiceStrip('Chưa nghe thấy gì. Bấm micro rồi nói.', '', 'Ẩn'); }
  take = { id, box: take.box, stage: 'nghe', parts: [] };
  voiceStrip('Đang ghi ra chữ…', '', 'Bỏ');
  let text = '';
  for (let i = 0; i < whole.length; i += 32768) text += String.fromCharCode(...whole.subarray(i, i + 32768));
  sketchup.voice_sound(id, btoa(text));
}

function dropTake() {
  if (!take) return;
  closeTake(take);
  take = null;
  $('voice').hidden = true;
  document.querySelectorAll('.mic').forEach(b => { b.classList.remove('on'); b.setAttribute('aria-pressed', false); });
}

const VOICE_STATES = {
  xin: e => voiceStrip(`Lần đầu phải tải gói nghe tiếng Việt (${e.mb} MB, một lần thôi). Sau đó máy này tự nghe, không cần mạng, tiếng nói không gửi đi đâu.`, 'Tải rồi mở micro', 'Thôi'),
  tai: e => voiceStrip(`Đang tải gói nghe tiếng Việt, ${e.mb} MB. Xong thì micro tự mở.`, '', 'Ẩn'),
  // Tải xong mà người dùng đã ẩn dải này đi thì đừng tự mở micro
  thu: e => { if (!voiceWaits) return; voiceWaits = false; startTake(e.giay); },
  hong: e => { if (e.id && (!take || take.id !== e.id)) return; take = null; voiceStrip(e.chu, '', 'Ẩn'); },
  xong(e) {
    if (!take || take.id !== e.id) return;
    const box = $(take.box);
    take = null;
    if (!e.chu) return voiceStrip('Không nghe ra lời nào. Nói gần micro hơn rồi thử lại.', '', 'Ẩn');
    if (box.id === 'text') spoken = true;
    box.value = [box.value.trimEnd(), e.chu].filter(Boolean).join(' ');
    box.dispatchEvent(new Event('input', { bubbles: true }));
    box.focus();
    const numbers = e.so.flatMap((one, i) => { const b = document.createElement('b'); b.textContent = one; return i ? [', ', b] : [b]; });
    voiceStrip(e.so.length ? 'Soi lại số trước khi gửi: ' : 'Đọc lại chữ trong ô rồi gửi.', '', 'Ẩn', e.so.length ? numbers : null);
  }
};
// Người dùng vừa bấm micro và đang chờ nó mở
let voiceWaits = false;
