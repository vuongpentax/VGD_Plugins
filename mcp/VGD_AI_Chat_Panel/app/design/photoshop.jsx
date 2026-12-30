// Photoshop: xem lớp, thêm, sửa, chỉnh màu, xuất ảnh. Viết theo tài liệu Photoshop Scripting. Mọi số là điểm ảnh, gốc ở góc trên bên trái ảnh, y hướng xuống.
var doc = null, named = {}, fontsNow = null, editList = null, editDone = [], editWrong = null;

function cT(text) { return charIDToTypeID(text); }

function sT(text) { return stringIDToTypeID(text); }

function px(value) { return (typeof value === 'number') ? value : value.as('px'); }

function pathOf(one) { try { return one.fullName.fsName; } catch (e) { return ''; } }

function filesNow() {
  var list = [], i, one;
  for (i = 0; i < app.documents.length; i++) {
    one = app.documents[i];
    list.push({ ten: one.name, duong_dan: pathOf(one), sach: one.saved === true, dang_dung: same(one, app.activeDocument) });
  }
  return list;
}

function aim(which) {
  var i, one;
  doc = null;
  for (i = 0; i < app.documents.length; i++) {
    one = app.documents[i];
    if ((one.name === which.ten) && (pathOf(one) === which.duong_dan)) { doc = one; break; }
  }
  if (!doc) no('file ' + which.ten + ' vừa đóng.');
  if (!same(app.activeDocument, doc)) app.activeDocument = doc;
}

function walk(holder, visit, level) {
  for (var i = 0; i < holder.layers.length; i++) {
    visit(holder.layers[i], level);
    if (holder.layers[i].typename === 'LayerSet') walk(holder.layers[i], visit, level + 1);
  }
}

function find(key) {
  var same = [], byId = null;
  key = String(key);
  if (named.hasOwnProperty('_' + key)) return named['_' + key];
  walk(doc, function (layer) {
    if (String(layer.id) === key) byId = layer;
    if (layer.name === key) same.push(layer);
  }, 0);
  if (byId) return byId;
  if (same.length > 1) no('có ' + same.length + ' lớp tên "' + key + '", dùng mã số.');
  if (!same.length) no('không có lớp ' + key + '. Đọc lại bằng ps_read.');
  return same[0];
}

function layersOf(one, least) {
  var list = [], i, layer;
  for (i = 0; (one.lop instanceof Array) && (i < one.lop.length); i++) {
    layer = find(one.lop[i]);
    if (layer.allLocked && !isBack(layer)) no('lớp ' + layer.name + ' đang khoá. Nhờ người dùng mở khoá.');
    list.push(layer);
  }
  if (list.length < (least || 1)) no('cần lop, ít nhất ' + (least || 1) + ' lớp.');
  return list;
}

function isBack(layer) { return (layer.typename === 'ArtLayer') && layer.isBackgroundLayer; }

// Lớp nền (Background) không dời, không xoá được
function loose(layer) {
  if (isBack(layer)) no('lớp ' + layer.name + ' là lớp nền khoá. Dùng chep để có bản sửa được, lớp nền giữ nguyên.');
  return layer;
}

function each(one, work) {
  var list = layersOf(one), said = [], i;
  for (i = 0; i < list.length; i++) work(loose(list[i]));
  if (list.length > 6) return list.length + ' lớp';
  for (i = 0; i < list.length; i++) said.push(spot(list[i]));
  return said.join('; ');
}

function boxOf(layer) {
  var b = layer.bounds;
  return [px(b[0]), px(b[1]), px(b[2]) - px(b[0]), px(b[3]) - px(b[1])];
}

function spot(layer) {
  var box = boxOf(layer);
  return layer.id + ' "' + layer.name + '": x ' + round(box[0]) + ' y ' + round(box[1]) + ' rộng ' + round(box[2]) + ' cao ' + round(box[3]);
}

