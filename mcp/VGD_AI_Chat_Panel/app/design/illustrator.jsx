// Illustrator: đọc, vẽ, sửa, xuất. Viết theo tài liệu Illustrator Scripting. Ra ngoài mọi số là mm, gốc ở góc dưới bên trái trang (artboard), y hướng lên.
var doc = null, page = null, named = {}, M = MM, fontsNow = null;

var KINDS = { PathItem: 'đường', CompoundPathItem: 'đường ghép', GroupItem: 'nhóm', TextFrame: 'chữ', PlacedItem: 'ảnh nối', RasterItem: 'ảnh', SymbolItem: 'symbol', MeshItem: 'mesh', PluginItem: 'hiệu ứng', GraphItem: 'biểu đồ', NonNativeItem: 'hình lạ', LegacyTextItem: 'chữ đời cũ' };

function pathOf(one) {
  try { return ((one.path !== undefined) && (String(one.path) !== '')) ? one.fullName.fsName : ''; } catch (e) { return ''; }
}

function filesNow() {
  var list = [], i, one;
  for (i = 0; i < app.documents.length; i++) {
    one = app.documents[i];
    list.push({ ten: one.name, duong_dan: pathOf(one), sach: one.saved === true, dang_dung: same(one, app.activeDocument) });
  }
  return list;
}

// Nhắm vào đúng file. which: { ten, duong_dan } lấy từ filesNow
function aim(which, number) {
  var i, one;
  doc = null;
  for (i = 0; i < app.documents.length; i++) {
    one = app.documents[i];
    if ((one.name === which.ten) && (pathOf(one) === which.duong_dan)) { doc = one; break; }
  }
  if (!doc) no('file ' + which.ten + ' vừa đóng.');
  if (!same(app.activeDocument, doc)) doc.activate();
  app.coordinateSystem = CoordinateSystem.DOCUMENTCOORDINATESYSTEM;
  // Khổ lớn (từ bản 2020) thì Illustrator ghi mọi số nhỏ đi 10 lần
  M = MM * (((typeof doc.scaleFactor === 'number') && (doc.scaleFactor > 0)) ? doc.scaleFactor : 1);
  toPage(number ? number - 1 : doc.artboards.getActiveArtboardIndex());
}

function toPage(index) {
  if ((index < 0) || (index >= doc.artboards.length)) no('file chỉ có ' + doc.artboards.length + ' trang.');
  var box = doc.artboards[index].artboardRect;
  page = { so: index + 1, trai: box[0], tren: box[1], phai: box[2], duoi: box[3] };
}

function at(x, y) { return [page.trai + x / M, page.duoi + y / M]; }

// Nhóm cắt khung thì tính theo khung cắt
function bounds(item) {
  var i, one;
  if ((item.typename === 'GroupItem') && item.clipped) {
    for (i = 0; i < item.pageItems.length; i++) {
      one = item.pageItems[i];
      if (((one.typename === 'PathItem') && one.clipping) || ((one.typename === 'CompoundPathItem') && one.pathItems.length && one.pathItems[0].clipping)) return one.geometricBounds;
    }
  }
  return item.geometricBounds;
}

// Khung của nét chữ thật. Khung Illustrator báo cho chữ là cả dòng, cao hơn nét chữ
function ink(item) {
  var copy, out = null, box;
  if (item.typename !== 'TextFrame') return bounds(item);
  copy = item.duplicate();
  try {
    out = copy.createOutline();
    box = out.geometricBounds;
    out.remove();
    return box;
  } catch (e) {
    try { copy.remove(); } catch (gone) { copy = null; }
    return item.geometricBounds;
  }
}

function mm(box) { return [(box[0] - page.trai) * M, (box[3] - page.duoi) * M, (box[2] - box[0]) * M, (box[1] - box[3]) * M]; }

function mark(item) {
  var box = item.geometricBounds, sum = item.typename.length, i;
  for (i = 0; i < 4; i++) sum = (sum * 31 + Math.round(box[i] * 10)) % 999983;
  return Math.abs(sum).toString(36);
}

function placeIn(list, one) {
  for (var i = 0; i < list.length; i++) { if (same(list[i], one)) return i; }
  return -1;
}

// Từ bản 2020 mỗi hình có mã riêng. Bản cũ hơn: đường đi tới hình, kèm dấu để biết hình đó đã đổi chưa
function idOf(item) {
  var parts = [], now = item, above;
  if (has(item, 'uuid')) return String(item.uuid);
  while (now.typename !== 'Document') {
    above = now.parent;
    parts.unshift((now.typename === 'Layer') ? ('L' + placeIn(above.layers, now)) : String(placeIn(above.pageItems, now)));
    now = above;
  }
  return parts.join('.') + '~' + mark(item);
}

function byPath(key) {
  var halves = key.split('~'), parts = halves[0].split('.'), now = doc, i;
  for (i = 0; i < parts.length; i++) {
    now = (parts[i].charAt(0) === 'L') ? now.layers[Number(parts[i].substring(1))] : now.pageItems[Number(parts[i])];
    if (!now) return null;
  }
  return (mark(now) === halves[1]) ? now : null;
}

// Gọi visit cho từng hình ở lớp, lớp con. deep: vào cả trong nhóm
function walk(holder, deep, visit) {
  var i;
  for (i = 0; i < holder.pageItems.length; i++) {
    visit(holder.pageItems[i]);
    if (deep && (holder.pageItems[i].typename === 'GroupItem')) walk(holder.pageItems[i], deep, visit);
  }
  if (holder.typename === 'Layer') {
    for (i = 0; i < holder.layers.length; i++) walk(holder.layers[i], deep, visit);
  }
}

function everything(deep, visit) {
  for (var i = 0; i < doc.layers.length; i++) walk(doc.layers[i], deep, visit);
}

