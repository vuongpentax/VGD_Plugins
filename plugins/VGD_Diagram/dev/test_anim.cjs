// Kiểm thử mô hình segment và bộ tính toán chuyển động (runtime/vgd_diagram/anim/segments.js). Không cần trình duyệt.
// Chạy: node dev/test_anim.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const S = require('../runtime/vgd_diagram/anim/segments.js');

let failed = 0;
let passed = 0;
function check(name, fn) {
  try {
    fn();
    passed += 1;
    console.log('OK   ' + name);
  } catch (error) {
    failed += 1;
    console.log('FAIL ' + name + '\n     ' + error.message);
  }
}
const near = (a, b, eps = 1e-9) => Math.abs(a - b) < eps;

// Hạt giống cố định để kết quả lặp lại được
let seed = 12345;
const rand = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };

const seg = (over) => S.normalize(Object.assign({ id: 's', start: 0, duration: 8, members: [1, 2, 3, 4], sort: 'order', interval: 0.5 }, over || {}));
const keysOf = (rows) => rows.map((r) => r.key);

check('mặc định: segment mới ẩn trước khi bắt đầu, hiện sau khi kết thúc, nhịp 0,5, thời lượng 3 giây, Ease In Out', () => {
  const d = S.normalize({ members: [1] });
  assert.strictEqual(d.visibility.beforeStart, false);
  assert.strictEqual(d.visibility.afterEnd, true);
  assert.strictEqual(d.interval, 0.5);
  assert.strictEqual(d.duration, 3);
  assert.strictEqual(d.easing, 'ease_in_out');
  assert.strictEqual(d.sort, 'order');
});

check('chuẩn hóa: giá trị lạ được thay bằng mặc định, không ném lỗi', () => {
  const d = S.normalize({ start: -5, duration: 0, interval: 9, sort: 'banana', easing: 'bounce', members: [1, 1, 'a', null, NaN, {}], visibility: { beforeStart: 'yes' } });
  assert.strictEqual(d.start, 0);
  assert.strictEqual(d.duration, 0.2);
  assert.strictEqual(d.interval, 1);
  assert.strictEqual(d.sort, 'order');
  assert.strictEqual(d.easing, 'ease_in_out');
  assert.deepStrictEqual(d.members, [1, 'a']);
  assert.strictEqual(d.visibility.beforeStart, false);
});

check('chuẩn hóa: tên dài bị cắt 60 ký tự, tên trống thành "Segment"', () => {
  assert.strictEqual(S.normalize({ name: 'x'.repeat(100), members: [] }).name.length, 60);
  assert.strictEqual(S.normalize({ name: '   ', members: [] }).name, 'Segment');
});

check('chuẩn hóa: dữ liệu rỗng hoặc không phải object vẫn dùng được', () => {
  const d = S.normalize(null);
  assert.deepStrictEqual(d.members, []);
  assert.strictEqual(d.duration, 3);
});

check('nhịp nối tiếp (interval 0): các cấu kiện chạy nối đuôi, khít nhau, cấu kiện cuối kết thúc đúng 8 giây', () => {
  const rows = S.schedule(seg({ interval: 0 }), null);
  assert.strictEqual(rows.length, 4);
  for (let i = 0; i < 4; i += 1) assert.ok(near(rows[i].start, i * 2) && near(rows[i].end, i * 2 + 2), 'mục ' + i);
  assert.ok(near(rows[3].end, 8));
});

check('nhịp đồng loạt (interval 1): mọi cấu kiện cùng bắt đầu, cùng kết thúc đúng 8 giây', () => {
  const rows = S.schedule(seg({ interval: 1 }), null);
  rows.forEach((r) => { assert.ok(near(r.start, 0)); assert.ok(near(r.end, 8)); });
});

check('nhịp chồng lên nhau (interval 0,5, 3 cấu kiện, 10 giây): thời gian chạy 6,667; bước 1,667; cuối đúng 10 giây', () => {
  const rows = S.schedule(seg({ members: [1, 2, 3], duration: 10, interval: 0.5 }), null);
  const item = 10 / 3 + 0.5 * (10 - 10 / 3);
  assert.ok(near(rows[0].end - rows[0].start, item, 1e-9));
  assert.ok(near(rows[1].start, (10 - item) / 2, 1e-9));
  assert.ok(near(rows[2].end, 10, 1e-9));
});

check('một cấu kiện: chạy đúng cả thời lượng', () => {
  const rows = S.schedule(seg({ members: [7], start: 2, duration: 5 }), null);
  assert.ok(near(rows[0].start, 2) && near(rows[0].end, 7));
});

check('không có cấu kiện: lịch trống, không lỗi chia cho 0', () => {
  assert.deepStrictEqual(S.schedule(seg({ members: [] }), null), []);
});

check('bất biến (300 trường hợp ngẫu nhiên): không cấu kiện nào vượt khỏi thanh segment, cấu kiện cuối kết thúc đúng start + duration', () => {
  for (let k = 0; k < 300; k += 1) {
    const n = 1 + Math.floor(rand() * 40);
    const members = Array.from({ length: n }, (_, i) => i + 1);
    const s = seg({ members, start: rand() * 20, duration: 0.2 + rand() * 30, interval: rand() });
    const rows = S.schedule(s, null);
    const last = Math.max(...rows.map((r) => r.end));
    assert.ok(near(last, s.start + s.duration, 1e-6), 'trường hợp ' + k + ': cuối ' + last);
    rows.forEach((r) => {
      assert.ok(r.start >= s.start - 1e-9, 'bắt đầu trước segment: trường hợp ' + k);
      assert.ok(r.end <= s.start + s.duration + 1e-6, 'vượt segment: trường hợp ' + k);
    });
  }
});

check('sắp theo trục X tăng dần: cấu kiện có x nhỏ chạy trước', () => {
  const centers = { 1: [300, 0, 0], 2: [100, 0, 0], 3: [200, 0, 0] };
  assert.deepStrictEqual(S.orderMembers(seg({ members: [1, 2, 3], sort: 'x' }), centers), [2, 3, 1]);
});

check('đảo chiều: sắp theo X giảm dần', () => {
  const centers = { 1: [300, 0, 0], 2: [100, 0, 0], 3: [200, 0, 0] };
  assert.deepStrictEqual(S.orderMembers(seg({ members: [1, 2, 3], sort: 'x', reverse: true }), centers), [1, 3, 2]);
});

check('sắp theo Y và Z dùng đúng thành phần tọa độ', () => {
  const centers = { 1: [0, 5, 9], 2: [0, 1, 3], 3: [0, 9, 1] };
  assert.deepStrictEqual(S.orderMembers(seg({ members: [1, 2, 3], sort: 'y' }), centers), [2, 1, 3]);
  assert.deepStrictEqual(S.orderMembers(seg({ members: [1, 2, 3], sort: 'z' }), centers), [3, 2, 1]);
});

check('từ tâm ra ngoài: cấu kiện gần tâm cụm chạy trước', () => {
  // Tâm (trung bình) là (5, 0, 0); cấu kiện 2 ở giữa, 1 và 3 ở hai đầu
  const centers = { 1: [0, 0, 0], 2: [5, 0, 0], 3: [10, 0, 0] };
  assert.strictEqual(S.orderMembers(seg({ members: [1, 2, 3], sort: 'radial' }), centers)[0], 2);
});

check('cấu kiện thiếu tọa độ xếp cuối, giữ thứ tự cũ', () => {
  const centers = { 1: [300, 0, 0], 3: [100, 0, 0] };
  assert.deepStrictEqual(S.orderMembers(seg({ members: [1, 2, 3], sort: 'x' }), centers), [3, 1, 2]);
});

check('thứ tự nhập (order): giữ đúng thứ tự người dùng nhập, đảo chiều thì đảo lại', () => {
  assert.deepStrictEqual(S.orderMembers(seg({ members: [4, 2, 9] }), null), [4, 2, 9]);
  assert.deepStrictEqual(S.orderMembers(seg({ members: [4, 2, 9], reverse: true }), null), [9, 2, 4]);
});

check('easing: điểm đầu 0, điểm cuối 1; Ease In Out đối xứng quanh 0,5; Linear là đường thẳng; Ease Out có 0,75 tại 0,5', () => {
  ['ease_in_out', 'linear', 'ease_out'].forEach((name) => {
    assert.ok(near(S.ease(name, 0), 0) && near(S.ease(name, 1), 1), name);
  });
  assert.ok(near(S.ease('ease_in_out', 0.5), 0.5));
  assert.ok(near(S.ease('ease_in_out', 0.25) + S.ease('ease_in_out', 0.75), 1, 1e-9));
  assert.ok(near(S.ease('linear', 0.37), 0.37));
  assert.ok(near(S.ease('ease_out', 0.5), 0.75));
});

check('easing: tăng đơn điệu trên toàn đoạn [0, 1]', () => {
  ['ease_in_out', 'linear', 'ease_out'].forEach((name) => {
    let prev = -1;
    for (let p = 0; p <= 1.0001; p += 0.01) {
      const v = S.ease(name, Math.min(p, 1));
      assert.ok(v >= prev - 1e-12, name + ' giảm tại ' + p);
      prev = v;
    }
  });
});

