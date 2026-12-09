import re,sys,os,io,cairosvg
src=open('/tmp/gen/sheet.py').read().split("ids=list(paths)")[0]
sys.argv=['x','shared/VGD_ICON_SYSTEM_PREVIEW.html','/tmp/work/_u']; g={}; exec(src,g); paths=g['paths']; style=g['style']; c=g['T']['light']
M='/tmp/mat2/'
rows=[
('VGD DIM',[('dim','Bảng Dim',['straighten','architecture']),('smart','Smart Dim',['design_services','square_foot'])]),
('VGD CABINET',[('cabinet','Dựng tủ',['shelves','dresser','kitchen','door_front']),('explode','Rã nhóm tủ',['ungroup','unfold_more']),('untag','Dọn tag con',['label_off','delete_sweep','sell'])]),
('VGD CABINET DRAW',[('cd_box','Box → Board',['inventory_2','deployed_code']),('cd_panel','Chia đợt / vách',['horizontal_split','splitscreen']),('cd_door','Cánh tủ',['door_front','door_open','door_sliding']),('cd_drawer','Ngăn kéo',['inbox','dresser']),('cd_resize','Scale VGD',['open_in_full','aspect_ratio','zoom_out_map']),('cd_sweep','Quét & dời tấm',['drag_pan','open_with','pan_zoom']),('cd_pick','VGD Chọn',['ads_click','touch_app','near_me']),('cd_settings','Setting',['tune','settings'])]),
('VGD LIBRARY',[('library','Thư viện vật liệu',['texture','palette','layers']),('models','Thư viện model',['deployed_code','chair','category']),('reapply','Tô lại vật liệu',['format_paint','imagesearch_roller','brush']),('rotate','Xoay map 90°',['rotate_90_degrees_cw','rotate_right']),('rotateface','Xoay map từng mặt',['3d_rotation','view_in_ar_new']),('random','Xoay ngẫu nhiên',['casino','shuffle']),('shuffle','Dịch vân ngẫu nhiên',['open_with','shuffle']),('swap','Thay nhanh vật liệu',['swap_horiz','find_replace','published_with_changes']),('replace','Thay nhanh đối tượng',['sync_alt','find_replace']),('clear','Xóa vật liệu',['ink_eraser']),('autoscale','Auto Scale',['fit_screen','aspect_ratio']),('restore','Phục hồi map',['history','undo']),('audit','Kiểm tra map lồng',['fact_check','rule','content_paste_search']),('flow','Flowmap',['water','waves','air']),('trace','Convert line',['polyline','timeline','draw']),('seamless','Map seamless',['grid_on','wallpaper','background_grid_small']),('aux','Xuất ảnh phụ',['ios_share','photo_library']),('refresh','Cập nhật danh mục',['sync','refresh'])]),
('VGD IMAGE IMPORTER / SCENES',[('import','Nhập ảnh / texture',['add_photo_alternate']),('camera','Mở VGD Scenes',['photo_camera']),('views','Tạo 4 góc nhìn',['grid_view','view_quilt','dashboard']),('updateview','Lưu / cập nhật view',['bookmark','photo_camera']),('copy','Copy camera',['content_copy']),('paste','Paste camera',['content_paste'])]),
('VGD BIM / REFERENCE / DIAGRAM',[('bim','Thông tin mô hình',['info','home_work','apartment']),('rename','Đổi tên',['edit','drive_file_rename_outline']),('tag','Soạn tag',['sell','label']),('bim_sample','Hút tag',['colorize']),('bim_paint','Đổ tag',['format_color_fill','format_paint']),('bim_qty','Bảng khối lượng',['table_chart','calculate','table_edit']),('scan','Quét / kiểm tra',['document_scanner','find_in_page','fact_check']),('ref','Ảnh tham chiếu',['push_pin','pinboard']),('diagram','Sơ đồ cây lắp ráp',['account_tree','schema','lan'])]),
('VGD STRUCTURE / TRANSFORM',[('st_grid','Lưới trục',['grid_4x4','grid_goldenratio']),('st_column','Vẽ cột',['view_column']),('st_beam','Vẽ dầm',['horizontal_rule']),('st_slab','Vẽ sàn',['layers']),('st_footing','Vẽ móng',['foundation']),('st_stair','Vẽ thang',['stairs']),('st_door','Vẽ cửa đi',['door_front']),('st_window','Vẽ cửa sổ',['window']),('tf_move','Dời',['open_with','drag_pan']),('tf_rotate','Xoay',['3d_rotation','rotate_right']),('tf_scale','Scale',['aspect_ratio','open_in_full'])]),
]
def mat(n):
    f=M+n+'.svg'
    if not os.path.exists(f): return None
    return open(f).read().replace('<svg ','<svg width="24" height="24" fill="#292B2D" ',1)
def inner(svg): return re.search(r'<svg[^>]*>(.*)</svg>',svg,re.S).group(1)
parts=[rows[:3],rows[3:5],rows[5:]]
for pi,part in enumerate(parts):
    items=[(g_,t) for g_,ts in part for t in ts]
    n_rows=sum(len(ts) for _,ts in part)+len(part)
    rh=96; W=1200; H=n_rows*rh+40
    s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="DejaVu Sans"><rect width="{W}" height="{H}" fill="#F3F1ED"/>']
    y=20
    for gname,ts in part:
        s.append(f'<text x="24" y="{y+40}" font-size="15" font-weight="700" letter-spacing="2" fill="#B48963">{gname}</text>'); y+=rh*0+56
        for i,name,cands in ts:
            s.append(f'<rect x="16" y="{y}" width="{W-32}" height="{rh-8}" rx="10" fill="#FFFFFF" stroke="#DED9D2"/>')
            s.append(f'<text x="30" y="{y+30}" font-size="14" font-weight="700" fill="#282522">{name.replace("&","&amp;")}</text>')
            s.append(f'<text x="30" y="{y+50}" font-size="11" fill="#726C65">icon VGD hiện tại</text>')
            s.append(f'<g transform="translate(250,{y+10}) scale(3)">{style(paths[i],c)}</g>')
            s.append(f'<text x="360" y="{y+50}" font-size="11" fill="#726C65">Material:</text>')
            x=440
            for cn in cands:
                m=mat(cn)
                if not m: continue
                s.append(f'<g transform="translate({x},{y+10}) scale(3)"><svg width="24" height="24" viewBox="0 -960 960 960" fill="#292B2D">{inner(m)}</svg></g>')
                s.append(f'<text x="{x}" y="{y+86}" font-size="10" fill="#726C65">{cn}</text>')
                x+=170
            y+=rh
        y+=0
    s.append('</svg>')
    out=f'/tmp/work/mat_{pi+1}'
    open(out+'.svg','w').write(''.join(s)); cairosvg.svg2png(url=out+'.svg',write_to=out+'.png'); print(out,W,H)
