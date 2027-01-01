"""Codex CLI và Antigravity CLI giả cho test_rut_gon.py: nghe, trả lời, báo hạn mức, không gọi công cụ, không gọi mạng. Dạng sự kiện lấy từ tài liệu của hai hãng, như trong test_engines.rb.

hang_gia.py openai|google <tham số khung chat gửi>
"""
import json
import os
import sys
import time
import uuid

import claude_gia

out = claude_gia.out


def main():
    for stream in (sys.stdin, sys.stdout):
        stream.reconfigure(encoding='utf-8')
    kind, args = sys.argv[1], sys.argv[2:]
    if args[:1] == ['login']:
        return
    if kind == 'openai' and args[:1] == ['app-server']:
        # Trả lời ngay khi được hỏi, như bản thật: trên Windows đầu vào còn mở thêm 20 giây (query.rb)
        for line in iter(sys.stdin.readline, ''):
            if json.loads(line).get('method') != 'account/rateLimits/read':
                continue
            soon = int(time.time())
            out({'id': 2, 'result': {'rateLimits': {'primary': {'usedPercent': 37, 'windowDurationMins': 300, 'resetsAt': soon + 3600}, 'secondary': {'usedPercent': 20, 'windowDurationMins': 10080, 'resetsAt': soon + 3 * 86400}}}})
        return
    if kind == 'google' and args[:1] == ['usage']:
        return print('Gemini Helium: 61% <left>, resets in 2h')
    if kind == 'openai' and args[:1] != ['exec'] or kind == 'google' and '--input-format' not in args:
        sys.exit(1)
    text = sys.stdin.read()
    if kind == 'google':
        text = json.loads(text)['message']['content']
    word = 'resume' if kind == 'openai' else '--conversation'
    session = args[args.index(word) + 1] if word in args else str(uuid.uuid4())
    place = os.path.join(os.environ['LOCALAPPDATA'], 'hang_gia.jsonl')
    with open(place, 'a', encoding='utf-8') as f:
        f.write(json.dumps({'hang': kind, 'text': text, 'session': session, 'resumed': word in args}, ensure_ascii=False) + '\n')
    with open(place, encoding='utf-8') as f:
        turns = sum(json.loads(line)['session'] == session for line in f)
    answer = claude_gia.PHIEU if '[Khung chat nhờ, không phải tin của người dùng]' in text else 'Đã nghe: ' + text.strip().splitlines()[0][:80]
    if kind == 'openai':
        out({'type': 'thread.started', 'thread_id': session})
        out({'type': 'item.completed', 'item': {'type': 'agent_message', 'text': answer}})
        # Codex báo số cộng dồn cả cuộc trò chuyện
        return out({'type': 'turn.completed', 'usage': {'input_tokens': 1000 * turns, 'cached_input_tokens': 400 * turns, 'output_tokens': 10 * turns}})
    out({'event': 'init', 'conversation_id': session})
    out({'event': 'step_update', 'step_update': {'step_type': 'agent_response', 'state': 'DONE', 'text_delta': answer}})
    return out({'event': 'result', 'result': {'status': 'SUCCESS', 'response': answer, 'usage': {'input_tokens': 900, 'output_tokens': 10}}})


if __name__ == '__main__':
    main()