var BLENDS = { thuong: 'NORMAL', nhan: 'MULTIPLY', sang: 'SCREEN', phu: 'OVERLAY', diu: 'SOFTLIGHT', manh: 'HARDLIGHT', toi_hon: 'DARKEN', sang_hon: 'LIGHTEN', mau: 'COLORBLEND', do_sang: 'LUMINOSITY', bao_hoa: 'SATURATION' };

function look(layer, one) {
  if (has(one, 'do_mo')) layer.opacity = Math.max(0, Math.min(100, num(one, 'do_mo')));
  if (has(one, 'hoa_tron')) layer.blendMode = BlendMode[pick(one, 'hoa_tron', BLENDS)];
  if (typeof one.hien === 'boolean') layer.visible = one.hien;
}

function made(layer, one) {
  if (has(one, 'ten')) {
    layer.name = one.ten;
    named['_' + one.ten] = layer;
  }
  look(layer, one);
  return spot(layer);
}

function solid(paint) {
  var color = new SolidColor();
  if (paint.rgb) { color.rgb.red = paint.rgb[0]; color.rgb.green = paint.rgb[1]; color.rgb.blue = paint.rgb[2]; }
  else { color.cmyk.cyan = paint.cmyk[0]; color.cmyk.magenta = paint.cmyk[1]; color.cmyk.yellow = paint.cmyk[2]; color.cmyk.black = paint.cmyk[3]; }
  return color;
}

function paintOf(one, fallback) {
  if (one.mau && one.mau.none) no('mau phải là một màu.');
  return solid(one.mau || { rgb: fallback });
}

function fonts() {
  var i, one;
  if (fontsNow) return fontsNow;
  fontsNow = [];
  for (i = 0; i < app.fonts.length; i++) {
    one = app.fonts[i];
    fontsNow.push({ name: one.postScriptName, family: one.family, style: one.style });
  }
  return fontsNow;
}

function familyOf(postscript) {
  var list = fonts(), i;
  for (i = 0; i < list.length; i++) { if (list[i].name === postscript) return list[i]; }
  return { name: postscript, family: postscript, style: '' };
}

function setText(one) {
  var layer = doc.artLayers.add(), text, font, size, x = num(one, 'x'), y = num(one, 'y'), tall;
  try {
    need(one, 'chu');
    font = fontOf(fonts(), has(one, 'font') ? one.font : 'Arial', one.dam, one.nghieng, 'Photoshop');
    layer.kind = LayerKind.TEXT;
    text = layer.textItem;
    text.kind = TextType.POINTTEXT;
    text.font = font.name;
    text.color = paintOf(one, [0, 0, 0]);
    size = has(one, 'co_chu') ? num(one, 'co_chu', 0) : 48;
    if (has(one, 'cao_hoa')) {
      text.contents = 'H';
      text.size = new UnitValue(200, 'px');
      tall = boxOf(layer)[3];
      if (!(tall > 0)) no('không đo được chiều cao chữ của font này, dùng co_chu.');
      size = num(one, 'cao_hoa', 0) / tall * 200;
    }
    text.size = new UnitValue(size, 'px');
    text.contents = wordsFor(one.chu, font.family);
    text.justification = pick(one, 'canh', { left: Justification.LEFT, center: Justification.CENTER, right: Justification.RIGHT }, 'left');
    text.position = [new UnitValue(x, 'px'), new UnitValue(y, 'px')];
  } catch (e) {
    layer.remove();
    throw e;
  }
  return made(layer, one);
}

