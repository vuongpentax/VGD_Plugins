// Thao tác trên danh sách segment của timeline (thuần: không DOM, không SketchUp). Mỗi thao tác trả về danh sách MỚI,
// không sửa mảng cũ, nên Hoàn tác chỉ cần giữ lại các bản cũ. Kiểm thử: node dev/test_anim.cjs.
(function (root, factory) {
  var isNode = typeof module === 'object' && module.exports;
  var api = factory(isNode ? require('./segments.js') : root.VGDSegments);
  if (isNode) module.exports = api;
  else root.VGDTimeline = api;
})(typeof self !== 'undefined' ? self : this, function (S) {
  'use strict';

  var EPS = 1e-9;
  var DEFAULT_DURATION = 3;
  var MIN_DURATION = 0.2; // như segments.js
  var NAME_LIMIT = 60;
  var MAX_DISTANCE = 1000000;   // mm; chặn số nhập nhầm quá lớn

  function round(value) {
    return Math.round(value * 100) / 100; // 0,01 giây
  }

  function find(segments, id) {
    for (var i = 0; i < segments.length; i += 1) if (segments[i].id === id) return segments[i];
    return null;
  }

  function nextId(segments) {
    var max = 0;
    segments.forEach(function (seg) {
      var match = /^s(\d+)$/.exec(seg.id);
      if (match) max = Math.max(max, Number(match[1]));
    });
    return 's' + (max + 1);
  }

  // Trên cùng một làn, hai segment không được chồng lên nhau (làn khác thì được).
  function fits(segments, id, start, duration, lane) {
    var end = start + duration;
    return segments.every(function (seg) {
      if (seg.id === id || seg.lane !== lane) return true;
      return seg.start + seg.duration <= start + EPS || seg.start >= end - EPS;
    });
  }

  function laneEnd(segments, lane) {
    return segments.reduce(function (end, seg) {
      return seg.lane === lane ? Math.max(end, seg.start + seg.duration) : end;
    }, 0);
  }

  function refused(message) {
    return { ok: false, reason: message, segments: null };
  }

  // Thêm segment mới với các cấu kiện cho trước. Trả về {ok, segments, id}.
  function add(segments, members, start, lane) {
    var id = nextId(segments);
    var duration = DEFAULT_DURATION;
    var at = Math.max(0, round(start));
    if (!fits(segments, id, at, duration, lane)) return refused('Làn này đã có segment ở khoảng thời gian đó.');
    var seg = S.normalize({
      id: id,
      name: 'Segment ' + (segments.length + 1),
      start: at,
      duration: duration,
      members: members,
      lane: lane
    });
    return { ok: true, segments: segments.concat([seg]), id: id, reason: '' };
  }

  // Dời segment (thời điểm và làn). Không đưa vào chỗ chồng lên segment khác trên cùng làn.
  function move(segments, id, start, lane) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    var at = Math.max(0, round(start));
    if (!fits(segments, id, at, seg.duration, lane)) return refused('Chỗ này trùng với segment khác trên làn.');
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { start: at, lane: lane })) : s;
    }) };
  }

  // Đổi thời lượng (kéo mép phải). Không kéo dài vào segment khác trên cùng làn.
  function resize(segments, id, duration) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    var length = Math.max(MIN_DURATION, round(duration));
    if (!fits(segments, id, seg.start, length, seg.lane)) return refused('Kéo dài sẽ trùng với segment khác trên làn.');
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { duration: length })) : s;
    }) };
  }

  // Đặt thời gian theo giây như D5: thời lượng mỗi cấu kiện và độ trễ giữa hai cấu kiện; đổi cả thời lượng lẫn nhịp của segment.
  // Từ chối khi giá trị sai hoặc tổng mới chạm segment khác trên cùng làn.
  function setTiming(segments, id, each, stagger) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    var perItem = each === '' || each === null ? NaN : Number(each);
    var gap = stagger === '' || stagger === null ? NaN : Number(stagger);
    if (!isFinite(perItem) || perItem <= 0) return refused('Thời lượng mỗi cấu kiện phải lớn hơn 0 giây.');
    if (!isFinite(gap) || gap < 0) return refused('Độ trễ phải là số giây không âm.');
    if (gap > perItem + 1e-9) return refused('Độ trễ không được lớn hơn thời lượng mỗi cấu kiện (muốn nối tiếp thì đặt độ trễ bằng thời lượng).');
    var timing = S.timingFor(seg.members.length, perItem, gap, seg.interval);
    if (!timing) return refused('Tổng thời lượng của segment phải từ ' + MIN_DURATION + ' giây trở lên.');
    if (!fits(segments, id, seg.start, timing.duration, seg.lane)) return refused('Thời lượng mới sẽ trùng với segment khác trên làn.');
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { duration: timing.duration, interval: timing.interval })) : s;
    }) };
  }

  // Đổi tên. Tên trống thì giữ tên cũ.
  function rename(segments, id, name) {
    var seg = find(segments, id);
    var text = String(name === undefined || name === null ? '' : name).trim().slice(0, NAME_LIMIT);
    if (!seg) return refused('Không tìm thấy segment.');
    if (!text) return { ok: false, reason: 'Tên không được để trống.', segments: segments };
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { name: text })) : s;
    }) };
  }

  // Đổi mẫu chuyển động. Mẫu rời đi (Ascend, Descend, Fly out) bắt đầu từ chỗ lắp nên hiện sẵn trước khi bắt đầu; mẫu đi vào thì ẩn trước khi bắt đầu (như D5).
  function setTemplate(segments, id, template) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    if (!Object.prototype.hasOwnProperty.call(S.TEMPLATES, template)) return refused('Mẫu chuyển động không có trong danh sách.');
    var out = S.TEMPLATES[template].out;
    var hinge = S.TEMPLATES[template].dir === 'hinge'; // cánh cửa luôn hiện cả trước và sau khi chuyển động
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { template: template, name: S.autoName(s, template), visibility: { beforeStart: out || hinge, afterEnd: hinge ? true : s.visibility.afterEnd } })) : s;
    }) };
  }

  // Đổi nhịp, easing, cách sắp xếp, đảo chiều, khoảng cách bay (mm, null = tự tính), ẩn / hiện trước và sau.
  // patch chỉ chứa các trường cần đổi: {interval, easing, sort, reverse, distance, beforeStart, afterEnd, rotate, rotateAxis, rotateAngle (độ, null = tự động), rotateRandom, bounce, land}.
  // Giá trị sai bị từ chối (không âm thầm đưa về mặc định như normalize), để giao diện báo được.
  function setMotion(segments, id, patch) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    var next = {};
    if ('interval' in patch) {
      var interval = Number(patch.interval);
      if (patch.interval === '' || patch.interval === null || !isFinite(interval) || interval < 0 || interval > 1) return refused('Nhịp phải từ 0 đến 1.');
      next.interval = Math.round(interval * 100) / 100;
    }
    if ('easing' in patch) {
      if (S.EASINGS.indexOf(patch.easing) === -1) return refused('Kiểu easing không có trong danh sách.');
      next.easing = patch.easing;
    }
    if ('sort' in patch) {
      if (S.SORTS.indexOf(patch.sort) === -1) return refused('Cách sắp xếp không có trong danh sách.');
      next.sort = patch.sort;
    }
    if ('distance' in patch) {
      var distance = patch.distance === null ? null : Number(patch.distance);
      if (distance !== null && (patch.distance === '' || !isFinite(distance) || distance <= 0 || distance > MAX_DISTANCE)) return refused('Khoảng cách phải lớn hơn 0 và không quá 1.000.000 mm.');
      next.distance = distance;
    }
    var visibility = {};
    ['beforeStart', 'afterEnd'].forEach(function (key) {
      if (key in patch) visibility[key] = patch[key];
    });
    var visibilityKeys = Object.keys(visibility);
    if (visibilityKeys.some(function (key) { return typeof visibility[key] !== 'boolean'; })) return refused('Hiện hoặc ẩn phải là bật hoặc tắt.');
    if (visibilityKeys.length) next.visibility = Object.assign({}, seg.visibility, visibility);
    if ('reverse' in patch) {
      if (typeof patch.reverse !== 'boolean') return refused('Đảo chiều phải là bật hoặc tắt.');
      next.reverse = patch.reverse;
    }
    var flags = ['rotate', 'bounce', 'land'];
    for (var f = 0; f < flags.length; f++) {
      if (flags[f] in patch) {
        if (typeof patch[flags[f]] !== 'boolean') return refused('Rotate và Bounce phải là bật hoặc tắt.');
        next[flags[f]] = patch[flags[f]];
      }
    }
    if ('rotateAxis' in patch) {
      if (S.ROTATE_AXES.indexOf(patch.rotateAxis) === -1) return refused('Trục xoay phải là x, y hoặc z.');
      next.rotateAxis = patch.rotateAxis;
    }
    if ('rotateAngle' in patch) {
      var angle = patch.rotateAngle;
      if (angle !== null && !(typeof angle === 'number' && isFinite(angle) && angle >= 1 && angle <= 360)) return refused('Góc xoay phải từ 1 đến 360 độ (hoặc để tự động).');
      next.rotateAngle = angle;
    }
    if ('hinge' in patch) {
      if (S.HINGES.indexOf(patch.hinge) === -1) return refused('Cạnh bản lề phải là trái, phải, trên hoặc dưới.');
      next.hinge = patch.hinge;
    }
    if ('openAngle' in patch) {
      var open = patch.openAngle;
      if (!(typeof open === 'number' && isFinite(open) && open >= S.DOOR_ANGLE_MIN && open <= S.DOOR_ANGLE_MAX)) return refused('Góc mở phải từ ' + S.DOOR_ANGLE_MIN + ' đến ' + S.DOOR_ANGLE_MAX + ' độ.');
      next.openAngle = open;
    }
    if ('openFlip' in patch) {
      if (typeof patch.openFlip !== 'boolean') return refused('Mở vào trong phải là bật hoặc tắt.');
      next.openFlip = patch.openFlip;
    }
    if ('flyDir' in patch) {
      if (S.FLY_DIRS.indexOf(patch.flyDir) === -1) return refused('Hướng bay phải là trên, dưới, trái, phải, trước hoặc sau.');
      next.flyDir = patch.flyDir;
    }
    if ('rotateRandom' in patch) {
      if (typeof patch.rotateRandom !== 'boolean') return refused('Ngẫu nhiên phải là bật hoặc tắt.');
      next.rotateRandom = patch.rotateRandom;
    }
    return { ok: true, reason: '', segments: segments.map(function (s2) {
      return s2.id === id ? S.normalize(Object.assign({}, s2, next)) : s2;
    }) };
  }

  // Đặt lại danh sách cấu kiện của segment (một cấu kiện có thể nằm trong nhiều segment).
  function setMembers(segments, id, members) {
    if (!find(segments, id)) return refused('Không tìm thấy segment.');
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { members: members })) : s;
    }) };
  }

  // Xóa segment.
  function remove(segments, id) {
    if (!find(segments, id)) return refused('Không tìm thấy segment.');
    return { ok: true, reason: '', segments: segments.filter(function (s) { return s.id !== id; }) };
  }

  // Nhân bản: bản sao đặt ngay sau các segment đang có trên cùng làn (không chồng lên).
  function duplicate(segments, id) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    var newId = nextId(segments);
    var copy = S.normalize(Object.assign({}, seg, { id: newId, name: seg.name + ' (2)', start: laneEnd(segments, seg.lane) }));
    return { ok: true, reason: '', id: newId, segments: segments.concat([copy]) };
  }

  // Sao chép vào bộ nhớ tạm (không đổi danh sách).
  function copy(segments, id) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    return { ok: true, reason: '', clipboard: S.normalize(Object.assign({}, seg, { id: '' })), segments: segments };
  }

  // Cắt: đưa segment vào bộ nhớ tạm rồi xóa khỏi danh sách.
  function cut(segments, id) {
    var result = copy(segments, id);
    if (!result.ok) return result;
    return { ok: true, reason: '', clipboard: result.clipboard, segments: segments.filter(function (s) { return s.id !== id; }) };
  }

  // Dán bộ nhớ tạm tại thời điểm và làn đã chọn (nếu chồng lên thì từ chối).
  function paste(segments, clipboard, start, lane) {
    if (!clipboard) return refused('Chưa có gì để dán.');
    var id = nextId(segments);
    var at = Math.max(0, round(start));
    if (!fits(segments, id, at, clipboard.duration, lane)) return refused('Chỗ dán trùng với segment khác trên làn.');
    var seg = S.normalize(Object.assign({}, clipboard, { id: id, start: at, lane: lane }));
    return { ok: true, reason: '', id: id, segments: segments.concat([seg]) };
  }

  // ---- Chọn nhiều segment ----
  // Mọi hàm *Many nhận danh sách id; một id lạ hoặc danh sách rỗng thì từ chối cả lô, không đổi gì.

  function pick(segments, ids) {
    if (!Array.isArray(ids) || ids.length === 0) return null;
    var picked = [];
    for (var i = 0; i < ids.length; i += 1) {
      var seg = find(segments, ids[i]);
      if (!seg) return null;
      if (picked.indexOf(seg) === -1) picked.push(seg);
    }
    return picked;
  }

  // Dời cả nhóm cùng một khoảng (giây, làn). Nhóm không đi quá mép trái hoặc làn đầu (giữ nguyên hình); chỉ so trùng với segment ngoài nhóm.
  function moveMany(segments, ids, deltaStart, deltaLane) {
    var picked = pick(segments, ids);
    if (!picked) return refused('Không tìm thấy segment đã chọn.');
    var minStart = Math.min.apply(null, picked.map(function (s) { return s.start; }));
    var minLane = Math.min.apply(null, picked.map(function (s) { return s.lane; }));
    var dt = Math.max(-minStart, round(deltaStart));
    var dl = Math.max(-minLane, Math.round(deltaLane));
    var chosen = picked.map(function (s) { return s.id; });
    var others = segments.filter(function (s) { return chosen.indexOf(s.id) === -1; });
    var moved = picked.map(function (s) {
      return S.normalize(Object.assign({}, s, { start: Math.max(0, round(s.start + dt)), lane: s.lane + dl }));
    });
    var clash = moved.some(function (m) { return !fits(others, m.id, m.start, m.duration, m.lane); });
    if (clash) return refused('Chỗ này trùng với segment khác trên làn.');
    return { ok: true, reason: '', segments: segments.map(function (s) {
      var i = chosen.indexOf(s.id);
      return i === -1 ? s : moved[i];
    }) };
  }

  function removeMany(segments, ids) {
    var picked = pick(segments, ids);
    if (!picked) return refused('Không tìm thấy segment đã chọn.');
    return { ok: true, reason: '', segments: segments.filter(function (s) { return picked.indexOf(s) === -1; }) };
  }

  // Nhân bản cả nhóm: đặt sau segment cuối của các làn liên quan, giữ khoảng cách tương đối.
  function duplicateMany(segments, ids) {
    var picked = pick(segments, ids);
    if (!picked) return refused('Không tìm thấy segment đã chọn.');
    var shift = 0;
    picked.forEach(function (s) { shift = Math.max(shift, laneEnd(segments, s.lane) - s.start); });
    shift = Math.ceil(shift * 100 - EPS) / 100;
    var list = segments.slice();
    var created = [];
    picked.forEach(function (s) {
      var id = nextId(list);
      list.push(S.normalize(Object.assign({}, s, { id: id, name: s.name + ' (2)', start: round(s.start + shift) })));
      created.push(id);
    });
    return { ok: true, reason: '', segments: list, ids: created };
  }

  function copyMany(segments, ids) {
    var picked = pick(segments, ids);
    if (!picked) return refused('Không tìm thấy segment đã chọn.');
    return { ok: true, reason: '', segments: segments, clipboard: picked.map(function (s) {
      return S.normalize(Object.assign({}, s, { id: '' }));
    }) };
  }

  function cutMany(segments, ids) {
    var result = copyMany(segments, ids);
    if (!result.ok) return result;
    var picked = pick(segments, ids);
    return { ok: true, reason: '', clipboard: result.clipboard, segments: segments.filter(function (s) { return picked.indexOf(s) === -1; }) };
  }

  function clipOrigin(clipboard) {
    return {
      start: Math.min.apply(null, clipboard.map(function (s) { return s.start; })),
      lane: Math.min.apply(null, clipboard.map(function (s) { return s.lane; }))
    };
  }

  // Dán nhóm: segment đầu nhất (sớm nhất, làn trên cùng) của nhóm rơi vào (start, lane), phần còn lại giữ khoảng cách.
  function pasteMany(segments, clipboard, start, lane) {
    if (!Array.isArray(clipboard) || clipboard.length === 0) return refused('Chưa có gì để dán.');
    var origin = clipOrigin(clipboard);
    var list = segments.slice();
    var created = [];
    var at0 = Math.max(0, round(start));
    for (var i = 0; i < clipboard.length; i += 1) {
      var c = clipboard[i];
      var id = nextId(list);
      var s = Math.max(0, round(at0 + c.start - origin.start));
      var l = Math.max(0, Math.round(lane) + c.lane - origin.lane);
      if (!fits(list, id, s, c.duration, l)) return refused('Chỗ dán trùng với segment khác trên làn.');
      list.push(S.normalize(Object.assign({}, c, { id: id, start: s, lane: l })));
      created.push(id);
    }
    return { ok: true, reason: '', segments: list, ids: created };
  }

  // Thời điểm dán gần nhất không trùng ai khi nhóm bắt đầu ở làn `lane`.
  function pasteSpot(segments, clipboard, lane) {
    var origin = clipOrigin(clipboard);
    var spot = 0;
    clipboard.forEach(function (c) {
      var l = Math.max(0, Math.round(lane) + c.lane - origin.lane);
      spot = Math.max(spot, laneEnd(segments, l) - (c.start - origin.start));
    });
    return Math.ceil(spot * 100 - EPS) / 100;
  }

  // Áp một thao tác từng segment lên cả nhóm; một segment bị từ chối thì từ chối cả lô.
  function applyMany(segments, ids, operation) {
    if (!pick(segments, ids)) return refused('Không tìm thấy segment đã chọn.');
    var list = segments;
    for (var i = 0; i < ids.length; i += 1) {
      var result = operation(list, ids[i]);
      if (!result.ok) return refused(result.reason);
      list = result.segments;
    }
    return { ok: true, reason: '', segments: list };
  }

  function setTemplateMany(segments, ids, template) {
    return applyMany(segments, ids, function (list, id) { return setTemplate(list, id, template); });
  }

  // Tháo dỡ: đảo cả quá trình lắp. Mẫu đối ngược (vào <-> ra), đảo thứ tự, easing ê đầu <-> ê cuối, ẩn / hiện trước-sau đổi chỗ.
  // Bấm lần nữa thì trở lại như cũ. Một segment không có mẫu đối ngược thì từ chối cả lô.
  var MIRROR_EASING = { ease_in: 'ease_out', ease_out: 'ease_in' };
  function disassemble(segments, id) {
    var seg = find(segments, id);
    if (!seg) return refused('Không tìm thấy segment.');
    var twin = S.reversedTemplate(seg.template);
    if (!twin) return refused('Mẫu này chưa có bản tháo dỡ.');
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, {
        template: twin,
        name: S.autoName(s, twin),
        reverse: !s.reverse,
        easing: MIRROR_EASING[s.easing] || s.easing,
        visibility: { beforeStart: s.visibility.afterEnd, afterEnd: s.visibility.beforeStart }
      })) : s;
    }) };
  }

  function disassembleMany(segments, ids) {
    return applyMany(segments, ids, disassemble);
  }

  function setMotionMany(segments, ids, patch) {
    return applyMany(segments, ids, function (list, id) { return setMotion(list, id, patch); });
  }

  // Các segment giao với khung quét [t0, t1] giây × [lane0, lane1] làn (chạm mép không tính).
  function inRect(segments, t0, t1, lane0, lane1) {
    var a = Math.min(t0, t1), b = Math.max(t0, t1);
    var l0 = Math.min(lane0, lane1), l1 = Math.max(lane0, lane1);
    return segments.filter(function (s) {
      return s.lane >= l0 && s.lane <= l1 && s.start < b - EPS && s.start + s.duration > a + EPS;
    }).map(function (s) { return s.id; });
  }

  // ---- Thả bước lắp vào timeline ----

  // Tạo một segment chứa cả bước. Chỗ thả đã bị chiếm thì sang làn trống gần nhất (làn lân cận, xa dần); không bao giờ từ chối.
  function addStep(segments, members, start, lane, step) {
    var id = nextId(segments);
    var at = Math.max(0, round(start));
    var want = Math.max(0, Math.floor(lane));
    var chosen = -1;
    for (var d = 0; chosen === -1; d += 1) {
      if (fits(segments, id, at, DEFAULT_DURATION, want + d)) chosen = want + d;
      else if (want - d >= 0 && fits(segments, id, at, DEFAULT_DURATION, want - d)) chosen = want - d;
    }
    var seg = S.normalize({ id: id, name: 'Bước ' + step, start: at, duration: DEFAULT_DURATION, members: members, lane: chosen, step: step });
    return { ok: true, reason: '', segments: segments.concat([seg]), id: id, lane: chosen };
  }

  function sameKeys(a, b) {
    if (a.length !== b.length) return false;
    return a.every(function (key) { return b.indexOf(key) !== -1; });
  }

  function numeric(list) {
    return list.filter(function (key) { return typeof key === 'number'; });
  }

  // So segment có dấu bước với thứ tự lắp hiện tại. steps: [[key, ...], ...] (bước n = phần tử n - 1).
  // mismatched: {id, step, reason: 'differs' | 'gone'}; missingSteps: bước chưa có segment nào mang dấu bước đó.
  function stepStatus(segments, steps) {
    var mismatched = [];
    var seen = {};
    segments.forEach(function (seg) {
      if (seg.step === null) return;
      seen[seg.step] = true;
      var keys = steps[seg.step - 1];
      if (!keys) mismatched.push({ id: seg.id, step: seg.step, reason: 'gone' });
      else if (!sameKeys(numeric(seg.members), numeric(keys))) mismatched.push({ id: seg.id, step: seg.step, reason: 'differs' });
    });
    var missingSteps = [];
    steps.forEach(function (keys, i) { if (!seen[i + 1]) missingSteps.push(i + 1); });
    return { mismatched: mismatched, missingSteps: missingSteps };
  }

  // Cập nhật cấu kiện của các segment có dấu bước theo thứ tự lắp hiện tại. Giữ mục ngoài phạm vi, thời gian, làn, mẫu chuyển động.
  function syncSteps(segments, steps) {
    var updated = 0, gone = 0;
    var out = segments.map(function (seg) {
      if (seg.step === null) return seg;
      var keys = steps[seg.step - 1];
      if (!keys) { gone += 1; return seg; }
      if (sameKeys(numeric(seg.members), numeric(keys))) return seg;
      updated += 1;
      var opaque = seg.members.filter(function (key) { return typeof key !== 'number'; });
      return S.normalize(Object.assign({}, seg, { members: numeric(keys).concat(opaque) }));
    });
    return { ok: true, reason: '', segments: out, updated: updated, gone: gone };
  }

  // Số làn cần vẽ (ít nhất 1).
  function laneCount(segments) {
    return segments.reduce(function (max, seg) { return Math.max(max, seg.lane + 1); }, 1);
  }

  // Thời điểm kết thúc của toàn bộ timeline (giây).
  function timelineEnd(segments) {
    return segments.reduce(function (end, seg) { return Math.max(end, seg.start + seg.duration); }, 0);
  }

  return {
    add: add,
    move: move,
    resize: resize,
    setTiming: setTiming,
    rename: rename,
    setMembers: setMembers,
    setTemplate: setTemplate,
    setMotion: setMotion,
    remove: remove,
    duplicate: duplicate,
    copy: copy,
    cut: cut,
    paste: paste,
    laneCount: laneCount,
    timelineEnd: timelineEnd,
    fits: fits,
    find: find,
    moveMany: moveMany,
    removeMany: removeMany,
    duplicateMany: duplicateMany,
    copyMany: copyMany,
    cutMany: cutMany,
    pasteMany: pasteMany,
    pasteSpot: pasteSpot,
    setTemplateMany: setTemplateMany,
    disassembleMany: disassembleMany,
    setMotionMany: setMotionMany,
    inRect: inRect,
    addStep: addStep,
    stepStatus: stepStatus,
    syncSteps: syncSteps
  };
});