check('hiện/ẩn mặc định: trước khi bắt đầu ẩn, khi cấu kiện đã chạy thì hiện, sau khi kết thúc vẫn hiện', () => {
  const s = seg({ members: [1, 2], interval: 0, duration: 4 });
  const before = S.evaluate(s, -1, null);
  assert.strictEqual(before[1].visible, false);
  const mid = S.evaluate(s, 1, null); // cấu kiện 1 đang chạy (0 đến 2), cấu kiện 2 chưa tới lượt (2 đến 4)
  assert.strictEqual(mid[1].visible, true);
  assert.strictEqual(mid[2].visible, false);
  const after = S.evaluate(s, 5, null);
  assert.strictEqual(after[1].visible, true);
  assert.strictEqual(after[2].visible, true);
});

check('afterEnd tắt: sau khi segment kết thúc thì ẩn', () => {
  const s = seg({ members: [1], interval: 1, duration: 2, visibility: { beforeStart: false, afterEnd: false } });
  assert.strictEqual(S.evaluate(s, 3, null)[1].visible, false);
});

check('beforeStart bật: cấu kiện hiện ngay từ đầu, trước khi có lượt', () => {
  const s = seg({ members: [1, 2], interval: 0, duration: 4, visibility: { beforeStart: true, afterEnd: true } });
  assert.strictEqual(S.evaluate(s, 0.5, null)[2].visible, true);
  assert.strictEqual(S.evaluate(s, -2, null)[1].visible, true);
});

check('tiến độ: 0 trước khi cấu kiện bắt đầu, 1 sau khi kết thúc', () => {
  const s = seg({ members: [1], interval: 1, start: 1, duration: 2, easing: 'linear' });
  assert.strictEqual(S.evaluate(s, 0.5, null)[1].progress, 0);
  assert.ok(near(S.evaluate(s, 2, null)[1].progress, 0.5));
  assert.ok(near(S.evaluate(s, 9, null)[1].progress, 1));
});

check('evaluate là thuần: cùng đầu vào cho cùng đầu ra, không đổi segment', () => {
  const s = seg({ interval: 0.3, sort: 'radial' });
  const copy = JSON.stringify(s);
  const centers = { 1: [0, 0, 0], 2: [10, 0, 0], 3: [5, 5, 0], 4: [1, 1, 1] };
  const a = JSON.stringify(S.evaluate(s, 3.3, centers));
  const b = JSON.stringify(S.evaluate(s, 3.3, centers));
  assert.strictEqual(a, b);
  assert.strictEqual(JSON.stringify(s), copy);
});

// --- Tương thích với bản hiện tại: chuyển bước cũ phải cho đúng kết quả của Phát lắp ráp / video đang chạy ---
const legacy = (rank, t, fly, stagger) => {
  const p = Math.min(1, Math.max(0, (t - rank * stagger) / fly));
  return (1 - p) * (1 - p); // công thức hiện tại: tách còn lại = (1 - p)^2
};

check('chuyển bước cũ (fly 0,7, chồng lên nhau stagger 0,35): vị trí khớp công thức hiện tại tại mọi thời điểm', () => {
  const steps = [[1], [2, 3], [4]];
  const timing = { fly: 0.7, stagger: 0.35 };
  const segments = S.fromLegacySteps(steps, timing);
  for (let t = -0.5; t <= 2.5; t += 0.01) {
    segments.forEach((seg, rank) => {
      const state = S.evaluate(seg, t, null);
      Object.keys(state).forEach((key) => {
        const fraction = 1 - state[key].progress;
        assert.ok(near(fraction, legacy(rank, t, timing.fly, timing.stagger), 1e-9), 'bước ' + rank + ' tại ' + t.toFixed(2));
        assert.strictEqual(state[key].visible, true);
      });
    });
  }
});

check('chuyển bước cũ (kiểu nối tiếp fly 0,5, nghỉ 1 → stagger 1,5): khớp công thức hiện tại', () => {
  const timing = { fly: 0.5, stagger: 1.5 };
  const segments = S.fromLegacySteps([[1], [2], [3]], timing);
  for (let t = 0; t <= 4.5; t += 0.02) {
    segments.forEach((seg, rank) => {
      const p = S.evaluate(seg, t, null)[Object.keys(S.evaluate(seg, t, null))[0]].progress;
      assert.ok(near(1 - p, legacy(rank, t, timing.fly, timing.stagger), 1e-9));
    });
  }
});

check('chuyển bước cũ: thời điểm kết thúc đúng bằng công thức phát lắp ráp (n-1)*stagger + fly', () => {
  const timing = { fly: 0.7, stagger: 0.35 };
  const segments = S.fromLegacySteps([[1], [2, 3], [4], [5]], timing);
  assert.ok(near(S.totalDuration(segments), 3 * 0.35 + 0.7, 1e-9));
});

check('chuyển bước cũ: bước giữ thứ tự và đúng số cấu kiện; bước không có cấu kiện cũng là segment rỗng', () => {
  const segments = S.fromLegacySteps([[10, 11], [], [12]], { fly: 1, stagger: 1 });
  assert.deepStrictEqual(segments.map((s) => s.members), [[10, 11], [], [12]]);
  assert.strictEqual(segments[0].name, 'Bước 1');
  assert.strictEqual(segments[2].name, 'Bước 3');
});

check('chuyển bước cũ: các cấu kiện cùng bước đi cùng một lịch (đồng loạt)', () => {
  const segments = S.fromLegacySteps([[1, 2, 3]], { fly: 0.7, stagger: 0.35 });
  const rows = S.schedule(segments[0], null);
  rows.forEach((r) => { assert.ok(near(r.start, 0) && near(r.end, 0.7)); });
});

check('hiệu năng: 500 cấu kiện, 200 mốc thời gian dưới 2 giây', () => {
  const members = Array.from({ length: 500 }, (_, i) => i + 1);
  const centers = {};
  members.forEach((k) => { centers[k] = [rand() * 1000, rand() * 1000, rand() * 1000]; });
  const s = seg({ members, sort: 'radial', interval: 0.4, duration: 20 });
  const t0 = Date.now();
  for (let i = 0; i < 200; i += 1) S.evaluate(s, i * 0.1, centers);
  const ms = Date.now() - t0;
  assert.ok(ms < 2000, 'mất ' + ms + ' ms');
  console.log('     (500 cấu kiện x 200 mốc: ' + ms + ' ms)');
});

// --- Timeline: thao tác trên segment (timeline.js) ---
const T = require('../runtime/vgd_diagram/anim/timeline.js');
const base = () => {
  let segs = [];
  let r = T.add(segs, [1], 0, 0); segs = r.segments;               // s1: làn 0, 0 đến 3
  r = T.add(segs, [2], 4, 0); segs = r.segments;                   // s2: làn 0, 4 đến 7
  r = T.add(segs, [3], 0, 1); segs = r.segments;                   // s3: làn 1, 0 đến 3
  return segs;
};

check('timeline: thêm segment mới đúng thời điểm, làn, thời lượng mặc định 3 giây', () => {
  const r = T.add([], [5, 6], 2.345, 2);
  assert.ok(r.ok);
  assert.strictEqual(r.segments[0].start, 2.35);
  assert.strictEqual(r.segments[0].lane, 2);
  assert.strictEqual(r.segments[0].duration, 3);
  assert.deepStrictEqual(r.segments[0].members, [5, 6]);
  assert.strictEqual(r.id, 's1');
});

check('timeline: không thêm chồng lên segment khác trên cùng làn; làn khác thì được', () => {
  const segs = base();
  assert.strictEqual(T.add(segs, [9], 2, 0).ok, false);      // làn 0 có s1 (0-3)
  assert.strictEqual(T.add(segs, [9], 2, 2).ok, true);       // làn 2 còn trống
});

check('timeline: làn 1 đã có s3 (0-3): thêm tại 2 bị từ chối, tại 3 được (sát nhau không tính là chồng)', () => {
  const segs = base();
  assert.strictEqual(T.add(segs, [9], 2, 1).ok, false);
  assert.strictEqual(T.add(segs, [9], 3, 1).ok, true);
});

check('timeline: dời segment sang chỗ trùng bị từ chối và không đổi gì', () => {
  const segs = base();
  const r = T.move(segs, 's2', 1, 0);             // s2 dời về 1 trên làn 0: chồng s1 (0-3)
  assert.strictEqual(r.ok, false);
  assert.deepStrictEqual(r.segments, null);
});

check('timeline: dời sang làn khác và thời điểm mới được, thời điểm âm được đưa về 0', () => {
  const segs = base();
  const r = T.move(segs, 's2', -4, 1);            // làn 1 có s3 (0-3), s2 dài 3 giây đặt tại 0 chồng s3
  assert.strictEqual(r.ok, false);
  const r2 = T.move(segs, 's2', -4, 2);           // làn 2 trống
  assert.ok(r2.ok);
  assert.strictEqual(T.find(r2.segments, 's2').start, 0);
  assert.strictEqual(T.find(r2.segments, 's2').lane, 2);
});

check('timeline: kéo dài segment không chồng lên segment sau trên cùng làn', () => {
  const segs = base();
  assert.strictEqual(T.resize(segs, 's1', 5).ok, false);     // s2 bắt đầu tại 4
  assert.strictEqual(T.resize(segs, 's1', 4).ok, true);      // sát nhau được
});

check('timeline: thời lượng không xuống dưới 0,2 giây', () => {
  const r = T.resize(base(), 's1', 0.01);
  assert.ok(r.ok);
  assert.strictEqual(T.find(r.segments, 's1').duration, 0.2);
});

