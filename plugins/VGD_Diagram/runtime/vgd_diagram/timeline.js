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
    return { ok: true, reason: '', segments: segments.map(function (s) {
      return s.id === id ? S.normalize(Object.assign({}, s, { template: template, visibility: { beforeStart: out, afterEnd: s.visibility.afterEnd } })) : s;
    }) };
  }

  // Đổi nhịp, easing, cách sắp xếp, đảo chiều, khoảng cách bay (mm, null = tự tính), ẩn / hiện trước và sau.
  // patch chỉ chứa các trường cần đổi: {interval, easing, sort, reverse, distance, beforeStart, afterEnd, rotate, bounce}.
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
    var flags = ['rotate', 'bounce'];
    for (var f = 0; f < flags.length; f++) {
      if (flags[f] in patch) {
        if (typeof patch[flags[f]] !== 'boolean') return refused('Rotate và Bounce phải là bật hoặc tắt.');
        next[flags[f]] = patch[flags[f]];
      }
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
    find: find
  };
});
