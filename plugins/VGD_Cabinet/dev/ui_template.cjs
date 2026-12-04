// Nhúng bộ theme chung vào mẫu HTML giống UIRenderer (Ruby): test chạy trang bằng trình duyệt thường, không có UIRenderer.
// dev/test_theme.cjs so kết quả của file này với UIRenderer thật, để hai bên không lệch nhau.
const fs=require('fs'),path=require('path');
const THEME_DIR=path.resolve(__dirname,'../runtime/vgd_cabinet/vgd-theme');
const read=name=>fs.readFileSync(path.join(THEME_DIR,name),'utf8');
const themeCss=()=>read('vgd-theme.css').replace(/url\("fonts\/([^"\/]+\.woff2)"\)/g,(_,font)=>`url("data:font/woff2;base64,${fs.readFileSync(path.join(THEME_DIR,'fonts',font)).toString('base64')}")`);
exports.inlineTheme=html=>html
  .replace('#{vgd_theme_css}',()=>themeCss())
  .replace('#{vgd_controls_css}',()=>read('vgd-controls.css'))
  .replace('#{vgd_theme_js}',()=>read('vgd-theme.js'));