check('timeline: đổi tên; tên trống thì từ chối và giữ tên cũ; tên dài bị cắt', () => {
  const segs = base();
  assert.strictEqual(T.rename(segs, 's1', 'Đáy tủ').segments[0].name, 'Đáy tủ');
  const empty = T.rename(segs, 's1', '   ');
  assert.strictEqual(empty.ok, false);
  assert.strictEqual(empty.segments[0].name, segs[0].name);
  assert.strictEqual(T.rename(segs, 's1', 'x'.repeat(90)).segments[0].name.length, 60);
});

check('timeline: nhân bản đặt bản sao ngay sau các segment của làn, không chồng, id mới', () => {
  const segs = base();
  const r = T.duplicate(segs, 's1');             // làn 0 kết thúc tại 7 (s2)
  assert.ok(r.ok);
  const copy = T.find(r.segments, r.id);
  assert.strictEqual(copy.start, 7);
  assert.strictEqual(copy.lane, 0);
  assert.deepStrictEqual(copy.members, [1]);
  assert.notStrictEqual(r.id, 's1');
  assert.ok(T.fits(r.segments, r.id, copy.start, copy.duration, 0));
});

check('timeline: cắt rồi dán: segment bị xóa khỏi chỗ cũ, dán vào chỗ mới giữ cấu kiện và thời lượng', () => {
  const segs = base();
  const c = T.cut(segs, 's2');
  assert.ok(c.ok);
  assert.strictEqual(T.find(c.segments, 's2'), null);
  const p = T.paste(c.segments, c.clipboard, 10, 3);
  assert.ok(p.ok);
  const pasted = T.find(p.segments, p.id);
  assert.strictEqual(pasted.start, 10);
  assert.strictEqual(pasted.lane, 3);
  assert.deepStrictEqual(pasted.members, [2]);
  assert.strictEqual(pasted.duration, 3);
});

check('timeline: dán khi chưa có gì để dán thì từ chối; dán chồng lên thì từ chối', () => {
  assert.strictEqual(T.paste(base(), null, 0, 0).ok, false);
  const segs = base();
  const c = T.copy(segs, 's3');
  assert.strictEqual(T.paste(segs, c.clipboard, 1, 0).ok, false); // làn 0, chồng s1
});

check('timeline: sao chép không đổi danh sách gốc', () => {
  const segs = base();
  const before = JSON.stringify(segs);
  T.copy(segs, 's1');
  assert.strictEqual(JSON.stringify(segs), before);
});

check('timeline: xóa segment; xóa segment không tồn tại thì báo lỗi', () => {
  const segs = base();
  assert.strictEqual(T.remove(segs, 's1').segments.length, 2);
  assert.strictEqual(T.remove(segs, 'nope').ok, false);
});

check('timeline: một cấu kiện nằm trong hai segment (đặt lại cấu kiện)', () => {
  const segs = base();
  const r = T.setMembers(segs, 's3', [1, 2, 3]);
  assert.deepStrictEqual(T.find(r.segments, 's3').members, [1, 2, 3]);
});

check('timeline: số làn và thời điểm kết thúc', () => {
  const segs = base();
  assert.strictEqual(T.laneCount(segs), 2);
  assert.strictEqual(T.laneCount([]), 1);
  assert.strictEqual(T.timelineEnd(segs), 7);
  assert.strictEqual(T.timelineEnd([]), 0);
});

check('timeline: thao tác không bao giờ làm mảng cũ đổi (bất biến)', () => {
  const segs = base();
  const snapshot = JSON.stringify(segs);
  T.move(segs, 's3', 5, 0);
  T.resize(segs, 's1', 2);
  T.rename(segs, 's2', 'Mới');
  T.remove(segs, 's1');
  assert.strictEqual(JSON.stringify(segs), snapshot);
});

check('segment: làn mặc định 0, làn âm đưa về 0', () => {
  assert.strictEqual(S.normalize({ members: [] }).lane, 0);
  assert.strictEqual(S.normalize({ members: [], lane: -3 }).lane, 0);
  assert.strictEqual(S.normalize({ members: [], lane: 2.7 }).lane, 2);
});

check('mẫu: mặc định "part" (theo Tách rời), mẫu lạ thì về "part", mẫu hợp lệ giữ nguyên', () => {
  assert.strictEqual(S.normalize({ members: [] }).template, 'part');
  assert.strictEqual(S.normalize({ members: [], template: 'bay_len_troi' }).template, 'part');
  assert.strictEqual(S.normalize({ members: [], template: '__proto__' }).template, 'part');
  assert.strictEqual(S.normalize({ members: [], template: 'drop' }).template, 'drop');
});

check('mẫu: danh sách có Drop, Rise, Fly in, Ascend, Descend, Fly out; Drop từ trên xuống, Rise từ dưới lên', () => {
  ['drop', 'rise', 'fly_in', 'ascend', 'descend', 'fly_out'].forEach((id) => assert.ok(S.TEMPLATES[id], id));
  assert.deepStrictEqual([S.TEMPLATES.drop.dir, S.TEMPLATES.drop.out], ['up', false]);
  assert.deepStrictEqual([S.TEMPLATES.rise.dir, S.TEMPLATES.rise.out], ['down', false]);
  assert.deepStrictEqual([S.TEMPLATES.ascend.dir, S.TEMPLATES.ascend.out], ['up', true]);
  assert.deepStrictEqual([S.TEMPLATES.fly_out.dir, S.TEMPLATES.fly_out.out], ['radial', true]);
});

check('thời gian theo giây: timingOf đọc ra thời lượng mỗi vật và độ trễ; khớp đúng lịch chạy thật (schedule), kể cả nhịp 0 và 1', () => {
  [0, 0.3, 0.5, 1].forEach((interval) => {
    const sg = seg({ interval, duration: 6, members: [1, 2, 3, 4] });
    const t = S.timingOf(sg);
    const sch = S.schedule(sg, null);
    assert.ok(near(t.each, sch[0].end - sch[0].start) && near(t.stagger, sch[1].start - sch[0].start) && t.count === 4, JSON.stringify([interval, t]));
  });
  const one = S.timingOf(seg({ duration: 3, members: [7] }));
  assert.ok(near(one.each, 3) && one.stagger === 0 && one.count === 1);
  assert.ok(S.timingOf(seg({ members: [] })).count === 0);
});

check('thời gian theo giây: timingFor ví dụ D5 (mỗi vật 1,0 giây, cách nhau 0,2 giây, 3 vật) cho tổng 1,4 giây; lịch chạy đúng 0 - 1,0 / 0,2 - 1,2 / 0,4 - 1,4', () => {
  const r = S.timingFor(3, 1, 0.2, 0.5);
  assert.ok(r && near(r.duration, 1.4));
  const sg = seg({ members: [1, 2, 3], duration: r.duration, interval: r.interval });
  const sch = S.schedule(sg, null);
  [[0, 1], [0.2, 1.2], [0.4, 1.4]].forEach(([a, b], i) => assert.ok(near(sch[i].start, a, 1e-6) && near(sch[i].end, b, 1e-6), JSON.stringify(sch[i])));
  const all = S.timingFor(3, 1, 0, 0.5);
  assert.ok(all && near(all.duration, 1) && near(all.interval, 1), 'độ trễ 0 là đồng loạt');
  const seq = S.timingFor(3, 1, 1, 0.5);
  assert.ok(seq && near(seq.duration, 3) && near(seq.interval, 0), 'độ trễ bằng thời lượng là nối tiếp');
});

check('thời gian theo giây: timingFor từ chối độ trễ lớn hơn thời lượng, số không dương, tổng quá ngắn; một cấu kiện thì tổng = thời lượng mỗi vật và giữ nhịp cũ', () => {
  assert.strictEqual(S.timingFor(3, 1, 1.5, 0.5), null);
  assert.strictEqual(S.timingFor(3, 0, 0, 0.5), null);
  assert.strictEqual(S.timingFor(3, -1, 0, 0.5), null);
  assert.strictEqual(S.timingFor(3, 1, -0.1, 0.5), null);
  assert.strictEqual(S.timingFor(3, NaN, 0, 0.5), null);
  assert.strictEqual(S.timingFor(0, 1, 0, 0.5), null);
  assert.strictEqual(S.timingFor(1, 0.1, 0, 0.5), null, 'tổng 0,1 giây ngắn hơn mức tối thiểu 0,2');
  const one = S.timingFor(1, 2.5, 0, 0.7);
  assert.ok(near(one.duration, 2.5) && near(one.interval, 0.7));
});

check('thời gian theo giây: timeline.setTiming đổi thời lượng và nhịp cùng lúc; từ chối giá trị sai, trùng segment khác, không tìm thấy', () => {
  let r = T.add([], [1, 2, 3], 0, 0);
  const id = r.id;
  const ok = T.setTiming(r.segments, id, 1, 0.2);
  assert.ok(ok.ok);
  const got = T.find(ok.segments, id);
  assert.ok(near(got.duration, 1.4) && S.timingOf(got).count === 3 && near(S.timingOf(got).each, 1) && near(S.timingOf(got).stagger, 0.2));
  assert.strictEqual(T.setTiming(r.segments, id, 1, 2).ok, false, 'độ trễ lớn hơn thời lượng');
  assert.strictEqual(T.setTiming(r.segments, id, 'x', 0).ok, false);
  assert.strictEqual(T.setTiming(r.segments, 'khong-co', 1, 0).ok, false);
  r = T.add(r.segments, [4], 5, 0); // segment khác ở giây 5 trên cùng làn
  assert.strictEqual(T.setTiming(r.segments, id, 3, 1.5).ok, false, 'tổng 6 giây đè lên segment ở giây 5');
  assert.ok(T.setTiming(r.segments, id, 2, 0.5).ok, 'tổng 3 giây vẫn vừa');
});

