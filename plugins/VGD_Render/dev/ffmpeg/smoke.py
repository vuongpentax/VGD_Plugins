# Thử ffmpeg đã dựng: tạo 30 khung PNG, ghép thành MP4 H.264 bằng bộ mã hóa của hệ điều hành, kiểm tra file ra.
# Dùng: python3 dev/ffmpeg/smoke.py <đường dẫn ffmpeg> <h264_mf|h264_videotoolbox>
import os, re, struct, subprocess, sys, tempfile, zlib


def png(width, height, rgb):
    raw = b''.join(b'\x00' + bytes(rgb) * width for _ in range(height))

    def chunk(kind, data):
        body = kind + data
        return struct.pack('>I', len(data)) + body + struct.pack('>I', zlib.crc32(body) & 0xFFFFFFFF)

    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))


def main(ffmpeg, encoder):
    folder = tempfile.mkdtemp()
    for i in range(30):
        with open(os.path.join(folder, 'f%04d.png' % i), 'wb') as handle:
            handle.write(png(321, 181, (i * 8, 100, 200 - i * 5)))  # kích thước lẻ: kiểm tra bộ lọc làm tròn về số chẵn
    out = os.path.join(folder, 'out.mp4')
    cmd = [ffmpeg, '-hide_banner', '-y', '-framerate', '30', '-i', os.path.join(folder, 'f%04d.png'),
           '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p', '-c:v', encoder, '-b:v', '4M',
           '-movflags', '+faststart', out]
    run = subprocess.run(cmd, capture_output=True, text=True)
    print(run.stderr[-1500:])
    if run.returncode != 0 or not os.path.exists(out) or os.path.getsize(out) < 1000:
        print('LOI: khong tao duoc MP4')
        return 1
    # Bản ffmpeg tối giản không có bộ đọc MP4, nên kiểm tra thẳng cấu trúc file: hộp ftyp, mã avc1 (H.264), thời lượng trong mvhd.
    with open(out, 'rb') as handle:
        data = handle.read()
    problems = []
    if data[4:8] != b'ftyp':
        problems.append('khong co hop ftyp')
    if b'avc1' not in data or b'avcC' not in data:
        problems.append('khong phai H.264 (thieu avc1/avcC)')
    at = data.find(b'mvhd')
    if at < 0 or data[at + 4] != 0:
        problems.append('khong doc duoc mvhd')
    else:
        scale, length = struct.unpack('>II', data[at + 16:at + 24])
        seconds = length / float(scale)
        print('thoi luong trong file: %.2f giay' % seconds)
        if not 0.9 <= seconds <= 1.1:
            problems.append('thoi luong sai: %.2f giay (mong doi khoang 1,0)' % seconds)
    print(('DAT: %d byte' % len(data)) if not problems else 'LOI: ' + '; '.join(problems))
    return 0 if not problems else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1], sys.argv[2]))