function find(key) {
  var found = null, same = [];
  key = String(key);
  if (named.hasOwnProperty('_' + key)) return named['_' + key];
  if ((/^L.*~/).test(key)) {
    try { found = byPath(key); } catch (e) { found = null; }
    if (!found) no('hình ' + key + ' đã đổi chỗ hoặc đổi thứ tự. Đọc lại bằng illus_read.');
    return found;
  }
  try { found = doc.getPageItemFromUuid(key); } catch (none) { found = null; }
  if (found) return found;
  everything(true, function (item) { if (item.name === key) same.push(item); });
  if (same.length > 1) no('có ' + same.length + ' hình tên "' + key + '", dùng mã số.');
  if (!same.length) no('không có hình ' + key + '. Đọc lại bằng illus_read.');
  return same[0];
}

function shapesOf(one, least) {
  var list = [], i, item;
  for (i = 0; (one.hinh instanceof Array) && (i < one.hinh.length); i++) {
    item = find(one.hinh[i]);
    if (item.editable === false) no('hình ' + one.hinh[i] + ' đang khoá hoặc ẩn, hoặc lớp của nó khoá. Nhờ người dùng mở khoá.');
    list.push(item);
  }
  if (list.length < (least || 1)) no('cần hinh, ít nhất ' + (least || 1) + ' hình.');
  return list;
}

function each(one, work) {
  var list = shapesOf(one), said = [], i;
  for (i = 0; i < list.length; i++) work(list[i]);
  if (list.length > 6) return list.length + ' hình';
  for (i = 0; i < list.length; i++) said.push(spot(list[i]));
  return said.join('; ');
}

function spot(item) {
  var box = mm(ink(item));
  return idOf(item) + ': x ' + round(box[0]) + ' y ' + round(box[1]) + ' rộng ' + round(box[2]) + ' cao ' + round(box[3]);
}

function layerOf(name, make) {
  var layer = null, i;
  if (!name) layer = doc.activeLayer;
  for (i = 0; !layer && (i < doc.layers.length); i++) { if (doc.layers[i].name === name) layer = doc.layers[i]; }
  if (!layer && !make) no('không có lớp "' + name + '".');
  if (!layer) {
    layer = doc.layers.add();
    layer.name = name;
  }
  if (make && (layer.locked || !layer.visible)) no('lớp ' + layer.name + ' đang khoá hoặc ẩn. Ghi lop là lớp khác, hoặc nhờ người dùng mở khoá.');
  return layer;
}

// ---- màu, chữ

function colorOf(paint) {
  var made;
  if (paint.rgb) {
    made = new RGBColor();
    made.red = paint.rgb[0]; made.green = paint.rgb[1]; made.blue = paint.rgb[2];
    return made;
  }
  made = new CMYKColor();
  made.cyan = paint.cmyk[0]; made.magenta = paint.cmyk[1]; made.yellow = paint.cmyk[2]; made.black = paint.cmyk[3];
  return made;
}

function hex(n) { n = Math.round(n); return ((n < 16) ? '0' : '') + n.toString(16).toUpperCase(); }

function colorText(color) {
  if (!color) return '';
  if (color.typename === 'RGBColor') return '#' + hex(color.red) + hex(color.green) + hex(color.blue);
  if (color.typename === 'CMYKColor') return 'CMYK ' + [round(color.cyan), round(color.magenta), round(color.yellow), round(color.black)].join(',');
  if (color.typename === 'GrayColor') return 'xám ' + round(color.gray) + '%';
  if (color.typename === 'SpotColor') return 'màu pha ' + color.spot.name;
  return (color.typename === 'NoColor') ? '' : 'màu chuyển hoặc hoa văn';
}

// Các nét nằm trong một hình: đường, đường ghép, nhóm
function strokesIn(item, visit) {
  var i, list;
  if ((item.typename === 'PathItem') || (item.typename === 'TextFrame')) { visit(item); return; }
  if (item.typename === 'CompoundPathItem') list = item.pathItems;
  else if (item.typename === 'GroupItem') list = item.pageItems;
  else return;
  for (i = 0; i < list.length; i++) strokesIn(list[i], visit);
}

function look(item, one) {
  strokesIn(item, function (part) {
    var chars = (part.typename === 'TextFrame') ? part.textRange.characterAttributes : null;
    if (one.mau) {
      if (chars) chars.fillColor = one.mau.none ? new NoColor() : colorOf(one.mau);
      else if (one.mau.none) part.filled = false;
      else { part.filled = true; part.fillColor = colorOf(one.mau); }
    }
    if (one.vien) {
      if (chars) chars.strokeColor = one.vien.none ? new NoColor() : colorOf(one.vien);
      else if (one.vien.none) part.stroked = false;
      else { part.stroked = true; part.strokeColor = colorOf(one.vien); }
    }
    if (has(one, 'day_vien') && !(one.vien && one.vien.none)) {
      if (chars) chars.strokeWeight = num(one, 'day_vien', 0) / M;
      else if (part.stroked) part.strokeWidth = num(one, 'day_vien', 0) / M;
    }
  });
  if (has(one, 'trong_suot')) item.opacity = 100 - num(one, 'trong_suot');
}

// Hình mới: không theo màu đang chọn của người dùng. Không dặn chi thì nét đen 0,2 mm
function fresh(item, one) {
  strokesIn(item, function (part) {
    part.filled = false;
    part.stroked = !one.mau || !!one.mau.none || !!one.vien;
    if (part.stroked) {
      part.strokeColor = colorOf({ rgb: [0, 0, 0] });
      part.strokeWidth = 0.2 / M;
      part.strokeDashes = [];
    }
  });
  return item;
}

function made(item, one) {
  if (has(one, 'ten')) {
    item.name = one.ten;
    named['_' + one.ten] = item;
  }
  look(item, one);
  return spot(item);
}

function fonts() {
  var i, one;
  if (fontsNow) return fontsNow;
  fontsNow = [];
  for (i = 0; i < app.textFonts.length; i++) {
    one = app.textFonts[i];
    fontsNow.push({ name: one.name, family: one.family, style: one.style, real: one });
  }
  return fontsNow;
}

