// Trang của khung chat mở từ file://, nơi trình duyệt không cho tạo worker, nên phần đọc PDF nạp chung và chạy ngay trong trang
// pdf.js cần vài hàm mà Chrome 88 (SketchUp 2022, 2023) chưa có. Phải nạp trước pdf.js
import 'core-js/actual/array/at';
import 'core-js/actual/array/find-last';
import 'core-js/actual/array/find-last-index';
import 'core-js/actual/string/at';
import 'core-js/actual/typed-array/at';
import 'core-js/actual/typed-array/find-last';
import 'core-js/actual/object/has-own';
import 'core-js/actual/promise/with-resolvers';
import { WorkerMessageHandler } from 'pdfjs-dist/legacy/build/pdf.worker.mjs';
import 'pdfjs-dist/legacy/build/pdf.mjs';

// Chrome 88 chưa có structuredClone. Bản của core-js đụng với phần có sẵn trong pdf.js (gọi nhau mãi), nên chép tay các loại dữ liệu mà
// pdf.js gửi giữa hai nửa của nó. Phải đặt sau khi pdf.js đã nạp, vì lúc nạp nó dò xem trình duyệt có hàm này không
function copy(value, seen = new Map()) {
  if (value === null || typeof value !== 'object') return value;
  if (seen.has(value)) return seen.get(value);
  if (value instanceof ArrayBuffer) return value.slice(0);
  if (ArrayBuffer.isView(value)) return value instanceof DataView ? new DataView(value.buffer.slice(0), value.byteOffset, value.byteLength) : value.slice();
  if (value instanceof Date) return new Date(value.getTime());
  const kind = Object.getPrototypeOf(value);
  const out = Array.isArray(value) ? [] : value instanceof Map ? new Map() : value instanceof Set ? new Set() : kind === null || kind === Object.prototype ? {} : null;
  // Ảnh đã giải mã, lỗi: dùng chung, vì hai nửa chạy trong cùng một trang
  if (!out) return value;
  seen.set(value, out);
  if (out instanceof Map) value.forEach((v, k) => out.set(copy(k, seen), copy(v, seen)));
  else if (out instanceof Set) value.forEach(v => out.add(copy(v, seen)));
  else Object.keys(value).forEach(k => { out[k] = copy(value[k], seen); });
  return out;
}
if (!globalThis.structuredClone) globalThis.structuredClone = value => copy(value);

globalThis.pdfjsWorker = { WorkerMessageHandler };
window.vgdPdf = globalThis.pdfjsLibPromise;
