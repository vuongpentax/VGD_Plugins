// Kiểm thử bộ ghép MP4 (runtime/vgd_diagram/anim/mp4mux.js): tách NAL Annex B, dựng avcC, dựng file MP4. Không cần trình duyệt.
// Chạy: node dev/test_mp4mux.cjs (từ thư mục plugin). Kiểm với H.264 thật nằm trong dev/test_ui.cjs (cần Chromium; dùng ffprobe nếu có).
'use strict';
const assert = require('assert');
const M = require('../runtime/vgd_diagram/anim/mp4mux.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try { fn(); passed += 1; console.log('OK   ' + name); } catch (error) { failed += 1; console.log('FAIL ' + name + '\n     ' + error.message); }
}

const bytes = (...list) => Uint8Array.from(list);
const concat = (...parts) => { const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0)); let at = 0; parts.forEach((p) => { out.set(p, at); at += p.length; }); return out; };
const sps = bytes(0x67, 0x42, 0xe0, 0x1f, 0xaa, 0xbb);
const pps = bytes(0x68, 0xce, 0x3c, 0x80);
const idr = bytes(0x65, 0x88, 0x84, 0x00, 0x10, 0x20);
const idr2 = bytes(0x65, 0x11, 0x22, 0x33);
const delta = bytes(0x41, 0x9a, 0x01, 0x02, 0x03);
const delta2 = bytes(0x41, 0x9b, 0x04);
const sc4 = bytes(0, 0, 0, 1);
const sc3 = bytes(0, 0, 1);
const lenPrefixed = (...nals) => concat(...nals.map((n) => concat(bytes((n.length >>> 24) & 255, (n.length >>> 16) & 255, (n.length >>> 8) & 255, n.length & 255), n)));

// Bộ đọc hộp MP4 tối thiểu để kiểm tra kết quả
const u32 = (b, at) => ((b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]) >>> 0;
const u16 = (b, at) => (b[at] << 8) | b[at + 1];
const type = (b, at) => String.fromCharCode(b[at], b[at + 1], b[at + 2], b[at + 3]);
function boxes(b, from, to) {
  const list = [];
  let at = from;
  while (at + 8 <= to) {
    const size = u32(b, at);
    assert.ok(size >= 8 && at + size <= to, 'hộp ' + type(b, at + 4) + ' có kích thước sai: ' + size);
    list.push({ type: type(b, at + 4), start: at, body: at + 8, end: at + size });
    at += size;
  }
  assert.strictEqual(at, to, 'có byte thừa sau hộp cuối');
  return list;
}
const child = (b, parent, kind) => boxes(b, parent.body, parent.end).find((x) => x.type === kind);
const dive = (b, root, path) => path.reduce((box, kind) => { const next = child(b, box, kind); assert.ok(next, 'thiếu hộp ' + kind); return next; }, root);

check('tách NAL Annex B: nhận cả mã bắt đầu 3 và 4 byte, bỏ mã bắt đầu, giữ nguyên nội dung NAL', () => {
  const data = concat(sc4, sps, sc3, pps, sc4, idr);
  const nals = M.splitAnnexB(data);
  assert.strictEqual(nals.length, 3);
  assert.deepStrictEqual(Array.from(nals[0]), Array.from(sps));
  assert.deepStrictEqual(Array.from(nals[1]), Array.from(pps));
  assert.deepStrictEqual(Array.from(nals[2]), Array.from(idr));
  assert.deepStrictEqual(M.splitAnnexB(new Uint8Array(0)), []);
  assert.strictEqual(M.splitAnnexB(bytes(1, 2, 3)).length, 0, 'không có mã bắt đầu thì không có NAL');
});

check('tách NAL Annex B: byte 0 ở cuối NAL (trước mã bắt đầu 4 byte) không bị tính vào NAL tiếp theo hoặc làm hỏng NAL', () => {
  const withZeroTail = bytes(0x41, 0x9a, 0x00);
  const data = concat(sc4, withZeroTail, sc4, delta);
  const nals = M.splitAnnexB(data);
  assert.strictEqual(nals.length, 2);
  assert.deepStrictEqual(Array.from(nals[1]), Array.from(delta));
  assert.deepStrictEqual(Array.from(nals[0]), [0x41, 0x9a]);
});