function rewrite(one) {
  return each(one, function (layer) {
    var text, old, font = null, family;
    if (layer.kind !== LayerKind.TEXT) no('lớp ' + layer.name + ' không phải chữ.');
    text = layer.textItem;
    old = familyOf(text.font);
    if (has(one, 'font') || (typeof one.dam === 'boolean') || (typeof one.nghieng === 'boolean')) font = fontOf(fonts(), has(one, 'font') ? one.font : old.family, one.dam, one.nghieng, 'Photoshop');
    family = font ? font.family : old.family;
    if (!has(one, 'chu') && (codeOf(family) !== codeOf(old.family))) no('font ' + old.family + ' và ' + family + ' khác bảng mã, ghi lại chữ vào chu.');
    if (has(one, 'chu')) text.contents = wordsFor(one.chu, family);
    if (font) text.font = font.name;
    if (has(one, 'co_chu')) text.size = new UnitValue(num(one, 'co_chu', 0), 'px');
    if (one.mau) text.color = paintOf(one);
    look(layer, one);
  });
}

// Lớp hình tô màu, sửa lại được trong Photoshop
function shape(one, kind) {
  var make = new ActionDescriptor(), target = new ActionReference(), layer = new ActionDescriptor(), fill = new ActionDescriptor(), color = new ActionDescriptor(), box = new ActionDescriptor(), paint = paintOf(one, [0, 0, 0]).rgb;
  var x = num(one, 'x'), y = num(one, 'y'), w = num(one, 'rong', 0), h = has(one, 'cao') ? num(one, 'cao', 0) : w, unit = cT('#Pxl'), corners = ['topRight', 'topLeft', 'bottomLeft', 'bottomRight'], i;
  target.putClass(sT('contentLayer'));
  make.putReference(cT('null'), target);
  color.putDouble(cT('Rd  '), paint.red);
  color.putDouble(cT('Grn '), paint.green);
  color.putDouble(cT('Bl  '), paint.blue);
  fill.putObject(cT('Clr '), cT('RGBC'), color);
  layer.putObject(cT('Type'), sT('solidColorLayer'), fill);
  box.putUnitDouble(cT('Top '), unit, y);
  box.putUnitDouble(cT('Left'), unit, x);
  box.putUnitDouble(cT('Btom'), unit, y + h);
  box.putUnitDouble(cT('Rght'), unit, x + w);
  if (has(one, 'bo') && (one.bo > 0) && (kind === 'Rctn')) {
    box.putInteger(sT('unitValueQuadVersion'), 1);
    for (i = 0; i < 4; i++) box.putUnitDouble(sT(corners[i]), unit, num(one, 'bo'));
  }
  layer.putObject(cT('Shp '), cT(kind), box);
  make.putObject(cT('Usng'), sT('contentLayer'), layer);
  executeAction(cT('Mk  '), make, DialogModes.NO);
  return made(doc.activeLayer, one);
}

// Đặt file ảnh vào thành smart object, phóng to thu nhỏ không vỡ thêm
function placeFile(one) {
  var how = new ActionDescriptor();
  how.putPath(cT('null'), new File(need(one, 'duong_dan')));
  how.putEnumerated(cT('FTcs'), cT('QCSt'), cT('Qcsa'));
  executeAction(cT('Plc '), how, DialogModes.NO);
  if (has(one, 'x') || has(one, 'y') || has(one, 'rong') || has(one, 'cao')) place(doc.activeLayer, one);
  return made(doc.activeLayer, one);
}

function place(layer, one) {
  var box = boxOf(layer), w = box[2], h = box[3], wide = w, high = h;
  if (has(one, 'rong')) wide = num(one, 'rong', 0);
  if (has(one, 'cao')) high = num(one, 'cao', 0);
  if (has(one, 'rong') && !has(one, 'cao') && (w > 0)) high = h * wide / w;
  if (has(one, 'cao') && !has(one, 'rong') && (h > 0)) wide = w * high / h;
  if ((w > 0) && (h > 0) && ((Math.abs(wide - w) > 0.5) || (Math.abs(high - h) > 0.5))) layer.resize(wide / w * 100, high / h * 100, AnchorPosition.TOPLEFT);
  box = boxOf(layer);
  move(layer, has(one, 'x') ? num(one, 'x') - box[0] : 0, has(one, 'y') ? num(one, 'y') - box[1] : 0);
}

