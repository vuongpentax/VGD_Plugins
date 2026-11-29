// Kiểm thử mô hình segment và bộ tính toán chuyển động (runtime/vgd_diagram/segments.js). Không cần trình duyệt.
// Chạy: node dev/test_anim.cjs (từ thư mục plugin).
'use strict';
const assert = require('assert');
const S = require('../runtime/vgd_diagram/segments.js');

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

console.log('\n' + passed + ' đạt, ' + failed + ' lỗi');
if (failed) process.exit(1);
console.log('TẤT CẢ ĐẠT (' + passed + ')');
