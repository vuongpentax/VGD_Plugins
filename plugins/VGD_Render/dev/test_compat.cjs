// Kiểm tra mã giao diện chạy được trên Chromium 88 (trình duyệt của SketchUp 2022 / 2023) mà không cần dịch lại:
// esbuild dịch về chrome88 phải cho kết quả GIỐNG HỆT bản không dịch (nghĩa là không có cú pháp / CSS mới hơn).
// Cần esbuild: cd dev/three_bundle && npm ci. Chạy từ plugins/VGD_Render: node dev/test_compat.cjs
const fs = require('fs');
const path = require('path');
const esbuild = require(path.join(__dirname, 'three_bundle/node_modules/esbuild'));

const ui = path.join(__dirname, '../runtime/vgd_render/ui');
let failed = 0;
function same(file, loader) {
  const code = fs.readFileSync(path.join(ui, file), 'utf8');
  const out = (target) => esbuild.transformSync(code, { loader, target, minify: true }).code;
  const ok = out('chrome88') === out('esnext');
  if (!ok) failed++;
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${file}: không dùng tính năng mới hơn Chromium 88`);
}
same('render.js', 'js');
same('render_camera.js', 'js');
same('../anim/render_views.js', 'js');
same('../anim/render_quality.js', 'js');
same('../anim/render_materials.js', 'js');
same('../anim/render_env.js', 'js');
same('../anim/render_look.js', 'js');
same('../anim/render_lights.js', 'js');
same('../anim/render_output.js', 'js');
same('../anim/render_scatter.js', 'js');
same('dialog.js', 'js');
same('dialog.css', 'css');
same('../vendor/three.bundle.js', 'js');
process.exit(failed ? 1 : 0);
