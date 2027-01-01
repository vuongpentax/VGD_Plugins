"""Claude Code giả cho bài test: nhận tin như bản thật, gọi công cụ MCP thật của khung chat theo lời dặn viết sẵn trong tin nhắn.

Trong tin nhắn, mỗi dòng "GOI <công cụ> <JSON>" là một lần gọi, "CHO <giây>" là ngồi chờ, "NOI <câu>" là trả lời đúng câu đó, "CUOI <câu>" là câu chốt lượt thay cho "Đã nghe", "HONG <lỗi>" là lượt hỏng với lỗi đó,
"HET <giờ Unix>" là báo hạn mức 5 giờ đã hết, mở lại lúc đó,
"DAI <số>" là báo cuộc trò chuyện đang dài bấy nhiêu token. Dòng khác thì chỉ nhắc lại.
Được nhờ lập phiếu tóm tắt (app/brief.rb) thì làm theo các dòng trong tệp phieu_gia.txt, không có tệp thì trả PHIEU.
Không gọi mạng ra ngoài máy, không dùng tài khoản nào.
"""
import json
import os
import re
import sys
import time
import urllib.request
import uuid


PHIEU = """## Đang làm
Tủ bếp trong 3ds Max.
## Số đo
Dài tủ: 2400 mm (món Tủ dưới)
## Còn dở
Chưa chừa chỗ ốp len chân tủ."""


def out(event):
    sys.stdout.write(json.dumps(event, ensure_ascii=False) + '\n')
    sys.stdout.flush()


def said(text, usage=None):
    out({'type': 'assistant', 'message': dict({'model': 'claude-gia-1', 'content': [{'type': 'text', 'text': text}]}, **({'usage': usage} if usage else {}))})


def main():
    for stream in (sys.stdin, sys.stdout):
        stream.reconfigure(encoding='utf-8')
    args = sys.argv[1:]
    if args[:2] == ['auth', 'status']:
        return out({'loggedIn': True, 'email': 'test'})
    if '--mcp-config' not in args:
        return None
    text = sys.stdin.read()
    session = args[args.index('--resume') + 1] if '--resume' in args else str(uuid.uuid4())
    notes = os.path.join(os.environ['LOCALAPPDATA'], 'claude_gia.jsonl')
    with open(notes, 'a', encoding='utf-8') as f:
        guide = open(args[args.index('--append-system-prompt-file') + 1], encoding='utf-8').read()
        f.write(json.dumps({'text': text, 'session': session, 'resumed': '--resume' in args, 'fork': '--fork-session' in args, 'cwd': os.getcwd(), 'mode': args[args.index('--permission-mode') + 1],
                            'guide': guide, 'tools': args[args.index('--allowedTools') + 1]}, ensure_ascii=False) + '\n')
    with open(args[args.index('--mcp-config') + 1], encoding='utf-8') as f:
        server = json.load(f)['mcpServers']['sketchup']
    out({'type': 'system', 'subtype': 'init', 'session_id': session})

    def rpc(method, params):
        body = json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}).encode()
        request = urllib.request.Request(server['url'], body, dict(server['headers'], **{'Content-Type': 'application/json'}))
        answer = urllib.request.build_opener(urllib.request.ProxyHandler({})).open(request, timeout=120).read().decode('utf-8')
        lines = [line[6:] for line in answer.splitlines() if line.startswith('data: ')] or [answer]
        return json.loads(lines[-1])

    names = [tool['name'] for tool in rpc('tools/list', {})['result']['tools']]
    brief = '[Khung chat nhờ, không phải tin của người dùng]' in text
    if brief:
        orders = os.path.join(os.environ['LOCALAPPDATA'], 'phieu_gia.txt')
        text = ''
        if os.path.exists(orders):
            with open(orders, encoding='utf-8') as f:
                text = f.read()
    usage = {'input_tokens': 10, 'output_tokens': 5}
    for line in text.splitlines():
        if line.startswith('DAI '):
            usage = {'input_tokens': 10, 'cache_read_input_tokens': int(line[4:]) - 10, 'output_tokens': 5}
        call, wait = re.match(r'GOI (\w+) ?(.*)', line), re.match(r'CHO ([\d.]+)', line)
        if line.startswith('NOI '):
            said(line[4:])
        if line.startswith('HET '):
            out({'type': 'rate_limit_event', 'rate_limit_info': {'status': 'rejected', 'rateLimitType': 'five_hour', 'utilization': 1, 'resetsAt': int(line[4:])}})
        if line.startswith('HONG '):
            return out({'type': 'result', 'is_error': True, 'result': line[5:]})
        if wait:
            time.sleep(float(wait.group(1)))
        if not call:
            continue
        out({'type': 'assistant', 'message': {'model': 'claude-gia-1', 'content': [{'type': 'tool_use', 'name': 'mcp__sketchup__' + call.group(1)}]}})
        if call.group(1) == 'DANH_SACH':
            said('CONG CU ' + ' '.join(names))
            continue
        result = rpc('tools/call', {'name': call.group(1), 'arguments': json.loads(call.group(2) or '{}')})['result']
        words = ' | '.join(part.get('text', '[ảnh]') for part in result['content'])
        said('KET QUA %s %s: %s' % (call.group(1), 'LOI' if result.get('isError') else 'OK', words))
    last = re.search(r'^CUOI (.+)$', text, re.M)
    said(PHIEU if brief else last.group(1) if last else 'Đã nghe: ' + text.splitlines()[0][:80], usage)
    return out({'type': 'result', 'is_error': False, 'usage': usage})


if __name__ == '__main__':
    main()
