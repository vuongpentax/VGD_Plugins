// Dựng runtime/vgd_claude_chat/ui/vendor/pdf.bundle.js. Đích chrome88 = trình duyệt của SketchUp 2022/2023 (CEF 88).
import { build } from 'esbuild';
import { readFileSync, copyFileSync, mkdirSync } from 'node:fs';

const out = new URL('../../runtime/vgd_claude_chat/ui/vendor/', import.meta.url);
const versionOf = name => JSON.parse(readFileSync(new URL(`node_modules/${name}/package.json`, import.meta.url))).version;
const version = versionOf('pdfjs-dist');
// pdf.mjs chờ (await) ở ngoài cùng, Chrome 88 không hiểu; bỏ chờ ở đó, entry.js tự nhận lời hứa pdfjsLibPromise
const AWAIT = 'await (globalThis.pdfjsLibPromise = __webpack_exports__)';
const noAwait = {
  name: 'no-await',
  setup(b) {
    b.onLoad({ filter: /build[\\/]pdf\.mjs$/ }, ({ path }) => {
      const source = readFileSync(path, 'utf8');
      if (!source.includes(AWAIT)) throw new Error('pdf.mjs đổi cấu trúc, xem lại chỗ await');
      return { contents: source.replace(AWAIT, AWAIT.slice(6)), loader: 'js' };
    });
  }
};
mkdirSync(out, { recursive: true });
await build({
  entryPoints: [new URL('entry.js', import.meta.url).pathname],
  bundle: true,
  plugins: [noAwait],
  minify: true,
  format: 'iife',
  target: 'chrome88',
  // Nhánh chỉ dành cho Node.js, trình duyệt không chạy tới
  external: ['fs', 'http', 'https', 'url', 'canvas', 'path2d', 'module'],
  legalComments: 'none',
  banner: { js: `/* pdf.js ${version} (Apache-2.0, xem PDFJS_LICENSE.txt), core-js ${versionOf('core-js')} (MIT, xem COREJS_LICENSE.txt). Dựng bằng dev/pdf_bundle/build.mjs, không sửa tay. */` },
  outfile: new URL('pdf.bundle.js', out).pathname
});
copyFileSync(new URL('node_modules/pdfjs-dist/LICENSE', import.meta.url), new URL('PDFJS_LICENSE.txt', out));
copyFileSync(new URL('node_modules/core-js/LICENSE', import.meta.url), new URL('COREJS_LICENSE.txt', out));
console.log('pdf.js', version, '->', new URL('pdf.bundle.js', out).pathname);