check('Slide 4 hướng: mẫu trượt ngang từ trái, phải, trước, sau vào chỗ lắp (đi vào), kèm bản rời đi tương ứng', () => {
  [['slide_left', 'left'], ['slide_right', 'right'], ['slide_front', 'front'], ['slide_back', 'back']].forEach(([id, dir]) => {
    assert.deepStrictEqual([S.TEMPLATES[id].dir, S.TEMPLATES[id].out], [dir, false], id);
    assert.deepStrictEqual([S.TEMPLATES[id + '_out'].dir, S.TEMPLATES[id + '_out'].out], [dir, true], id + '_out');
    assert.strictEqual(S.normalize({ members: [], template: id }).template, id);
  });
  assert.deepStrictEqual([S.TEMPLATES.part_out.dir, S.TEMPLATES.part_out.out], [null, true]);
});

check('Tháo dỡ: reversedTemplate cho mẫu đối ngược (vào <-> ra, cùng hướng), đối xứng hai chiều; mẫu không có cặp thì null', () => {
  const pairs = { drop: 'ascend', rise: 'descend', fly_in: 'fly_out', fly_to: 'fly_to_out', pop_in: 'pop_out', part: 'part_out', slide_left: 'slide_left_out', slide_right: 'slide_right_out', slide_front: 'slide_front_out', slide_back: 'slide_back_out' };
  Object.keys(pairs).forEach((a) => {
    const b = pairs[a];
    assert.strictEqual(S.reversedTemplate(a), b, a);
    assert.strictEqual(S.reversedTemplate(b), a, b);
    assert.notStrictEqual(S.TEMPLATES[a].out, S.TEMPLATES[b].out);
    assert.strictEqual(S.TEMPLATES[a].dir === 'up' ? 'up' : S.TEMPLATES[a].dir, S.TEMPLATES[a].dir);
  });
  assert.strictEqual(S.TEMPLATES.drop.dir, 'up');
  assert.strictEqual(S.TEMPLATES.ascend.dir, 'up', 'Drop đi vào từ trên; tháo dỡ thì bay lên trên');
  assert.strictEqual(S.reversedTemplate('khong-co'), null);
});

check('Tháo dỡ: disassembleMany đảo cả quá trình: mẫu đối ngược, đảo thứ tự, đảo easing Êm đầu <-> Êm cuối, hiện trước / ẩn sau (vật bay đi rồi biến mất); bấm lại trả về mẫu ban đầu', () => {
  let r = T.add([], [1, 2, 3], 0, 0);
  r = T.setTemplate(r.segments, r.id, 'drop');
  r = T.setMotion(r.segments, 's1' === r.segments[0].id ? 's1' : r.segments[0].id, { easing: 'ease_out' });
  const id = r.segments[0].id;
  const d = T.disassembleMany(r.segments, [id]);
  assert.ok(d.ok);
  const a = T.find(d.segments, id);
  assert.deepStrictEqual([a.template, a.reverse, a.easing, a.visibility.beforeStart, a.visibility.afterEnd], ['ascend', true, 'ease_in', true, false]);
  const back = T.find(T.disassembleMany(d.segments, [id]).segments, id);
  assert.deepStrictEqual([back.template, back.reverse, back.easing, back.visibility.beforeStart, back.visibility.afterEnd], ['drop', false, 'ease_out', false, true]);
});

check('Tháo dỡ: nhiều segment cùng lúc; một segment không có cặp thì từ chối cả lô; không tìm thấy thì từ chối', () => {
  let r = T.add([], [1], 0, 0);
  r = T.add(r.segments, [2], 10, 0);
  const ids = r.segments.map((x) => x.id);
  r = T.setTemplateMany(r.segments, ids, 'rise');
  const both = T.disassembleMany(r.segments, ids);
  assert.ok(both.ok && ids.every((i) => T.find(both.segments, i).template === 'descend'));
  assert.strictEqual(T.disassembleMany(r.segments, ['khong-co']).ok, false);
});

check('Pop In / Pop Out: mẫu co giãn tại chỗ (dir scale), Pop In đi vào, Pop Out rời đi; mọi mẫu cũ không đổi hệ số phóng', () => {
  assert.deepStrictEqual([S.TEMPLATES.pop_in.dir, S.TEMPLATES.pop_in.out], ['scale', false]);
  assert.deepStrictEqual([S.TEMPLATES.pop_out.dir, S.TEMPLATES.pop_out.out], ['scale', true]);
  assert.strictEqual(S.normalize({ members: [], template: 'pop_in' }).template, 'pop_in');
  ['part', 'drop', 'rise', 'fly_in', 'ascend', 'descend', 'fly_out'].forEach((id) => [0, 0.3, 1].forEach((p) => assert.strictEqual(S.popScale(seg({ template: id }), p), 1, id)));
  assert.ok(near(S.popScale(seg({ template: 'pop_in' }), 0.25), 0.25) && near(S.popScale(seg({ template: 'pop_out' }), 0.25), 0.75));
  assert.ok(S.popScale(seg({ template: 'pop_in' }), 0) > 0, 'không về đúng 0 (ma trận suy biến)');
  assert.ok(S.popScale(seg({ template: 'pop_out' }), 1) > 0 && S.popScale(seg({ template: 'pop_out' }), 1) < 0.01);
});

check('Pop In / Pop Out: evaluate cho scale tăng 0 -> 1 / giảm 1 -> 0 theo tiến độ (easing đều), không dịch chuyển (offsetFactor vẫn theo vào / ra)', () => {
  const pin = seg({ template: 'pop_in', easing: 'linear', interval: 1, members: [1], start: 0, duration: 4 });
  const pout = seg({ template: 'pop_out', easing: 'linear', interval: 1, members: [1], start: 0, duration: 4 });
  assert.ok(S.evaluate(pin, 0, null)[1].scale < 0.01);
  assert.ok(near(S.evaluate(pin, 2, null)[1].scale, 0.5));
  assert.ok(near(S.evaluate(pin, 4, null)[1].scale, 1));
  assert.ok(near(S.evaluate(pout, 0, null)[1].scale, 1));
  assert.ok(near(S.evaluate(pout, 2, null)[1].scale, 0.5));
  assert.ok(S.evaluate(pout, 4, null)[1].scale < 0.01);
  assert.ok(near(S.offsetFactor(pin, 0.5), 0.5) && near(S.offsetFactor(pout, 0.5), 0.5));
});

check('Pop In kèm Bounce: sau khi vào chỗ lắp vẫn nhún (hệ số nhân với cỡ 1); Pop Out không nhún', () => {
  const pin = seg({ template: 'pop_in', bounce: true, easing: 'linear', interval: 0, members: [1], start: 0, duration: 4 });
  assert.ok(S.evaluate(pin, 4.15, null)[1].scale > 1.07);
  const pout = seg({ template: 'pop_out', bounce: true, easing: 'linear', interval: 0, members: [1], start: 0, duration: 4 });
  assert.ok(S.evaluate(pout, 4.15, null)[1].scale < 0.01);
});

check('Ease In: có trong danh sách easing, đi chậm lúc đầu (nửa thời gian mới đi 25 %), setMotion nhận, giá trị lạ vẫn bị từ chối', () => {
  assert.ok(S.EASINGS.indexOf('ease_in') !== -1);
  const e = seg({ easing: 'ease_in', interval: 1, members: [1], start: 0, duration: 4 });
  assert.strictEqual(e.easing, 'ease_in');
  assert.ok(near(S.evaluate(e, 2, null)[1].progress, 0.25), String(S.evaluate(e, 2, null)[1].progress));
  assert.ok(near(S.evaluate(e, 4, null)[1].progress, 1));
  const r = T.add([], [1], 0, 0);
  assert.ok(T.setMotion(r.segments, r.id, { easing: 'ease_in' }).ok);
  assert.strictEqual(T.setMotion(r.segments, r.id, { easing: 'ease_vo_van' }).ok, false);
});

check('mẫu: hệ số dịch khỏi chỗ lắp: mẫu đi vào giảm 1 -> 0, mẫu rời đi tăng 0 -> 1', () => {
  const into = S.normalize({ members: [1], template: 'drop' });
  const away = S.normalize({ members: [1], template: 'ascend' });
  assert.strictEqual(S.offsetFactor(into, 0), 1);
  assert.strictEqual(S.offsetFactor(into, 1), 0);
  assert.strictEqual(S.offsetFactor(away, 0), 0);
  assert.strictEqual(S.offsetFactor(away, 1), 1);
  assert.strictEqual(S.offsetFactor(S.normalize({ members: [1] }), 0.25), 0.75); // "part" đi vào như bản cũ
});

check('timeline: đổi mẫu giữ nguyên thời gian và cấu kiện, mẫu rời đi hiện sẵn trước khi bắt đầu', () => {
  const segs = base();
  const r = T.setTemplate(segs, 's1', 'ascend');
  assert.ok(r.ok);
  const s1 = T.find(r.segments, 's1');
  assert.strictEqual(s1.template, 'ascend');
  assert.strictEqual(s1.visibility.beforeStart, true);
  assert.strictEqual(s1.start, T.find(segs, 's1').start);
  assert.deepStrictEqual(s1.members, T.find(segs, 's1').members);
  const back = T.setTemplate(r.segments, 's1', 'drop');
  assert.strictEqual(T.find(back.segments, 's1').visibility.beforeStart, false);
});