function move(layer, dx, dy) {
  if (dx || dy) layer.translate(new UnitValue(dx, 'px'), new UnitValue(dy, 'px'));
}

function topLayer() { return doc.layers[0]; }

// Lớp chỉnh màu, sửa hay bỏ lúc nào cũng được. Có lop thì chỉ ăn vào lớp đó, không thì cả ảnh
function adjust(one) {
  var said = [], under = has(one, 'lop') ? layersOf(one)[0] : null, value, list, part, ref;
  function add(name, type, settings) {
    var make = new ActionDescriptor(), target = new ActionReference(), layer = new ActionDescriptor(), made;
    doc.activeLayer = under || topLayer();
    target.putClass(sT('adjustmentLayer'));
    make.putReference(cT('null'), target);
    layer.putObject(cT('Type'), type, settings);
    make.putObject(cT('Usng'), sT('adjustmentLayer'), layer);
    executeAction(cT('Mk  '), make, DialogModes.NO);
    made = doc.activeLayer;
    if (under) made.grouped = true;
    else if (!same(made, topLayer())) made.move(topLayer(), ElementPlacement.PLACEBEFORE);
    made.name = has(one, 'ten') ? one.ten : name;
    look(made, one);
    said.push(made.id + ' "' + made.name + '"');
  }
  if (has(one, 'sang') || has(one, 'tuong_phan')) {
    value = new ActionDescriptor();
    value.putInteger(cT('Brgh'), has(one, 'sang') ? Math.round(num(one, 'sang')) : 0);
    value.putInteger(cT('Cntr'), has(one, 'tuong_phan') ? Math.round(num(one, 'tuong_phan')) : 0);
    value.putBoolean(sT('useLegacy'), false);
    add('Sáng, tương phản', cT('BrgC'), value);
  }
  if (has(one, 'sac') || has(one, 'bao_hoa')) {
    value = new ActionDescriptor(); list = new ActionList(); part = new ActionDescriptor();
    value.putBoolean(cT('Clrz'), false);
    part.putInteger(cT('H   '), has(one, 'sac') ? Math.round(num(one, 'sac')) : 0);
    part.putInteger(cT('Strt'), has(one, 'bao_hoa') ? Math.round(num(one, 'bao_hoa')) : 0);
    part.putInteger(cT('Lght'), 0);
    list.putObject(cT('Hst2'), part);
    value.putList(cT('Adjs'), list);
    add('Sắc, bão hoà', cT('HStr'), value);
  }
  if (has(one, 'den') || has(one, 'trang') || has(one, 'gamma')) {
    value = new ActionDescriptor(); list = new ActionList(); part = new ActionDescriptor(); ref = new ActionReference();
    ref.putEnumerated(cT('Chnl'), cT('Chnl'), cT('Cmps'));
    part.putReference(cT('Chnl'), ref);
    ref = new ActionList();
    ref.putInteger(has(one, 'den') ? Math.round(num(one, 'den')) : 0);
    ref.putInteger(has(one, 'trang') ? Math.round(num(one, 'trang')) : 255);
    part.putList(cT('Inpt'), ref);
    part.putDouble(cT('Gmm '), has(one, 'gamma') ? num(one, 'gamma', 0) : 1);
    list.putObject(cT('LvlA'), part);
    value.putList(cT('Adjs'), list);
    add('Levels', cT('Lvls'), value);
  }
  if (has(one, 'am')) {
    value = new ActionDescriptor();
    part = Math.round(num(one, 'am') / 2);
    value.putList(cT('ShdL'), three(0, 0, 0));
    value.putList(cT('MdtL'), three(part, 0, -part));
    value.putList(cT('HghL'), three(0, 0, 0));
    value.putBoolean(cT('PrsL'), true);
    add('Ấm, lạnh', cT('ClrB'), value);
  }
  if (!said.length) no('chinh_mau cần ít nhất một trong: sang, tuong_phan, sac, bao_hoa, den, trang, gamma, am.');
  return 'lớp chỉnh màu: ' + said.join('; ');
}

