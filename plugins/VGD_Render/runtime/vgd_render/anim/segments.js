// Mô hình segment và bộ tính toán chuyển động. Thuần: không gọi SketchUp, không đụng DOM.
// Một segment = một nhóm cấu kiện cùng bay theo một nhịp. Kiểm thử: node dev/test_anim.cjs.
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDSegments = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var SORTS = ['order', 'x', 'y', 'z', 'radial'];       // thứ tự nhập | trục X, Y, Z | từ tâm ra ngoài
  var EASINGS = ['ease_in_out', 'linear', 'ease_out', 'ease_in'];  // ease_out: kiểu cũ của Phát lắp ráp
  // Mẫu chuyển động. dir: hướng mà cấu kiện xuất phát (hoặc bay tới) so với chỗ lắp: 'up', 'down' (trục Z) hay 'radial' (từ tâm mô hình ra ngoài);
  // null = dùng hướng và khoảng cách đặt ở mục Tách rời của từng cấu kiện (cách của bản cũ). out: true = đi từ chỗ lắp ra xa (rời đi), false = đi từ xa vào chỗ lắp.
  var TEMPLATES = {
    part: { dir: null, out: false },
    drop: { dir: 'up', out: false },
    rise: { dir: 'down', out: false },
    fly_in: { dir: 'radial', out: false },
    ascend: { dir: 'up', out: true },
    descend: { dir: 'down', out: true },
    fly_out: { dir: 'radial', out: true },
    pop_in: { dir: 'scale', out: false },   // dir 'scale': không dịch chỗ, chỉ phóng từ 0 lên đúng cỡ
    pop_out: { dir: 'scale', out: true },   // thu từ đúng cỡ về 0
    slide_left: { dir: 'left', out: false },     // Slide: trượt ngang từ một trong 4 hướng vào chỗ lắp
    slide_right: { dir: 'right', out: false },
    slide_front: { dir: 'front', out: false },
    slide_back: { dir: 'back', out: false },
    part_out: { dir: null, out: true },          // như Tách rời nhưng rời đi (cặp tháo dỡ của "part")
    slide_left_out: { dir: 'left', out: true },
    slide_right_out: { dir: 'right', out: true },
    slide_front_out: { dir: 'front', out: true },
    slide_back_out: { dir: 'back', out: true },
    door_open: { dir: 'hinge', out: true },      // Mở cánh: xoay quanh cạnh bản lề từ đóng ra mở (không dời chỗ, không bay); progress 0 = đóng
    door_close: { dir: 'hinge', out: false },    // Đóng cánh: từ mở về đóng
    fly_to: { dir: 'pick', out: false },         // Bay vào (Fly in của D5): bay từ một hướng người dùng chọn (flyDir) vào chỗ lắp
    fly_to_out: { dir: 'pick', out: true }       // Bay ra (Fly out của D5): từ chỗ lắp bay về hướng đã chọn
  };
  // Hướng của Bay vào / Bay ra: phía mà cấu kiện bay từ đó tới (vào) hoặc bay về đó (ra). Trên, dưới, trái, phải, trước, sau theo trục SketchUp.
  var FLY_DIRS = ['up', 'down', 'left', 'right', 'front', 'back'];
  var HINGES = ['left', 'right', 'top', 'bottom'];   // cạnh bản lề: nhìn từ phía ngoài của cánh
  var DOOR_ANGLE_MIN = 1;
  var DOOR_ANGLE_MAX = 180;
  // Cặp đi vào <-> rời đi cho nút Tháo dỡ; cùng hướng, ngược chiều.
  var REVERSED = {
    drop: 'ascend', rise: 'descend', fly_in: 'fly_out', pop_in: 'pop_out', part: 'part_out',
    slide_left: 'slide_left_out', slide_right: 'slide_right_out', slide_front: 'slide_front_out', slide_back: 'slide_back_out',
    door_open: 'door_close', fly_to: 'fly_to_out'
  };
  Object.keys(REVERSED).forEach(function (key) { REVERSED[REVERSED[key]] = key; });
  // Tên hiển thị của mẫu (như thẻ ở tab Mẫu); dùng làm tên mặc định của segment, như D5 đặt tên thanh animation theo mẫu.
  var TEMPLATE_NAMES = {
    part: 'Theo Tách rời', part_out: 'Tách rời ra', drop: 'Rơi xuống', rise: 'Nâng lên', fly_in: 'Gom vào', fly_out: 'Nổ ra',
    ascend: 'Bay lên', descend: 'Hạ xuống', pop_in: 'Phóng vào', pop_out: 'Thu ra',
    slide_left: 'Trượt từ trái', slide_right: 'Trượt từ phải', slide_front: 'Trượt từ trước', slide_back: 'Trượt từ sau',
    slide_left_out: 'Trượt ra trái', slide_right_out: 'Trượt ra phải', slide_front_out: 'Trượt ra trước', slide_back_out: 'Trượt ra sau',
    door_open: 'Mở cánh', door_close: 'Đóng cánh', fly_to: 'Bay vào', fly_to_out: 'Bay ra'
  };
  // Tên segment khi đổi sang mẫu next: tên còn mặc định ("Segment" hoặc tên của mẫu cũ) thì theo tên mẫu mới; tên người dùng tự đặt thì giữ.
  function autoName(seg, next) {
    return /^Segment( \d+)?$/.test(seg.name) || seg.name === TEMPLATE_NAMES[seg.template] ? TEMPLATE_NAMES[next] : seg.name;
  }
  function reversedTemplate(name) {
    return Object.prototype.hasOwnProperty.call(REVERSED, name) ? REVERSED[name] : null;
  }
  var POP_MIN = 0.001;                                  // cỡ nhỏ nhất của Pop (không về đúng 0 để ma trận không suy biến)
  var MIN_DURATION = 0.2;                               // giây; ngắn hơn thì không chia được nhịp
  var BOUNCE_SECONDS = 0.3;                             // Bounce: cấu kiện phình rồi về đúng cỡ trong khoảng này sau khi vào chỗ lắp
  var BOUNCE_AMOUNT = 0.08;                             // phình tối đa 8 %
  var ROTATE_MIN = Math.PI / 6;                         // Rotate: góc xoay ban đầu của mỗi cấu kiện từ 30 đến 120 độ (một trong hai chiều)
  var ROTATE_MAX = 2 * Math.PI / 3;
  var ROTATE_AXES = ['x', 'y', 'z'];
  var DEFAULTS = { duration: 3, interval: 0.5, sort: 'order', easing: 'ease_in_out', beforeStart: false, afterEnd: true };

  function clamp(value, low, high) {
    return Math.min(high, Math.max(low, value));
  }

  function finiteOr(value, fallback) {
    if (value === null || value === undefined || value === '') return fallback;
    var number = Number(value);
    return isFinite(number) ? number : fallback;
  }

  // Chuẩn hóa một segment. Giá trị lạ thì thay bằng mặc định, không ném lỗi: dữ liệu trong model có thể cũ hoặc bị sửa tay.
  function normalize(raw) {
    var source = raw || {};
    var vis = source.visibility || {};
    var seen = {};
    var members = (Array.isArray(source.members) ? source.members : []).filter(function (key) {
      if (typeof key !== 'number' && typeof key !== 'string') return false;
      if (typeof key === 'number' && !isFinite(key)) return false;
      if (seen[String(key)]) return false;
      seen[String(key)] = true;
      return true;
    });
    return {
      id: source.id === undefined ? '' : String(source.id),
      name: (source.name === undefined ? '' : String(source.name)).trim().slice(0, 60) || 'Segment',
      start: Math.max(0, finiteOr(source.start, 0)),
      duration: Math.max(MIN_DURATION, finiteOr(source.duration, DEFAULTS.duration)),
      members: members,
      sort: SORTS.indexOf(source.sort) !== -1 ? source.sort : DEFAULTS.sort,
      reverse: source.reverse === true,
      interval: clamp(finiteOr(source.interval, DEFAULTS.interval), 0, 1),
      lane: Math.max(0, Math.floor(finiteOr(source.lane, 0))),
      easing: EASINGS.indexOf(source.easing) !== -1 ? source.easing : DEFAULTS.easing,
      template: Object.prototype.hasOwnProperty.call(TEMPLATES, source.template) ? source.template : 'part',
      distance: finiteOr(source.distance, 0) > 0 ? Number(source.distance) : null, // khoảng cách bay (mm); null = tự tính. Chỉ dùng cho mẫu khác "part"
      rotate: source.rotate === true,   // hiệu ứng phụ: xoay quanh trục của chính cấu kiện khi bay
      rotateAxis: ROTATE_AXES.indexOf(source.rotateAxis) !== -1 ? source.rotateAxis : 'z', // trục xoay: x, y hoặc z (mặc định z, đứng)
      rotateAngle: finiteOr(source.rotateAngle, 0) >= 1 && Number(source.rotateAngle) <= 360 ? Number(source.rotateAngle) : null, // góc xoay (độ); null = tự động (ngẫu nhiên 30 đến 120 độ như bản cũ)
      hinge: HINGES.indexOf(source.hinge) !== -1 ? source.hinge : 'left', // Mở cánh: cạnh bản lề
      openAngle: finiteOr(source.openAngle, 0) >= DOOR_ANGLE_MIN && Number(source.openAngle) <= DOOR_ANGLE_MAX ? Number(source.openAngle) : 90, // Mở cánh: góc mở (độ)
      openFlip: source.openFlip === true,
      clip: typeof source.clip === 'string' && source.clip ? source.clip : 'c1', // clip chứa segment (nhiều clip trong một model)
      flyDir: FLY_DIRS.indexOf(source.flyDir) !== -1 ? source.flyDir : 'left', // Bay vào / Bay ra: hướng   // Mở cánh: mở vào trong (ngược phía ngoài)
      rotateRandom: source.rotateRandom === true, // chỉ dùng khi có góc cụ thể: mỗi cấu kiện một góc ngẫu nhiên tối đa bằng góc đó
      bounce: source.bounce === true,   // hiệu ứng phụ: phình nhẹ rồi về đúng cỡ khi vào chỗ lắp (Scale bounce của D5)
      land: source.land === true,       // hiệu ứng phụ: nảy khi chạm chỗ lắp (Bounce của D5), chỉ mẫu đi vào có bay
      step: typeof source.step === 'number' && source.step >= 1 && Math.floor(source.step) === source.step ? source.step : null, // số bước lắp mà segment được tạo từ (null = tự tạo)
      visibility: {
        beforeStart: typeof vis.beforeStart === 'boolean' ? vis.beforeStart : DEFAULTS.beforeStart,
        afterEnd: typeof vis.afterEnd === 'boolean' ? vis.afterEnd : DEFAULTS.afterEnd
      }
    };
  }

  // Đường cong chuyển động: p (0 đến 1) -> tiến độ đã đi qua easing (0 đến 1).
  function ease(name, p) {
    if (name === 'linear') return p;
    if (name === 'ease_out') return 1 - (1 - p) * (1 - p);
    if (name === 'ease_in') return p * p;
    return p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2; // ease_in_out (bậc ba)
  }

  // Nảy khi chạm chỗ lắp (Bounce của D5): đường cong nảy ba lần, giảm dần, kết thúc đúng 1.
  function bounceOut(p) {
    var n = 7.5625, d = 2.75;
    if (p < 1 / d) return n * p * p;
    if (p < 2 / d) { p -= 1.5 / d; return n * p * p + 0.75; }
    if (p < 2.5 / d) { p -= 2.25 / d; return n * p * p + 0.9375; }
    p -= 2.625 / d;
    return n * p * p + 0.984375;
  }

  // Segment này có nảy khi chạm không: bật land, mẫu đi vào và có bay (không áp cho Pop và Mở cánh).
  function landsWithBounce(seg) {
    var template = TEMPLATES[seg.template];
    return seg.land === true && !template.out && template.dir !== 'scale' && template.dir !== 'hinge';
  }

  function centroid(items) {
    var sum = [0, 0, 0];
    var count = 0;
    items.forEach(function (item) {
      if (!item.at) return;
      sum[0] += item.at[0];
      sum[1] += item.at[1];
      sum[2] += item.at[2];
      count += 1;
    });
    return count ? [sum[0] / count, sum[1] / count, sum[2] / count] : [0, 0, 0];
  }

  function squaredDistance(a, b) {
    var dx = a[0] - b[0];
    var dy = a[1] - b[1];
    var dz = a[2] - b[2];
    return dx * dx + dy * dy + dz * dz;
  }

  // Thứ tự chạy của cấu kiện. centers: {key: [x, y, z]} (mm). Cấu kiện thiếu tọa độ xếp cuối, giữ thứ tự cũ.
  // Đảo chiều (reverse) đảo cả thứ tự chính; cấu kiện thiếu tọa độ vẫn ở cuối.
  function orderMembers(seg, centers) {
    var items = seg.members.map(function (key, index) {
      return { key: key, index: index, at: centers && centers[key] ? centers[key] : null };
    });
    var score = null;
    if (seg.sort === 'x' || seg.sort === 'y' || seg.sort === 'z') {
      var axis = { x: 0, y: 1, z: 2 }[seg.sort];
      score = function (item) { return item.at[axis]; };
    } else if (seg.sort === 'radial') {
      var middle = centroid(items);
      score = function (item) { return squaredDistance(item.at, middle); };
    }
    var sign = seg.reverse ? -1 : 1;
    items.sort(function (a, b) {
      if (score) {
        var sa = a.at ? score(a) : null;
        var sb = b.at ? score(b) : null;
        if (sa === null && sb === null) return a.index - b.index;
        if (sa === null) return 1;
        if (sb === null) return -1;
        if (sa !== sb) return sign * (sa - sb);
      }
      return sign * (a.index - b.index);
    });
    return items.map(function (item) { return item.key; });
  }

  // Lịch chạy của từng cấu kiện, theo thứ tự đã sắp: [{key, start, end}] (giây, tuyệt đối trong video).
  // interval: 0 = nối tiếp (mỗi cấu kiện chạy riêng, nối đuôi nhau), 1 = đồng loạt. Cấu kiện cuối luôn kết thúc đúng start + duration.
  // Công thức: thời gian chạy của một cấu kiện = T/N + interval * (T - T/N); bước giữa hai cấu kiện = (T - thời gian chạy) / (N - 1).
  function schedule(seg, centers) {
    var order = orderMembers(seg, centers);
    var n = order.length;
    if (n === 0) return [];
    var total = seg.duration;
    var itemDuration = n === 1 ? total : total / n + seg.interval * (total - total / n);
    var step = n === 1 ? 0 : (total - itemDuration) / (n - 1);
    return order.map(function (key, i) {
      var start = seg.start + i * step;
      return { key: key, start: start, end: start + itemDuration };
    });
  }

  // Hệ số dịch khỏi chỗ lắp (0 = đúng chỗ lắp, 1 = xa nhất) ứng với tiến độ progress của segment: vào thì giảm dần, rời đi thì tăng dần.
  function offsetFactor(seg, progress) {
    return TEMPLATES[seg.template].out ? progress : 1 - progress;
  }

  // Góc xoay ban đầu (radian) của một cấu kiện khi bật Rotate: cố định theo định danh (không đổi giữa các lần phát, không giật khi kéo).
  // Không truyền seg hoặc seg.rotateAngle null: tự động, khác nhau giữa các cấu kiện, 30 đến 120 độ, theo cả hai chiều (như bản cũ).
  // seg.rotateAngle có số: đúng góc đó cho mọi cấu kiện; thêm rotateRandom: mỗi cấu kiện một góc ngẫu nhiên từ 1/4 đến đủ góc đó, hai chiều.
  // id: số hoặc chuỗi.
  function rotationAngle(id, seg) {
    var text = String(id);
    var hash = 2166136261;                                // FNV-1a rồi trộn thêm để id liền nhau cho góc khác hẳn nhau
    for (var i = 0; i < text.length; i++) {
      hash ^= text.charCodeAt(i);
      hash = Math.imul(hash, 16777619) >>> 0;
    }
    hash ^= hash >>> 15;
    hash = Math.imul(hash, 2246822519) >>> 0;
    hash ^= hash >>> 13;
    hash = Math.imul(hash, 3266489917) >>> 0;
    hash ^= hash >>> 16;
    var unit = (hash >>> 0) / 4294967296;
    var sign = (Math.floor(unit * 2048) % 2) === 0 ? 1 : -1;
    var span = (unit * 1024) % 1;
    if (seg && seg.rotateAngle !== null && seg.rotateAngle !== undefined) {
      var full = seg.rotateAngle * Math.PI / 180;
      return seg.rotateRandom ? sign * full * (0.25 + 0.75 * span) : full;
    }
    return sign * (ROTATE_MIN + span * (ROTATE_MAX - ROTATE_MIN));
  }

  // Góc xoay (radian, quanh trục seg.rotateAxis) tại tiến độ progress của segment: đủ góc ở chỗ xa, về 0 ở chỗ lắp (cùng hệ số với vị trí bay).
  function rotationFor(seg, progress, id) {
    if (TEMPLATES[seg.template].dir === 'hinge') return 0; // Mở cánh tự xoay quanh bản lề, không cộng Rotate
    return seg.rotate ? rotationAngle(id, seg) * offsetFactor(seg, progress) + 0 : 0; // + 0: tránh -0
  }

  // Hệ số phóng của Bounce tại thời điểm t, cho cấu kiện kết thúc ở itemEnd: 1, chỉ phình trong BOUNCE_SECONDS sau khi vào chỗ lắp.
  // Mẫu rời đi không nhún.
  function bounceScale(seg, t, itemEnd) {
    if (!seg.bounce || TEMPLATES[seg.template].out || TEMPLATES[seg.template].dir === 'hinge') return 1;
    var after = t - itemEnd;
    if (after <= 1e-9 || after >= BOUNCE_SECONDS - 1e-9) return 1; // dung sai số thực: đúng 0,3 giây phải về đúng 1
    return 1 + BOUNCE_AMOUNT * Math.sin(Math.PI * after / BOUNCE_SECONDS);
  }

  // Thời gian theo giây như D5: thời lượng của MỖI cấu kiện và độ trễ giữa hai cấu kiện liên tiếp, suy từ thời lượng cả segment và nhịp (interval).
  // Đúng với schedule(): each = T/N + interval * (T - T/N), stagger = (T - each) / (N - 1); nhịp 0 -> stagger = each (nối tiếp), nhịp 1 -> stagger = 0 (đồng loạt).
  function timingOf(seg) {
    var n = seg.members.length;
    if (n === 0) return { each: 0, stagger: 0, count: 0 };
    var total = seg.duration;
    var each = n === 1 ? total : total / n + seg.interval * (total - total / n);
    return { each: each, stagger: n === 1 ? 0 : (total - each) / (n - 1), count: n };
  }

  // Ngược lại: từ thời lượng mỗi cấu kiện và độ trễ cho ra {duration, interval} của segment (null nếu không hợp lệ).
  // Hợp lệ khi each > 0, 0 <= stagger <= each (độ trễ lớn hơn thời lượng sẽ để hở giữa hai cấu kiện, segment không biểu diễn được) và tổng >= MIN_DURATION.
  // keepInterval: nhịp giữ nguyên khi chỉ có một cấu kiện (nhịp không có nghĩa).
  function timingFor(count, each, stagger, keepInterval) {
    if (!(count >= 1) || !isFinite(each) || !isFinite(stagger) || each <= 0 || stagger < 0 || stagger > each + 1e-9) return null;
    var total = each + (count - 1) * stagger;
    if (total < MIN_DURATION - 1e-9) return null;
    var duration = Math.round(total * 1000) / 1000;
    if (count === 1) return { duration: duration, interval: keepInterval };
    var span = total - total / count;
    var interval = span < 1e-9 ? keepInterval : clamp((each - total / count) / span, 0, 1);
    return { duration: duration, interval: interval }; // không làm tròn nhịp: làm tròn là lệch số giây người dùng vừa nhập
  }

  // Hệ số phóng của mẫu Pop tại tiến độ progress: Pop In 0 -> 1, Pop Out 1 -> 0; mẫu khác luôn 1.
  function popScale(seg, progress) {
    var template = TEMPLATES[seg.template];
    if (template.dir !== 'scale') return 1;
    return Math.max(POP_MIN, template.out ? 1 - progress : progress);
  }

  // Trạng thái mọi cấu kiện tại thời điểm t (giây): {key: {visible, progress, scale}}.
  // progress: 0 = chưa bắt đầu (đang ở chỗ tách), 1 = đã vào chỗ lắp. Vị trí = khoảng tách * (1 - progress).
  // seg phải đã qua normalize().
  function evaluate(seg, t, centers) {
    var segmentEnd = seg.start + seg.duration;
    var state = {};
    schedule(seg, centers).forEach(function (item) {
      var u = clamp((t - item.start) / (item.end - item.start), 0, 1);
      var visible;
      if (t < seg.start) visible = seg.visibility.beforeStart;
      else if (t > segmentEnd) visible = seg.visibility.afterEnd;
      else if (t < item.start) visible = seg.visibility.beforeStart;
      else visible = true;
      var progress = landsWithBounce(seg) ? bounceOut(u) : ease(seg.easing, u); // Nảy thay easing (như D5)
      state[item.key] = { visible: visible, progress: progress, scale: visible ? bounceScale(seg, t, item.end) * popScale(seg, progress) : 1 };
    });
    return state;
  }

  // Chuyển các bước hiện có thành segment. steps: [[key, ...], ...] theo thứ tự bước; timing: {fly, stagger}.
  // Mỗi bước là một segment đồng loạt, bay trong `fly` giây, bước sau bắt đầu sau `stagger` giây; hiện trước khi bắt đầu
  // và dùng ease_out. Đó đúng cách Phát lắp ráp và video đang chạy, nên video cũ không đổi.
  function fromLegacySteps(steps, timing) {
    return steps.map(function (members, k) {
      return normalize({
        id: 'step-' + (k + 1),
        name: 'Bước ' + (k + 1),
        start: k * timing.stagger,
        duration: timing.fly,
        members: members,
        sort: 'order',
        interval: 1,
        easing: 'ease_out',
        step: k + 1,
        visibility: { beforeStart: true, afterEnd: true }
      });
    });
  }

  // Thời điểm kết thúc của cả bộ segment (giây).
  function totalDuration(segments) {
    return segments.reduce(function (end, seg) {
      var tail = seg.bounce && !TEMPLATES[seg.template].out ? BOUNCE_SECONDS : 0; // chờ nhịp nhún cuối
      return Math.max(end, seg.start + seg.duration + tail);
    }, 0);
  }

  return {
    SORTS: SORTS,
    EASINGS: EASINGS,
    TEMPLATES: TEMPLATES,
    reversedTemplate: reversedTemplate,
    TEMPLATE_NAMES: TEMPLATE_NAMES,
    autoName: autoName,
    DEFAULTS: DEFAULTS,
    normalize: normalize,
    ease: ease,
    orderMembers: orderMembers,
    schedule: schedule,
    evaluate: evaluate,
    offsetFactor: offsetFactor,
    rotationAngle: rotationAngle,
    rotationFor: rotationFor,
    ROTATE_AXES: ROTATE_AXES,
    HINGES: HINGES,
    FLY_DIRS: FLY_DIRS,
    DOOR_ANGLE_MIN: DOOR_ANGLE_MIN,
    DOOR_ANGLE_MAX: DOOR_ANGLE_MAX,
    bounceScale: bounceScale,
    bounceOut: bounceOut,
    landsWithBounce: landsWithBounce,
    popScale: popScale,
    timingOf: timingOf,
    timingFor: timingFor,
    BOUNCE_SECONDS: BOUNCE_SECONDS,
    fromLegacySteps: fromLegacySteps,
    totalDuration: totalDuration
  };
});
