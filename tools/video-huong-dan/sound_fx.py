# Tổng hợp âm thanh hiệu ứng cho video hướng dẫn từ nhật ký từng khung hình (events.json do render_vertical.js ghi).
# Click = tiếng "tách" ngắn; chuột di chuyển = tiếng vút nhẹ; zoom vào = quét tần số lên, zoom ra = quét xuống. Không dùng file âm thanh ngoài.
import json, sys, wave
import numpy as np
SR = 44100
d = json.load(open(sys.argv[1])); fps = d['fps']; fr = d['frames']
dur = len(fr) / fps
out = np.zeros(int((dur + 0.6) * SR))
rng = np.random.default_rng(7)

def add(t, sig, gain=1.0):
    i = int(t * SR)
    if i < 0 or i >= len(out): return
    sig = sig[: len(out) - i]
    out[i:i + len(sig)] += sig * gain

def click():
    n = int(0.09 * SR); t = np.arange(n) / SR
    tick = np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 90)
    thud = np.sin(2 * np.pi * 220 * t) * np.exp(-t * 45)
    noise = rng.standard_normal(n) * np.exp(-t * 220)
    return 0.55 * tick + 0.5 * thud + 0.25 * noise

def whoosh(length=0.32):
    n = int(length * SR); t = np.arange(n) / SR
    env = np.sin(np.pi * t / length) ** 2
    noise = rng.standard_normal(n)
    # lọc thông dải trượt bằng trung bình động đổi độ dài theo thời gian (đủ cho tiếng vút nhẹ)
    sm = np.convolve(noise, np.ones(18) / 18, mode='same')
    return sm * env * 0.9

def sweep(up, length=0.5):
    n = int(length * SR); t = np.arange(n) / SR
    f0, f1 = (300, 1100) if up else (1100, 300)
    f = f0 + (f1 - f0) * (t / length) ** 1.5
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * t / length) ** 2
    return (np.sin(ph) * 0.5 + np.sin(ph * 2) * 0.12) * env

# click: lúc nút nhấn xuống (press tăng qua ngưỡng)
last_click = -9; last_move = -9; last_zoom = -9
for i in range(1, len(fr)):
    t = i / fps; a, b = fr[i - 1], fr[i]
    if b['op'] > 0.2 and a['press'] <= 0.04 < b['press'] and t - last_click > 0.25:
        add(t, click(), 0.9); last_click = t
    speed = ((b['x'] - a['x']) ** 2 + (b['y'] - a['y']) ** 2) ** 0.5
    if b['op'] > 0.2 and a['op'] > 0.2 and speed > 4 and t - last_move > 0.55:
        add(t, whoosh(), 0.35); last_move = t
    dz = b['zoom'] - a['zoom']
    if abs(dz) > 0.004 and t - last_zoom > 0.7:
        add(t, sweep(dz > 0), 0.3); last_zoom = t
peak = np.abs(out).max() or 1
out = out / peak * 0.8
pcm = (out * 32767).astype('<i2')
with wave.open(sys.argv[2], 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
print('âm thanh', len(out) / SR, 'giây')