function three(a, b, c) {
  var list = new ActionList();
  list.putInteger(a); list.putInteger(b); list.putInteger(c);
  return list;
}

function filter(one) {
  var amount = num(one, 'so', 0), kind = need(one, 'gia_tri');
  return each(one, function (layer) {
    if ((layer.typename === 'LayerSet') || (layer.kind === LayerKind.TEXT)) no('lớp ' + layer.name + ' là chữ hoặc nhóm, không chạy bộ lọc được.');
    doc.activeLayer = layer;
    if (kind === 'mo') layer.applyGaussianBlur(amount);
    else if (kind === 'net') layer.applyUnSharpMask(amount, 1, 0);
    else if (kind === 'hat') layer.applyAddNoise(amount, NoiseDistribution.GAUSSIAN, true);
    else no('gia_tri là mo (bán kính), net (phần trăm), hat (phần trăm).');
  });
}

// Photoshop tự tìm vật chính, che nền bằng mặt nạ. Điểm ảnh gốc còn nguyên
function cutOut(one) {
  var layer = loose(layersOf(one)[0]), how = new ActionDescriptor(), target = new ActionReference();
  doc.activeLayer = layer;
  how.putBoolean(sT('sampleAllLayers'), false);
  try { executeAction(sT('autoCutout'), how, DialogModes.NO); } catch (e) { no('bản Photoshop này không tự chọn vật được (cần từ bản 2018), hoặc không thấy vật nào rõ trong lớp.'); }
  how = new ActionDescriptor();
  how.putClass(cT('Nw  '), cT('Chnl'));
  target.putEnumerated(cT('Chnl'), cT('Chnl'), cT('Msk '));
  how.putReference(cT('At  '), target);
  how.putEnumerated(cT('Usng'), cT('UsrM'), cT('RvlS'));
  executeAction(cT('Mk  '), how, DialogModes.NO);
  doc.selection.deselect();
  return 'lớp ' + layer.name + ' đã che nền bằng mặt nạ. Xem lại viền trước khi báo xong.';
}

function group(one) {
  var list = layersOf(one, 1), set, i, sorted = [];
  for (i = 0; i < list.length; i++) loose(list[i]);
  walk(doc, function (layer) { for (var n = 0; n < list.length; n++) { if (same(list[n], layer)) sorted.push(layer); } }, 0);
  if (sorted.length !== list.length) sorted = list;
  set = doc.layerSets.add();
  set.move(sorted[0], ElementPlacement.PLACEBEFORE);
  for (i = sorted.length - 1; i >= 0; i--) sorted[i].move(set, ElementPlacement.INSIDE);
  return made(set, one);
}

function order(one) {
  var way = pick(one, 'gia_tri', { tren: ElementPlacement.PLACEBEFORE, duoi: ElementPlacement.PLACEAFTER }), up = one.gia_tri === 'tren', near = has(one, 'canh_lop') ? find(one.canh_lop) : null;
  return each(one, function (layer) {
    var other = near || (up ? topLayer() : doc.layers[doc.layers.length - 1]);
    if (same(other, layer)) return;
    layer.move(other, (!up && isBack(other)) ? ElementPlacement.PLACEBEFORE : way);
  });
}