// Illustrator nhận cỡ chữ tối đa 1296 pt; lớn hơn thì kéo to cả chữ
var TOP = 1290;

function setText(one) {
  var layer = layerOf(one.lop, true), spotAt = at(num(one, 'x'), num(one, 'y')), font = null, size = 24 * MM / M, frame, chars, used;
  need(one, 'chu');
  if (has(one, 'font') || one.dam || one.nghieng) font = fontOf(fonts(), has(one, 'font') ? one.font : 'Myriad Pro', one.dam, one.nghieng, 'Illustrator').real;
  if (has(one, 'co_chu')) size = num(one, 'co_chu', 0) * MM / M;
  if (has(one, 'cao_hoa')) size = sizeFor(layer, font, num(one, 'cao_hoa', 0) / M);
  frame = layer.textFrames.pointText(spotAt);
  chars = frame.textRange.characterAttributes;
  used = font ? font.family : chars.textFont.family;
  frame.contents = wordsFor(one.chu, used);
  chars = frame.textRange.characterAttributes;
  if (font) chars.textFont = font;
  chars.size = Math.min(size, TOP);
  chars.fillColor = colorOf({ rgb: [0, 0, 0] });
  chars.strokeColor = new NoColor();
  frame.textRange.paragraphAttributes.justification = pick(one, 'canh', { left: Justification.LEFT, center: Justification.CENTER, right: Justification.RIGHT }, 'left');
  if (size > TOP) {
    frame.resize(size / TOP * 100, size / TOP * 100, true, true, true, true, size / TOP * 100);
    frame.translate(spotAt[0] - frame.anchor[0], spotAt[1] - frame.anchor[1]);
  }
  return made(frame, one);
}

// Đo chữ H để biết cỡ nào thì chữ hoa cao đúng chừng đó
function sizeFor(layer, font, high) {
  var probe = layer.textFrames.pointText([page.trai, page.duoi]), chars, box, tall;
  probe.contents = 'H';
  chars = probe.textRange.characterAttributes;
  if (font) chars.textFont = font;
  chars.size = 1000;
  box = ink(probe);
  probe.remove();
  tall = box[1] - box[3];
  if (!(tall > 0)) no('không đo được chiều cao chữ của font này, dùng co_chu.');
  return high / tall * 1000;
}

function rewrite(one) {
  return each(one, function (item) {
    var chars, old, font = null, family;
    if (item.typename !== 'TextFrame') no('hình ' + idOf(item) + ' không phải chữ.');
    chars = item.textRange.characterAttributes;
    old = chars.textFont.family;
    if (has(one, 'font') || (typeof one.dam === 'boolean') || (typeof one.nghieng === 'boolean')) font = fontOf(fonts(), has(one, 'font') ? one.font : old, one.dam, one.nghieng, 'Illustrator').real;
    family = font ? font.family : old;
    if (!has(one, 'chu') && (codeOf(family) !== codeOf(old))) no('font ' + old + ' và ' + family + ' khác bảng mã, ghi lại chữ vào chu.');
    if (has(one, 'chu')) item.contents = wordsFor(one.chu, family);
    chars = item.textRange.characterAttributes;
    if (font) chars.textFont = font;
    if (has(one, 'co_chu')) chars.size = num(one, 'co_chu', 0) * MM / M;
    look(item, one);
  });
}

// ---- vẽ

// lines: [{ dau: [x, y], doan: [[x, y] hoặc [x1, y1, x2, y2, x, y]], kin }]
function drawPath(layer, lines) {
  var holder = (lines.length > 1) ? layer.compoundPathItems.add() : layer, first = null, i, path;
  for (i = 0; i < lines.length; i++) {
    path = holder.pathItems.add();
    points(path, lines[i]);
    if (!first) first = path;
  }
  return (lines.length > 1) ? holder : first;
}

function points(path, line) {
  var list = [{ a: line.dau, l: line.dau, r: line.dau }], i, s, last, point;
  for (i = 0; i < line.doan.length; i++) {
    s = line.doan[i];
    last = list[list.length - 1];
    if (s.length === 2) list.push({ a: s, l: s, r: s });
    else {
      last.r = [s[0], s[1]];
      list.push({ a: [s[4], s[5]], l: [s[2], s[3]], r: [s[4], s[5]] });
    }
  }
  last = list[list.length - 1];
  if (line.kin && (list.length > 2) && (Math.abs(last.a[0] - list[0].a[0]) < 1e-6) && (Math.abs(last.a[1] - list[0].a[1]) < 1e-6)) {
    list[0].l = last.l;
    list.pop();
  }
  for (i = 0; i < list.length; i++) {
    point = path.pathPoints.add();
    point.anchor = at(list[i].a[0], list[i].a[1]);
    point.leftDirection = at(list[i].l[0], list[i].l[1]);
    point.rightDirection = at(list[i].r[0], list[i].r[1]);
    point.pointType = PointType.CORNER;
  }
  path.closed = line.kin === true;
}

function rectangle(one) {
  var spotAt = at(num(one, 'x'), num(one, 'y')), w = num(one, 'rong', 0) / M, h = num(one, 'cao', 0) / M, r = has(one, 'bo') ? num(one, 'bo') / M : 0, paths = layerOf(one.lop, true).pathItems;
  return (r > 0) ? paths.roundedRectangle(spotAt[1] + h, spotAt[0], w, h, r, r) : paths.rectangle(spotAt[1] + h, spotAt[0], w, h);
}

function ellipse(one) {
  var spotAt = at(num(one, 'x'), num(one, 'y')), w = num(one, 'rong', 0) / M, h = has(one, 'cao') ? num(one, 'cao', 0) / M : w;
  return layerOf(one.lop, true).pathItems.ellipse(spotAt[1] + h, spotAt[0], w, h);
}