check('avcC: đúng cấu trúc (phiên bản 1, hồ sơ và mức từ SPS, độ dài NAL 4 byte, một SPS, một PPS)', () => {
  const avcC = M.makeAvcC(sps, pps);
  assert.deepStrictEqual(Array.from(avcC), [1, 0x42, 0xe0, 0x1f, 0xff, 0xe1, 0, sps.length, ...sps, 1, 0, pps.length, ...pps]);
});

check('chuyển Annex B sang mẫu MP4: SPS, PPS, AUD bị tách ra khỏi mẫu, mỗi NAL có tiền tố độ dài 4 byte, nhận ra khung khóa', () => {
  const aud = bytes(0x09, 0xf0);
  const out = M.fromAnnexB([
    { data: concat(sc4, aud, sc4, sps, sc4, pps, sc4, idr), key: true },
    { data: concat(sc4, delta), key: false },
    { data: concat(sc4, delta2), key: false }]);
  assert.deepStrictEqual(Array.from(out.avcC), Array.from(M.makeAvcC(sps, pps)));
  assert.deepStrictEqual(Array.from(out.samples[0].data), Array.from(lenPrefixed(idr)));
  assert.deepStrictEqual(Array.from(out.samples[1].data), Array.from(lenPrefixed(delta)));
  assert.deepStrictEqual(out.samples.map((s) => s.key), [true, false, false]);
});

check('chuyển Annex B: thiếu SPS hoặc PPS (không có khung khóa mở đầu) thì báo lỗi rõ', () => {
  assert.throws(() => M.fromAnnexB([{ data: concat(sc4, delta), key: false }]), /SPS|PPS/);
  assert.throws(() => M.fromAnnexB([]), /Không có/);
});

function sample(data, key) { return { data: lenPrefixed(...data), key }; }

check('dựng MP4: ftyp rồi moov rồi mdat (moov ở trước để phát được ngay), kích thước các hộp khớp tổng', () => {
  const file = M.build({ samples: [sample([idr], true), sample([delta], false)], width: 640, height: 360, fps: 30, avcC: M.makeAvcC(sps, pps) });
  const top = boxes(file, 0, file.length);
  assert.deepStrictEqual(top.map((b) => b.type), ['ftyp', 'moov', 'mdat']);
  assert.strictEqual(type(file, top[0].body), 'isom');
});

check('dựng MP4: số mẫu, kích thước từng mẫu, khung khóa (stss), thời lượng (đúng n / fps giây) và kích thước hình đều đúng', () => {
  const list = [sample([idr], true), sample([delta], false), sample([delta, delta2], false), sample([idr2], true), sample([delta2], false)];
  const file = M.build({ samples: list, width: 1280, height: 720, fps: 24, avcC: M.makeAvcC(sps, pps) });
  const moov = boxes(file, 0, file.length).find((b) => b.type === 'moov');
  const mvhd = child(file, moov, 'mvhd');
  const scale = u32(file, mvhd.body + 12);
  const duration = u32(file, mvhd.body + 16);
  assert.ok(Math.abs(duration / scale - 5 / 24) < 1e-9, 'thời lượng: ' + duration / scale);
  const trak = child(file, moov, 'trak');
  const tkhd = child(file, trak, 'tkhd');
  assert.strictEqual(u32(file, tkhd.end - 8) >>> 16, 1280);
  assert.strictEqual(u32(file, tkhd.end - 4) >>> 16, 720);
  const stbl = dive(file, trak, ['mdia', 'minf', 'stbl']);
  const stsz = child(file, stbl, 'stsz');
  assert.strictEqual(u32(file, stsz.body + 8), 5);
  const sizes = [0, 1, 2, 3, 4].map((i) => u32(file, stsz.body + 12 + i * 4));
  assert.deepStrictEqual(sizes, list.map((s) => s.data.length));
  const stss = child(file, stbl, 'stss');
  assert.strictEqual(u32(file, stss.body + 4), 2);
  assert.deepStrictEqual([u32(file, stss.body + 8), u32(file, stss.body + 12)], [1, 4]);
  const stts = child(file, stbl, 'stts');
  assert.strictEqual(u32(file, stts.body + 4), 1);
  assert.strictEqual(u32(file, stts.body + 8), 5);
  const stsd = child(file, stbl, 'stsd');
  const avc1 = boxes(file, stsd.body + 8, stsd.end)[0];
  assert.strictEqual(avc1.type, 'avc1');
  assert.strictEqual(u16(file, avc1.body + 24), 1280);
  assert.strictEqual(u16(file, avc1.body + 26), 720);
  const avcC = boxes(file, avc1.body + 78, avc1.end).find((b) => b.type === 'avcC');
  assert.deepStrictEqual(Array.from(file.slice(avcC.body, avcC.end)), Array.from(M.makeAvcC(sps, pps)));
});