var JOBS = {
  chu: setText,
  sua_chu: rewrite,
  khung: function (one) { return shape(one, 'Rctn'); },
  elip: function (one) { return shape(one, 'Elps'); },
  anh: placeFile,
  dat: function (one) { return each(one, function (layer) { place(layer, one); }); },
  doi: function (one) { return each(one, function (layer) { move(layer, has(one, 'dx') ? num(one, 'dx') : 0, has(one, 'dy') ? num(one, 'dy') : 0); }); },
  xoay: function (one) { return each(one, function (layer) { layer.rotate(num(one, 'goc'), AnchorPosition.MIDDLECENTER); }); },
  lat: function (one) {
    var way = pick(one, 'gia_tri', { ngang: [-100, 100], doc: [100, -100] });
    return each(one, function (layer) { layer.resize(way[0], way[1], AnchorPosition.MIDDLECENTER); });
  },
  kieu: function (one) {
    var list = layersOf(one), said = [], i;
    for (i = 0; i < list.length; i++) {
      if (has(one, 'do_mo') || has(one, 'hoa_tron')) loose(list[i]);
      look(list[i], one);
      said.push(spot(list[i]));
    }
    return said.join('; ');
  },
  chep: function (one) {
    var list = layersOf(one), said = [], i, copy;
    for (i = 0; i < list.length; i++) {
      copy = list[i].duplicate();
      if (has(one, 'dx') || has(one, 'dy')) move(copy, has(one, 'dx') ? num(one, 'dx') : 0, has(one, 'dy') ? num(one, 'dy') : 0);
      said.push(made(copy, (list.length === 1) ? one : {}));
    }
    return 'bản mới: ' + said.join('; ');
  },
  xoa: function (one) { var list = layersOf(one), i; for (i = 0; i < list.length; i++) loose(list[i]); for (i = 0; i < list.length; i++) list[i].remove(); return 'xong'; },
  nhom: group,
  thu_tu: order,
  doi_ten: function (one) { need(one, 'ten'); var layer = layersOf(one)[0]; layer.name = one.ten; named['_' + one.ten] = layer; return layer.id + ' "' + one.ten + '"'; },
  chinh_mau: adjust,
  loc: filter,
  tach_nen: cutOut,
  cat: function (one) {
    var x = num(one, 'x'), y = num(one, 'y');
    doc.crop([new UnitValue(x, 'px'), new UnitValue(y, 'px'), new UnitValue(x + num(one, 'rong', 0), 'px'), new UnitValue(y + num(one, 'cao', 0), 'px')]);
    return sizeLine();
  },
  co_anh: function (one) {
    var w = has(one, 'rong') ? num(one, 'rong', 0) : null, h = has(one, 'cao') ? num(one, 'cao', 0) : null, wide = px(doc.width), high = px(doc.height);
    if ((w === null) && (h === null)) no('cần rong hoặc cao.');
    if (w === null) w = wide * h / high;
    if (h === null) h = high * w / wide;
    doc.resizeImage(new UnitValue(w, 'px'), new UnitValue(h, 'px'), doc.resolution, ResampleMethod.BICUBIC);
    return sizeLine();
  },
  co_khung: function (one) {
    doc.resizeCanvas(new UnitValue(num(one, 'rong', 0), 'px'), new UnitValue(num(one, 'cao', 0), 'px'), AnchorPosition.MIDDLECENTER);
    return sizeLine();
  },
  gop_het: function () { doc.flatten(); return 'còn một lớp'; }
};

function sizeLine() { return 'ảnh ' + Math.round(px(doc.width)) + ' x ' + Math.round(px(doc.height)); }

// ---- xem

function kindText(layer) {
  if (layer.typename === 'LayerSet') return 'nhóm';
  if (isBack(layer)) return 'nền';
  if (layer.kind === LayerKind.TEXT) return 'chữ';
  if (layer.kind === LayerKind.SMARTOBJECT) return 'smart object';
  if (layer.kind === LayerKind.NORMAL) return 'ảnh';
  if (layer.kind === LayerKind.SOLIDFILL) return 'hình tô màu';
  return 'chỉnh màu';
}