function place(item, one) {
  var box = mm(ink(item)), w = box[2], h = box[3], wide = w, high = h, x, y;
  if (has(one, 'rong')) wide = num(one, 'rong', 0);
  if (has(one, 'cao')) high = num(one, 'cao', 0);
  if (has(one, 'rong') && !has(one, 'cao') && (w > 0)) high = h * wide / w;
  if (has(one, 'cao') && !has(one, 'rong') && (h > 0)) wide = w * high / h;
  if ((Math.abs(wide - w) > 1e-6) || (Math.abs(high - h) > 1e-6)) item.resize((w > 0) ? wide / w * 100 : 100, (h > 0) ? high / h * 100 : 100, true, true, true, true, 100);
  box = has(one, 'x') || has(one, 'y') || has(one, 'rong') || has(one, 'cao') ? mm(ink(item)) : box;
  x = has(one, 'x') ? num(one, 'x') - ((one.canh === 'center') ? box[2] / 2 : ((one.canh === 'right') ? box[2] : 0)) : null;
  y = has(one, 'y') ? num(one, 'y') : null;
  item.translate((x === null) ? 0 : (x - box[0]) / M, (y === null) ? 0 : (y - box[1]) / M);
}

function importFile(one) {
  var layer = layerOf(one.lop, true), file = new File(need(one, 'duong_dan')), item, name;
  if ((/\.(png|jpe?g|tiff?|bmp|psd|gif)$/i).test(one.duong_dan)) {
    item = layer.placedItems.add();
    item.file = file;
    name = 'vgd_' + Math.round(Math.random() * 1e9);
    item.name = name;
    // Nhúng vào file để gửi đi không mất ảnh. Nhúng xong thì đối tượng cũ không còn, tìm lại theo tên
    item.embed();
    item = null;
    walk(layer, false, function (other) { if (other.name === name) item = other; });
    if (!item) item = layer.pageItems[0];
    item.name = '';
  } else item = layer.groupItems.createFromFile(file);
  if (has(one, 'x') || has(one, 'y') || has(one, 'rong') || has(one, 'cao')) place(item, one);
  return item;
}

function group(list) {
  var box = list[0].layer.groupItems.add(), i, sorted = [];
  // Giữ đúng thứ tự trên dưới
  everything(true, function (item) { if (placeIn(list, item) >= 0) sorted.push(item); });
  if (sorted.length !== list.length) sorted = list;
  box.move(sorted[0], ElementPlacement.PLACEBEFORE);
  for (i = 0; i < sorted.length; i++) sorted[i].move(box, ElementPlacement.PLACEATEND);
  return box;
}

function ungroup(item) {
  var ids = [], list = [], i;
  if (item.typename !== 'GroupItem') no('hình ' + idOf(item) + ' không phải nhóm.');
  for (i = 0; i < item.pageItems.length; i++) list.push(item.pageItems[i]);
  for (i = 0; i < list.length; i++) list[i].move(item, ElementPlacement.PLACEBEFORE);
  item.remove();
  for (i = 0; i < list.length; i++) ids.push(idOf(list[i]));
  return ids;
}

function menu(name) {
  if (parseFloat(app.version) < 16) no('bản Illustrator này chưa có lệnh đó, cần từ bản CS6.');
  app.executeMenuCommand(name);
}

function choose(list) {
  doc.selection = null;
  for (var i = 0; i < list.length; i++) list[i].selected = true;
}

// Chạy Pathfinder hoặc hiệu ứng rồi mở ra thành đường thật. item là nhóm hoặc hình
function expanded(item) {
  var list, out;
  choose([item]);
  menu('expandStyle');
  list = doc.selection;
  if (!list || !list.length) return null;
  out = (list.length > 1) ? group(list) : list[0];
  while ((out.typename === 'GroupItem') && !out.clipped && (out.pageItems.length === 1)) {
    list = out.pageItems[0];
    list.move(out, ElementPlacement.PLACEBEFORE);
    out.remove();
    out = list;
  }
  doc.selection = null;
  if ((out.typename === 'GroupItem') && !out.pageItems.length) { out.remove(); return null; }
  return out;
}

function meets(a, b) {
  a = bounds(a); b = bounds(b);
  return (a[0] < b[2]) && (b[0] < a[2]) && (a[3] < b[1]) && (b[3] < a[1]);
}

// han: thành một hình. tru: hình đầu bị các hình sau cắt. giao: phần chung
function joined(one) {
  var list = shapesOf(one, 2), i, box, command = { han: 'Live Pathfinder Add', tru: 'Live Pathfinder Subtract', giao: 'Live Pathfinder Intersect' }[one.viec], out;
  for (i = 0; i < list.length; i++) {
    if (list[i].typename === 'TextFrame') no('chữ đem hàn, cắt là thành nét, không sửa chữ được nữa. Người dùng đồng ý thì thanh_net trước.');
    if (i && (one.viec !== 'han') && !meets(list[0], list[i])) no('các hình không chạm nhau nên không ra hình nào.');
  }
  // Pathfinder lấy hình dưới cùng làm gốc và màu của hình trên cùng
  for (i = 1; i < list.length; i++) list[i].move(list[0], ElementPlacement.PLACEBEFORE);
  box = group(list);
  choose([box]);
  menu(command);
  out = expanded(box);
  if (!out) no('các hình không chạm nhau nên không ra hình nào.');
  return out;
}

