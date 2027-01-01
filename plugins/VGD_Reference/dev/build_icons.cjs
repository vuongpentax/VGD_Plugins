const fs=require('fs'),path=require('path');
const root=path.resolve(__dirname,'..');
const version=fs.readFileSync(path.join(root,'runtime','vgd_reference.rb'),'utf8').match(/extension\.version = '([^']+)'/)[1];
const folder=path.join(root,'runtime','vgd_reference','assets','toolbar');
// Icon ảnh tham chiếu theo bộ icon chung (id `ref` trong shared/VGD_ICON_SYSTEM_PREVIEW.html): nét 1,0, nhấn #B48963.
// Màu ghi trực tiếp trên từng phần tử (SketchUp trên Windows không đọc class/biến CSS).
const colors={light:'#292B2D',dark:'#F1EDE6'},accent='#B48963';
const glyph=outline=>`<g transform="translate(0.356 0.936) scale(0.966)"><path d="m5.5 17 3-3 2.4 2 2-2 1.6 1.6M16.5 8.5 18 6.5" stroke-width="1.035" stroke-linecap="round" stroke-linejoin="round" stroke="${accent}" fill="none"/><circle cx="19" cy="5" r="1.6" stroke-width="1.035" stroke-linecap="butt" stroke-linejoin="round" stroke="${outline}" fill="${accent}"/><path d="M3.5 8.5h13v11h-13z" stroke-width="1.035" stroke-linecap="round" stroke-linejoin="round" stroke="${outline}" fill="none"/></g>`;
fs.mkdirSync(folder,{recursive:true});
for(const theme of ['light','dark']){
  const name=theme==='light'?'vgd_reference.svg':'vgd_reference_dark.svg';
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">${glyph(colors[theme])}</svg>
`;
  fs.writeFileSync(path.join(folder,name),svg);
}
const manifest={
  schema_version:1,plugin:'VGD Reference',version,
  rules:'shared/VGD_ICON_SYSTEM_RULES.md',reference:'shared/VGD_ICON_SYSTEM_PREVIEW.html',
  view_box:'0 0 24 24',stroke_width:1.0,linecap:'round',linejoin:'round',transparent:true,
  preview_sizes:[16,24,32],
  colors:{light:{outline:colors.light,accent,toolbar:'#D8D7D4'},dark:{outline:colors.dark,accent,toolbar:'#292B2D'}},
  icons:{reference:{meaning:'Ảnh tham chiếu được ghim trên khung nhìn',files:{light:'vgd_reference.svg',dark:'vgd_reference_dark.svg'}}},
  theme_policy:{manager:{default:'light',preferences_section:'VGD.Reference',preferences_key:'ManagerTheme',values:['light','dark'],setting:'Nút đổi giao diện sáng/tối trong bảng quản lý'},native_toolbar:{default:'light',setting:'fixed icon; independent of manager theme'}}
};
fs.writeFileSync(path.join(folder,'icon_manifest.json'),JSON.stringify(manifest,null,2)+'\n');
console.log('Generated VGD Reference SVG pair and manifest for '+version);
