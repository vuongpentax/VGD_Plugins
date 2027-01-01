"""Chương trình nghe giả, cùng cách gọi với VGD_nghe.exe: "nghe" ra đúng chữ mà bài test giấu trong tệp tiếng (sau NOI:). HONG: là nghe không được, CHO: là nghe chậm 3 giây."""
import json
import os
import sys
import time

model, sound, out = sys.argv[1:]
assert sorted(os.listdir(model)) == ['silero_vad.onnx', 'vi.tzf'], os.listdir(model)
with open(sound, 'rb') as f:
    said = f.read().decode('utf-8', 'ignore').strip('\0')
if 'CHO:' in said:
    time.sleep(3)
found = {'loi': 'tệp bị hỏng'} if 'HONG:' in said else {'giay': 2.0, 'chu': said.split('NOI:', 1)[1] if 'NOI:' in said else ''}
with open(out, 'w', encoding='utf-8') as f:
    json.dump(found, f, ensure_ascii=False)