// Đường chạy quanh hình, cách ra chừng đó mm; số âm là vào trong. Hình gốc giữ nguyên, đường mới nằm dưới nó
function around(one) {
  var gap = num(one, 'cach'), list = shapesOf(one), said = [], i, copy, out;
  if (!gap) no('cach phải khác 0.');
  for (i = 0; i < list.length; i++) {
    if ((/^(PlacedItem|RasterItem)$/).test(list[i].typename)) no('hình ' + one.hinh[i] + ' là ảnh, không có đường viền để chạy quanh.');
    copy = list[i].duplicate(list[i], ElementPlacement.PLACEAFTER);
    if (copy.typename === 'TextFrame') copy = copy.createOutline();
    if (copy.typename === 'GroupItem') {
      choose([copy]);
      menu('Live Pathfinder Add');
      copy = expanded(copy);
    }
    copy.applyEffect('<LiveEffect name="Adobe Offset Path"><Dict data="R mlim 4 R ofst ' + (gap / M) + ' I jntp 0 "/></LiveEffect>');
    out = expanded(copy);
    if (!out) no('cách ' + gap + ' mm thì hình ' + one.hinh[i] + ' không còn đường nào.');
    if (gap > 0) out.move(list[i], ElementPlacement.PLACEAFTER);
    out.name = '';
    said.push(made(fresh(out, one), one));
  }
  return said.join('; ');
}

// Illustrator không có kích thước tự chạy trong các bản cũ, nên vẽ bằng nét và chữ, gom một nhóm
function dimension(one) {
  var x1 = num(one, 'x'), y1 = num(one, 'y'), x2 = num(one, 'x2'), y2 = num(one, 'y2');
  var kind = pick(one, 'gia_tri', { ngang: 0, doc: 1, xien: 2 }, 'ngang'), big = Math.max(page.phai - page.trai, page.tren - page.duoi) * M;
  var tall = has(one, 'cao_hoa') ? num(one, 'cao_hoa', 0) : big / 110, gap = has(one, 'cach') ? num(one, 'cach') : big / 30, side = (gap < 0) ? -1 : 1;
  var layer = layerOf(one.lop, true), paint = one.mau || { rgb: [0, 0, 0] }, dx, dy, nx, ny, a, b, span, box, text, frame, size, turn, middle;
  if (kind === 2) { span = Math.sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1)); dx = span ? (x2 - x1) / span : 1; dy = span ? (y2 - y1) / span : 0; nx = -dy; ny = dx; a = [x1 + nx * gap, y1 + ny * gap]; b = [x2 + nx * gap, y2 + ny * gap]; }
  if (kind === 0) { span = Math.abs(x2 - x1); dx = 1; dy = 0; nx = 0; ny = 1; a = [Math.min(x1, x2), ((gap < 0) ? Math.min(y1, y2) : Math.max(y1, y2)) + gap]; b = [Math.max(x1, x2), a[1]]; if (x1 > x2) { middle = y1; y1 = y2; y2 = middle; middle = x1; x1 = x2; x2 = middle; } }
  if (kind === 1) { span = Math.abs(y2 - y1); dx = 0; dy = 1; nx = 1; ny = 0; a = [((gap < 0) ? Math.min(x1, x2) : Math.max(x1, x2)) + gap, Math.min(y1, y2)]; b = [a[0], Math.max(y1, y2)]; if (y1 > y2) { middle = x1; x1 = x2; x2 = middle; middle = y1; y1 = y2; y2 = middle; } }
  if (!span) no('hai điểm trùng nhau, không có kích thước để ghi.');
  var beyond = tall * 0.5 * side, start = tall * 0.4 * side, tick = tall * 0.35;
  var lines = [
    { dau: [x1 + nx * start, y1 + ny * start], doan: [[a[0] + nx * beyond, a[1] + ny * beyond]], kin: false },
    { dau: [x2 + nx * start, y2 + ny * start], doan: [[b[0] + nx * beyond, b[1] + ny * beyond]], kin: false },
    { dau: a, doan: [b], kin: false },
    { dau: [a[0] - (dx + nx) * tick, a[1] - (dy + ny) * tick], doan: [[a[0] + (dx + nx) * tick, a[1] + (dy + ny) * tick]], kin: false },
    { dau: [b[0] - (dx + nx) * tick, b[1] - (dy + ny) * tick], doan: [[b[0] + (dx + nx) * tick, b[1] + (dy + ny) * tick]], kin: false }
  ];
  box = [drawPath(layer, lines)];
  strokesIn(box[0], function (part) { part.filled = false; part.stroked = true; part.strokeColor = colorOf(paint); part.strokeWidth = tall / 20 / M; });
  text = String(Math.round(span));
  size = sizeFor(layer, null, tall / M);
  frame = layer.textFrames.pointText([0, 0]);
  frame.contents = text;
  frame.textRange.characterAttributes.size = Math.min(size, TOP);
  frame.textRange.characterAttributes.fillColor = colorOf(paint);
  frame.textRange.characterAttributes.strokeColor = new NoColor();
  if (size > TOP) frame.resize(size / TOP * 100, size / TOP * 100, true, true, true, true, 100);
  // Chữ nằm trên đường kích thước, luôn đọc được từ dưới lên hoặc từ trái sang
  turn = Math.atan2(dy, dx) * 180 / Math.PI;
  if (turn > 90.001) turn -= 180;
  if (turn <= -90) turn += 180;
  if (Math.abs(turn) > 0.001) frame.rotate(turn);
  middle = [(a[0] + b[0]) / 2 - Math.sin(turn * Math.PI / 180) * tall, (a[1] + b[1]) / 2 + Math.cos(turn * Math.PI / 180) * tall];
  size = ink(frame);
  middle = at(middle[0], middle[1]);
  frame.translate(middle[0] - (size[0] + size[2]) / 2, middle[1] - (size[1] + size[3]) / 2);
  box.push(frame);
  box = group(box);
  box.name = has(one, 'ten') ? one.ten : ('dim ' + text);
  named['_' + box.name] = box;
  return idOf(box) + ': ghi ' + text;
}

