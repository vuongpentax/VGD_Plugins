// Trang của khung chat mở từ file://, nơi trình duyệt không cho tạo worker, nên phần đọc PDF nạp chung và chạy ngay trong trang
import { WorkerMessageHandler } from 'pdfjs-dist/legacy/build/pdf.worker.mjs';
import 'pdfjs-dist/legacy/build/pdf.mjs';

globalThis.pdfjsWorker = { WorkerMessageHandler };
window.vgdPdf = globalThis.pdfjsLibPromise;
