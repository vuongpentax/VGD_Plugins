// Cầu nối giữa app Claude (nói chuyện qua stdin, stdout) và plugin VGD AI Chat trong SketchUp (HTTP trên máy này).
// Không giữ khoá: mỗi lần gọi đọc lại cài đặt của plugin, nên đổi khoá hay mở lại SketchUp thì khỏi cài lại.
// Chỉ dùng thư viện có sẵn của Node. Không ghi gì ra nhật ký.
'use strict';
const crypto = require('crypto'), fs = require('fs'), http = require('http'), os = require('os'), path = require('path');

const VERSIONS = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];
const packed = JSON.parse(fs.readFileSync(path.join(__dirname, 'tools.json'), 'utf8'));
const local = process.env.LOCALAPPDATA || path.join(os.homedir(), 'AppData', 'Local');
// Máy dùng từ bản tên VGD Claude Chat thì dữ liệu nằm ở thư mục cũ (store.rb)
const folders = ['VGD_AI_Chat', 'VGD_Claude_Chat'].map(name => path.join(local, name));
const settings = path.join(folders.find(folder => fs.existsSync(folder)) || folders[0], 'settings.json');
const session = crypto.randomBytes(12).toString('hex');
const running = new Map();

const OFF = 'SketchUp chưa cho kết nối. Nhờ người dùng mở SketchUp, bấm nút ba gạch trong bong bóng VGD AI Chat, mục Claude bên ngoài, bật "Cho Claude bên ngoài kết nối".';
const CLOSED = 'Không nối được với SketchUp. Nhờ người dùng mở SketchUp, xem mục Claude bên ngoài trong bong bóng VGD AI Chat đang bật và ghi là đã nối, rồi gọi lại.';

function connection() {
  try {
    const outside = JSON.parse(fs.readFileSync(settings, 'utf8')).outside;
    return outside && outside.on === true ? outside : null;
  } catch (e) { return null; }
}

const send = message => process.stdout.write(JSON.stringify(Object.assign({ jsonrpc: '2.0' }, message)) + '\n');
const refused = text => ({ content: [{ type: 'text', text }], isError: true });

// Gửi một tin tới SketchUp. onNote nhận các tin báo trong lúc chờ; xong thì trả về câu trả lời, hoặc lỗi
function post(message, onNote, keep) {
  return new Promise((resolve, reject) => {
    const to = connection();
    if (!to) return reject(new Error(OFF));
    const body = Buffer.from(JSON.stringify(message));
    const request = http.request({
      host: '127.0.0.1', port: to.port, path: '/mcp', method: 'POST',
      headers: {
        'Content-Type': 'application/json', Accept: 'application/json, text/event-stream', 'Content-Length': body.length,
        Authorization: 'Bearer ' + to.key, 'Mcp-Session-Id': session
      }
    }, response => {
      let text = '';
      const stream = String(response.headers['content-type']).startsWith('text/event-stream');
      response.setEncoding('utf8');
      const take = raw => {
        const answer = JSON.parse(raw);
        if (answer.method) onNote(answer); else resolve(answer);
      };
      response.on('data', part => {
        text += part;
        if (!stream) return;
        for (let end = text.indexOf('\n\n'); end >= 0; end = text.indexOf('\n\n')) {
          const data = text.slice(0, end).split('\n').filter(line => line.startsWith('data:')).map(line => line.slice(5)).join('\n');
          text = text.slice(end + 2);
          if (data) take(data);
        }
      });
      response.on('end', () => {
        if (!stream && response.statusCode === 200) try { return take(text); } catch (e) { /* báo lỗi chung ở dưới */ }
        reject(new Error(CLOSED));
      });
      response.on('error', () => reject(new Error(CLOSED)));
    });
    request.on('error', () => reject(new Error(CLOSED)));
    if (keep) keep(request);
    request.end(body);
  });
}

async function callTool(message) {
  try {
    const answer = await post(message, note => send(note), request => running.set(message.id, request));
    if (running.has(message.id)) send(answer.error ? { id: message.id, error: answer.error } : { id: message.id, result: answer.result });
  } catch (e) {
    if (running.has(message.id) || !connection()) send({ id: message.id, result: refused(e.message) });
  }
  running.delete(message.id);
}

// SketchUp chưa mở thì đưa danh sách kèm trong gói, để app Claude vẫn thấy công cụ
async function listTools(message) {
  let tools = packed.tools;
  try { tools = (await post({ jsonrpc: '2.0', id: 1, method: 'tools/list' }, () => {})).result.tools; } catch (e) { /* dùng danh sách trong gói */ }
  send({ id: message.id, result: { tools } });
}

function handle(message) {
  if (message.id === undefined || message.id === null) {
    const stopped = message.method === 'notifications/cancelled' && message.params ? message.params.requestId : undefined;
    const request = running.get(stopped);
    running.delete(stopped);
    // Đóng kết nối là SketchUp thôi việc đó
    if (request) request.destroy();
    return;
  }
  const params = message.params || {};
  if (message.method === 'initialize') {
    return send({ id: message.id, result: {
      protocolVersion: VERSIONS.includes(params.protocolVersion) ? params.protocolVersion : VERSIONS[0], capabilities: { tools: {} },
      serverInfo: { name: 'vgd-sketchup', version: packed.version }, instructions: packed.instructions
    } });
  }
  if (message.method === 'ping') return send({ id: message.id, result: {} });
  if (message.method === 'tools/list') return listTools(message);
  if (message.method === 'tools/call') return callTool(message);
  if (message.method) send({ id: message.id, error: { code: -32601, message: 'Method not found' } });
}

let rest = '';
process.stdin.setEncoding('utf8');
process.stdin.on('data', part => {
  const lines = (rest + part).split('\n');
  rest = lines.pop();
  lines.filter(line => line.trim()).forEach(line => {
    let message;
    try { message = JSON.parse(line); } catch (e) { return; }
    if (message && typeof message === 'object') handle(message);
  });
});
process.stdin.on('end', () => process.exit(0));