function duplicate(one) {
  var times = has(one, 'so') ? Math.max(Math.round(num(one, 'so')), 1) : 1, list = shapesOf(one), said = [], i, n, copy, count = 0;
  if (times > 200) no('mỗi lần chép tối đa 200 bản.');
  for (i = 0; i < list.length; i++) {
    for (n = 1; n <= times; n++) {
      copy = list[i].duplicate(list[i], ElementPlacement.PLACEBEFORE);
      copy.translate((has(one, 'dx') ? num(one, 'dx') : 0) * n / M, (has(one, 'dy') ? num(one, 'dy') : 0) * n / M);
      count++;
      if (has(one, 'ten') && (list.length * times === 1)) { copy.name = one.ten; named['_' + one.ten] = copy; }
      if (count <= 12) said.push(spot(copy));
    }
  }
  return (count > 12) ? count + ' bản' : ('bản mới: ' + said.join('; '));
}

function newPage(one) {
  var i, box, right = page.phai, w = has(one, 'rong') ? num(one, 'rong', 0) / M : page.phai - page.trai, h = has(one, 'cao') ? num(one, 'cao', 0) / M : page.tren - page.duoi, made;
  for (i = 0; i < doc.artboards.length; i++) { box = doc.artboards[i].artboardRect; if (box[2] > right) right = box[2]; }
  right += Math.max(w, page.phai - page.trai) * 0.1;
  made = doc.artboards.add([right, page.duoi + h, right + w, page.duoi]);
  if (has(one, 'ten')) made.name = one.ten;
  doc.artboards.setActiveArtboardIndex(doc.artboards.length - 1);
  toPage(doc.artboards.length - 1);
  return 'đang làm ở trang ' + page.so;
}

var JOBS = {
  chu: setText,
  khung: function (one) { return made(fresh(rectangle(one), one), one); },
  elip: function (one) { return made(fresh(ellipse(one), one), one); },
  duong: function (one) { return made(fresh(drawPath(layerOf(one.lop, true), need(one, 'duong')), one), one); },
  nhap: function (one) { return made(importFile(one), one); },
  dim: dimension,
  sua_chu: rewrite,
  dat: function (one) { return each(one, function (item) { place(item, one); }); },
  doi: function (one) { return each(one, function (item) { item.translate((has(one, 'dx') ? num(one, 'dx') : 0) / M, (has(one, 'dy') ? num(one, 'dy') : 0) / M); }); },
  xoay: function (one) { return each(one, function (item) { item.rotate(num(one, 'goc')); }); },
  lat: function (one) {
    var way = pick(one, 'gia_tri', { ngang: [-100, 100], doc: [100, -100] });
    return each(one, function (item) { item.resize(way[0], way[1], true, true, true, true, 100); });
  },
  kieu: function (one) { return each(one, function (item) { look(item, one); }); },
  chep: duplicate,
  xoa: function (one) { var list = shapesOf(one), i; for (i = 0; i < list.length; i++) list[i].remove(); return 'xong'; },
  nhom: function (one) { return made(group(shapesOf(one, 2)), one); },
  bo_nhom: function (one) { var list = shapesOf(one), ids = [], i; for (i = 0; i < list.length; i++) ids = ids.concat(ungroup(list[i])); return 'các hình: ' + ids.join(', '); },
  han: function (one) { return made(joined(one), one); },
  tru: function (one) { return made(joined(one), one); },
  giao: function (one) { return made(joined(one), one); },
  vien_ngoai: around,
  thanh_net: function (one) {
    var list = shapesOf(one), said = [], i, out, name;
    for (i = 0; i < list.length; i++) {
      if (list[i].typename !== 'TextFrame') no('hình ' + one.hinh[i] + ' không phải chữ.');
      name = list[i].name;
      out = list[i].createOutline();
      out.name = name;
      if (name) named['_' + name] = out;
      said.push(spot(out));
    }
    return said.join('; ');
  },
  thu_tu: function (one) {
    var way = pick(one, 'gia_tri', { tren: ZOrderMethod.BRINGTOFRONT, duoi: ZOrderMethod.SENDTOBACK });
    return each(one, function (item) { item.zOrder(way); });
  },
  doi_ten: function (one) { need(one, 'ten'); var item = shapesOf(one)[0]; item.name = one.ten; named['_' + one.ten] = item; return idOf(item) + ': ' + one.ten; },
  doi_lop: function (one) { need(one, 'lop'); return each(one, function (item) { item.move(layerOf(one.lop, true), ElementPlacement.PLACEATBEGINNING); }); },
  trang_moi: newPage,
  kho_trang: function (one) {
    doc.artboards[page.so - 1].artboardRect = [page.trai, page.duoi + num(one, 'cao', 0) / M, page.trai + num(one, 'rong', 0) / M, page.duoi];
    toPage(page.so - 1);
    return 'trang ' + page.so + ': ' + round((page.phai - page.trai) * M) + ' x ' + round((page.tren - page.duoi) * M);
  }
};

// ---- xem

function row(item) {
  var box = mm(bounds(item)), it = { ma: idOf(item), loai: KINDS[item.typename] || item.typename, ten: item.name, khung: [round(box[0]), round(box[1]), round(box[2]), round(box[3])], lop: item.layer.name }, chars;
  if (item.typename === 'TextFrame') {
    it.chu = item.contents;
    try {
      chars = item.textRange.characterAttributes;
      it.font = chars.textFont.family;
      it.kieu = chars.textFont.style;
      it.co = round(chars.size * M / MM);
      it.mau = colorText(chars.fillColor);
      if (item.kind === TextType.POINTTEXT) it.chan = [round((item.anchor[0] - page.trai) * M), round((item.anchor[1] - page.duoi) * M)];
    } catch (e) { it.font = it.font || ''; }
  }
  if (item.typename === 'GroupItem') { it.con = item.pageItems.length; if (item.clipped) it.loai = 'nhóm cắt khung'; }
  if ((item.typename === 'PathItem') || ((item.typename === 'CompoundPathItem') && item.pathItems.length)) {
    chars = (item.typename === 'PathItem') ? item : item.pathItems[0];
    if (chars.filled) it.mau = colorText(chars.fillColor);
    if (chars.stroked) it.vien = colorText(chars.strokeColor) + ' ' + round(chars.strokeWidth * M);
  }
  if (item.locked) it.khoa = true;
  if (item.hidden) it.an = true;
  return it;
}

