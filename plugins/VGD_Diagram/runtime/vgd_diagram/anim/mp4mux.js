// Bộ ghép file MP4 (H.264) từ các gói mã hóa của WebCodecs. Thuần: không DOM, không SketchUp. Kiểm thử: node dev/test_mp4mux.cjs.
// Chỉ làm đúng việc cần: một luồng video H.264 (không B-frame), không âm thanh, khung/giây không đổi, moov trước mdat (phát được ngay).
(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.VGDMp4 = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  var NAL_SPS = 7;
  var NAL_PPS = 8;
  var NAL_AUD = 9;

  // Tách luồng Annex B (mã bắt đầu 00 00 01 hoặc 00 00 00 01) thành các NAL, bỏ mã bắt đầu và các byte 0 đệm ở cuối mỗi NAL.
  function splitAnnexB(data) {
    var starts = [];
    for (var i = 0; i + 2 < data.length; i++) {
      if (data[i] === 0 && data[i + 1] === 0 && data[i + 2] === 1) {
        starts.push(i + 3);
        i += 2;
      }
    }
    return starts.map(function (begin, index) {
      var end = index + 1 < starts.length ? starts[index + 1] - 3 : data.length;
      while (end > begin && data[end - 1] === 0) end -= 1;
      return data.subarray(begin, end);
    });
  }

  function concat(parts) {
    var total = 0;
    parts.forEach(function (part) { total += part.length; });
    var out = new Uint8Array(total);
    var at = 0;
    parts.forEach(function (part) { out.set(part, at); at += part.length; });
    return out;
  }

  // avcC (AVCDecoderConfigurationRecord): hồ sơ và mức lấy từ SPS, độ dài NAL 4 byte, một SPS và một PPS.
  function makeAvcC(sps, pps) {
    return concat([
      Uint8Array.from([1, sps[1], sps[2], sps[3], 0xff, 0xe1, sps.length >>> 8, sps.length & 255]), sps,
      Uint8Array.from([1, pps.length >>> 8, pps.length & 255]), pps
    ]);
  }

  function lengthPrefix(nals) {
    return concat(nals.map(function (nal) {
      return concat([Uint8Array.from([(nal.length >>> 24) & 255, (nal.length >>> 16) & 255, (nal.length >>> 8) & 255, nal.length & 255]), nal]);
    }));
  }

  // Chuyển các gói Annex B [{data, key}] thành mẫu MP4 [{data (có tiền tố độ dài), key}] và avcC lấy từ SPS / PPS đầu tiên.
  function fromAnnexB(chunks) {
    if (!chunks.length) throw new Error('Không có gói video nào để ghép.');
    var sps = null;
    var pps = null;
    var samples = chunks.map(function (chunk) {
      var keep = [];
      splitAnnexB(chunk.data).forEach(function (nal) {
        var kind = nal[0] & 31;
        if (kind === NAL_SPS) { if (!sps) sps = nal; } else if (kind === NAL_PPS) { if (!pps) pps = nal; } else if (kind !== NAL_AUD) keep.push(nal);
      });
      return { data: lengthPrefix(keep), key: !!chunk.key };
    });
    if (!sps || !pps) throw new Error('Bộ mã hóa không gửi SPS / PPS nên không dựng được MP4.');
    return { samples: samples, avcC: makeAvcC(sps, pps) };
  }

  function u32(value) { return [(value >>> 24) & 255, (value >>> 16) & 255, (value >>> 8) & 255, value & 255]; }
  function u16(value) { return [(value >>> 8) & 255, value & 255]; }
  function ascii(text) { return [].map.call(text, function (c) { return c.charCodeAt(0); }); }

  function box(kind, parts) {
    var body = concat(parts.map(function (part) { return part instanceof Uint8Array ? part : Uint8Array.from(part); }));
    return concat([Uint8Array.from(u32(body.length + 8).concat(ascii(kind))), body]);
  }

  // Hộp "full" (có phiên bản và cờ).
  function full(kind, parts) { return box(kind, [[0, 0, 0, 0]].concat(parts)); }

  var MATRIX = [].concat(u32(0x10000), u32(0), u32(0), u32(0), u32(0x10000), u32(0), u32(0), u32(0), u32(0x40000000));

  // samples: [{data, key}] đúng thứ tự giải mã, mẫu đầu phải là khung khóa. Thời lượng: mỗi mẫu 1 / fps giây.
  function build(options) {
    var samples = options.samples || [];
    var width = options.width;
    var height = options.height;
    var fps = options.fps;
    var avcC = options.avcC;
    if (!samples.length) throw new Error('Không có mẫu video để ghép.');
    if (!(width > 0 && height > 0 && width % 2 === 0 && height % 2 === 0)) throw new Error('Kích thước video phải là số chẵn dương.');
    if (!(typeof fps === 'number' && fps > 0 && fps <= 1000)) throw new Error('Số khung/giây không hợp lệ.');
    if (!(avcC instanceof Uint8Array) || avcC.length < 7) throw new Error('Thiếu cấu hình H.264 (avcC).');
    if (!samples[0].key) throw new Error('Mẫu đầu tiên phải là khung khóa.');

    var scale = Math.round(fps * 1000); // mỗi mẫu đúng 1000 đơn vị, nên mọi số khung/giây đều chia hết
    var count = samples.length;
    var duration = count * 1000;
    var sizes = [];
    var keys = [];
    samples.forEach(function (sample, index) {
      sizes.push(sample.data.length);
      if (sample.key) keys.push(index + 1);
    });
    var dataLength = sizes.reduce(function (sum, n) { return sum + n; }, 0);

    var ftyp = box('ftyp', [ascii('isom'), u32(512), ascii('isom'), ascii('iso2'), ascii('avc1'), ascii('mp41')]);

    function moov(dataOffset) {
      var mvhd = full('mvhd', [u32(0), u32(0), u32(scale), u32(duration), u32(0x10000), u16(0x100), [0, 0], u32(0), u32(0), MATRIX,
        u32(0), u32(0), u32(0), u32(0), u32(0), u32(0), u32(2)]);
      var tkhd = box('tkhd', [[0, 0, 0, 3], u32(0), u32(0), u32(1), u32(0), u32(duration), u32(0), u32(0), u16(0), u16(0), u16(0), u16(0), MATRIX,
        u32(width * 65536), u32(height * 65536)]);
      var mdhd = full('mdhd', [u32(0), u32(0), u32(scale), u32(duration), u16(0x55c4), u16(0)]);
      var hdlr = full('hdlr', [u32(0), ascii('vide'), u32(0), u32(0), u32(0), ascii('VideoHandler'), [0]]);
      var vmhd = box('vmhd', [[0, 0, 0, 1], u16(0), u16(0), u16(0), u16(0)]);
      var dinf = box('dinf', [full('dref', [u32(1), box('url ', [[0, 0, 0, 1]])])]);
      var avc1 = box('avc1', [[0, 0, 0, 0, 0, 0], u16(1), u16(0), u16(0), u32(0), u32(0), u32(0), u16(width), u16(height), u32(0x480000), u32(0x480000), u32(0), u16(1),
        new Uint8Array(32), u16(0x18), u16(0xffff), box('avcC', [avcC])]);
      var stsd = full('stsd', [u32(1), avc1]);
      var stts = full('stts', [u32(1), u32(count), u32(1000)]);
      var stss = full('stss', [u32(keys.length)].concat(keys.map(u32)));
      var stsc = full('stsc', [u32(1), u32(1), u32(count), u32(1)]);
      var stsz = full('stsz', [u32(0), u32(count)].concat(sizes.map(u32)));
      var stco = full('stco', [u32(1), u32(dataOffset)]);
      var stbl = box('stbl', [stsd, stts, stss, stsc, stsz, stco]);
      var minf = box('minf', [vmhd, dinf, stbl]);
      var mdia = box('mdia', [mdhd, hdlr, minf]);
      return box('moov', [mvhd, box('trak', [tkhd, mdia])]);
    }

    // moov có kích thước cố định (bù đắp chỉ đổi giá trị, không đổi độ dài), nên dựng một lần để biết kích thước rồi dựng lại với bù đắp đúng.
    var moovSize = moov(0).length;
    var offset = ftyp.length + moovSize + 8;
    var mdatHeader = Uint8Array.from(u32(dataLength + 8).concat(ascii('mdat')));
    return concat([ftyp, moov(offset), mdatHeader].concat(samples.map(function (sample) { return sample.data; })));
  }

  return { splitAnnexB: splitAnnexB, makeAvcC: makeAvcC, fromAnnexB: fromAnnexB, build: build };
});
