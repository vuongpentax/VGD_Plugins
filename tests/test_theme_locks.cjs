// Kiểm tra khóa chuột phải và khóa bôi chữ của theme chung trên mọi hộp thoại dùng theme chung (chạy từ gốc repo):
//   node tests/test_theme_locks.cjs        (cần Playwright; đặt VGD_PLAYWRIGHT_MODULE=<đường dẫn> nếu không require('playwright') được)
// Mỗi hộp thoại mở bằng file:// trong Chromium (không có SketchUp), nên chỉ kiểm hành vi của trang:
//  - chuột phải trên nền trang bị chặn (preventDefault), trong ô nhập thì KHÔNG chặn (giữ Sao chép / Dán);
//  - body không bôi chữ được, ô nhập vẫn bôi được.
// Không thay cho thử trong SketchUp thật.
const path = require('path');
const fs = require('fs');
const { chromium } = require(process.env.VGD_PLAYWRIGHT_MODULE || 'playwright');

const ROOT = path.resolve(__dirname, '..');
const DIALOGS = [
  'plugins/VGD_BIM/runtime/vgd_bim/html/index.html',
  'plugins/VGD_BIM/runtime/vgd_bim/html/rename.html',
  'plugins/VGD_Cabinet_Draw/runtime/vgd_cabinet_draw/dialog.html',
  'plugins/VGD_Center/vgd_center/dialog.html',
  'plugins/VGD_Dim/runtime/vgd_dim/dialog.html',
  'plugins/VGD_Diagram/runtime/vgd_diagram/ui/dialog.html',
  'plugins/VGD_Image_Importer/runtime/vgd_image_importer/dialog.html',
  'plugins/VGD_Library/runtime/vgd_library/dialog.html',
  'plugins/VGD_Library/runtime/vgd_library/seamless.html',
  'plugins/VGD_Package/vgd_package/ui/dialog.html',
  'plugins/VGD_Reference/runtime/vgd_reference/ui/web/index.html',
  'plugins/VGD_Scenes/runtime/vgd_scenes/dialog.html',
  'plugins/VGD_Structure/runtime/vgd_structure/html/index.html',
  'plugins/VGD_Transform/runtime/vgd_transform/html/index.html',
];

// Ngoại lệ đã biết (in ra rõ, không tính đạt hay lỗi): hộp thoại tự chặn chuột phải cả trong ô nhập bằng mã riêng.
// VGD Diagram đang tạm dừng nên chưa sửa; gỡ khỏi danh sách này khi sửa xong.
const INPUT_MENU_EXCEPTIONS = ['plugins/VGD_Diagram/runtime/vgd_diagram/ui/dialog.html'];

(async () => {
  const browser = await chromium.launch();
  let pass = 0;
  const failures = [];
  const check = (name, ok, detail) => {
    if (ok) { pass += 1; console.log('OK   ' + name); } else { failures.push(name); console.log('FAIL ' + name + (detail ? ' ' + detail : '')); }
  };
  for (const relative of DIALOGS) {
    const file = path.join(ROOT, relative);
    if (!fs.existsSync(file)) { check(relative + ': file có tồn tại', false); continue; }
    const page = await browser.newPage();
    await page.goto('file://' + file);
    await page.waitForTimeout(200);
    const info = await page.evaluate(() => {
      const fire = (target) => {
        const event = new MouseEvent('contextmenu', { bubbles: true, cancelable: true, clientX: 5, clientY: 5 });
        target.dispatchEvent(event);
        return event.defaultPrevented;
      };
      const field = document.querySelector('input:not([type=checkbox]):not([type=radio]):not([type=range]):not([type=button]), textarea');
      return {
        body: fire(document.body),
        field: field ? fire(field) : null,
        bodySelect: getComputedStyle(document.body).userSelect,
        fieldSelect: field ? getComputedStyle(field).userSelect : null,
      };
    });
    check(relative + ': chuột phải trên nền trang bị chặn', info.body === true, JSON.stringify(info));
    check(relative + ': body không bôi chữ được (user-select: none)', info.bodySelect === 'none', JSON.stringify(info));
    if (info.field === null) {
      console.log('SKIP ' + relative + ': không có ô nhập sẵn trong trang (ô tạo động chưa kiểm)');
    } else {
      if (INPUT_MENU_EXCEPTIONS.includes(relative) && info.field === true) {
        console.log('BIẾT TRƯỚC ' + relative + ': chuột phải trong ô nhập bị chặn bởi mã riêng của plugin (ngoại lệ đã ghi, chưa sửa)');
      } else {
        check(relative + ': chuột phải trong ô nhập KHÔNG bị chặn (giữ Sao chép / Dán)', info.field === false, JSON.stringify(info));
      }
      check(relative + ': ô nhập vẫn bôi chữ được (user-select: text)', info.fieldSelect === 'text', JSON.stringify(info));
    }
    await page.close();
  }
  await browser.close();
  console.log(failures.length ? 'CÓ ' + failures.length + ' LỖI' : 'TẤT CẢ ĐẠT (' + pass + ')');
  process.exit(failures.length ? 1 : 0);
})();