// Hình thuộc trang nào: chạm vào trang đó, hoặc không chạm trang nào
function onPage(item) {
  var a, b, i, box = bounds(item), hit = false;
  if (doc.artboards.length < 2) return true;
  for (i = 0; i < doc.artboards.length; i++) {
    a = doc.artboards[i].artboardRect;
    b = (box[0] < a[2]) && (a[0] < box[2]) && (box[3] < a[1]) && (a[3] < box[1]);
    if (b && (i === page.so - 1)) return true;
    hit = hit || b;
  }
  return !hit;
}

function read(want) {
  var list = [], i, shown = [], from = Math.max(want.tu || 1, 1), wanted = want.tim ? lower(want.tim) : null, layer;
  if (want.hinh && want.hinh.length) {
    for (i = 0; i < want.hinh.length; i++) list.push(find(want.hinh[i]));
    if ((list.length === 1) && (list[0].typename === 'GroupItem')) { for (i = 0; i < list[0].pageItems.length; i++) list.push(list[0].pageItems[i]); }
  } else {
    layer = want.lop ? layerOf(want.lop, false) : null;
    (layer ? function (deep, visit) { walk(layer, deep, visit); } : everything)(!!wanted, function (item) {
      if (!onPage(item)) return;
      if (wanted && (lower(item.name).indexOf(wanted) < 0) && !((item.typename === 'TextFrame') && fits(item.contents, want.tim_ma))) return;
      list.push(item);
    });
  }
  for (i = from - 1; (i < list.length) && (shown.length < 150); i++) shown.push(row(list[i]));
  return { trang: page.so, kho: [round((page.phai - page.trai) * M), round((page.tren - page.duoi) * M)], so_hinh: list.length, hinh: shown, tiep: (from - 1 + shown.length < list.length) ? from + shown.length : null };
}

// Chữ cần tìm có thể đang ghi bằng mã VNI, TCVN3
function fits(text, codes) {
  var key;
  text = lower(text).replace(/[\r\n\x03]/g, ' ');
  for (key in codes) { if (codes.hasOwnProperty(key) && codes[key] && (text.indexOf(lower(codes[key])) >= 0)) return true; }
  return false;
}

function info(want) {
  var pages = [], layers = [], chosen = [], i, box, one;
  for (i = 0; (i < doc.artboards.length) && (i < 30); i++) {
    box = doc.artboards[i].artboardRect;
    pages.push((i + 1) + ' ' + doc.artboards[i].name + ': ' + round((box[2] - box[0]) * M) + ' x ' + round((box[1] - box[3]) * M));
  }
  for (i = 0; i < doc.layers.length; i++) {
    one = doc.layers[i];
    layers.push(one.name + ': ' + one.pageItems.length + ' hình' + (one.layers.length ? ', ' + one.layers.length + ' lớp con' : '') + (one.locked ? ', khoá' : '') + (one.visible ? '' : ', ẩn'));
  }
  if (doc.selection && doc.selection.length && doc.selection[0] && doc.selection[0].geometricBounds) { for (i = 0; (i < doc.selection.length) && (i < 20); i++) chosen.push(row(doc.selection[i])); }
  return { ban: 'Illustrator ' + app.version, trang_dang_xem: page.so, trang: pages, he_mau: (doc.documentColorSpace === DocumentColorSpace.CMYK) ? 'CMYK' : 'RGB', lop: layers, dang_chon: chosen, font: want.font ? fontList(fonts(), want.font) : undefined };
}

function pngOptions(scale) {
  var how = new ExportOptionsPNG24();
  how.antiAliasing = true;
  how.transparency = false;
  how.artBoardClipping = true;
  how.horizontalScale = how.verticalScale = Math.min(Math.max(scale, 1), 776);
  return how;
}

// Xem cả trang: xuất PNG theo trang. Xem gần: dời tạm khung trang quanh hình rồi trả lại, vì chụp theo vùng (imageCapture) không thu nhỏ được dưới 72 dpi
function view(want) {
  var board = doc.artboards[page.so - 1], before = doc.artboards.getActiveArtboardIndex(), old = board.artboardRect, clean = doc.saved, box = old, i, one, spare, list = [];
  for (i = 0; want.hinh && (i < want.hinh.length); i++) list.push(find(want.hinh[i]));
  if (list.length) {
    box = [Infinity, -Infinity, -Infinity, Infinity];
    for (i = 0; i < list.length; i++) {
      one = bounds(list[i]);
      box = [Math.min(box[0], one[0]), Math.max(box[1], one[1]), Math.max(box[2], one[2]), Math.min(box[3], one[3])];
    }
    spare = Math.max(box[2] - box[0], box[1] - box[3], 1) * 0.05;
    box = [box[0] - spare, box[1] + spare, box[2] + spare, box[3] - spare];
  }
  try {
    doc.artboards.setActiveArtboardIndex(page.so - 1);
    if (list.length) board.artboardRect = box;
    doc.exportFile(new File(want.tep), ExportType.PNG24, pngOptions(1400 / Math.max(box[2] - box[0], box[1] - box[3]) * 100));
  } finally {
    if (list.length) board.artboardRect = old;
    doc.artboards.setActiveArtboardIndex(before);
    if (clean) doc.saved = true;
  }
  return true;
}

// ---- lưu, xuất

function outlineAll(one) {
  var i;
  everything(true, function (item) { item.locked = false; });
  for (i = one.textFrames.length - 1; i >= 0; i--) {
    if (one.textFrames[i].hidden) one.textFrames[i].remove();
    else one.textFrames[i].createOutline();
  }
}

