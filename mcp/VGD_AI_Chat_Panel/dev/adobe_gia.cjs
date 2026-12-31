// Illustrator, Photoshop giả cho test_design.rb: chạy đúng mã .jsx của app/design trong một máy JavaScript đã bỏ các phần ExtendScript không có, trên cây đối tượng tính theo khung bao.
// Tên thuộc tính theo tài liệu của Adobe; gọi tên lạ thì báo lỗi. Phần mềm thật thì phải thử trên máy có cài.
//   node adobe_gia.cjs illus|ps <file> <file>...   mỗi dòng vào là một đoạn mã (JSON), mỗi dòng ra là kết quả
const fs = require('fs'), vm = require('vm'), zlib = require('zlib'), readline = require('readline');
const [kind, ...opened] = process.argv.slice(2);
const old = process.env.VGD_GIA_DOI_CU === '1';
const PT = 72 / 25.4;
const MAYBE = new Set(['uuid', 'id', 'scaleFactor', 'getPageItemFromUuid', 'executeMenuCommand', 'toJSON', 'then', 'constructor', 'hasOwnProperty']);
const real = new WeakMap(), shown = new WeakMap();
// Mảng do mã .jsx tạo thuộc máy JavaScript kia, chép lại để dùng được đủ hàm
const bare = value => Array.isArray(value) && !value.live ? Array.from(value, bare) : (value && real.get(value)) || value;

// Bọc một đối tượng: đọc hay gán tên không có thì báo lỗi như phần mềm thật
function strict(target) {
  if (target === null || typeof target !== 'object' && typeof target !== 'function') return target;
  if (real.has(target)) return target;
  if (shown.has(target)) return shown.get(target);
  if (Array.isArray(target) && !target.live) return target.map(strict);
  if (!(target instanceof Thing) && !target.live) return target;
  const view = new Proxy(target, {
    get(t, name) {
      if (typeof name === 'symbol') return t[name];
      if (!(name in t)) { if (MAYBE.has(name) || /^\d+$/.test(name)) return undefined; throw new Error(`${t.typename || t.constructor.name} không có ${name}`); }
      const value = t[name];
      return typeof value === 'function' ? (...args) => strict(value.apply(t, args.map(bare))) : strict(value);
    },
    set(t, name, value) {
      if (!(name in t)) throw new Error(`${t.typename || t.constructor.name} không gán được ${name}`);
      t[name] = bare(value);
      if (t.doc && name !== 'saved') t.doc.saved = false;
      return true;
    }
  });
  // Phần mềm thật đưa một vỏ bọc mới mỗi lần hỏi, nên hình và lớp không so thẳng được
  if (old || !('uuid' in target || (target instanceof Thing && 'id' in target))) shown.set(target, view);
  real.set(view, target);
  return view;
}
class Thing { constructor(typename) { this.typename = typename; } }
const live = (list, more = {}) => Object.assign(list, { live: true }, more);

