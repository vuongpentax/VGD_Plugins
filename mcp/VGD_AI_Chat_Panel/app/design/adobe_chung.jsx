// Phần chung chạy trong Illustrator, Photoshop. Ruby (adobe.rb) ghép tệp này với tệp của từng phần mềm rồi gửi vào; tham số là dữ liệu, bot không gửi mã.
// ExtendScript là JavaScript đời ES3: không có JSON, indexOf của mảng, trim. Nó còn tính sai a || b && c và a ? b : c ? d : e khi thiếu dấu ngoặc, nên luôn viết đủ ngoặc.
var MM = 25.4 / 72;

function No(words) { this.vgd = words; }

function no(words) { throw new No(words); }

function quote(text) {
  return '"' + String(text).replace(/[\\"\x00-\x1f\u007f-\uffff]/g, function (c) {
    var code = c.charCodeAt(0).toString(16);
    return '\\u' + '0000'.substring(code.length) + code;
  }) + '"';
}

// Giá trị thành chữ JSON
function pack(value) {
  var parts = [], i;
  if ((value === null) || (value === undefined)) return 'null';
  if (typeof value === 'number') return isFinite(value) ? String(value) : 'null';
  if (typeof value === 'boolean') return String(value);
  if (typeof value !== 'object') return quote(value);
  if (value instanceof Array) {
    for (i = 0; i < value.length; i++) parts.push(pack(value[i]));
    return '[' + parts.join(',') + ']';
  }
  for (i in value) {
    if (value.hasOwnProperty(i) && (value[i] !== undefined)) parts.push(quote(i) + ':' + pack(value[i]));
  }
  return '{' + parts.join(',') + '}';
}

function has(one, name) { return (one[name] !== undefined) && (one[name] !== null) && (one[name] !== ''); }

function need(one, name) {
  if (!has(one, name)) no('thiếu ' + name + '.');
  return one[name];
}

function num(one, name, least) {
  var value = one[name];
  if (typeof value !== 'number') no(name + ' phải là số.');
  if ((least !== undefined) && (value <= least)) no(name + ' phải lớn hơn ' + least + '.');
  return value;
}

function pick(one, name, choices, fallback) {
  var value = has(one, name) ? one[name] : fallback;
  if (!choices.hasOwnProperty(value)) {
    var names = [], key;
    for (key in choices) { if (choices.hasOwnProperty(key)) names.push(key); }
    no(name + ' là ' + names.join(', ') + '.');
  }
  return choices[value];
}

// Hai đối tượng của phần mềm có phải là một. Mỗi lần hỏi phần mềm đưa một vỏ bọc mới, nên so bằng mã, không có mã mới so thẳng
function same(a, b) {
  if (!a || !b) return false;
  if (has(a, 'uuid') && has(b, 'uuid')) return String(a.uuid) === String(b.uuid);
  if ((typeof a.id === 'number') && (typeof b.id === 'number')) return a.id === b.id;
  return a == b;
}

function round(value) { return Math.round(value * 100) / 100; }

function lower(text) { return String(text).toLowerCase(); }

// Chữ có ba kiểu mã: thường, VNI, TCVN3 (adobe.rb đổi sẵn). Font nào dùng kiểu nấy
function codeOf(font) { return (/^vni[\- ]/i).test(font) ? 'vni' : ((/^\.vn/i).test(font) ? 'tcvn' : 'thuong'); }

function wordsFor(words, font) {
  var kind = codeOf(font);
  if (words[kind] === null) no('font ' + font + ' không có đủ chữ để ghi câu này. Hỏi người dùng font khác.');
  return words[kind];
}

function kindOf(style) {
  return { dam: (/bold|black|heavy|đậm/i).test(style) && !(/semi|demi/i).test(style), nghieng: (/italic|oblique/i).test(style) };
}

// Tên font người dùng nói: tên đầy đủ, tên họ, hoặc họ kèm kiểu. fonts: danh sách của phần mềm. Không có thì báo, không thay
function fontOf(fonts, wanted, bold, italic, label) {
  var i, one, family = null, full = null, kin = [], name = lower(wanted), style, best = null;
  for (i = 0; i < fonts.length; i++) {
    one = fonts[i];
    if ((lower(one.family + ' ' + one.style) === name) || (lower(one.name) === name)) { full = one; break; }
    if ((family === null) && (lower(one.family) === name)) family = one.family;
  }
  if (full && !bold && !italic) return full;
  if (full) family = full.family;
  if (family === null) no('máy này không có font "' + wanted + '" trong ' + label + '. Hỏi người dùng font khác, đừng tự thay.');
  for (i = 0; i < fonts.length; i++) {
    one = fonts[i];
    if (one.family !== family) continue;
    style = kindOf(one.style);
    if ((style.dam === (bold === true)) && (style.nghieng === (italic === true))) kin.push(one);
  }
  for (i = 0; i < kin.length; i++) {
    if ((/^(regular|roman|normal|book|bold|italic|oblique|bold ?italic|bold oblique)$/i).test(kin[i].style)) { best = kin[i]; break; }
  }
  if (!best && kin.length) best = kin[0];
  if (!best) no('font "' + family + '" không có kiểu ' + (bold ? 'đậm ' : '') + (italic ? 'nghiêng ' : '') + ((bold || italic) ? '' : 'thường ') + 'trong máy.');
  return best;
}

function fontList(fonts, wanted) {
  var found = [], i, one, words;
  for (i = 0; (i < fonts.length) && (found.length < 60); i++) {
    one = fonts[i];
    words = one.family + ' ' + one.style;
    if ((lower(words) + ' ' + lower(one.name)).indexOf(lower(wanted)) >= 0) found.push(words);
  }
  return found.length ? found : ('không có font nào tên có "' + wanted + '"');
}

// Chạy từng việc, việc nào lỗi thì dừng. Trả về việc đã xong và lời báo lỗi
function steps(list, jobs, done) {
  var i, one;
  for (i = 0; i < list.length; i++) {
    one = list[i];
    try {
      if (!jobs.hasOwnProperty(one.viec)) no('không có việc ' + one.viec + '.');
      done.push(jobs[one.viec](one) || 'xong');
    } catch (e) {
      return { so: i + 1, viec: one.viec, loi: saidOf(e) };
    }
  }
  return null;
}

function saidOf(e) { return (e && e.vgd) ? e.vgd : ('phần mềm báo lỗi: ' + (e && e.message ? e.message : e) + (e && e.line ? ' (dòng ' + e.line + ')' : '')); }

// Cửa vào của mọi lần gọi
function answer(work) {
  try {
    return pack({ duoc: work() });
  } catch (e) {
    return pack({ loi: saidOf(e) });
  }
}