// Lưu ra PDF, EPS thì cửa sổ nhảy qua file mới, nên làm trên một bản chép rồi đóng nó
function onCopy(want, work) {
  var original = doc, path = pathOf(doc), copy, opened = null;
  if (!path || !doc.saved) no('file đang mở có phần chưa lưu. Xuất kiểu này phải lấy từ file đã lưu: hỏi người dùng có lưu file (app_save) rồi xuất không.');
  copy = new File(want.thu_muc + '/ban_chep' + path.substring(path.lastIndexOf('.')));
  if (!new File(path).copy(copy)) no('không chép được file ra chỗ tạm.');
  try {
    opened = app.open(copy);
    doc = opened;
    toPage(page.so - 1);
    if (want.thanh_net) {
      everything(true, function (item) { if (item.layer.locked) item.layer.locked = false; });
      outlineAll(doc);
    }
    return work();
  } finally {
    // Chỉ đóng bản chép, không bao giờ đóng file của người dùng
    if (opened) opened.close(SaveOptions.DONOTSAVECHANGES);
    doc = original;
    doc.activate();
  }
}

function output(want) {
  var target = want.thu_muc + '/tep' + want.duoi, how, before, only = want.trang ? String(want.trang) : '';
  if (want.duoi === '.pdf') {
    return onCopy(want, function () {
      how = new PDFSaveOptions();
      how.preserveEditability = false;
      how.viewAfterSaving = false;
      if (only) how.artboardRange = only;
      doc.saveAs(new File(target), how);
      return { trang: only ? page.so : 'cả ' + doc.artboards.length + ' trang' };
    });
  }
  if (want.duoi === '.eps') {
    return onCopy(want, function () {
      how = new EPSSaveOptions();
      how.saveMultipleArtboards = true;
      how.artboardRange = String(page.so);
      doc.saveAs(new File(target), how);
      return { trang: page.so };
    });
  }
  if (want.duoi === '.ai') {
    return onCopy(want, function () { doc.saveAs(new File(target), aiOptions(want)); return {}; });
  }
  if (want.thanh_net && !(/^\.(dxf|png|jpe?g)$/).test(want.duoi)) return onCopy(want, function () { return exported(want, target); });
  return exported(want, target);
}

function exported(want, target) {
  var before = doc.artboards.getActiveArtboardIndex(), how, scale, wide = page.phai - page.trai, high = page.tren - page.duoi, dpi;
  doc.artboards.setActiveArtboardIndex(page.so - 1);
  try {
    if (want.duoi === '.svg') {
      how = new ExportOptionsSVG();
      how.fontType = SVGFontType.SVGFONT;
      how.fontSubsetting = SVGFontSubsetting.None;
      how.embedRasterImages = true;
      how.saveMultipleArtboards = true;
      how.artboardRange = String(page.so);
      doc.exportFile(new File(target), ExportType.SVG, how);
      return { trang: page.so };
    }
    if (want.duoi === '.dxf') {
      how = new ExportOptionsAutoCAD();
      how.exportFileFormat = AutoCADExportFileFormat.DXF;
      how.unit = AutoCADUnit.Millimeters;
      if (M > MM * 1.01) how.unitScaleRatio = M / MM * 100;
      how.convertTextToOutlines = want.thanh_net === true;
      doc.exportFile(new File(target), ExportType.AUTOCAD, how);
      return { trang: 'mọi trang', nhac: 'đo thử một cạnh trong file DXF trước khi đưa đi cắt' };
    }
    dpi = want.dpi || 150;
    scale = Math.min(dpi / 72 * (M / MM) * 100, 776, 10000 / Math.max(wide, high) * 100);
    if (want.duoi === '.png') doc.exportFile(new File(target), ExportType.PNG24, pngOptions(scale));
    else {
      how = new ExportOptionsJPEG();
      how.qualitySetting = 90;
      how.antiAliasing = true;
      how.artBoardClipping = true;
      how.horizontalScale = how.verticalScale = scale;
      doc.exportFile(new File(target), ExportType.JPEG, how);
    }
    return { trang: page.so, diem_anh: Math.round(wide * scale / 100) + ' x ' + Math.round(high * scale / 100), dpi: Math.round(scale * 72 / 100 / (M / MM)), anh: true };
  } finally {
    doc.artboards.setActiveArtboardIndex(before);
  }
}

function aiOptions(want) {
  var how = new IllustratorSaveOptions(), version;
  how.pdfCompatible = true;
  if (want.doi_cu) {
    version = Compatibility['ILLUSTRATOR' + Math.round(want.doi_cu)];
    if (version === undefined) no('bản Illustrator này không lưu được cho bản ' + want.doi_cu + '. Hay dùng: 17 (CC), 16 (CS6), 15 (CS5), 13 (CS3), 11 (CS), 8.');
    how.compatibility = version;
  }
  return how;
}

var CALLS = {
  files: filesNow,
  info: info,
  read: read,
  view: view,
  output: output,
  open: function (want) { app.open(new File(want.duong_dan)); return filesNow(); },
  create: function () { app.documents.add(DocumentColorSpace.CMYK, 210 / MM, 297 / MM); return filesNow(); },
  save: function () { doc.save(); return true; },
  save_as: function (want) { doc.saveAs(new File(want.duong_dan), aiOptions(want)); return filesNow(); },
  edit: function (want) {
    var done = [], wrong;
    if (doc.artboards.getActiveArtboardIndex() !== page.so - 1) doc.artboards.setActiveArtboardIndex(page.so - 1);
    wrong = steps(want.cac_viec, JOBS, done);
    try { doc.selection = null; } catch (e) { wrong = wrong || null; }
    return { ket_qua: done, hong: wrong };
  }
};

function main(name, want, which) {
  return answer(function () {
    var before = app.userInteractionLevel;
    app.userInteractionLevel = UserInteractionLevel.DONTDISPLAYALERTS;
    try {
      if (which) aim(which, want.trang);
      return CALLS[name](want);
    } finally {
      app.userInteractionLevel = before;
    }
  });
}