check('timeline: đổi mẫu từ chối mẫu lạ và segment không có, không làm đổi mảng cũ', () => {
  const segs = base();
  const snapshot = JSON.stringify(segs);
  assert.strictEqual(T.setTemplate(segs, 's1', 'hoa_tieu').ok, false);
  assert.strictEqual(T.setTemplate(segs, 'khong-co', 'drop').ok, false);
  T.setTemplate(segs, 's1', 'drop');
  assert.strictEqual(JSON.stringify(segs), snapshot);
});

check('timeline: đổi nhịp, easing, sắp xếp, đảo chiều giữ nguyên thời gian và cấu kiện', () => {
  const segs = base();
  const r = T.setMotion(segs, 's1', { interval: 0.25, easing: 'linear', sort: 'x', reverse: true });
  assert.ok(r.ok, r.reason);
  const s1 = T.find(r.segments, 's1');
  assert.deepStrictEqual([s1.interval, s1.easing, s1.sort, s1.reverse], [0.25, 'linear', 'x', true]);
  assert.strictEqual(s1.start, T.find(segs, 's1').start);
  assert.deepStrictEqual(s1.members, T.find(segs, 's1').members);
});

check('timeline: chỉ đổi trường được nêu, các trường khác giữ nguyên', () => {
  const segs = base();
  const before = T.find(segs, 's1');
  const r = T.setMotion(segs, 's1', { sort: 'z' });
  const after = T.find(r.segments, 's1');
  assert.strictEqual(after.sort, 'z');
  assert.deepStrictEqual([after.interval, after.easing, after.reverse], [before.interval, before.easing, before.reverse]);
});

check('timeline: từ chối nhịp ngoài 0..1, nhịp không phải số, easing lạ, sắp xếp lạ, đảo chiều không phải bật/tắt', () => {
  const segs = base();
  [{ interval: -0.1 }, { interval: 1.5 }, { interval: 'abc' }, { interval: '' }, { interval: null }, { easing: 'bounce' }, { sort: 'w' }, { reverse: 'yes' }]
    .forEach((patch) => assert.strictEqual(T.setMotion(segs, 's1', patch).ok, false, JSON.stringify(patch)));
  assert.strictEqual(T.setMotion(segs, 'khong-co', { sort: 'x' }).ok, false);
});

check('timeline: đổi chuyển động không làm đổi mảng cũ; nhịp làm tròn 0,01', () => {
  const segs = base();
  const snapshot = JSON.stringify(segs);
  const r = T.setMotion(segs, 's1', { interval: 0.123456 });
  assert.strictEqual(JSON.stringify(segs), snapshot);
  assert.strictEqual(T.find(r.segments, 's1').interval, 0.12);
});

check('đảo chiều đổi người chạy đầu: trục X tăng dần, đảo chiều thì ngược lại (theo lịch của segment)', () => {
  const centers = { 1: [100, 0, 0], 2: [1100, 0, 0], 3: [2100, 0, 0] };
  const seg = S.normalize({ id: 'x', members: [1, 2, 3], start: 0, duration: 3, interval: 0, sort: 'x' });
  assert.deepStrictEqual(S.schedule(seg, centers).map((i) => i.key), [1, 2, 3]);
  assert.deepStrictEqual(S.schedule(Object.assign({}, seg, { reverse: true }), centers).map((i) => i.key), [3, 2, 1]);
});

check('segment: khoảng cách bay mặc định null (tự tính); số dương giữ nguyên; số không, âm, chữ về null', () => {
  assert.strictEqual(S.normalize({ members: [] }).distance, null);
  assert.strictEqual(S.normalize({ members: [], distance: 2500 }).distance, 2500);
  [0, -5, 'abc', NaN, Infinity].forEach((v) => assert.strictEqual(S.normalize({ members: [], distance: v }).distance, null, String(v)));
});

check('timeline: đặt khoảng cách bay rồi trả về tự tính (null)', () => {
  const segs = base();
  const r = T.setMotion(segs, 's1', { distance: 1500 });
  assert.ok(r.ok, r.reason);
  assert.strictEqual(T.find(r.segments, 's1').distance, 1500);
  const back = T.setMotion(r.segments, 's1', { distance: null });
  assert.ok(back.ok);
  assert.strictEqual(T.find(back.segments, 's1').distance, null);
});

check('timeline: từ chối khoảng cách 0, âm, chữ, rỗng, quá lớn', () => {
  const segs = base();
  [0, -1, 'abc', '', 1e7, NaN].forEach((v) => assert.strictEqual(T.setMotion(segs, 's1', { distance: v }).ok, false, String(v)));
});

check('timeline: đổi ẩn / hiện trước và sau, chỉ đổi mục được nêu', () => {
  const segs = base();
  const before = T.find(segs, 's1').visibility;
  const r = T.setMotion(segs, 's1', { afterEnd: !before.afterEnd });
  assert.ok(r.ok);
  const v = T.find(r.segments, 's1').visibility;
  assert.strictEqual(v.afterEnd, !before.afterEnd);
  assert.strictEqual(v.beforeStart, before.beforeStart);
  const both = T.setMotion(segs, 's1', { beforeStart: !before.beforeStart, afterEnd: before.afterEnd });
  assert.strictEqual(T.find(both.segments, 's1').visibility.beforeStart, !before.beforeStart);
});

check('timeline: từ chối ẩn / hiện không phải bật hoặc tắt, không đổi mảng cũ', () => {
  const segs = base();
  const snapshot = JSON.stringify(segs);
  assert.strictEqual(T.setMotion(segs, 's1', { beforeStart: 'yes' }).ok, false);
  assert.strictEqual(T.setMotion(segs, 's1', { afterEnd: 1 }).ok, false);
  T.setMotion(segs, 's1', { afterEnd: false, distance: 500 });
  assert.strictEqual(JSON.stringify(segs), snapshot);
});

// ---- Rotate và Bounce (hiệu ứng phụ) ----
check('mặc định: segment mới không bật Rotate và Bounce; dữ liệu cũ (không có hai trường) vẫn mở được', () => {
  const d = S.normalize({ members: [1] });
  assert.strictEqual(d.rotate, false);
  assert.strictEqual(d.bounce, false);
  assert.strictEqual(S.normalize({ members: [1], rotate: 'có', bounce: 1 }).rotate, false, 'giá trị lạ phải về tắt');
  assert.strictEqual(S.normalize({ members: [1], rotate: true, bounce: true }).bounce, true);
});

check('Rotate: góc xoay của mỗi cấu kiện cố định (lặp lại mỗi lần gọi), nằm trong 30..120 độ, đủ hai chiều xoay và khác nhau giữa các cấu kiện', () => {
  const seen = new Set();
  let positive = 0;
  let negative = 0;
  for (let id = 1; id <= 200; id++) {
    const angle = S.rotationAngle(id);
    assert.strictEqual(angle, S.rotationAngle(id), 'không lặp lại được cho id ' + id);
    const degrees = Math.abs(angle) * 180 / Math.PI;
    assert.ok(degrees >= 30 - 1e-9 && degrees <= 120 + 1e-9, 'góc ngoài khoảng: ' + degrees);
    seen.add(angle.toFixed(6));
    if (angle > 0) positive += 1; else negative += 1;
  }
  assert.ok(seen.size > 100, 'góc ít khác nhau: ' + seen.size);
  assert.ok(positive > 40 && negative > 40, 'thiếu một chiều xoay: ' + positive + '/' + negative);
  assert.strictEqual(S.rotationAngle('a-1'), S.rotationAngle('a-1'));
  assert.ok(isFinite(S.rotationAngle('g12-13')) && isFinite(S.rotationAngle(0)));
});

check('Rotate: tắt thì không xoay; bật với mẫu đi vào: xoay đủ góc lúc bắt đầu, về 0 đúng lúc vào chỗ lắp', () => {
  const off = seg({ template: 'drop', rotate: false });
  assert.strictEqual(S.rotationFor(off, 0, 7), 0);
  const on = seg({ template: 'drop', rotate: true });
  assert.ok(near(S.rotationFor(on, 0, 7), S.rotationAngle(7)));
  assert.strictEqual(S.rotationFor(on, 1, 7), 0);
  assert.ok(near(S.rotationFor(on, 0.25, 7), S.rotationAngle(7) * 0.75));
});

check('Rotate: mẫu rời đi (ascend): từ 0 đến đủ góc; mẫu Theo Tách rời (part) xoay như mẫu đi vào', () => {
  const out = seg({ template: 'ascend', rotate: true });
  assert.strictEqual(S.rotationFor(out, 0, 7), 0);
  assert.ok(near(S.rotationFor(out, 1, 7), S.rotationAngle(7)));
  const part = seg({ template: 'part', rotate: true });
  assert.ok(near(S.rotationFor(part, 0, 7), S.rotationAngle(7)) && S.rotationFor(part, 1, 7) === 0);
});

