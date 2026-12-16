// Giao diện VGD Render: cây cấu kiện (bên trái) và mô hình 3D (bên phải).
// Ruby gọi VGD.onTree / onScene / onSuggested / onExport / onToast / onError; giao diện gọi sketchup.<tên>(JSON).
(function () {
  'use strict';
  // Menu chuột phải của trình duyệt do vgd-theme.js chặn (giữ trong ô nhập để Sao chép / Dán); menu riêng của segment tự mở trong tlLanes.

  var MAX_ORDER = 9999;
  var EXPLODE = 0.9;      // hệ số đẩy cụm ra khỏi tâm mô hình khi tách tự động (xem explodeDistance)
  var PRESET_PHI = 1.1;   // độ cao camera khi chọn một góc nhìn có sẵn
  var AXES = {            // hướng tách cố định (SketchUp: Z hướng lên, Y là chiều sâu)
    front: [0, -1, 0], back: [0, 1, 0], left: [-1, 0, 0], right: [1, 0, 0], up: [0, 0, 1], down: [0, 0, -1]
  };
  var VIEWPOINTS = {      // góc nhìn có sẵn: góc phương vị của camera (theta)
    front_left: -3 * Math.PI / 4,
    front_right: -Math.PI / 4,
    back_left: 3 * Math.PI / 4,
    back_right: Math.PI / 4
  };
  // Bảng màu. Mặc định = style mặc định của SketchUp (giả lập): mặt xám trắng, cạnh đen, nền trắng khi xuất; khung 3D và nhãn theo theme giao diện (viewTag = false).
  // face / edge / hot (màu ván đang lắp) / past (đã lắp) là màu three.js; bg, tagBg, tagText, border, caption là màu CSS / canvas.
  var PALETTES = {
    default: { bg: '#ffffff', viewBg: null, face: 0xf2f2f0, edge: 0x1a1a1a, hot: 0xe8a25e, past: 0xcfcfcb, tagBg: '#ffffff', tagText: '#222222', border: '#B48963', caption: '#222222', guide: '#8b8f94', viewTag: false },
    dark: { bg: '#1f2226', viewBg: '#1f2226', face: 0xb9bec4, edge: 0x0b0c0d, hot: 0xf2a65a, past: 0x5d646b, tagBg: '#2b3036', tagText: '#f2f2f2', border: '#e0b07a', caption: '#f2f2f2', guide: '#9aa0a6', viewTag: true },
    blueprint: { bg: '#0f3a66', viewBg: '#0f3a66', face: 0x2a6fb0, edge: 0xe8f4ff, hot: 0xffd34d, past: 0x1c4f85, tagBg: '#0b2c4d', tagText: '#ffffff', border: '#8fd0ff', caption: '#ffffff', guide: '#bfe0ff', viewTag: true },
    wood: { bg: '#f7f0e6', viewBg: '#f7f0e6', face: 0xe2c79b, edge: 0x4b3524, hot: 0xc4572a, past: 0xcdb78f, tagBg: '#fffaf1', tagText: '#3b2a1b', border: '#8a5a2b', caption: '#3b2a1b', guide: '#8a6f55', viewTag: true },
    blue: { bg: '#f3f6fb', viewBg: '#f3f6fb', face: 0xe3e9f2, edge: 0x1b2a41, hot: 0x2f7de1, past: 0xbcc7d8, tagBg: '#ffffff', tagText: '#14233a', border: '#2f7de1', caption: '#14233a', guide: '#7f8ea6', viewTag: true }
  };
  var DRAW_STYLES = ['solid', 'flat', 'wire']; // đặc (đổ bóng) | phẳng | chỉ khung cạnh
  var EXPORT_KEY = 'vgd.render.export';
  // Mức chất lượng video dựng sẵn (mbps = megabit mỗi giây).
  var QUALITY = {
    fast: { width: 1280, height: 720, fps: 30, mbps: 4 },
    standard: { width: 1920, height: 1080, fps: 30, mbps: 8 },
    high: { width: 1920, height: 1080, fps: 60, mbps: 14 },
    ultra: { width: 2560, height: 1440, fps: 60, mbps: 24 }
  };
  var ASPECTS = { '16:9': [16, 9], '4:3': [4, 3], '1:1': [1, 1], '9:16': [9, 16], '21:9': [21, 9], free: null };
  var BITRATES = [2, 4, 8, 16, 30];
  // Đường guide nét đứt: kiểu, độ đậm (px ở cỡ nhãn u = 1) và nét đứt [vạch, cách] (px ở u = 1).
  var GUIDE_MODES = ['off', 'center', 'corners'];
  var GUIDE_WEIGHTS = { thin: 0.75, normal: 1.25, thick: 2 };
  var GUIDE_DASHES = { short: [4, 4], normal: [8, 6], long: [14, 8] };
  var SIZE_MIN = 320;
  var SIZE_MAX = 4096;
  var EDGE_ANGLE = 30;        // cạnh được vẽ khi hai mặt gấp nhau quá 30 độ
  var FIT_MARGIN = 1.12;      // chừa lề quanh hình khi tự căn vừa khung
  var IMAGE_LONG_SIDE = 1600; // cạnh dài của ảnh xuất (px); cạnh kia theo tỉ lệ khung
  var EXPORT_W = 1600;        // kích thước ảnh xuất hiện tại, do updateFrame đặt theo tỉ lệ
  var EXPORT_H = 1200;
  var MOVE_SECONDS = 0.9;    // thời gian một cấu kiện bay vào chỗ
  var HOLD_SECONDS = 0.7;    // thời gian giữ hình sau mỗi bước
  // Video xuất ra không có mũi tên chiều lắp và dòng chữ chú thích dưới khung (chủ dự án muốn video không có chữ). Đặt true để bật lại khi nâng cấp phần này.
  var VIDEO_ARROWS_AND_CAPTION = false;
  var ARROW_UNTIL = 0.8;     // mũi tên hiện trong 80% đầu của mỗi bước
  var EXPORT_VIEWS = [
    { key: 'truoc', dir: [0, -1, 0], up: [0, 0, 1] },
    { key: 'phai', dir: [1, 0, 0], up: [0, 0, 1] },
    { key: 'tren', dir: [0, 0, 1], up: [0, 1, 0] },
    { key: 'iso', dir: [1, -1, 1], up: [0, 0, 1] }
  ];

  var pending = {};       // key -> chuỗi người dùng nhập (chưa lưu)
  var entries = {};       // key -> {input, original, mixed}: ô nhập thứ tự của từng nhóm
  var tree = document.getElementById('tree');
  var status = document.getElementById('status');
  var slider = document.getElementById('explode');
  var sliderValue = document.getElementById('explode-value');
  var playButton = document.getElementById('play');
  var viewMessage = document.getElementById('view-msg');
  var canvas = document.getElementById('view');
  var emptyMessage = document.getElementById('empty');
  var imageFormat = document.getElementById('image-format');
  var videoFormat = document.getElementById('video-format');
  var videoCancel = document.getElementById('video-cancel');
  var partSelect = document.getElementById('explode-part');
  var dirSelect = document.getElementById('explode-dir');
  var viewpointSelect = document.getElementById('viewpoint');
  var distanceInput = document.getElementById('explode-distance');
  var autoInput = document.getElementById('explode-auto');

  var view = null;        // khung 3D: renderer, scene, camera, parts, góc nhìn
  var playing = null;     // {start, count} khi đang phát lắp ráp theo bước cũ (chỉ khi chưa có segment)
  var clock = { t: 0, running: false, last: 0, active: false, solo: null, soloEnd: 0, cameraNow: false }; // đồng hồ timeline: t (giây); active = 3D đang theo timeline thay vì thanh Tách rời
  var clockPose = { flying: [], arrowing: [] }; // mảnh đang bay ở khung hình gần nhất (cho mũi tên khi phát)
  var partKeys = null;    // cache: mảnh 3D -> khóa nhóm trong cây, và tâm từng nhóm (cho segment)
  var treeNodes = [];     // cây hiện tại (có số nhãn)
  var hiddenTags = {};    // tên tag -> true: tag bị ẩn trong khung 3D (chỉ trong Diagram, không đổi tag trong SketchUp; Scene lưu lại)
  var lockedKeys = {};    // khóa nhóm -> true: nhóm bị khóa, không bấm chọn được trên khung 3D (chỉ trong phiên mở hộp thoại)
  var hiddenKeys = {};    // khóa nhóm -> true: nhóm bị ẩn trong khung 3D (nút mắt trong Cây, Scene lưu lại). KHÔNG ảnh hưởng ảnh và video xuất
  var labelLayer = document.getElementById('labels');
  var stage = document.querySelector('.view-stage');
  var tabTree = document.getElementById('tab-tree');
  var tabSteps = document.getElementById('tab-steps');
  var treeWrap = document.getElementById('tree-wrap');
  var stepsWrap = document.getElementById('steps-wrap');
  var stepsBox = document.getElementById('steps');
  var unassignedBox = document.getElementById('unassigned');
  var leaderLayer = document.getElementById('leaders');
  var numbersSwitch = document.getElementById('numbers-switch');
  var numberStyleSelect = document.getElementById('number-style');
  var labels = [];        // {el, line, dot, part, number, name}: nhãn số đặt trên mô hình 3D
  var NUMBER_KEY = 'vgd.render.numbers';
  var paletteSelect = document.getElementById('palette');
  var styleSelect = document.getElementById('draw-style');
  var colorHot = document.getElementById('color-hot');
  var colorLabel = document.getElementById('color-label');
  var transparentBox = document.getElementById('transparent');
  var skinBox = document.getElementById('skin');
  var qualitySelect = document.getElementById('quality');
  var customVideo = document.getElementById('custom-video');
  var aspectSelect = document.getElementById('vaspect');
  var frameBox = document.getElementById('frame');
  var frameLabel = document.getElementById('frame-label');
  var frameSwitch = document.getElementById('frame-switch');
  var widthInput = document.getElementById('vwidth');
  var heightInput = document.getElementById('vheight');
  var fpsSelect = document.getElementById('vfps');
  var mbpsSelect = document.getElementById('vmbps');
  var videoSummary = document.getElementById('video-summary');
  var flyInput = document.getElementById('t-fly');
  var modeSelect = document.getElementById('t-mode');
  var gapInput = document.getElementById('t-gap');
  var gapLabel = document.getElementById('t-gap-label');
  var holdInput = document.getElementById('t-hold');
  var timingSummary = document.getElementById('t-summary');
  var arrowsSwitch = document.getElementById('arrows-switch');
  var guideModeSelect = document.getElementById('guide-mode');
  var guideWeightSelect = document.getElementById('guide-weight');
  var guideDashSelect = document.getElementById('guide-dash');
  var guideLayer = document.getElementById('guides');
  var guideLines = [];   // các thẻ <line> của đường guide trong khung 3D (dùng lại, ẩn bớt khi thừa)
  var exportSettings = loadExportSettings(); // {palette, style, hot, label, transparent, quality, custom}: lưu lại cho lần mở sau
  var palette = effectiveColors();           // màu đang dùng (bảng màu + màu riêng)
  var exportTransparent = false;             // lần xuất ảnh hiện tại có nền trong suốt không (chỉ PNG)
  var FOLD_KEY = 'vgd.render.fold';  // bảng cột trái nào đang gập
  var UNDO_LIMIT = 50;
  var items = [];         // {node, path}: các nhóm có hình học (có số nhãn), theo thứ tự cây; bảng thứ tự lắp liệt kê đúng các nhóm này
  var orderReady = false; // đã có segment của cây hiện tại: được tính số thứ tự từ timeline
  var stepRanks = {};     // key -> số bước hiện tại (1, 2, ...) của nhóm đã có thứ tự
  var pendingScene = null;  // hình học đang nhận từng đợt (model lớn)
  var segPick = false;    // đang bấm cấu kiện trên khung 3D để thêm / bỏ khỏi segment đang chọn
  var NUMBER_STYLES = ['dot', 'name', 'leader']; // chấm số | nhãn "số. tên" | nhãn có đường dẫn
  var NAME_MAX = 24;      // tên dài hơn thì cắt bớt trên nhãn
  var numberSettings = loadNumberSettings(); // {on, style}: dùng chung cho khung 3D, ảnh và video xuất
  var EXPORT_LABEL_SCALE = 2;    // cỡ nhãn trên ảnh xuất 1600 x 1200
  var VIDEO_LABEL_SCALE = 1.3;   // cỡ nhãn trên video 1280 x 720 (nhỏ hơn ảnh, vì khung thấp hơn)
  var lastDraw = null;    // chỉ để kiểm thử: lần vẽ nhãn gần nhất của video
  var exportLog = [];     // chỉ để kiểm thử: số nhãn và đường dẫn đã vẽ trên từng ảnh xuất
  var recording = false;  // đang quay video
  var videoRun = null;    // chỉ để kiểm thử: số khung, khung/giây và bộ mã hóa của lần dựng video từng khung gần nhất
  var imageMime = 'image/png'; // định dạng ảnh đang xuất (PNG hoặc JPEG)
  var explodeSettings = {};    // id cấu kiện -> {dir, distance}: hướng và khoảng cách tách riêng từng cụm

  function send(name, data) {
    if (window.sketchup && window.sketchup[name]) window.sketchup[name](JSON.stringify(data || {}));
  }

  function setStatus(text, isError) {
    status.textContent = text;
    status.className = isError ? 'status error' : 'status';
  }

  function setViewMessage(text) {
    viewMessage.textContent = text || '';
  }

  function clamp(value, low, high) {
    return Math.min(Math.max(value, low), high);
  }

  // Trả về số thứ tự hợp lệ, '' khi để trống, hoặc null khi sai.
  function checkOrder(text) {
    var value = String(text).trim();
    if (value === '') return '';
    if (!/^\d+$/.test(value)) return null;
    var number = Number(value);
    return number >= 1 && number <= MAX_ORDER ? value : null;
  }

  // Ghi giá trị một ô nhập vào danh sách chưa lưu và đổi màu viền. Trả về true nếu hợp lệ.
  function applyOrder(entry, text) {
    var checked = checkOrder(text);
    entry.input.classList.toggle('invalid', checked === null);
    entry.input.classList.toggle('changed', checked !== null && checked !== entry.original);
    if (checked === null) {
      setStatus('Thứ tự phải là số từ 1 đến ' + MAX_ORDER + ', hoặc để trống.', true);
      return false;
    }
    if (checked === entry.original && !entry.mixed) delete pending[entry.key];
    else pending[entry.key] = checked;
    return true;
  }

  // Mọi khóa của nhóm và các nhóm con (để tô sáng cả cụm khi trỏ vào).
  function idsOf(node) {
    var ids = node.ids.slice();
    (node.children || []).forEach(function (child) { ids = ids.concat(idsOf(child)); });
    return ids;
  }

  function renderNode(node, container) {
    var item = document.createElement('li');
    var row = document.createElement('div');
    row.className = 'row';

    var name = document.createElement('button');
    name.type = 'button';
    name.className = 'name';
    name.textContent = node.name;
    name.title = 'Chọn ' + node.name + ' trong model';
    name.onclick = function () {
      if (editSeg) eoToggleNode(node); // đang chọn cấu kiện cho segment (như Edit Objects của D5)
      else send('select', { key: node.key });
    };
    name.onmouseenter = function () { highlight(idsOf(node)); };
    name.onmouseleave = function () { highlight(null); };

    var count = document.createElement('span');
    count.className = 'count';
    count.textContent = node.count > 1 ? '× ' + node.count : '';

    var order = document.createElement('input');
    order.type = 'text';
    order.inputMode = 'numeric';
    order.maxLength = 4;
    order.className = 'order';
    order.setAttribute('aria-label', 'Thứ tự lắp của ' + node.name);
    order.placeholder = node.mixed ? 'nhiều số' : '—';
    order.readOnly = true; // số thứ tự lấy từ timeline (applyTimelineOrder), không gõ tay
    order.tabIndex = -1;
    order.title = 'Số thứ tự lắp theo timeline (sửa thứ tự trên timeline)';
    var original = node.order === null || node.order === undefined ? '' : String(node.order);
    order.value = original;
    var entry = { key: node.key, input: order, original: original, mixed: !!node.mixed };
    if (!node.number) { // nhóm mẹ (không có hình riêng): số tự lấy từ nhóm con (refreshParentOrders), chỉ để xem
      order.classList.add('derived');
      order.title = 'Nhóm mẹ: hiện số nhỏ nhất của các nhóm con bên trong (chỉ để xem, không ghi vào model)';
    }
    entries[node.key] = entry;
    entry.row = row;

    var badge = null;
    if (node.number) {
      badge = document.createElement('span');
      badge.className = 'badge';
      badge.textContent = String(node.number);
    }
    var eye = null;
    var lock = null;
    if (collectItems([node], [], []).length) {
      eye = document.createElement('button');
      eye.type = 'button';
      eye.className = 'eye';
      eye.textContent = '\u{1F441}';
      eye.title = 'Ẩn hoặc hiện ' + node.name + ' trong khung 3D (không ảnh hưởng ảnh và video xuất)';
      eye.setAttribute('aria-label', 'Ẩn hoặc hiện ' + node.name);
      eye.dataset.key = String(node.key);
      eye.onclick = function () { toggleHidden(node); };
      lock = document.createElement('button');
      lock.type = 'button';
      lock.className = 'lock';
      lock.textContent = '\u{1F512}';
      lock.title = 'Khóa ' + node.name + ': không bấm chọn được trên khung 3D (không đổi gì trong model)';
      lock.setAttribute('aria-label', 'Khóa ' + node.name);
      lock.dataset.key = String(node.key);
      lock.onclick = function () { toggleLocked(node); };
    }
    row.dataset.key = String(node.key);
    row.append(badge || document.createTextNode(''), eye || document.createTextNode(''), lock || document.createTextNode(''), name, count, order);
    item.append(row);
    if (node.children && node.children.length) {
      var children = document.createElement('ul');
      node.children.forEach(function (child) { renderNode(child, children); });
      item.append(children);
    }
    container.append(item);
  }

  // ---------- Bảng thứ tự lắp ----------
  // Thứ tự lắp là MỘT dãy chung cho mọi nhóm có hình học; nhóm cùng số là cùng một bước. Từ 0.19.0-beta.42 số lấy từ timeline
  // (như D5, timeline là nơi duy nhất định thứ tự): applyTimelineOrder ghi số vào các ô (chỉ đọc) trong cây (entries); bảng
  // Thứ tự lắp chỉ hiển thị. Số ghi vào model cùng lúc với Lưu chuyển động (save_segments nhận thêm orders).

  function collectItems(nodes, path, out) {
    nodes.forEach(function (node) {
      if (node.number) out.push({ node: node, path: path.join(' › ') });
      collectItems(node.children || [], path.concat(node.name), out);
    });
    return out;
  }

  function itemIndex(key) {
    for (var i = 0; i < items.length; i++) if (items[i].node.key === key) return i;
    return -1;
  }

  // Số thứ tự đang nhập của một nhóm (số nguyên) hoặc null nếu trống / chưa hợp lệ / nhiều số.
  function orderValue(key) {
    var entry = entries[key];
    var checked = entry ? checkOrder(entry.input.value) : null;
    return checked === null || checked === '' ? null : Number(checked);
  }

  // Các bước hiện tại: {steps: [[key, ...], ...]} theo số thứ tự tăng dần; trong bước theo thứ tự cây.
  function currentModel() {
    var byOrder = {};
    items.forEach(function (item) {
      var value = orderValue(item.node.key);
      if (value !== null) (byOrder[value] = byOrder[value] || []).push(item.node.key);
    });
    return { steps: Object.keys(byOrder).map(Number).sort(function (a, b) { return a - b; }).map(function (k) { return byOrder[k]; }) };
  }

  // Segment quyết định số: clip đầu tiên trong danh sách (các clip khác chỉ để làm video).
  function numberingSegments() {
    var first = clips[0] ? clips[0].id : activeClip;
    return first === activeClip ? segments : segOther.filter(function (seg) { return seg.clip === first; });
  }

  // Tính số thứ tự từ timeline (VGDTimeline.orderSteps) và ghi vào ô của cây; khác số đang lưu thì vào pending (chờ Lưu chuyển động).
  // Chỉ chạy khi segment của cây hiện tại đã về (orderReady) và đọc được. Trả về số cấu kiện có số khác số đang lưu.
  function applyTimelineOrder() {
    if (!orderReady || segBlocked || items.length === 0) return 0;
    var desired = {};
    VGDTimeline.orderSteps(numberingSegments())
      .map(function (keys) { return keys.filter(function (key) { return itemIndex(key) !== -1; }); })
      .filter(function (keys) { return keys.length > 0; })
      .forEach(function (keys, i) { keys.forEach(function (key) { desired[key] = String(i + 1); }); });
    var changed = false;
    items.forEach(function (item) {
      var entry = entries[item.node.key];
      if (!entry) return;
      var want = desired[item.node.key] || '';
      if (entry.input.value === want && (want !== '' || !entry.mixed || pending.hasOwnProperty(entry.key))) return;
      entry.input.value = want;
      applyOrder(entry, want);
      changed = true;
    });
    if (changed) renderSteps();
    refreshParentOrders();
    return Object.keys(pending).length;
  }

  // Nhóm mẹ (không có số nhãn) hiện số nhỏ nhất của các nhóm con, để cây không còn ô trống ở các nhóm lớn.
  // Chỉ hiển thị: không vào pending, không ghi vào model. Trả về số nhỏ nhất trong nhánh (hoặc null).
  function refreshParentOrders() {
    function walk(node) {
      var best = null;
      (node.children || []).forEach(function (child) {
        var value = walk(child);
        if (value !== null && (best === null || value < best)) best = value;
      });
      var entry = entries[node.key];
      if (!entry) return best;
      if (node.number) {
        var own = entry.input.value === '' ? null : Number(entry.input.value);
        return own !== null && !isNaN(own) && (best === null || own < best) ? own : best;
      }
      entry.input.value = best === null ? '' : String(best);
      return best;
    }
    treeNodes.forEach(walk);
  }

  function pendingOrderList() {
    return Object.keys(pending).map(function (key) {
      var value = pending[key];
      return { key: Number(key), order: value === '' ? null : Number(value) };
    });
  }

  // Sau khi gửi lưu: số đang hiện thành số đã lưu (không đọc lại cây từ Ruby để khỏi mất thay đổi scene chưa lưu).
  function markOrdersSaved() {
    Object.keys(pending).forEach(function (key) {
      var entry = entries[key];
      if (!entry) return;
      entry.original = pending[key];
      entry.mixed = false;
      entry.input.placeholder = '—';
      entry.input.classList.remove('changed');
    });
    pending = {};
  }

  function miniButton(className, text, label, onclick, disabled) {
    var button = document.createElement('button');
    button.type = 'button';
    button.className = className;
    button.textContent = text;
    button.title = label;
    button.setAttribute('aria-label', label);
    button.disabled = !!disabled;
    button.onclick = onclick;
    return button;
  }

  function stepRow(item, controls) {
    var node = item.node;
    var row = document.createElement('div');
    row.className = 'step-row';
    row.setAttribute('data-key', String(node.key));
    row.title = item.path ? item.path + ' › ' + node.name : node.name;
    row.onmouseenter = function () { highlight(idsOf(node)); };
    row.onmouseleave = function () { highlight(null); };
    var badge = document.createElement('span');
    badge.className = 'step-badge';
    badge.textContent = String(node.number);
    var name = document.createElement('span');
    name.className = 'name';
    name.textContent = node.name;
    name.onclick = function () { send('select', { key: node.key }); };
    var count = document.createElement('span');
    count.className = 'count';
    count.textContent = node.count > 1 ? '× ' + node.count : '';
    row.append(badge, name, count);
    controls.forEach(function (control) { row.append(control); });
    return row;
  }

  function stepCard(keys, index, total) {
    var card = document.createElement('div');
    card.className = 'step-card';
    card.setAttribute('data-step', String(index));
    var head = document.createElement('div');
    head.className = 'step-head';
    var title = document.createElement('span');
    title.className = 'step-title';
    title.textContent = 'Bước ' + (index + 1);
    head.append(title);
    card.append(head);
    keys.forEach(function (key) { card.append(stepRow(items[itemIndex(key)], [])); });
    return card;
  }

  function unassignedCard(rest) {
    var card = document.createElement('div');
    card.className = 'step-card unassigned';
    var head = document.createElement('div');
    head.className = 'step-head';
    var title = document.createElement('span');
    title.className = 'step-title';
    title.textContent = 'Chưa có thứ tự' + (rest.length ? ' (' + rest.length + ')' : '');
    head.append(title);
    card.append(head);
    rest.forEach(function (item) {
      var controls = [];
      if (entries[item.node.key] && entries[item.node.key].mixed && checkOrder(entries[item.node.key].input.value) === '') {
        var mixed = document.createElement('span');
        mixed.className = 'step-mixed';
        mixed.textContent = 'nhiều số';
        controls.push(mixed);
      }
      card.append(stepRow(item, controls));
    });
    return card;
  }

  function renderSteps() {
    var model = currentModel();
    stepRanks = {};
    model.steps.forEach(function (keys, i) { keys.forEach(function (key) { stepRanks[key] = i + 1; }); });
    stepsBox.textContent = '';
    unassignedBox.textContent = '';
    if (items.length === 0) {
      var empty = document.createElement('p');
      empty.className = 'steps-empty';
      empty.textContent = 'Chưa có cấu kiện có hình học. Chọn đối tượng trong model rồi bấm Làm mới.';
      stepsBox.append(empty);
      return;
    }
    model.steps.forEach(function (keys, i) {
      stepsBox.append(stepCard(keys, i, model.steps.length));
    });
    unassignedBox.append(unassignedCard(items.filter(function (item) { return stepRanks[item.node.key] === undefined; })));
  }

  // Hai bảng ở cột trái xếp dọc, mỗi bảng gập được bằng tiêu đề. Trạng thái gập nhớ trong localStorage.
  var PANELS = {
    tags: { head: document.getElementById('tab-tags'), body: document.getElementById('tags-wrap') },
    scenes: { head: document.getElementById('tab-scenes'), body: document.getElementById('scenes-wrap') },
    export: { head: document.getElementById('export-head'), body: document.getElementById('export-body') }
  };

  function setPanelOpen(name, open, remember) {
    var panel = PANELS[name];
    panel.body.hidden = !open;
    panel.head.setAttribute('aria-expanded', String(open));
    panel.head.parentNode.classList.toggle('collapsed', !open);
    if (!remember) return;
    var saved = savedPanels();
    saved[name] = open;
    try { window.localStorage.setItem(FOLD_KEY, JSON.stringify(saved)); } catch (e) { /* bỏ qua */ }
  }

  function savedPanels() {
    try {
      var raw = JSON.parse(window.localStorage.getItem(FOLD_KEY) || 'null');
      return raw && typeof raw === 'object' ? raw : {};
    } catch (e) { return {}; }
  }

  // Chọn cấu kiện cho segment bằng cách bấm trên khung 3D: bấm cấu kiện chưa có thì thêm, đã có thì bỏ.
  function setSegPick(on) {
    on = !!on && !!segSelectedObject() && segSelectedIds().length === 1;
    segPick = on;
    var button = document.getElementById('tl-pick3d');
    button.setAttribute('aria-pressed', String(on));
    stage.classList.toggle('picking', on);
    highlight(null);
    setViewMessage(on ? 'Bấm cấu kiện trên khung 3D để thêm vào hoặc bỏ khỏi segment đang chọn.' : '');
  }

  function segPickAt(event) {
    var seg = segSelectedObject();
    var part = partAtPointer(event);
    if (!seg || !part) return;
    var item = itemOfPart(part);
    if (!item) {
      setStatus('Cấu kiện này không có trong cây nên không thêm vào segment được.', true);
      return;
    }
    if (editSeg && eoGroup) return eoToggleNode(eoParentOf(item.node.key) || item.node);
    var key = item.node.key;
    var has = seg.members.indexOf(key) !== -1;
    var members = has ? seg.members.filter(function (m) { return m !== key; }) : seg.members.concat([key]);
    segApply(VGDTimeline.setMembers(segments, seg.id, members), (has ? 'Đã bỏ ' : 'Đã thêm ') + item.node.name + (has ? ' khỏi segment.' : ' vào segment.'));
  }

  // ---------- Chọn cấu kiện cho segment (như chế độ Edit Objects của D5) ----------
  // Bấm thẻ mẫu khi chưa chọn segment: tạo segment mới và vào chế độ này. Cột phải chỉ còn danh sách đã chọn và nút Xong;
  // bấm trên khung 3D, trong cây Object hoặc tên tag để thêm / bỏ. Phím G: chọn cả nhóm (bấm một cấu kiện thì lấy cả nhóm chứa nó).
  var editSeg = null;  // id segment đang chọn cấu kiện
  var eoGroup = false; // chọn cả nhóm
  var EO_HELP = 'Bấm cấu kiện để thêm / bỏ · G: chọn cả nhóm · Enter: Xong';

  function eoSegment() {
    return editSeg ? VGDTimeline.find(segments, editSeg) : null;
  }

  // Mọi id mảnh của các cấu kiện đang có trong segment (để tô màu trên 3D).
  function eoMemberIds() {
    var seg = eoSegment();
    if (!seg) return [];
    var ids = [];
    items.forEach(function (entry) { if (seg.members.indexOf(entry.node.key) !== -1) ids = ids.concat(idsOf(entry.node)); });
    return ids;
  }

  // Các cấu kiện (nhóm có số) nằm trong một nút cây, theo thứ tự cây; chính nút đó nếu nó là cấu kiện.
  function eoKeysOf(node) {
    return node.number ? [node.key] : collectItems(node.children || [], [], []).map(function (entry) { return entry.node.key; });
  }

  // Nút cha gần nhất của một nhóm trong cây (null nếu ở gốc).
  function eoParentOf(key) {
    var found = null;
    (function walk(nodes, parent) {
      nodes.forEach(function (node) {
        if (found) return;
        if (node.key === key) { found = parent; return; }
        walk(node.children || [], node);
      });
    })(treeNodes, null);
    return found;
  }

  function eoTagKeys(tagName) {
    var keys = [];
    (view ? view.parts : []).forEach(function (part) {
      if ((part.tags || []).indexOf(tagName) === -1) return;
      var item = itemOfPart(part);
      if (item && keys.indexOf(item.node.key) === -1) keys.push(item.node.key);
    });
    return items.map(function (entry) { return entry.node.key; }).filter(function (key) { return keys.indexOf(key) !== -1; });
  }

  // Bấm một nút cây: thêm các cấu kiện của nó (từng cái, như D5); chế độ G thì lấy cả nhóm cha.
  function eoToggleNode(node) {
    if (eoGroup && node.number) node = eoParentOf(node.key) || node;
    eoToggleKeys(eoKeysOf(node), node.name);
  }

  // Tất cả đã có thì bỏ hết; còn thiếu thì thêm phần thiếu vào cuối danh sách (thứ tự bấm).
  function eoToggleKeys(keys, label) {
    var seg = eoSegment();
    if (!seg || keys.length === 0) return;
    var all = keys.every(function (key) { return seg.members.indexOf(key) !== -1; });
    var members = all ? seg.members.filter(function (key) { return keys.indexOf(key) === -1; })
      : seg.members.concat(keys.filter(function (key) { return seg.members.indexOf(key) === -1; }));
    segApply(VGDTimeline.setMembers(segments, seg.id, members), (all ? 'Đã bỏ ' : 'Đã thêm ') + label + (keys.length > 1 ? ' (' + keys.length + ' cấu kiện)' : '') + (all ? ' khỏi segment.' : ' vào segment.'));
  }

  function enterEditObjects(id) {
    editSeg = id;
    eoGroup = false;
    if (typeof leaveClock === 'function') leaveClock();
    if (segSelected !== id || segSelectedIds().length !== 1) segSelect(id); else renderTimeline();
    setSegPick(true);
    setViewMessage(EO_HELP);
    renderEditObjects();
  }

  function exitEditObjects() {
    if (!editSeg) return;
    editSeg = null;
    eoGroup = false;
    setSegPick(false);
    renderEditObjects();
    setRightTab('settings', false);
    var seg = segSelectedObject();
    if (seg) setStatus('Xong: ' + seg.name + ' có ' + seg.members.filter(function (m) { return typeof m === 'number'; }).length + ' cấu kiện.');
  }

  // Vẽ bảng chọn cấu kiện ở cột phải, tô cây Object và khung 3D.
  function renderEditObjects() {
    var seg = eoSegment();
    var panel = document.getElementById('edit-objects');
    document.querySelector('aside.props').classList.toggle('editing', !!seg);
    panel.hidden = !seg;
    Object.keys(entries).forEach(function (key) {
      var entry = entries[key];
      if (entry.row) entry.row.classList.toggle('in-seg', !!seg && seg.members.indexOf(entry.key) !== -1);
    });
    if (tagList) tagList.classList.toggle('pickable', !!seg);
    if (tree) tree.classList.toggle('pickable', !!seg);
    highlight(null);
    if (!seg) return;
    var kind = VGDSegments.TEMPLATE_NAMES[seg.template] || '';
    document.getElementById('eo-title').textContent = seg.name === kind ? kind : seg.name + ' · ' + kind;
    var groupButton = document.getElementById('eo-group');
    groupButton.setAttribute('aria-pressed', String(eoGroup));
    renderMemberOrder(seg, document.getElementById('eo-order'));
  }

  function eoSetGroup(on) {
    eoGroup = !!on;
    renderEditObjects();
    setViewMessage(eoGroup ? 'Chọn cả nhóm: bấm một cấu kiện là lấy cả nhóm chứa nó · G: tắt' : EO_HELP);
  }

  // Mảnh nằm dưới điểm bấm (gần camera nhất), hoặc null.
  function isPartLocked(part) {
    var item = itemOfPart(part);
    return !!item && !!lockedKeys[item.node.key];
  }

  function partAtPointer(event) {
    if (!view) return null;
    var rect = canvas.getBoundingClientRect();
    var point = new THREE.Vector2((event.clientX - rect.left) / rect.width * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1);
    var raycaster = new THREE.Raycaster();
    raycaster.setFromCamera(point, view.camera);
    var shown = view.parts.filter(function (part) { return part.mesh.visible && !isPartHidden(part) && !isPartLocked(part); });
    var hits = raycaster.intersectObjects(shown.map(function (part) { return part.mesh; }), false);
    if (hits.length === 0) return null;
    return shown.filter(function (part) { return part.mesh === hits[0].object; })[0] || null;
  }

  function itemOfPart(part) {
    if (!part || part.id === null || part.id === undefined) return null;
    return items.filter(function (item) { return item.node.ids.indexOf(part.id) !== -1; })[0] || null;
  }

  function hoverPick(event) {
    var item = itemOfPart(partAtPointer(event));
    highlight(item ? idsOf(item.node) : null);
  }

  // ---------- Khung 3D ----------

  // three.js r187 (từ 0.20.0) đổi cách tính màu và ánh sáng so với r150: tự đổi màu sRGB sang tuyến tính, và đèn theo
  // đơn vị vật lý (tối hơn khoảng π lần với cùng độ sáng). Khung sơ đồ giữ đúng hình như bản r150: tắt tự đổi màu,
  // ghi màu ra không đổi (keepLegacyLook), nhân độ sáng đèn với LIGHT_SCALE. Độ sáng lưu trong model (env.sun,
  // env.ambient) giữ nguyên số cũ.
  var LIGHT_SCALE = Math.PI;
  var SOFT_SHADOW_RADIUS = 3;
  function keepLegacyLook(renderer) {
    renderer.outputColorSpace = THREE.LinearSRGBColorSpace;
    return renderer;
  }

  function createView() {
    if (view) return view;
    if (!window.THREE) {
      setViewMessage('Không tải được thư viện 3D (three.bundle.js).');
      return null;
    }
    THREE.ColorManagement.enabled = false;
    var renderer;
    try {
      renderer = new THREE.WebGLRenderer({ canvas: canvas, antialias: true, alpha: true });
    } catch (error) {
      setViewMessage('Máy này không mở được khung 3D (WebGL): ' + error.message);
      return null;
    }
    keepLegacyLook(renderer);
    renderer.setClearColor(0x000000, 0);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    var scene = new THREE.Scene();
    var ambient = new THREE.AmbientLight(0xffffff, 0.75 * LIGHT_SCALE);
    scene.add(ambient);
    var sun = new THREE.DirectionalLight(0xffffff, 0.7 * LIGHT_SCALE);
    sun.position.set(1, -2, 3);
    sun.shadow.mapSize.set(2048, 2048);
    scene.add(sun);
    scene.add(sun.target);
    // Mặt nhận bóng (chỉ hiện bóng, trong suốt) ở đáy mô hình; chỉ bật khi Đổ bóng.
    var ground = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShadowMaterial({ opacity: 0.22 }));
    ground.receiveShadow = true;
    ground.visible = false;
    scene.add(ground);
    var camera = new THREE.PerspectiveCamera(startFov, 1, 1, 1e7);
    camera.up.set(0, 0, 1); // SketchUp dùng trục Z hướng lên
    view = {
      renderer: renderer,
      scene: scene,
      camera: camera,
      parts: [],
      sun: sun,
      ambient: ambient,
      ground: ground,
      center: new THREE.Vector3(),
      target: new THREE.Vector3(),
      dist: 5000,
      home: 5000,   // độ xa mặc định (xem vừa toàn bộ)
      theta: 0.8,
      phi: 1.1
    };
    bindOrbit();
    resize();
    window.addEventListener('resize', resize);
    // Khung 3D đổi cỡ mà cửa sổ không đổi (mở / đóng Tùy chọn xuất, cửa sổ đổi cỡ nhưng bố cục tính sau): phải đặt lại bộ vẽ, không thì hình bị kéo giãn.
    if (window.ResizeObserver) new ResizeObserver(resize).observe(stage);
    requestAnimationFrame(loop);
    return view;
  }

  function resize() {
    if (!view) return;
    var width = canvas.clientWidth;
    var height = canvas.clientHeight;
    if (!width || !height) return;
    view.renderer.setSize(width, height, false);
    view.camera.aspect = width / height;
    view.camera.updateProjectionMatrix();
    updateFrame();
  }

  // Thao tác xem giống SketchUp: chuột giữa kéo = xoay, Shift + chuột giữa kéo = pan, cuộn = zoom về phía con trỏ,
  // nhấp đúp chuột giữa = xem vừa toàn bộ. Chuột trái chỉ để bấm chọn (khi đặt thứ tự), không xoay.
  var ORBIT_SPEED = 0.008;       // radian mỗi pixel (nhân với tốc độ chuột của bảng Camera)
  // Bảng Camera (nút máy ảnh ở góc khung 3D, như D5): góc nhìn FOV (độ, theo chiều dọc) và tốc độ chuột; nhớ cho lần mở sau.
  var FOV_KEY = 'vgd.render.fov';
  var MOUSE_KEY = 'vgd.render.mouse';
  var FOV_DEFAULT = 35;
  var FOV_MIN = 15;
  var FOV_MAX = 90;
  var MOUSE_MIN = 0.2;
  var MOUSE_MAX = 2;
  var mouseSpeed = 1;
  var startFov = FOV_DEFAULT;
  try {
    var savedFov = Number(window.localStorage.getItem(FOV_KEY));
    if (savedFov >= FOV_MIN && savedFov <= FOV_MAX) startFov = savedFov;
    var savedMouse = Number(window.localStorage.getItem(MOUSE_KEY));
    if (savedMouse >= MOUSE_MIN && savedMouse <= MOUSE_MAX) mouseSpeed = savedMouse;
  } catch (e) { /* bỏ qua */ }
  var orbitPivot = null;         // điểm đang xoay quanh (như D5: điểm trên mô hình dưới con trỏ lúc bấm), null khi không xoay
  var lastPivot = null;          // điểm xoay của lần kéo gần nhất (chỉ để kiểm thử)
  var DOUBLE_CLICK_MS = 400;     // hai lần bấm chuột giữa cách nhau không quá thời gian này là nhấp đúp
  var TWO_PI = Math.PI * 2;

  // Hai trục của màn hình trong không gian 3D và nửa chiều cao / rộng của mặt phẳng đi qua tâm nhìn (ở độ xa hiện tại).
  function viewAxes() {
    var c = view.camera;
    c.updateMatrixWorld();
    var halfHeight = view.dist * Math.tan(c.fov * Math.PI / 360);
    return {
      right: new THREE.Vector3().setFromMatrixColumn(c.matrixWorld, 0),
      up: new THREE.Vector3().setFromMatrixColumn(c.matrixWorld, 1),
      halfHeight: halfHeight,
      halfWidth: halfHeight * c.aspect
    };
  }

  // Xoay quanh tâm nhìn. Góc dọc không bị chặn: qua đỉnh thì camera lật đầu (xem placeCamera), nên chiều kéo ngang phải đảo cho hình vẫn đi theo chuột.
  function orbitView(dx, dy) {
    var speed = ORBIT_SPEED * mouseSpeed;
    var flipped = Math.sin(view.phi) < 0 ? -1 : 1;
    view.theta -= dx * speed * flipped;
    var phi = (view.phi - dy * speed) % TWO_PI;
    view.phi = phi < 0 ? phi + TWO_PI : phi;
  }

  // Ba trục của camera (phải, lên, sau) tính từ góc hiện tại, như placeCamera (kể cả khi lật đầu).
  function cameraBasis() {
    var back = new THREE.Vector3(Math.sin(view.phi) * Math.cos(view.theta), Math.sin(view.phi) * Math.sin(view.theta), Math.cos(view.phi));
    var right = new THREE.Vector3(0, 0, Math.sin(view.phi) < 0 ? -1 : 1).cross(back);
    if (right.lengthSq() < 1e-10) right.set(-Math.sin(view.theta), Math.cos(view.theta), 0);
    right.normalize();
    return { right: right, up: new THREE.Vector3().crossVectors(back, right), back: back };
  }

  // Xoay quanh một điểm (như D5): camera quay như orbitView nhưng điểm pivot đứng yên trên màn hình, không nhảy hình.
  function orbitAround(dx, dy, pivot) {
    if (!pivot) return orbitView(dx, dy);
    var before = cameraBasis();
    var offset = view.target.clone().sub(pivot);
    var a = offset.dot(before.right);
    var b = offset.dot(before.up);
    var c = offset.dot(before.back);
    orbitView(dx, dy);
    var after = cameraBasis();
    view.target.copy(pivot).addScaledVector(after.right, a).addScaledVector(after.up, b).addScaledVector(after.back, c);
  }

  // Điểm xoay khi bắt đầu kéo (như D5): điểm trên mô hình dưới con trỏ; bấm ra nền thì tâm của cấu kiện gần giữa màn hình nhất;
  // không có gì thì tâm nhìn hiện tại.
  function pickPivot(event) {
    var rect = canvas.getBoundingClientRect();
    var point = new THREE.Vector2((event.clientX - rect.left) / rect.width * 2 - 1, -((event.clientY - rect.top) / rect.height) * 2 + 1);
    var raycaster = new THREE.Raycaster();
    view.camera.updateMatrixWorld();
    raycaster.setFromCamera(point, view.camera);
    var shown = view.parts.filter(function (part) { return part.mesh.visible && !isPartHidden(part); });
    var hits = raycaster.intersectObjects(shown.map(function (part) { return part.mesh; }), false);
    if (hits.length) return (lastPivot = hits[0].point.clone());
    var best = null;
    var bestDistance = Infinity;
    shown.forEach(function (part) {
      var center = new THREE.Box3().setFromObject(part.mesh).getCenter(new THREE.Vector3());
      var screen = center.clone().project(view.camera);
      if (screen.z < -1 || screen.z > 1) return;
      var distance = screen.x * screen.x + screen.y * screen.y;
      if (distance < bestDistance) { bestDistance = distance; best = center; }
    });
    return (lastPivot = best || view.target.clone());
  }

  // Dấu điểm xoay trên màn hình trong lúc kéo (như biểu tượng tâm xoay của D5).
  function updatePivotMarker() {
    var marker = document.getElementById('orbit-pivot');
    if (!marker) return;
    if (!orbitPivot) { marker.hidden = true; return; }
    var screen = orbitPivot.clone().project(view.camera);
    marker.hidden = screen.z < -1 || screen.z > 1;
    marker.style.left = ((screen.x + 1) / 2 * canvas.clientWidth) + 'px';
    marker.style.top = ((1 - screen.y) / 2 * canvas.clientHeight) + 'px';
  }

  function setFov(value) {
    var fov = clamp(Math.round(Number(value) || FOV_DEFAULT), FOV_MIN, FOV_MAX);
    view.camera.fov = fov;
    view.camera.updateProjectionMatrix();
    updateFrame();
    try { window.localStorage.setItem(FOV_KEY, String(fov)); } catch (e) { /* bỏ qua */ }
    return fov;
  }

  function setMouseSpeed(value) {
    mouseSpeed = clamp(Math.round((Number(value) || 1) * 10) / 10, MOUSE_MIN, MOUSE_MAX);
    try { window.localStorage.setItem(MOUSE_KEY, String(mouseSpeed)); } catch (e) { /* bỏ qua */ }
    return mouseSpeed;
  }

  function setWalkEye(mm) {
    var eye = clamp(Math.round(Number(mm) || 1600), EYE_MIN, EYE_MAX);
    if (navMode === 'walk' && walkLanded) {
      var position = cameraPosition();
      var feet = walkFeet();
      walkEye = eye;
      walkPlace(position.x, position.y, feet);
    } else {
      walkEye = eye;
    }
    try { window.localStorage.setItem(EYE_KEY, String(walkEye)); } catch (e) { /* bỏ qua */ }
    return walkEye;
  }

  function decimal(value, digits) {
    return value.toFixed(digits).replace('.', ',');
  }

  // Bảng Camera: mở / đóng bằng nút máy ảnh, Esc hoặc bấm ra ngoài.
  function bindCameraPanel() {
    var button = document.getElementById('cam-btn');
    var panel = document.getElementById('cam-panel');
    if (!button || !panel) return;
    var fov = document.getElementById('cam-fov');
    var mouse = document.getElementById('cam-mouse');
    var eye = document.getElementById('cam-eye');
    function show() {
      fov.value = view.camera.fov;
      mouse.value = mouseSpeed;
      eye.value = walkEye / 1000;
      var fovInput = document.getElementById('cam-fov-input');
      if (document.activeElement !== fovInput) fovInput.value = String(Math.round(view.camera.fov));
      document.getElementById('cam-mouse-value').textContent = decimal(mouseSpeed, 1) + '×';
      document.getElementById('cam-eye-value').textContent = decimal(walkEye / 1000, 2) + ' m';
    }
    function setOpen(open) {
      panel.hidden = !open;
      button.setAttribute('aria-expanded', open ? 'true' : 'false');
      if (open) show();
    }
    button.addEventListener('click', function () { setOpen(panel.hidden); });
    fov.addEventListener('input', function () { setFov(fov.value); show(); });
    // Ô nhập số FOV: Enter hoặc rời ô thì áp dụng; ngoài 15 đến 90 thì đưa về giới hạn gần nhất, không phải số thì giữ góc cũ.
    var fovInput = document.getElementById('cam-fov-input');
    function applyFovInput() {
      var value = Number(String(fovInput.value).replace(',', '.'));
      if (fovInput.value.trim() !== '' && isFinite(value)) setFov(value);
      fovInput.blur();
      show();
    }
    fovInput.addEventListener('change', applyFovInput);
    fovInput.addEventListener('keydown', function (event) {
      if (event.key === 'Enter') { event.preventDefault(); applyFovInput(); }
    });
    mouse.addEventListener('input', function () { setMouseSpeed(mouse.value); show(); });
    eye.addEventListener('input', function () { setWalkEye(Number(eye.value) * 1000); show(); });
    document.getElementById('cam-reset').addEventListener('click', function () {
      setFov(FOV_DEFAULT);
      setMouseSpeed(1);
      setWalkEye(1600);
      show();
    });
    document.addEventListener('pointerdown', function (event) {
      if (!panel.hidden && !panel.contains(event.target) && !button.contains(event.target)) setOpen(false);
    });
    document.addEventListener('keydown', function (event) {
      if (event.key === 'Escape' && !panel.hidden) setOpen(false);
    });
  }

  // Pan: dời tâm nhìn trong mặt phẳng màn hình sao cho mô hình ở độ sâu của tâm đi đúng bằng quãng chuột kéo.
  function panView(dx, dy) {
    var axes = viewAxes();
    var perPixel = 2 * axes.halfHeight / Math.max(1, canvas.clientHeight);
    view.target.addScaledVector(axes.right, -dx * perPixel).addScaledVector(axes.up, dy * perPixel);
  }

  // Zoom về phía con trỏ: điểm trên mặt phẳng tâm nhìn đang nằm dưới con trỏ vẫn nằm dưới con trỏ sau khi đổi độ xa.
  function zoomAt(event, factor) {
    var next = clamp(view.dist * factor, 50, 1e6);
    var applied = next / view.dist;
    var rect = canvas.getBoundingClientRect();
    var nx = (event.clientX - rect.left) / Math.max(1, rect.width) * 2 - 1;
    var ny = 1 - (event.clientY - rect.top) / Math.max(1, rect.height) * 2;
    var axes = viewAxes();
    var offset = axes.right.multiplyScalar(nx * axes.halfWidth).addScaledVector(axes.up, ny * axes.halfHeight);
    view.target.addScaledVector(offset, 1 - applied);
    view.dist = next;
  }

  // Xem vừa toàn bộ: tâm nhìn về giữa mô hình, độ xa về mặc định; giữ nguyên góc đang xem.
  function zoomExtents() {
    view.target.copy(view.center);
    view.dist = view.home;
  }

  // Kiểu di chuyển giống D5 Render. Orbit: chuột phải kéo = xoay, Shift + chuột phải = pan, cuộn = zoom về con trỏ.
  // Fly: chuột phải kéo = quay đầu tại chỗ, W A S D = tới / trái / lùi / phải, E / Q = lên / xuống, Shift = nhanh gấp 4,
  // chuột phải + cuộn = chỉnh tốc độ, cuộn = tiến / lùi (Space luôn là phát / dừng). Chuột giữa vẫn dùng như cũ ở cả hai kiểu.
  // Walk (như D5): camera rơi xuống mặt bên dưới, mắt cao 1,6 m (Q / E chỉnh trong 0,8 đến 2,5 m), W A S D đi trên mặt phẳng,
  // không xuyên vật thể (va chạm), tự lên xuống bậc thấp, chuột phải kéo = nhìn quanh, Shift = nhanh gấp 4.
  var NAV_KEY = 'vgd.render.nav';
  var NAV_MODES = ['orbit', 'fly', 'walk'];
  var NAV_NAMES = { orbit: 'Orbit', fly: 'Fly', walk: 'Walk' };
  var navMode = 'orbit';
  try { if (NAV_MODES.indexOf(window.localStorage.getItem(NAV_KEY)) !== -1) navMode = window.localStorage.getItem(NAV_KEY); } catch (e) { /* bỏ qua */ }
  var EYE_KEY = 'vgd.render.eye';
  var EYE_MIN = 800;      // mm, như D5
  var EYE_MAX = 2500;
  var walkEye = 1600;     // chiều cao mắt (mm) ở kiểu Walk
  try { var savedEye = Number(window.localStorage.getItem(EYE_KEY)); if (savedEye >= EYE_MIN && savedEye <= EYE_MAX) walkEye = savedEye; } catch (e) { /* bỏ qua */ }
  var WALK_SPEED = 1400;  // mm mỗi giây khi đi thường
  var WALK_STEP = 400;    // bậc cao tối đa tự bước lên được (mm); cao hơn là vật cản
  var WALK_RADIUS = 250;  // khoảng cách giữ với vật cản (mm)
  var walkLanded = false; // đã rơi xuống mặt sàn sau khi vào Walk (hoặc sau khi mô hình đổi)
  var navKeys = {};       // phím đang giữ (theo event.code)
  var rightDown = false;  // đang giữ chuột phải trên khung 3D
  var pointerOverView = false;
  var flySpeed = 1;       // hệ số tốc độ bay, chỉnh bằng chuột phải + cuộn
  var FLY_BASE = 0.5;     // tốc độ gốc: nửa kích thước mô hình mỗi giây
  var FLY_CODES = { KeyW: 1, KeyA: 1, KeyS: 1, KeyD: 1, KeyQ: 1, KeyE: 1 };

  function cameraPosition() {
    var t = view.target;
    return new THREE.Vector3(
      t.x + view.dist * Math.sin(view.phi) * Math.cos(view.theta),
      t.y + view.dist * Math.sin(view.phi) * Math.sin(view.theta),
      t.z + view.dist * Math.cos(view.phi));
  }

  var NAV_TITLES = {
    orbit: 'Đang ở kiểu Orbit (bấm để chuyển Fly): chuột phải kéo = xoay · Shift + chuột phải = pan · cuộn = zoom về phía con trỏ',
    fly: 'Đang ở kiểu Fly (bấm để chuyển Walk): chuột phải kéo = quay đầu · W A S D = di chuyển · E / Q = lên / xuống · Shift = nhanh · chuột phải + cuộn = chỉnh tốc độ · cuộn = tiến / lùi',
    walk: 'Đang ở kiểu Walk (bấm để chuyển Orbit): đi bộ trên mặt sàn, không xuyên vật thể · chuột phải kéo = nhìn quanh · W A S D = đi · E / Q = nâng / hạ tầm mắt (0,8 đến 2,5 m) · Shift = nhanh · chuột phải + cuộn = chỉnh tốc độ · cuộn = tiến / lùi'
  };

  function setNavMode(mode) {
    navMode = NAV_MODES.indexOf(mode) !== -1 ? mode : 'orbit';
    navKeys = {};
    try { window.localStorage.setItem(NAV_KEY, navMode); } catch (e) { /* bỏ qua */ }
    if (navMode !== 'orbit' && view && Math.sin(view.phi) < 0) { // Fly / Walk không lật đầu: cùng vị trí nhìn, chỉ bỏ lật
      view.phi = TWO_PI - view.phi;
      view.theta += Math.PI;
    }
    walkLanded = false;
    if (navMode === 'walk') walkLand();
    var button = document.getElementById('nav-mode');
    if (button) {
      button.textContent = NAV_NAMES[navMode];
      button.setAttribute('aria-pressed', navMode === 'orbit' ? 'false' : 'true');
      button.title = NAV_TITLES[navMode];
    }
  }

  // ---- Walk ----
  // Vật cản của kiểu Walk: các mảnh đang hiện trong khung 3D.
  function walkMeshes() {
    return view.parts.filter(function (part) { return part.mesh.visible && !isPartHidden(part); }).map(function (part) { return part.mesh; });
  }

  // Cao độ mặt đứng dưới điểm (x, y), tìm từ độ cao top trở xuống; không có gì bên dưới thì là mặt sàn (đáy mô hình).
  function walkGroundAt(x, y, top) {
    var ray = new THREE.Raycaster(new THREE.Vector3(x, y, top), new THREE.Vector3(0, 0, -1));
    var hits = ray.intersectObjects(walkMeshes(), false);
    return hits.length ? Math.max(hits[0].point.z, view.floor) : view.floor;
  }

  // Đặt camera đứng trên mặt (tâm nhìn dời theo, hướng nhìn giữ nguyên).
  function walkPlace(x, y, feet) {
    var offset = view.target.clone().sub(cameraPosition());
    view.target.set(x, y, feet + walkEye).add(offset);
  }

  // Cao độ chân hiện tại (camera trừ tầm mắt).
  function walkFeet() {
    return cameraPosition().z - walkEye;
  }

  // Vào Walk: rơi xuống mặt ngay dưới camera (như D5), nhìn ngang. Chưa có mô hình thì chờ.
  function walkLand() {
    if (!view || view.floor === undefined) return;
    walkLanded = true;
    var position = cameraPosition();
    var feet = walkGroundAt(position.x, position.y, position.z);
    view.phi = Math.PI / 2;
    view.dist = Math.min(view.dist, Math.max(view.span || 1000, 1000));
    var t = view.target;
    t.set(
      position.x - view.dist * Math.cos(view.theta),
      position.y - view.dist * Math.sin(view.theta),
      position.z);
    walkPlace(position.x, position.y, feet);
  }

  // Có vật cản trên đường đi một đoạn len theo hướng dir (vector ngang đã chuẩn hóa) không: dò ở ngang mắt và ngang gối (trên bậc).
  function walkBlocked(position, dir, len) {
    var meshes = walkMeshes();
    var feet = position.z - walkEye;
    return [position.z, feet + WALK_STEP + 1].some(function (z) {
      var ray = new THREE.Raycaster(new THREE.Vector3(position.x, position.y, z), dir, 0, len + WALK_RADIUS);
      return ray.intersectObjects(meshes, false).length > 0;
    });
  }

  // Đi một đoạn (mm) theo hướng ngang dir; vướng thì thử trượt dọc từng trục (đi men theo tường).
  function walkStep(dir, len) {
    if (!walkLanded) walkLand();
    if (len <= 0 || !walkLanded) return;
    var position = cameraPosition();
    var tries = [dir, new THREE.Vector3(Math.sign(dir.x), 0, 0), new THREE.Vector3(0, Math.sign(dir.y), 0)];
    for (var i = 0; i < tries.length; i++) {
      var d = tries[i];
      if (d.lengthSq() === 0) continue;
      var step = i === 0 ? len : len * Math.abs(i === 1 ? dir.x : dir.y);
      if (step < 1e-6 || walkBlocked(position, d, step)) continue;
      var x = position.x + d.x * step;
      var y = position.y + d.y * step;
      walkPlace(x, y, walkGroundAt(x, y, walkFeet() + WALK_STEP));
      return;
    }
  }

  function walkForward() {
    var forward = view.target.clone().sub(cameraPosition());
    forward.z = 0;
    if (forward.lengthSq() < 1e-8) forward.set(Math.cos(view.theta + Math.PI), Math.sin(view.theta + Math.PI), 0);
    return forward.normalize();
  }

  function walkMove(dt) {
    if (!walkLanded) walkLand();
    if (!walkLanded) return;
    var x = (navKeys.KeyD ? 1 : 0) - (navKeys.KeyA ? 1 : 0);
    var y = (navKeys.KeyW ? 1 : 0) - (navKeys.KeyS ? 1 : 0);
    var z = (navKeys.KeyE ? 1 : 0) - (navKeys.KeyQ ? 1 : 0);
    if (z) {
      var eye = clamp(walkEye + z * 800 * Math.min(dt, 0.1), EYE_MIN, EYE_MAX);
      if (eye !== walkEye) {
        var position = cameraPosition();
        var feet = walkFeet();
        walkEye = eye;
        walkPlace(position.x, position.y, feet);
        setStatus('Tầm mắt: ' + (walkEye / 1000).toFixed(2).replace('.', ',') + ' m');
        try { window.localStorage.setItem(EYE_KEY, String(Math.round(walkEye))); } catch (e) { /* bỏ qua */ }
      }
    }
    if (!x && !y) return;
    var factor = navKeys.ShiftLeft || navKeys.ShiftRight ? 4 : 1;
    var forward = walkForward();
    var right = new THREE.Vector3(forward.y, -forward.x, 0);
    var dir = forward.multiplyScalar(y).add(right.multiplyScalar(x)).normalize();
    walkStep(dir, WALK_SPEED * flySpeed * factor * Math.min(dt, 0.1));
  }

  // Fly: quay đầu tại chỗ, camera đứng yên, tâm nhìn dời theo hướng mới.
  function lookView(dx, dy) {
    var position = cameraPosition();
    orbitView(dx, dy);
    view.phi = clamp(view.phi, 0.05, Math.PI - 0.05);
    var t = view.target;
    t.set(
      position.x - view.dist * Math.sin(view.phi) * Math.cos(view.theta),
      position.y - view.dist * Math.sin(view.phi) * Math.sin(view.theta),
      position.z - view.dist * Math.cos(view.phi));
  }

  // Dời camera (và tâm nhìn theo) dọc hướng nhìn: tiến = dương.
  function dolly(amount) {
    var forward = view.target.clone().sub(cameraPosition()).normalize();
    view.target.addScaledVector(forward, amount);
  }

  function flyMove(dt) {
    if (navMode === 'walk' && view) return walkMove(dt);
    if (navMode !== 'fly' || !view) return;
    var x = (navKeys.KeyD ? 1 : 0) - (navKeys.KeyA ? 1 : 0);
    var y = (navKeys.KeyW ? 1 : 0) - (navKeys.KeyS ? 1 : 0);
    var z = (navKeys.KeyE ? 1 : 0) - (navKeys.KeyQ ? 1 : 0);
    if (!x && !y && !z) return;
    var factor = 1;
    var shift = navKeys.ShiftLeft || navKeys.ShiftRight;
    if (shift) factor = 4;
    var step = (view.span || 1000) * FLY_BASE * flySpeed * factor * Math.min(dt, 0.1);
    var forward = view.target.clone().sub(cameraPosition()).normalize();
    var right = new THREE.Vector3().crossVectors(forward, new THREE.Vector3(0, 0, 1));
    if (right.lengthSq() < 1e-8) right.set(1, 0, 0); else right.normalize();
    view.target.addScaledVector(forward, y * step).addScaledVector(right, x * step).addScaledVector(new THREE.Vector3(0, 0, 1), z * step);
  }

  function flyKey(event) {
    if (navMode === 'orbit') return;
    var down = event.type === 'keydown';
    var code = event.code;
    if (!FLY_CODES[code] && code !== 'ShiftLeft' && code !== 'ShiftRight') return;
    if (!down) { delete navKeys[code]; return; }
    if (event.ctrlKey || event.altKey || event.metaKey || typingTarget(event.target)) return;
    if (!rightDown && !pointerOverView) return;
    navKeys[code] = true;
    if (FLY_CODES[code]) event.preventDefault();
  }
  document.addEventListener('keydown', flyKey);
  document.addEventListener('keyup', flyKey);
  window.addEventListener('blur', function () { navKeys = {}; rightDown = false; });

  function bindOrbit() {
    var drag = null;     // đang giữ chuột giữa: {x, y, startX, startY, moved}
    var rdrag = null;    // đang giữ chuột phải: {x, y}
    var press = null;    // đang giữ chuột trái (để biết là bấm hay kéo)
    var lastClick = null; // lần bấm chuột giữa gần nhất mà không kéo: {time, x, y}; hai lần bấm liền nhau là nhấp đúp
    // Chuột giữa mặc định bật cuộn tự động của trình duyệt: chặn.
    canvas.addEventListener('mousedown', function (event) { if (event.button === 1) event.preventDefault(); });
    canvas.addEventListener('auxclick', function (event) { if (event.button === 1) event.preventDefault(); });
    canvas.addEventListener('pointerdown', function (event) {
      if (event.button === 1) {
        event.preventDefault();
        drag = { x: event.clientX, y: event.clientY, startX: event.clientX, startY: event.clientY, moved: false, pivot: pickPivot(event) };
        canvas.setPointerCapture(event.pointerId);
      } else if (event.button === 2) {
        event.preventDefault();
        rdrag = { x: event.clientX, y: event.clientY, pivot: navMode === 'orbit' ? pickPivot(event) : null };
        rightDown = true;
        canvas.setPointerCapture(event.pointerId);
      } else if (event.button === 0) {
        press = { startX: event.clientX, startY: event.clientY, moved: false };
        canvas.setPointerCapture(event.pointerId);
      }
    });
    canvas.addEventListener('contextmenu', function (event) { event.preventDefault(); });
    canvas.addEventListener('pointerenter', function () { pointerOverView = true; });
    canvas.addEventListener('pointerleave', function () { pointerOverView = false; });
    canvas.addEventListener('pointermove', function (event) {
      if (rdrag) {
        var rx = event.clientX - rdrag.x;
        var ry = event.clientY - rdrag.y;
        if (navMode !== 'orbit') lookView(rx, ry);
        else if (event.shiftKey) { orbitPivot = null; panView(rx, ry); }
        else { orbitPivot = rdrag.pivot; orbitAround(rx, ry, rdrag.pivot); }
        rdrag.x = event.clientX;
        rdrag.y = event.clientY;
      } else if (drag) {
        var dx = event.clientX - drag.x;
        var dy = event.clientY - drag.y;
        if (Math.hypot(event.clientX - drag.startX, event.clientY - drag.startY) > 4) drag.moved = true;
        if (event.shiftKey) { orbitPivot = null; panView(dx, dy); }
        else { if (drag.moved) orbitPivot = drag.pivot; orbitAround(dx, dy, drag.pivot); }
        drag.x = event.clientX;
        drag.y = event.clientY;
      } else if (press) {
        if (Math.hypot(event.clientX - press.startX, event.clientY - press.startY) > 4) press.moved = true;
      } else if (segPick) {
        hoverPick(event);
      }
    });
    canvas.addEventListener('pointerup', function (event) {
      if (event.button === 2) {
        rdrag = null;
        rightDown = false;
        orbitPivot = null;
      } else if (event.button === 1) {
        // Nhấp đúp = hai lần bấm (không kéo) liền nhau, nhận ở lần nhả thứ hai: bấm xong rồi kéo ngay không bị coi là nhấp đúp.
        var now = performance.now();
        if (drag && !drag.moved) {
          if (lastClick && now - lastClick.time < DOUBLE_CLICK_MS && Math.hypot(event.clientX - lastClick.x, event.clientY - lastClick.y) < 6) {
            lastClick = null;
            zoomExtents();
          } else {
            lastClick = { time: now, x: event.clientX, y: event.clientY };
          }
        } else {
          lastClick = null;
        }
        drag = null;
        orbitPivot = null;
      } else if (event.button === 0) {
        var finished = press;
        press = null;
        if (segPick && finished && !finished.moved) segPickAt(event);
      }
    });
    canvas.addEventListener('pointercancel', function () { drag = null; press = null; rdrag = null; rightDown = false; orbitPivot = null; });
    canvas.addEventListener('wheel', function (event) {
      event.preventDefault();
      if (navMode !== 'orbit') {
        if (rightDown) flySpeed = clamp(flySpeed * Math.exp(-event.deltaY * 0.002), 0.1, 10);
        else if (navMode === 'walk') walkStep(event.deltaY < 0 ? walkForward() : walkForward().negate(), Math.abs(event.deltaY) * 2);
        else dolly(-event.deltaY * 0.002 * (view.span || 1000) * 0.25);
      } else {
        zoomAt(event, Math.exp(event.deltaY * 0.001));
      }
    }, { passive: false });
    var navButton = document.getElementById('nav-mode');
    if (navButton) navButton.addEventListener('click', function () { setNavMode(NAV_MODES[(NAV_MODES.indexOf(navMode) + 1) % NAV_MODES.length]); });
    setNavMode(navMode);
    bindCameraPanel();
  }

  function placeCamera() {
    var c = view.camera;
    var t = view.target;
    var d = view.dist;
    c.position.set(
      t.x + d * Math.sin(view.phi) * Math.cos(view.theta),
      t.y + d * Math.sin(view.phi) * Math.sin(view.theta),
      t.z + d * Math.cos(view.phi)
    );
    c.up.set(0, 0, Math.sin(view.phi) < 0 ? -1 : 1); // qua đỉnh (góc dọc quá 180 độ) thì camera lật đầu: giữ hình liền mạch
    c.lookAt(t);
  }

  // Các nhóm có số nhãn (theo thứ tự cây).
  function numberedNodes(nodes, out) {
    nodes.forEach(function (node) {
      if (node.number) out.push(node);
      numberedNodes(node.children || [], out);
    });
    return out;
  }

  // ---------- Bảng màu, kiểu vẽ, chất lượng video ----------

  function defaultExportSettings() {
    return { palette: 'default', style: 'solid', hot: null, label: null, transparent: false, skin: true, quality: 'fast',
      aspect: '16:9', frame: true, arrows: true,
      timing: { mode: 'overlap', fly: 0.7, gap: 0.35, hold: 2 }, // mặc định giữ đúng tốc độ các bản trước
      custom: { width: 1920, height: 1080, fps: 30, mbps: 8 },
      guide: { mode: 'corners', weight: 'normal', dash: 'normal' } };
  }

  function validColor(value) {
    return typeof value === 'string' && /^#[0-9a-f]{6}$/i.test(value) ? value.toLowerCase() : null;
  }

  // Kích thước hợp lệ: số nguyên chẵn (bộ mã hóa video yêu cầu) trong [SIZE_MIN, SIZE_MAX]; không phải số thì dùng fallback.
  function clampSize(value, fallback) {
    var number = Number(value);
    if (!isFinite(number) || value === null || value === '') number = fallback;
    return clamp(Math.round(number / 2) * 2, SIZE_MIN, SIZE_MAX);
  }

  // Số giây hợp lệ trong [min, max], làm tròn 0,01; không phải số thì dùng fallback.
  function clampSeconds(value, fallback, min, max) {
    var number = Number(value);
    if (!isFinite(number) || value === null || value === '' || value === undefined) number = fallback;
    return Math.round(clamp(number, min, max) * 100) / 100;
  }

  function sanitizeExport(raw) {
    var d = defaultExportSettings();
    var tm = raw.timing || {};
    var c = raw.custom || {};
    var g = raw.guide || {};
    var aspect = raw.aspect !== undefined ? raw.aspect : c.aspect; // bản cũ lưu tỉ lệ trong custom
    aspect = Object.prototype.hasOwnProperty.call(ASPECTS, aspect) ? aspect : d.aspect;
    var width = clampSize(c.width, d.custom.width);
    var height = clampSize(c.height, d.custom.height);
    var ratio = ASPECTS[aspect];
    if (ratio) { // tỉ lệ cố định thì kích thước nhập tay luôn khớp tỉ lệ
      height = clampSize(width * ratio[1] / ratio[0]);
      width = clampSize(height * ratio[0] / ratio[1]);
    }
    return {
      palette: PALETTES[raw.palette] ? raw.palette : d.palette,
      style: DRAW_STYLES.indexOf(raw.style) !== -1 ? raw.style : d.style,
      hot: validColor(raw.hot),
      label: validColor(raw.label),
      transparent: raw.transparent === true,
      skin: raw.skin !== false,
      quality: QUALITY[raw.quality] || raw.quality === 'custom' ? raw.quality : d.quality,
      aspect: aspect,
      frame: raw.frame !== false,
      arrows: raw.arrows !== false,
      timing: {
        mode: tm.mode === 'sequence' ? 'sequence' : 'overlap',
        fly: clampSeconds(tm.fly, d.timing.fly, 0.2, 10),
        gap: clampSeconds(tm.gap, d.timing.gap, 0, 10),
        hold: clampSeconds(tm.hold, d.timing.hold, 0, 10)
      },
      custom: {
        width: width,
        height: height,
        fps: Number(c.fps) === 60 ? 60 : 30,
        mbps: BITRATES.indexOf(Number(c.mbps)) !== -1 ? Number(c.mbps) : d.custom.mbps
      },
      guide: {
        mode: GUIDE_MODES.indexOf(g.mode) !== -1 ? g.mode : d.guide.mode,
        weight: Object.prototype.hasOwnProperty.call(GUIDE_WEIGHTS, g.weight) ? g.weight : d.guide.weight,
        dash: Object.prototype.hasOwnProperty.call(GUIDE_DASHES, g.dash) ? g.dash : d.guide.dash
      }
    };
  }

  function loadExportSettings() {
    try {
      var raw = JSON.parse(window.localStorage.getItem(EXPORT_KEY) || 'null');
      if (raw) return sanitizeExport(raw);
    } catch (e) { /* không đọc được thì dùng mặc định */ }
    return defaultExportSettings();
  }

  function saveExportSettings() {
    try { window.localStorage.setItem(EXPORT_KEY, JSON.stringify(exportSettings)); } catch (e) { /* bỏ qua */ }
  }

  // Màu đang dùng: bảng màu đã chọn, ghi đè bằng màu ván đang lắp và màu nhãn riêng nếu có.
  function effectiveColors() {
    var colors = Object.assign({}, PALETTES[exportSettings.palette] || PALETTES.default);
    if (exportSettings.hot) colors.hot = parseInt(exportSettings.hot.slice(1), 16);
    if (exportSettings.label) colors.border = exportSettings.label;
    return colors;
  }

  function hexString(number) {
    return '#' + ('000000' + number.toString(16)).slice(-6);
  }

  // Thời gian lắp đang dùng: fly = một cấu kiện bay vào; stagger = từ lúc bước này bắt đầu tới lúc bước sau bắt đầu
  // (nối tiếp: bay xong + nghỉ; chồng lên nhau: khoảng cách đặt tay); hold = giữ hình cuối video.
  function timing() {
    var t = exportSettings.timing;
    return { fly: t.fly, stagger: t.mode === 'sequence' ? t.fly + t.gap : t.gap, hold: t.hold };
  }

  // Thời gian phát lắp ráp n bước (giây), và của video (thêm giữ hình cuối).
  function playSeconds(n, tm) {
    return n > 0 ? (n - 1) * tm.stagger + tm.fly : 0;
  }

  function secondsText(value) {
    return String(Math.round(value * 100) / 100).replace('.', ',');
  }

  function updateTimingSummary() {
    var n = view ? stepOrders().length : 0;
    if (n === 0) {
      timingSummary.textContent = 'Chưa có bước lắp nào để tính thời lượng.';
      return;
    }
    var tm = timing();
    var play = playSeconds(n, tm);
    timingSummary.textContent = n + ' bước: phát lắp ráp ' + secondsText(play) + ' giây, video ' + secondsText(play + tm.hold) + ' giây.';
  }

  // Tỉ lệ rộng / cao của khung xuất (ảnh và video dùng chung). Tự do: theo kích thước nhập tay.
  function exportRatio() {
    var ratio = ASPECTS[exportSettings.aspect];
    return ratio ? ratio[0] / ratio[1] : exportSettings.custom.width / exportSettings.custom.height;
  }

  // Kích thước ảnh xuất: cạnh dài IMAGE_LONG_SIDE, cạnh kia theo tỉ lệ (làm tròn chẵn).
  function imageSize() {
    var r = exportRatio();
    var long = IMAGE_LONG_SIDE;
    return r >= 1 ? { width: long, height: Math.max(2, Math.round(long / r / 2) * 2) }
      : { width: Math.max(2, Math.round(long * r / 2) * 2), height: long };
  }

  // Kích thước, số khung hình và bitrate video theo mức chất lượng đang chọn và tỉ lệ khung.
  // Mức dựng sẵn lấy cạnh ngắn = 720 / 1080 / 1440 px, cạnh dài theo tỉ lệ (16:9 cho đúng 1280 x 720, 1920 x 1080...).
  function videoSettings() {
    var custom = exportSettings.quality === 'custom';
    return videoSettingsOf(custom ? exportSettings.custom : QUALITY[exportSettings.quality], custom);
  }

  // Cỡ, khung/giây, bitrate của một mức chất lượng (dựng sẵn hoặc tùy chọn) theo tỉ lệ khung đang chọn.
  function videoSettingsOf(base, custom) {
    var width = base.width;
    var height = base.height;
    if (!custom) {
      var r = exportRatio();
      if (r >= 1) width = clampSize(base.height * r);
      else { width = base.height; height = clampSize(base.height / r); }
    }
    return { width: width, height: height, fps: base.fps === 60 ? 60 : 30, bps: base.mbps * 1000000 };
  }

  function makeMaterial() {
    var options = { color: palette.face, side: THREE.DoubleSide };
    if (exportSettings.style === 'flat') return new THREE.MeshBasicMaterial(options);
    if (exportSettings.style === 'wire') {
      options.visible = false; // chỉ vẽ cạnh; mảnh vẫn bấm chọn được (tia chọn không xét visible)
      return new THREE.MeshBasicMaterial(options);
    }
    return new THREE.MeshLambertMaterial(options);
  }

  // Tô một mảnh. Kiểu Khung cạnh không có mặt để tô nên màu tô (đang lắp, đã lắp) đổi sang màu cạnh.
  // Màu và texture của SketchUp (part.skin: mảng vật liệu, phần tử cuối là vật liệu theo bảng màu cho chỗ chưa tô) chỉ dùng khi mảnh
  // đang ở màu thường (palette.face): mảnh đang tô nổi bật (đang lắp) vẫn tô một màu. Kiểu Khung cạnh không có mặt nên không dùng.
  function skinActive() {
    return exportSettings.skin && exportSettings.style !== 'wire';
  }

  function paintPart(part, hex) {
    part.material.color.setHex(hex);
    part.mesh.material = part.skin && skinActive() && hex === palette.face ? part.skin : part.material;
    part.edges.material.color.setHex(exportSettings.style === 'wire' && hex !== palette.face ? hex : palette.edge);
  }

  function setCssVar(name, value) {
    if (value) stage.style.setProperty(name, value);
    else stage.style.removeProperty(name);
  }

  // Áp dụng bảng màu và kiểu vẽ cho khung 3D (ảnh và video đọc palette / exportSettings lúc xuất).
  // rebuild = true khi đổi kiểu vẽ (phải đổi vật liệu); chỉ đổi màu thì tô lại là đủ.
  function applyAppearance(rebuild) {
    palette = effectiveColors();
    stage.style.background = palette.viewBg || '';
    setCssVar('--tag-bg', palette.viewTag ? palette.tagBg : '');
    setCssVar('--tag-text', palette.viewTag ? palette.tagText : '');
    setCssVar('--tag-border', palette.viewTag || exportSettings.label ? palette.border : '');
    var dash = GUIDE_DASHES[exportSettings.guide.dash];
    setCssVar('--guide-color', palette.guide);
    setCssVar('--guide-width', GUIDE_WEIGHTS[exportSettings.guide.weight] + 'px');
    setCssVar('--guide-dash', dash[0] + 'px ' + dash[1] + 'px');
    if (!view) return;
    view.parts.forEach(function (part) {
      if (rebuild) {
        var old = part.material;
        part.material = makeMaterial();
        part.mesh.material = part.material;
        old.dispose();
        if (part.skin) {
          disposeSkin(part);
          part.skin = buildSkin(part);
        }
      }
      paintPart(part, palette.face);
    });
    highlight(null);
  }

  function syncExportControls() {
    paletteSelect.value = exportSettings.palette;
    styleSelect.value = exportSettings.style;
    colorHot.value = hexString(palette.hot);
    colorLabel.value = validColor(palette.border) || '#b48963';
    transparentBox.checked = exportSettings.transparent;
    skinBox.checked = exportSettings.skin;
    qualitySelect.value = exportSettings.quality;
    var custom = exportSettings.custom;
    customVideo.hidden = exportSettings.quality !== 'custom';
    aspectSelect.value = exportSettings.aspect;
    frameSwitch.setAttribute('aria-checked', String(exportSettings.frame));
    widthInput.value = String(custom.width);
    heightInput.value = String(custom.height);
    fpsSelect.value = String(custom.fps);
    mbpsSelect.value = String(custom.mbps);
    var tm = exportSettings.timing;
    flyInput.value = secondsText(tm.fly);
    modeSelect.value = tm.mode;
    gapInput.value = secondsText(tm.gap);
    holdInput.value = secondsText(tm.hold);
    gapLabel.textContent = tm.mode === 'sequence' ? 'Nghỉ giữa hai bước (giây)' : 'Bước sau bắt đầu sau (giây)';
    arrowsSwitch.setAttribute('aria-checked', String(exportSettings.arrows));
    updateTimingSummary();
    guideModeSelect.value = exportSettings.guide.mode;
    guideWeightSelect.value = exportSettings.guide.weight;
    guideDashSelect.value = exportSettings.guide.dash;
    guideWeightSelect.disabled = guideDashSelect.disabled = exportSettings.guide.mode === 'off';
    var v = videoSettings();
    videoSummary.textContent = v.width + ' × ' + v.height + ', ' + v.fps + ' khung/giây, ' + v.bps / 1000000 + ' Mbps';
  }

  // Đổi cài đặt xuất (một phần), kiểm tra lại, lưu, và cập nhật giao diện cùng khung 3D.
  function applyExport(next) {
    var merged = Object.assign({}, exportSettings, next);
    if (next.custom) merged.custom = Object.assign({}, exportSettings.custom, next.custom);
    if (next.guide) merged.guide = Object.assign({}, exportSettings.guide, next.guide);
    if (next.timing) merged.timing = Object.assign({}, exportSettings.timing, next.timing);
    var styleChanged = merged.style !== exportSettings.style;
    exportSettings = sanitizeExport(merged);
    saveExportSettings();
    applyAppearance(styleChanged);
    syncExportControls();
    updateFrame();
    if (styleChanged && view) updateLabels();
  }

  // Đổi rộng hoặc cao: nếu tỉ lệ không phải Tự do thì cạnh kia đổi theo.
  function changeVideoSize(which) {
    var input = which === 'width' ? widthInput : heightInput;
    var text = input.value.trim();
    if (!/^\d+$/.test(text)) { syncExportControls(); return; }
    var custom = exportSettings.custom;
    var ratio = ASPECTS[exportSettings.aspect];
    var width = custom.width;
    var height = custom.height;
    if (which === 'width') {
      width = clampSize(text);
      if (ratio) {
        height = clampSize(width * ratio[1] / ratio[0]);
        width = clampSize(height * ratio[0] / ratio[1]); // nếu cao bị chặn ở giới hạn thì rộng theo lại
      }
    } else {
      height = clampSize(text);
      if (ratio) {
        width = clampSize(height * ratio[0] / ratio[1]);
        height = clampSize(width * ratio[1] / ratio[0]);
      }
    }
    applyExport({ custom: { width: width, height: height } });
  }

  // Đổi tỉ lệ khung xuất. Chọn Tự do thì chuyển sang chất lượng Tùy chọn để nhập kích thước.
  function changeFrameAspect() {
    var next = { aspect: aspectSelect.value };
    if (next.aspect === 'free') next.quality = 'custom';
    applyExport(next);
  }

  // Vẽ khung tỉ lệ xuất lên khung 3D: hình chữ nhật đúng tỉ lệ, căn giữa, vừa khung 3D; phần ngoài khung tối đi.
  function updateFrame() {
    var size = imageSize();
    EXPORT_W = size.width;
    EXPORT_H = size.height;
    var W = stage.clientWidth;
    var H = stage.clientHeight;
    frameBox.hidden = !exportSettings.frame || !W || !H;
    if (frameBox.hidden) return;
    var r = exportRatio();
    var pad = 10;
    var w = Math.max(20, Math.min(W - 2 * pad, (H - 2 * pad) * r));
    var h = w / r;
    frameBox.style.width = w + 'px';
    frameBox.style.height = h + 'px';
    frameBox.style.left = (W - w) / 2 + 'px';
    frameBox.style.top = (H - h) / 2 + 'px';
    var ratio = ASPECTS[exportSettings.aspect];
    frameLabel.textContent = ratio ? ratio[0] + ':' + ratio[1] : 'Tự do';
  }

  // ---------- Đường guide nét đứt ----------

  // Điểm 3D ra tọa độ màn hình W x H (px); trả về null nếu nằm sau camera hoặc ngoài khoảng nhìn.
  function toScreen(point, camera, W, H) {
    var projected = point.clone().project(camera);
    if (projected.z < -1 || projected.z > 1) return null;
    return { x: (projected.x + 1) / 2 * W, y: (1 - projected.y) / 2 * H };
  }

  // Bốn góc "lồi" của hộp bao một mảnh khi nhìn từ camera: góc ở cực trái, cực phải, cực trên, cực dưới trên màn hình (theo vị trí LẮP, nên không đổi khi mảnh bay).
  function silhouetteCorners(part, camera, W, H) {
    var box = part.geometry.boundingBox;
    var corners = [];
    [box.min.x, box.max.x].forEach(function (x) {
      [box.min.y, box.max.y].forEach(function (y) {
        [box.min.z, box.max.z].forEach(function (z) { corners.push(new THREE.Vector3(x, y, z)); });
      });
    });
    var placed = corners.map(function (corner) { return toScreen(corner.clone().add(part.center), camera, W, H); });
    var chosen = [];
    [['x', -1], ['x', 1], ['y', -1], ['y', 1]].forEach(function (rule) {
      var best = -1;
      placed.forEach(function (point, i) {
        if (!point) return;
        if (best === -1 || (point[rule[0]] - placed[best][rule[0]]) * rule[1] > 0) best = i;
      });
      if (best !== -1 && chosen.indexOf(best) === -1) chosen.push(best);
    });
    return chosen.map(function (i) { return corners[i].clone().add(part.center); }); // tọa độ thế giới, ở vị trí lắp
  }

  // Các đoạn guide trên màn hình W x H: mỗi đoạn nối điểm của mảnh ở vị trí ĐANG TÁCH về cùng điểm ở vị trí LẮP. Mảnh ẩn hoặc đã ở chỗ lắp thì không có.
  function guideSegments(camera, W, H, partsList) {
    var mode = exportSettings.guide.mode;
    var segments = [];
    if (mode === 'off') return segments;
    partsList.forEach(function (part) {
      if (!part.mesh.visible) return;
      var offset = part.mesh.position.clone().sub(part.center);
      if (offset.lengthSq() < 1e-6) return;
      var points = mode === 'center' ? [part.center.clone()] : silhouetteCorners(part, camera, W, H);
      points.forEach(function (home) {
        var away = home.clone().add(offset);
        var a = toScreen(away, camera, W, H);
        var b = toScreen(home, camera, W, H);
        if (!a || !b || Math.hypot(a.x - b.x, a.y - b.y) < 4) return;
        segments.push({ x1: a.x, y1: a.y, x2: b.x, y2: b.y });
      });
    });
    return segments;
  }

  // Cập nhật đường guide trong khung 3D (mỗi khung hình).
  function updateGuides() {
    var shownParts = view ? (hideActive() ? view.parts.filter(function (part) { return !isPartHidden(part); }) : view.parts) : [];
    var segments = view ? guideSegments(view.camera, canvas.clientWidth, canvas.clientHeight, shownParts) : [];
    while (guideLines.length < segments.length) {
      var line = svgElement('line');
      guideLayer.append(line);
      guideLines.push(line);
    }
    guideLines.forEach(function (line, i) {
      if (i >= segments.length) {
        if (line.style.display !== 'none') line.style.display = 'none';
        return;
      }
      line.style.display = '';
      line.setAttribute('x1', segments[i].x1);
      line.setAttribute('y1', segments[i].y1);
      line.setAttribute('x2', segments[i].x2);
      line.setAttribute('y2', segments[i].y2);
    });
  }

  // Vẽ đường guide lên ảnh hoặc khung video W x H, cỡ u như nhãn. Trả về số đoạn, tổng độ dài (px), độ đậm, nét và màu đã dùng.
  function drawGuides(ctx, camera, partsList, W, H, u) {
    var segments = guideSegments(camera, W, H, partsList);
    var weight = GUIDE_WEIGHTS[exportSettings.guide.weight] * u;
    var dash = GUIDE_DASHES[exportSettings.guide.dash].map(function (d) { return d * u; });
    var result = { count: segments.length, length: 0, width: weight, dash: dash, color: palette.guide };
    if (segments.length === 0) return result;
    ctx.save();
    ctx.strokeStyle = palette.guide;
    ctx.lineWidth = weight;
    ctx.setLineDash(dash);
    ctx.beginPath();
    segments.forEach(function (segment) {
      ctx.moveTo(segment.x1, segment.y1);
      ctx.lineTo(segment.x2, segment.y2);
      result.length += Math.hypot(segment.x1 - segment.x2, segment.y1 - segment.y2);
    });
    ctx.stroke();
    ctx.restore();
    return result;
  }

  // ---------- Hiển thị số: công tắc, 3 kiểu nhãn, bố trí tránh chồng nhau ----------

  function loadNumberSettings() {
    var saved = { on: true, style: 'dot' };
    try {
      var raw = JSON.parse(window.localStorage.getItem(NUMBER_KEY) || 'null');
      if (raw) {
        saved.on = raw.on !== false;
        if (NUMBER_STYLES.indexOf(raw.style) !== -1) saved.style = raw.style;
      }
    } catch (e) { /* không đọc được thì dùng mặc định */ }
    return saved;
  }

  function saveNumberSettings() {
    try { window.localStorage.setItem(NUMBER_KEY, JSON.stringify(numberSettings)); } catch (e) { /* bỏ qua */ }
  }

  function applyNumbers(next) {
    numberSettings = { on: !!next.on, style: NUMBER_STYLES.indexOf(next.style) !== -1 ? next.style : 'dot' };
    numbersSwitch.setAttribute('aria-checked', String(numberSettings.on));
    numberStyleSelect.value = numberSettings.style;
    numberStyleSelect.disabled = !numberSettings.on;
    saveNumberSettings();
    if (view) updateLabels();
  }

  // Chữ trên nhãn: chỉ số, hoặc "số. tên" (tên dài thì cắt).
  function labelText(point, style) {
    if (style === 'dot') return String(point.number);
    var name = String(point.name || '');
    if (name.length > NAME_MAX) name = name.slice(0, NAME_MAX - 1) + '…';
    return point.number + '. ' + name;
  }

  var measureContext = document.createElement('canvas').getContext('2d');
  var widthCache = {};
  function textWidth(text, font) {
    var key = font + '|' + text;
    if (widthCache[key] === undefined) {
      measureContext.font = font;
      widthCache[key] = measureContext.measureText(text).width;
    }
    return widthCache[key];
  }

  // Bố trí các nhãn trên khung W x H (đơn vị u: 1 = khung 3D, 2 = ảnh xuất, 1,3 = video).
  // points: {x, y, number, name}: điểm neo trên màn hình, kèm {rx, ry} (nếu có) là điểm dùng để SẮP XẾP nhãn; không có thì dùng x, y.
  // Trả về mỗi nhãn {text, lx, ly, w, h, ax, ay, leader, side, ex, ey}: lx/ly là tâm nhãn, (ax, ay) là điểm neo, (ex, ey) là đầu đường nối ở mép nhãn.
  // Kiểu chấm và "số. tên": nhãn đặt ngay tại điểm neo. Kiểu có đường dẫn: nhãn xếp thành HAI CỘT sát mép trái / phải khung và đứng yên,
  // chỉ đường nối và chấm chạy theo cấu kiện (xem layoutSides). avoid {x, y, w, h}: vùng nhãn không được che (thanh điều khiển ở góc trên trái khung 3D).
  function layoutLabels(points, style, W, H, u, family, avoid) {
    var font = 'bold ' + (12 * u) + 'px ' + family;
    var h = 22 * u;
    var boxes = points.map(function (p) {
      var text = labelText(p, style);
      return { text: text, ax: p.x, ay: p.y, rx: p.rx === undefined ? p.x : p.rx, ry: p.ry === undefined ? p.y : p.ry,
        lx: p.x, ly: p.y, h: h, leader: style === 'leader', w: Math.max(22 * u, textWidth(text, font) + 12 * u) };
    });
    if (style !== 'leader' || boxes.length === 0) return boxes;
    return layoutSides(boxes, W, H, u, font, avoid);
  }

  // Tên dài quá thì cắt bớt (thêm …) cho vừa bề rộng chữ cho phép.
  function fitText(text, font, maxWidth) {
    if (textWidth(text, font) <= maxWidth) return text;
    var cut = text;
    while (cut.length > 1 && textWidth(cut + '…', font) > maxWidth) cut = cut.slice(0, -1);
    return cut + '…';
  }

  // Hai cột nhãn: chia đều theo vị trí ngang của điểm tham chiếu (nửa bên trái vào cột trái, nửa còn lại vào cột phải), mỗi cột sát mép khung;
  // trong cột xếp theo độ cao điểm tham chiếu để đường nối không bắt chéo nhau, nhãn nào cũng nằm gần độ cao cấu kiện của nó nhưng không chồng nhau.
  function layoutSides(boxes, W, H, u, font, avoid) {
    var margin = 8 * u;
    var gap = 4 * u;
    var maxWidth = 0.36 * W; // hai cột cộng lại không quá 72% khung, chừa chỗ cho mô hình
    boxes.forEach(function (b) {
      b.text = fitText(b.text, font, maxWidth - 12 * u);
      b.w = Math.max(22 * u, textWidth(b.text, font) + 12 * u);
    });
    var byX = boxes.map(function (b, i) { return i; }).sort(function (a, b) { return boxes[a].rx - boxes[b].rx || a - b; });
    var leftCount = boxes.length === 1 ? (boxes[0].rx < W / 2 ? 1 : 0) : Math.floor(boxes.length / 2);
    byX.forEach(function (index, rank) { boxes[index].side = rank < leftCount ? 'left' : 'right'; });
    ['left', 'right'].forEach(function (side) {
      var column = boxes.filter(function (b) { return b.side === side; });
      if (column.length === 0) return;
      column.forEach(function (b) { b.lx = side === 'left' ? margin + b.w / 2 : W - margin - b.w / 2; });
      column.sort(function (a, b) { return a.ry - b.ry || boxes.indexOf(a) - boxes.indexOf(b); });
      var h = column[0].h;
      var low = margin + h / 2;
      var high = H - margin - h / 2;
      if (avoid && column.some(function (b) { return b.lx - b.w / 2 < avoid.x + avoid.w + gap && b.lx + b.w / 2 > avoid.x - gap; })) {
        low = Math.max(low, avoid.y + avoid.h + gap + h / 2);
      }
      high = Math.max(high, low);
      var step = column.length > 1 ? Math.min(h + gap, (high - low) / (column.length - 1)) : 0;
      var y = column.map(function (b) { return Math.max(low, Math.min(high, b.ry)); });
      for (var i = 1; i < y.length; i++) y[i] = Math.max(y[i], y[i - 1] + step);
      y[y.length - 1] = Math.min(y[y.length - 1], high);
      for (var j = y.length - 2; j >= 0; j--) y[j] = Math.min(y[j], y[j + 1] - step);
      column.forEach(function (b, k) {
        b.ly = Math.max(low, y[k]);
        b.ex = side === 'left' ? b.lx + b.w / 2 : b.lx - b.w / 2; // đường nối vào mép trong của nhãn
        b.ey = b.ly;
      });
    });
    return boxes;
  }

  // Đầu đường nối ở mép nhãn: kiểu hai cột đã có sẵn (ex, ey); không thì lấy điểm trên mép gần điểm neo nhất.
  function leaderEnd(b) {
    if (b.ex !== undefined) return { x: b.ex, y: b.ey };
    var x = Math.max(b.lx - b.w / 2, Math.min(b.lx + b.w / 2, b.ax));
    var y = Math.max(b.ly - b.h / 2, Math.min(b.ly + b.h / 2, b.ay));
    return (x === b.ax && y === b.ay) ? null : { x: x, y: y };
  }

  var labelFont = null;
  function viewFontFamily() {
    if (!labelFont) labelFont = window.getComputedStyle(document.body).fontFamily || 'sans-serif';
    return labelFont;
  }

  function svgElement(name) {
    return document.createElementNS('http://www.w3.org/2000/svg', name);
  }

  // Đặt nhãn số lên cấu kiện đầu tiên của mỗi nhóm có số.
  function rebuildLabels() {
    labelLayer.textContent = '';
    leaderLayer.textContent = '';
    labels = [];
    if (!view) return;
    numberedNodes(treeNodes, []).forEach(function (node) {
      var part = view.parts.filter(function (p) { return node.ids.indexOf(p.id) !== -1; })[0];
      if (!part) return;
      var el = document.createElement('div');
      el.className = 'tag';
      el.textContent = String(node.number);
      labelLayer.append(el);
      var line = svgElement('line');
      var dot = svgElement('circle');
      dot.setAttribute('r', '3');
      leaderLayer.append(line, dot);
      labels.push({ el: el, line: line, dot: dot, part: part, key: node.key, number: node.number, name: node.name });
    });
    updateLabels();
  }

  function hideLabel(item) {
    item.el.style.display = 'none';
    item.line.style.display = 'none';
    item.dot.style.display = 'none';
  }

  // Đổi vị trí nhãn theo camera: nhãn ở sau camera hoặc khi tắt số thì ẩn.
  function updateLabels() {
    var width = canvas.clientWidth;
    var height = canvas.clientHeight;
    var anchor = new THREE.Vector3();
    var reference = new THREE.Vector3();
    var shown = [];
    var points = [];
    labels.forEach(function (item) {
      var visible = false;
      var shownNumber = item.number;
      if (numberSettings.on && shownNumber !== undefined && !isPartHidden(item.part)) {
        anchor.copy(item.part.mesh.position).project(view.camera);
        visible = anchor.z > -1 && anchor.z < 1;
      }
      if (!visible) { hideLabel(item); return; }
      shown.push(item);
      // Vị trí sắp xếp nhãn lấy theo chỗ LẮP (không theo chỗ đang tách), để chữ đứng yên khi kéo Tách rời; đường nối thì tới vị trí hiện tại.
      reference.copy(item.part.center).project(view.camera);
      points.push({ x: (anchor.x + 1) / 2 * width, y: (1 - anchor.y) / 2 * height, number: shownNumber, name: item.name,
        rx: (reference.x + 1) / 2 * width, ry: (1 - reference.y) / 2 * height });
    });
    if (shown.length === 0) return;
    var bar = document.querySelector('.number-bar');
    var avoid = { x: bar.offsetLeft, y: bar.offsetTop, w: bar.offsetWidth, h: bar.offsetHeight };
    var boxes = layoutLabels(points, numberSettings.style, width, height, 1, viewFontFamily(), avoid);
    shown.forEach(function (item, i) {
      var b = boxes[i];
      if (item.el.textContent !== b.text) item.el.textContent = b.text;
      item.el.style.display = '';
      item.el.style.left = b.lx + 'px';
      item.el.style.top = b.ly + 'px';
      var end = b.leader ? leaderEnd(b) : null;
      item.line.style.display = end ? '' : 'none';
      item.dot.style.display = end ? '' : 'none';
      if (!end) return;
      item.line.setAttribute('x1', b.ax);
      item.line.setAttribute('y1', b.ay);
      item.line.setAttribute('x2', end.x);
      item.line.setAttribute('y2', end.y);
      item.dot.setAttribute('cx', b.ax);
      item.dot.setAttribute('cy', b.ay);
    });
  }

  // Vật liệu từ SketchUp: một vật liệu three.js cho mỗi vật liệu SketchUp (màu, độ trong suốt, texture). Texture là data URL, nạp một lần cho cả mô hình.
  function loadSkinTexture(url) {
    var texture = new THREE.TextureLoader().load(url, function (loaded) { loaded.needsUpdate = true; });
    texture.wrapS = THREE.RepeatWrapping;
    texture.wrapT = THREE.RepeatWrapping;
    return texture;
  }

  function makeSkinMaterial(entry, texture) {
    var rgb = entry.color || [200, 200, 200];
    var tweak = envMaterialOf(entry);
    // Vật liệu có texture: màu của SketchUp là màu trung bình của ảnh, nhân với ảnh sẽ tối đi nên dùng màu trắng.
    var options = { color: texture ? 0xffffff : (rgb[0] << 16) | (rgb[1] << 8) | rgb[2], side: THREE.DoubleSide };
    if (texture) options.map = texture;
    if (tweak.color) options.color = parseInt(tweak.color.slice(1), 16); // chỉnh màu trong tab Môi trường (có texture thì nhuộm ảnh)
    var opacity = tweak.opacity !== undefined ? tweak.opacity : entry.alpha;
    if (opacity < 1) {
      options.transparent = true;
      options.opacity = Math.max(0.05, opacity);
    }
    if (exportSettings.style === 'flat') return new THREE.MeshBasicMaterial(options);
    var bumpMap = envBumpMap(tweak, texture);
    if (tweak.roughness === undefined && tweak.metalness === undefined && !bumpMap && !tweak.emissive) return new THREE.MeshLambertMaterial(options);
    // Bump (như Normal của D5): ảnh Normal (xanh tím) dùng normalMap; ảnh đen trắng hoặc tự tạo từ texture dùng bumpMap.
    // Độ gồ ghề âm thì lõm (đảo chiều). bumpScale tính theo mm vì mô hình vẽ theo mm.
    if (bumpMap && tweak.bumpImage && tweak.bumpType === 'normal') {
      options.normalMap = bumpMap;
      options.normalScale = new THREE.Vector2(tweak.bump, tweak.bump);
    } else if (bumpMap) {
      options.bumpMap = bumpMap;
      options.bumpScale = tweak.bump * BUMP_MM;
    }
    if (tweak.emissive) {
      options.emissive = parseInt(tweak.emissive.slice(1), 16);
      options.emissiveIntensity = tweak.emissiveIntensity !== undefined ? tweak.emissiveIntensity : 1;
    }
    options.roughness = tweak.roughness !== undefined ? tweak.roughness : 1;
    options.metalness = tweak.metalness !== undefined ? tweak.metalness : 0;
    options.envMap = envCube(); // phản chiếu bầu trời đơn giản để độ bóng / kim loại thấy được
    // Bầu trời cũng chiếu sáng mặt khuếch tán: giữ yếu với vật liệu không kim loại để màu không bị bạc đi so với vật liệu thường.
    options.envMapIntensity = 0.25 + 0.75 * options.metalness;
    return new THREE.MeshStandardMaterial(options);
  }

  // Ảnh dùng làm bump của một vật liệu: ảnh người dùng chọn (envImages), hoặc chính ảnh texture (tự tạo, như D5 khi để trống ô Normal).
  function envBumpMap(tweak, texture) {
    if (!tweak.bump) return null;
    if (tweak.bumpImage) return envImageTexture(tweak.bumpImage);
    return texture || null;
  }

  function envImageTexture(id) {
    if (!envImages[id]) return null;
    view.envTextures = view.envTextures || {};
    if (!view.envTextures[id] || view.envTextures[id].url !== envImages[id]) {
      var texture = loadSkinTexture(envImages[id]);
      texture.url = envImages[id];
      view.envTextures[id] = texture;
    }
    return view.envTextures[id];
  }

  // Vật liệu không có texture mà có ảnh bump chọn tay: tam giác của vật liệu đó lấy tọa độ ảnh bọc kiểu hộp (chiếu theo trục gần pháp
  // tuyến nhất), một ô ảnh = bumpSize mm. Tam giác có texture giữ uv của SketchUp.
  function boxUvForBump(part) {
    var mats = part.mats;
    if (!mats) return;
    var boxed = (view.skinSource || []).map(function (entry) {
      var tweak = envMaterialOf(entry);
      return !entry.texture && tweak.bump && tweak.bumpImage ? (tweak.bumpSize || BUMP_SIZE_DEFAULT) : 0;
    });
    if (!boxed.some(Boolean)) return;
    var pos = part.geometry.getAttribute('position');
    var normal = part.geometry.getAttribute('normal');
    var uv = part.geometry.getAttribute('uv');
    if (!uv) {
      uv = new THREE.Float32BufferAttribute(new Float32Array(pos.count * 2), 2);
      part.geometry.setAttribute('uv', uv);
    }
    for (var t = 0; t < mats.length; t += 1) {
      var size = mats[t] >= 0 ? boxed[mats[t]] : 0;
      if (!size) continue;
      var nx = Math.abs(normal.getX(t * 3)), ny = Math.abs(normal.getY(t * 3)), nz = Math.abs(normal.getZ(t * 3));
      for (var k = 0; k < 3; k += 1) {
        var i = t * 3 + k, x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i);
        if (nz >= nx && nz >= ny) uv.setXY(i, x / size, y / size);
        else if (nx >= ny) uv.setXY(i, y / size, z / size);
        else uv.setXY(i, x / size, z / size);
      }
    }
    uv.needsUpdate = true;
  }

  // Mảng vật liệu của một mảnh: theo chỉ số vật liệu SketchUp, phần tử cuối là vật liệu theo bảng màu (cho tam giác chưa tô, chỉ số -1).
  function buildSkin(part) {
    boxUvForBump(part);
    var list = (view.skinSource || []).map(function (entry, i) { return makeSkinMaterial(entry, view.textures[i]); });
    part.skinOwn = list.slice();
    list.push(part.material);
    return list;
  }

  function disposeSkin(part) {
    (part.skinOwn || []).forEach(function (material) { material.dispose(); });
    part.skinOwn = [];
  }

  // ---------- Môi trường: ánh sáng và chỉnh vật liệu (tab Môi trường, như Environment của D5) ----------
  // Lưu vào model (khóa environment, nút Lưu môi trường); vật liệu gốc SketchUp không đổi. Ảnh và video xuất dùng cùng thiết lập.
  // Mặt trời: hướng (độ, 0 = trục X, ngược chiều kim đồng hồ nhìn từ trên) và độ cao (độ so với mặt đất).
  var ENV_DEFAULT = { azimuth: 297, elevation: 53, sun: 0.7, ambient: 0.75, shadows: false, softShadows: true, materials: {} };
  var ENV_LIMITS = { azimuth: [0, 360], elevation: [5, 90], sun: [0, 2], ambient: [0, 2] };
  // Phải khớp Ruby Phasing::ENV_MATERIAL_LIMITS. bump: -1..1 (âm = lõm); bumpSize: mm một ô ảnh khi bọc hộp; emissiveIntensity: cường độ phát sáng.
  var ENV_MATERIAL_LIMITS = { roughness: [0, 1], metalness: [0, 1], opacity: [0.05, 1], bump: [-1, 1], bumpSize: [10, 10000], emissiveIntensity: [0, 10] };
  var BUMP_MM = 5; // độ gồ ghề 1 = lồi khoảng 5 mm (ảnh đen trắng / tự tạo)
  var BUMP_SIZE_DEFAULT = 600;
  var BUMP_IMAGE_MAX = 1024; // ảnh bump chọn tay thu về cạnh dài tối đa này trước khi lưu vào model
  var envImages = {}; // id ảnh bump → data URL (lưu cùng model, khóa riêng)
  var env = cleanEnv(null);
  var envDirty = false;
  var envMaterialName = null; // vật liệu đang chọn trong tab Môi trường

  function cleanEnv(raw) {
    raw = raw && typeof raw === 'object' ? raw : {};
    var out = {};
    Object.keys(ENV_LIMITS).forEach(function (key) {
      var value = raw[key];
      out[key] = typeof value === 'number' && isFinite(value) ? clamp(value, ENV_LIMITS[key][0], ENV_LIMITS[key][1]) : ENV_DEFAULT[key];
    });
    out.shadows = raw.shadows === true;
    out.softShadows = raw.softShadows !== false;
    out.materials = {};
    var mats = raw.materials && typeof raw.materials === 'object' ? raw.materials : {};
    Object.keys(mats).forEach(function (name) {
      var value = mats[name];
      if (!name || !value || typeof value !== 'object') return;
      var row = {};
      ['color', 'emissive'].forEach(function (key) {
        if (typeof value[key] === 'string' && /^#[0-9a-f]{6}$/i.test(value[key])) row[key] = value[key].toLowerCase();
      });
      if (typeof value.bumpImage === 'string' && /^[a-z0-9_-]{1,40}$/.test(value.bumpImage)) row.bumpImage = value.bumpImage;
      if (value.bumpType === 'normal' || value.bumpType === 'height') row.bumpType = value.bumpType;
      Object.keys(ENV_MATERIAL_LIMITS).forEach(function (key) {
        if (typeof value[key] === 'number' && isFinite(value[key])) row[key] = clamp(value[key], ENV_MATERIAL_LIMITS[key][0], ENV_MATERIAL_LIMITS[key][1]);
      });
      if (Object.keys(row).length) out.materials[name] = row;
    });
    return out;
  }

  function envMaterialOf(entry) {
    return (entry && entry.name && env.materials[entry.name]) || {};
  }

  // Bầu trời giả (trắng ở trên, xám ở dưới) làm ảnh phản chiếu cho vật liệu bóng / kim loại. Ảnh canvas thường nên dùng được cho
  // cả bộ vẽ của ảnh và video xuất (mỗi bộ vẽ tự nạp lại).
  function envCube() {
    if (view.envCube) return view.envCube;
    function face(top, bottom) {
      var c = document.createElement('canvas');
      c.width = c.height = 64;
      var g = c.getContext('2d');
      var grad = g.createLinearGradient(0, 0, 0, 64);
      grad.addColorStop(0, top);
      grad.addColorStop(1, bottom);
      g.fillStyle = grad;
      g.fillRect(0, 0, 64, 64);
      return c;
    }
    var white = 'rgb(255,255,255)', grey = 'rgb(122,122,122)';
    var side = face(white, 'rgb(138,138,138)');
    view.envCube = new THREE.CubeTexture([side, side, face(white, white), face(grey, grey), side, side]);
    view.envCube.needsUpdate = true;
    return view.envCube;
  }

  // Đặt đèn theo env: hướng, độ cao, độ sáng; đổ bóng (bộ vẽ, mặt trời, mặt nhận bóng ở đáy mô hình).
  function applyLights() {
    if (!view || !view.sun) return;
    var az = env.azimuth * Math.PI / 180;
    var el = env.elevation * Math.PI / 180;
    var dir = new THREE.Vector3(Math.cos(el) * Math.cos(az), Math.cos(el) * Math.sin(az), Math.sin(el));
    var center = view.center.clone();
    var radius = Math.max((view.span || 1000) * 1.2, 500); // đủ chỗ cho cả khi tách rời
    view.sun.position.copy(center).addScaledVector(dir, radius * 2);
    view.sun.target.position.copy(center);
    view.sun.intensity = env.sun * LIGHT_SCALE;
    view.ambient.intensity = env.ambient * LIGHT_SCALE;
    var cam = view.sun.shadow.camera;
    cam.left = -radius; cam.right = radius; cam.top = radius; cam.bottom = -radius;
    cam.near = radius * 0.1;
    cam.far = radius * 4;
    cam.updateProjectionMatrix();
    view.sun.shadow.bias = -0.0005;
    view.sun.shadow.normalBias = radius * 0.002;
    view.sun.castShadow = env.shadows;
    // Bóng mềm: bản đồ bóng lớn hơn (nét hơn) và lọc mềm viền.
    var mapSize = env.softShadows ? 4096 : 2048;
    if (view.sun.shadow.mapSize.x !== mapSize) {
      view.sun.shadow.mapSize.set(mapSize, mapSize);
      if (view.sun.shadow.map) { view.sun.shadow.map.dispose(); view.sun.shadow.map = null; }
    }
    // three.js r187 bỏ PCFSoftShadowMap: bóng mềm = PCFShadowMap lọc rộng hơn (shadow.radius, đơn vị điểm ảnh bản đồ bóng).
    var shadowType = THREE.PCFShadowMap;
    view.sun.shadow.radius = env.softShadows ? SOFT_SHADOW_RADIUS : 1;
    var floor = view.floor !== undefined ? view.floor : 0;
    view.ground.position.set(center.x, center.y, floor - 0.5);
    view.ground.scale.set(radius * 4, radius * 4, 1);
    view.ground.visible = env.shadows;
    if (view.renderer.shadowMap.enabled !== env.shadows || view.renderer.shadowMap.type !== shadowType) {
      view.renderer.shadowMap.enabled = env.shadows;
      view.renderer.shadowMap.type = shadowType;
      view.parts.forEach(function (part) {
        part.material.needsUpdate = true;
        (part.skinOwn || []).forEach(function (material) { material.needsUpdate = true; });
      });
    }
  }

  // Bộ vẽ riêng của ảnh và video xuất: bật đổ bóng như khung 3D.
  function prepareRenderer(renderer) {
    keepLegacyLook(renderer);
    renderer.shadowMap.enabled = env.shadows;
    renderer.shadowMap.type = THREE.PCFShadowMap;
    return renderer;
  }

  // Dựng lại vật liệu SketchUp của mọi mảnh (sau khi chỉnh vật liệu hoặc nhận môi trường từ model).
  function rebuildSkins() {
    if (!view) return;
    view.parts.forEach(function (part) {
      if (!part.skin) return;
      disposeSkin(part);
      part.skin = buildSkin(part);
      paintPart(part, palette.face);
    });
    highlight(null);
  }

  // Đọc ảnh bump người dùng chọn, thu về cạnh dài tối đa BUMP_IMAGE_MAX (để model không nặng), trả data URL (null nếu hỏng).
  function readBumpImage(file, done) {
    var reader = new FileReader();
    reader.onerror = function () { done(null); };
    reader.onload = function () {
      var img = new Image();
      img.onerror = function () { done(null); };
      img.onload = function () {
        var scale = Math.min(1, BUMP_IMAGE_MAX / Math.max(img.width, img.height));
        var c = document.createElement('canvas');
        c.width = Math.max(1, Math.round(img.width * scale));
        c.height = Math.max(1, Math.round(img.height * scale));
        c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
        done(c.toDataURL('image/jpeg', 0.92)); // JPEG nhẹ hơn PNG nhiều, đủ cho bump
      };
      img.src = reader.result;
    };
    reader.readAsDataURL(file);
  }

  // Chỉ lưu ảnh bump còn được vật liệu nào dùng.
  function usedEnvImages() {
    var out = {};
    Object.keys(env.materials).forEach(function (name) {
      var id = env.materials[name].bumpImage;
      if (id && envImages[id]) out[id] = envImages[id];
    });
    return out;
  }

  function envChanged() {
    envDirty = true;
    renderEnvPanel();
    reportUnsaved();
  }

  // Chia hình học thành nhóm liên tiếp theo vật liệu để một mesh vẽ được nhiều vật liệu.
  function addMaterialGroups(geometry, mats, defaultIndex) {
    var start = 0;
    for (var i = 1; i <= mats.length; i += 1) {
      if (i === mats.length || mats[i] !== mats[start]) {
        geometry.addGroup(start * 3, (i - start) * 3, mats[start] < 0 ? defaultIndex : mats[start]);
        start = i;
      }
    }
  }

  function clearParts() {
    labelLayer.textContent = '';
    leaderLayer.textContent = '';
    labels = [];
    if (!view) return;
    view.parts.forEach(function (part) {
      view.scene.remove(part.mesh);
      part.geometry.dispose();
      part.material.dispose();
      disposeSkin(part);
      part.edges.geometry.dispose();
      part.edges.material.dispose();
    });
    view.parts = [];
    (view.textures || []).forEach(function (texture) { if (texture) texture.dispose(); });
    view.textures = [];
    view.skinMaterials = [];
    fillPartSelect();
  }

  function setModel(data) {
    if (!createView()) return;
    clearParts();
    playing = null;
    clearPlaybackArrows();
    playButton.disabled = true;
    var parts = data.parts || [];
    if (parts.length === 0) {
      setViewMessage('Model chưa có hình học để hiển thị.');
      return;
    }
    view.skinSource = data.materials || [];
    view.textures = view.skinSource.map(function (entry) { return entry.texture ? loadSkinTexture(entry.texture) : null; });
    var box = new THREE.Box3();
    var built = parts.map(function (item) {
      var geometry = new THREE.BufferGeometry();
      geometry.setAttribute('position', new THREE.Float32BufferAttribute(item.positions, 3));
      var vertexCount = item.positions.length / 3;
      // Pháp tuyến SketchUp gửi sang (mặt cong làm mượt) giữ nguyên để ống, bo cong vẽ nhẵn; không có thì tự tính (mặt phẳng).
      if (item.normals && item.normals.length === item.positions.length) geometry.setAttribute('normal', new THREE.Float32BufferAttribute(item.normals, 3));
      if (item.uvs && item.uvs.length === vertexCount * 2) geometry.setAttribute('uv', new THREE.Float32BufferAttribute(item.uvs, 2));
      if (item.mats && item.mats.length * 3 === vertexCount) addMaterialGroups(geometry, item.mats, view.skinSource.length);
      geometry.computeBoundingBox();
      box.union(geometry.boundingBox);
      return { data: item, geometry: geometry };
    });
    built.forEach(function (entry) {
      var center = entry.geometry.boundingBox.getCenter(new THREE.Vector3());
      entry.geometry.translate(-center.x, -center.y, -center.z);
      if (!entry.geometry.getAttribute('normal')) entry.geometry.computeVertexNormals();
      var material = makeMaterial();
      var mesh = new THREE.Mesh(entry.geometry, material);
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      // Cạnh đen như SketchUp: vẽ các cạnh gấp góc lớn hơn EDGE_ANGLE độ.
      var edgeGeometry = new THREE.EdgesGeometry(entry.geometry, EDGE_ANGLE);
      var edgeMaterial = new THREE.LineBasicMaterial({ color: palette.edge });
      var edges = new THREE.LineSegments(edgeGeometry, edgeMaterial);
      mesh.add(edges);
      view.scene.add(mesh);
      view.parts.push({
        id: entry.data.id,
        order: entry.data.order,
        name: entry.data.name,
        tags: entry.data.tags || [],
        mats: entry.data.mats && entry.data.mats.length * 9 === entry.data.positions.length ? entry.data.mats : null,
        mesh: mesh,
        geometry: entry.geometry,
        material: material,
        edges: edges,
        center: center,
        size: entry.geometry.boundingBox.getSize(new THREE.Vector3())
      });
      if (entry.geometry.groups.length) {
        var added = view.parts[view.parts.length - 1];
        added.skin = buildSkin(added);
        paintPart(added, palette.face);
      }
    });
    view.target.copy(box.getCenter(new THREE.Vector3()));
    view.center.copy(view.target);
    // Lùi camera đủ xa để mô hình vẫn vừa khung khi đã tách rời hết.
    view.span = box.getSize(new THREE.Vector3()).length();
    view.floor = box.min.z; // mặt sàn của kiểu Walk: đáy mô hình
    walkLanded = false;
    applyLights();
    view.dist = Math.max(view.span * 2.3, 500);
    view.home = view.dist;
    setViewMessage('');
    partKeys = null;
    updatePlayButton();
    fillPartSelect();
    updatePositions();
    rebuildLabels();
  }

  // Vị trí t của một cấu kiện: 1 = đang tách hết, 0 = đã lắp. Khi phát lắp ráp thì theo thứ tự.
  function partT(part) {
    if (playing && part.rank !== undefined) {
      var elapsed = (performance.now() - playing.start) / 1000;
      var p = clamp((elapsed - part.rank * playing.timing.stagger) / playing.timing.fly, 0, 1);
      return (1 - p) * (1 - p);
    }
    return slider.value / 100;
  }

  // Cài đặt tách riêng của một cấu kiện: hướng ('auto', 'still' hoặc một trục) và khoảng cách mm (null = tự động).
  function settingsOf(part) {
    var key = String(part.id);
    if (!explodeSettings[key]) explodeSettings[key] = { dir: 'auto', distance: null };
    return explodeSettings[key];
  }

  // Hướng tách đơn vị. 'auto' là hướng từ tâm mô hình ra cụm; 'still' là không tách (trả về null).
  function explodeDirection(part, dir) {
    if (dir === 'still') return null;
    if (dir === 'auto') {
      var radial = part.center.clone().sub(view.center);
      return radial.lengthSq() > 1e-6 ? radial.normalize() : new THREE.Vector3(0, 0, 1);
    }
    var axis = AXES[dir];
    return new THREE.Vector3(axis[0], axis[1], axis[2]);
  }

  // Khoảng cách tách (mm) khi ở 100 %. Tự động: đẩy cụm ra khỏi tâm, cộng nửa kích thước
  // của chính cụm theo hướng tách (để không lọt vào cụm gần nó) và một khoảng hở nhỏ
  // (5 % kích thước mô hình) để cụm mỏng vẫn rời hẳn khỏi chỗ cũ.
  function explodeDistance(part, direction, setting) {
    if (setting.distance !== null) return setting.distance;
    var outward = part.center.clone().sub(view.center).dot(direction);
    var half = 0.5 * (Math.abs(part.size.x * direction.x) + Math.abs(part.size.y * direction.y) +
      Math.abs(part.size.z * direction.z));
    return EXPLODE * Math.max(0, outward) + half + 0.05 * view.span;
  }

  // Độ dịch chuyển của một cấu kiện với mức tách t (0 = đã lắp, 1 = tách hết).
  function explodedOffset(part, t) {
    var setting = settingsOf(part);
    var direction = explodeDirection(part, setting.dir);
    if (!direction || t <= 0) return new THREE.Vector3();
    return direction.multiplyScalar(explodeDistance(part, direction, setting) * t);
  }

  // Khoảng cách hiển thị (mm) của một cấu kiện: số nhập tay, hoặc số tính tự động.
  function displayDistance(part) {
    var setting = settingsOf(part);
    var direction = explodeDirection(part, setting.dir);
    return direction ? explodeDistance(part, direction, setting) : 0;
  }

  // Bỏ xoay và phóng của hiệu ứng phụ (Rotate, Bounce): mọi nơi thoát khỏi timeline phải gọi.
  function resetEffects(part) {
    part.mesh.rotation.set(0, 0, 0);
    part.mesh.scale.setScalar(1);
  }

  // Theo shot ở thời điểm t: đặt nhóm ẩn của scene hiện tại; camera chỉ đặt khi đang chạy hoặc vừa tua (để dừng lại vẫn xoay tay được).
  // Camera tự do khi phát (Free Camera Playback của D5): bật thì khung 3D không đặt camera theo shot (vẫn ẩn / hiện theo scene). Video không đổi.
  var freeCamera = false;
  function setFreeCamera(on, remember) {
    freeCamera = !!on;
    var button = document.getElementById('tp-free');
    button.setAttribute('aria-pressed', String(freeCamera));
    if (!remember) return;
    var saved = savedPanels();
    saved.free_camera = freeCamera;
    try { window.localStorage.setItem(FOLD_KEY, JSON.stringify(saved)); } catch (e) { /* bỏ qua */ }
    setStatus(freeCamera ? 'Camera tự do: khi phát, camera không chạy theo shot.' : 'Camera chạy theo shot khi phát.');
  }

  function applyShot(t, moveCamera) {
    var found = clock.solo ? null : VGDShots.evaluate(shots, scenes, t);
    if (!found) {
      shotOverride = null;
      return null;
    }
    var scene = VGDScenes.find(scenes, found.sceneId);
    if (!shotOverride || shotOverride.ref !== scene) {
      var keys = {};
      var tags = {};
      VGDScenes.hiddenKeys(scene).forEach(function (key) { keys[key] = true; });
      scene.hiddenTags.forEach(function (name) { tags[name] = true; });
      shotOverride = { ref: scene, keys: keys, tags: tags };
    }
    if (moveCamera) {
      view.theta = found.camera.theta;
      view.phi = found.camera.phi;
      view.dist = found.camera.dist;
      view.target.set(found.camera.target[0], found.camera.target[1], found.camera.target[2]);
    }
    return found;
  }

  function updatePositions() {
    if (!view) return;
    if (clock.active) {
      applyShot(clock.t, (clock.running || clock.cameraNow) && !freeCamera);
      clock.cameraNow = false;
      poseParts(clock.t);
    } else {
      shotOverride = null;
      view.parts.forEach(function (part) {
        part.mesh.position.copy(part.center).add(explodedOffset(part, partT(part)));
        resetEffects(part);
      });
    }
    sliderValue.textContent = slider.value + ' %';
  }

  // ---------- Điều khiển tách: cụm, hướng, khoảng cách, góc nhìn ----------

  // Các cấu kiện đang được chỉnh: 'all' là tất cả, còn lại là chỉ số trong view.parts.
  function scopeParts() {
    if (!view) return [];
    if (partSelect.value === 'all') return view.parts;
    var part = view.parts[Number(partSelect.value)];
    return part ? [part] : [];
  }

  function fillPartSelect() {
    partSelect.textContent = '';
    var hasParts = !!view && view.parts.length > 0;
    if (hasParts) {
      partSelect.append(new Option('Tất cả', 'all'));
      view.parts.forEach(function (part, index) {
        partSelect.append(new Option((index + 1) + '. ' + (part.name || 'Cấu kiện'), String(index)));
      });
      partSelect.value = 'all';
    }
    partSelect.disabled = !hasParts;
    refreshExplodeControls();
  }

  // Đưa hướng tách, khoảng cách và ô tự động về đúng trạng thái của cụm đang chọn.
  function refreshExplodeControls() {
    var parts = scopeParts();
    var hasParts = parts.length > 0;
    dirSelect.disabled = !hasParts;
    distanceInput.disabled = !hasParts || autoInput.checked;
    autoInput.disabled = !hasParts;
    viewpointSelect.disabled = !view;

    var dirs = parts.map(function (part) { return settingsOf(part).dir; });
    var mixed = dirs.some(function (dir) { return dir !== dirs[0]; });
    var mixedOption = dirSelect.querySelector('option[value="mixed"]');
    if (mixed && !mixedOption) {
      mixedOption = new Option('Nhiều hướng', 'mixed');
      mixedOption.disabled = true;
      dirSelect.append(mixedOption);
    }
    if (!mixed && mixedOption) mixedOption.remove();
    dirSelect.value = mixed ? 'mixed' : (dirs[0] || 'auto');

    var autoAll = parts.every(function (part) { return settingsOf(part).distance === null; });
    var autoSome = parts.some(function (part) { return settingsOf(part).distance === null; });
    autoInput.checked = autoAll;
    autoInput.indeterminate = autoSome && !autoAll;
    // Một cụm: hiện đúng khoảng cách (mm). Nhiều cụm: để trống, vì mỗi cụm có số riêng.
    if (parts.length === 1) {
      distanceInput.value = String(Math.round(displayDistance(parts[0])));
      distanceInput.placeholder = '';
    } else {
      distanceInput.value = '';
      distanceInput.placeholder = autoAll ? 'Tự động' : 'Nhiều giá trị';
    }
    distanceInput.disabled = !hasParts || autoInput.checked;
  }

  // Áp dụng thay đổi cho cụm đang chọn; sau đó cập nhật ô và vị trí.
  function changeScope(change) {
    scopeParts().forEach(function (part) { change(settingsOf(part), part); });
    refreshExplodeControls();
    updatePositions();
  }

  function bindExplodeControls() {
    dirSelect.addEventListener('change', function () {
      if (dirSelect.value === 'mixed') return;
      changeScope(function (setting) { setting.dir = dirSelect.value; });
    });
    partSelect.addEventListener('change', refreshExplodeControls);
    autoInput.addEventListener('change', function () {
      if (autoInput.checked) {
        changeScope(function (setting) { setting.distance = null; });
        return;
      }
      // Bỏ tự động: lấy đúng khoảng cách hiện tại làm điểm xuất phát để nhập tay.
      changeScope(function (setting, part) { setting.distance = Math.round(displayDistance(part)); });
    });
    distanceInput.addEventListener('change', function () {
      var value = parseFloat(distanceInput.value);
      if (!isFinite(value) || value < 0) {
        refreshExplodeControls();
        return;
      }
      changeScope(function (setting) { setting.distance = value; });
    });
    viewpointSelect.addEventListener('change', function () {
      var theta = VIEWPOINTS[viewpointSelect.value];
      if (theta === undefined || !view) return;
      view.theta = theta;
      view.phi = PRESET_PHI;
      view.target.copy(view.center); // sau khi pan, góc có sẵn đưa mô hình về giữa khung
    });
  }
  bindExplodeControls();

  function orderedParts() {
    return view ? view.parts.filter(function (part) { return part.order !== null && part.order !== undefined; })
      .sort(function (a, b) { return a.order - b.order; }) : [];
  }

  function updatePlayButton() {
    playButton.disabled = !view || (!hasTimeline() && orderedParts().length === 0);
    updateTimingSummary();
    updateTransport();
  }

  // ---------- Phát theo timeline: đồng hồ, thanh phát, vạch chạy ----------

  // Khóa nhóm của từng mảnh 3D (dựng một lần cho mỗi mô hình / lần làm mới cây) và tâm từng nhóm (mm) để sắp xếp trong segment.
  function buildPartKeys() {
    var map = new Map();
    var sums = {};
    view.parts.forEach(function (part) {
      var item = itemOfPart(part);
      var key = item ? item.node.key : null;
      map.set(part, key);
      if (key === null) return;
      var sum = sums[key] || (sums[key] = { x: 0, y: 0, z: 0, n: 0 });
      sum.x += part.center.x;
      sum.y += part.center.y;
      sum.z += part.center.z;
      sum.n += 1;
    });
    var centers = {};
    Object.keys(sums).forEach(function (key) {
      centers[key] = [sums[key].x / sums[key].n, sums[key].y / sums[key].n, sums[key].z / sums[key].n];
    });
    // Hộp bao (tọa độ thế giới, ở chỗ lắp) của từng nhóm và của cả mô hình, để tìm bản lề cho Mở cánh.
    var bounds = {};
    var whole = new THREE.Box3();
    view.parts.forEach(function (part) {
      var box = part.geometry.boundingBox.clone().translate(part.center);
      whole.union(box);
      var key = map.get(part);
      if (key === null || key === undefined) return;
      if (bounds[key]) bounds[key].union(box); else bounds[key] = box;
    });
    partKeys = { map: map, centers: centers, bounds: bounds, whole: whole, frames: {} };
  }

  function keyOfPart(part) {
    if (!partKeys) buildPartKeys();
    return partKeys.map.get(part);
  }

  // Trạng thái từng nhóm ở thời điểm t: {key: {state: {visible, progress}}}. Nhóm nằm trong nhiều segment: lấy segment đã bắt đầu gần nhất;
  // chưa segment nào bắt đầu thì lấy segment sớm nhất (trạng thái "trước khi bắt đầu").
  function timelineStates(t) {
    if (!partKeys) buildPartKeys();
    var best = {};
    var list = clock.solo ? segments.filter(function (seg) { return seg.id === clock.solo; }) : segments; // solo: chỉ segment đó chạy, cấu kiện khác đứng yên ở chỗ lắp
    list.forEach(function (seg) {
      var states = VGDSegments.evaluate(seg, t, partKeys.centers);
      var started = t >= seg.start;
      Object.keys(states).forEach(function (key) {
        var cur = best[key];
        var better = !cur || (started && !cur.started) ||
          (started === cur.started && (started ? seg.start >= cur.start : seg.start < cur.start));
        if (better) best[key] = { state: states[key], started: started, start: seg.start, seg: seg };
      });
    });
    return best;
  }

  // Bản lề của một nhóm (cánh) trong segment Mở cánh: trục, điểm trên trục, vectơ từ bản lề tới cạnh tự do, hướng ra ngoài (mô hình thế giới, Z đứng).
  // Mặt cánh là hướng mỏng nhất trong hai trục ngang; "ngoài" là phía xa tâm mô hình; trái / phải nhìn từ phía ngoài vào.
  function hingeFrame(key, hinge) {
    if (!partKeys) buildPartKeys();
    var cacheKey = key + '|' + hinge;
    if (partKeys.frames[cacheKey]) return partKeys.frames[cacheKey];
    var box = partKeys.bounds[key];
    if (!box) return null;
    var size = box.getSize(new THREE.Vector3());
    var center = box.getCenter(new THREE.Vector3());
    var model = partKeys.whole.getCenter(new THREE.Vector3());
    var alongX = size.x <= size.y;                       // cánh mỏng theo X: mặt hướng X
    var normal = alongX ? new THREE.Vector3(Math.sign(center.x - model.x) || 1, 0, 0) : new THREE.Vector3(0, Math.sign(center.y - model.y) || -1, 0);
    var up = new THREE.Vector3(0, 0, 1);
    var right = new THREE.Vector3().crossVectors(normal.clone().negate(), up);
    var width = alongX ? size.y : size.x;
    var frame = { normal: normal };
    if (hinge === 'left' || hinge === 'right') {
      var side = hinge === 'left' ? -1 : 1;
      frame.axis = up;
      frame.pivot = center.clone().addScaledVector(right, side * width / 2);
      frame.free = right.clone().multiplyScalar(-side * width);
    } else {
      var edge = hinge === 'top' ? 1 : -1;
      frame.axis = right;
      frame.pivot = center.clone().addScaledVector(up, edge * size.z / 2);
      frame.free = up.clone().multiplyScalar(-edge * size.z);
    }
    // Chiều dương của góc sao cho cạnh tự do đi ra ngoài.
    frame.sign = new THREE.Vector3().crossVectors(frame.axis, frame.free).dot(normal) >= 0 ? 1 : -1;
    partKeys.frames[cacheKey] = frame;
    return frame;
  }

  // Xoay một mảnh quanh bản lề của nhóm nó thuộc về khi segment Mở cánh chạy ở hệ số factor (0 = đóng, 1 = mở hết góc).
  function applyHinge(part, seg, factor) {
    var frame = factor > 0 ? hingeFrame(keyOfPart(part), seg.hinge) : null;
    if (!frame) return;
    var radians = frame.sign * (seg.openFlip ? -1 : 1) * seg.openAngle * Math.PI / 180 * factor;
    var q = new THREE.Quaternion().setFromAxisAngle(frame.axis, radians);
    part.mesh.position.copy(part.center).sub(frame.pivot).applyQuaternion(q).add(frame.pivot);
    part.mesh.quaternion.copy(q);
  }

  // Hướng bay của mẫu: từ tâm ra (Gom vào / Nổ ra), hướng người dùng chọn (Bay vào / Bay ra) hoặc hướng cố định của mẫu.
  function templateDir(template, seg) {
    if (template.dir === 'radial') return 'auto';
    if (template.dir === 'pick') return seg.flyDir;
    return template.dir;
  }

  // Vị trí của một mảnh khi segment đang chạy ở hệ số factor (0 = chỗ lắp, 1 = xa nhất). Mẫu "part" dùng cài đặt Tách rời của từng cấu kiện;
  // các mẫu khác tự có hướng (lên, xuống, từ tâm ra) và khoảng cách tự động.
  function templateOffset(part, seg, factor) {
    var template = seg ? VGDSegments.TEMPLATES[seg.template] : null;
    if (template && (template.dir === 'scale' || template.dir === 'hinge')) return new THREE.Vector3(); // Pop và Mở cánh: không dịch chỗ (Mở cánh xoay quanh bản lề, xem applyHinge). Pop In / Pop Out: không dịch chỗ, chỉ phóng / thu
    if (!template || template.dir === null) return explodedOffset(part, factor);
    if (factor <= 0) return new THREE.Vector3();
    var direction = explodeDirection(part, templateDir(template, seg));
    return direction.multiplyScalar(explodeDistance(part, direction, { distance: seg.distance }) * factor);
  }

  // Khoảng cách bay tự tính (mm) lớn nhất trong các cấu kiện của segment: giá trị khởi đầu khi người dùng bỏ ô Tự động.
  function autoDistanceOf(seg) {
    var template = VGDSegments.TEMPLATES[seg.template];
    if (!view || !template || template.dir === null || template.dir === 'scale' || template.dir === 'hinge') return 0;
    var biggest = 0;
    view.parts.forEach(function (part) {
      if (seg.members.indexOf(keyOfPart(part)) === -1) return;
      var direction = explodeDirection(part, templateDir(template, seg));
      biggest = Math.max(biggest, explodeDistance(part, direction, { distance: null }));
    });
    return biggest;
  }

  // Đặt vị trí và hiện / ẩn mọi mảnh theo timeline ở thời điểm t. Dùng chung cho khung 3D (đồng hồ) và video.
  // Trả về các mảnh đang bay và các mảnh đang bay vào (có mũi tên chiều lắp).
  function poseParts(t) {
    var states = timelineStates(t);
    var pose = { flying: [], arrowing: [] };
    view.parts.forEach(function (part) {
      var hit = states[keyOfPart(part)];
      var visible = true;
      var factor = 0;
      var angle = 0;
      var scale = 1;
      if (hit) {
        visible = hit.state.visible;
        factor = VGDSegments.offsetFactor(hit.seg, hit.state.progress);
        angle = VGDSegments.rotationFor(hit.seg, hit.state.progress, part.id);
        scale = hit.state.scale;
        if (visible && hit.state.progress > 0 && hit.state.progress < 1) {
          pose.flying.push(part);
          if (hit.state.progress < ARROW_UNTIL && !VGDSegments.TEMPLATES[hit.seg.template].out && VGDSegments.TEMPLATES[hit.seg.template].dir !== 'scale' && VGDSegments.TEMPLATES[hit.seg.template].dir !== 'hinge') pose.arrowing.push(part); // Pop không bay nên không có mũi tên
        }
      }
      part.mesh.position.copy(part.center).add(templateOffset(part, hit ? hit.seg : null, factor));
      part.mesh.rotation.set(0, 0, 0);
      if (hit && VGDSegments.TEMPLATES[hit.seg.template].dir === 'hinge') applyHinge(part, hit.seg, visible ? factor : 0);
      else if (angle) part.mesh.rotation[hit.seg.rotateAxis] = angle; // hình học đã dời về tâm cấu kiện nên xoay và phóng quanh chính tâm của nó
      part.mesh.scale.setScalar(scale);
      part.mesh.visible = visible;
    });
    clockPose = pose;
    return pose;
  }

  // Dài bằng cái muộn hơn: hiệu ứng segment hoặc shot cuối.
  function timelineSeconds() {
    return Math.max(VGDSegments.totalDuration(segments), VGDShots.end(shots));
  }

  // Có gì để phát theo đồng hồ: segment hoặc shot.
  function hasTimeline() {
    return segments.length > 0 || shots.length > 0;
  }

  function clockText(value) {
    var minutes = Math.floor(value / 60);
    var seconds = value - minutes * 60;
    return minutes + ':' + (seconds < 10 ? '0' : '') + seconds.toFixed(1);
  }

  function updateTransport() {
    var total = timelineSeconds();
    var time = document.getElementById('tp-time');
    var text = clockText(clock.t) + ' / ' + clockText(total);
    if (time.textContent !== text) time.textContent = text;
    var label = clock.running ? 'Tạm dừng' : 'Phát';
    if (playButton.getAttribute('aria-label') !== label) {
      playButton.setAttribute('aria-label', label);
      playButton.textContent = clock.running ? '\u23F8' : '\u25B6';
    }
    var scrubbable = hasTimeline() && !!view;
    tlButtons.solo.setAttribute('aria-pressed', String(!!clock.solo && clock.running));
    tlPreview.setAttribute('aria-pressed', String(!!clock.solo && clock.running));
    tlPreview.textContent = clock.solo && clock.running ? '\u23F8 Dừng xem' : '\u25B6 Xem riêng';
    document.getElementById('tp-start').disabled = !scrubbable;
    document.getElementById('tp-end').disabled = !scrubbable;
    placePlayhead();
  }

  function placePlayhead() {
    var head = tlPlayhead;
    if (!head) return; // chưa dựng timeline
    var left = GUTTER + clock.t * SEG_PX;
    if (head.dataset.x !== String(left)) {
      head.dataset.x = String(left);
      head.style.left = left + 'px';
    }
    head.hidden = !clock.active;
    if (clock.running && clock.active) {
      if (left > tlScroll.scrollLeft + tlScroll.clientWidth - 24) tlScroll.scrollLeft = left - 48;
      else if (left < tlScroll.scrollLeft + GUTTER) tlScroll.scrollLeft = Math.max(0, left - GUTTER);
    }
  }

  function seek(value) {
    if (!view || !hasTimeline()) return;
    stopPlayback();
    clock.solo = null;
    clock.active = true;
    clock.running = false;
    clock.cameraNow = true; // tua tới đâu thì camera nhảy tới góc của shot ở đó
    clock.t = clamp(value, 0, timelineSeconds());
    updatePositions();
    updateTransport();
  }

  // Về trạng thái bình thường: 3D theo thanh Tách rời, mọi mảnh hiện.
  function leaveClock() {
    clock.solo = null;
    clock.active = false;
    clock.running = false;
    clock.t = 0;
    shotOverride = null;
    if (view) view.parts.forEach(function (part) { part.mesh.visible = true; resetEffects(part); });
    updateTransport();
  }

  function pauseClock() {
    if (!clock.running) return;
    clock.running = false;
    updateTransport();
  }

  function togglePlay() {
    if (!view) return;
    if (!hasTimeline()) {
      startPlayback(); // chưa có segment hay shot: phát theo bước cũ
      return;
    }
    if (clock.running && !clock.solo) {
      pauseClock();
      setViewMessage('');
      return;
    }
    stopPlayback();
    clock.solo = null; // đang solo mà bấm Phát: thoát solo và chạy cả timeline từ thời điểm hiện tại
    if (!clock.active || clock.t >= timelineSeconds()) clock.t = 0;
    clock.active = true;
    clock.running = true;
    clock.last = performance.now();
    setViewMessage('Đang phát chuyển động theo timeline.');
    updateTransport();
  }

  function advanceClock() {
    if (!clock.running) return;
    var now = performance.now();
    clock.t += (now - clock.last) / 1000;
    clock.last = now;
    var total = clock.solo ? clock.soloEnd : timelineSeconds();
    if (clock.t >= total) {
      clock.t = total;
      clock.running = false;
      setViewMessage('');
    }
    updateTransport();
  }

  // Solo: chạy riêng segment đang chọn, từ lúc bắt đầu tới lúc kết thúc của nó, rồi dừng.
  function soloPlay(seg) {
    if (!view || !seg) return;
    stopPlayback();
    clock.solo = seg.id;
    clock.soloEnd = seg.start + seg.duration;
    clock.active = true;
    clock.running = true;
    clock.t = seg.start;
    clock.last = performance.now();
    setViewMessage('Đang chạy riêng segment "' + seg.name + '".');
    updateTransport();
  }

  // Mũi tên chiều lắp khi phát lắp ráp: hiện ở 80% đầu thời gian bay của từng cấu kiện (như trong video).
  var playArrows = [];
  var playArrowParts = [];

  function clearPlaybackArrows() {
    if (view) clearArrows(playArrows);
    playArrows = [];
    playArrowParts = [];
  }

  function updatePlaybackArrows() {
    var want = [];
    if (clock.running && exportSettings.arrows) {
      want = clockPose.arrowing.slice();
    } else if (playing && exportSettings.arrows) {
      var elapsed = (performance.now() - playing.start) / 1000;
      view.parts.forEach(function (part) {
        if (part.rank === undefined) return;
        var p = clamp((elapsed - part.rank * playing.timing.stagger) / playing.timing.fly, 0, 1);
        if (p > 0 && p < ARROW_UNTIL) want.push(part);
      });
    }
    var changed = want.length !== playArrowParts.length || want.some(function (part, i) { return part !== playArrowParts[i]; });
    if (!changed) return;
    clearArrows(playArrows);
    want.forEach(function (part) { addArrow(part, playArrows); });
    playArrowParts = want;
  }

  function stopPlayback() {
    if (!playing) return;
    playing = null;
    clearPlaybackArrows();
    view.parts.forEach(function (part) { delete part.rank; });
    updatePlayButton();
  }

  function startPlayback() {
    var ordered = orderedParts();
    if (ordered.length === 0) {
      setViewMessage('Chưa có cấu kiện nào có thứ tự lắp. Nhập thứ tự ở cột bên trái.');
      return;
    }
    // Hạng theo BƯỚC: cấu kiện cùng số thứ tự (cùng bước) bay vào cùng lúc.
    var steps = stepOrders();
    ordered.forEach(function (part) { part.rank = steps.indexOf(part.order); });
    playing = { start: performance.now(), count: steps.length, timing: timing() }; // tốc độ chốt lúc bắt đầu phát
    playButton.disabled = true;
    setViewMessage('Đang phát lắp ráp theo thứ tự.');
  }

  function advancePlayback() {
    var finishAt = playSeconds(playing.count, playing.timing);
    if ((performance.now() - playing.start) / 1000 < finishAt) return;
    stopPlayback();
    slider.value = 0;
    setViewMessage('');
  }

  function highlight(ids) {
    if (!view) return;
    var chosen = editSeg ? eoMemberIds() : []; // chế độ chọn cấu kiện: cấu kiện đã chọn luôn tô màu
    view.parts.forEach(function (part) {
      var on = part.id !== null && part.id !== undefined && ((!!ids && ids.indexOf(part.id) !== -1) || chosen.indexOf(part.id) !== -1);
      paintPart(part, on ? palette.hot : palette.face);
    });
  }

  // ---------- Ẩn / hiện nhóm trong khung 3D ----------
  // Chỉ ảnh hưởng khung 3D chính (và ảnh thu nhỏ của Scene): ẩn mảnh ngay trước khi vẽ rồi trả lại, nên mọi chỗ khác
  // (timeline, ảnh, video, chọn bằng chuột) vẫn thấy đủ mảnh.
  function hiddenKeyList() {
    return Object.keys(hiddenKeys).filter(function (key) { return hiddenKeys[key]; }).map(Number);
  }

  function hiddenTagList() {
    return Object.keys(hiddenTags).filter(function (name) { return hiddenTags[name]; });
  }

  // Ẩn nếu chính nhóm bị ẩn (nút mắt trong Object) hoặc một tag của nó hoặc của bản cha bị ẩn (như SketchUp: ẩn tag của nhóm cha là ẩn cả nhóm con).
  function isPartHidden(part) {
    var keys = shotOverride ? shotOverride.keys : hiddenKeys; // đang phát theo shot: nhóm ẩn của scene hiện tại thay cho nút mắt
    var tags = shotOverride ? shotOverride.tags : hiddenTags;
    if (keys[keyOfPart(part)]) return true;
    return (part.tags || []).some(function (name) { return tags[name]; });
  }

  // Có mảnh nào đang bị ẩn khi vẽ (nút mắt / tag, hoặc scene của shot đang phát).
  function hideActive() {
    return !!shotOverride || anyHidden();
  }

  function anyHidden() {
    return hiddenKeyList().length > 0 || hiddenTagList().length > 0;
  }

  function itemKeysUnder(node) {
    return collectItems([node], [], []).map(function (entry) { return entry.node.key; });
  }

  function setHiddenKeys(keys, hide) {
    keys.forEach(function (key) { if (hide) hiddenKeys[key] = true; else delete hiddenKeys[key]; });
    refreshEyes();
  }

  function toggleHidden(node) {
    var keys = itemKeysUnder(node);
    var allHidden = keys.length > 0 && keys.every(function (key) { return hiddenKeys[key]; });
    setHiddenKeys(keys, !allHidden);
  }

  function toggleLocked(node) {
    var keys = itemKeysUnder(node);
    var allLocked = keys.length > 0 && keys.every(function (key) { return lockedKeys[key]; });
    keys.forEach(function (key) { if (allLocked) delete lockedKeys[key]; else lockedKeys[key] = true; });
    refreshEyes();
    highlight(null);
  }

  function refreshEyes() {
    Array.prototype.forEach.call(tree.querySelectorAll('.lock'), function (lock) {
      var node = findNode(treeNodes, Number(lock.dataset.key));
      var keys = node ? itemKeysUnder(node) : [];
      var locked = keys.length > 0 && keys.every(function (key) { return lockedKeys[key]; });
      lock.setAttribute('aria-pressed', String(locked));
      lock.parentNode.classList.toggle('is-locked', locked);
    });
    Array.prototype.forEach.call(tree.querySelectorAll('.eye'), function (eye) {
      var node = findNode(treeNodes, Number(eye.dataset.key));
      var keys = node ? itemKeysUnder(node) : [];
      var hidden = keys.length > 0 && keys.every(function (key) { return hiddenKeys[key]; });
      eye.setAttribute('aria-pressed', String(hidden));
      eye.parentNode.classList.toggle('is-hidden', hidden);
    });
    if (typeof updateSceneButtons === 'function') updateSceneButtons();
  }

  function findNode(nodes, key) {
    for (var i = 0; i < nodes.length; i += 1) {
      if (nodes[i].key === key) return nodes[i];
      var inner = findNode(nodes[i].children || [], key);
      if (inner) return inner;
    }
    return null;
  }

  // ---------- Tag (đọc từ SketchUp, ẩn / hiện chỉ trong Diagram) ----------
  var tagList = document.getElementById('tag-list');
  var tagEmpty = document.getElementById('tag-empty');

  // Các tag có trong khung 3D (theo thứ tự xuất hiện đầu tiên) và số mảnh dùng tag đó.
  function tagsInView() {
    var order = [];
    var count = {};
    (view ? view.parts : []).forEach(function (part) {
      (part.tags || []).forEach(function (name) {
        if (count[name] === undefined) { count[name] = 0; order.push(name); }
        count[name] += 1;
      });
    });
    return order.map(function (name) { return { name: name, count: count[name] }; });
  }

  function toggleTag(name) {
    if (hiddenTags[name]) delete hiddenTags[name]; else hiddenTags[name] = true;
    refreshTags();
  }

  function refreshTags() {
    if (!tagList) return;
    var list = tagsInView();
    tagList.textContent = '';
    list.forEach(function (tag) {
      var row = document.createElement('li');
      row.className = 'tag-row' + (hiddenTags[tag.name] ? ' is-hidden' : '');
      row.dataset.tag = tag.name;
      var eye = document.createElement('button');
      eye.type = 'button';
      eye.className = 'eye';
      eye.textContent = '\u{1F441}';
      eye.title = 'Ẩn hoặc hiện tag ' + tag.name + ' trong khung 3D (không đổi tag trong SketchUp)';
      eye.setAttribute('aria-label', 'Ẩn hoặc hiện tag ' + tag.name);
      eye.setAttribute('aria-pressed', String(!!hiddenTags[tag.name]));
      eye.onclick = function () { toggleTag(tag.name); };
      var name = document.createElement('span');
      name.className = 'tag-name';
      name.textContent = tag.name;
      name.onclick = function () { if (editSeg) eoToggleKeys(eoTagKeys(tag.name), 'tag ' + tag.name); };
      var count = document.createElement('span');
      count.className = 'count';
      count.textContent = '× ' + tag.count;
      row.append(eye, name, count);
      tagList.append(row);
    });
    tagEmpty.hidden = list.length > 0;
    if (typeof updateSceneButtons === 'function') updateSceneButtons();
  }

  // Vẽ khung 3D chính với các nhóm ẩn bị bỏ qua; trả lại hiện / ẩn như cũ sau khi vẽ.
  function renderMain() {
    var hidden = hideActive() ? view.parts.filter(isPartHidden) : [];
    var before = hidden.map(function (part) { return part.mesh.visible; });
    hidden.forEach(function (part) { part.mesh.visible = false; });
    view.renderer.render(view.scene, view.camera);
    hidden.forEach(function (part, i) { part.mesh.visible = before[i]; });
  }

  var lastFrameTime = 0;
  function loop(now) {
    requestAnimationFrame(loop);
    if (!view) return;
    var frameDt = lastFrameTime ? (now - lastFrameTime) / 1000 : 0;
    lastFrameTime = now;
    flyMove(frameDt);
    if (playing) advancePlayback();
    advanceClock();
    updatePositions();
    placeCamera();
    view.camera.updateMatrixWorld();
    updatePivotMarker();
    updatePlaybackArrows();
    updateGuides();
    updateLabels();
    renderMain();
    if (typeof updateSceneActive === 'function') updateSceneActive();
  }

  // ---------- Xuất ảnh: góc chuẩn, cụm, từng bước ----------

  function padNumber(n) {
    return n < 10 ? '0' + n : String(n);
  }

  // Vẽ các nhãn số lên ảnh hoặc khung video W x H (vị trí theo camera đang xuất), cùng kiểu và công tắc với khung 3D.
  // u là cỡ nhãn (2 cho ảnh 1600 x 1200, 1,3 cho video 1280 x 720). assembled = true (video): sắp xếp nhãn theo chỗ lắp để chữ đứng yên
  // suốt video, đường nối vẫn tới vị trí đang bay. Trả về số nhãn, số đường dẫn, chiều cao nhãn và các hộp đã vẽ (kiểm thử đọc qua exportLog / lastDraw).
  function drawLabels(ctx, camera, items, W, H, u, assembled) {
    var result = { drawn: 0, leaders: 0, height: 22 * u, boxes: [] };
    if (!numberSettings.on) return result;
    var anchor = new THREE.Vector3();
    var reference = new THREE.Vector3();
    var points = [];
    items.forEach(function (item) {
      anchor.copy(item.part.mesh.position).project(camera);
      if (anchor.z < -1 || anchor.z > 1) return;
      var point = { x: (anchor.x + 1) / 2 * W, y: (1 - anchor.y) / 2 * H, number: item.number, name: item.name };
      if (assembled) {
        reference.copy(item.part.center).project(camera);
        point.rx = (reference.x + 1) / 2 * W;
        point.ry = (1 - reference.y) / 2 * H;
      }
      points.push(point);
    });
    var boxes = layoutLabels(points, numberSettings.style, W, H, u, 'Arial, sans-serif');
    ctx.strokeStyle = palette.border;
    ctx.fillStyle = palette.border;
    ctx.lineWidth = 1.25 * u;
    boxes.forEach(function (b) { // đường dẫn vẽ trước để nhãn đè lên
      var end = b.leader ? leaderEnd(b) : null;
      if (!end) return;
      ctx.beginPath();
      ctx.moveTo(b.ax, b.ay);
      ctx.lineTo(end.x, end.y);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(b.ax, b.ay, 3 * u, 0, Math.PI * 2);
      ctx.fill();
      result.leaders += 1;
    });
    ctx.font = 'bold ' + (12 * u) + 'px Arial, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    boxes.forEach(function (b) {
      var r = b.h / 2;
      var left = b.lx - b.w / 2;
      ctx.beginPath(); // viên thuốc; w = h thì là hình tròn
      ctx.arc(left + r, b.ly, r, Math.PI / 2, Math.PI * 1.5);
      ctx.arc(left + b.w - r, b.ly, r, -Math.PI / 2, Math.PI / 2);
      ctx.closePath();
      ctx.fillStyle = palette.tagBg;
      ctx.fill();
      ctx.lineWidth = 1.5 * u;
      ctx.strokeStyle = palette.border;
      ctx.stroke();
      ctx.fillStyle = palette.tagText;
      ctx.fillText(b.text, b.lx, b.ly + 0.5 * u);
      result.drawn += 1;
    });
    result.boxes = boxes.map(function (b) { return { lx: b.lx, ly: b.ly, ax: b.ax, ay: b.ay }; });
    return result;
  }

  // Chú thích dưới ảnh (tên cụm hoặc bước).
  // W x H là khung đang vẽ, scale là cỡ chữ so với ảnh xuất (1). Trả về vị trí dòng chữ (px từ trên xuống) để kiểm thử.
  function drawCaption(ctx, text, W, H, scale) {
    var y = H - 24 * scale;
    ctx.fillStyle = palette.caption;
    ctx.font = 'bold ' + (26 * scale) + 'px Arial, sans-serif';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'bottom';
    ctx.fillText(text, 30 * scale, y);
    return y;
  }

  // Đặt mỗi cấu kiện ở vị trí lắp (t = 0) hoặc tách ra (t = 1). tFor(part) trả về 0 hoặc 1.
  function placeParts(tFor) {
    view.parts.forEach(function (part) {
      part.mesh.position.copy(part.center).add(explodedOffset(part, tFor(part)));
    });
  }

  function showParts(predicate) {
    view.parts.forEach(function (part) { part.mesh.visible = !!predicate(part); });
  }

  function colorParts(colorFor) {
    view.parts.forEach(function (part) { paintPart(part, colorFor(part)); });
  }

  function restoreParts() {
    view.parts.forEach(function (part) {
      part.mesh.visible = true;
      resetEffects(part);
      paintPart(part, palette.face);
    });
  }

  // Mũi tên từ vị trí tách ra tới vị trí lắp của cấu kiện (chiều lắp).
  function addArrow(part, arrows) {
    var from = part.mesh.position.clone();
    var direction = part.center.clone().sub(from);
    var length = direction.length();
    if (length < 1) return;
    var arrow = new THREE.ArrowHelper(direction.clone().normalize(), from, length * 0.9, palette.hot,
      Math.min(length * 0.25, 150), Math.min(length * 0.12, 80));
    view.scene.add(arrow);
    arrows.push(arrow);
  }

  // Số mũi tên đang có trong cảnh (kiểm thử đọc qua exportLog / __debug).
  function arrowCount() {
    return view ? view.scene.children.filter(function (child) { return child.type === 'ArrowHelper'; }).length : 0;
  }

  function clearArrows(arrows) {
    arrows.forEach(function (arrow) {
      view.scene.remove(arrow);
      arrow.line.geometry.dispose();
      arrow.line.material.dispose();
      arrow.cone.geometry.dispose();
      arrow.cone.material.dispose();
    });
    arrows.length = 0;
  }

  // Các số thứ tự đã đặt, tăng dần. Mỗi số là một bước lắp.
  function stepOrders() {
    var seen = {};
    view.parts.forEach(function (part) {
      if (part.order !== null && part.order !== undefined) seen[part.order] = true;
    });
    return Object.keys(seen).map(Number).sort(function (a, b) { return a - b; });
  }

  // Camera trực giao nhìn vào center từ hướng dir, thấy trọn hình cầu bán kính radius ở mọi tỉ lệ khung (cạnh ngắn của khung = 2 x radius).
  function orthoCamera(center, radius, dir, up, aspect) {
    aspect = aspect || EXPORT_W / EXPORT_H;
    var half = radius * Math.max(1, 1 / aspect);
    var camera = new THREE.OrthographicCamera(-half * aspect, half * aspect, half, -half, 0.1, radius * 10);
    var direction = new THREE.Vector3().fromArray(dir).normalize();
    var upVector = new THREE.Vector3().fromArray(up);
    if (Math.abs(direction.dot(upVector.normalize())) > 0.999) upVector.set(0, 1, 0); // nhìn thẳng lên / xuống thì Z không làm hướng "lên" được
    camera.up.copy(upVector);
    camera.position.copy(center).addScaledVector(direction, radius * 4);
    camera.lookAt(center);
    camera.updateMatrixWorld();
    return camera;
  }

  // Hướng từ tâm tới camera (vector đơn vị, làm tròn 3 số lẻ); kiểm thử dùng để so với góc nhìn đang đặt.
  function cameraDirection(camera) {
    var d = camera.getWorldDirection(new THREE.Vector3()).negate();
    return [d.x, d.y, d.z].map(function (v) { return Math.round(v * 1000) / 1000; });
  }

  // Hướng từ tâm tới camera của khung 3D đang xem (góc đã chọn trong ô Góc nhìn, hoặc đã xoay tay).
  function viewDirection() {
    var horizontal = Math.sin(view.phi);
    return [horizontal * Math.cos(view.theta), horizontal * Math.sin(view.theta), Math.cos(view.phi)];
  }

  // Camera nhìn theo hướng dir, tự căn vừa khung: hộp bao box (cả bố cục tách) nằm trọn trong ảnh tỉ lệ aspect, chừa lề cho nhãn.
  // Hộp đối xứng qua tâm nên hình chiếu của nó cũng đối xứng quanh tâm ảnh: không cần dịch camera.
  function fitCamera(box, dir, aspect) {
    var center = box.getCenter(new THREE.Vector3());
    var radius = Math.max(box.getSize(new THREE.Vector3()).length() / 2 * 1.1, 1);
    var camera = orthoCamera(center, radius, dir, [0, 0, 1], aspect);
    var inverse = camera.matrixWorld.clone().invert();
    var min = new THREE.Vector2(Infinity, Infinity);
    var max = new THREE.Vector2(-Infinity, -Infinity);
    [box.min.x, box.max.x].forEach(function (x) {
      [box.min.y, box.max.y].forEach(function (y) {
        [box.min.z, box.max.z].forEach(function (z) {
          var point = new THREE.Vector3(x, y, z).applyMatrix4(inverse);
          min.x = Math.min(min.x, point.x); max.x = Math.max(max.x, point.x);
          min.y = Math.min(min.y, point.y); max.y = Math.max(max.y, point.y);
        });
      });
    });
    var half = Math.max((max.y - min.y) / 2, (max.x - min.x) / 2 / aspect, 1) * FIT_MARGIN;
    camera.left = -half * aspect;
    camera.right = half * aspect;
    camera.top = half;
    camera.bottom = -half;
    camera.updateProjectionMatrix();
    camera.updateMatrixWorld();
    return camera;
  }

  // Cỡ nhãn trên ảnh xuất: EXPORT_LABEL_SCALE ứng với cạnh ngắn 1200 px, tỉ lệ theo cạnh ngắn của ảnh.
  function exportLabelScale() {
    return EXPORT_LABEL_SCALE * Math.min(EXPORT_W, EXPORT_H) / 1200;
  }

  // Renderer tạm của một lần xuất: dispose không trả context WebGL, mà trình duyệt chỉ cho khoảng 16 context cùng lúc
  // (vượt thì mất context cũ nhất, tức khung 3D chính). Nên buộc trả context ngay khi xuất xong.
  function releaseRenderer(renderer) {
    renderer.dispose();
    renderer.forceContextLoss();
  }

  // Vẽ một ảnh: nền (theo bảng màu, hoặc trong suốt với PNG), hình 3D, nhãn (nếu có) và chú thích (nếu có), rồi gửi về Ruby.
  function captureView(ctx, out, renderer, glCanvas, camera, key, tagItems, caption) {
    renderer.render(view.scene, camera);
    ctx.clearRect(0, 0, EXPORT_W, EXPORT_H);
    if (!exportTransparent) {
      ctx.fillStyle = palette.bg;
      ctx.fillRect(0, 0, EXPORT_W, EXPORT_H);
    }
    ctx.drawImage(glCanvas, 0, 0);
    var guides = drawGuides(ctx, camera, view.parts, EXPORT_W, EXPORT_H, exportLabelScale());
    var drawn = drawLabels(ctx, camera, tagItems, EXPORT_W, EXPORT_H, exportLabelScale(), false);
    exportLog.push({ key: key, drawn: drawn.drawn, leaders: drawn.leaders, height: drawn.height, bg: palette.bg, transparent: exportTransparent, border: palette.border,
      guides: guides.count, guideWidth: guides.width, guideDash: guides.dash, guideColor: guides.color,
      dir: cameraDirection(camera), imageWidth: EXPORT_W, imageHeight: EXPORT_H, arrows: arrowCount() });
    if (caption) drawCaption(ctx, caption, EXPORT_W, EXPORT_H, 1);
    send('save_image', { key: key, data: out.toDataURL(imageMime, 0.92) });
  }

  // Cảnh báo về mô hình sơ đồ (dùng cho nút Kiểm tra và sau khi xuất).
  function diagramWarnings() {
    var warnings = [];
    // Theo số đang hiện trên cây (timeline hiện tại, kể cả chưa Lưu chuyển động), không theo số đã lưu trong model.
    var unassigned = labels.filter(function (item) { return stepRanks[item.key] === undefined; }).length;
    if (unassigned) warnings.push(unassigned + ' nhóm chưa có thứ tự lắp.');
    return warnings; // không giới hạn số nhãn trên một ảnh (người dùng yêu cầu bỏ cảnh báo quá 15 nhãn)
  }

  // Xuất: 4 góc chuẩn (tổng quan), từng cụm (iso), từng bước lắp (iso). Mỗi ảnh gửi về Ruby ghi ra file.
  function exportImages(format) {
    if (!view || view.parts.length === 0) {
      setStatus('Chưa có mô hình để xuất.', true);
      return;
    }
    imageMime = format === 'jpg' ? 'image/jpeg' : 'image/png';
    exportTransparent = exportSettings.transparent && imageMime === 'image/png'; // JPG không có kênh trong suốt
    exportLog = [];
    var renderer = null;
    var arrows = [];
    try {
      renderer = new THREE.WebGLRenderer({
        canvas: document.createElement('canvas'),
        antialias: true,
        preserveDrawingBuffer: true,
        alpha: exportTransparent
      });
      prepareRenderer(renderer);
      renderer.setPixelRatio(1);
      renderer.setSize(EXPORT_W, EXPORT_H, false);
      renderer.setClearColor(new THREE.Color(palette.bg), exportTransparent ? 0 : 1);
      var glCanvas = renderer.domElement;
      var out = document.createElement('canvas');
      out.width = EXPORT_W;
      out.height = EXPORT_H;
      var ctx = out.getContext('2d');

      // 1. Tổng quan: bốn góc chuẩn theo trạng thái hiện tại của khung 3D.
      var box = new THREE.Box3();
      view.parts.forEach(function (part) { box.expandByObject(part.mesh); });
      var center = box.getCenter(new THREE.Vector3());
      var radius = Math.max(box.getSize(new THREE.Vector3()).length() / 2 * 1.1, 1);
      EXPORT_VIEWS.forEach(function (spec) {
        var camera = orthoCamera(center, radius, spec.dir, spec.up);
        captureView(ctx, out, renderer, glCanvas, camera, spec.key, labels, null);
      });
      // Góc đang xem (cho món đồ không thẳng theo trục tọa độ): đúng hướng nhìn của khung 3D, tự căn vừa khung.
      var viewDir = viewDirection();
      captureView(ctx, out, renderer, glCanvas, fitCamera(box, viewDir, EXPORT_W / EXPORT_H), 'gocxem', labels, null);

      // Khung chung cho cụm và bước: lấy theo bố cục đã tách, để mọi ảnh cùng tỉ lệ.
      placeParts(function () { return 1; });
      var exploded = new THREE.Box3();
      view.parts.forEach(function (part) { exploded.expandByObject(part.mesh); });
      var iso = fitCamera(exploded, viewDir, EXPORT_W / EXPORT_H); // cụm và bước dùng góc đang xem

      // 2. Theo cụm: mỗi nhóm cấp đầu một ảnh, chỉ hiện cấu kiện của cụm đó ở vị trí lắp.
      treeNodes.forEach(function (node, index) {
        var ids = idsOf(node);
        var members = view.parts.filter(function (part) { return ids.indexOf(part.id) !== -1; });
        if (members.length === 0) return;
        placeParts(function () { return 0; });
        showParts(function (part) { return members.indexOf(part) !== -1; });
        colorParts(function () { return palette.face; });
        var tags = labels.filter(function (item) { return members.indexOf(item.part) !== -1; });
        captureView(ctx, out, renderer, glCanvas, iso, 'cum-' + padNumber(index + 1), tags, 'Cụm: ' + node.name);
        restoreParts();
      });

      // 3. Theo bước: mỗi số thứ tự là một bước. Đã lắp: xám; bước này: cam + mũi tên; chưa lắp: ẩn.
      stepOrders().forEach(function (k) {
        var isPast = function (part) { return part.order === null || part.order === undefined || part.order < k; };
        var isNow = function (part) { return part.order === k; };
        placeParts(function (part) { return isNow(part) ? 1 : 0; });
        showParts(function (part) { return isPast(part) || isNow(part); });
        colorParts(function (part) { return isNow(part) ? palette.hot : palette.past; });
        if (exportSettings.arrows) view.parts.forEach(function (part) { if (isNow(part)) addArrow(part, arrows); });
        var names = view.parts.filter(isNow).map(function (part) { return part.name; });
        var unique = names.filter(function (name, i) { return names.indexOf(name) === i; });
        var caption = ('Bước ' + k + ': ' + unique.join(', ')).slice(0, 90);
        var tags = labels.filter(function (item) { return isNow(item.part); });
        captureView(ctx, out, renderer, glCanvas, iso, 'buoc-' + padNumber(k), tags, caption);
        clearArrows(arrows);
        restoreParts();
      });

      send('export_done');
      var warnings = diagramWarnings();
      setStatus('Đã xuất ảnh.' + (warnings.length ? ' Cảnh báo: ' + warnings.join(' ') : ''), warnings.length > 0);
    } catch (error) {
      setStatus('Xuất ảnh thất bại: ' + error.message, true);
    } finally {
      clearArrows(arrows);
      if (view) restoreParts();
      if (renderer) releaseRenderer(renderer);
    }
  }


  // ---------- Xuất video lắp ráp theo bước ----------

  // Kiểu dữ liệu (MIME) mà trình duyệt trong hộp thoại quay được cho từng định dạng video; null nếu không quay được.
  // WebM thường có sẵn. MP4 (H.264) tùy bản trình duyệt của SketchUp, nên phải dò trước khi cho chọn.
  var VIDEO_TYPES = {
    webm: ['video/webm;codecs=vp9', 'video/webm'],
    mp4: ['video/mp4;codecs=avc1.42E01E', 'video/mp4;codecs=avc1', 'video/mp4']
  };
  var VIDEO_LABELS = { webm: 'WebM', mp4: 'MP4' };
  var ffmpegOk = false;   // Ruby báo plugin có ffmpeg đi kèm cho hệ điều hành này: MP4 dựng từng khung rồi ghép bằng ffmpeg
  var mp4Run = null;      // phiên xuất MP4 đang chạy {s, total, next}
  function pickVideoType(format) {
    if (!window.MediaRecorder || !window.MediaRecorder.isTypeSupported) return null;
    var candidates = VIDEO_TYPES[format] || [];
    for (var i = 0; i < candidates.length; i++) {
      if (window.MediaRecorder.isTypeSupported(candidates[i])) return candidates[i];
    }
    return null;
  }

  // Định dạng nào máy không quay được thì khóa trong ô chọn (kèm lời giải thích); đang chọn đúng định dạng đó thì chuyển sang định dạng khác.
  function updateVideoFormats() {
    Array.prototype.forEach.call(videoFormat.options, function (option) {
      var supported = (option.value === 'mp4' && (h264Ok || ffmpegOk)) || !!pickVideoType(option.value);
      option.disabled = !supported;
      option.textContent = VIDEO_LABELS[option.value] + (supported ? '' : ' (máy này không hỗ trợ)');
    });
    if (videoFormat.selectedOptions[0] && videoFormat.selectedOptions[0].disabled) {
      var usable = Array.prototype.filter.call(videoFormat.options, function (option) { return !option.disabled; })[0];
      if (usable) videoFormat.value = usable.value;
    }
  }

  // Camera của video: đúng góc đang xem, căn vừa theo bố cục đã tách, để mọi khung hình cùng một góc và tỉ lệ.
  function viewFrame(aspect) {
    var direction = viewDirection();
    placeParts(function () { return 1; });
    var box = new THREE.Box3();
    view.parts.forEach(function (part) { box.expandByObject(part.mesh); });
    placeParts(function () { return 0; });
    return fitCamera(box, direction, aspect);
  }

  // Chuẩn bị bộ vẽ video: renderer, canvas khung hình, camera iso. Trả về null nếu không xuất được (đã báo lỗi).
  function prepareVideo() {
    if (!view || view.parts.length === 0) {
      setStatus('Chưa có mô hình để xuất video.', true);
      return null;
    }
    // Cùng danh sách và cùng thứ tự với "Phát lắp ráp" trong khung 3D, để video khớp với bản xem trước.
    var useShots = !!VGDShots.evaluate(shots, scenes, 0); // có shot thì camera bay theo các shot; chưa có thì giữ góc đang xem như cũ
    var useTimeline = segments.length > 0 || useShots; // có segment (hoặc shot) thì video chạy đúng timeline; chưa có thì theo bước lắp như bản cũ
    pauseClock();
    clock.solo = null; // video luôn chạy cả timeline, không chạy riêng một segment
    var ordered = orderedParts();
    if (!useTimeline && ordered.length === 0) {
      setStatus('Chưa có chuyển động hay bước lắp để xuất video. Thêm segment trên timeline, hoặc nhập thứ tự lắp.', true);
      return null;
    }
    var renderer = new THREE.WebGLRenderer({
      canvas: document.createElement('canvas'),
      antialias: true,
      preserveDrawingBuffer: true
    });
    var quality = videoSettings();
    prepareRenderer(renderer);
    renderer.setPixelRatio(1);
    renderer.setSize(quality.width, quality.height, false);
    renderer.setClearColor(new THREE.Color(palette.bg), 1);
    var canvas = document.createElement('canvas');
    canvas.width = quality.width;
    canvas.height = quality.height;
    var steps = stepOrders();
    var tm = timing();
    var finish = useTimeline ? timelineSeconds() : playSeconds(steps.length, tm);
    var aspect = quality.width / quality.height;
    return {
      timeline: useTimeline,
      shots: useShots,
      renderer: renderer,
      glCanvas: renderer.domElement,
      canvas: canvas,
      ctx: canvas.getContext('2d'),
      camera: useShots ? shotVideoCamera(aspect) : viewFrame(aspect),
      width: quality.width,
      height: quality.height,
      fps: quality.fps,
      bps: quality.bps,
      scale: Math.min(quality.width, quality.height) / 720, // cỡ nhãn và chữ theo cạnh ngắn của khung (720 px = 1)
      arrows: [],
      arrowParts: [],
      ordered: ordered,
      steps: steps,
      timing: tm,
      finish: finish,
      total: finish + tm.hold
    };
  }

  // Camera video theo shot: phối cảnh như khung 3D chính (cùng góc nhìn dọc), đặt lại từng khung theo shot ở thời điểm đó.
  function shotVideoCamera(aspect) {
    var camera = new THREE.PerspectiveCamera(view.camera.fov, aspect, view.camera.near, view.camera.far);
    aimCamera(camera, VGDShots.evaluate(shots, scenes, 0).camera);
    return camera;
  }

  function aimCamera(camera, c) {
    camera.position.set(
      c.target[0] + c.dist * Math.sin(c.phi) * Math.cos(c.theta),
      c.target[1] + c.dist * Math.sin(c.phi) * Math.sin(c.theta),
      c.target[2] + c.dist * Math.cos(c.phi)
    );
    camera.up.set(0, 0, Math.sin(c.phi) < 0 ? -1 : 1);
    camera.lookAt(c.target[0], c.target[1], c.target[2]);
    camera.updateMatrixWorld();
  }

  function disposeVideo(s) {
    shotOverride = null;
    clearArrows(s.arrows);
    if (view) restoreParts();
    releaseRenderer(s.renderer);
  }

  // Vị trí t của một cấu kiện ở thời điểm tVideo (giây), đúng công thức của "Phát lắp ráp":
  // cấu kiện có thứ tự bay vào theo thứ tự xếp hạng, cấu kiện chưa có thứ tự ở vị trí lắp.
  function videoT(part, s, tVideo) {
    var rank = s.steps.indexOf(part.order); // cấu kiện cùng bước có cùng hạng
    if (rank < 0) return 0;
    var p = clamp((tVideo - rank * s.timing.stagger) / s.timing.fly, 0, 1);
    return (1 - p) * (1 - p);
  }

  // Vẽ khung hình ở thời điểm t (giây) vào canvas của s, theo đúng chuyển động của bản xem trước.
  // Mũi tên và chú thích chỉ là phần thêm: mũi tên khi cấu kiện bắt đầu bay, chú thích là cấu kiện đang bay.
  function drawTimelineFrame(t, s) {
    var flying;
    var arrowing;
    if (s.timeline) {
      var found = s.shots ? applyShot(t, false) : null; // đặt nhóm ẩn của scene ở thời điểm t (giữ nguyên chỗ ẩn tới shot kế)
      if (found) aimCamera(s.camera, found.camera);
      var pose = poseParts(t);
      if (s.shots) view.parts.forEach(function (part) { if (isPartHidden(part)) part.mesh.visible = false; });
      flying = pose.flying.filter(function (part) { return !s.shots || !isPartHidden(part); });
      arrowing = exportSettings.arrows ? pose.arrowing.filter(function (part) { return !s.shots || !isPartHidden(part); }) : [];
    } else {
      placeParts(function (part) { return videoT(part, s, t); });
      showParts(function () { return true; });
      flying = s.ordered.filter(function (part) {
        var p = clamp((t - s.steps.indexOf(part.order) * s.timing.stagger) / s.timing.fly, 0, 1);
        return p > 0 && p < 1;
      });
      arrowing = !exportSettings.arrows ? [] : s.ordered.filter(function (part) {
        var p = clamp((t - s.steps.indexOf(part.order) * s.timing.stagger) / s.timing.fly, 0, 1);
        return p > 0 && p < ARROW_UNTIL;
      });
    }
    if (!VIDEO_ARROWS_AND_CAPTION) arrowing = [];
    colorParts(function () { return palette.face; });
    var changed = arrowing.length !== s.arrowParts.length ||
      arrowing.some(function (part, i) { return part !== s.arrowParts[i]; });
    if (changed) {
      clearArrows(s.arrows);
      arrowing.forEach(function (part) { addArrow(part, s.arrows); });
      s.arrowParts = arrowing;
    }

    s.renderer.render(view.scene, s.camera);
    var ctx = s.ctx;
    ctx.fillStyle = palette.bg;
    ctx.fillRect(0, 0, s.width, s.height);
    ctx.drawImage(s.glCanvas, 0, 0);
    var guides = drawGuides(ctx, s.camera, s.shots ? view.parts.filter(function (part) { return !isPartHidden(part); }) : view.parts, s.width, s.height, VIDEO_LABEL_SCALE * s.scale);
    lastDraw = drawLabels(ctx, s.camera, s.shots ? labels.filter(function (item) { return !isPartHidden(item.part); }) : labels, s.width, s.height, VIDEO_LABEL_SCALE * s.scale, true);
    lastDraw.context = 'video';
    lastDraw.guides = guides.count;
    lastDraw.guideLength = guides.length;
    lastDraw.guideWidth = guides.width;
    lastDraw.dir = cameraDirection(s.camera);
    lastDraw.arrows = s.arrows.length;
    lastDraw.canvasWidth = s.width;
    lastDraw.canvasHeight = s.height;
    var captionScale = 0.9 * s.scale;
    if (!VIDEO_ARROWS_AND_CAPTION) {
      lastDraw.captionY = undefined; // video không có chữ chú thích
    } else if (flying.length) {
      var names = flying.map(function (part) { return part.name; });
      var unique = names.filter(function (name, i) { return names.indexOf(name) === i; });
      lastDraw.captionY = drawCaption(ctx, ('Đang lắp: ' + unique.join(', ')).slice(0, 90), s.width, s.height, captionScale);
    } else if (t >= s.finish) {
      lastDraw.captionY = drawCaption(ctx, 'Lắp ráp hoàn chỉnh', s.width, s.height, captionScale);
    }
  }

  // ---------- Ghép file WebM (cho video dựng từng khung) ----------

  function concatBytes(list) {
    var total = 0;
    list.forEach(function (part) { total += part.length; });
    var out = new Uint8Array(total);
    var at = 0;
    list.forEach(function (part) { out.set(part, at); at += part.length; });
    return out;
  }

  // Phần tử EBML: id (mảng byte) + kích thước 8 byte + dữ liệu.
  function ebml(id, payload) {
    var size = payload.length;
    var head = new Uint8Array(id.length + 8);
    head.set(id, 0);
    head[id.length] = 0x01;
    for (var i = 7; i >= 1; i--) {
      head[id.length + i] = size % 256;
      size = Math.floor(size / 256);
    }
    return concatBytes([head, payload]);
  }

  function ebmlUint(id, value) {
    var bytes = [];
    do { bytes.unshift(value % 256); value = Math.floor(value / 256); } while (value > 0);
    return ebml(id, new Uint8Array(bytes));
  }

  function ebmlText(id, text) {
    var bytes = new Uint8Array(text.length);
    for (var i = 0; i < text.length; i++) bytes[i] = text.charCodeAt(i) & 0x7f;
    return ebml(id, bytes);
  }

  function ebmlFloat(id, value) {
    var bytes = new Uint8Array(8);
    new DataView(bytes.buffer).setFloat64(0, value);
    return ebml(id, bytes);
  }

  // Dựng file WebM từ các gói đã mã hóa: chunks = [{data: Uint8Array, time: micro giây, key: bool}], theo thứ tự thời gian.
  // Mỗi cụm (cluster) bắt đầu ở khung chính (key); có bảng Cues để tua được. Trả về Uint8Array.
  function buildWebm(chunks, width, height, codecId, frameMicro) {
    var header = ebml([0x1A, 0x45, 0xDF, 0xA3], concatBytes([
      ebmlUint([0x42, 0x86], 1), ebmlUint([0x42, 0xF7], 1), ebmlUint([0x42, 0xF2], 4), ebmlUint([0x42, 0xF3], 8),
      ebmlText([0x42, 0x82], 'webm'), ebmlUint([0x42, 0x87], 4), ebmlUint([0x42, 0x85], 2)
    ]));
    var durationMs = chunks.length ? (chunks[chunks.length - 1].time + frameMicro) / 1000 : 0;
    var info = ebml([0x15, 0x49, 0xA9, 0x66], concatBytes([
      ebmlUint([0x2A, 0xD7, 0xB1], 1000000), ebmlText([0x4D, 0x80], 'VGD Render'), ebmlText([0x57, 0x41], 'VGD Render'),
      ebmlFloat([0x44, 0x89], durationMs)
    ]));
    var tracks = ebml([0x16, 0x54, 0xAE, 0x6B], ebml([0xAE], concatBytes([
      ebmlUint([0xD7], 1), ebmlUint([0x73, 0xC5], 1), ebmlUint([0x83], 1), ebmlUint([0x9C], 0), ebmlText([0x86], codecId),
      ebml([0xE0], concatBytes([ebmlUint([0xB0], width), ebmlUint([0xBA], height)]))
    ])));
    var clusters = [];
    var cues = [];
    var offset = info.length + tracks.length; // vị trí tính từ đầu dữ liệu Segment
    var open = null;
    function closeCluster() {
      if (!open) return;
      var cluster = ebml([0x1F, 0x43, 0xB6, 0x75], concatBytes(open.parts));
      cues.push(ebml([0xBB], concatBytes([
        ebmlUint([0xB3], open.time),
        ebml([0xB7], concatBytes([ebmlUint([0xF7], 1), ebmlUint([0xF1], offset)]))
      ])));
      clusters.push(cluster);
      offset += cluster.length;
      open = null;
    }
    chunks.forEach(function (chunk) {
      var ms = Math.round(chunk.time / 1000);
      if (!open || chunk.key || ms - open.time > 30000) {
        closeCluster();
        open = { time: ms, parts: [ebmlUint([0xE7], ms)] };
      }
      var block = new Uint8Array(4 + chunk.data.length);
      block[0] = 0x81; // track 1
      var relative = ms - open.time;
      block[1] = (relative >> 8) & 0xff;
      block[2] = relative & 0xff;
      block[3] = chunk.key ? 0x80 : 0x00;
      block.set(chunk.data, 4);
      open.parts.push(ebml([0xA3], block));
    });
    closeCluster();
    var segment = ebml([0x18, 0x53, 0x80, 0x67], concatBytes([info, tracks].concat(clusters, [ebml([0x1C, 0x53, 0xBB, 0x6B], concatBytes(cues))])));
    return concatBytes([header, segment]);
  }

  // ---------- Quay / dựng video ----------

  function sleep(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, ms); });
  }

  // Trình duyệt có bộ mã hóa từng khung (WebCodecs) không. Có thì WebM được dựng từng khung, đúng số khung/giây.
  function frameEncoderAvailable() {
    return typeof window.VideoEncoder === 'function' && typeof window.VideoFrame === 'function';
  }

  var FRAME_CODECS = [['vp09.00.50.08', 'V_VP9'], ['vp8', 'V_VP8']];

  // Chọn bộ mã hóa WebM dùng được cho kích thước và khung/giây này; null nếu không có.
  function pickFrameCodec(s) {
    var index = 0;
    var next = function () {
      if (index >= FRAME_CODECS.length) return Promise.resolve(null);
      var entry = FRAME_CODECS[index++];
      var config = { codec: entry[0], width: s.width, height: s.height, bitrate: s.bps, framerate: s.fps };
      return Promise.resolve(window.VideoEncoder.isConfigSupported(config)).then(function (result) {
        return result && result.supported ? { config: config, codecId: entry[1] } : next();
      }, next);
    };
    return next();
  }

  function finishVideo(s, blob, format, note) {
    recording = false;
    disposeVideo(s);
    var reader = new FileReader();
    reader.onload = function () {
      send('save_video', { data: reader.result, ext: format });
      setStatus(s.timeline ? 'Đã quay video theo timeline (' + segments.length + ' segment' + (s.shots ? ', camera theo ' + shots.length + ' shot' : '') + ')' + (note || '') + '.' : 'Đã quay video lắp ráp (' + s.ordered.length + ' cấu kiện có thứ tự)' + (note || '') + '.');
    };
    reader.readAsDataURL(blob);
  }

  // ---------- H.264 (MP4) dựng từng khung ngay trong trình duyệt ----------
  // SketchUp 2024 (Chrome 112) mã hóa được H.264 bằng WebCodecs, nên MP4 dựng thẳng trong hộp thoại, không cần chương trình ngoài.
  // Hồ sơ Baseline (không B-frame, nên thứ tự gói = thứ tự hiển thị), mức (level) chọn theo kích thước và khung/giây.
  var h264Ok = false; // trình duyệt có WebCodecs mã hóa được H.264 (dò lúc mở, xem probeH264)
  var H264_LEVELS = [ // [mức, số macroblock mỗi khung tối đa, macroblock mỗi giây tối đa] theo bảng mức của H.264
    [0x1f, 3600, 108000], [0x20, 5120, 216000], [0x28, 8192, 245760], [0x2a, 8704, 522240], [0x32, 22080, 589824], [0x33, 36864, 983040]
  ];

  function h264Codecs(s) {
    var frameMb = Math.ceil(s.width / 16) * Math.ceil(s.height / 16);
    var fitting = H264_LEVELS.filter(function (level) { return frameMb <= level[1] && frameMb * s.fps <= level[2]; });
    // Mức 4.0 trở lên thử trước: có máy (bộ mã hóa phần cứng) báo Encoding error ở mức 3.1 khi khung 1280 × 720 / 30 chạm đúng giới hạn mức 3.1,
    // trong khi 1920 × 1080 (mức 4.0) vẫn chạy. Mức cao hơn mức tối thiểu vẫn hợp lệ cho người xem.
    var ordered = fitting.filter(function (level) { return level[0] >= 0x28; }).concat(fitting.filter(function (level) { return level[0] < 0x28; }));
    return ordered.map(function (level) {
      return 'avc1.42E0' + (level[0] < 16 ? '0' : '') + level[0].toString(16).toUpperCase();
    });
  }

  // Chọn bộ mã hóa H.264 dùng được cho kích thước và khung/giây này; null nếu không có. Xin định dạng gói 'avc' (có tiền tố độ dài, kèm avcC)
  // nếu trình duyệt hiểu tùy chọn avc.format; định dạng thật của gói được nhận dạng lại lúc ghép (encodeMp4InBrowser).
  function pickH264Config(s) {
    var codecs = h264Codecs(s);
    var index = 0;
    var next = function () {
      if (index >= codecs.length) return Promise.resolve(null);
      var base = { codec: codecs[index++], width: s.width, height: s.height, bitrate: s.bps, framerate: s.fps };
      var wanted = Object.assign({ avc: { format: 'avc' } }, base);
      return Promise.resolve(window.VideoEncoder.isConfigSupported(wanted)).then(function (result) {
        if (!result || !result.supported) return next();
        var avc = !!(result.config && result.config.avc && result.config.avc.format === 'avc');
        return { config: avc ? wanted : base, avcFormat: avc ? 'avc' : 'annexb' };
      }, next);
    };
    return next();
  }

  // Mọi cách mã hóa H.264 dùng được, theo thứ tự thử: mỗi mức phù hợp với bộ mã hóa mặc định (thường là phần cứng) rồi bộ mã hóa phần mềm.
  // Máy báo "hỗ trợ" nhưng lúc mã hóa thật lại báo Encoding error (hay gặp ở bộ mã hóa phần cứng) thì còn cách khác để thử.
  function pickH264Attempts(s) {
    var found = [];
    var jobs = [];
    var codecs = h264Codecs(s);
    codecs.slice(0, 4).forEach(function (codec) { jobs.push({ codec: codec, mode: null }); }); // bộ mã hóa mặc định: lần lượt các mức
    codecs.slice(0, 2).forEach(function (codec) { jobs.push({ codec: codec, mode: 'prefer-software' }); }); // rồi bộ mã hóa phần mềm
    var next = function (i) {
      if (i >= jobs.length) return Promise.resolve(found);
      var base = { codec: jobs[i].codec, width: s.width, height: s.height, bitrate: s.bps, framerate: s.fps };
      if (jobs[i].mode) base.hardwareAcceleration = jobs[i].mode;
      var wanted = Object.assign({ avc: { format: 'avc' } }, base);
      return Promise.resolve(window.VideoEncoder.isConfigSupported(wanted)).then(function (result) {
        if (result && result.supported) {
          var avc = !!(result.config && result.config.avc && result.config.avc.format === 'avc');
          found.push({ config: avc ? wanted : base, avcFormat: avc ? 'avc' : 'annexb', software: jobs[i].mode === 'prefer-software' });
        }
        return next(i + 1);
      }, function () { return next(i + 1); });
    };
    return next(0);
  }

  function probeH264() {
    h264Ok = false;
    if (!frameEncoderAvailable()) { updateVideoFormats(); return; }
    pickH264Config({ width: 1280, height: 720, fps: 30, bps: 4000000 }).then(function (choice) {
      h264Ok = !!choice;
      updateVideoFormats();
    }, function () { updateVideoFormats(); });
  }

  var frameAbort = false; // người dùng bấm Hủy trong lúc dựng từng khung

  // Vẽ từng khung (khung i ở đúng thời điểm i / fps) rồi mã hóa. Trả về Promise {chunks, description}; lỗi hoặc Hủy thì từ chối, đã đóng bộ mã hóa.
  function encodeFramesWith(s, choice) {
    var chunks = [];
    var description = null;
    var failure = null;
    frameAbort = false;
    videoCancel.hidden = false;
    var encoder = new window.VideoEncoder({
      output: function (chunk, meta) {
        var data = new Uint8Array(chunk.byteLength);
        chunk.copyTo(data);
        chunks.push({ data: data, time: chunk.timestamp, key: chunk.type === 'key' });
        if (!description && meta && meta.decoderConfig && meta.decoderConfig.description) description = new Uint8Array(meta.decoderConfig.description.slice ? meta.decoderConfig.description.slice(0) : meta.decoderConfig.description);
      },
      error: function (error) { failure = error; }
    });
    var finish = function () { videoCancel.hidden = true; };
    try {
      encoder.configure(choice.config);
    } catch (error) {
      finish();
      return Promise.reject(error);
    }
    var total = Math.ceil(s.total * s.fps);
    var frameMicro = Math.round(1e6 / s.fps);
    var keyEvery = 2 * s.fps;
    var i = 0;
    var step = function () {
      if (failure) throw failure;
      if (frameAbort) throw new Error('Đã hủy xuất video.');
      if (typeof encoder.encodeQueueSize === 'number' && encoder.encodeQueueSize > 12) return sleep(4).then(step); // bộ mã hóa chưa theo kịp: chờ, đừng dồn khung (dồn quá dễ gây Encoding error)
      var stop = Math.min(total, i + 6);
      for (; i < stop; i++) {
        drawTimelineFrame(i / s.fps, s);
        var frame = new window.VideoFrame(s.canvas, { timestamp: Math.round(i * 1e6 / s.fps), duration: frameMicro });
        encoder.encode(frame, { keyFrame: i % keyEvery === 0 });
        frame.close();
      }
      videoRun = { frames: i, total: total, fps: s.fps, codec: choice.config.codec };
      setStatus('Đang dựng video lắp ráp: ' + Math.round(i / total * 100) + ' % (' + s.width + ' × ' + s.height + ', ' + s.fps + ' khung/giây)...');
      if (i < total) return sleep(0).then(step);
      return encoder.flush();
    };
    return step().then(function () {
      if (failure) throw failure;
      encoder.close();
      finish();
      return { chunks: chunks, description: description, frameMicro: frameMicro };
    }, function (error) {
      try { encoder.close(); } catch (e) { /* đã đóng */ }
      finish();
      throw error;
    });
  }

  function videoFailed(s, error) {
    recording = false;
    disposeVideo(s);
    setStatus('Dựng video thất bại: ' + (error && error.message ? error.message : error), true);
  }

  // Dựng video WebM từng khung: máy chậm chỉ lâu hơn chứ video vẫn đủ số khung/giây.
  function encodeVideoFrames(s, format, fallbackMime) {
    recording = true;
    setStatus('Đang dựng video lắp ráp (' + s.width + ' × ' + s.height + ', ' + s.fps + ' khung/giây)...');
    pickFrameCodec(s).then(function (choice) {
      if (!choice) {
        if (!fallbackMime) throw new Error('trình duyệt không mã hóa được video ở kích thước này.');
        recordRealtime(s, format, fallbackMime, ' (bộ mã hóa từng khung không dùng được ở kích thước này nên quay theo thời gian thực, có thể giật)');
        return null;
      }
      return encodeFramesWith(s, choice).then(function (result) {
        var bytes = buildWebm(result.chunks, s.width, s.height, choice.codecId, result.frameMicro);
        videoRun.bytes = bytes.length;
        videoRun.chunks = result.chunks.length;
        finishVideo(s, new Blob([bytes], { type: 'video/webm' }), format, ', ' + s.fps + ' khung/giây đủ khung');
      });
    }).catch(function (error) { videoFailed(s, error); });
  }

  // Các mức Chất lượng dựng sẵn thấp hơn cỡ đang lỗi mà bộ mã hóa H.264 của máy chấp nhận (tên như trong danh sách). Chỉ hỏi isConfigSupported, không mã hóa thử.
  function mp4Suggestions(s) {
    var labels = [];
    var keys = ['ultra', 'high', 'standard', 'fast'].filter(function (key) {
      var spec = videoSettingsOf(QUALITY[key], false);
      return spec.width * spec.height * spec.fps < s.width * s.height * s.fps;
    });
    var next = function (i) {
      if (i >= keys.length) return Promise.resolve(labels);
      var option = document.querySelector('#quality option[value="' + keys[i] + '"]');
      return pickH264Config(videoSettingsOf(QUALITY[keys[i]], false)).then(function (choice) {
        if (choice && option) labels.push(option.textContent);
        return next(i + 1);
      }, function () { return next(i + 1); });
    };
    return next(0);
  }

  // Dựng video MP4 (H.264) từng khung trong trình duyệt. Không có bộ mã hóa H.264 ở kích thước này thì chuyển sang ffmpeg đi kèm (nếu có).
  function encodeMp4InBrowser(s) {
    recording = true;
    setStatus('Đang dựng video MP4 (' + s.width + ' × ' + s.height + ', ' + s.fps + ' khung/giây)...');
    pickH264Attempts(s).then(function (attempts) {
      if (attempts.length === 0) {
        if (!ffmpegOk) {
          // Không đổi mức đã chọn; chỉ báo rõ cỡ bị từ chối và các mức thấp hơn mà máy này mã hóa được.
          return mp4Suggestions(s).then(function (labels) {
            throw new Error('máy này không mã hóa được H.264 ở ' + s.width + ' × ' + s.height + ', ' + s.fps + ' khung/giây.' +
              (labels.length ? ' MP4 xuất được trên máy này: ' + labels.join('; ') + '. Hãy chọn một mức đó hoặc chọn WebM.' : ' Hãy giảm kích thước hoặc chọn WebM.'));
          });
        }
        recording = false;
        exportMp4(s);
        return null;
      }
      // Thử lần lượt từng cách; một cách báo lỗi (Encoding error...) thì thử cách kế, hết cách thì ffmpeg đi kèm (nếu có), không thì báo lỗi.
      var attempt = function (index) {
        return encodeFramesWith(s, attempts[index]).catch(function (error) {
          if (frameAbort) throw error; // người dùng Hủy: không thử lại
          if (index + 1 < attempts.length) {
            setStatus('Bộ mã hóa H.264 báo lỗi (' + (error && error.message ? error.message : error) + '), thử cách khác (' + (index + 2) + ' / ' + attempts.length + ')...');
            return attempt(index + 1);
          }
          if (ffmpegOk) return null; // chuyển sang ffmpeg đi kèm
          throw new Error((error && error.message ? error.message : error) + ' (đã thử ' + attempts.length + ' cách mã hóa H.264). Hãy chọn WebM, hoặc giảm kích thước và khung hình.');
        });
      };
      return attempt(0).then(function (result) {
        if (result === null) {
          recording = false;
          exportMp4(s);
          return null;
        }
        return finishMp4(s, result);
      });
    }).catch(function (error) { videoFailed(s, error); });
  }

  // Ghép gói H.264 đã mã hóa thành MP4 (dùng cả cho video của khung Render). Trả { bytes, avcFormat }.
  function muxMp4(s, result) {
    // Nhận dạng định dạng gói theo kết quả thật: có cấu hình avcC kèm theo là gói có tiền tố độ dài (avc); không có thì là Annex B (mã bắt đầu 00 00 01).
    var avcFormat = result.description ? 'avc' : 'annexb';
    var muxed;
    if (avcFormat === 'avc') {
      if (result.description.length < 7 || (result.description[4] & 3) !== 3) throw new Error('bộ mã hóa không cho cấu hình H.264 (avcC) hợp lệ.');
      muxed = { samples: result.chunks, avcC: result.description };
    } else {
      muxed = VGDMp4.fromAnnexB(result.chunks);
    }
    return { bytes: VGDMp4.build({ samples: muxed.samples, width: s.width, height: s.height, fps: s.fps, avcC: muxed.avcC }), avcFormat: avcFormat };
  }

  // Ghép gói H.264 đã mã hóa thành MP4 và lưu.
  function finishMp4(s, result) {
    var mux = muxMp4(s, result);
    var bytes = mux.bytes;
    var avcFormat = mux.avcFormat;
    videoRun.bytes = bytes.length;
    videoRun.chunks = result.chunks.length;
    videoRun.avcFormat = avcFormat;
    finishVideo(s, new Blob([bytes], { type: 'video/mp4' }), 'mp4', ', H.264, ' + s.fps + ' khung/giây đủ khung');
  }

  // Quay theo thời gian thực bằng MediaRecorder (MP4, hoặc máy không có WebCodecs): khung vẽ chậm hơn thời gian cho phép thì bị rớt.
  function recordRealtime(s, format, mime, note) {
    var chunks = [];
    var frameId = null;
    try {
      var recorder = new MediaRecorder(s.canvas.captureStream(s.fps), { mimeType: mime, videoBitsPerSecond: s.bps });
      recorder.ondataavailable = function (event) {
        if (event.data && event.data.size) chunks.push(event.data);
      };
      recorder.onstop = function () {
        finishVideo(s, new Blob(chunks, { type: mime.split(';')[0] }), format, note);
      };

      recording = true;
      var startedAt = performance.now();
      recorder.start();
      var tick = function (now) {
        var t = (now - startedAt) / 1000;
        if (t >= s.total) {
          recorder.stop();
          return;
        }
        drawTimelineFrame(t, s);
        frameId = requestAnimationFrame(tick);
      };
      frameId = requestAnimationFrame(tick);
      setStatus('Đang quay video lắp ráp (' + s.width + ' × ' + s.height + ', ' + s.fps + ' khung/giây, thời gian thực)...');
    } catch (error) {
      recording = false;
      if (frameId) cancelAnimationFrame(frameId);
      disposeVideo(s);
      setStatus('Quay video thất bại: ' + error.message, true);
    }
  }

  // ---------- Xuất MP4 bằng ffmpeg đi kèm ----------
  // Vẽ từng khung (đúng thời điểm i / fps, nên đủ khung/giây dù máy chậm), gửi PNG sang Ruby; chờ Ruby báo đã ghi (onMp4Ack) rồi mới gửi khung sau.
  // Ruby ghép bằng ffmpeg và báo tiến độ (onMp4Progress), xong thì onMp4Done, lỗi hoặc Hủy thì onMp4Failed.
  function exportMp4(prepared) {
    var s = prepared || prepareVideo();
    if (!s) return;
    recording = true;
    mp4Run = { s: s, total: Math.ceil(s.total * s.fps), next: 0 };
    videoRun = { frames: 0, total: mp4Run.total, fps: s.fps, codec: 'mp4-ffmpeg' };
    videoCancel.hidden = false;
    setStatus('Đang chuẩn bị xuất MP4...');
    send('mp4_begin', { width: s.width, height: s.height, fps: s.fps, bps: s.bps, total: mp4Run.total });
  }

  function mp4SendFrame() {
    var run = mp4Run;
    if (!run) return;
    if (run.next >= run.total) {
      setStatus('Đang ghép video MP4...');
      send('mp4_encode');
      return;
    }
    drawTimelineFrame(run.next / run.s.fps, run.s);
    send('mp4_frame', { index: run.next, data: run.s.canvas.toDataURL('image/png') });
    videoRun.frames = run.next + 1;
    setStatus('Đang dựng khung ' + (run.next + 1) + ' / ' + run.total + ' (' + run.s.width + ' × ' + run.s.height + ', ' + run.s.fps + ' khung/giây)...');
  }

  function mp4End() {
    var run = mp4Run;
    mp4Run = null;
    recording = false;
    videoCancel.hidden = true;
    if (run) disposeVideo(run.s);
  }

  videoCancel.addEventListener('click', function () {
    if (mp4Run) send('mp4_cancel');
    else frameAbort = true;
  });

  // Xuất video: WebM dựng từng khung nếu trình duyệt có WebCodecs (đủ khung/giây); còn lại quay theo thời gian thực bằng MediaRecorder.
  function exportVideo(format) {
    if (recording) return;
    if (format === 'mp4' && h264Ok) { // ưu tiên dựng thẳng trong trình duyệt (H.264 qua WebCodecs); không được thì ffmpeg đi kèm
      var prepared = prepareVideo();
      if (prepared) encodeMp4InBrowser(prepared);
      return;
    }
    if (format === 'mp4' && ffmpegOk) {
      exportMp4();
      return;
    }
    var byFrame = format === 'webm' && frameEncoderAvailable();
    var mime = pickVideoType(format);
    if (!byFrame) {
      if (!window.MediaRecorder || !HTMLCanvasElement.prototype.captureStream) {
        setStatus('Trình duyệt này không quay được video.', true);
        return;
      }
      if (!mime) {
        var other = format === 'webm' ? '' : ' Hãy chọn WebM.';
        setStatus('Trình duyệt này không quay được video ' + (VIDEO_LABELS[format] || format) + '.' + other, true);
        return;
      }
    }
    var s = prepareVideo();
    if (!s) return;
    if (byFrame) encodeVideoFrames(s, format, mime);
    else recordRealtime(s, format, mime, '');
  }

  // ---------- Timeline chuyển động (segment) ----------
  // Nguồn dữ liệu: danh sách segment trong `segments`. Phát và video theo segment khi có (poseParts); chưa có segment thì dùng code bước cũ (startPlayback, videoT).

  var SEG_PX = 40;          // pixel mỗi giây (Alt + cuộn chuột thu phóng trong khoảng ZOOM_MIN..ZOOM_MAX)
  var ZOOM_MIN = 10;
  var ZOOM_MAX = 160;
  var SEG_ROW = 28;         // chiều cao một làn (pixel)
  var GUTTER = 58;          // lề trái (pixel) để ghi tên làn, không đè lên segment
  var SNAP = 0.1;           // kéo thả làm tròn tới 0,1 giây
  var segments = [];        // danh sách segment đang sửa
  var segSelected = null;   // segment chính (cuối cùng được chọn): ô thuộc tính hiển thị segment này
  var segSel = [];          // mọi id đang chọn (chọn nhiều); luôn chứa segSelected khi có
  var segClipboard = null;  // các segment vừa cắt hoặc sao chép (mảng)
  var segMarquee = null;    // khung quét chọn đang kéo
  var segUndo = [];         // các danh sách cũ trước mỗi thao tác
  var segRedo = [];         // các danh sách vừa bị Hoàn tác (Ctrl + Shift + Z làm lại); thao tác mới thì xóa
  var segDirty = false;     // có thay đổi chưa lưu
  var segBlocked = false;   // dữ liệu trong model không đọc được: không cho lưu đè
  var segDrag = null;       // thao tác kéo đang diễn ra
  var scenes = [];          // danh sách scene đang sửa (phần Scene bên dưới)
  var shots = [];           // làn Scene: mỗi shot là một scene đặt lên timeline (shots.js)
  // Clip (xem phần Clip bên dưới): segments / shots chỉ giữ clip đang mở, clip khác nằm ở segOther / shotsOther.
  var clips = [{ id: 'c1', name: 'Clip 1' }];
  var activeClip = 'c1';
  var segOther = [];
  var shotsOther = [];
  var segTouched = false;   // đã sửa segment ở clip vừa rời (lịch sử Hoàn tác đã xóa): vẫn hỏi lưu khi đóng
  var scTouched = false;
  var shotSelected = null;  // id shot đang chọn
  var shotDrag = null;      // thao tác kéo shot đang diễn ra
  var shotOverride = null;  // khi phát / tua theo timeline: scene của shot hiện tại, quyết định nhóm ẩn trong khung 3D và video
  var tlMode = 'animation'; // 'animation' (segment) hoặc 'scene' (shot); nút Switch View đổi qua lại
  var SHOT_ROW = 26;        // chiều cao làn Scene (pixel)
  var tlRuler = document.getElementById('tl-ruler');
  var tlLanes = document.getElementById('tl-lanes');
  var tlScroll = document.getElementById('tl-scroll');
  var tlPlayhead = document.createElement('div'); // vạch chạy theo thời gian, nằm trong vùng cuộn của timeline
  tlPlayhead.className = 'tl-playhead';
  tlPlayhead.hidden = true;
  tlScroll.appendChild(tlPlayhead);
  var tlInfo = document.getElementById('tl-info');
  var tlMenu = document.getElementById('tl-menu');
  var tlForm = document.getElementById('tl-form');
  var tlEmpty = document.getElementById('tl-empty');
  var tlName = document.getElementById('tl-name');
  var tlStart = document.getElementById('tl-start');
  var tlDuration = document.getElementById('tl-duration');
  var tlLane = document.getElementById('tl-lane');
  var tlMembers = document.getElementById('tl-members');
  var tlMulti = document.getElementById('tl-multi');
  var tlTemplates = document.getElementById('tl-templates');
  var tlDisassemble = document.getElementById('tl-disassemble');
  var tlEasing = document.getElementById('tl-easing');
  var tlSort = document.getElementById('tl-sort');
  var tlReverse = document.getElementById('tl-reverse');
  var tlInterval = document.getElementById('tl-interval');
  var tlDistance = document.getElementById('tl-distance');
  var tlDistanceAuto = document.getElementById('tl-distance-auto');
  var tlDistanceUnit = document.getElementById('tl-distance-unit');
  var tlBefore = document.getElementById('tl-before');
  var tlAfter = document.getElementById('tl-after');
  var tlRotate = document.getElementById('tl-rotate');
  var tlBounce = document.getElementById('tl-bounce');
  var tlLand = document.getElementById('tl-land');
  var tlKind = document.getElementById('tl-kind');
  var tlPreview = document.getElementById('tl-preview');
  var lastMemberBox = -1; // ô cấu kiện vừa bấm (danh sách vẽ lại sau mỗi thay đổi nên giữ ở ngoài): Shift + bấm ô khác chọn / bỏ cả khoảng (như D5)
  var tlDoorOpts = document.getElementById('tl-door-opts');
  var tlFlyOpts = document.getElementById('tl-fly-opts');
  var tlFlyDir = document.getElementById('tl-fly-dir');
  var tlOrder = document.getElementById('tl-order');
  var tlHinge = document.getElementById('tl-hinge');
  var tlOpenAngle = document.getElementById('tl-open-angle');
  var tlOpenFlip = document.getElementById('tl-open-flip');
  var tlRotateOpts = document.getElementById('tl-rotate-opts');
  var tlRotateAxis = document.getElementById('tl-rotate-axis');
  var tlRotateAngle = document.getElementById('tl-rotate-angle');
  var tlRotateAuto = document.getElementById('tl-rotate-auto');
  var tlRotateRandom = document.getElementById('tl-rotate-random');
  var UNIT_MM = { mm: 1, cm: 10, m: 1000, 'in': 25.4, ft: 304.8 }; // đơn vị chiều dài của file SketchUp -> mm (đơn vị dữ liệu 3D)
  var modelUnit = 'mm';     // đơn vị đang dùng của model, do Ruby gửi (onUnits)
  var tlIntervalValue = document.getElementById('tl-interval-value');
  var tlEach = document.getElementById('tl-each');
  var tlStagger = document.getElementById('tl-stagger');
  var tlButtons = {
    add: document.getElementById('tl-add'), undo: document.getElementById('tl-undo'), copy: document.getElementById('tl-copy'),
    cut: document.getElementById('tl-cut'), paste: document.getElementById('tl-paste'), dup: document.getElementById('tl-dup'),
    del: document.getElementById('tl-del'), save: document.getElementById('tl-save'), solo: document.getElementById('tl-solo')
  };

  function snapTime(value) {
    return Math.round(value / SNAP) * SNAP;
  }

  function memberName(member) {
    if (typeof member === 'number') {
      var found = items.filter(function (entry) { return entry.node.key === member; })[0];
      return found ? found.node.name : 'Cấu kiện';
    }
    var count = String(member).slice(1).split('-').length;
    return 'Ngoài phạm vi (' + count + ' bản)';
  }

  function segSelectedObject() {
    return segSelected ? VGDTimeline.find(segments, segSelected) : null;
  }

  // Id các segment đang chọn (chỉ những segment còn tồn tại).
  function segSelectedIds() {
    return segSel.filter(function (id) { return !!VGDTimeline.find(segments, id); });
  }

  function segLaneEnd(lane) {
    return segments.reduce(function (end, seg) {
      return seg.lane === lane ? Math.max(end, seg.start + seg.duration) : end;
    }, 0);
  }

  // Ghi một danh sách mới vào lịch sử (để Hoàn tác) rồi vẽ lại.
  function segCommit(next) {
    segUndo.push(segments);
    if (segUndo.length > UNDO_LIMIT) segUndo.shift();
    segRedo = [];
    segments = next;
    segDirty = true;
    renderTimeline();
  }

  // Kết quả thao tác từ timeline.js: ghi nếu được, báo lý do nếu bị từ chối.
  function segApply(result, okText) {
    if (!result.ok) {
      setStatus(result.reason, true);
      renderTimeline();
      return false;
    }
    segCommit(result.segments);
    if (okText) setStatus(okText);
    return true;
  }

  function segSelect(id) {
    segSelected = id;
    segSel = id ? [id] : [];
    renderTimeline();
  }

  // Chọn nhiều: ids theo thứ tự chọn, phần tử cuối là segment chính.
  function segSelectMany(ids) {
    segSel = ids.slice();
    segSelected = segSel.length ? segSel[segSel.length - 1] : null;
    renderTimeline();
  }

  function segSelectAll() {
    segSelectMany(segments.map(function (seg) { return seg.id; }));
    if (segments.length) setStatus('Đã chọn ' + plural(segments.length, 'segment') + ' của clip.');
  }

  function segIsSelected(id) {
    return segSel.indexOf(id) !== -1;
  }

  function renderRuler(span) {
    tlRuler.textContent = '';
    tlRuler.style.width = GUTTER + span * SEG_PX + 'px';
    var every = [1, 2, 5, 10, 30, 60].filter(function (n) { return n * SEG_PX >= 36; })[0] || 120; // thu nhỏ thì vạch thưa ra cho chữ khỏi chồng nhau
    for (var second = 0; second <= span; second += every) {
      var tick = document.createElement('span');
      tick.className = 'tl-tick';
      tick.style.left = GUTTER + second * SEG_PX + 'px';
      tick.textContent = second + 's';
      tlRuler.appendChild(tick);
    }
  }

  function renderBlock(seg) {
    var block = document.createElement('div');
    block.className = 'tl-seg' + (segIsSelected(seg.id) ? ' selected' : '') + (seg.members.length === 0 ? ' invalid' : '');
    block.dataset.id = seg.id;
    block.style.left = GUTTER + seg.start * SEG_PX + 'px';
    block.style.width = Math.max(4, seg.duration * SEG_PX) + 'px';
    block.style.top = '3px';
    block.title = seg.name + ' · ' + seg.members.length + ' cấu kiện · ' + seg.start.toFixed(1) + 's, dài ' + seg.duration.toFixed(1) + 's';
    var inScene = shotSceneAt(seg.start);
    if (inScene) block.title += ' · trong scene "' + inScene.name + '"';
    block.textContent = seg.name;
    var grip = document.createElement('span');
    grip.className = 'tl-grip';
    grip.setAttribute('aria-hidden', 'true');
    block.appendChild(grip);
    return block;
  }

  // Nút Tháo dỡ sáng khi segment đang ở bản "tháo": mẫu rời đi, riêng Mở cánh / Đóng cánh thì "Đóng cánh" mới là bản đảo.
  function isDismantledTemplate(name) {
    var template = VGDSegments.TEMPLATES[name];
    return template.dir === 'hinge' ? name === 'door_close' : template.out;
  }

  function renderInspector() {
    var seg = segSelectedObject();
    tlForm.hidden = !seg;
    tlEmpty.hidden = !!seg;
    if (editSeg && (!seg || seg.id !== editSeg || segSelectedIds().length !== 1)) { editSeg = null; eoGroup = false; renderEditObjects(); }
    if (segPick && (!seg || segSelectedIds().length !== 1)) setSegPick(false);
    if (editSeg) renderEditObjects();
    // Thẻ kiểu animation: chưa chọn segment thì bấm để tạo segment mới (như D5); đang chọn thì đổi kiểu cho segment đó.
    Array.prototype.forEach.call(tlTemplates.querySelectorAll('button'), function (button) {
      button.disabled = false;
      if (!seg) button.setAttribute('aria-pressed', 'false');
    });
    tlDisassemble.disabled = !seg || !VGDSegments.reversedTemplate(seg.template);
    if (!seg) tlDisassemble.setAttribute('aria-pressed', 'false');
    document.getElementById('tpl-hint').hidden = !!seg;
    followSelection(seg ? 'seg:' + seg.id : '');
    if (!seg) return;
    var count = segSelectedIds().length;
    var multi = count > 1;
    tlMulti.hidden = !multi;
    tlMulti.textContent = multi ? 'Đang chọn ' + count + ' segment. Mẫu, easing, nhịp, hiện / ẩn và hiệu ứng áp dụng cho tất cả; tên, thời điểm, làn và cấu kiện chỉ sửa được khi chọn một segment.' : '';
    [tlName, tlStart, tlDuration, tlLane].forEach(function (input) { input.disabled = multi; });
    tlMembers.parentNode.disabled = multi;
    tlName.value = seg.name;
    tlStart.value = String(seg.start);
    tlDuration.value = String(seg.duration);
    tlLane.value = String(seg.lane);
    tlEasing.value = seg.easing;
    tlSort.value = seg.sort;
    tlReverse.checked = seg.reverse;
    tlInterval.value = String(seg.interval);
    tlIntervalValue.textContent = secondsText(seg.interval);
    markIntervalPreset(seg.interval);
    showTiming(seg, seg.interval);
    tlEach.disabled = multi;
    tlStagger.disabled = multi;
    var tplDir = VGDSegments.TEMPLATES[seg.template].dir;
    var ownDistance = tplDir !== null && tplDir !== 'scale' && tplDir !== 'hinge'; // "Theo Tách rời" (cả bản rời đi) dùng khoảng cách ở mục Tách rời; Pop không bay nên không có khoảng cách
    tlDistanceUnit.textContent = modelUnit;
    tlDistanceAuto.checked = seg.distance === null;
    tlDistanceAuto.disabled = !ownDistance;
    tlDistance.disabled = !ownDistance || seg.distance === null;
    tlDistance.value = seg.distance === null ? '' : secondsText(seg.distance / UNIT_MM[modelUnit]);
    tlDistance.placeholder = ownDistance ? 'Tự động' : (tplDir === null ? 'Theo Tách rời' : 'Không bay');
    tlBefore.checked = seg.visibility.beforeStart;
    tlAfter.checked = seg.visibility.afterEnd;
    var isDoor = VGDSegments.TEMPLATES[seg.template].dir === 'hinge';
    tlDoorOpts.hidden = !isDoor;
    tlFlyOpts.hidden = VGDSegments.TEMPLATES[seg.template].dir !== 'pick';
    tlFlyDir.value = seg.flyDir;
    tlHinge.value = seg.hinge;
    tlOpenAngle.value = String(seg.openAngle);
    tlOpenFlip.checked = seg.openFlip;
    tlRotate.checked = seg.rotate;
    tlRotateOpts.hidden = !seg.rotate;
    tlRotateAxis.value = seg.rotateAxis;
    tlRotateAuto.checked = seg.rotateAngle === null;
    tlRotateAngle.disabled = seg.rotateAngle === null;
    tlRotateAngle.value = seg.rotateAngle === null ? '' : String(seg.rotateAngle);
    tlRotateAngle.placeholder = 'Tự động';
    tlRotateRandom.checked = seg.rotateRandom;
    tlRotateRandom.disabled = seg.rotateAngle === null; // góc tự động đã là ngẫu nhiên theo từng cấu kiện
    tlBounce.checked = seg.bounce;
    var canLand = VGDSegments.landsWithBounce(Object.assign({}, seg, { land: true }));
    tlLand.checked = seg.land && canLand;
    tlLand.disabled = !canLand;
    tlEasing.disabled = seg.land && canLand; // Nảy thay easing (như D5)
    tlEasing.title = tlEasing.disabled ? 'Đang bật Nảy khi chạm: đường nảy thay cho easing' : 'Đường cong tốc độ của mỗi cấu kiện';
    fillKindSelect(seg.template);
    Array.prototype.forEach.call(tlTemplates.querySelectorAll('button'), function (button) {
      // Bản rời đi của Trượt và Theo Tách rời không có thẻ riêng: sáng thẻ gốc.
      var ownCard = !!tlTemplates.querySelector('[data-template="' + seg.template + '"]'); // mẫu rời đi có thẻ riêng (Bay ra) thì không sáng thẻ gốc
      button.setAttribute('aria-pressed', String(button.dataset.template === seg.template || (!ownCard && button.dataset.template + '_out' === seg.template) || (button.dataset.template === 'door_open' && seg.template === 'door_close')));
    });
    tlDisassemble.setAttribute('aria-pressed', String(isDismantledTemplate(seg.template)));
    renderMemberOrder(seg);
    tlMembers.textContent = '';
    var numeric = items.map(function (entry) { return entry.node.key; });
    numeric.forEach(function (key, boxIndex) {
      var label = document.createElement('label');
      var box = document.createElement('input');
      box.type = 'checkbox';
      box.className = 'vgd-checkbox';
      box.checked = seg.members.indexOf(key) !== -1;
      box.addEventListener('click', function (event) {
        var boxes = tlMembers.querySelectorAll('input[type=checkbox]');
        if (event.shiftKey && lastMemberBox !== -1 && lastMemberBox !== boxIndex) {
          for (var i = Math.min(lastMemberBox, boxIndex); i <= Math.max(lastMemberBox, boxIndex); i++) if (boxes[i]) boxes[i].checked = box.checked;
        }
        lastMemberBox = boxIndex;
      });
      box.addEventListener('change', function () { segSetMembers(); });
      label.appendChild(box);
      label.appendChild(document.createTextNode(' ' + memberName(key)));
      tlMembers.appendChild(label);
    });
    seg.members.filter(function (member) { return typeof member !== 'number'; }).forEach(function (member) {
      var note = document.createElement('p');
      note.className = 'count';
      note.dataset.opaque = member;
      note.textContent = memberName(member) + ' (giữ nguyên)';
      tlMembers.appendChild(note);
    });
  }

  // Ô Kiểu ở đầu bảng segment (như ô đổi mẫu của D5): cùng danh sách với các thẻ ở tab Mẫu; mẫu không có thẻ (bản rời đi) thêm tạm một dòng.
  function fillKindSelect(template) {
    tlKind.textContent = '';
    var cards = Array.prototype.map.call(tlTemplates.querySelectorAll('button[data-template]'), function (b) { return b.dataset.template; });
    if (cards.indexOf(template) === -1) cards.push(template);
    cards.forEach(function (key) {
      var option = document.createElement('option');
      option.value = key;
      option.textContent = VGDSegments.TEMPLATE_NAMES[key] || key;
      tlKind.appendChild(option);
    });
    tlKind.value = template;
  }

  // Cột phải theo lựa chọn (như D5): chọn segment hoặc shot thì tự sang tab Thuộc tính, bỏ chọn hết thì về tab Mẫu.
  // Chỉ đổi khi lựa chọn đổi, để người dùng vẫn tự bấm tab được.
  var followKey = null;
  function followSelection(key) {
    if (key === followKey) return;
    var before = followKey;
    followKey = key;
    if (before === null || !rtabTemplate || editSeg) return; // lần vẽ đầu: giữ tab đã nhớ
    if (key) setRightTab('settings', false);
    else if (before) setRightTab('template', false);
  }

  // Thứ tự chạy của cấu kiện trong segment (như danh sách đối tượng của D5): thứ tự bấm chọn, kéo thả hoặc ▲ ▼ để đổi, × để bỏ.
  // Chỉ có tác dụng khi Sắp xếp = Thứ tự danh sách; sắp theo trục thì ghi chú cho biết.
  var orderDrag = -1;
  function segMoveMember(seg, from, to) {
    var numeric = seg.members.filter(function (key) { return typeof key === 'number'; });
    if (from < 0 || from >= numeric.length || to < 0 || to >= numeric.length || from === to) return;
    var moved = numeric.splice(from, 1)[0];
    numeric.splice(to, 0, moved);
    var opaque = seg.members.filter(function (key) { return typeof key !== 'number'; });
    segApply(VGDTimeline.setMembers(segments, seg.id, numeric.concat(opaque)), 'Đã đổi thứ tự: ' + memberName(moved) + ' chạy thứ ' + (to + 1) + '.');
  }
  function segRemoveMember(seg, key) {
    segApply(VGDTimeline.setMembers(segments, seg.id, seg.members.filter(function (m) { return m !== key; })), 'Đã bỏ ' + memberName(key) + ' khỏi segment.');
  }
  function renderMemberOrder(seg, box) {
    var tlOrder = box || document.getElementById('tl-order');
    tlOrder.textContent = '';
    var numeric = seg.members.filter(function (key) { return typeof key === 'number'; });
    if (numeric.length === 0) {
      var empty = document.createElement('p');
      empty.className = 'count';
      empty.textContent = 'Chưa có cấu kiện. Tick ở danh sách dưới hoặc bấm Chọn trên 3D.';
      tlOrder.appendChild(empty);
      return;
    }
    if (seg.sort !== 'order') {
      var note = document.createElement('p');
      note.className = 'count';
      note.textContent = 'Đang sắp theo ' + (seg.sort === 'radial' ? 'khoảng cách từ tâm' : 'trục ' + seg.sort.toUpperCase()) + ': thứ tự dưới đây chỉ dùng khi Sắp xếp là Theo danh sách.';
      tlOrder.appendChild(note);
    }
    numeric.forEach(function (key, index) {
      var row = document.createElement('div');
      row.className = 'tl-order-row';
      row.draggable = true;
      row.dataset.key = String(key);
      var name = document.createElement('span');
      name.className = 'tl-order-name';
      name.textContent = (index + 1) + '. ' + memberName(key);
      row.appendChild(name);
      [['▲', 'Lên trước', index - 1], ['▼', 'Xuống sau', index + 1]].forEach(function (spec) {
        var button = document.createElement('button');
        button.type = 'button';
        button.className = 'tl-order-btn';
        button.textContent = spec[0];
        button.title = spec[1];
        button.setAttribute('aria-label', spec[1] + ': ' + memberName(key));
        button.disabled = spec[2] < 0 || spec[2] >= numeric.length;
        button.addEventListener('click', function () { segMoveMember(seg, index, spec[2]); });
        row.appendChild(button);
      });
      var remove = document.createElement('button');
      remove.type = 'button';
      remove.className = 'tl-order-btn';
      remove.textContent = '×';
      remove.title = 'Bỏ khỏi segment';
      remove.setAttribute('aria-label', 'Bỏ ' + memberName(key) + ' khỏi segment');
      remove.addEventListener('click', function () { segRemoveMember(seg, key); });
      row.appendChild(remove);
      row.addEventListener('dragstart', function (event) {
        orderDrag = index;
        event.dataTransfer.effectAllowed = 'move';
        try { event.dataTransfer.setData('text/plain', String(key)); } catch (e) { /* bỏ qua */ }
      });
      row.addEventListener('dragover', function (event) { if (orderDrag !== -1) { event.preventDefault(); row.classList.add('drop-target'); } });
      row.addEventListener('dragleave', function () { row.classList.remove('drop-target'); });
      row.addEventListener('drop', function (event) {
        event.preventDefault();
        row.classList.remove('drop-target');
        var from = orderDrag;
        orderDrag = -1;
        segMoveMember(seg, from, index);
      });
      row.addEventListener('dragend', function () { orderDrag = -1; });
      tlOrder.appendChild(row);
    });
  }

  // Lấy danh sách cấu kiện từ các ô đánh dấu, giữ nguyên mục ngoài phạm vi.
  function segSetMembers() {
    var seg = segSelectedObject();
    if (!seg) return;
    var boxes = tlMembers.querySelectorAll('input[type=checkbox]');
    var keys = items.map(function (entry) { return entry.node.key; });
    var checked = {};
    keys.forEach(function (key, index) { if (boxes[index] && boxes[index].checked) checked[key] = true; });
    // Giữ thứ tự đang có (thứ tự bấm chọn, như D5); cấu kiện mới tick thêm vào cuối, theo thứ tự cây.
    var picked = seg.members.filter(function (key) { return typeof key === 'number' && checked[key]; });
    keys.forEach(function (key) { if (checked[key] && picked.indexOf(key) === -1) picked.push(key); });
    var opaque = seg.members.filter(function (member) { return typeof member !== 'number'; });
    segApply(VGDTimeline.setMembers(segments, seg.id, picked.concat(opaque)), 'Đã cập nhật cấu kiện của segment.');
  }

  function updateTimelineButtons() {
    var count = segSelectedIds().length;
    tlButtons.undo.disabled = segUndo.length === 0;
    tlButtons.copy.disabled = count === 0;
    tlButtons.cut.disabled = count === 0;
    tlButtons.dup.disabled = count === 0;
    tlButtons.del.disabled = count === 0;
    tlButtons.paste.disabled = !segClipboard;
    tlButtons.save.disabled = !(segDirty || Object.keys(pending).length > 0) || segBlocked;
    tlButtons.solo.disabled = count !== 1 || !view;
    tlPreview.disabled = tlButtons.solo.disabled;
  }

  var tlWidth = 0;          // bề ngang vùng timeline lúc vẽ gần nhất (vẽ lại khi cửa sổ hoặc thanh chia đổi cỡ)

  // Báo Ruby phần chưa lưu (để hỏi lưu khi đóng hộp thoại). Chỉ tính thay đổi do người dùng sửa (có lịch sử Hoàn tác):
  // segment tự tạo từ các bước lúc mở lần đầu không bị coi là việc chưa lưu. Gửi chậm một nhịp và chỉ khi nội dung đổi.
  var unsavedSent = '';
  var unsavedTimer = null;
  function reportUnsaved() {
    if (unsavedTimer) return;
    unsavedTimer = setTimeout(function () {
      unsavedTimer = null;
      var data = {
        segments: segDirty && (segUndo.length > 0 || segTouched) ? allSegments() : null,
        orders: segDirty && (segUndo.length > 0 || segTouched) ? pendingOrderList() : null,
        scenes: scDirty && (scUndo.length > 0 || scTouched) ? { scenes: scenes, shots: allShots(), clips: clips } : null,
        env: envDirty ? env : null,
        env_images: envDirty ? usedEnvImages() : null
      };
      var text = JSON.stringify(data);
      if (text === unsavedSent) return;
      unsavedSent = text;
      send('unsaved', data);
    }, 300);
  }

  function renderTimeline() {
    reportUnsaved();
    segSel = segSelectedIds();
    if (segSel.indexOf(segSelected) === -1) segSelected = segSel.length ? segSel[segSel.length - 1] : null;
    var end = Math.max(VGDTimeline.timelineEnd(segments), VGDShots.end(shots));
    tlWidth = tlScroll.clientWidth;
    // Dải thời gian luôn phủ hết bề ngang vùng timeline (không dừng ở giữa bảng), dù ít segment.
    var span = Math.max(12, Math.ceil(end) + 4, Math.ceil((tlWidth - GUTTER) / SEG_PX));
    renderRuler(span);
    renderShotLane(span);
    tlLanes.textContent = '';
    renderBands(span);
    var lanes = VGDTimeline.laneCount(segments) + 1; // thêm một làn trống để kéo xuống
    for (var lane = 0; lane < lanes; lane += 1) {
      var row = document.createElement('div');
      row.className = 'tl-lane';
      row.style.width = GUTTER + span * SEG_PX + 'px';
      row.style.height = SEG_ROW + 'px';
      var name = document.createElement('span');
      name.className = 'tl-lane-name';
      name.textContent = 'Làn ' + (lane + 1);
      row.appendChild(name);
      segments.filter(function (seg) { return seg.lane === lane; }).forEach(function (seg) { row.appendChild(renderBlock(seg)); });
      tlLanes.appendChild(row);
    }
    tlPlayhead.style.height = 21 + SHOT_ROW + lanes * SEG_ROW + 'px';
    if (clock.solo && !VGDTimeline.find(segments, clock.solo)) { clock.solo = null; clock.running = false; } // segment đang solo bị xóa
    if (!hasTimeline() && clock.active) leaveClock();
    else clock.t = Math.min(clock.t, timelineSeconds());
    applyTimelineOrder(); // số thứ tự lắp theo timeline (trước khi bật / khóa nút Lưu chuyển động)
    renderInspector();
    updateTimelineButtons();
    updatePlayButton();
    tlInfo.textContent = tlMode === 'scene'
      ? (scBlocked ? 'Không lưu được: dữ liệu Scene trong model cần kiểm tra.' : shots.length + ' shot' + (scDirty ? ' · scene / shot chưa lưu' : ''))
      : (segBlocked ? 'Không lưu được: dữ liệu trong model cần kiểm tra.'
        : segments.length + ' segment' + (segSel.length > 1 ? ' · chọn ' + segSel.length : '') + (segDirty ? ' · có thay đổi chưa lưu' : ''));
    tlInfo.title = tlInfo.textContent;
    updateShotButtons();
    renderShotInspector();
  }

  function segAdd() {
    var end = VGDTimeline.timelineEnd(segments);
    for (var lane = 0; lane <= VGDTimeline.laneCount(segments); lane += 1) {
      var result = VGDTimeline.add(segments, [], end, lane);
      if (result.ok) {
        segCommit(result.segments);
        segSelect(result.id);
        setStatus('Đã thêm segment ở làn ' + (lane + 1) + '. Chọn cấu kiện ở khung bên phải.');
        return;
      }
    }
    setStatus('Không tìm được chỗ trống để thêm segment.', true);
  }

  // Như D5: bấm một kiểu animation khi chưa chọn segment thì tạo segment mới (cuối timeline, làn còn trống), đặt kiểu đó
  // rồi vào chế độ chọn cấu kiện. Một bước Hoàn tác.
  function segCreateFromTemplate(template) {
    var end = VGDTimeline.timelineEnd(segments);
    for (var lane = 0; lane <= VGDTimeline.laneCount(segments); lane += 1) {
      var result = VGDTimeline.add(segments, [], end, lane);
      if (!result.ok) continue;
      var typed = VGDTimeline.setTemplate(result.segments, result.id, template);
      if (!typed.ok) return setStatus(typed.reason, true);
      segCommit(typed.segments);
      enterEditObjects(result.id);
      setStatus('Đã tạo ' + VGDSegments.TEMPLATE_NAMES[template] + ' ở làn ' + (lane + 1) + '. Bấm cấu kiện để thêm, xong thì bấm Xong.');
      return;
    }
    setStatus('Không tìm được chỗ trống để thêm segment.', true);
  }

  function plural(count, one) {
    return count > 1 ? count + ' segment' : one;
  }

  function segDuplicate() {
    var ids = segSelectedIds();
    if (ids.length === 0) return;
    var result = VGDTimeline.duplicateMany(segments, ids);
    if (segApply(result, 'Đã nhân bản ' + plural(ids.length, 'segment') + '.')) segSelectMany(result.ids);
  }

  function segCut() {
    var ids = segSelectedIds();
    if (ids.length === 0) return;
    var result = VGDTimeline.cutMany(segments, ids);
    if (!result.ok) return setStatus(result.reason, true);
    segClipboard = result.clipboard;
    segSelected = null;
    segSel = [];
    segCommit(result.segments);
    setStatus('Đã cắt ' + plural(ids.length, 'segment') + '. Bấm Dán để đặt vào làn đang chọn.');
  }

  function segCopy() {
    var ids = segSelectedIds();
    if (ids.length === 0) return;
    segClipboard = VGDTimeline.copyMany(segments, ids).clipboard;
    setStatus('Đã sao chép ' + plural(ids.length, 'segment') + '.');
    updateTimelineButtons();
  }

  // Dán: nhóm đặt ở làn của segment chính, ngay sau các segment đang có (không chồng).
  function segPaste(atLane) {
    var seg = segSelectedObject();
    var lane = typeof atLane === 'number' ? atLane : (seg ? seg.lane : 0);
    if (!segClipboard) return setStatus('Chưa có gì để dán.', true);
    var result = VGDTimeline.pasteMany(segments, segClipboard, VGDTimeline.pasteSpot(segments, segClipboard, lane), lane);
    if (segApply(result, 'Đã dán ' + plural(segClipboard.length, 'segment') + '.')) segSelectMany(result.ids);
  }

  function segDelete() {
    var ids = segSelectedIds();
    if (ids.length === 0) return;
    segSelected = null;
    segSel = [];
    segApply(VGDTimeline.removeMany(segments, ids), 'Đã xóa ' + plural(ids.length, 'segment') + '. Dùng Hoàn tác để lấy lại.');
  }

  function segUndoLast() {
    if (segUndo.length === 0) return;
    segRedo.push(segments);
    segments = segUndo.pop();
    segAfterHistory();
  }

  function segRedoLast() {
    if (segRedo.length === 0) return;
    segUndo.push(segments);
    segments = segRedo.pop();
    segAfterHistory();
  }

  // Sau Hoàn tác / Làm lại: bỏ chọn segment không còn; đang chọn cấu kiện cho segment đã mất thì thoát chế độ đó.
  function segAfterHistory() {
    segDirty = true;
    segSel = segSel.filter(function (id) { return VGDTimeline.find(segments, id); });
    if (!segSelectedObject()) segSelected = segSel.length ? segSel[segSel.length - 1] : null;
    if (editSeg && !VGDTimeline.find(segments, editSeg)) exitEditObjects();
    renderTimeline();
    if (editSeg) renderEditObjects();
  }

  // Lưu: chỉ ghi khi người dùng bấm. Ruby ghi trong một thao tác và báo số cấu kiện bị bỏ.
  function segSave() {
    if (segBlocked || !(segDirty || Object.keys(pending).length > 0)) return;
    send('save_segments', { segments: allSegments(), orders: pendingOrderList() });
    markOrdersSaved();
    segDirty = false;
    segTouched = false;
    renderTimeline();
    setStatus('Đang lưu chuyển động vào model...');
  }

  // Đề xuất thứ tự (Ruby tính: từ dưới lên, cùng độ cao cùng bước) thành timeline mới của clip đầu tiên: mỗi bước một segment,
  // mỗi bước một làn như lúc tạo từ thứ tự cũ. Thay timeline cũ của clip đó trong một thao tác (Hoàn tác được).
  function suggestTimeline(changes) {
    if (segBlocked) return setStatus('Không tạo được timeline: dữ liệu chuyển động trong model cần kiểm tra.', true);
    var byOrder = {};
    changes.forEach(function (change) {
      if (change.order && itemIndex(change.key) !== -1) (byOrder[change.order] = byOrder[change.order] || []).push(change.key);
    });
    var steps = Object.keys(byOrder).map(Number).sort(function (a, b) { return a - b; }).map(function (order) {
      return byOrder[order].sort(function (a, b) { return itemIndex(a) - itemIndex(b); });
    });
    if (steps.length === 0) return setStatus('Không có cấu kiện nào để đề xuất thứ tự.', true);
    var first = clips[0].id;
    if (activeClip !== first) openClip(first);
    segSelected = null;
    segSel = [];
    segCommit(VGDSegments.fromLegacySteps(steps, timing()).map(function (seg, lane) {
      return Object.assign({}, seg, { lane: lane, clip: first });
    }));
    setStatus('Đã tạo ' + steps.length + ' segment theo thứ tự đề xuất (từ dưới lên, cùng độ cao cùng bước) cho ' + clips[0].name + '. Dùng Hoàn tác để lấy lại timeline cũ; bấm Lưu chuyển động để ghi.');
  }

  // Nhận segment từ Ruby. Lần đầu (chưa có dữ liệu trong model) tạo segment từ các bước hiện có, mỗi bước một làn.
  function segLoad(data) {
    var lostEdits = segDirty; // làm mới khi còn thay đổi chưa lưu: báo để người dùng biết
    leaveClock(); // đổi món hoặc làm mới: ngừng tua, về trạng thái bình thường
    segBlocked = false;
    segUndo = [];
    segRedo = [];
    segSelected = null;
    segSel = [];
    segDirty = false;
    segTouched = false;
    var list = (data.segments || []).map(function (raw) { return VGDSegments.normalize(raw); });
    if (!data.stored && list.length === 0) {
      list = VGDSegments.fromLegacySteps(currentModel().steps, timing()).map(function (seg, lane) {
        return Object.assign({}, seg, { lane: lane, clip: activeClip });
      });
      segDirty = list.length > 0;
    }
    segments = list.filter(function (seg) { return seg.clip === activeClip; });
    segOther = list.filter(function (seg) { return seg.clip !== activeClip; });
    orderReady = true;
    ensureClips();
    renderTimeline();
    var differs = Object.keys(pending).length;
    // Ghép mọi thông báo (trước đây chỉ hiện một: báo bỏ thay đổi che mất cảnh báo số lệch).
    var notes = [];
    if (lostEdits) notes.push('Làm mới: bỏ các thay đổi chuyển động chưa lưu (đọc lại từ model).');
    if (data.missing) notes.push('Bỏ qua ' + data.missing + ' cấu kiện không còn trong model.');
    if (differs) notes.push('Số thứ tự lắp theo timeline khác số đang lưu ở ' + differs + ' cấu kiện. Bấm Lưu chuyển động để ghi số mới; chưa lưu thì model giữ số cũ.');
    if (notes.length) setStatus(notes.join(' '), true);
  }

  function segBlock(message) {
    segBlocked = true;
    orderReady = false;
    segments = [];
    segOther = [];
    renderClips();
    segDirty = false;
    setStatus(message, true);
    renderTimeline();
  }

  function segBlockAt(event) {
    var block = event.target.closest ? event.target.closest('.tl-seg') : null;
    return block ? VGDTimeline.find(segments, block.dataset.id) : null;
  }

  tlButtons.add.addEventListener('click', segAdd);
  tlButtons.undo.addEventListener('click', segUndoLast);
  tlButtons.copy.addEventListener('click', segCopy);
  tlButtons.cut.addEventListener('click', segCut);
  tlButtons.paste.addEventListener('click', segPaste);
  tlButtons.dup.addEventListener('click', segDuplicate);
  tlButtons.del.addEventListener('click', segDelete);
  tlButtons.save.addEventListener('click', segSave);

  // Ô nhập đang có chữ gõ dở (chưa Enter / rời ô): khi đó Ctrl + Z là hoàn tác chữ trong ô. Đã nhận giá trị (change) hoặc
  // chưa gõ gì thì Ctrl + Z / Ctrl + Shift + Z là hoàn tác / làm lại của timeline.
  var fieldEdited = false;
  document.addEventListener('focusin', function () { fieldEdited = false; });
  document.addEventListener('input', function () { fieldEdited = true; });
  document.addEventListener('change', function () { fieldEdited = false; });

  // Ctrl + Z = hoàn tác, Ctrl + Shift + Z = làm lại: cả chế độ Animation (kể cả lúc chọn cấu kiện) lẫn Scene.
  document.addEventListener('keydown', function (event) {
    if (!(event.ctrlKey || event.metaKey) || event.altKey || event.code !== 'KeyZ') return;
    if (typingTarget(event.target) && fieldEdited) return;
    event.preventDefault();
    if (typingTarget(event.target)) event.target.blur();
    if (tlMode === 'scene') (event.shiftKey ? scRedoLast : scUndoLast)();
    else (event.shiftKey ? segRedoLast : segUndoLast)();
  });

  // Phím tắt của timeline (thay hàng nút, như D5): Ctrl + C / X / V / D, Delete hoặc Backspace = xóa, Ctrl + A = chọn tất cả
  // segment của clip. Chỉ khi đang ở chế độ Animation, không gõ chữ, không đang chọn cấu kiện. SketchUp có thể bắt một số phím trước hộp thoại.
  document.addEventListener('keydown', function (event) {
    if (tlMode !== 'animation' || editSeg || typingTarget(event.target) || event.altKey) return;
    var ctrl = event.ctrlKey || event.metaKey;
    var key = (event.key || '').toLowerCase();
    var run = null;
    if (ctrl && key === 'c') run = segCopy;
    else if (ctrl && key === 'x') run = segCut;
    else if (ctrl && key === 'v') run = function () { segPaste(); };
    else if (ctrl && key === 'd') run = segDuplicate;
    else if (ctrl && key === 'a') run = segSelectAll;
    else if (!ctrl && (key === 'delete' || key === 'backspace')) run = segDelete;
    if (!run) return;
    if (key !== 'a' && key !== 'v' && segSelectedIds().length === 0) return; // không chọn gì thì để phím đi tiếp
    event.preventDefault();
    run();
  });

  // Vị trí con trỏ trong vùng làn: giây (đã trừ lề tên làn) và chỉ số làn.
  function lanePoint(event) {
    var rect = tlLanes.getBoundingClientRect();
    var x = event.clientX - rect.left;
    var y = event.clientY - rect.top;
    return { x: x, y: y, time: (x - GUTTER) / SEG_PX, lane: Math.max(0, Math.floor(y / SEG_ROW)) };
  }

  tlLanes.addEventListener('pointerdown', function (event) {
    if (event.button !== 0) return;
    var additive = event.ctrlKey || event.shiftKey || event.metaKey;
    var seg = segBlockAt(event);
    if (!seg) {
      // Bấm vào chỗ trống: bắt đầu quét chọn (giữ Ctrl / Shift để cộng thêm vào lựa chọn hiện có).
      var at = lanePoint(event);
      segMarquee = { x: at.x, y: at.y, additive: additive, base: additive ? segSelectedIds() : [], moved: false, box: null };
      tlLanes.setPointerCapture(event.pointerId);
      return;
    }
    if (additive) {
      var rest = segSelectedIds().filter(function (id) { return id !== seg.id; });
      segSelectMany(segIsSelected(seg.id) ? rest : rest.concat([seg.id]));
      return;
    }
    var resizing = event.target.classList.contains('tl-grip');
    var inGroup = segIsSelected(seg.id) && segSelectedIds().length > 1 && !resizing;
    var group = (inGroup ? segSelectedIds() : [seg.id]).map(function (id) {
      var one = VGDTimeline.find(segments, id);
      return { id: id, start: one.start, lane: one.lane };
    });
    segDrag = { id: seg.id, group: group, resizing: resizing, x: event.clientX, y: event.clientY, start: seg.start, lane: seg.lane, duration: seg.duration, moved: false, preview: null, collapse: inGroup };
    if (!inGroup && !(segIsSelected(seg.id) && segSelectedIds().length === 1)) segSelect(seg.id); // dựng lại timeline nên phải giữ chuột SAU bước này, trên phần tử mới
    var held = tlLanes.querySelector('.tl-seg[data-id="' + seg.id + '"]');
    if (held) held.setPointerCapture(event.pointerId);
  });

  function marqueeUpdate(event) {
    var at = lanePoint(event);
    if (!segMarquee.moved && Math.abs(at.x - segMarquee.x) < 4 && Math.abs(at.y - segMarquee.y) < 4) return;
    segMarquee.moved = true;
    if (!segMarquee.box) {
      segMarquee.box = document.createElement('div');
      segMarquee.box.className = 'tl-marquee';
      tlLanes.appendChild(segMarquee.box);
    }
    var left = Math.min(segMarquee.x, at.x), top = Math.min(segMarquee.y, at.y);
    segMarquee.box.style.left = left + 'px';
    segMarquee.box.style.top = top + 'px';
    segMarquee.box.style.width = Math.abs(at.x - segMarquee.x) + 'px';
    segMarquee.box.style.height = Math.abs(at.y - segMarquee.y) + 'px';
    var t0 = (Math.min(segMarquee.x, at.x) - GUTTER) / SEG_PX, t1 = (Math.max(segMarquee.x, at.x) - GUTTER) / SEG_PX;
    var hit = VGDTimeline.inRect(segments, t0, t1, Math.floor(Math.min(segMarquee.y, at.y) / SEG_ROW), Math.floor(Math.max(segMarquee.y, at.y) / SEG_ROW));
    segMarquee.hit = segMarquee.base.concat(hit.filter(function (id) { return segMarquee.base.indexOf(id) === -1; }));
    Array.prototype.forEach.call(tlLanes.querySelectorAll('.tl-seg'), function (block) {
      block.classList.toggle('selected', segMarquee.hit.indexOf(block.dataset.id) !== -1);
    });
  }

  function marqueeFinish() {
    var marquee = segMarquee;
    segMarquee = null;
    if (marquee.box && marquee.box.parentNode) marquee.box.parentNode.removeChild(marquee.box);
    if (marquee.moved) segSelectMany(marquee.hit || marquee.base);
    else if (!marquee.additive && segSel.length) segSelectMany([]); // bấm chỗ trống: bỏ chọn
  }

  tlLanes.addEventListener('pointermove', function (event) {
    if (segMarquee) return marqueeUpdate(event);
    if (!segDrag) return;
    var dx = event.clientX - segDrag.x;
    var dy = event.clientY - segDrag.y;
    if (Math.abs(dx) > 3 || Math.abs(dy) > 3) segDrag.moved = true;
    if (!segDrag.moved) return;
    var block = tlLanes.querySelector('.tl-seg[data-id="' + segDrag.id + '"]');
    if (!block) return;
    if (segDrag.resizing) {
      segDrag.preview = { duration: Math.max(0.2, snapTime(segDrag.duration + dx / SEG_PX)) };
      block.style.width = segDrag.preview.duration * SEG_PX + 'px';
      return;
    }
    // Cả nhóm dời cùng một khoảng: thời gian theo segment bị kéo (làm tròn như cũ), nhóm không đi quá mép trái hoặc làn đầu.
    var minStart = Math.min.apply(null, segDrag.group.map(function (g) { return g.start; }));
    var minLane = Math.min.apply(null, segDrag.group.map(function (g) { return g.lane; }));
    var dt = Math.max(-minStart, snapTime(segDrag.start + dx / SEG_PX) - segDrag.start);
    var dl = Math.max(-minLane, Math.round(dy / SEG_ROW));
    segDrag.preview = { dt: dt, dl: dl };
    segDrag.group.forEach(function (g) {
      var one = tlLanes.querySelector('.tl-seg[data-id="' + g.id + '"]');
      if (!one) return;
      one.style.left = GUTTER + (g.start + dt) * SEG_PX + 'px';
      one.style.top = (3 + dl * SEG_ROW) + 'px';
    });
  });

  function segFinishDrag() {
    if (segMarquee) return marqueeFinish();
    var drag = segDrag;
    segDrag = null;
    if (!drag) return;
    if (!drag.moved || !drag.preview) {
      if (drag.collapse) segSelect(drag.id); // bấm (không kéo) vào một segment trong nhóm: chỉ còn segment đó
      return;
    }
    if (drag.resizing) segApply(VGDTimeline.resize(segments, drag.id, drag.preview.duration));
    else segApply(VGDTimeline.moveMany(segments, drag.group.map(function (g) { return g.id; }), drag.preview.dt, drag.preview.dl));
  }

  tlLanes.addEventListener('pointerup', segFinishDrag);
  tlLanes.addEventListener('pointercancel', function () {
    if (segMarquee) { var box = segMarquee.box; segMarquee = null; if (box && box.parentNode) box.parentNode.removeChild(box); return; }
    segDrag = null;
    renderTimeline();
  });

  // Alt + cuộn chuột: thu phóng trục thời gian (như D5); thời điểm dưới con trỏ đứng yên.
  tlScroll.addEventListener('wheel', function (event) {
    if (!event.altKey) return;
    event.preventDefault();
    if (segDrag || shotDrag || segMarquee) return;
    var next = clamp(Math.round(SEG_PX * Math.exp(-event.deltaY * 0.002) * 100) / 100, ZOOM_MIN, ZOOM_MAX);
    if (next === SEG_PX) return;
    var rect = tlScroll.getBoundingClientRect();
    var offset = event.clientX - rect.left;
    var time = (offset + tlScroll.scrollLeft - GUTTER) / SEG_PX;
    SEG_PX = next;
    renderTimeline();
    tlScroll.scrollLeft = Math.max(0, GUTTER + time * SEG_PX - offset);
    placePlayhead();
  }, { passive: false });
  tlRuler.title = 'Alt + cuộn chuột: thu phóng timeline; bấm hoặc kéo để tua';
  if (window.ResizeObserver) new ResizeObserver(function () {
    if (segDrag || shotDrag || segMarquee) return; // đang kéo: dựng lại làm mất phần tử đang giữ (thanh cuộn dọc hiện ra khi kéo xuống làn thấp làm đổi bề ngang)
    if (Math.abs(tlScroll.clientWidth - tlWidth) > 1) renderTimeline();
  }).observe(tlScroll);

  tlLanes.addEventListener('dblclick', function (event) {
    var seg = segBlockAt(event);
    if (!seg) return;
    segSelect(seg.id);
    tlName.focus();
    tlName.select();
  });

  // Chuột phải trên segment: đủ thao tác; trên chỗ trống: chỉ Dán (vào làn được bấm), như D5.
  var menuLane = null;
  tlLanes.addEventListener('contextmenu', function (event) {
    var seg = segBlockAt(event);
    event.preventDefault();
    if (!seg && !segClipboard) return;
    if (seg && !segIsSelected(seg.id)) segSelect(seg.id);
    menuLane = seg ? null : lanePoint(event).lane;
    var count = segSelectedIds().length;
    Array.prototype.forEach.call(tlMenu.querySelectorAll('button[data-act]'), function (button) {
      var act = button.dataset.act;
      button.disabled = act === 'paste' ? !segClipboard : (!seg || ((act === 'rename' || act === 'solo') && (count !== 1 || (act === 'solo' && tlButtons.solo.disabled))));
    });
    tlMenu.hidden = false;
    // Menu không được tràn ra ngoài cửa sổ: nếu bấm gần mép thì đẩy menu vào trong.
    var left = Math.min(event.clientX, window.innerWidth - tlMenu.offsetWidth - 4);
    var top = Math.min(event.clientY, window.innerHeight - tlMenu.offsetHeight - 4);
    tlMenu.style.left = Math.max(4, left) + 'px';
    tlMenu.style.top = Math.max(4, top) + 'px';
  });

  tlMenu.addEventListener('click', function (event) {
    var act = event.target.dataset ? event.target.dataset.act : null;
    tlMenu.hidden = true;
    if (act === 'rename') { setRightTab('settings', false); tlName.focus(); tlName.select(); }
    else if (act === 'solo') tlButtons.solo.click();
    else if (act === 'copy') segCopy();
    else if (act === 'cut') segCut();
    else if (act === 'paste') segPaste(menuLane);
    else if (act === 'dup') segDuplicate();
    else if (act === 'del') segDelete();
  });

  document.addEventListener('pointerdown', function (event) {
    if (!tlMenu.hidden && !tlMenu.contains(event.target)) tlMenu.hidden = true;
  });

  // Nhịp, easing, sắp xếp, đảo chiều: mỗi lần đổi là một thao tác (hoàn tác được). Thanh trượt chỉ ghi khi nhả chuột.
  function segMotion(patch, okText) {
    var ids = segSelectedIds();
    if (ids.length) segApply(VGDTimeline.setMotionMany(segments, ids, patch), ids.length > 1 ? okText + ' (' + ids.length + ' segment)' : okText);
  }
  tlEasing.addEventListener('change', function () { segMotion({ easing: tlEasing.value }, 'Đã đổi easing.'); });
  tlSort.addEventListener('change', function () { segMotion({ sort: tlSort.value }, 'Đã đổi cách sắp xếp.'); });
  tlReverse.addEventListener('change', function () { segMotion({ reverse: tlReverse.checked }, tlReverse.checked ? 'Đã đảo chiều.' : 'Đã bỏ đảo chiều.'); });
  tlRotate.addEventListener('change', function () { segMotion({ rotate: tlRotate.checked }, tlRotate.checked ? 'Bật xoay (Rotate).' : 'Tắt xoay (Rotate).'); });
  tlHinge.addEventListener('change', function () { segMotion({ hinge: tlHinge.value }, 'Đã đổi cạnh bản lề.'); });
  tlFlyDir.addEventListener('change', function () { segMotion({ flyDir: tlFlyDir.value }, 'Đã đổi hướng bay.'); });
  tlOpenFlip.addEventListener('change', function () { segMotion({ openFlip: tlOpenFlip.checked }, tlOpenFlip.checked ? 'Cánh mở vào trong.' : 'Cánh mở ra ngoài.'); });
  tlOpenAngle.addEventListener('change', function () {
    var text = tlOpenAngle.value.trim().replace(',', '.');
    var value = /^\d+(\.\d+)?$/.test(text) ? Number(text) : NaN;
    if (!(value >= VGDSegments.DOOR_ANGLE_MIN && value <= VGDSegments.DOOR_ANGLE_MAX)) {
      setStatus('Góc mở phải là số từ ' + VGDSegments.DOOR_ANGLE_MIN + ' đến ' + VGDSegments.DOOR_ANGLE_MAX + ' độ.', true);
      renderInspector();
      return;
    }
    segMotion({ openAngle: value }, 'Đã đổi góc mở.');
  });
  tlRotateAxis.addEventListener('change', function () { segMotion({ rotateAxis: tlRotateAxis.value }, 'Đã đổi trục xoay.'); });
  tlRotateRandom.addEventListener('change', function () { segMotion({ rotateRandom: tlRotateRandom.checked }, tlRotateRandom.checked ? 'Xoay ngẫu nhiên từng cấu kiện.' : 'Mọi cấu kiện xoay cùng một góc.'); });
  tlRotateAuto.addEventListener('change', function () {
    if (tlRotateAuto.checked) segMotion({ rotateAngle: null }, 'Góc xoay tự động.');
    else segMotion({ rotateAngle: 90 }, 'Góc xoay đặt tay (90 độ); sửa số trong ô.');
  });
  tlRotateAngle.addEventListener('change', function () {
    var text = tlRotateAngle.value.trim().replace(',', '.');
    var value = /^\d+(\.\d+)?$/.test(text) ? Number(text) : NaN;
    if (!(value >= 1 && value <= 360)) {
      setStatus('Góc xoay phải là số từ 1 đến 360 độ.', true);
      renderInspector();
      return;
    }
    segMotion({ rotateAngle: value }, 'Đã đổi góc xoay.');
  });
  tlBounce.addEventListener('change', function () { segMotion({ bounce: tlBounce.checked }, tlBounce.checked ? 'Bật phình (Scale bounce).' : 'Tắt phình (Scale bounce).'); });
  // Thời lượng mỗi cấu kiện và độ trễ (giây, như D5) suy từ thời lượng segment và nhịp; hiện theo thanh trượt khi đang kéo.
  function showTiming(seg, interval) {
    var timing = VGDSegments.timingOf(Object.assign({}, seg, { interval: interval }));
    tlEach.value = timing.count ? String(Math.round(timing.each * 100) / 100) : '';
    tlStagger.value = timing.count ? String(Math.round(timing.stagger * 100) / 100) : '';
  }

  function applyTiming() {
    var seg = segSelectedObject();
    if (!seg) return;
    var each = parseSeconds(tlEach);
    var stagger = parseSeconds(tlStagger);
    segApply(VGDTimeline.setTiming(segments, seg.id, each, stagger), 'Đã đặt thời gian: mỗi vật ' + secondsText(each === null ? 0 : each) + ' giây, cách nhau ' + secondsText(stagger === null ? 0 : stagger) + ' giây.');
  }
  tlEach.addEventListener('change', applyTiming);
  tlStagger.addEventListener('change', applyTiming);
  // Ba nút nhịp nhanh (D5: Simultaneous / Cascading / Sequential): chỉ đặt giá trị `interval`, thanh trượt vẫn tinh chỉnh tiếp.
  var intervalPresets = Array.prototype.slice.call(document.querySelectorAll('.tl-presets button'));
  function markIntervalPreset(value) {
    intervalPresets.forEach(function (b) { b.setAttribute('aria-pressed', Number(b.dataset.interval) === Number(value) ? 'true' : 'false'); });
  }
  intervalPresets.forEach(function (b) {
    b.addEventListener('click', function () { segMotion({ interval: b.dataset.interval }, 'Đã đổi kiểu nhịp: ' + b.textContent + '.'); });
  });
  tlInterval.addEventListener('input', function () {
    markIntervalPreset(Number(tlInterval.value));
    tlIntervalValue.textContent = secondsText(Number(tlInterval.value));
    var seg = segSelectedObject();
    if (seg) showTiming(seg, Number(tlInterval.value));
  });
  tlInterval.addEventListener('change', function () { segMotion({ interval: tlInterval.value }, 'Đã đổi nhịp.'); });
  tlBefore.addEventListener('change', function () { segMotion({ beforeStart: tlBefore.checked }, tlBefore.checked ? 'Cấu kiện hiện trước khi bắt đầu.' : 'Cấu kiện ẩn trước khi bắt đầu.'); });
  tlAfter.addEventListener('change', function () { segMotion({ afterEnd: tlAfter.checked }, tlAfter.checked ? 'Cấu kiện hiện sau khi kết thúc.' : 'Cấu kiện ẩn sau khi kết thúc.'); });
  // Khoảng cách nhập theo đơn vị của file SketchUp (dấu phẩy hoặc dấu chấm), lưu bằng mm.
  tlDistance.addEventListener('change', function () {
    var text = tlDistance.value.trim().replace(',', '.');
    var value = /^\d+(\.\d+)?$/.test(text) ? Number(text) : NaN;
    var seg = segSelectedObject();
    if (!seg) return;
    if (!isFinite(value)) {
      setStatus('Khoảng cách phải là số lớn hơn 0 (đơn vị ' + modelUnit + ').', true);
      renderInspector();
      return;
    }
    segMotion({ distance: value * UNIT_MM[modelUnit] }, 'Đã đổi khoảng cách bay.');
  });
  tlDistanceAuto.addEventListener('change', function () {
    var seg = segSelectedObject();
    if (!seg) return;
    if (tlDistanceAuto.checked) segMotion({ distance: null }, 'Khoảng cách bay tự động.');
    else segMotion({ distance: Math.round(autoDistanceOf(seg)) || 1000 }, 'Khoảng cách bay đặt tay; sửa số trong ô.');
  });

  tlTemplates.addEventListener('click', function (event) {
    var button = event.target.closest ? event.target.closest('button[data-template]') : null;
    var ids = segSelectedIds();
    if (button && !ids.length) return segCreateFromTemplate(button.dataset.template);
    if (button && ids.length) segApply(VGDTimeline.setTemplateMany(segments, ids, button.dataset.template), ids.length > 1 ? 'Đã đổi mẫu chuyển động của ' + ids.length + ' segment.' : 'Đã đổi mẫu chuyển động.');
  });

  // Tháo dỡ: đích = trạng thái ngược của segment chính; chỉ đảo những segment chưa ở trạng thái đích, nên chọn lẫn lộn vẫn ra cùng một kết quả.
  tlDisassemble.addEventListener('click', function () {
    var main = segSelectedObject();
    if (!main) return;
    var target = !isDismantledTemplate(main.template);
    var ids = segSelectedIds().filter(function (id) {
      var seg = VGDTimeline.find(segments, id);
      return seg && isDismantledTemplate(seg.template) !== target;
    });
    if (!ids.length) return;
    segApply(VGDTimeline.disassembleMany(segments, ids), target ? 'Đã chuyển sang tháo dỡ.' : 'Đã chuyển về lắp.');
  });

  tlPreview.addEventListener('click', function () { tlButtons.solo.click(); });
  tlKind.addEventListener('change', function () {
    var ids = segSelectedIds();
    if (!ids.length) return;
    segApply(VGDTimeline.setTemplateMany(segments, ids, tlKind.value), ids.length > 1 ? 'Đã đổi mẫu chuyển động của ' + ids.length + ' segment.' : 'Đã đổi mẫu chuyển động.');
  });
  tlLand.addEventListener('change', function () { segMotion({ land: tlLand.checked }, tlLand.checked ? 'Bật nảy khi chạm (Bounce).' : 'Tắt nảy khi chạm (Bounce).'); });

  tlButtons.solo.addEventListener('click', function () {
    if (clock.solo && clock.running) { pauseClock(); return; } // bấm lần nữa khi đang solo thì dừng
    soloPlay(segSelectedObject());
  });

  tlName.addEventListener('change', function () {
    var seg = segSelectedObject();
    if (seg) segApply(VGDTimeline.rename(segments, seg.id, tlName.value), 'Đã đổi tên segment.');
  });

  function parseSeconds(input) {
    var text = input.value.trim().replace(',', '.');
    return /^\d+(\.\d+)?$/.test(text) ? Number(text) : null;
  }

  tlStart.addEventListener('change', function () {
    var seg = segSelectedObject();
    var value = parseSeconds(tlStart);
    if (!seg) return;
    if (value === null) { setStatus('Thời điểm phải là số giây không âm.', true); return renderInspector(); }
    segApply(VGDTimeline.move(segments, seg.id, value, seg.lane));
  });

  tlDuration.addEventListener('change', function () {
    var seg = segSelectedObject();
    var value = parseSeconds(tlDuration);
    if (!seg) return;
    if (value === null || value < 0.2) { setStatus('Thời lượng phải từ 0,2 giây trở lên.', true); return renderInspector(); }
    segApply(VGDTimeline.resize(segments, seg.id, value));
  });

  tlLane.addEventListener('change', function () {
    var seg = segSelectedObject();
    var value = /^\d+$/.test(tlLane.value.trim()) ? Number(tlLane.value.trim()) : null;
    if (!seg) return;
    if (value === null) { setStatus('Làn phải là số nguyên từ 1 trở lên.', true); return renderInspector(); }
    segApply(VGDTimeline.move(segments, seg.id, seg.start, value - 1));
  });

  // Bấm hoặc kéo trên thước thời gian để tua; nút ⏮ ⏭ về đầu / cuối.
  var seekDrag = false;
  function seekAt(event) {
    seek((event.clientX - tlRuler.getBoundingClientRect().left - GUTTER) / SEG_PX);
  }
  tlRuler.addEventListener('pointerdown', function (event) {
    if (event.button !== 0 || !hasTimeline()) return;
    seekDrag = true;
    tlRuler.setPointerCapture(event.pointerId);
    seekAt(event);
  });
  tlRuler.addEventListener('pointermove', function (event) { if (seekDrag) seekAt(event); });
  tlRuler.addEventListener('pointerup', function () { seekDrag = false; });
  tlRuler.addEventListener('pointercancel', function () { seekDrag = false; });
  document.getElementById('tp-start').addEventListener('click', function () { seek(0); });
  document.getElementById('tp-end').addEventListener('click', function () { seek(timelineSeconds()); });

  // ---------- Làn Scene (shot) trên timeline ----------
  // Mỗi shot đặt một scene lên timeline: camera bay mượt tới góc của scene trong "thời gian chuyển", đứng yên tới hết shot; nhóm ẩn / hiện của
  // scene áp dụng ngay lúc shot bắt đầu (cắt cứng, không mờ dần). Shot nối scene theo id nên sửa scene thì mọi shot dùng nó đổi theo.
  // Dữ liệu và tính toán ở shots.js (thuần, test: dev/test_shots.cjs); lưu cùng Lưu scene.

  var timelineEl = document.getElementById('timeline');
  var tlShots = document.getElementById('tl-shots');
  var tlModeButton = document.getElementById('tl-mode');
  var shotButtons = {
    addview: document.getElementById('tl-addview'), addshot: document.getElementById('tl-addshot'), undo: document.getElementById('tl-shot-undo'),
    del: document.getElementById('tl-shot-del'), save: document.getElementById('tl-shot-save')
  };
  var shotInspector = document.getElementById('shot-inspector');
  var shotEmpty = document.getElementById('shot-empty');
  var shotForm = document.getElementById('shot-form');
  var shotSceneSelect = document.getElementById('shot-scene');
  var shotStart = document.getElementById('shot-start');
  var shotDuration = document.getElementById('shot-duration');
  var shotMove = document.getElementById('shot-move');
  var shotEase = document.getElementById('shot-ease');
  var shotMotion = document.getElementById('shot-motion');
  var camTemplates = document.getElementById('cam-templates');

  function shotSelectedObject() {
    return shotSelected ? VGDShots.find(shots, shotSelected) : null;
  }

  // Scene mà thời điểm t đang nằm trong (shot hiện tại); null khi chưa có shot.
  function shotSceneAt(t) {
    var found = VGDShots.evaluate(shots, scenes, t);
    return found ? VGDScenes.find(scenes, found.sceneId) : null;
  }

  function renderShotLane(span) {
    tlShots.textContent = '';
    tlShots.style.width = GUTTER + span * SEG_PX + 'px';
    tlShots.style.height = SHOT_ROW + 'px';
    var name = document.createElement('span');
    name.className = 'tl-lane-name';
    name.textContent = 'Scene';
    tlShots.appendChild(name);
    shots.forEach(function (shot) {
      var scene = VGDScenes.find(scenes, shot.scene);
      var block = document.createElement('div');
      block.className = 'tl-shot' + (shot.id === shotSelected ? ' selected' : '');
      block.dataset.id = shot.id;
      block.style.left = GUTTER + shot.start * SEG_PX + 'px';
      block.style.width = Math.max(4, shot.duration * SEG_PX) + 'px';
      block.textContent = scene ? scene.name : shot.scene;
      block.title = (scene ? scene.name : shot.scene) + ' · ' + shot.start.toFixed(1) + 's, dài ' + shot.duration.toFixed(1) + 's, chuyển ' + shot.move.toFixed(1) + 's' +
        (tlMode === 'scene' ? ' · kéo để dời, kéo mép phải để đổi thời lượng' : ' · bấm để tua tới đây; Switch View để sửa');
      var grip = document.createElement('span');
      grip.className = 'tl-grip';
      grip.setAttribute('aria-hidden', 'true');
      block.appendChild(grip);
      tlShots.appendChild(block);
    });
  }

  // Dải nền mờ dưới các làn chuyển động theo từng shot: nhìn là biết animation nằm trong scene nào.
  function renderBands(span) {
    shots.forEach(function (shot, index) {
      var band = document.createElement('div');
      band.className = 'tl-band' + (index % 2 ? ' odd' : '');
      band.style.left = GUTTER + shot.start * SEG_PX + 'px';
      band.style.width = shot.duration * SEG_PX + 'px';
      tlLanes.appendChild(band);
    });
  }

  function updateShotButtons() {
    if (!shotButtons) return;
    shotButtons.addview.disabled = !view || scBlocked;
    shotButtons.addshot.disabled = !scSelected || scBlocked;
    shotButtons.undo.disabled = scUndo.length === 0;
    shotButtons.del.disabled = !shotSelectedObject();
    shotButtons.save.disabled = !scDirty || scBlocked;
  }

  function renderShotInspector() {
    var shot = shotSelectedObject();
    shotInspector.hidden = tlMode !== 'scene';
    document.getElementById('tl-inspector').hidden = tlMode === 'scene';
    shotForm.hidden = !shot;
    shotEmpty.hidden = !!shot;
    Array.prototype.forEach.call(camTemplates.querySelectorAll('button[data-motion]'), function (button) {
      button.setAttribute('aria-pressed', String(!!shot && button.dataset.motion === shot.motion));
    });
    if (tlMode === 'scene') followSelection(shot ? 'shot:' + shot.id : '');
    if (!shot) return;
    shotSceneSelect.textContent = '';
    scenes.forEach(function (scene) {
      var option = document.createElement('option');
      option.value = scene.id;
      option.textContent = scene.name;
      shotSceneSelect.appendChild(option);
    });
    shotSceneSelect.value = shot.scene;
    shotStart.value = String(shot.start);
    shotDuration.value = String(shot.duration);
    shotMove.value = String(shot.move);
    shotEase.value = shot.ease;
    shotMotion.value = shot.motion;
  }

  // Chọn shot không dựng lại làn (đang kéo thì dựng lại làm mất phần tử đang giữ).
  function shotSelect(id) {
    shotSelected = id;
    Array.prototype.forEach.call(tlShots.querySelectorAll('.tl-shot'), function (block) {
      block.classList.toggle('selected', block.dataset.id === id);
    });
    updateShotButtons();
    renderShotInspector();
  }

  function shotApply(result, okText) {
    if (!result.ok) {
      setStatus(result.reason, true);
      renderTimeline();
      return false;
    }
    scCommit(scenes, result.shots);
    if (okText) setStatus(okText);
    return true;
  }

  function setTlMode(mode) {
    tlMode = mode;
    timelineEl.dataset.mode = mode;
    tlModeButton.setAttribute('aria-pressed', String(mode === 'scene'));
    document.getElementById('tl-title').textContent = mode === 'scene' ? 'Scene (shot)' : 'Chuyển động';
    if (mode === 'scene') setRightTab('settings');
    renderTimeline();
  }

  // Lưu góc nhìn và nhóm đang ẩn thành scene mới rồi đặt shot của nó ngay sau shot cuối (một thao tác Hoàn tác).
  function addCurrentView() {
    if (!view) return setStatus('Chưa có khung 3D để lưu góc nhìn.', true);
    if (scBlocked) return setStatus('Không thêm được: dữ liệu Scene trong model cần kiểm tra.', true);
    var made = VGDScenes.add(scenes, currentCamera(), hiddenKeyList(), captureThumb(), hiddenTagList());
    if (!made.ok) return setStatus(made.reason, true);
    var placed = VGDShots.add(shots, made.id, playheadTime());
    scSelected = made.id;
    shotSelected = placed.id;
    scCommit(made.scenes, placed.shots);
    setStatus('Đã lưu góc nhìn thành scene "' + VGDScenes.find(scenes, made.id).name + '" và thêm shot ở giây ' + VGDShots.find(shots, placed.id).start + (clock.active ? ' (tại vạch chạy, trùng shot khác thì sang chỗ trống gần nhất)' : ' (nối vào cuối)') + '. Bấm Lưu scene để ghi vào model.');
  }

  // Thời điểm vạch chạy khi đang phát hoặc đã tua (shot mới đặt ở đó); chưa dùng vạch chạy thì undefined: nối vào cuối.
  function playheadTime() {
    return clock.active ? Math.round(clock.t * 100) / 100 : undefined;
  }

  function addShotFromScene() {
    var scene = scSelectedObject();
    if (!scene) return;
    var placed = VGDShots.add(shots, scene.id, playheadTime());
    shotSelected = placed.id;
    shotApply(placed, 'Đã thêm shot của scene "' + scene.name + '".');
  }

  function deleteShot() {
    var shot = shotSelectedObject();
    if (!shot) return;
    shotSelected = null;
    shotApply(VGDShots.remove(shots, shot.id), 'Đã xóa shot. Scene vẫn còn trong danh sách; dùng Hoàn tác để lấy lại shot.');
  }

  tlModeButton.addEventListener('click', function () { setTlMode(tlMode === 'scene' ? 'animation' : 'scene'); });
  shotButtons.addview.addEventListener('click', addCurrentView);
  shotButtons.addshot.addEventListener('click', addShotFromScene);
  shotButtons.undo.addEventListener('click', scUndoLast);
  shotButtons.del.addEventListener('click', deleteShot);
  shotButtons.save.addEventListener('click', scSave);

  // Chế độ chọn cấu kiện: G = chọn cả nhóm, Enter / Esc = Xong.
  document.addEventListener('keydown', function (event) {
    if (!editSeg || event.ctrlKey || event.altKey || event.metaKey || typingTarget(event.target)) return;
    if (event.code === 'KeyG' && !event.repeat) { event.preventDefault(); eoSetGroup(!eoGroup); }
    else if (event.key === 'Enter' || event.key === 'Escape') { event.preventDefault(); exitEditObjects(); }
  });
  document.getElementById('eo-done').addEventListener('click', exitEditObjects);
  document.getElementById('eo-group').addEventListener('click', function () { eoSetGroup(!eoGroup); });
  document.getElementById('tl-edit-objects').addEventListener('click', function () {
    var seg = segSelectedObject();
    if (seg && segSelectedIds().length === 1) enterEditObjects(seg.id);
  });

  // Alt + C = Add Current View (như D5), ở cả hai chế độ; không bắt khi đang gõ vào ô nhập.
  document.addEventListener('keydown', function (event) {
    if (!event.altKey || event.ctrlKey || event.metaKey || event.code !== 'KeyC' || typingTarget(event.target)) return;
    event.preventDefault();
    if (!event.repeat) addCurrentView();
  });

  shotSceneSelect.addEventListener('change', function () {
    var shot = shotSelectedObject();
    if (shot) shotApply(VGDShots.setScene(shots, shot.id, shotSceneSelect.value), 'Đã đổi scene của shot.');
  });
  shotStart.addEventListener('change', function () {
    var shot = shotSelectedObject();
    var value = parseSeconds(shotStart);
    if (!shot) return;
    if (value === null) { setStatus('Thời điểm phải là số giây không âm.', true); return renderShotInspector(); }
    shotApply(VGDShots.move(shots, shot.id, value));
  });
  shotDuration.addEventListener('change', function () {
    var shot = shotSelectedObject();
    var value = parseSeconds(shotDuration);
    if (!shot) return;
    if (value === null || value < 0.5) { setStatus('Thời lượng phải từ 0,5 giây trở lên.', true); return renderShotInspector(); }
    shotApply(VGDShots.resize(shots, shot.id, value));
  });
  shotMotion.addEventListener('change', function () {
    var shot = shotSelectedObject();
    if (shot) shotApply(VGDShots.setMotion(shots, shot.id, shotMotion.value), 'Đã đổi chuyển động camera của shot.');
  });
  // Thẻ Camera ở tab Mẫu (Camera Movement của D5): có shot đang chọn thì đặt chuyển động cho shot đó; chưa có thì lưu góc đang xem
  // thành scene + shot mới mang chuyển động đó (một mục Hoàn tác). Chuyển timeline sang chế độ Scene để thấy shot.
  camTemplates.addEventListener('click', function (event) {
    var button = event.target.closest ? event.target.closest('button[data-motion]') : null;
    if (!button) return;
    var motion = button.dataset.motion;
    var shot = tlMode === 'scene' ? shotSelectedObject() : null;
    if (shot) {
      shotApply(VGDShots.setMotion(shots, shot.id, motion), 'Đã đặt chuyển động camera: ' + button.textContent.trim() + '.');
      return;
    }
    if (!view) return setStatus('Chưa có khung 3D để lưu góc nhìn.', true);
    if (scBlocked) return setStatus('Không thêm được: dữ liệu Scene trong model cần kiểm tra.', true);
    var made = VGDScenes.add(scenes, currentCamera(), hiddenKeyList(), captureThumb(), hiddenTagList());
    if (!made.ok) return setStatus(made.reason, true);
    var placed = VGDShots.add(shots, made.id, playheadTime());
    var withMotion = VGDShots.setMotion(placed.shots, placed.id, motion);
    scSelected = made.id;
    shotSelected = placed.id;
    if (tlMode !== 'scene') setTlMode('scene');
    scCommit(made.scenes, withMotion.shots);
    setStatus('Đã lưu góc đang xem thành shot mới (giây ' + VGDShots.find(shots, placed.id).start + ') với chuyển động camera: ' + button.textContent.trim() + '. Bấm Lưu scene để ghi vào model.');
  });
  shotEase.addEventListener('change', function () {
    var shot = shotSelectedObject();
    if (shot) shotApply(VGDShots.setEase(shots, shot.id, shotEase.value), 'Đã đổi easing camera của shot.');
  });
  shotMove.addEventListener('change', function () {
    var shot = shotSelectedObject();
    var value = parseSeconds(shotMove);
    if (!shot) return;
    if (value === null) { setStatus('Thời gian chuyển phải là số giây không âm.', true); return renderShotInspector(); }
    shotApply(VGDShots.setMove(shots, shot.id, value));
  });

  // Kéo shot: dời (kéo thân) hoặc đổi thời lượng (kéo mép phải); chỉ ở chế độ Scene. Ở chế độ Animation, bấm shot là tua tới đầu shot.
  tlShots.addEventListener('pointerdown', function (event) {
    if (event.button !== 0) return;
    var block = event.target.closest ? event.target.closest('.tl-shot') : null;
    if (!block) {
      if (tlMode === 'scene' && shotSelected) shotSelect(null);
      return;
    }
    var shot = VGDShots.find(shots, block.dataset.id);
    if (!shot) return;
    if (tlMode !== 'scene') return seek(shot.start);
    shotDrag = { id: shot.id, resizing: event.target.classList.contains('tl-grip'), x: event.clientX, start: shot.start, duration: shot.duration, moved: false, preview: null };
    block.setPointerCapture(event.pointerId);
    shotSelect(shot.id);
  });
  tlShots.addEventListener('pointermove', function (event) {
    if (!shotDrag) return;
    var dx = event.clientX - shotDrag.x;
    if (Math.abs(dx) > 3) shotDrag.moved = true;
    if (!shotDrag.moved) return;
    var block = tlShots.querySelector('.tl-shot[data-id="' + shotDrag.id + '"]');
    if (!block) return;
    if (shotDrag.resizing) {
      shotDrag.preview = { duration: Math.max(0.5, snapTime(shotDrag.duration + dx / SEG_PX)) };
      block.style.width = shotDrag.preview.duration * SEG_PX + 'px';
    } else {
      shotDrag.preview = { start: Math.max(0, snapTime(shotDrag.start + dx / SEG_PX)) };
      block.style.left = GUTTER + shotDrag.preview.start * SEG_PX + 'px';
    }
  });
  function shotFinishDrag() {
    var drag = shotDrag;
    shotDrag = null;
    if (!drag || !drag.moved || !drag.preview) return;
    if (drag.resizing) shotApply(VGDShots.resize(shots, drag.id, drag.preview.duration));
    else shotApply(VGDShots.move(shots, drag.id, drag.preview.start));
  }
  tlShots.addEventListener('pointerup', shotFinishDrag);
  tlShots.addEventListener('pointercancel', function () { shotDrag = null; renderTimeline(); });

  // ---------- Scene: góc nhìn + nhóm đang ẩn ----------
  // Scene tạo trong Diagram (không đụng scene của SketchUp). Danh sách và thao tác ở scenes.js (thuần, test: dev/test_scenes.cjs);
  // lưu trong model chỉ khi bấm Lưu scene (khóa riêng với segment, xem phasing.rb).

  var THUMB_WIDTH = 160;
  var scSelected = null;    // id scene đang chọn
  var scUndo = [];          // danh sách cũ trước mỗi thao tác
  var scRedo = [];          // các mục vừa bị Hoàn tác (Ctrl + Shift + Z làm lại)
  var scDirty = false;      // có thay đổi chưa lưu
  var scBlocked = false;    // dữ liệu trong model không đọc được: không cho lưu đè
  var scDragId = null;      // scene đang kéo để đổi chỗ
  var scList = document.getElementById('sc-list');
  var scEmpty = document.getElementById('sc-empty');
  var scInfo = document.getElementById('sc-info');
  var scButtons = {
    add: document.getElementById('sc-add'), update: document.getElementById('sc-update'), dup: document.getElementById('sc-dup'),
    del: document.getElementById('sc-del'), undo: document.getElementById('sc-undo'), showAll: document.getElementById('sc-showall'),
    save: document.getElementById('sc-save')
  };
  var scActiveSig = '';     // dấu hiệu góc nhìn lần tô sáng gần nhất (chỉ tính lại khi đổi)

  function currentCamera() {
    return { theta: view.theta, phi: view.phi, dist: view.dist, target: view.target.toArray() };
  }

  // Ảnh thu nhỏ của khung 3D (jpeg, rộng THUMB_WIDTH): vẽ rồi chép ngay trong cùng một lượt chạy nên không cần giữ bộ đệm vẽ.
  function captureThumb() {
    if (!view || !canvas.clientWidth || !canvas.clientHeight) return '';
    try {
      placeCamera();
      view.camera.updateMatrixWorld();
      renderMain();
      var out = document.createElement('canvas');
      out.width = THUMB_WIDTH;
      out.height = Math.max(1, Math.round(THUMB_WIDTH * canvas.height / canvas.width));
      var context = out.getContext('2d');
      context.fillStyle = palette.bg;
      context.fillRect(0, 0, out.width, out.height);
      context.drawImage(canvas, 0, 0, out.width, out.height);
      return out.toDataURL('image/jpeg', 0.7);
    } catch (error) {
      return '';
    }
  }

  // Lịch sử gồm cả scene và shot (một thao tác = một mục), vì xóa scene kéo theo xóa shot của nó.
  function scCommit(next, nextShots) {
    scUndo.push({ scenes: scenes, shots: shots });
    if (scUndo.length > UNDO_LIMIT) scUndo.shift();
    scRedo = [];
    scenes = next;
    if (nextShots) shots = nextShots;
    scDirty = true;
    renderScenes();
    renderTimeline();
  }

  function scApply(result, okText, nextShots) {
    if (!result.ok) {
      setStatus(result.reason, true);
      renderScenes();
      return false;
    }
    scCommit(result.scenes, nextShots);
    if (okText) setStatus(okText);
    return true;
  }

  function scSelectedObject() {
    return scSelected ? VGDScenes.find(scenes, scSelected) : null;
  }

  // Nhóm ngoài phạm vi ("g...") của scene cũ giữ nguyên khi cập nhật; phần trong phạm vi lấy theo nút mắt hiện tại.
  function scHiddenNow(old) {
    var opaque = old ? old.hidden.filter(function (key) { return typeof key !== 'number'; }) : [];
    return hiddenKeyList().concat(opaque);
  }

  function scAdd() {
    if (!view) return setStatus('Chưa có khung 3D để lưu scene.', true);
    var result = VGDScenes.add(scenes, currentCamera(), hiddenKeyList(), captureThumb(), hiddenTagList());
    if (scApply(result, 'Đã thêm scene. Bấm Lưu scene để ghi vào model.')) scSelected = result.id;
    renderScenes();
  }

  function scUpdate() {
    var scene = scSelectedObject();
    if (!scene || !view) return;
    scApply(VGDScenes.update(scenes, scene.id, currentCamera(), scHiddenNow(scene), captureThumb(), hiddenTagList()), 'Đã cập nhật scene "' + scene.name + '" theo góc nhìn hiện tại.');
  }

  function scDuplicate() {
    var scene = scSelectedObject();
    if (!scene) return;
    var result = VGDScenes.duplicate(scenes, scene.id);
    if (scApply(result, 'Đã nhân bản scene.')) scSelected = result.id;
    renderScenes();
  }

  function scDelete() {
    var scene = scSelectedObject();
    if (!scene) return;
    scSelected = null;
    var gone = shots.filter(function (shot) { return shot.scene === scene.id; }).length;
    scApply(VGDScenes.remove(scenes, scene.id), 'Đã xóa scene "' + scene.name + '"' + (gone ? ' và ' + gone + ' shot của nó' : '') + '. Dùng Hoàn tác để lấy lại.', VGDShots.removeScene(shots, scene.id));
  }

  function scUndoLast() {
    if (scUndo.length === 0) return;
    scRedo.push({ scenes: scenes, shots: shots });
    scRestore(scUndo.pop());
  }

  function scRedoLast() {
    if (scRedo.length === 0) return;
    scUndo.push({ scenes: scenes, shots: shots });
    scRestore(scRedo.pop());
  }

  function scRestore(back) {
    scenes = back.scenes;
    shots = back.shots;
    scDirty = true;
    if (!scSelectedObject()) scSelected = null;
    if (shotSelected && !shots.some(function (shot) { return shot.id === shotSelected; })) shotSelected = null;
    renderScenes();
    renderTimeline();
  }

  function scSave() {
    if (scBlocked || !scDirty) return;
    send('save_scenes', { scenes: scenes, shots: allShots(), clips: clips });
    scDirty = false;
    scTouched = false;
    renderScenes();
    setStatus('Đang lưu scene vào model...');
  }

  // Áp dụng scene: đưa khung 3D về góc nhìn đã lưu và ẩn đúng các nhóm đã lưu.
  function scGo(id) {
    var scene = VGDScenes.find(scenes, id);
    if (!scene || !view) return;
    scSelected = id;
    view.theta = scene.theta;
    view.phi = scene.phi;
    view.dist = scene.dist;
    view.target.set(scene.target[0], scene.target[1], scene.target[2]);
    hiddenKeys = {};
    VGDScenes.hiddenKeys(scene).forEach(function (key) { hiddenKeys[key] = true; });
    hiddenTags = {};
    scene.hiddenTags.forEach(function (name) { hiddenTags[name] = true; });
    refreshEyes();
    refreshTags();
    // Không dựng lại danh sách: dựng lại làm mất phần tử đang bấm nên bấm đúp để đổi tên không bao giờ tới được.
    Array.prototype.forEach.call(scList.children, function (row) { row.classList.toggle('selected', row.dataset.id === id); });
    scActiveSig = '';
    updateSceneButtons();
    updateSceneActive();
  }

  function scRename(scene, nameBox) {
    var input = document.createElement('input');
    input.type = 'text';
    input.className = 'sc-name-input';
    input.maxLength = 60;
    input.value = scene.name;
    input.setAttribute('aria-label', 'Tên scene');
    var done = false;
    function finish(save) {
      if (done) return;
      done = true;
      if (save && input.value.trim() !== scene.name) scApply(VGDScenes.rename(scenes, scene.id, input.value), 'Đã đổi tên scene.');
      renderScenes();
    }
    input.addEventListener('keydown', function (event) {
      if (event.key === 'Enter') finish(true);
      else if (event.key === 'Escape') finish(false);
    });
    input.addEventListener('blur', function () { finish(true); });
    nameBox.replaceWith(input);
    input.focus();
    input.select();
  }

  function scRow(scene, index) {
    var row = document.createElement('li');
    row.className = 'sc-row' + (scene.id === scSelected ? ' selected' : '');
    row.dataset.id = scene.id;
    row.draggable = true;
    var thumb = document.createElement('img');
    thumb.className = 'sc-thumb';
    thumb.alt = '';
    if (scene.thumb) thumb.src = scene.thumb;
    var name = document.createElement('span');
    name.className = 'sc-name';
    name.textContent = scene.name;
    name.title = scene.name + ' · bấm để xem, bấm đúp để đổi tên';
    name.addEventListener('dblclick', function (event) { event.stopPropagation(); scRename(scene, name); });
    var move = document.createElement('span');
    move.className = 'sc-move';
    move.append(
      miniButton('sc-up', '▲', 'Đưa scene lên trước', function (event) { event.stopPropagation(); scApply(VGDScenes.move(scenes, scene.id, -1)); }, index === 0),
      miniButton('sc-down', '▼', 'Đưa scene xuống sau', function (event) { event.stopPropagation(); scApply(VGDScenes.move(scenes, scene.id, 1)); }, index === scenes.length - 1));
    row.append(thumb, name, move);
    row.addEventListener('click', function () { scGo(scene.id); });
    row.addEventListener('dragstart', function (event) {
      scDragId = scene.id;
      event.dataTransfer.setData('text/plain', scene.name);
      event.dataTransfer.effectAllowed = 'move';
    });
    row.addEventListener('dragend', function () {
      scDragId = null;
      Array.prototype.forEach.call(scList.querySelectorAll('.over'), function (el) { el.classList.remove('over'); });
    });
    row.addEventListener('dragover', function (event) {
      if (scDragId === null) return;
      event.preventDefault();
      row.classList.add('over');
    });
    row.addEventListener('dragleave', function () { row.classList.remove('over'); });
    row.addEventListener('drop', function (event) {
      event.preventDefault();
      row.classList.remove('over');
      var id = scDragId;
      scDragId = null;
      if (id !== null && id !== scene.id) scApply(VGDScenes.moveTo(scenes, id, index));
    });
    return row;
  }

  function updateSceneButtons() {
    if (!scButtons) return;
    var scene = scSelectedObject();
    scButtons.add.disabled = !view || scBlocked;
    scButtons.update.disabled = !scene || !view;
    scButtons.dup.disabled = !scene;
    scButtons.del.disabled = !scene;
    scButtons.undo.disabled = scUndo.length === 0;
    scButtons.save.disabled = !scDirty || scBlocked;
    scButtons.showAll.disabled = !anyHidden();
    updateShotButtons();
    scActiveSig = ''; // ẩn / hiện đổi thì tô sáng scene tính lại ngay, không đợi khung hình sau
    updateSceneActive();
  }

  function renderScenes() {
    reportUnsaved();
    if (scSelected && !VGDScenes.find(scenes, scSelected)) scSelected = null;
    scList.textContent = '';
    scenes.forEach(function (scene, index) { scList.append(scRow(scene, index)); });
    scEmpty.hidden = scenes.length > 0 || scBlocked;
    scInfo.textContent = scBlocked ? 'Không lưu được: dữ liệu Scene trong model cần kiểm tra.'
      : scenes.length + ' scene' + (scDirty ? ' · chưa lưu' : '');
    scInfo.title = scInfo.textContent;
    scActiveSig = '';
    updateSceneButtons();
    updateSceneActive();
  }

  // Tô sáng scene đang khớp góc nhìn và nhóm ẩn hiện tại (chỉ tính lại khi góc nhìn hoặc nút mắt đổi).
  function updateSceneActive() {
    if (!view || !scList || scenes.length === 0) return;
    var sig = [view.theta, view.phi, view.dist, view.target.x, view.target.y, view.target.z, hiddenKeyList().join(','), hiddenTagList().join('\u0001')].join('|');
    if (sig === scActiveSig) return;
    scActiveSig = sig;
    var camera = currentCamera();
    var hidden = hiddenKeyList();
    var tagsNow = hiddenTagList();
    Array.prototype.forEach.call(scList.children, function (row) {
      var scene = VGDScenes.find(scenes, row.dataset.id);
      row.classList.toggle('active', !!scene && VGDScenes.matches(scene, camera, hidden, tagsNow));
    });
  }

  // Nhận scene từ Ruby (mỗi lần làm mới sơ đồ): đổi món hoặc làm mới thì bỏ lịch sử sửa cũ.
  function scLoad(data) {
    var lostEdits = scDirty;
    scBlocked = false;
    scUndo = [];
    scRedo = [];
    scSelected = null;
    scDirty = false;
    scTouched = false;
    scenes = (data.scenes || []).map(function (raw) { return VGDScenes.normalize(raw); });
    var shotAll = VGDShots.reconcile((data.shots || []).map(function (raw) { return VGDShots.normalize(raw); }), scenes);
    clips = cleanClips(data.clips);
    shots = shotAll.filter(function (shot) { return shot.clip === activeClip; });
    shotsOther = shotAll.filter(function (shot) { return shot.clip !== activeClip; });
    shotSelected = null;
    ensureClips();
    if (lostEdits) setStatus('Làm mới: bỏ các thay đổi scene chưa lưu (đọc lại từ model).', true);
    else if (data.missing) setStatus('Bỏ qua ' + data.missing + ' nhóm ẩn của scene không còn trong model.', true);
    renderScenes();
    renderTimeline();
  }

  function scBlock(message) {
    scBlocked = true;
    scenes = [];
    shots = [];
    shotsOther = [];
    renderClips();
    shotSelected = null;
    scDirty = false;
    setStatus(message, true);
    renderScenes();
    renderTimeline();
  }

  // ---------- Clip: nhiều đoạn phim trong một model (như Clip của D5) ----------
  // Mỗi clip có segment và shot riêng, dùng chung danh sách scene. segments / shots chỉ giữ clip đang mở; clip khác nằm ở
  // segOther / shotsOther, ghép lại khi lưu (segment lưu bằng Lưu chuyển động; shot và danh sách clip lưu bằng Lưu scene).
  // Dữ liệu cũ không có clip = Clip 1 (id c1). Đổi clip xóa lịch sử Hoàn tác (mỗi clip một danh sách) nhưng giữ dấu chưa lưu.
  var clipDelArmed = false; // Xóa clip: bấm lần đầu chỉ hỏi lại
  var tlClip = document.getElementById('tl-clip');
  var tlClipName = document.getElementById('tl-clip-name');
  var tlClipMore = document.getElementById('tl-clip-more');
  var clipMenu = document.getElementById('clip-menu');

  function stampClip(list) {
    return list.map(function (item) { return item.clip === activeClip ? item : Object.assign({}, item, { clip: activeClip }); });
  }
  function allSegments() { return segOther.concat(stampClip(segments)); }
  function allShots() { return VGDShots.reconcile(shotsOther, scenes).concat(stampClip(shots)); }
  function clipFind(id) { return clips.filter(function (clip) { return clip.id === id; })[0] || null; }

  function cleanClips(raw) {
    var seen = {};
    return (Array.isArray(raw) ? raw : []).filter(function (clip) {
      if (!clip || typeof clip.id !== 'string' || !clip.id || seen[clip.id]) return false;
      seen[clip.id] = true;
      return true;
    }).map(function (clip) { return { id: clip.id, name: String(clip.name || '').trim().slice(0, 60) || clip.id }; });
  }

  function nextClipId() {
    var max = 0;
    clips.forEach(function (clip) { var m = /^c(\d+)$/.exec(clip.id); if (m) max = Math.max(max, Number(m[1])); });
    return 'c' + (max + 1);
  }

  function freeClipName(base) {
    var names = clips.map(function (clip) { return clip.name; });
    if (names.indexOf(base) === -1) return base;
    for (var n = 2; ; n += 1) if (names.indexOf(base + ' (' + n + ')') === -1) return base + ' (' + n + ')';
  }

  // Clip có trong dữ liệu mà thiếu tên (dữ liệu cũ) thì thêm vào danh sách; clip đang mở không còn thì mở clip đầu.
  function ensureClips() {
    [segments, segOther, shots, shotsOther].forEach(function (list) {
      list.forEach(function (item) {
        if (!clipFind(item.clip)) clips.push({ id: item.clip, name: item.clip === 'c1' ? 'Clip 1' : 'Clip ' + (clips.length + 1) });
      });
    });
    if (clips.length === 0) clips.push({ id: 'c1', name: 'Clip 1' });
    if (!clipFind(activeClip)) {
      var segAll = allSegments();
      var shotAll = allShots();
      activeClip = clips[0].id;
      splitClips(segAll, shotAll);
    }
    renderClips();
  }

  function splitClips(segAll, shotAll) {
    segments = segAll.filter(function (seg) { return seg.clip === activeClip; });
    segOther = segAll.filter(function (seg) { return seg.clip !== activeClip; });
    shots = shotAll.filter(function (shot) { return shot.clip === activeClip; });
    shotsOther = shotAll.filter(function (shot) { return shot.clip !== activeClip; });
  }

  function renderClips() {
    tlClip.innerHTML = '';
    clips.forEach(function (clip) {
      var option = document.createElement('option');
      option.value = clip.id;
      option.textContent = clip.name;
      tlClip.appendChild(option);
    });
    tlClip.value = activeClip;
    var blocked = segBlocked || scBlocked;
    tlClip.disabled = blocked;
    tlClipMore.disabled = blocked;
  }

  // Mở clip khác: ngừng phát, bỏ chọn, xóa lịch sử Hoàn tác của clip cũ.
  function openClip(id) {
    if (!clipFind(id)) return;
    var segAll = allSegments();
    var shotAll = allShots();
    leaveClock();
    if (segUndo.length) segTouched = true;
    if (scUndo.length) scTouched = true;
    segUndo = [];
    scUndo = [];
    segRedo = [];
    scRedo = [];
    segSelected = null;
    segSel = [];
    shotSelected = null;
    activeClip = id;
    splitClips(segAll, shotAll);
    renderClips();
    renderScenes();
    renderTimeline();
  }

  function clipsChanged(alsoSegments) {
    scDirty = true;
    scTouched = true;
    if (alsoSegments) { segDirty = true; segTouched = true; }
  }

  function clipAdd(copy) {
    if (segBlocked || scBlocked) return;
    var from = clipFind(activeClip);
    var id = nextClipId();
    clips.push({ id: id, name: freeClipName(copy ? from.name + ' (bản sao)' : 'Clip ' + (clips.length + 1)) });
    if (copy) {
      segOther = segOther.concat(segments.map(function (seg) { return Object.assign({}, seg, { clip: id }); }));
      shotsOther = shotsOther.concat(shots.map(function (shot) { return Object.assign({}, shot, { clip: id }); }));
    }
    clipsChanged(copy && segments.length > 0);
    openClip(id);
    setStatus(copy ? 'Đã nhân bản clip. Bấm Lưu chuyển động và Lưu scene để ghi vào model.' : 'Đã thêm clip mới. Bấm Lưu scene để ghi danh sách clip vào model.');
  }

  function clipRenameStart() {
    if (segBlocked || scBlocked) return;
    tlClipName.value = clipFind(activeClip).name;
    tlClip.hidden = true;
    tlClipName.hidden = false;
    tlClipName.focus();
    tlClipName.select();
  }

  function clipRenameEnd(keep) {
    if (tlClipName.hidden) return;
    var name = tlClipName.value.trim().slice(0, 60);
    var clip = clipFind(activeClip);
    tlClipName.hidden = true;
    tlClip.hidden = false;
    if (keep && name && clip && name !== clip.name) {
      clip.name = name;
      clipsChanged(false);
      renderScenes();
      renderTimeline();
      setStatus('Đã đổi tên clip. Bấm Lưu scene để ghi vào model.');
    }
    renderClips();
  }

  function clipDelete() {
    if (segBlocked || scBlocked || clips.length <= 1) return;
    var id = activeClip;
    var index = clips.indexOf(clipFind(id));
    var hadSegments = segments.length > 0;
    openClip(clips[index === 0 ? 1 : index - 1].id);
    clips = clips.filter(function (clip) { return clip.id !== id; });
    segOther = segOther.filter(function (seg) { return seg.clip !== id; });
    shotsOther = shotsOther.filter(function (shot) { return shot.clip !== id; });
    clipsChanged(hadSegments);
    renderClips();
    renderScenes();
    renderTimeline();
    setStatus('Đã xóa clip. Bấm Lưu scene' + (hadSegments ? ' và Lưu chuyển động' : '') + ' để ghi vào model (chưa lưu thì Làm mới để lấy lại).');
  }

  tlClip.addEventListener('change', function () { openClip(tlClip.value); });
  tlClipName.addEventListener('keydown', function (event) {
    event.stopPropagation();
    if (event.key === 'Enter') { event.preventDefault(); clipRenameEnd(true); }
    else if (event.key === 'Escape') { event.preventDefault(); clipRenameEnd(false); }
  });
  tlClipName.addEventListener('blur', function () { clipRenameEnd(true); });

  function clipMenuArm(on) {
    clipDelArmed = on;
    var del = clipMenu.querySelector('button[data-act="del"]');
    del.classList.toggle('confirm', on);
    del.textContent = on ? 'Bấm lại để xóa "' + clipFind(activeClip).name + '"' : 'Xóa clip';
  }

  tlClipMore.addEventListener('click', function () {
    if (!clipMenu.hidden) { clipMenu.hidden = true; return; }
    clipMenuArm(false);
    clipMenu.querySelector('button[data-act="del"]').disabled = clips.length <= 1;
    clipMenu.hidden = false;
    var box = tlClipMore.getBoundingClientRect();
    var left = Math.min(box.left, window.innerWidth - clipMenu.offsetWidth - 4);
    var top = box.top - clipMenu.offsetHeight - 2;
    clipMenu.style.left = Math.max(4, left) + 'px';
    clipMenu.style.top = Math.max(4, top < 4 ? box.bottom + 2 : top) + 'px';
  });

  clipMenu.addEventListener('click', function (event) {
    var act = event.target.closest ? (event.target.closest('button[data-act]') || {}).dataset : null;
    act = act ? act.act : null;
    if (!act) return;
    if (act === 'del' && !clipDelArmed) { clipMenuArm(true); return; }
    clipMenu.hidden = true;
    if (act === 'add') clipAdd(false);
    else if (act === 'dup') clipAdd(true);
    else if (act === 'rename') clipRenameStart();
    else if (act === 'del') clipDelete();
  });

  document.addEventListener('pointerdown', function (event) {
    if (!clipMenu.hidden && !clipMenu.contains(event.target) && event.target !== tlClipMore) clipMenu.hidden = true;
  });
  renderClips();

  scButtons.add.addEventListener('click', scAdd);
  scButtons.update.addEventListener('click', scUpdate);
  scButtons.dup.addEventListener('click', scDuplicate);
  scButtons.del.addEventListener('click', scDelete);
  scButtons.undo.addEventListener('click', scUndoLast);
  scButtons.save.addEventListener('click', scSave);
  scButtons.showAll.addEventListener('click', function () { hiddenKeys = {}; hiddenTags = {}; refreshEyes(); refreshTags(); });
  renderScenes();

  // ---------- Thanh chia kéo được (độ rộng cột, chiều cao dải timeline) ----------
  // Cỡ được nhớ trong localStorage (bọc try/catch); đọc lỗi thì dùng mặc định. Dải timeline và khung 3D luôn vừa cửa sổ.

  var PANEL_KEY = 'vgd.render.sizes';
  var PANEL_DEFAULT = { left: 230, right: 240, tl: 150 };
  var PANEL_MIN = { left: 180, right: 200, tl: 110, center: 240 };
  var PANEL_MAX = { left: 520, right: 560, tl: 420 };
  var workspace = document.querySelector('main.workspace');
  var splitters = { left: document.getElementById('split-left'), right: document.getElementById('split-right'), tl: document.getElementById('split-tl') };
  var panelSizes = loadPanels();
  var splitDrag = null;

  function loadPanels() {
    try {
      var raw = JSON.parse(window.localStorage.getItem(PANEL_KEY) || 'null');
      if (raw && typeof raw === 'object') return clampPanels(Object.assign({}, PANEL_DEFAULT, raw));
    } catch (e) { /* không đọc được thì dùng mặc định */ }
    return Object.assign({}, PANEL_DEFAULT);
  }

  function savePanels() {
    try { window.localStorage.setItem(PANEL_KEY, JSON.stringify(panelSizes)); } catch (e) { /* bỏ qua */ }
  }

  // Giữ mọi cỡ trong khoảng cho phép, và để khung 3D còn đủ chỗ (PANEL_MIN.center) theo chiều rộng cửa sổ.
  function clampPanels(next) {
    var out = {
      left: clamp(next.left, PANEL_MIN.left, PANEL_MAX.left),
      right: clamp(next.right, PANEL_MIN.right, PANEL_MAX.right),
      tl: clamp(next.tl, PANEL_MIN.tl, Math.max(PANEL_MIN.tl, Math.min(PANEL_MAX.tl, window.innerHeight - 340)))
    };
    var total = workspace ? workspace.clientWidth : 0;
    if (total) {
      var room = total - 24 - 12 - PANEL_MIN.center; // lề 2 x 12 px, hai thanh chia 2 x 6 px
      var excess = out.left + out.right - room;
      if (excess > 0) {
        var fromLeft = Math.min(excess, out.left - PANEL_MIN.left);
        out.left -= fromLeft;
        excess -= fromLeft;
        out.right -= Math.min(Math.max(0, excess), out.right - PANEL_MIN.right);
      }
    }
    return out;
  }

  function applyPanels() {
    if (workspace) {
      workspace.style.setProperty('--w-left', panelSizes.left + 'px');
      workspace.style.setProperty('--w-right', panelSizes.right + 'px');
    }
    document.documentElement.style.setProperty('--h-tl', panelSizes.tl + 'px');
  }

  // Rê chuột: cột trái theo chiều kéo; cột phải và dải timeline ngược lại.
  // Ẩn / hiện từng cột để khung 3D lớn tối đa; trạng thái nhớ cùng trạng thái gập bảng.
  var COLUMNS = { left: document.getElementById('hide-left'), right: document.getElementById('hide-right') };
  function setColumnHidden(name, hidden, remember) {
    workspace.classList.toggle('hide-' + name, hidden);
    COLUMNS[name].setAttribute('aria-pressed', String(hidden));
    if (remember) {
      var saved = savedPanels();
      saved['hide_' + name] = hidden;
      try { window.localStorage.setItem(FOLD_KEY, JSON.stringify(saved)); } catch (e) { /* bỏ qua */ }
    }
    if (view) resize();
  }
  Object.keys(COLUMNS).forEach(function (name) {
    COLUMNS[name].addEventListener('click', function () { setColumnHidden(name, COLUMNS[name].getAttribute('aria-pressed') !== 'true', true); });
    setColumnHidden(name, savedPanels()['hide_' + name] === true, false);
  });

  var SPLIT_SIGN = { left: 1, right: -1, tl: -1 };
  var SPLIT_STEP = { left: 'x', right: 'x', tl: 'y' };

  function resizeFromKeyboard(key, event) {
    var grow = (key === 'left' && event.key === 'ArrowRight') || (key === 'right' && event.key === 'ArrowLeft') || (key === 'tl' && event.key === 'ArrowUp');
    var shrink = (key === 'left' && event.key === 'ArrowLeft') || (key === 'right' && event.key === 'ArrowRight') || (key === 'tl' && event.key === 'ArrowDown');
    if (!grow && !shrink) return;
    event.preventDefault();
    var step = event.shiftKey ? 48 : 16;
    panelSizes[key] += grow ? step : -step;
    panelSizes = clampPanels(panelSizes);
    applyPanels();
    savePanels();
  }

  Object.keys(splitters).forEach(function (key) {
    var el = splitters[key];
    if (!el) return;
    el.addEventListener('pointerdown', function (event) {
      if (event.button !== 0) return;
      splitDrag = { key: key, startValue: panelSizes[key], x: event.clientX, y: event.clientY };
      el.setPointerCapture(event.pointerId);
      el.classList.add('dragging');
      event.preventDefault();
    });
    el.addEventListener('pointermove', function (event) {
      if (!splitDrag || splitDrag.key !== key) return;
      var delta = SPLIT_STEP[key] === 'x' ? event.clientX - splitDrag.x : event.clientY - splitDrag.y;
      panelSizes[key] = splitDrag.startValue + SPLIT_SIGN[key] * delta;
      panelSizes = clampPanels(panelSizes);
      applyPanels();
    });
    function endDrag() {
      if (!splitDrag || splitDrag.key !== key) return;
      splitDrag = null;
      el.classList.remove('dragging');
      savePanels();
    }
    el.addEventListener('pointerup', endDrag);
    el.addEventListener('pointercancel', endDrag);
    el.addEventListener('keydown', function (event) { resizeFromKeyboard(key, event); });
    el.addEventListener('dblclick', function () {
      panelSizes[key] = PANEL_DEFAULT[key];
      panelSizes = clampPanels(panelSizes);
      applyPanels();
      savePanels();
    });
  });

  window.addEventListener('resize', function () {
    // Đang ở Render: bố cục sơ đồ bị ẩn (cỡ 0), đừng ép cỡ cột theo đó. Về sơ đồ sẽ có resize lại.
    if (document.body.classList.contains('mode-render')) return;
    panelSizes = clampPanels(panelSizes);
    applyPanels();
  });

  applyPanels();

  // ---------- Kiểm tra khả năng xuất video (chẩn đoán MP4) ----------
  // Trình duyệt trong SketchUp có thể không mã hóa được H.264. Nút "Kiểm tra video" thử THẬT từng thứ cần cho MP4 và đưa ra kết luận.
  // Chỉ đọc khả năng của trình duyệt: không ghi model, không gửi gì về Ruby.

  // Kết luận từ các kết quả thử (thuần, kiểm thử được). route: 'h264' (mã hóa sẵn), 'wasm' (ffmpeg.wasm khả thi), 'vp9mp4', 'webm'.
  function probeVerdict(f) {
    if (f.h264Supported && f.h264Encoded) {
      return { route: 'h264', text: 'Máy này mã hóa được H.264: có thể làm MP4 H.264 gọn và nhanh, không cần ffmpeg.' };
    }
    var canLoadFile = f.fetchFile && (f.workerFile || f.workerImport || f.workerModule);
    if (f.wasm && canLoadFile) {
      return { route: 'wasm', text: 'Không có bộ mã hóa H.264 sẵn, nhưng WebAssembly, Worker và đọc file chạy được: ffmpeg.wasm (hướng A) khả thi, cần thử thêm bằng bản thật.' };
    }
    if (f.vp9Encoded) {
      return { route: 'vp9mp4', text: 'Không có H.264 và ffmpeg.wasm không nạp được trong hộp thoại này. Còn MP4 chứa VP9 (hướng B; nhiều phần mềm không mở được) hoặc giữ WebM.' };
    }
    return { route: 'webm', text: 'Máy này không mã hóa được H.264 lẫn VP9 từng khung: chỉ còn quay thời gian thực (WebM) hoặc giữ nguyên.' };
  }

  function withTimeout(promise, ms, fallback) {
    return new Promise(function (resolve) {
      var timer = setTimeout(function () { resolve(fallback); }, ms);
      promise.then(function (value) { clearTimeout(timer); resolve(value); }, function (error) { clearTimeout(timer); resolve({ error: String(error && error.message || error) }); });
    });
  }

  // Thử mã hóa 5 khung nhỏ: "hỗ trợ" trên giấy chưa đủ, phải ra được dữ liệu.
  function probeEncoder(codec) {
    if (typeof VideoEncoder === 'undefined' || typeof VideoFrame === 'undefined') return Promise.resolve({ supported: false, encoded: false, note: 'không có WebCodecs' });
    var config = { codec: codec, width: 640, height: 360, bitrate: 1000000, framerate: 30 };
    return withTimeout(VideoEncoder.isConfigSupported(config).then(function (result) {
      if (!result || !result.supported) return { supported: false, encoded: false, note: 'không hỗ trợ' };
      var chunks = 0;
      var failure = '';
      var encoder = new VideoEncoder({ output: function () { chunks += 1; }, error: function (e) { failure = e.message; } });
      var canvas = document.createElement('canvas');
      canvas.width = 640;
      canvas.height = 360;
      var ctx = canvas.getContext('2d');
      encoder.configure(config);
      for (var i = 0; i < 5; i += 1) {
        ctx.fillStyle = i % 2 ? '#c08040' : '#406080';
        ctx.fillRect(0, 0, 640, 360);
        var frame = new VideoFrame(canvas, { timestamp: i * 33333 });
        encoder.encode(frame, { keyFrame: i === 0 });
        frame.close();
      }
      return encoder.flush().then(function () {
        try { encoder.close(); } catch (e) { /* bỏ qua */ }
        return { supported: true, encoded: chunks > 0 && !failure, note: failure ? 'lỗi: ' + failure : chunks + ' gói dữ liệu' };
      });
    }), 6000, { supported: false, encoded: false, note: 'quá thời gian' });
  }

  function probeWorker(make) {
    return new Promise(function (resolve) {
      var done = false;
      var worker = null;
      var timer = setTimeout(function () { finish(false, 'quá thời gian'); }, 2500);
      function finish(ok, note) {
        if (done) return;
        done = true;
        clearTimeout(timer);
        try { if (worker) worker.terminate(); } catch (e) { /* bỏ qua */ }
        resolve({ ok: ok, note: note });
      }
      try {
        worker = make();
        worker.onmessage = function () { finish(true, ''); };
        worker.onerror = function (event) { finish(false, (event && event.message) || 'bị chặn'); };
      } catch (e) {
        finish(false, e.message);
      }
    });
  }

  function blobWorker(code, options) {
    return new Worker(URL.createObjectURL(new Blob([code], { type: 'text/javascript' })), options);
  }

  function probeFetch(url) {
    return withTimeout(fetch(url).then(function (response) { return { ok: response.ok, note: 'fetch' }; }).catch(function () {
      return new Promise(function (resolve) {
        try {
          var request = new XMLHttpRequest();
          request.open('GET', url);
          request.onload = function () { resolve({ ok: true, note: 'XMLHttpRequest' }); };
          request.onerror = function () { resolve({ ok: false, note: 'bị chặn' }); };
          request.send();
        } catch (e) { resolve({ ok: false, note: e.message }); }
      });
    }), 3000, { ok: false, note: 'quá thời gian' });
  }

  function probeWasm() {
    try {
      if (typeof WebAssembly === 'undefined') return Promise.resolve({ ok: false, note: 'không có' });
      var bytes = new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0]);
      return withTimeout(WebAssembly.instantiate(bytes).then(function () { return { ok: true, note: 'chạy được' }; }), 3000, { ok: false, note: 'quá thời gian' });
    } catch (e) { return Promise.resolve({ ok: false, note: e.message }); }
  }

  function yesNo(value) { return value ? 'CÓ' : 'KHÔNG'; }

  var PROBE_CODECS = [
    ['H.264 Baseline', 'avc1.42001f'], ['H.264 High', 'avc1.640028'], ['VP9', 'vp09.00.50.08'], ['VP8', 'vp8'], ['AV1', 'av01.0.08M.08']
  ];

  function runProbe() {
    var fileUrl = new URL('../anim/video_probe_worker.js', location.href).href;
    var lines = ['Trình duyệt: ' + navigator.userAgent, 'Giao thức trang: ' + location.protocol + '  |  số luồng CPU: ' + (navigator.hardwareConcurrency || '?') +
      '  |  crossOriginIsolated: ' + (window.crossOriginIsolated ? 'có' : 'không') + '  |  SharedArrayBuffer: ' + (typeof SharedArrayBuffer !== 'undefined' ? 'có' : 'không')];
    var flags = { h264Supported: false, h264Encoded: false, vp9Encoded: false };
    var pending = PROBE_CODECS.map(function (entry) { return probeEncoder(entry[1]); });
    return Promise.all(pending).then(function (results) {
      PROBE_CODECS.forEach(function (entry, i) {
        var r = results[i];
        lines.push('Mã hóa ' + entry[0] + ' (' + entry[1] + '): ' + (r.encoded ? 'CÓ (đã thử mã hóa ' + r.note + ')' : (r.supported ? 'báo hỗ trợ nhưng thử thất bại (' + r.note + ')' : 'KHÔNG (' + r.note + ')')));
        if (entry[1].indexOf('avc1') === 0) {
          flags.h264Supported = flags.h264Supported || r.supported;
          flags.h264Encoded = flags.h264Encoded || r.encoded;
        }
        if (entry[1].indexOf('vp09') === 0) flags.vp9Encoded = r.encoded;
      });
      var recorder = ['video/mp4;codecs=avc1', 'video/mp4', 'video/webm;codecs=vp9', 'video/webm;codecs=vp8'].map(function (type) {
        return 'MediaRecorder ' + type + ': ' + yesNo(typeof MediaRecorder !== 'undefined' && MediaRecorder.isTypeSupported(type));
      });
      lines = lines.concat(recorder);
      return Promise.all([
        probeWasm(),
        probeWorker(function () { return blobWorker('postMessage("ok")'); }),
        probeWorker(function () { return new Worker(fileUrl); }),
        probeWorker(function () { return blobWorker('importScripts(' + JSON.stringify(fileUrl) + ')'); }),
        probeWorker(function () { return blobWorker('import(' + JSON.stringify(fileUrl) + ')', { type: 'module' }); }),
        probeFetch(fileUrl)
      ]);
    }).then(function (rest) {
      flags.wasm = rest[0].ok;
      flags.workerBlob = rest[1].ok;
      flags.workerFile = rest[2].ok;
      flags.workerImport = rest[3].ok;
      flags.workerModule = rest[4].ok;
      flags.fetchFile = rest[5].ok;
      var describe = function (r) { return yesNo(r.ok) + (r.note ? ' (' + r.note + ')' : ''); };
      lines.push('WebAssembly: ' + describe(rest[0]));
      lines.push('Worker (blob): ' + describe(rest[1]));
      lines.push('Worker (file): ' + describe(rest[2]));
      lines.push('Worker blob nạp file (importScripts): ' + describe(rest[3]));
      lines.push('Worker module nạp file (import): ' + describe(rest[4]));
      lines.push('Đọc file cục bộ: ' + describe(rest[5]));
      var verdict = probeVerdict(flags);
      lines.push('');
      lines.push('Kết luận: ' + verdict.text);
      return { text: lines.join('\n'), flags: flags, verdict: verdict };
    });
  }

  var probeRun = document.getElementById('probe-run');
  var probeOut = document.getElementById('probe-out');
  var probeCopy = document.getElementById('probe-copy');
  probeRun.addEventListener('click', function () {
    probeRun.disabled = true;
    probeRun.textContent = 'Đang kiểm tra...';
    runProbe().then(function (result) {
      probeOut.value = result.text;
      probeOut.hidden = false;
      probeCopy.hidden = false;
      setStatus('Đã kiểm tra khả năng xuất video. ' + result.verdict.text);
    }, function (error) {
      probeOut.value = 'Kiểm tra gặp lỗi: ' + (error && error.message || error);
      probeOut.hidden = false;
    }).then(function () {
      probeRun.disabled = false;
      probeRun.textContent = 'Kiểm tra video';
    });
  });
  probeCopy.addEventListener('click', function () {
    probeOut.focus();
    probeOut.select();
    var copied = false;
    try { copied = document.execCommand('copy'); } catch (e) { /* bỏ qua */ }
    setStatus(copied ? 'Đã sao chép kết quả kiểm tra.' : 'Không sao chép tự động được: bấm vào ô kết quả, nhấn Ctrl+A rồi Ctrl+C.', !copied);
  });

  // ---------- Cầu nối với Ruby ----------

  window.VGD = {
    onTree: function (data) {
      pending = {};
      entries = {};
      hiddenKeys = {}; // đổi món hoặc làm mới: khóa nhóm cũ không còn nghĩa
      lockedKeys = {};
      hiddenTags = {};
      orderReady = false; // số thứ tự chỉ tính lại từ timeline sau khi nhận segment của cây mới (onSegments)
      tree.textContent = '';
      var nodes = data.nodes || [];
      treeNodes = nodes;
      items = collectItems(nodes, [], []);
      partKeys = null;
      rebuildLabels();
      emptyMessage.textContent = data.message || 'Model chưa có nhóm hoặc component nào.';
      emptyMessage.hidden = nodes.length > 0 && !data.message;
      nodes.forEach(function (node) { renderNode(node, tree); });
      refreshParentOrders();
      refreshEyes();
      renderSteps();
      if (!data.message) setStatus('');
    },
    onScene: function (data) {
      setModel(data);
      refreshTags();
    },
    // Model lớn: Ruby gửi hình học nhiều đợt (onSceneBegin, onSceneChunk..., onSceneEnd) rồi mới dựng một lần.
    onSceneBegin: function () {
      pendingScene = { parts: [], materials: [] };
    },
    onSceneChunk: function (data) {
      if (!pendingScene) return;
      if (data.materials) pendingScene.materials = pendingScene.materials.concat(data.materials);
      if (data.parts) pendingScene.parts = pendingScene.parts.concat(data.parts);
    },
    onSceneEnd: function (data) {
      if (!pendingScene) return;
      var scene = pendingScene;
      pendingScene = null;
      scene.triangles = data.triangles;
      window.VGD.onScene(scene);
    },
    onSegments: function (data) {
      segLoad(data);
    },
    onSegmentsError: function (data) {
      segBlock(data.message);
    },
    onEnv: function (data) {
      env = cleanEnv(data.env);
      envImages = {};
      Object.keys(data.images || {}).forEach(function (id) {
        if (/^[a-z0-9_-]{1,40}$/.test(id) && typeof data.images[id] === 'string' && /^data:image\//.test(data.images[id])) envImages[id] = data.images[id];
      });
      envDirty = false;
      envMaterialName = null;
      applyLights();
      rebuildSkins();
      renderEnvPanel();
      reportUnsaved();
    },
    onScenes: function (data) {
      scLoad(data);
    },
    onScenesError: function (data) {
      scBlock(data.message);
    },
    onSuggested: function (data) {
      suggestTimeline(data.changes || []);
    },
    onExport: function (data) {
      exportImages(data.format || 'png');
    },
    onVideo: function (data) {
      exportVideo(data.format || 'webm');
    },
    onUnits: function (data) {
      if (!UNIT_MM[data.unit] || data.unit === modelUnit) return;
      modelUnit = data.unit;
      renderInspector();
    },
    onFfmpeg: function (data) {
      ffmpegOk = data.ok === true;
      updateVideoFormats();
    },
    onMp4Ready: function () { mp4SendFrame(); },
    onMp4Ack: function (data) {
      if (!mp4Run || data.index !== mp4Run.next) return;
      mp4Run.next = data.index + 1;
      sleep(0).then(mp4SendFrame); // nhường trình duyệt vẽ lại thanh trạng thái giữa hai khung
    },
    onMp4Progress: function (data) {
      if (mp4Run) setStatus('Đang ghép video MP4: ' + Math.round((data.fraction || 0) * 100) + ' %...');
    },
    onMp4Done: function (data) {
      var run = mp4Run;
      mp4End();
      setStatus('Đã lưu video MP4' + (run ? ' (' + run.total + ' khung, ' + run.s.fps + ' khung/giây)' : '') + ': ' + data.path);
    },
    onMp4Failed: function (data) {
      mp4End();
      setStatus(data.message || 'Xuất MP4 thất bại.', !data.cancelled);
    },
    onVersion: function (data) {
      document.getElementById('ver').textContent = 'Phiên bản ' + data.version;
    },
    onToast: function (data) { setStatus(data.message, false); },
    onError: function (data) { setStatus(data.message, true); }
  };

  window.VGD.refresh = function () { send('refresh'); };
  window.VGD.suggestOrders = function () { send('suggest_orders'); };
  window.VGD.exportSvg = function () { send('export'); };
  window.VGD.exportViews = function () { send('export_views', { format: imageFormat.value }); };
  window.VGD.exportVideo = function () { send('export_video', { format: videoFormat.value }); };
  window.VGD.checkDiagram = function () {
    var warnings = diagramWarnings();
    setStatus(warnings.length ? 'Cảnh báo: ' + warnings.join(' ') : 'Không có cảnh báo.', warnings.length > 0);
  };
  window.VGD.play = togglePlay;

  // Phím Space = phát / tạm dừng timeline (như nút ▶), cả khi đang bay Fly. Chỉ bỏ qua khi đang gõ chữ / số (textEntry).
  // Ở nút bấm, ô tick, ô chọn thì vẫn phát (chặn cả keydown lẫn keyup để nút không bị kích hoạt, danh sách không mở).
  function typingTarget(element) {
    if (!element || !element.tagName) return false;
    var tag = element.tagName.toLowerCase();
    if (tag === 'textarea' || tag === 'select' || element.isContentEditable) return true;
    if (tag !== 'input') return false;
    return ['button', 'checkbox', 'radio', 'range', 'color', 'submit', 'reset'].indexOf((element.type || 'text').toLowerCase()) === -1;
  }
  // Ô đang gõ chữ / số (Space là dấu cách). Ô chọn (select) không tính: ở đó Space vẫn phát, không mở danh sách.
  function textEntry(element) {
    return typingTarget(element) && element.tagName.toLowerCase() !== 'select';
  }
  function onSpace(event) {
    if (event.key !== ' ' && event.code !== 'Space') return;
    if (event.ctrlKey || event.altKey || event.metaKey || textEntry(event.target)) return;
    event.preventDefault();
    if (event.type === 'keydown' && !event.repeat && !playButton.disabled) togglePlay();
  }
  document.addEventListener('keydown', onSpace);
  document.addEventListener('keyup', onSpace);
  window.VGD.reset = function () {
    stopPlayback();
    leaveClock();
    slider.value = 0;
    setViewMessage('');
  };

  // Chỉ dùng để kiểm thử tự động (dev/test_ui.cjs): trả về vị trí các mảnh và trạng thái phát.
  // Chỉ để kiểm thử tự động: trạng thái timeline (segment, lịch sử, có thay đổi chưa lưu).
  // Chỉ để kiểm thử: id mảnh dưới điểm (client x, y) như khi bấm chọn, và vị trí màn hình của một mảnh.
  window.VGD.__partAt = function (x, y) {
    var part = partAtPointer({ clientX: x, clientY: y });
    return part ? part.id : null;
  };
  window.VGD.__partScreen = function (id) {
    var part = view.parts.filter(function (p) { return p.id === id; })[0];
    var rect = canvas.getBoundingClientRect();
    var point = part.mesh.position.clone().project(view.camera);
    return { x: rect.left + (point.x + 1) / 2 * rect.width, y: rect.top + (1 - point.y) / 2 * rect.height };
  };
  window.VGD.__pivot = function () {
    return lastPivot ? [lastPivot.x, lastPivot.y, lastPivot.z] : null;
  };
  window.VGD.__walk = function () {
    var position = cameraPosition();
    var inside = view.parts.some(function (part) { return new THREE.Box3().setFromObject(part.mesh).expandByScalar(-1).containsPoint(position); });
    return { floor: view.floor, eye: walkEye, z: position.z, phi: view.phi, inside: inside, ground: walkGroundAt(position.x, position.y, position.z) };
  };
  window.VGD.__scenes = function () {
    return { clips: clips, clip: activeClip, shotsAll: allShots(), scenes: scenes, shots: shots, shotSelected: shotSelected, mode: tlMode, override: !!shotOverride, selected: scSelected, undo: scUndo.length, dirty: scDirty, blocked: scBlocked, hidden: hiddenKeyList(), hiddenTags: hiddenTagList(), locked: Object.keys(lockedKeys).map(Number), tags: tagsInView() };
  };
  window.VGD.__timeline = function () {
    return { clock: { t: clock.t, running: clock.running, active: clock.active, solo: clock.solo }, free: freeCamera, zoom: SEG_PX, segments: segments, segmentsAll: allSegments(), selected: segSelected, selection: segSel.slice(), undo: segUndo.length, dirty: segDirty, blocked: segBlocked, clipboard: segClipboard };
  };
  // Chỉ để kiểm thử: tư thế hiện tại của từng mảnh (đang hiện không, lệch khỏi chỗ lắp bao nhiêu mm).
  window.VGD.__pose = function () {
    return view ? view.parts.map(function (part) {
      var d = part.mesh.position.clone().sub(part.center);
      return { visible: part.mesh.visible, offset: d.length(), delta: [d.x, d.y, d.z], rotation: part.mesh.rotation.x || part.mesh.rotation.y || part.mesh.rotation.z, axis: part.mesh.rotation.x ? "x" : part.mesh.rotation.y ? "y" : "z", scale: part.mesh.scale.x };
    }) : [];
  };
  window.VGD.__probeVerdict = probeVerdict; // chỉ để kiểm thử
  window.VGD.__debug = function () {
    return {
      parts: view ? view.parts.length : 0,
      positions: view ? view.parts.map(function (part) {
        return [part.mesh.position.x, part.mesh.position.y, part.mesh.position.z];
      }) : [],
      playing: !!playing,
      slider: Number(slider.value),
      labels: labels.length,
      shownLabels: labels.filter(function (item) { return item.el.style.display !== 'none'; }).length,
      numbers: { on: numberSettings.on, style: numberSettings.style },
      exportLog: exportLog,
      videoRun: videoRun,
      arrows: arrowCount(),
      timing: timing(),
      frame: { hidden: frameBox.hidden, width: frameBox.offsetWidth, height: frameBox.offsetHeight, size: { width: EXPORT_W, height: EXPORT_H } },
      lastDraw: lastDraw,
      // Chỉ để kiểm thử: vật liệu SketchUp của từng mảnh, và pháp tuyến hình học.
      skin: { parts: view ? view.parts.map(function (part) {
        var list = Array.isArray(part.mesh.material) ? part.mesh.material : [part.mesh.material];
        return { multi: Array.isArray(part.mesh.material), count: list.length, colors: list.map(function (m) { return m.color.getHex(); }),
          opacity: list.map(function (m) { return m.opacity; }), transparent: list.map(function (m) { return m.transparent; }),
          types: list.map(function (m) { return m.type; }),
          hasMap: list.map(function (m) { return !!m.map; }),
          roughness: list.map(function (m) { return m.roughness === undefined ? null : m.roughness; }),
          metalness: list.map(function (m) { return m.metalness === undefined ? null : m.metalness; }),
          bump: list.map(function (m) { return m.bumpMap ? m.bumpScale : null; }),
          normal: list.map(function (m) { return m.normalMap ? m.normalScale.x : null; }),
          bumpIsMap: list.map(function (m) { return !!m.bumpMap && m.bumpMap === m.map; }),
          emissive: list.map(function (m) { return m.emissive ? m.emissive.getHex() : null; }),
          emissiveIntensity: list.map(function (m) { return m.emissive ? m.emissiveIntensity : null; }),
          groups: part.geometry.groups.map(function (g) { return { start: g.start, count: g.count, materialIndex: g.materialIndex }; }) };
      }) : [] },
      hasUv: view ? view.parts.map(function (part) { return !!part.geometry.getAttribute('uv'); }) : [],
      uvs: view ? view.parts.map(function (part) { var uv = part.geometry.getAttribute('uv'); return uv ? Array.from(uv.array) : null; }) : [],
      normals: view ? view.parts.map(function (part) { return Array.from(part.geometry.getAttribute('normal').array); }) : [],
      appearance: {
        palette: exportSettings.palette, style: exportSettings.style, quality: exportSettings.quality, transparent: exportSettings.transparent,
        colors: { face: palette.face, edge: palette.edge, hot: palette.hot, past: palette.past, bg: palette.bg, border: palette.border },
        stageBg: stage.style.background,
        tagBg: stage.style.getPropertyValue('--tag-bg').trim(),
        tagBorder: stage.style.getPropertyValue('--tag-border').trim(),
        partFace: view && view.parts[0] ? view.parts[0].material.color.getHex() : null,
        partEdge: view && view.parts[0] ? view.parts[0].edges.material.color.getHex() : null,
        partColorsNow: view ? view.parts.map(function (part) { return part.material.color.getHex(); }) : [],
        materials: view ? view.parts.map(function (part) { return part.material.type; }) : [],
        visible: view ? view.parts.map(function (part) { return part.material.visible; }) : [],
        edgesVisible: view ? view.parts.map(function (part) { return part.edges.visible; }) : [],
        video: videoSettings()
      },
      ordered: orderedParts().map(function (part) { return part.id; }),
      ranks: view ? view.parts.map(function (part) { return part.rank === undefined ? null : part.rank; }) : [],
      steps: playing ? playing.count : 0,
      // Vị trí từng mảnh trên màn hình (px, so với khung 3D), để kiểm thử bấm chọn.
      screen: view ? view.parts.map(function (part) {
        var point = part.mesh.position.clone().project(view.camera);
        return { id: part.id, x: (point.x + 1) / 2 * canvas.clientWidth, y: (1 - point.y) / 2 * canvas.clientHeight };
      }) : [],
      // Vị trí camera so với tâm nhìn, và độ dịch chuyển của từng cụm khi tách hết (100 %).
      fov: view ? view.camera.fov : null,
      env: { saved: JSON.parse(JSON.stringify(env)), dirty: envDirty,
        sun: view ? view.sun.intensity / LIGHT_SCALE : null, ambient: view ? view.ambient.intensity / LIGHT_SCALE : null,
        sunDir: view ? view.sun.position.clone().sub(view.sun.target.position).normalize().toArray() : null,
        shadows: view ? view.renderer.shadowMap.enabled : null, soft: view ? view.sun.shadow.radius > 1 : null,
        mapSize: view ? view.sun.shadow.mapSize.x : null, images: Object.keys(envImages), ground: view ? view.ground.visible : null,
        castShadow: view ? view.parts.every(function (part) { return part.mesh.castShadow; }) : null },
      viewState: view ? { theta: view.theta, phi: view.phi, dist: view.dist, home: view.home, target: view.target.toArray(), center: view.center.toArray(),
        upZ: view.camera.up.z, camera: view.camera.position.toArray() } : null,
      camera: view ? [
        view.camera.position.x - view.target.x,
        view.camera.position.y - view.target.y,
        view.camera.position.z - view.target.z
      ] : [],
      offsets: view ? view.parts.map(function (part) {
        var offset = explodedOffset(part, 1);
        return [offset.x, offset.y, offset.z];
      }) : []
    };
  };

  window.VGD.__refreshVideoFormats = updateVideoFormats;
  window.VGD.__probeH264 = probeH264; // chỉ để kiểm thử
  // Kiểm thử: hộp bao của mọi mảnh (bố cục tách hết cỡ) chiếu qua camera tự căn vừa khung, trả về khoảng tọa độ chuẩn hóa [-1, 1].
  window.VGD.__fit = function (dir, aspect) {
    placeParts(function () { return 1; });
    var box = new THREE.Box3();
    view.parts.forEach(function (part) { box.expandByObject(part.mesh); });
    var camera = fitCamera(box, dir, aspect);
    var min = [Infinity, Infinity];
    var max = [-Infinity, -Infinity];
    [box.min.x, box.max.x].forEach(function (x) {
      [box.min.y, box.max.y].forEach(function (y) {
        [box.min.z, box.max.z].forEach(function (z) {
          var p = new THREE.Vector3(x, y, z).project(camera);
          min = [Math.min(min[0], p.x), Math.min(min[1], p.y)];
          max = [Math.max(max[0], p.x), Math.max(max[1], p.y)];
        });
      });
    });
    placeParts(function () { return 0; });
    return { min: min, max: max };
  };
  window.VGD.__setNumbers = applyNumbers;
  window.VGD.__setExport = applyExport;
  window.VGD.__layout = function (points, style, W, H, u) {
    return layoutLabels(points, style, W, H, u, 'Arial, sans-serif').map(function (b) {
      return { text: b.text, lx: b.lx, ly: b.ly, w: b.w, h: b.h, leader: b.leader, side: b.side, ax: b.ax, ay: b.ay, ex: b.ex, ey: b.ey };
    });
  };

  numbersSwitch.addEventListener('click', function () { applyNumbers({ on: !numberSettings.on, style: numberSettings.style }); });
  document.getElementById('numbers-label').addEventListener('click', function () { numbersSwitch.click(); });
  numberStyleSelect.addEventListener('change', function () { applyNumbers({ on: numberSettings.on, style: numberStyleSelect.value }); });
  applyNumbers(numberSettings);
  updateVideoFormats();
  probeH264();

  paletteSelect.addEventListener('change', function () { applyExport({ palette: paletteSelect.value }); });
  styleSelect.addEventListener('change', function () { applyExport({ style: styleSelect.value }); });
  colorHot.addEventListener('input', function () { applyExport({ hot: colorHot.value }); });
  colorLabel.addEventListener('input', function () { applyExport({ label: colorLabel.value }); });
  document.getElementById('colors-reset').addEventListener('click', function () { applyExport({ hot: null, label: null }); });
  transparentBox.addEventListener('change', function () { applyExport({ transparent: transparentBox.checked }); });
  skinBox.addEventListener('change', function () { applyExport({ skin: skinBox.checked }); renderEnvPanel(); });

  // ---------- Tab Môi trường: điều khiển ----------
  var envEls = {};
  ['azimuth', 'elevation', 'sun', 'ambient', 'shadows', 'soft', 'light-reset', 'skin-note', 'skin-on', 'mat-empty', 'mat-form', 'mat', 'color', 'color-note',
    'gloss', 'metal', 'clear', 'bump', 'bump-src', 'bump-pick', 'bump-name', 'bump-file', 'bump-size', 'bump-size-row', 'bump-note',
    'glow', 'glow-color', 'glow-color-row', 'glow-power', 'glow-power-row', 'mat-reset', 'save'].forEach(function (id) { envEls[id] = document.getElementById('env-' + id); });
  function envValue(id, text) { document.getElementById('env-' + id + '-value').textContent = text; }
  function percent(value) { return Math.round(value * 100) + ' %'; }

  // Danh sách vật liệu SketchUp của mô hình (theo tên, không trùng).
  function envMaterialList() {
    var seen = {};
    return ((view && view.skinSource) || []).filter(function (entry) {
      if (!entry.name || seen[entry.name]) return false;
      seen[entry.name] = true;
      return true;
    });
  }

  function hexOf(rgb) {
    return '#' + (rgb || [200, 200, 200]).map(function (v) { return ('0' + Math.round(v).toString(16)).slice(-2); }).join('');
  }

  function renderEnvPanel() {
    if (!envEls || !envEls.azimuth) return;
    envEls.azimuth.value = env.azimuth;
    envEls.elevation.value = env.elevation;
    envEls.sun.value = env.sun;
    envEls.ambient.value = env.ambient;
    envValue('azimuth', Math.round(env.azimuth) + '°');
    envValue('elevation', Math.round(env.elevation) + '°');
    envValue('sun', decimal(env.sun, 2));
    envValue('ambient', decimal(env.ambient, 2));
    envEls.shadows.setAttribute('aria-checked', String(env.shadows));
    envEls.soft.setAttribute('aria-checked', String(env.softShadows));
    envEls.soft.disabled = !env.shadows;
    envEls.save.disabled = !envDirty;
    var list = envMaterialList();
    envEls['skin-note'].hidden = list.length === 0 || exportSettings.skin;
    envEls['mat-empty'].hidden = list.length > 0;
    envEls['mat-form'].hidden = list.length === 0;
    if (list.length === 0) return;
    if (!list.some(function (entry) { return entry.name === envMaterialName; })) envMaterialName = list[0].name;
    if (envEls.mat.options.length !== list.length || list.some(function (entry, i) { return envEls.mat.options[i].value !== entry.name; })) {
      envEls.mat.textContent = '';
      list.forEach(function (entry) {
        var option = document.createElement('option');
        option.value = entry.name;
        option.textContent = entry.name;
        envEls.mat.append(option);
      });
    }
    var entry = list.filter(function (item) { return item.name === envMaterialName; })[0];
    var tweak = envMaterialOf(entry);
    envEls.mat.value = envMaterialName;
    envEls.mat.options[envEls.mat.selectedIndex].textContent = entry.name + (Object.keys(tweak).length ? ' (đã chỉnh)' : '');
    envEls.color.value = tweak.color || hexOf(entry.color);
    envEls['color-note'].textContent = entry.texture ? 'nhuộm ảnh' : '';
    var gloss = 1 - (tweak.roughness !== undefined ? tweak.roughness : 1);
    var metal = tweak.metalness !== undefined ? tweak.metalness : 0;
    var clear = 1 - (tweak.opacity !== undefined ? tweak.opacity : Math.max(0.05, entry.alpha));
    envEls.gloss.value = gloss;
    envEls.metal.value = metal;
    envEls.clear.value = clear;
    envValue('gloss', percent(gloss));
    envValue('metal', percent(metal));
    envValue('clear', percent(clear));
    var bump = tweak.bump || 0;
    envEls.bump.value = bump;
    envValue('bump', percent(bump));
    var source = tweak.bumpImage ? (tweak.bumpType || 'height') : 'texture';
    envEls['bump-src'].value = source;
    envEls['bump-pick'].parentNode.hidden = source === 'texture';
    envEls['bump-name'].textContent = tweak.bumpImage ? (envImages[tweak.bumpImage] ? 'đã có ảnh' : 'mất ảnh, chọn lại') : 'chưa chọn ảnh';
    envEls['bump-size-row'].hidden = source === 'texture' || !!entry.texture;
    if (document.activeElement !== envEls['bump-size']) envEls['bump-size'].value = Math.round(tweak.bumpSize || BUMP_SIZE_DEFAULT);
    var note = '';
    if (bump && source === 'texture' && !entry.texture) note = 'Vật liệu này không có ảnh texture: chọn ảnh Normal hoặc ảnh đen trắng để có bump.';
    else if (bump && exportSettings.style === 'flat') note = 'Kiểu vẽ Phẳng không hiện bump và phát sáng.';
    envEls['bump-note'].textContent = note;
    envEls['bump-note'].hidden = !note;
    var glow = !!tweak.emissive;
    envEls.glow.setAttribute('aria-checked', String(glow));
    envEls['glow-color-row'].hidden = !glow;
    envEls['glow-power-row'].hidden = !glow;
    envEls['glow-color'].value = tweak.emissive || tweak.color || hexOf(entry.color);
    var power = tweak.emissiveIntensity !== undefined ? tweak.emissiveIntensity : 1;
    envEls['glow-power'].value = power;
    envValue('glow-power', decimal(power, 1));
    envEls['mat-reset'].disabled = Object.keys(tweak).length === 0;
  }

  function setEnvLight(key, value) {
    env[key] = value;
    applyLights();
    envChanged();
  }
  ['azimuth', 'elevation', 'sun', 'ambient'].forEach(function (key) {
    envEls[key].addEventListener('input', function () { setEnvLight(key, Number(envEls[key].value)); });
  });
  envEls.shadows.addEventListener('click', function () { setEnvLight('shadows', !env.shadows); });
  envEls.soft.addEventListener('click', function () { setEnvLight('softShadows', !env.softShadows); });
  envEls['light-reset'].addEventListener('click', function () {
    ['azimuth', 'elevation', 'sun', 'ambient', 'shadows', 'softShadows'].forEach(function (key) { env[key] = ENV_DEFAULT[key]; });
    applyLights();
    envChanged();
  });
  envEls['skin-on'].addEventListener('click', function () {
    skinBox.checked = true;
    applyExport({ skin: true });
    renderEnvPanel();
  });
  envEls.mat.addEventListener('change', function () { envMaterialName = envEls.mat.value; renderEnvPanel(); });

  // Chỉnh thuộc tính của vật liệu đang chọn (giá trị null = bỏ chỉnh thuộc tính đó). key là tên hoặc một bảng {tên: giá trị}.
  function setEnvMaterial(key, value) {
    if (!envMaterialName) return;
    var row = Object.assign({}, env.materials[envMaterialName] || {});
    var patch = typeof key === 'object' ? key : {};
    if (typeof key !== 'object') patch[key] = value;
    Object.keys(patch).forEach(function (name) { if (patch[name] === null) delete row[name]; else row[name] = patch[name]; });
    if (Object.keys(row).length) env.materials[envMaterialName] = row; else delete env.materials[envMaterialName];
    rebuildSkins();
    envChanged();
  }
  envEls.color.addEventListener('input', function () { setEnvMaterial('color', envEls.color.value.toLowerCase()); });
  envEls.gloss.addEventListener('input', function () { setEnvMaterial('roughness', 1 - Number(envEls.gloss.value)); });
  envEls.metal.addEventListener('input', function () { setEnvMaterial('metalness', Number(envEls.metal.value)); });
  envEls.clear.addEventListener('input', function () { setEnvMaterial('opacity', Math.max(0.05, 1 - Number(envEls.clear.value))); });
  envEls.bump.addEventListener('input', function () {
    var value = Number(envEls.bump.value);
    setEnvMaterial('bump', Math.abs(value) < 1e-6 ? null : value);
  });
  envEls['bump-src'].addEventListener('change', function () {
    var source = envEls['bump-src'].value;
    if (source === 'texture') { setEnvMaterial({ bumpImage: null, bumpType: null, bumpSize: null }); return; }
    var tweak = env.materials[envMaterialName] || {};
    setEnvMaterial('bumpType', source);
    if (!tweak.bumpImage) envEls['bump-file'].click();
  });
  envEls['bump-pick'].addEventListener('click', function () { envEls['bump-file'].click(); });
  envEls['bump-file'].addEventListener('change', function () {
    var file = envEls['bump-file'].files && envEls['bump-file'].files[0];
    envEls['bump-file'].value = '';
    if (!file) return;
    var material = envMaterialName;
    readBumpImage(file, function (url) {
      if (!url) { setStatus('Không đọc được ảnh ' + file.name + '.', true); return; }
      var id = 'b' + Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36);
      envImages[id] = url;
      var tweak = env.materials[material] || {};
      var type = envEls['bump-src'].value;
      if (type === 'texture') type = /normal|nrm|_n\./i.test(file.name) ? 'normal' : 'height';
      envMaterialName = material;
      setEnvMaterial({ bumpImage: id, bumpType: type, bump: tweak.bump || 0.5 });
    });
  });
  envEls['bump-size'].addEventListener('change', function () {
    var text = envEls['bump-size'].value.trim();
    if (!/^\d+$/.test(text)) { renderEnvPanel(); return; }
    setEnvMaterial('bumpSize', clamp(Number(text), ENV_MATERIAL_LIMITS.bumpSize[0], ENV_MATERIAL_LIMITS.bumpSize[1]));
  });
  envEls.glow.addEventListener('click', function () {
    var tweak = env.materials[envMaterialName] || {};
    if (tweak.emissive) setEnvMaterial({ emissive: null, emissiveIntensity: null });
    else setEnvMaterial('emissive', envEls['glow-color'].value.toLowerCase());
  });
  envEls['glow-color'].addEventListener('input', function () { setEnvMaterial('emissive', envEls['glow-color'].value.toLowerCase()); });
  envEls['glow-power'].addEventListener('input', function () { setEnvMaterial('emissiveIntensity', Number(envEls['glow-power'].value)); });
  envEls['mat-reset'].addEventListener('click', function () {
    delete env.materials[envMaterialName];
    rebuildSkins();
    envChanged();
  });
  envEls.save.addEventListener('click', function () {
    if (!envDirty) return;
    send('save_env', { env: env, images: usedEnvImages() });
    envDirty = false;
    renderEnvPanel();
    reportUnsaved();
  });
  renderEnvPanel();
  qualitySelect.addEventListener('change', function () { applyExport({ quality: qualitySelect.value }); });
  guideModeSelect.addEventListener('change', function () { applyExport({ guide: { mode: guideModeSelect.value } }); });
  guideWeightSelect.addEventListener('change', function () { applyExport({ guide: { weight: guideWeightSelect.value } }); });
  guideDashSelect.addEventListener('change', function () { applyExport({ guide: { dash: guideDashSelect.value } }); });
  aspectSelect.addEventListener('change', changeFrameAspect);
  frameSwitch.addEventListener('click', function () { applyExport({ frame: !exportSettings.frame }); });
  document.getElementById('frame-switch-label').addEventListener('click', function () { frameSwitch.click(); });
  widthInput.addEventListener('change', function () { changeVideoSize('width'); });
  heightInput.addEventListener('change', function () { changeVideoSize('height'); });
  // Ô nhập giây (chấp nhận dấu phẩy hoặc dấu chấm); không phải số thì trả lại giá trị cũ.
  function bindSeconds(input, key) {
    input.addEventListener('change', function () {
      var text = input.value.trim().replace(',', '.');
      if (!/^\d+(\.\d+)?$/.test(text)) { syncExportControls(); return; }
      var patch = {};
      patch[key] = Number(text);
      applyExport({ timing: patch });
    });
  }
  bindSeconds(flyInput, 'fly');
  bindSeconds(gapInput, 'gap');
  bindSeconds(holdInput, 'hold');
  modeSelect.addEventListener('change', function () { applyExport({ timing: { mode: modeSelect.value } }); });
  arrowsSwitch.addEventListener('click', function () { applyExport({ arrows: !exportSettings.arrows }); });
  document.getElementById('arrows-label').addEventListener('click', function () { arrowsSwitch.click(); });
  fpsSelect.addEventListener('change', function () { applyExport({ custom: { fps: Number(fpsSelect.value) } }); });
  mbpsSelect.addEventListener('change', function () { applyExport({ custom: { mbps: Number(mbpsSelect.value) } }); });
  syncExportControls();
  applyAppearance();
  updateFrame();
  if (window.ResizeObserver) new ResizeObserver(updateFrame).observe(stage); // khung 3D đổi cỡ (mở mục Tùy chọn, đổi cỡ cửa sổ) thì khung xuất tính lại
  else window.addEventListener('resize', updateFrame);

  // Object và Thứ tự lắp là hai tab của MỘT bảng (kiểu D5): chỉ một tab hiện; tab đang chọn nhớ trong khóa fold.
  function setObjectTab(name, remember) {
    var steps = name === 'steps';
    treeWrap.hidden = steps;
    stepsWrap.hidden = !steps;
    tabTree.setAttribute('aria-selected', String(!steps));
    tabSteps.setAttribute('aria-selected', String(steps));
    if (!remember) return;
    var saved = savedPanels();
    saved.object_tab = name;
    try { window.localStorage.setItem(FOLD_KEY, JSON.stringify(saved)); } catch (e) { /* bỏ qua */ }
  }
  // Cột phải: hai tab Mẫu (thẻ kiểu animation) và Thuộc tính (bảng segment / shot); tab đang chọn nhớ trong khóa fold. Tách rời là mục gập riêng dưới hai tab.
  // Tab thứ ba Môi trường (ánh sáng, vật liệu), như tab Environment của D5.
  var rtabTemplate = document.getElementById('rtab-template');
  var rtabSettings = document.getElementById('rtab-settings');
  var rtabEnv = document.getElementById('rtab-env');
  function setRightTab(name, remember) {
    if (name !== 'template' && name !== 'env') name = 'settings';
    ['template', 'settings', 'env'].forEach(function (tab) {
      document.getElementById('rpane-' + tab).hidden = tab !== name;
      document.getElementById('rtab-' + tab).setAttribute('aria-selected', String(tab === name));
    });
    if (name === 'env') renderEnvPanel();
    if (!remember) return;
    var saved = savedPanels();
    saved.right_tab = name;
    try { window.localStorage.setItem(FOLD_KEY, JSON.stringify(saved)); } catch (e) { /* bỏ qua */ }
  }
  rtabTemplate.addEventListener('click', function () { setRightTab('template', true); });
  rtabSettings.addEventListener('click', function () { setRightTab('settings', true); });
  rtabEnv.addEventListener('click', function () { setRightTab('env', true); });
  tabTree.addEventListener('click', function () { setObjectTab('tree', true); });
  tabSteps.addEventListener('click', function () { setObjectTab('steps', true); });
  document.getElementById('tl-pick3d').addEventListener('click', function () { setSegPick(!segPick); });
  setObjectTab(savedPanels().object_tab === 'steps' ? 'steps' : 'tree', false);
  setRightTab(savedPanels().right_tab, false);
  setFreeCamera(savedPanels().free_camera === true, false);
  document.getElementById('tp-free').addEventListener('click', function () { setFreeCamera(!freeCamera, true); });
  // Mục gập Thời gian (bảng segment) và Tách rời: mở sẵn, nhớ trạng thái trong khóa fold.
  [['tl-time', 'seg_time'], ['explode-box', 'explode']].forEach(function (pair) {
    var box = document.getElementById(pair[0]);
    box.open = savedPanels()[pair[1]] !== false;
    box.addEventListener('toggle', function () {
      var saved = savedPanels();
      saved[pair[1]] = box.open;
      try { window.localStorage.setItem(FOLD_KEY, JSON.stringify(saved)); } catch (e) { /* bỏ qua */ }
    });
  });
  setPanelOpen('scenes', savedPanels().scenes !== false, false);
  setPanelOpen('tags', savedPanels().tags !== false, false);
  PANELS.tags.head.addEventListener('click', function () { setPanelOpen('tags', PANELS.tags.head.getAttribute('aria-expanded') !== 'true', true); });
  PANELS.scenes.head.addEventListener('click', function () { setPanelOpen('scenes', PANELS.scenes.head.getAttribute('aria-expanded') !== 'true', true); });
  // Tùy chọn xuất mở ra thì thẻ Xuất lớn lên (phủ lên trên), đóng thì thu về cỡ nhỏ trong dải timeline.
  (function () {
    var box = document.getElementById('options-box');
    var card = document.getElementById('export-card');
    box.addEventListener('toggle', function () { card.classList.toggle('opts-open', box.open); });
  }());
  setPanelOpen('export', savedPanels().export !== false, false); // Export nhỏ ở góc dưới bên phải: mở sẵn phần nút xuất, phần Tùy chọn gập trong đó
  PANELS.export.head.addEventListener('click', function () { setPanelOpen('export', PANELS.export.head.getAttribute('aria-expanded') !== 'true', true); });
  renderSteps();

  slider.addEventListener('input', function () {
    stopPlayback();
    updatePositions();
  });

  // ---- Hai chế độ của cửa sổ (như D5): Render chiếm cả cửa sổ (mặc định) và Sơ đồ lắp ráp (cây, timeline, xuất).
  // Phần Render nạp lười: anim/render_views.js, anim/render_quality.js, ui/render_camera.js rồi ui/render.js, chỉ khi
  // vào Render lần đầu. Ruby gửi model GLB qua
  // onRenderBegin / onRenderChunk / onRenderEnd (Dialog#send_render_model). Nhớ chế độ cho lần mở sau.
  var MODE_KEY = 'vgd.render.mode';
  var modeButtons = { render: document.getElementById('mode-render'), diagram: document.getElementById('mode-diagram') };
  var renderOn = false;
  var renderScriptLoading = false;
  var renderLive = { live: true, view: false }; // Ruby gửi (onRenderLive) trước cả khi render.js được nạp
  var renderViews = null; // danh sách góc nhìn Ruby gửi (onRenderViews) trước khi khung render dựng xong
  var IMAGE_CHUNK = 2000000; // ký tự mỗi lần gửi ảnh vật liệu lên Ruby
  var renderEnv = null; // môi trường Ruby gửi (onRenderEnv) trước khi khung render dựng xong
  var renderMaterials = null; // danh sách + thiết lập vật liệu Ruby gửi (onRenderMaterials) trước khi khung render dựng xong
  var RENDER_SCRIPTS = ['../anim/render_views.js', '../anim/render_quality.js', '../anim/render_materials.js', '../anim/render_env.js', '../anim/render_look.js', '../anim/render_lights.js', '../anim/render_output.js', '../anim/render_scatter.js', 'render_camera.js', 'render.js'];

  function setRenderMode(on) {
    var was = renderOn;
    if (renderOn !== on) send('render_mode', { on: on });
    renderOn = on;
    modeButtons.render.setAttribute('aria-pressed', on ? 'true' : 'false');
    modeButtons.diagram.setAttribute('aria-pressed', on ? 'false' : 'true');
    document.body.classList.toggle('mode-render', on);
    try { window.localStorage.setItem(MODE_KEY, on ? 'render' : 'diagram'); } catch (e) { /* trang không cho lưu: bỏ qua */ }
    if (!on) {
      if (window.VGDRender && window.VGDRender.mounted()) window.VGDRender.hide();
      // Khung sơ đồ vừa hiện lại sau khi bị ẩn: tính lại cỡ khung 3D, timeline, cột.
      if (was) window.dispatchEvent(new Event('resize'));
      return;
    }
    loadRender(function () { window.VGDRender.show(); });
  }

  function loadScript(src, done) {
    var script = document.createElement('script');
    script.src = src;
    script.onload = done;
    script.onerror = function () {
      renderScriptLoading = false;
      setRenderMode(false);
      setStatus('Không tải được phần Render (' + src + ').', true);
    };
    document.body.appendChild(script);
  }

  function loadRender(done) {
    if (window.VGDRender) {
      if (!window.VGDRender.mounted()) {
        window.VGDRender.mount(document.getElementById('render-app'), {
          request: function (full) { send('render_model', { full: full !== false }); },
          setLive: function (on) { send('render_live', { on: on }); },
          setViewSync: function (on) { send('render_view_sync', { on: on }); },
          requestViews: function () { send('render_views', {}); },
          saveViews: function (views) { send('render_views_save', { views: views }); },
          savePageAspect: function (data) { send('render_page_aspect', data); },
          savePageLook: function (data) { send('render_page_look', data); },
          saveSceneMode: function (mode) { send('render_scene_mode', { mode: mode }); },
          requestMaterials: function () { send('render_materials', {}); },
          saveMaterial: function (key, settings, seq) { send('render_material_save', { key: key, settings: settings, seq: seq }); },
          writebackMaterial: function (key, seq) { send('render_material_writeback', { key: key, seq: seq }); },
          librarySearch: function (data) { send('render_library_search', data); },
          libraryGet: function (data) { send('render_library_get', data); },
          requestEnv: function () { send('render_env', {}); },
          saveEnv: function (settings, seq) { send('render_env_save', { settings: settings, seq: seq }); },
          requestHdri: function (id) { send('render_env_hdri', { id: id }); },
          addLight: function (data) { send('render_light_add', data); },
          saveLight: function (pid, settings, seq) { send('render_light_save', { pid: pid, settings: settings, seq: seq }); },
          deleteLight: function (pid) { send('render_light_delete', { pid: pid }); },
          lightTool: function (type) { send('render_light_tool', { type: type }); },
          assetGet: function (data) { send('render_asset_get', data); },
          addAsset: function (data) { send('render_asset_add', data); },
          addScatter: function (settings) { send('render_scatter_add', { settings: settings }); },
          saveScatter: function (pid, settings, seq) { send('render_scatter_save', { pid: pid, settings: settings, seq: seq }); },
          deleteScatter: function (pid) { send('render_scatter_delete', { pid: pid }); },
          outBegin: function (data) { send('render_out_begin', data); },
          outPart: function (data) { send('render_out_part', data); },
          outEnd: function () { send('render_out_end', {}); },
          outCancel: function () { send('render_out_cancel', {}); },
          // Hàng chờ render: chọn nơi lưu lúc thêm việc.
          outPick: function (data) { send('render_out_pick', data); },
          // Chọn đối tượng SketchUp trong khung render: đọc thông tin, chọn trong SketchUp.
          objectInfo: function (data) { send('render_object_info', data); },
          objectSelect: function (data) { send('render_object_select', data); },
          // Hàng chờ render lưu trong model: đọc lúc mở, gửi mỗi lần đổi.
          requestQueue: function () { send('render_queue', {}); },
          // Nút Hủy trên màn chờ đọc model (từ 0.20.0-beta.50).
          cancel: function () { send('render_cancel', {}); },
          saveQueue: function (data) { send('render_queue_save', data); },
          requestFavorites: function () { send('render_favorites', {}); },
          saveFavorites: function (data) { send('render_favorites_save', data); },
          // Video của khung Render: các cách mã hóa H.264 máy này nhận (rỗng: không có WebCodecs) và ghép MP4.
          h264Attempts: function (s) { return frameEncoderAvailable() ? pickH264Attempts(s) : Promise.resolve([]); },
          muxMp4: muxMp4,
          // Máy không mã hóa được H.264 trong trình duyệt: dùng chung ffmpeg đi kèm của video Sơ đồ (mp4_export.rb).
          ffmpeg: function () { return ffmpegOk; },
          mp4Begin: function (data) { send('mp4_begin', Object.assign({ owner: 'render' }, data)); },
          mp4Frame: function (data) { send('mp4_frame', data); },
          mp4Encode: function () { send('mp4_encode'); },
          requestImages: function (ids) { send('render_images', { ids: ids }); },
          // Ảnh mới gửi lên từng đoạn (như GLB gửi xuống), trước lần lưu thiết lập dùng nó.
          uploadImage: function (id, url) {
            for (var i = 0; i < url.length; i += IMAGE_CHUNK) {
              send('render_image_part', { id: id, data: url.slice(i, i + IMAGE_CHUNK), done: i + IMAGE_CHUNK >= url.length });
            }
          }
        });
        window.VGDRender.onLive(renderLive);
        if (renderViews) window.VGDRender.onViews(renderViews);
        if (renderMaterials) window.VGDRender.onMaterials(renderMaterials);
        if (renderEnv) window.VGDRender.onEnv(renderEnv);
      }
      done();
      return;
    }
    if (renderScriptLoading) return;
    renderScriptLoading = true;
    (function next(i) {
      if (i < RENDER_SCRIPTS.length) {
        loadScript(RENDER_SCRIPTS[i], function () { next(i + 1); });
        return;
      }
      renderScriptLoading = false;
      if (renderOn) loadRender(done);
    })(0);
  }

  modeButtons.render.addEventListener('click', function () { setRenderMode(true); });
  modeButtons.diagram.addEventListener('click', function () { setRenderMode(false); });
  // Đang ở Render: phím tắt của sơ đồ (Space phát, Ctrl+Z timeline, W A S D của Fly...) nghe trên document không được
  // chạy. Phím từ phần tử trong khung Render dừng lại ở #render-app; phím từ chỗ khác chặn ở pha bắt trên window.
  // Điều hướng render (render_camera.js) nghe ở pha bắt trên window nên vẫn nhận mọi phím.
  var renderApp = document.getElementById('render-app');
  ['keydown', 'keyup'].forEach(function (type) {
    window.addEventListener(type, function (event) {
      if (renderOn && !renderApp.contains(event.target)) event.stopPropagation();
    }, true);
    renderApp.addEventListener(type, function (event) { event.stopPropagation(); });
  });
  ['Begin', 'Chunk', 'End', 'Progress', 'Cancelled'].forEach(function (name) {
    window.VGD['onRender' + name] = function (data) { if (window.VGDRender) window.VGDRender['on' + name](data); };
  });
  window.VGD.onRenderError = function (data) {
    if (window.VGDRender && window.VGDRender.mounted()) window.VGDRender.onError(data.message);
    else setStatus(data.message, true);
  };
  window.VGD.onRenderLive = function (state) {
    renderLive = { live: !!state.live, view: !!state.view };
    if (window.VGDRender) window.VGDRender.onLive(renderLive);
  };
  window.VGD.onRenderViews = function (data) {
    renderViews = { pages: data.pages, saved: data.saved, mode: data.mode }; // lời báo chỉ hiện một lần, không nhớ
    if (window.VGDRender && window.VGDRender.mounted()) window.VGDRender.onViews(data);
  };
  window.VGD.onRenderImage = function (data) { if (window.VGDRender) window.VGDRender.onImage(data); };
  window.VGD.onRenderLibrary = function (data) { if (window.VGDRender) window.VGDRender.onLibrary(data); };
  window.VGD.onRenderLibraryFile = function (data) { if (window.VGDRender) window.VGDRender.onLibraryFile(data); };
  window.VGD.onRenderMaterials = function (data) {
    renderMaterials = { materials: data.materials, settings: data.settings, images: data.images }; // lỗi và số thứ tự chỉ dùng một lần
    if (window.VGDRender) window.VGDRender.onMaterials(data);
  };
  window.VGD.onRenderEnv = function (data) {
    renderEnv = { settings: data.settings, geo: data.geo, sketchup: data.sketchup };
    if (window.VGDRender) window.VGDRender.onEnv(data);
  };
  window.VGD.onRenderEnvHdri = function (data) { if (window.VGDRender) window.VGDRender.onEnvHdri(data); };
  window.VGD.onRenderLightResult = function (data) { if (window.VGDRender) window.VGDRender.onLightResult(data); };
  window.VGD.onRenderAsset = function (data) { if (window.VGDRender) window.VGDRender.onAsset(data); };
  window.VGD.onRenderAssetResult = function (data) { if (window.VGDRender) window.VGDRender.onAssetResult(data); };
  window.VGD.onRenderScatterResult = function (data) { if (window.VGDRender) window.VGDRender.onScatterResult(data); };
  window.VGD.onRenderScatterSaved = function (data) { if (window.VGDRender) window.VGDRender.onScatterSaved(data); };
  window.VGD.onRenderLightSaved = function (data) { if (window.VGDRender) window.VGDRender.onLightSaved(data); };
  ['Out', 'OutAck', 'OutDone', 'OutFailed', 'Mp4Ready', 'Mp4Ack', 'Mp4Progress', 'Mp4Done', 'Mp4Failed', 'QueuePick', 'Queue', 'Object', 'Selection', 'Favorites', 'ModelSwitch'].forEach(function (name) {
    window.VGD['onRender' + name] = function (data) { if (window.VGDRender && window.VGDRender.mounted()) window.VGDRender['on' + name](data); };
  });

  window.VGD.onRenderCamera = function (cam) { if (window.VGDRender && window.VGDRender.mounted()) window.VGDRender.onCamera(cam); };
  // Nút Đồng bộ trên toolbar SketchUp khi cửa sổ đang đóng / đang ở sơ đồ: vào thẳng chế độ Render.
  window.VGD.onOpenRender = function () { setRenderMode(true); };
  window.VGD.__render = function () {
    return { loaded: !!window.VGDRender, on: renderOn, state: window.VGDRender && window.VGDRender.mounted() ? window.VGDRender.debug() : null };
  };

  VGDTheme.start({ key: 'vgd.render.theme', button: document.getElementById('theme') });
  send('ready');
  var savedMode = null;
  try { savedMode = window.localStorage.getItem(MODE_KEY); } catch (e) { /* trang không cho lưu: mặc định Render */ }
  if (savedMode === 'diagram') setRenderMode(false); else setRenderMode(true);
})();