function row(layer, level) {
  var box = boxOf(layer), it = { ma: String(layer.id), loai: kindText(layer), ten: layer.name, khung: [round(box[0]), round(box[1]), round(box[2]), round(box[3])], cap: level }, text, font;
  if (it.loai === 'chữ') {
    text = layer.textItem;
    it.chu = text.contents;
    try {
      font = familyOf(text.font);
      it.font = font.family;
      it.kieu = font.style;
      it.co = round(px(text.size));
      it.mau = '#' + text.color.rgb.hexValue;
    } catch (e) { it.font = it.font || ''; }
  }
  if (!layer.visible) it.an = true;
  if (Math.round(layer.opacity) !== 100) it.do_mo = Math.round(layer.opacity);
  if (String(layer.blendMode) !== String((layer.typename === 'LayerSet') ? BlendMode.PASSTHROUGH : BlendMode.NORMAL)) it.hoa_tron = String(layer.blendMode).replace('BlendMode.', '');
  if ((layer.typename === 'ArtLayer') && layer.grouped) it.kep = true;
  if (layer.allLocked && !isBack(layer)) it.khoa = true;
  return it;
}

function read(want) {
  var list = [], shown = [], i, from = Math.max(want.tu || 1, 1);
  walk(doc, function (layer, level) {
    if (want.tim && (lower(layer.name).indexOf(lower(want.tim)) < 0) && !((layer.typename !== 'LayerSet') && (layer.kind === LayerKind.TEXT) && fits(layer.textItem.contents, want.tim_ma))) return;
    list.push([layer, level]);
  }, 0);
  for (i = from - 1; (i < list.length) && (shown.length < 150); i++) shown.push(row(list[i][0], list[i][1]));
  return { so_lop: list.length, lop: shown, tiep: (from - 1 + shown.length < list.length) ? from + shown.length : null };
}

function fits(text, codes) {
  var key;
  text = lower(text).replace(/[\r\n\x03]/g, ' ');
  for (key in codes) { if (codes.hasOwnProperty(key) && codes[key] && (text.indexOf(lower(codes[key])) >= 0)) return true; }
  return false;
}

function info(want) {
  var count = 0, chosen = null, mode = String(doc.mode).replace('DocumentMode.', ''), area = null;
  walk(doc, function () { count++; }, 0);
  try { chosen = row(doc.activeLayer, 0); } catch (e) { chosen = null; }
  try { area = doc.selection.bounds; area = [Math.round(px(area[0])), Math.round(px(area[1])), Math.round(px(area[2]) - px(area[0])), Math.round(px(area[3]) - px(area[1]))]; } catch (none) { area = null; }
  return { ban: 'Photoshop ' + app.version, kho_anh: Math.round(px(doc.width)) + ' x ' + Math.round(px(doc.height)) + ', ' + round(doc.resolution) + ' dpi, ' + mode, so_lop: count, dang_chon: chosen, vung_chon: area, font: want.font ? fontList(fonts(), want.font) : undefined };
}

// Làm trên một bản gộp rồi đóng nó, file đang mở không bị đụng tới
function onCopy(work) {
  var original = doc, copy = null;
  try {
    copy = doc.duplicate('vgd_tam', true);
    app.activeDocument = copy;
    return work(copy);
  } finally {
    if (copy) copy.close(SaveOptions.DONOTSAVECHANGES);
    app.activeDocument = original;
  }
}

function eightBit(copy) {
  if ((copy.mode !== DocumentMode.RGB) && (copy.mode !== DocumentMode.GRAYSCALE)) copy.changeMode(ChangeMode.RGB);
  if (copy.bitsPerChannel !== BitsPerChannelType.EIGHT) copy.bitsPerChannel = BitsPerChannelType.EIGHT;
}

function shrink(copy, most) {
  var wide = px(copy.width), high = px(copy.height), by = most / Math.max(wide, high);
  if (by < 1) copy.resizeImage(new UnitValue(Math.max(Math.round(wide * by), 1), 'px'), new UnitValue(Math.max(Math.round(high * by), 1), 'px'), copy.resolution, ResampleMethod.BICUBIC);
}