check('Bounce: tắt hoặc mẫu rời đi thì luôn 1; bật thì chỉ phình trong 0,3 giây sau khi cấu kiện vào chỗ lắp, đúng cỡ trước và sau', () => {
  const off = seg({ template: 'drop', bounce: false });
  const on = seg({ template: 'drop', bounce: true });
  const out = seg({ template: 'ascend', bounce: true });
  [0, 1, 2.05, 2.2, 5].forEach((t) => { assert.strictEqual(S.bounceScale(off, t, 2), 1); assert.strictEqual(S.bounceScale(out, t, 2), 1); });
  assert.strictEqual(S.bounceScale(on, 1.99, 2), 1, 'phình trước khi vào chỗ lắp');
  assert.strictEqual(S.bounceScale(on, 2, 2), 1);
  assert.strictEqual(S.bounceScale(on, 2.3, 2), 1, 'phải về đúng cỡ sau 0,3 giây');
  assert.strictEqual(S.bounceScale(on, 9, 2), 1);
  assert.ok(near(S.bounceScale(on, 2.15, 2), 1.08), 'đỉnh phình phải là 1,08 ở giữa: ' + S.bounceScale(on, 2.15, 2));
  for (let t = 2.001; t < 2.3; t += 0.01) { const v = S.bounceScale(on, t, 2); assert.ok(v >= 1 && v <= 1.08 + 1e-9); }
});

check('evaluate: trả về scale theo Bounce của từng cấu kiện (theo thời điểm kết thúc của chính nó)', () => {
  const on = seg({ template: 'drop', bounce: true, start: 0, duration: 4, members: [1, 2], interval: 0 });
  const mid = S.schedule(on, null)[0];
  const justAfter = S.evaluate(on, mid.end + 0.15, null);
  assert.ok(justAfter[1].scale > 1.07, 'cấu kiện 1 phải đang phình: ' + justAfter[1].scale);
  assert.strictEqual(S.evaluate(on, mid.end - 0.2, null)[1].scale, 1);
  const noBounce = S.evaluate(seg({ template: 'drop', members: [1] }), 2, null);
  assert.strictEqual(noBounce[1].scale, 1);
});

check('thời lượng timeline: segment có Bounce kéo dài thêm 0,3 giây để nhịp nhún cuối không bị cắt; không có thì y như cũ', () => {
  assert.strictEqual(S.totalDuration([seg({ duration: 4 })]), 4);
  assert.ok(near(S.totalDuration([seg({ duration: 4, bounce: true, template: 'drop' })]), 4.3));
  assert.strictEqual(S.totalDuration([seg({ duration: 4, bounce: true, template: 'ascend' })]), 4, 'mẫu rời đi không nhún');
});

check('timeline: bật / tắt Rotate và Bounce qua setMotion; giá trị không phải bật/tắt bị từ chối; các trường khác giữ nguyên', () => {
  const segs = base();
  const before = T.find(segs, 's1');
  const r = T.setMotion(segs, 's1', { rotate: true, bounce: true });
  assert.ok(r.ok, r.reason);
  const after = T.find(r.segments, 's1');
  assert.deepStrictEqual([after.rotate, after.bounce], [true, true]);
  assert.deepStrictEqual([after.interval, after.easing, after.reverse], [before.interval, before.easing, before.reverse]);
  [{ rotate: 'yes' }, { bounce: 1 }, { rotate: null }].forEach((patch) => assert.strictEqual(T.setMotion(segs, 's1', patch).ok, false, JSON.stringify(patch)));
});

check('Rotate: mặc định trục z, góc tự động (như bản cũ); góc lạ bị đưa về mặc định', () => {
  const d = S.normalize({ members: [1] });
  assert.deepStrictEqual([d.rotateAxis, d.rotateAngle, d.rotateRandom], ['z', null, false]);
  const bad = S.normalize({ members: [1], rotateAxis: 'w', rotateAngle: 400, rotateRandom: 'có' });
  assert.deepStrictEqual([bad.rotateAxis, bad.rotateAngle, bad.rotateRandom], ['z', null, false]);
  const auto = seg({ template: 'drop', rotate: true });
  assert.strictEqual(S.rotationFor(auto, 0, 7), S.rotationAngle(7), 'tự động giữ đúng góc cũ');
});

check('Rotate: góc cụ thể cho mọi cấu kiện cùng góc; Random cho góc khác nhau nhưng không quá góc đó, ổn định theo id', () => {
  const fixed = seg({ template: 'drop', rotate: true, rotateAngle: 90 });
  [1, 2, 3, 'a'].forEach((id) => assert.ok(near(S.rotationFor(fixed, 0, id), Math.PI / 2), 'id ' + id));
  assert.ok(near(S.rotationFor(fixed, 1, 1), 0), 'về 0 ở chỗ lắp');
  const rnd = seg({ template: 'drop', rotate: true, rotateAngle: 120, rotateRandom: true });
  const values = [1, 2, 3, 4, 5, 6, 7, 8].map((id) => S.rotationFor(rnd, 0, id));
  assert.ok(new Set(values.map((v) => v.toFixed(4))).size > 4, 'phải khác nhau');
  values.forEach((v) => assert.ok(Math.abs(v) <= 2 * Math.PI / 3 + 1e-9 && Math.abs(v) >= Math.PI / 6 - 1e-9, 'trong khoảng ' + v));
  assert.strictEqual(S.rotationFor(rnd, 0, 3), S.rotationFor(rnd, 0, 3));
  assert.strictEqual(S.rotationFor(seg({ template: 'drop', rotate: false, rotateAngle: 90 }), 0, 1), 0, 'tắt Rotate thì không xoay');
});

check('timeline: setMotion nhận trục, góc, Random; giá trị sai bị từ chối', () => {
  const segs = base();
  const r = T.setMotion(segs, 's1', { rotate: true, rotateAxis: 'x', rotateAngle: 45, rotateRandom: true });
  assert.ok(r.ok, r.reason);
  const a = T.find(r.segments, 's1');
  assert.deepStrictEqual([a.rotateAxis, a.rotateAngle, a.rotateRandom], ['x', 45, true]);
  const back = T.setMotion(r.segments, 's1', { rotateAngle: null });
  assert.ok(back.ok && T.find(back.segments, 's1').rotateAngle === null, 'null = tự động');
  [{ rotateAxis: 'w' }, { rotateAxis: 1 }, { rotateAngle: 0 }, { rotateAngle: 361 }, { rotateAngle: 'abc' }, { rotateAngle: NaN }, { rotateRandom: 1 }]
    .forEach((patch) => assert.strictEqual(T.setMotion(segs, 's1', patch).ok, false, JSON.stringify(patch)));
});

check('Mở cánh: mẫu door_open / door_close là cặp đảo, không dời chỗ; mặc định bản lề trái, 90 độ, mở ra ngoài', () => {
  assert.strictEqual(S.TEMPLATES.door_open.dir, 'hinge');
  assert.strictEqual(S.TEMPLATES.door_open.out, true);
  assert.strictEqual(S.TEMPLATES.door_close.out, false);
  assert.strictEqual(S.reversedTemplate('door_open'), 'door_close');
  assert.strictEqual(S.reversedTemplate('door_close'), 'door_open');
  const d = S.normalize({ members: [1], template: 'door_open' });
  assert.deepStrictEqual([d.hinge, d.openAngle, d.openFlip], ['left', 90, false]);
  const bad = S.normalize({ members: [1], hinge: 'giữa', openAngle: 500, openFlip: 1 });
  assert.deepStrictEqual([bad.hinge, bad.openAngle, bad.openFlip], ['left', 90, false]);
  const ok = S.normalize({ members: [1], hinge: 'bottom', openAngle: 110, openFlip: true });
  assert.deepStrictEqual([ok.hinge, ok.openAngle, ok.openFlip], ['bottom', 110, true]);
});

check('Mở cánh: tiến độ 0 là đóng, hệ số mở tăng dần tới 1; Đóng cánh ngược lại; Rotate / Bounce không cộng thêm', () => {
  const open = seg({ template: 'door_open', rotate: true, bounce: true, members: [1], start: 0, duration: 2, interval: 0 });
  assert.strictEqual(S.offsetFactor(open, 0), 0);
  assert.strictEqual(S.offsetFactor(open, 1), 1);
  const close = seg({ template: 'door_close', members: [1], start: 0, duration: 2, interval: 0 });
  assert.strictEqual(S.offsetFactor(close, 0), 1);
  assert.strictEqual(S.offsetFactor(close, 1), 0);
  assert.strictEqual(S.rotationFor(open, 0.5, 1), 0, 'Rotate bị bỏ qua với Mở cánh');
  assert.strictEqual(S.bounceScale(open, 2.1, 2), 1);
});

check('timeline: đổi sang Mở cánh thì cánh hiện cả trước và sau; setMotion nhận bản lề, góc mở, mở vào trong, giá trị sai bị từ chối', () => {
  const segs = base();
  const r = T.setTemplate(segs, 's1', 'door_open');
  assert.ok(r.ok, r.reason);
  const a = T.find(r.segments, 's1');
  assert.deepStrictEqual([a.template, a.visibility.beforeStart, a.visibility.afterEnd], ['door_open', true, true]);
  const m = T.setMotion(r.segments, 's1', { hinge: 'right', openAngle: 110, openFlip: true });
  assert.ok(m.ok, m.reason);
  const b = T.find(m.segments, 's1');
  assert.deepStrictEqual([b.hinge, b.openAngle, b.openFlip], ['right', 110, true]);
  [{ hinge: 'x' }, { hinge: null }, { openAngle: 0 }, { openAngle: 181 }, { openAngle: '90' }, { openAngle: NaN }, { openFlip: 'có' }]
    .forEach((patch) => assert.strictEqual(T.setMotion(segs, 's1', patch).ok, false, JSON.stringify(patch)));
});

