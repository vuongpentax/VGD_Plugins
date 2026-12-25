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
import 'core-js/actual/structured-clone';
import { WorkerMessageHandler } from 'pdfjs-dist/legacy/build/pdf.worker.mjs';
import 'pdfjs-dist/legacy/build/pdf.mjs';

globalThis.pdfjsWorker = { WorkerMessageHandler };
window.vgdPdf = globalThis.pdfjsLibPromise;