class File {
  constructor(path) { this.fsName = decodeURI(String(path).replace(/%(?![0-9a-f]{2})/gi, '%25')).replace(/\//g, '\\'); }
  get exists() { return fs.existsSync(disk(this)); }
  copy(other) { fs.copyFileSync(disk(this), disk(other)); return true; }
}
const disk = file => { const f = bare(file); return (typeof f === 'string' ? f : f.fsName).replace(/\\/g, '/'); };
const write = (file, text) => fs.writeFileSync(disk(file), text);
function png(w, h, note) {
  const crc = data => zlib.crc32 ? zlib.crc32(data) : 0;
  const part = (name, data) => { const body = Buffer.concat([Buffer.from(name, 'latin1'), data]), out = Buffer.alloc(8 + data.length + 4); out.writeUInt32BE(data.length, 0); body.copy(out, 4); out.writeUInt32BE(crc(body), 8 + data.length); return out; };
  const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8;
  return Buffer.concat([Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'), part('IHDR', head), part('tEXt', Buffer.from('vung\0' + note + ';', 'latin1')), part('IDAT', zlib.deflateSync(Buffer.alloc((w + 1) * h, 255))), part('IEND', Buffer.alloc(0))]);
}
const names = (...list) => Object.fromEntries(list.map(name => [name, name]));
const FONTS = [['ArialMT', 'Arial', 'Regular'], ['Arial-BoldMT', 'Arial', 'Bold'], ['Montserrat-Regular', 'Montserrat', 'Regular'], ['Montserrat-Black', 'Montserrat', 'Black'], ['VNI-Times', 'VNI-Times', 'Regular'], ['MyriadPro-Regular', 'Myriad Pro', 'Regular']];
const inkHigh = size => size * 0.716;

// ---------------------------------------------------------------- Illustrator
function illustrator() {
  let ids = 100, undoWork = 0;
  const options = (name, ...props) => class extends Thing { constructor() { super(name); props.forEach(p => { this[p] = undefined; }); } };
  const app = new Thing('Application');
  const place = names('PLACEBEFORE', 'PLACEAFTER', 'PLACEATBEGINNING', 'PLACEATEND', 'INSIDE');

  class Item extends Thing {
    constructor(type, parent, box) {
      super(type);
      Object.assign(this, { name: '', parent, box, opacity: 100, locked: false, hidden: false, selected: false, log: [] });
      if (!old) this.uuid = String(++ids);
    }
    get doc() { let now = this.parent; while (now.typename !== 'Document') now = now.parent; return now; }
    get layer() { let now = this.parent; while (now.typename !== 'Layer') now = now.parent; return now; }
    get home() { return this.parent.typename === 'CompoundPathItem' ? this.parent.paths : this.parent.items; }
    get editable() { return !this.locked && !this.hidden && !this.layer.locked && this.layer.visible && (this.parent.typename === 'Layer' || this.parent.editable); }
    get geometricBounds() { return this.box.slice(); }
    remove() { this.touch(); this.home.splice(this.home.indexOf(this), 1); this.parent = null; }
    touch() { if (!this.parent) throw new Error('đối tượng đã mất'); if (!this.editable) throw new Error('Target layer cannot be modified'); this.doc.saved = false; }
    translate(dx, dy) { this.touch(); this.shift(dx, dy); }
    shift(dx, dy) { this.box = [this.box[0] + dx, this.box[1] + dy, this.box[2] + dx, this.box[3] + dy]; }
    // Phóng quanh tâm
    resize(sx, sy) { this.touch(); if (!isFinite(sx) || !isFinite(sy)) throw new Error('sai tỷ lệ'); const b = this.box, cx = (b[0] + b[2]) / 2, cy = (b[1] + b[3]) / 2; if (sx < 0 || sy < 0) this.log.push([sx, sy]); this.stretch(cx, cy, Math.abs(sx) / 100, Math.abs(sy) / 100); }
    stretch(cx, cy, sx, sy) { const b = this.box; this.box = [cx + (b[0] - cx) * sx, cy + (b[1] - cy) * sy, cx + (b[2] - cx) * sx, cy + (b[3] - cy) * sy]; }
    rotate(angle) { this.touch(); this.log.push(['xoay', angle]); }
    zOrder(way) { this.touch(); const list = this.home; list.splice(list.indexOf(this), 1); way === 'BRINGTOFRONT' ? list.unshift(this) : list.push(this); }
    move(other, way) {
      this.touch(); this.home.splice(this.home.indexOf(this), 1);
      if (way === 'PLACEATBEGINNING' || way === 'PLACEATEND') { this.parent = other; way === 'PLACEATEND' ? other.items.push(this) : other.items.unshift(this); }
      else { this.parent = other.parent; const list = other.home; list.splice(list.indexOf(other) + (way === 'PLACEAFTER' ? 1 : 0), 0, this); }
      return this;
    }
    duplicate(other, way) { const copy = this.twin(this.parent); this.home.unshift(copy); if (other) copy.move(other, way); return copy; }
    twin(parent) { const copy = make(this.typename, parent, this.box.slice()); ['name', 'opacity', 'filled', 'stroked', 'fillColor', 'strokeColor', 'strokeWidth', 'clipping', 'closed'].forEach(p => { if (p in this) copy[p] = this[p]; }); return copy; }
    applyEffect(xml) { this.touch(); if (!/^<LiveEffect name="Adobe Offset Path"><Dict data="R mlim 4 R ofst -?[\d.e-]+ I jntp 0 "\/><\/LiveEffect>$/.test(xml)) throw new Error('hiệu ứng sai'); this.effect = parseFloat(xml.match(/ofst (\S+)/)[1]); }
  }
  class Path extends Item {
    constructor(parent, box) { super('PathItem', parent, box); Object.assign(this, { filled: true, stroked: true, fillColor: rgb(1, 2, 3), strokeColor: rgb(1, 2, 3), strokeWidth: 7, strokeDashes: [3], clipping: false, closed: false, points: [] }); }
    get pathPoints() { const path = this; return live(this.points, { add() { const p = new Thing('PathPoint'); Object.assign(p, { anchor: [0, 0], leftDirection: [0, 0], rightDirection: [0, 0], pointType: null }); path.points.push(p); return p; } }); }
    get geometricBounds() { if (!this.points.length) return this.box.slice(); const xs = this.points.map(p => p.anchor[0]), ys = this.points.map(p => p.anchor[1]); return [Math.min(...xs), Math.max(...ys), Math.max(...xs), Math.min(...ys)]; }
    shift(dx, dy) { super.shift(dx, dy); this.points.forEach(p => ['anchor', 'leftDirection', 'rightDirection'].forEach(n => { p[n] = [p[n][0] + dx, p[n][1] + dy]; })); }
    resize(sx, sy) { this.box = this.geometricBounds; super.resize(sx, sy); }
    stretch(cx, cy, sx, sy) { super.stretch(cx, cy, sx, sy); this.points.forEach(p => ['anchor', 'leftDirection', 'rightDirection'].forEach(n => { p[n] = [cx + (p[n][0] - cx) * sx, cy + (p[n][1] - cy) * sy]; })); }
    twin(parent) { const copy = super.twin(parent); copy.box = this.geometricBounds; return copy; }
  }
  const union = list => list.reduce((a, i) => { const b = i.geometricBounds; return a ? [Math.min(a[0], b[0]), Math.max(a[1], b[1]), Math.max(a[2], b[2]), Math.min(a[3], b[3])] : b; }, null) || [0, 0, 0, 0];
  class Compound extends Item {
    constructor(parent) { super('CompoundPathItem', parent, null); this.paths = []; }
    get pathItems() { return pathsOf(this, this.paths); }
    get geometricBounds() { return union(this.paths); }
    shift(dx, dy) { this.paths.forEach(p => p.shift(dx, dy)); }
    stretch(...a) { this.paths.forEach(p => p.stretch(...a)); }
    resize(sx, sy) { this.box = this.geometricBounds; super.resize(sx, sy); }
    twin(parent) { const copy = new Compound(parent); copy.paths = this.paths.map(p => p.twin(copy)); return copy; }
  }
  class Group extends Item {
    constructor(parent) { super('GroupItem', parent, null); this.items = []; this.clipped = false; }
    get pageItems() { return live(this.items); }
    get geometricBounds() { return union(this.items); }
    shift(dx, dy) { this.items.forEach(p => p.shift(dx, dy)); }
    stretch(cx, cy, sx, sy) { this.items.forEach(p => { if (p.points) p.box = p.geometricBounds; p.stretch(cx, cy, sx, sy); }); }
    resize(sx, sy) { this.touch(); this.box = this.geometricBounds; const b = this.box; this.stretch((b[0] + b[2]) / 2, (b[1] + b[3]) / 2, Math.abs(sx) / 100, Math.abs(sy) / 100); }
    twin(parent) { const copy = new Group(parent); copy.items = this.items.map(p => p.twin(copy)); copy.clipped = this.clipped; return copy; }
  }
  class Text extends Item {
    constructor(parent, anchor) {
      super('TextFrame', parent, null);
      Object.assign(this, { at: anchor, text: '', kind: 'POINTTEXT', scale: 1 });
      this.chars = new Thing('CharacterAttributes');
      let size = 12; const chars = this.chars;
      Object.assign(chars, { textFont: fonts[5], fillColor: rgb(0, 0, 0), strokeColor: new NoColor(), strokeWeight: 1 });
      Object.defineProperty(chars, 'size', { enumerable: true, get: () => size, set: v => { if (v > 1296) throw new Error('cỡ chữ quá 1296'); size = v; } });
      this.para = new Thing('ParagraphAttributes'); this.para.justification = 'LEFT';
      this.range = new Thing('TextRange'); this.range.characterAttributes = chars; this.range.paragraphAttributes = this.para;
    }
    get contents() { return this.text; }
    set contents(v) { if (v.includes('\n')) throw new Error('xuống dòng phải là \\r'); this.text = v; }
    get textRange() { return this.range; }
    get anchor() { return this.at.slice(); }
    get wide() { return Math.max(...this.text.split('\r').map(l => l.length)) * inkHigh(this.chars.size) * 0.8 * this.scale; }
    get left() { return this.at[0] - { LEFT: 0, CENTER: this.wide / 2, RIGHT: this.wide }[this.para.justification]; }
    // Khung dòng chữ, cao hơn nét chữ
    get geometricBounds() { const s = this.chars.size * this.scale; return [this.left, this.at[1] + s * 0.95, this.left + this.wide, this.at[1] - s * 0.25 - (this.text.split('\r').length - 1) * s * 1.2]; }
    createOutline() { this.touch(); const g = new Group(this.parent), h = inkHigh(this.chars.size) * this.scale; if (!this.text.trim()) throw new Error('không có nét'); g.items = [new Path(g, [this.left, this.at[1] + h, this.left + this.wide, this.at[1]])]; g.items[0].fillColor = this.chars.fillColor; this.home.splice(this.home.indexOf(this), 1, g); this.parent = null; return g; }
    shift(dx, dy) { this.at = [this.at[0] + dx, this.at[1] + dy]; }
    stretch(cx, cy, sx, sy) { if (Math.abs(sx - sy) > 1e-6) this.log.push(['méo', sx, sy]); this.scale *= sy; this.at = [cx + (this.at[0] - cx) * sx, cy + (this.at[1] - cy) * sy]; }
    resize(sx, sy) { this.box = this.geometricBounds; super.resize(sx, sy); }
    rotate(a) { super.rotate(a); }
    twin(parent) { const copy = new Text(parent, this.at.slice()); copy.text = this.text; copy.chars.size = this.chars.size; copy.chars.textFont = this.chars.textFont; copy.chars.fillColor = this.chars.fillColor; copy.para.justification = this.para.justification; copy.scale = this.scale; return copy; }
  }
  class Placed extends Item {
    constructor(parent) { super('PlacedItem', parent, [0, 60, 100, 0]); this.source = null; }
    get file() { return this.source; }
    set file(f) { if (!f.exists) throw new Error('không thấy file'); this.source = f; }
    embed() { const list = this.home, raster = new Item('RasterItem', this.parent, this.box); raster.name = this.name; list.splice(list.indexOf(this), 1, raster); this.parent = null; }
  }
  const make = (type, parent, box) => type === 'PathItem' ? new Path(parent, box) : new Item(type, parent, box);
  const rgb = (r, g, b) => { const c = new RGBColor(); c.red = r; c.green = g; c.blue = b; return c; };
  class RGBColor extends Thing { constructor() { super('RGBColor'); this.red = this.green = this.blue = 0; } }
  class CMYKColor extends Thing { constructor() { super('CMYKColor'); this.cyan = this.magenta = this.yellow = this.black = 0; } }
  class NoColor extends Thing { constructor() { super('NoColor'); } }
  const fonts = FONTS.map(([name, family, style]) => Object.assign(new Thing('TextFont'), { name, family, style }));
  const put = (holder, item) => { const layer = holder.typename === 'Layer' ? holder : holder.layer; if (layer.locked || !layer.visible) throw new Error('Target layer cannot be modified'); (holder.typename === 'CompoundPathItem' ? holder.paths : holder.items).unshift(item); layer.doc.saved = false; return item; };
  const pathsOf = (holder, list) => live(list, {
    add: () => put(holder, new Path(holder, [0, 0, 0, 0])),
    rectangle: (top, left, w, h) => put(holder, new Path(holder, [left, top, left + w, top - h])),
    roundedRectangle: (top, left, w, h, r, s) => { const p = put(holder, new Path(holder, [left, top, left + w, top - h])); p.log.push(['bo', r, s]); return p; },
    ellipse: (top, left, w, h) => put(holder, new Path(holder, [left, top, left + w, top - h]))
  });
  class Layer extends Thing {
    constructor(doc, name) { super('Layer'); Object.assign(this, { name, parent: doc, doc, items: [], subs: [], locked: false, visible: true }); }
    get layers() { return live(this.subs); }
    get pageItems() { return live(this.items); }
    get pathItems() { return pathsOf(this, this.items.filter(i => i.typename === 'PathItem')); }
    get compoundPathItems() { return live([], { add: () => put(this, new Compound(this)) }); }
    get groupItems() { return live([], { add: () => put(this, new Group(this)), createFromFile: f => { if (!f.exists) throw new Error('không thấy file'); const g = put(this, new Group(this)); g.items = [new Path(g, [0, 60, 100, 0]), new Path(g, [120, 60, 300, 0])]; return g; } }); }
    get textFrames() { return live([], { pointText: anchor => { if (!anchor.every(isFinite)) throw new Error('sai điểm'); return put(this, new Text(this, anchor)); } }); }
    get placedItems() { return live([], { add: () => put(this, new Placed(this)) }); }
  }
  class Artboard extends Thing { constructor(name, rect) { super('Artboard'); this.name = name; this.rect = rect; } get artboardRect() { return this.rect.slice(); } set artboardRect(r) { if (!(r[1] > r[3] && r[2] > r[0])) throw new Error('khung trang sai'); this.rect = r; } }
  class Doc extends Thing {
    constructor(path) {
      super('Document');
      Object.assign(this, { file: path, blank: `Untitled-${app.docs.length + 1}`, saved: true, boards: [new Artboard('Artboard 1', [50, 891.89, 645.28, 50])], active: 0, subs: [], chosen: [], documentColorSpace: 'CMYK' });
      if (process.env.VGD_GIA_KHO_LON === '1') this.scaleFactor = 10;
      this.subs.push(new Layer(this, 'Layer 1'));
      this.activeLayer = this.subs[0];
      if (!old) this.getPageItemFromUuid = uuid => { const found = this.all().find(i => i.uuid === uuid); if (!found) throw new Error('No such element'); return found; };
    }
    get doc() { return this; }
    all() { const out = [], go = list => list.forEach(i => { out.push(i); if (i.items) go(i.items); }); const deep = layer => { go(layer.items); layer.subs.forEach(deep); }; this.subs.forEach(deep); return out; }
    get name() { return this.file ? disk(this.file).split('/').pop() : this.blank; }
    get path() { return this.file ? 'x' : ''; }
    get fullName() { if (!this.file) throw new Error('chưa lưu'); return new File(this.file); }
    get layers() { return live(this.subs, { add: () => { const l = new Layer(this, `Layer ${this.subs.length + 1}`); this.subs.unshift(l); return l; } }); }
    get pageItems() { return live(this.all().filter(i => i.parent.typename === 'Layer')); }
    get textFrames() { return live(this.all().filter(i => i.typename === 'TextFrame')); }
    get artboards() { return live(this.boards, { getActiveArtboardIndex: () => this.active, setActiveArtboardIndex: i => { if (!this.boards[i]) throw new Error('không có trang'); this.active = i; }, add: rect => { const b = new Artboard(`Artboard ${this.boards.length + 1}`, rect); this.boards.push(b); return b; } }); }
    get selection() { return this.all().filter(i => i.selected); }
    set selection(v) { this.all().forEach(i => { i.selected = false; }); }
    activate() { app.front = this; }
    save() { if (!this.file) throw new Error('chưa có tên'); write(this.file, 'ai ' + this.all().length); this.saved = true; }
    saveAs(file, how) { write(file, JSON.stringify({ kieu: how.typename, ban: how.compatibility, trang: how.artboardRange, chu: this.all().filter(i => i.typename === 'TextFrame').length })); this.file = file.fsName; this.saved = true; }
    close() { app.docs.splice(app.docs.indexOf(this), 1); app.front = app.docs[0]; }
    // Illustrator tự thêm tên trang vào tên tệp khi xuất theo trang
    exportFile(file, type, how) {
      const board = this.boards[this.active].rect, path = disk(file);
      if (type === 'PNG24' || type === 'JPEG') { if (how.artBoardClipping !== true || how.horizontalScale !== how.verticalScale || how.horizontalScale > 776.19) throw new Error('sai cách xuất'); return fs.writeFileSync(path, png(Math.round((board[2] - board[0]) * how.horizontalScale / 100), Math.round((board[1] - board[3]) * how.verticalScale / 100), board.join(' '))); }
      const target = type === 'SVG' && how.saveMultipleArtboards ? path.replace(/\.svg$/, `_${this.boards[Number(how.artboardRange) - 1].name}.svg`) : path;
      fs.writeFileSync(target, JSON.stringify({ type, font: how.fontType, net: how.convertTextToOutlines, don_vi: how.unit, ty_le: how.unitScaleRatio, chu: this.all().filter(i => i.typename === 'TextFrame').length }));
    }
  }
  Object.assign(app, { docs: [], front: null, userInteractionLevel: 'DISPLAYALERTS', coordinateSystem: 'ARTBOARDCOORDINATESYSTEM', version: old ? '15.1.0' : '29.1.0', textFonts: live(fonts), open: file => { const d = new Doc(file.fsName); app.docs.unshift(d); app.front = d; if (/ban_chep/.test(file.fsName)) { const from = app.docs[1]; d.subs = from.subs.map(l => { const c = new Layer(d, l.name); c.items = l.items.map(i => i.twin(c)); return c; }); d.boards = from.boards; d.saved = true; } return d; } });
  Object.defineProperty(app, 'documents', { get: () => live(app.docs, { add: (space, w, h) => { const d = new Doc(null); d.boards[0].rect = [0, h, w, 0]; app.docs.unshift(d); app.front = d; return d; } }) });
  Object.defineProperty(app, 'activeDocument', { get: () => app.front });
  app.executeMenuCommand = name => {
    const doc = app.front, chosen = doc.selection;
    if (app.userInteractionLevel !== 'DONTDISPLAYALERTS') throw new Error('hộp thoại sẽ hiện');
    if (/^Live Pathfinder (Add|Subtract|Intersect)$/.test(name)) { if (chosen.length !== 1 || chosen[0].typename !== 'GroupItem') throw new Error('Pathfinder cần một nhóm'); chosen[0].pathfinder = name.split(' ')[2]; return; }
    if (name !== 'expandStyle') throw new Error('không có lệnh ' + name);
    chosen.forEach(item => {
      let box = item.geometricBounds;
      if (item.pathfinder === 'Subtract') box = item.items[item.items.length - 1].geometricBounds;
      if (item.pathfinder === 'Intersect') { const b = item.items.map(i => i.geometricBounds); box = [Math.max(...b.map(x => x[0])), Math.min(...b.map(x => x[1])), Math.min(...b.map(x => x[2])), Math.max(...b.map(x => x[3]))]; }
      if (item.effect) box = [box[0] - item.effect, box[1] + item.effect, box[2] + item.effect, box[3] - item.effect];
      const g = new Group(item.parent), list = item.home;
      g.items = box[2] > box[0] && box[1] > box[3] ? [new Path(g, box)] : [];
      list.splice(list.indexOf(item), 1, g); item.parent = null; g.selected = true;
    });
  };
  if (old) delete app.executeMenuCommand;
  opened.forEach(path => { const d = new Doc(path); app.docs.unshift(d); app.front = d; });
  const T = { app, File, RGBColor, CMYKColor, NoColor, ElementPlacement: place, CoordinateSystem: names('DOCUMENTCOORDINATESYSTEM', 'ARTBOARDCOORDINATESYSTEM'), Justification: names('LEFT', 'CENTER', 'RIGHT'), PointType: names('CORNER', 'SMOOTH'), TextType: names('POINTTEXT', 'AREATEXT'),
    ZOrderMethod: names('BRINGTOFRONT', 'SENDTOBACK'), DocumentColorSpace: names('CMYK', 'RGB'), UserInteractionLevel: names('DONTDISPLAYALERTS', 'DISPLAYALERTS'), ExportType: names('PNG24', 'JPEG', 'SVG', 'AUTOCAD'), SaveOptions: names('DONOTSAVECHANGES'),
    SVGFontType: names('SVGFONT', 'OUTLINEFONT'), SVGFontSubsetting: names('None'), AutoCADExportFileFormat: names('DXF', 'DWG'), AutoCADUnit: names('Millimeters'), Compatibility: names('ILLUSTRATOR15', 'ILLUSTRATOR16', 'ILLUSTRATOR17'),
    ExportOptionsPNG24: options('ExportOptionsPNG24', 'antiAliasing', 'transparency', 'artBoardClipping', 'horizontalScale', 'verticalScale'), ExportOptionsJPEG: options('ExportOptionsJPEG', 'qualitySetting', 'antiAliasing', 'artBoardClipping', 'horizontalScale', 'verticalScale'),
    ExportOptionsSVG: options('ExportOptionsSVG', 'fontType', 'fontSubsetting', 'embedRasterImages', 'saveMultipleArtboards', 'artboardRange'), ExportOptionsAutoCAD: options('ExportOptionsAutoCAD', 'exportFileFormat', 'unit', 'unitScaleRatio', 'convertTextToOutlines'),
    PDFSaveOptions: options('PDFSaveOptions', 'preserveEditability', 'viewAfterSaving', 'artboardRange', 'compatibility'), EPSSaveOptions: options('EPSSaveOptions', 'saveMultipleArtboards', 'artboardRange', 'compatibility'), IllustratorSaveOptions: options('IllustratorSaveOptions', 'pdfCompatible', 'compatibility', 'artboardRange') };
  return { T, see: () => ({ hien: app.userInteractionLevel, docs: app.docs.map(d => ({ ten: d.name, sach: d.saved, trang: d.boards.map(b => b.rect), dang: d.active, lop: d.subs.map(l => ({ ten: l.name, hinh: l.items.map(plainItem) })) })) }), set: (path, value) => { const doc = app.front; if (path === 'saved') doc.saved = value; else if (path === 'lock') doc.subs[doc.subs.length - 1].locked = value; else if (path === 'choose') doc.all().forEach(i => { i.selected = i.name === value; }); } };
  function plainItem(i) {
    const c = i.typename === 'TextFrame' ? i.chars : i, t = x => !x ? null : x.typename === 'RGBColor' ? [x.red, x.green, x.blue] : x.typename === 'CMYKColor' ? [x.cyan, x.magenta, x.yellow, x.black] : null;
    return { loai: i.typename, ten: i.name, ma: i.uuid, khung: i.geometricBounds, chu: i.text, font: i.chars && i.chars.textFont.name, co: i.chars && i.chars.size * i.scale, neo: i.at, mau: i.filled === false ? null : t(c.fillColor), vien: i.stroked === false ? null : t(c.strokeColor), day: i.strokeWidth, duc: i.opacity, log: i.log, diem: i.points && i.points.map(p => [p.anchor, p.leftDirection, p.rightDirection]), kin: i.closed, con: (i.items || i.paths || []).map(plainItem) };
  }
}

// ---------------------------------------------------------------- Photoshop
function photoshop() {
  let ids = 1;
  const app = new Thing('Application');
  class UnitValue { constructor(value, unit) { if (typeof value !== 'number' || !isFinite(value) || unit !== 'px') throw new Error('đơn vị sai'); this.value = value; } as(unit) { if (unit !== 'px') throw new Error('đơn vị sai'); return this.value; } }
  const n = v => { if (v instanceof UnitValue) return v.value; if (typeof v !== 'number') throw new Error('cần số'); return v; };
  class SolidColor extends Thing {
    constructor() { super('SolidColor'); const c = this; c.parts = [0, 0, 0]; c.rgb = new Thing('RGBColor'); c.cmyk = new Thing('CMYKColor'); ['red', 'green', 'blue'].forEach((k, i) => Object.defineProperty(c.rgb, k, { enumerable: true, get: () => c.parts[i], set: v => { c.parts[i] = v; } })); Object.defineProperty(c.rgb, 'hexValue', { enumerable: true, get: () => c.parts.map(v => Math.round(v).toString(16).padStart(2, '0').toUpperCase()).join('') }); ['cyan', 'magenta', 'yellow', 'black'].forEach((k, i) => { let own = 0; Object.defineProperty(c.cmyk, k, { enumerable: true, get: () => own, set: v => { own = v; const m = ['cyan', 'magenta', 'yellow'].map(z => c.cmyk[z]); c.parts = m.map(z => 255 * (1 - z / 100) * (1 - c.cmyk.black / 100)); } }); }); }
  }
  class Layer extends Thing {
    constructor(doc, parent, type, name, box) { super(type); Object.assign(this, { doc, parent, id: ++ids, name, box, opacity: 100, blendMode: type === 'LayerSet' ? 'BlendMode.PASSTHROUGH' : 'BlendMode.NORMAL', visible: true, allLocked: false, log: [] }); if (type === 'LayerSet') this.items = []; else Object.assign(this, { isBackgroundLayer: false, grouped: false, type: 'NORMAL', textItem: undefined }); }
    get layers() { return live(this.items); }
    get kind() { if (this.typename === 'LayerSet') throw new Error('nhóm không có kind'); return this.type; }
    set kind(v) { if (v !== 'TEXT') throw new Error('kind'); this.type = v; this.textItem = new TextItem(this); this.name = 'chữ'; }
    get bounds() { const b = this.type === 'TEXT' ? this.textItem.box() : this.items ? (this.items.length ? this.items.map(i => i.bounds.map(n)).reduce((a, c) => [Math.min(a[0], c[0]), Math.min(a[1], c[1]), Math.max(a[2], c[2]), Math.max(a[3], c[3])]) : [0, 0, 0, 0]) : this.box; return b.map(v => new UnitValue(v, 'px')); }
    touch() { if (this.isBackgroundLayer) throw new Error('lớp nền'); if (!this.doc.history) throw new Error('ngoài suspendHistory'); this.doc.saved = false; }
    translate(dx, dy) { this.touch(); this.shift(n(dx), n(dy)); }
    shift(dx, dy) { if (this.items) return this.items.forEach(i => i.shift(dx, dy)); if (this.type === 'TEXT') { const p = this.textItem.at; this.textItem.at = [p[0] + dx, p[1] + dy]; } else this.box = [this.box[0] + dx, this.box[1] + dy, this.box[2] + dx, this.box[3] + dy]; }
    resize(sx, sy, anchor) { this.touch(); const b = this.bounds.map(n), w = (b[2] - b[0]) * Math.abs(sx) / 100, h = (b[3] - b[1]) * Math.abs(sy) / 100; if (sx < 0 || sy < 0) this.log.push([sx, sy]); if (anchor === 'TOPLEFT') this.box = [b[0], b[1], b[0] + w, b[1] + h]; }
    rotate(a, anchor) { this.touch(); if (anchor !== 'MIDDLECENTER') throw new Error('neo'); this.log.push(['xoay', a]); }
    get home() { return this.parent.items; }
    remove() { this.touch(); this.home.splice(this.home.indexOf(this), 1); if (this.doc.activeLayer === this) this.doc.activeLayer = this.doc.items[0]; }
    move(other, way) { this.touch(); this.home.splice(this.home.indexOf(this), 1); if (way === 'INSIDE') { this.parent = other; other.items.unshift(this); } else { this.parent = other.parent; other.home.splice(other.home.indexOf(other) + (way === 'PLACEAFTER' ? 1 : 0), 0, this); } }
    duplicate() { this.doc.saved = false; const c = new Layer(this.doc, this.parent, this.typename, this.name + ' copy', this.box && this.box.slice()); if (this.type) c.type = this.type; this.home.splice(this.home.indexOf(this), 0, c); return c; }
    applyGaussianBlur(r) { this.touch(); this.log.push(['mo', r]); }
    applyUnSharpMask(a, r, t) { this.touch(); this.log.push(['net', a, r, t]); }
    applyAddNoise(a) { this.touch(); this.log.push(['hat', a]); }
  }
  class TextItem extends Thing {
    constructor(layer) { super('TextItem'); Object.assign(this, { layer, kind: 'POINTTEXT', face: 'MyriadPro-Regular', text: '', color: new SolidColor(), at: [0, 0], justification: 'LEFT' }); this.points = 12; }
    get font() { return this.face; } set font(v) { if (!FONTS.some(f => f[0] === v)) throw new Error('font'); this.face = v; }
    get contents() { return this.text; } set contents(v) { if (v.includes('\n')) throw new Error('xuống dòng phải là \\r'); this.text = v; }
    get size() { return new UnitValue(this.points, 'px'); } set size(v) { this.points = n(v); }
    get position() { return this.at; } set position(v) { this.at = v.map(n); }
    box() { const h = inkHigh(this.points), lines = this.text.split('\r'), w = Math.max(...lines.map(l => l.length)) * h * 0.8, x = this.at[0] - { LEFT: 0, CENTER: w / 2, RIGHT: w }[this.justification]; return [x, this.at[1] - h, x + w, this.at[1] + (lines.length - 1) * h * 1.6]; }
  }
  class Doc extends Thing {
    constructor(path, w, h) { super('Document'); Object.assign(this, { id: ++ids, file: path, blank: `Untitled-${app.docs.length + 1}`, w, h, resolution: 72, mode: 'DocumentMode.RGB', bitsPerChannel: 'EIGHT', saved: true, items: [], history: null, steps: 0, area: null, mask: 0 }); const back = new Layer(this, this, 'ArtLayer', 'Background', [0, 0, w, h]); back.isBackgroundLayer = true; back.allLocked = false; this.items.push(back); this.activeLayer = back; }
    get name() { return this.file ? disk(this.file).split('/').pop() : this.blank; }
    get fullName() { if (!this.file) throw new Error('chưa lưu'); return new File(this.file); }
    get width() { return new UnitValue(this.w, 'px'); } get height() { return new UnitValue(this.h, 'px'); }
    get layers() { return live(this.items); }
    get artLayers() { return live(this.items.filter(i => i.typename === 'ArtLayer'), { add: () => this.put(new Layer(this, this, 'ArtLayer', 'Layer', [0, 0, 0, 0])) }); }
    get layerSets() { return live(this.items.filter(i => i.typename === 'LayerSet'), { add: () => this.put(new Layer(this, this, 'LayerSet', 'Group')) }); }
    put(layer) { if (!this.history) throw new Error('ngoài suspendHistory'); this.saved = false; this.items.unshift(layer); this.activeLayer = layer; return layer; }
    get selection() { const doc = this, s = new Thing('Selection'); Object.defineProperty(s, 'bounds', { enumerable: true, get() { if (!doc.area) throw new Error('chưa chọn vùng'); return doc.area.map(v => new UnitValue(v, 'px')); } }); s.deselect = () => { doc.area = null; }; return s; }
    suspendHistory(name, code) { this.history = name; try { vm.runInContext(code, context); } finally { this.history = null; this.steps++; } }
    duplicate(name, merged) { if (merged !== true) throw new Error('phải gộp'); const d = new Doc(null, this.w, this.h); Object.assign(d, { blank: name, mode: this.mode, bitsPerChannel: this.bitsPerChannel, free: true }); app.docs.push(d); app.front = d; return d; }
    close(how) { if (how !== 'DONOTSAVECHANGES') throw new Error('đóng kiểu chi'); app.docs.splice(app.docs.indexOf(this), 1); app.front = app.docs[0]; }
    changeMode(v) { this.mode = 'DocumentMode.' + v; }
    crop(b) { this.changing(); b = b.map(n); this.from = b.join(' '); this.w = b[2] - b[0]; this.h = b[3] - b[1]; }
    resizeImage(w, h) { this.changing(); this.w = n(w); this.h = n(h); }
    resizeCanvas(w, h) { this.changing(); this.w = n(w); this.h = n(h); }
    changing() { if (!this.history && !this.free) throw new Error('sửa file thật ngoài suspendHistory'); this.saved = false; }
    flatten() { this.changing(); this.items = [this.items[this.items.length - 1]]; this.activeLayer = this.items[0]; }
    save() { write(this.file, 'psd ' + this.items.length); this.saved = true; }
    saveAs(file, how, copy, ext) { if (copy !== true || ext !== 'LOWERCASE') throw new Error('phải lưu dạng bản chép'); if (how.typename === 'JPEGSaveOptions' || how.typename === 'PNGSaveOptions') { if (this.bitsPerChannel !== 'EIGHT' || this.mode !== 'DocumentMode.RGB') throw new Error('phải 8 bit RGB'); return write(file, png(Math.round(this.w), Math.round(this.h), this.from || '0')); } write(file, JSON.stringify({ kieu: how.typename, lop: how.layers })); }
  }
  // ActionDescriptor: nhớ lại những gì đã đặt
  class Desc { constructor() { this.data = {}; } toJSON() { return this.data; } }
  ['putReference', 'putInteger', 'putDouble', 'putBoolean', 'putPath', 'putList', 'putClass'].forEach(name => { Desc.prototype[name] = function (key, value) { this.data[key] = value === undefined ? true : value; }; });
  Desc.prototype.putObject = function (key, type, value) { this.data[key] = { type, ...value.data }; };
  Desc.prototype.putEnumerated = function (key, type, value) { this.data[key] = value; };
  Desc.prototype.putUnitDouble = function (key, unit, value) { this.data[key] = value; };
  class List { constructor() { this.data = []; } toJSON() { return this.data; } putInteger(v) { if (!Number.isInteger(v)) throw new Error('cần số nguyên'); this.data.push(v); } putObject(type, v) { this.data.push({ type, ...v.data }); } }
  const executeAction = (id, how, dialogs) => {
    const doc = app.front, d = how.data;
    if (dialogs !== 'NO') throw new Error('hộp thoại sẽ hiện');
    if (id === 'Plc ') { if (!d['null'].exists) throw new Error('không thấy file'); const l = doc.put(new Layer(doc, doc, 'ArtLayer', disk(d['null']).split('/').pop(), [100, 50, 500, 250])); l.type = 'SMARTOBJECT'; return; }
    if (id === 'autoCutout') { if (old) throw new Error('không có lệnh'); doc.area = [10, 10, 50, 50]; return; }
    if (id !== 'Mk  ') throw new Error('lệnh lạ ' + id);
    if (d['Nw  ']) { if (!doc.area || d.Usng !== 'RvlS') throw new Error('mặt nạ cần vùng chọn'); doc.mask++; doc.activeLayer.log.push(['mặt nạ']); return; }
    const what = d.Usng;
    if (what.type === 'contentLayer') { const s = what['Shp '], c = what.Type['Clr ']; const l = doc.put(new Layer(doc, doc, 'ArtLayer', 'Shape', [s.Left, s['Top '], s.Rght, s.Btom])); l.type = 'SOLIDFILL'; l.log.push([s.type, c['Rd  '], c['Grn '], c['Bl  '], s.topLeft]); return; }
    if (what.type === 'adjustmentLayer') { const under = doc.activeLayer, l = new Layer(doc, under.parent, 'ArtLayer', 'chỉnh', [0, 0, doc.w, doc.h]); l.type = 'BRIGHTNESSCONTRAST'; l.log.push(JSON.parse(JSON.stringify(what.Type))); under.home.splice(under.home.indexOf(under), 0, l); doc.activeLayer = l; return; }
    throw new Error('lớp lạ');
  };
  const options = (name, ...props) => class extends Thing { constructor() { super(name); props.forEach(p => { this[p] = undefined; }); } };
  Object.assign(app, { docs: [], front: null, displayDialogs: 'ALL', version: '26.1.0', fonts: live(FONTS.map(([postScriptName, family, style]) => Object.assign(new Thing('TextFont'), { postScriptName, name: `${family} ${style}`, family, style }))), preferences: Object.assign(new Thing('Preferences'), { rulerUnits: 'CM', typeUnits: 'POINTS' }), open: file => { const d = new Doc(file.fsName, 3000, 2000); app.docs.push(d); app.front = d; return d; } });
  Object.defineProperty(app, 'documents', { get: () => live(app.docs, { add: (w, h, res, name) => { const d = new Doc(null, n(w), n(h)); d.blank = name; app.docs.push(d); app.front = d; return d; } }) });
  Object.defineProperty(app, 'activeDocument', { get: () => app.front, set: d => { app.front = d; } });
  opened.forEach(path => app.open(new File(path)));
  const id = text => text;
  const T = { app, File, UnitValue, SolidColor, ActionDescriptor: Desc, ActionReference: Desc, ActionList: List, executeAction: (a, b, c) => executeAction(a, b, c), charIDToTypeID: t => { if (t.length !== 4) throw new Error('mã bốn chữ sai: ' + t); return id(t); }, stringIDToTypeID: id,
    LayerKind: names('TEXT', 'NORMAL', 'SMARTOBJECT', 'SOLIDFILL'), TextType: names('POINTTEXT'), Justification: names('LEFT', 'CENTER', 'RIGHT'), DialogModes: names('NO', 'ALL'), Units: names('PIXELS'), TypeUnits: names('PIXELS'), AnchorPosition: names('TOPLEFT', 'MIDDLECENTER'), ElementPlacement: names('PLACEBEFORE', 'PLACEAFTER', 'INSIDE'),
    BlendMode: Object.fromEntries(['NORMAL', 'MULTIPLY', 'SCREEN', 'OVERLAY', 'SOFTLIGHT', 'HARDLIGHT', 'DARKEN', 'LIGHTEN', 'COLORBLEND', 'LUMINOSITY', 'SATURATION', 'PASSTHROUGH'].map(x => [x, 'BlendMode.' + x])), NoiseDistribution: names('GAUSSIAN'), ResampleMethod: names('BICUBIC'), SaveOptions: names('DONOTSAVECHANGES'),
    DocumentMode: { RGB: 'DocumentMode.RGB', GRAYSCALE: 'DocumentMode.GRAYSCALE' }, ChangeMode: names('RGB'), BitsPerChannelType: names('EIGHT'), Extension: names('LOWERCASE'), NewDocumentMode: names('RGB'), DocumentFill: names('WHITE'), TIFFEncoding: names('TIFFLZW'),
    PNGSaveOptions: options('PNGSaveOptions', 'interlaced'), JPEGSaveOptions: options('JPEGSaveOptions', 'quality', 'embedColorProfile'), PhotoshopSaveOptions: options('PhotoshopSaveOptions', 'layers', 'embedColorProfile'), TiffSaveOptions: options('TiffSaveOptions', 'layers', 'imageCompression'), PDFSaveOptions: options('PDFSaveOptions', 'layers', 'preserveEditing', 'view') };
  const plain = l => ({ ten: l.name, ma: l.id, kieu: l.type || 'NHOM', khung: l.bounds.map(n), duc: l.opacity, tron: l.blendMode, hien: l.visible, kep: l.grouped, log: l.log, chu: l.textItem && l.textItem.text, font: l.textItem && l.textItem.face, co: l.textItem && l.textItem.points, neo: l.textItem && l.textItem.at, mau: l.textItem && l.textItem.color.parts, con: (l.items || []).map(plain) });
  return { T, see: () => ({ hoi: app.displayDialogs, don_vi: [app.preferences.rulerUnits, app.preferences.typeUnits], docs: app.docs.map(d => ({ ten: d.name, sach: d.saved, co: [d.w, d.h], buoc: d.steps, lop: d.items.map(plain) })), dang: app.front && app.front.name }), set: (path, value) => { const doc = app.front; if (path === 'saved') doc.saved = value; else doc[path] = value; } };
}

const world = kind === 'illus' ? illustrator() : photoshop();
// strict: tên thuộc tính lạ thì báo. Lớp tạo bằng new cũng phải bọc
const sandbox = {};
for (const [name, value] of Object.entries(world.T)) {
  sandbox[name] = typeof value === 'function' && value.prototype && /^class/.test(String(value)) && value !== File && !/UnitValue|Desc|List/.test(value.name) ? new Proxy(value, { construct: (C, args) => strict(new C(...args)) }) : strict(value);
}
const context = vm.createContext(sandbox);
const GONE = { 'Array.prototype': 'indexOf lastIndexOf forEach map filter reduce some every includes find findIndex fill flat', 'String.prototype': 'trim includes startsWith endsWith repeat padStart padEnd', Object: 'keys assign entries', Array: 'isArray', Date: 'now', Number: 'isInteger', 'Function.prototype': 'bind', globalThis: 'JSON Map Set Promise Symbol Proxy' };
vm.runInContext(Object.entries(GONE).map(([from, list]) => list.split(' ').map(name => `delete ${from}.${name};`).join('')).join(''), context);
readline.createInterface({ input: process.stdin }).on('line', line => {
  const given = JSON.parse(line);
  let answer;
  if (given.xem) answer = world.see();
  else if (given.dat) { world.set(...given.dat); answer = true; } else {
    try { answer = { duoc: String(vm.runInContext(given.ma, context)) }; } catch (e) { answer = { hong: String(e && e.stack || e) }; }
  }
  process.stdout.write(JSON.stringify(answer) + '\n');
});