// ---- Chọn nhiều segment, thả bước vào timeline, đồng bộ từ thứ tự lắp ----
const many = () => {
  // làn 0: a (0-3), b (4-7); làn 1: c (1-4); làn 3: d (2-5). Một segment ngoài nhóm: e (làn 0, 10-13)
  let segs = [];
  let r;
  [['a', [1], 0, 0], ['b', [2], 4, 0], ['c', [3], 1, 1], ['d', [4], 2, 3], ['e', [5], 10, 0]].forEach(([name, members, start, lane]) => {
    r = T.add(segs, members, start, lane);
    segs = T.rename(r.segments, r.id, name).segments;
  });
  return segs;
};
const idOf = (segs, name) => segs.find((x) => x.name === name).id;
const ids = (segs, ...names) => names.map((n) => idOf(segs, n));

check('chọn nhiều: dời cả nhóm giữ nguyên khoảng cách và làn tương đối', () => {
  const segs = many();
  const sel = ids(segs, 'a', 'c', 'd');
  const r = T.moveMany(segs, sel, 5.5, 1);
  assert.ok(r.ok, r.reason);
  const at = (n) => T.find(r.segments, idOf(segs, n));
  assert.deepStrictEqual([at('a').start, at('a').lane], [5.5, 1]);
  assert.deepStrictEqual([at('c').start, at('c').lane], [6.5, 2]);
  assert.deepStrictEqual([at('d').start, at('d').lane], [7.5, 4]);
  assert.deepStrictEqual([at('b').start, at('b').lane, at('e').start], [4, 0, 10], 'segment ngoài nhóm không được đổi');
});

check('chọn nhiều: dời không đi quá mép trái hoặc làn đầu (giữ nhóm nguyên hình, không bóp méo)', () => {
  const segs = many();
  let r = T.moveMany(segs, ids(segs, 'c', 'd'), -9, 0); // mép trái: c về 0, d giữ cách c +1 giây
  assert.ok(r.ok, r.reason);
  const at = (list, n) => T.find(list, idOf(segs, n));
  assert.deepStrictEqual([at(r.segments, 'c').start, at(r.segments, 'c').lane, at(r.segments, 'd').start, at(r.segments, 'd').lane], [0, 1, 1, 3]);
  r = T.moveMany(segs, ids(segs, 'c', 'd'), 20, -9);    // làn đầu: c về làn 0, d giữ cách c +2 làn
  assert.ok(r.ok, r.reason);
  assert.deepStrictEqual([at(r.segments, 'c').start, at(r.segments, 'c').lane, at(r.segments, 'd').start, at(r.segments, 'd').lane], [21, 0, 22, 2]);
});

check('chọn nhiều: dời vào chỗ trùng segment ngoài nhóm thì từ chối cả nhóm, không đổi gì', () => {
  const segs = many();
  const before = JSON.stringify(segs);
  const r = T.moveMany(segs, ids(segs, 'c', 'd'), 3.5, -1); // c lên làn 0 vào 4,5 đến 7,5: đè b (4 đến 7)
  assert.strictEqual(r.ok, false);
  assert.strictEqual(JSON.stringify(segs), before);
});

check('chọn nhiều: các segment trong nhóm không bị coi là trùng nhau khi cùng dời (kể cả nhóm nằm đúng chỗ của nhau)', () => {
  const segs = many();
  const r = T.moveMany(segs, ids(segs, 'a', 'b'), 3, 0); // a 3 đến 6, b 7 đến 10: b vào chỗ gần e (10) nhưng không trùng
  assert.ok(r.ok, r.reason);
});

check('chọn nhiều: xóa cả nhóm, id lạ bị từ chối, danh sách rỗng bị từ chối', () => {
  const segs = many();
  const r = T.removeMany(segs, ids(segs, 'a', 'b'));
  assert.deepStrictEqual(r.segments.map((x) => x.name).sort(), ['c', 'd', 'e']);
  assert.strictEqual(T.removeMany(segs, ['khong-co']).ok, false);
  assert.strictEqual(T.removeMany(segs, []).ok, false);
});

check('chọn nhiều: nhân bản nhóm đặt cả nhóm sau cùng của các làn liên quan, giữ khoảng cách tương đối, không chồng, trả về id mới', () => {
  const segs = many();
  const r = T.duplicateMany(segs, ids(segs, 'a', 'c'));
  assert.ok(r.ok, r.reason);
  assert.strictEqual(r.segments.length, segs.length + 2);
  assert.strictEqual(r.ids.length, 2);
  const [na, nc] = r.ids.map((id) => T.find(r.segments, id));
  assert.strictEqual(na.lane, 0);
  assert.strictEqual(nc.lane, 1);
  assert.ok(na.start >= 13 - 1e-9, 'a (làn 0) phải nằm sau segment cuối của làn 0 (e kết thúc ở 13): ' + na.start);
  assert.ok(Math.abs((nc.start - na.start) - (1 - 0)) < 1e-9, 'khoảng cách c - a giữ nguyên 1 giây');
  assert.ok(na.name.endsWith('(2)'));
  r.segments.forEach((x, i) => r.segments.slice(i + 1).forEach((y) => { if (x.lane === y.lane) assert.ok(x.start + x.duration <= y.start + 1e-9 || y.start + y.duration <= x.start + 1e-9, 'chồng: ' + x.name + ' ' + y.name); }));
  assert.ok(new Set(r.segments.map((x) => x.id)).size === r.segments.length, 'id trùng');
});

check('chọn nhiều: sao chép nhóm rồi dán ở thời điểm và làn khác giữ hình dạng nhóm; cắt thì xóa gốc; dán chỗ trùng bị từ chối', () => {
  const segs = many();
  const copied = T.copyMany(segs, ids(segs, 'c', 'd'));
  assert.ok(copied.ok);
  assert.strictEqual(copied.segments, segs, 'sao chép không đổi danh sách');
  const pasted = T.pasteMany(segs, copied.clipboard, 20, 5);
  assert.ok(pasted.ok, pasted.reason);
  assert.strictEqual(pasted.ids.length, 2);
  const [p1, p2] = pasted.ids.map((id) => T.find(pasted.segments, id));
  assert.deepStrictEqual([p1.start, p1.lane, p2.start, p2.lane], [20, 5, 21, 7]);
  assert.strictEqual(T.pasteMany(segs, copied.clipboard, 3.5, 0).ok, false, 'dán đè b / làn 0');
  const cut = T.cutMany(segs, ids(segs, 'c', 'd'));
  assert.strictEqual(cut.segments.length, segs.length - 2);
  assert.strictEqual(cut.clipboard.length, 2);
  assert.strictEqual(T.pasteSpot(segs, copied.clipboard, 0) >= 0, true);
});

check('chọn nhiều: vị trí dán gợi ý (pasteSpot) nằm sau mọi segment của các làn mà nhóm sẽ phủ lên, nên dán không bao giờ trùng', () => {
  const segs = many();
  const group = T.copyMany(segs, ids(segs, 'a', 'c')).clipboard;
  for (let lane = 0; lane < 4; lane++) {
    const start = T.pasteSpot(segs, group, lane);
    const r = T.pasteMany(segs, group, start, lane);
    assert.ok(r.ok, 'làn ' + lane + ': ' + r.reason);
  }
});

check('chọn nhiều: đổi mẫu chuyển động và thuộc tính hàng loạt áp dụng cho mọi segment chọn; giá trị sai từ chối cả lô không đổi gì', () => {
  const segs = many();
  const sel = ids(segs, 'a', 'b', 'c');
  let r = T.setTemplateMany(segs, sel, 'drop');
  assert.ok(r.ok);
  assert.deepStrictEqual(sel.map((id) => T.find(r.segments, id).template), ['drop', 'drop', 'drop']);
  assert.strictEqual(T.find(r.segments, idOf(segs, 'd')).template, 'part', 'segment ngoài nhóm giữ nguyên');
  r = T.setMotionMany(segs, sel, { easing: 'linear', rotate: true, interval: 0.25 });
  assert.ok(r.ok);
  sel.forEach((id) => { const x = T.find(r.segments, id); assert.deepStrictEqual([x.easing, x.rotate, x.interval], ['linear', true, 0.25]); });
  const before = JSON.stringify(segs);
  assert.strictEqual(T.setMotionMany(segs, sel, { interval: 7 }).ok, false);
  assert.strictEqual(T.setTemplateMany(segs, sel, 'bay-linh-tinh').ok, false);
  assert.strictEqual(JSON.stringify(segs), before);
});

check('chọn nhiều: tìm segment trong khung quét theo thời gian và làn (giao nhau là chọn, chạm mép thì không)', () => {
  const segs = many();
  const pick = (t0, t1, l0, l1) => T.inRect(segs, t0, t1, l0, l1).map((id) => T.find(segs, id).name).sort().join('');
  assert.strictEqual(pick(0, 20, 0, 5), 'abcde');
  assert.strictEqual(pick(2, 3, 0, 1), 'ac');       // a (0-3) và c (1-4) giao 2..3; b bắt đầu ở 4
  assert.strictEqual(pick(3, 4, 0, 0), '', 'chạm mép: a kết thúc đúng 3, b bắt đầu đúng 4');
  assert.strictEqual(pick(2.5, 6, 3, 3), 'd');
  assert.strictEqual(pick(2.5, 6, 2, 2), '', 'làn 2 trống');
  assert.strictEqual(pick(6, 2, 1, 0), pick(2, 6, 0, 1), 'khung quét kéo ngược vẫn đúng');
});

