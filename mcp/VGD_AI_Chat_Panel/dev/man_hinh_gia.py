"""Đóng vai chương trình cửa sổ (window/ManHinh.cs) cho bài test: python man_hinh_gia.py <tệp vào> <tệp ra>. Tệp VGD_TEST_MAN_HINH ghi cửa sổ nào đang mở; việc được nhờ ghi vào <tệp đó>.viec"""
import json
import os
import sys
import time

JPEG = b'\xff\xd8\xff\xe0' + b'anh cua so' * 20 + b'\xff\xd9'


def main():
    state = os.environ['VGD_TEST_MAN_HINH']
    with open(sys.argv[1], encoding='utf-8') as f:
        order = json.load(f)
    with open(state, encoding='utf-8') as f:
        now = json.load(f)
    # Hai chương trình có thể chạy cùng lúc, mà Windows không giữ chỗ khi ghi nối: từng cái một
    for _ in range(100):
        try:
            os.close(os.open(state + '.khoa', os.O_CREAT | os.O_EXCL))
            break
        except OSError:
            time.sleep(0.02)
    with open(state + '.viec', 'a', encoding='utf-8') as f:
        f.write(json.dumps(order, ensure_ascii=False) + '\n')
    try:
        os.remove(state + '.khoa')
    except OSError:
        pass
    work, said = order['viec'], {}
    if work == 'xem':
        said = {'khoa': now.get('khoa', False), 'cua_so': [one for one in now['cua_so'] if one['ten'].lower() in [name.lower() for name in order['ten']]]}
    elif work == 'hop':
        said = now.get('hop_max', {'loi': 'Không thấy cửa sổ'})
    elif work == 'chup':
        if now.get('khong_chup'):
            said = {'loi': now['khong_chup']}
        else:
            with open(order['tep'], 'wb') as f:
                f.write(JPEG)
            said = {'rong': 100, 'cao': 100}
    elif work == 'bam':
        for one in now['cua_so']:
            one['hop'] = None
        with open(state, 'w', encoding='utf-8') as f:
            json.dump(now, f)
        said = {'con': False}
    elif work == 'ghep':
        if now.get('khong_ghep'):
            said = {'loi': now['khong_ghep']}
        else:
            with open(order['tep'], 'wb') as f:
                f.write(b'\x00\x00\x00\x18ftypmp42' + b'phim' * 50)
            said = {'giay': len(order['anh']) * order['giay'], 'co': 212}
    elif work == 'cai':
        said = {'co': now.get('co', ['su', 'max'])}
    elif work == 'mo':
        said = {'mo': True}
    with open(sys.argv[2] + '.do', 'w', encoding='utf-8') as f:
        json.dump(said, f, ensure_ascii=False)
    os.replace(sys.argv[2] + '.do', sys.argv[2])


main()