check('dựng MP4: bù đắp (stco) trỏ đúng vào dữ liệu trong mdat; nối các mẫu theo stsz ra đúng dữ liệu gốc', () => {
  const list = [sample([idr], true), sample([delta, delta2], false), sample([idr2], true)];
  const file = M.build({ samples: list, width: 320, height: 240, fps: 30, avcC: M.makeAvcC(sps, pps) });
  const top = boxes(file, 0, file.length);
  const mdat = top.find((b) => b.type === 'mdat');
  const stbl = dive(file, top.find((b) => b.type === 'moov'), ['trak', 'mdia', 'minf', 'stbl']);
  const stco = child(file, stbl, 'stco');
  assert.strictEqual(u32(file, stco.body + 4), 1);
  assert.strictEqual(u32(file, stco.body + 8), mdat.body, 'bù đắp mẫu đầu phải là đầu dữ liệu mdat');
  const all = concat(...list.map((s) => s.data));
  assert.strictEqual(mdat.end - mdat.body, all.length);
  assert.deepStrictEqual(Array.from(file.slice(mdat.body, mdat.end)), Array.from(all));
  const stsc = child(file, stbl, 'stsc');
  assert.deepStrictEqual([u32(file, stsc.body + 8), u32(file, stsc.body + 12), u32(file, stsc.body + 16)], [1, 3, 1]);
});

check('dựng MP4: từ chối đầu vào sai (không có mẫu, kích thước lẻ hoặc không dương, số khung/giây sai, thiếu avcC, mẫu đầu không phải khung khóa)', () => {
  const ok = { samples: [sample([idr], true)], width: 640, height: 360, fps: 30, avcC: M.makeAvcC(sps, pps) };
  assert.doesNotThrow(() => M.build(ok));
  [{ samples: [] }, { width: 0 }, { width: 641 }, { height: -2 }, { fps: 0 }, { fps: 'x' }, { avcC: null }, { samples: [sample([delta], false)] }]
    .forEach((patch) => assert.throws(() => M.build(Object.assign({}, ok, patch)), Error, JSON.stringify(Object.keys(patch))));
});

check('dựng MP4: khung/giây lẻ (23, 29) và số lớn vẫn cho thời lượng đúng tới 1 phần nghìn giây', () => {
  [23, 29, 59, 60, 120].forEach((fps) => {
    const list = Array.from({ length: fps * 2 }, (_, i) => sample([i === 0 ? idr : delta], i === 0));
    const file = M.build({ samples: list, width: 64, height: 64, fps, avcC: M.makeAvcC(sps, pps) });
    const moov = boxes(file, 0, file.length).find((b) => b.type === 'moov');
    const mvhd = child(file, moov, 'mvhd');
    assert.ok(Math.abs(u32(file, mvhd.body + 16) / u32(file, mvhd.body + 12) - 2) < 0.001, 'fps ' + fps);
  });
});

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
if (failed) process.exit(1);
console.log('TẤT CẢ ĐẠT (' + passed + ')');