// ---- Thả bước vào timeline ----
check('thả bước: tạo một segment chứa cả bước, đúng thời điểm và làn, gắn dấu bước và tên "Bước N"', () => {
  const segs = many();
  const r = T.addStep(segs, [10, 11, 12], 6, 2, 3);
  assert.ok(r.ok, r.reason);
  const x = T.find(r.segments, r.id);
  assert.deepStrictEqual([x.members, x.start, x.lane, x.step, x.name], [[10, 11, 12], 6, 2, 3, 'Bước 3']);
  assert.strictEqual(r.lane, 2);
});

check('thả bước: chỗ thả đã bị segment khác chiếm thì tự sang làn trống gần nhất, không bao giờ từ chối', () => {
  const segs = many();
  const r = T.addStep(segs, [10], 4.5, 0, 1); // làn 0 có b (4 đến 7): phải dời xuống làn khác
  assert.ok(r.ok, r.reason);
  assert.notStrictEqual(r.lane, 0);
  const x = T.find(r.segments, r.id);
  assert.strictEqual(x.start, 4.5);
  assert.ok(T.fits(segs, '', 4.5, x.duration, r.lane));
});

check('thả bước: thả ở thời điểm âm thì về 0; làn âm thì về làn 0', () => {
  const r = T.addStep([], [1], -3, -2, 1);
  const x = T.find(r.segments, r.id);
  assert.deepStrictEqual([x.start, x.lane], [0, 0]);
});

check('bước: segment tạo từ bước nhớ số bước (dữ liệu cũ không có thì null); số bước lạ bị chuẩn hóa về null', () => {
  assert.strictEqual(S.normalize({ members: [1] }).step, null);
  assert.strictEqual(S.normalize({ members: [1], step: 4 }).step, 4);
  [0, -1, 2.5, 'x', NaN].forEach((bad) => assert.strictEqual(S.normalize({ members: [1], step: bad }).step, null, String(bad)));
  assert.deepStrictEqual(S.fromLegacySteps([[1], [2]], { fly: 1, stagger: 1 }).map((x) => x.step), [1, 2], 'bước cũ chuyển thành segment cũng nhớ số bước');
});

// ---- Lệch giữa timeline và thứ tự lắp ----
check('lệch thứ tự: segment khớp thứ tự thì không báo; khác cấu kiện thì báo "differs"; bước không còn thì báo "gone"; segment tự tạo (không có dấu bước) không bao giờ bị báo', () => {
  let segs = [];
  let r = T.addStep(segs, [1, 2], 0, 0, 1); segs = r.segments;
  r = T.addStep(segs, [3], 4, 0, 2); segs = r.segments;
  r = T.addStep(segs, [9], 8, 0, 5); segs = r.segments;
  r = T.add(segs, [7], 12, 0); segs = r.segments;                    // tự tạo, không dấu bước
  const steps = [[2, 1], [3, 4]];                                    // bước 1 khớp (khác thứ tự liệt kê), bước 2 thêm cấu kiện 4, bước 5 không còn
  const st = T.stepStatus(segs, steps);
  assert.deepStrictEqual(st.mismatched.map((x) => [x.step, x.reason]).sort(), [[2, 'differs'], [5, 'gone']]);
  assert.deepStrictEqual(st.missingSteps, [], 'bước 1 và 2 đã có segment');
  assert.deepStrictEqual(T.stepStatus(segs, [[2, 1], [3, 4], [8]]).missingSteps, [3], 'bước 3 chưa có segment nào');
  assert.deepStrictEqual(T.stepStatus(segs, [[1, 2], [3]]).mismatched.map((x) => x.step), [5]);
});

check('lệch thứ tự: cấu kiện ngoài phạm vi ("g...") trong segment không bị tính là khác', () => {
  let r = T.addStep([], [1, 'g500-501'], 0, 0, 1);
  assert.strictEqual(T.stepStatus(r.segments, [[1]]).mismatched.length, 0);
});

check('cập nhật từ thứ tự: segment có dấu bước lấy lại đúng cấu kiện của bước đó (giữ mục ngoài phạm vi, thời gian, làn, mẫu chuyển động); bước không còn thì không đụng; segment tự tạo không đổi', () => {
  let segs = [];
  let r = T.addStep(segs, [1, 'g500'], 0, 0, 1); segs = r.segments;
  const id1 = r.id;
  segs = T.setTemplate(segs, id1, 'drop').segments;
  r = T.addStep(segs, [9], 6, 0, 5); segs = r.segments;
  const id5 = r.id;
  r = T.add(segs, [7], 12, 0); segs = r.segments;
  const idManual = r.id;
  const out = T.syncSteps(segs, [[1, 2, 3]]);
  const s1 = T.find(out.segments, id1);
  assert.deepStrictEqual(s1.members.filter((m) => typeof m === 'number').sort(), [1, 2, 3]);
  assert.ok(s1.members.includes('g500'));
  assert.deepStrictEqual([s1.start, s1.lane, s1.template], [0, 0, 'drop']);
  assert.deepStrictEqual(T.find(out.segments, id5).members, [9], 'bước 5 không còn: giữ nguyên');
  assert.deepStrictEqual(T.find(out.segments, idManual).members, [7]);
  assert.deepStrictEqual([out.updated, out.gone], [1, 1]);
  assert.strictEqual(T.syncSteps(out.segments, [[1, 2, 3]]).updated, 0, 'chạy lại không còn gì để cập nhật');
});

check('Bay vào / Bay ra (Fly in / out của D5): mẫu hướng tự chọn, flyDir mặc định trái, giá trị lạ về trái; setMotion từ chối hướng sai', () => {
  assert.deepStrictEqual([S.TEMPLATES.fly_to.dir, S.TEMPLATES.fly_to.out, S.TEMPLATES.fly_to_out.out], ['pick', false, true]);
  assert.deepStrictEqual(S.FLY_DIRS, ['up', 'down', 'left', 'right', 'front', 'back']);
  assert.strictEqual(seg({ template: 'fly_to' }).flyDir, 'left');
  assert.strictEqual(seg({ template: 'fly_to', flyDir: 'xx' }).flyDir, 'left');
  assert.strictEqual(seg({ template: 'fly_to', flyDir: 'up' }).flyDir, 'up');
  let r = T.add([], [1, 2], 0, 0);
  r = T.setTemplate(r.segments, r.segments[0].id, 'fly_to');
  const id = r.segments[0].id;
  assert.strictEqual(T.setMotion(r.segments, id, { flyDir: 'front' }).segments[0].flyDir, 'front');
  assert.strictEqual(T.setMotion(r.segments, id, { flyDir: 'nghieng' }).ok, false);
  assert.strictEqual(T.setTemplate(r.segments, id, 'fly_to_out').segments[0].visibility.beforeStart, true, 'Bay ra hiện sẵn trước khi bắt đầu');
});

check('tên segment theo mẫu (như D5): tên mặc định đổi theo mẫu, tên tự đặt giữ nguyên, Tháo dỡ đổi theo mẫu đối ngược', () => {
  let r = T.add([], [1], 0, 0);
  const id = r.segments[0].id;
  assert.ok(/^Segment/.test(r.segments[0].name));
  r = T.setTemplate(r.segments, id, 'drop');
  assert.strictEqual(r.segments[0].name, 'Rơi xuống');
  r = T.setTemplate(r.segments, id, 'fly_in');
  assert.strictEqual(r.segments[0].name, 'Gom vào');
  r = T.disassembleMany(r.segments, [id]);
  assert.strictEqual(r.segments[0].name, 'Nổ ra');
  r = T.rename(r.segments, id, 'Lắp hông');
  r = T.setTemplate(r.segments, id, 'pop_in');
  assert.strictEqual(r.segments[0].name, 'Lắp hông');
  Object.keys(S.TEMPLATES).forEach((key) => assert.ok(S.TEMPLATE_NAMES[key], 'mẫu ' + key + ' phải có tên'));
});

check('Nảy khi chạm (land): bật ở mẫu đi vào có bay thì tiến độ chạm 1 rồi bật lên, kết thúc đúng chỗ lắp; mẫu rời đi, Pop, Mở cánh không nảy', () => {
  assert.strictEqual(S.normalize({ members: [1] }).land, false);
  assert.strictEqual(S.normalize({ members: [1], land: 'có' }).land, false);
  const on = seg({ template: 'drop', land: true, interval: 1, members: [1], start: 0, duration: 4, easing: 'linear' });
  assert.ok(S.landsWithBounce(on));
  ['ascend', 'pop_in', 'door_open'].forEach((t) => assert.ok(!S.landsWithBounce(seg({ template: t, land: true })), t));
  assert.ok(!S.landsWithBounce(seg({ template: 'drop' })));
  const p = (t) => S.evaluate(on, t, {})[1].progress;
  assert.strictEqual(p(0), 0);
  assert.ok(near(p(4), 1), 'cuối phải ở chỗ lắp');
  assert.ok(near(p(4 / 2.75), 1), 'chạm lần đầu ở 1/2,75');
  assert.ok(p(4 * 1.5 / 2.75) < 0.8, 'phải bật lên sau lần chạm đầu: ' + p(4 * 1.5 / 2.75));
  for (let t = 0; t <= 4; t += 0.05) assert.ok(p(t) <= 1 + 1e-9, 'không xuyên qua chỗ lắp');
  let r = T.setMotion([on], 's', { land: false });
  assert.ok(r.ok && r.segments[0].land === false);
  assert.ok(!T.setMotion([on], 's', { land: 1 }).ok);
});

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
if (failed) process.exit(1);
console.log('TẤT CẢ ĐẠT (' + passed + ')');
