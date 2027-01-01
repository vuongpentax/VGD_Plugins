"""Chương trình đọc giả, cùng cách gọi với VGD_doc.exe: ghi một tệp WAV ngắn rồi chép lời đã được nhờ đọc vào VGD_TEST_DOC. Chữ có HONG thì hỏng, có "khá dài" thì đọc chậm."""
import json
import os
import struct
import sys
import time

folder, words, out, voice = sys.argv[1:]
assert os.listdir(folder) == ['speech.vina'], os.listdir(folder)
with open(words, encoding='utf-8') as f:
    text = f.read()
with open(os.environ['VGD_TEST_DOC'], 'a', encoding='utf-8') as f:
    f.write(json.dumps([voice, text], ensure_ascii=False) + '\n')
if 'khá dài' in text:
    time.sleep(1)
if 'HONG' in text:
    sys.exit(1)
data = bytes(4800)
with open(out, 'wb') as f:
    f.write(b'RIFF' + struct.pack('<I', 36 + len(data)) + b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, 48000, 96000, 2, 16) + b'data' + struct.pack('<I', len(data)) + data)