function view(want) {
  var box = want.vung && want.vung.length === 4 ? want.vung : null, spare, wide = px(doc.width), high = px(doc.height), edge;
  if (want.lop) {
    box = boxOf(find(want.lop));
    spare = Math.max(box[2], box[3]) * 0.05;
    box = [box[0] - spare, box[1] - spare, box[2] + spare * 2, box[3] + spare * 2];
  }
  if (box) {
    edge = [Math.max(box[0], 0), Math.max(box[1], 0), Math.min(box[0] + box[2], wide), Math.min(box[1] + box[3], high)];
    if ((edge[2] - edge[0] < 1) || (edge[3] - edge[1] < 1)) no('vùng cần xem nằm ngoài ảnh.');
  }
  return onCopy(function (copy) {
    eightBit(copy);
    if (box) copy.crop([new UnitValue(edge[0], 'px'), new UnitValue(edge[1], 'px'), new UnitValue(edge[2], 'px'), new UnitValue(edge[3], 'px')]);
    shrink(copy, 1400);
    copy.saveAs(new File(want.tep), pngOptions(), true, Extension.LOWERCASE);
    return true;
  });
}

function pngOptions() {
  var how = new PNGSaveOptions();
  how.interlaced = false;
  return how;
}

// ---- lưu, xuất: luôn lưu thêm một bản, cửa sổ vẫn là file đang mở

function output(want) {
  var file = new File(want.thu_muc + '/tep' + want.duoi), how;
  if ((want.duoi === '.png') || (want.duoi === '.jpg') || (want.duoi === '.jpeg')) {
    return onCopy(function (copy) {
      eightBit(copy);
      if (want.rong && (want.rong < px(copy.width))) copy.resizeImage(new UnitValue(want.rong, 'px'), new UnitValue(Math.max(Math.round(px(copy.height) * want.rong / px(copy.width)), 1), 'px'), copy.resolution, ResampleMethod.BICUBIC);
      if (want.duoi === '.png') how = pngOptions();
      else {
        copy.flatten();
        how = new JPEGSaveOptions();
        how.quality = 11;
        how.embedColorProfile = true;
      }
      copy.saveAs(file, how, true, Extension.LOWERCASE);
      return { diem_anh: Math.round(px(copy.width)) + ' x ' + Math.round(px(copy.height)) };
    });
  }
  if (want.duoi === '.psd') {
    how = new PhotoshopSaveOptions();
    how.layers = true;
    how.embedColorProfile = true;
  } else if (want.duoi === '.tif') {
    how = new TiffSaveOptions();
    how.layers = false;
    how.imageCompression = TIFFEncoding.TIFFLZW;
  } else {
    how = new PDFSaveOptions();
    how.layers = false;
    how.preserveEditing = false;
    how.view = false;
  }
  doc.saveAs(file, how, true, Extension.LOWERCASE);
  return {};
}

function runEdit() { editWrong = steps(editList, JOBS, editDone); }

var CALLS = {
  files: filesNow,
  info: info,
  read: read,
  view: view,
  output: output,
  open: function (want) { app.open(new File(want.duong_dan)); return filesNow(); },
  create: function () { app.documents.add(new UnitValue(1920, 'px'), new UnitValue(1080, 'px'), 72, 'Ảnh mới', NewDocumentMode.RGB, DocumentFill.WHITE); return filesNow(); },
  save: function () { doc.save(); return true; },
  edit: function (want) {
    editList = want.cac_viec;
    // Cả lần gọi là một bước lùi
    doc.suspendHistory('VGD AI Chat', 'runEdit()');
    return { ket_qua: editDone, hong: editWrong };
  }
};

function main(name, want, which) {
  return answer(function () {
    var dialogs = app.displayDialogs, ruler = app.preferences.rulerUnits, type = app.preferences.typeUnits;
    app.displayDialogs = DialogModes.NO;
    app.preferences.rulerUnits = Units.PIXELS;
    app.preferences.typeUnits = TypeUnits.PIXELS;
    try {
      if (which) aim(which);
      return CALLS[name](want);
    } finally {
      app.preferences.rulerUnits = ruler;
      app.preferences.typeUnits = type;
      app.displayDialogs = dialogs;
    }
  });
}
