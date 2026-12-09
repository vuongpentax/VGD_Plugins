import sys, os, cairosvg
out = sys.argv[1]
T = {
 'dark': dict(page='#191A1B', panel='#222426', line='#393B3D', text='#F1EDE8', muted='#B4ADA6', o='#F1EDE6', a='#B48963',
              top='#292B2D', left='#222426', right='#343638', inner='#191A1B'),
 'light': dict(page='#F3F1ED', panel='#FFFFFF', line='#DED9D2', text='#282522', muted='#726C65', o='#292B2D', a='#B48963',
              top='#FFFFFF', left='#E9E4DC', right='#F3F0EA', inner='#D6D0C6'),
}
A='fill="none" stroke-linecap="round" stroke-linejoin="round"'
def logo(t):
    c=T[t]
    # hình khối VGD (lưới 180), có tô mảng theo bảng màu Center
    return f'''<path d="M90 18 27 54 90 89Z" fill="{c['top']}"/>
<path d="M90 18 153 54 90 89Z" fill="{c['a']}"/>
<path d="M27 54 90 89V162L27 126Z" fill="{c['left']}"/>
<path d="M90 89 153 54V101C153 129 126 149 90 162Z" fill="{c['right']}"/>
<path d="M53 99 90 120V162L53 141Z" fill="{c['inner']}"/>
<path d="M53 131 90 152V162L53 141Z" fill="{c['a']}"/>
<g {A} stroke="{c['o']}" stroke-width="6"><path d="M90 18 27 54V126L90 162C126 149 153 129 153 101V54Z"/>
<path d="M90 18V89L153 54M27 54 90 89V162M53 99V141L90 162M53 99 90 120V152"/></g>'''
def icon(name,t):
    c=T[t]; o=f'stroke="{c["o"]}" stroke-width="1.8" {A}'; a=f'stroke="{c["a"]}" stroke-width="1.8" {A}'
    d={
     'bim':f'<path {o} d="M3.5 10 12 3.5l8.5 6.5v11h-17z"/><path {a} d="M10.5 11.8h5.7M10.5 14.6h5.7M10.5 17.4h5.7M7.6 11.8h.01M7.6 14.6h.01M7.6 17.4h.01"/>',
     'rename':f'<rect {o} x="2.5" y="5.5" width="19" height="13" rx="2"/><path {o} d="M6 12h4.5"/><path {a} d="M15 8.5v7m-1.7-7h3.4m-3.4 7h3.4"/>',
     'tag':f'<path {o} d="M13 3.5h6a1.5 1.5 0 0 1 1.5 1.5v6l-8.9 8.9a1.6 1.6 0 0 1-2.2 0l-5.3-5.3a1.6 1.6 0 0 1 0-2.2z"/><circle {a} cx="16.3" cy="7.7" r="1.4"/><path {a} d="M7.6 11.9l4.5 4.5"/>',
     'scan':f'<path {o} d="M3.5 4.5h11v15h-11zM6.5 8h5m-5 3h5m-5 3h3"/><circle {a} cx="18.2" cy="16.4" r="2.5"/><path {a} d="m20 18.2 1.7 1.7"/>',
    }[name]
    return d
def svg_logo(t,size=180):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 180 180">{logo(t)}</svg>'
def svg_icon(name,t,size=24):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 24 24">{icon(name,t)}</svg>'
os.makedirs(out+'/svg',exist_ok=True)
for t in T:
    open(f'{out}/svg/vgd_logo_{t}.svg','w').write(svg_logo(t))
    for n in ('bim','rename','tag','scan'):
        open(f'{out}/svg/bim_{n}_{t}.svg','w').write(svg_icon(n,t))
# bảng xem trước
W,H=1500,1010; parts=[]
parts.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="DejaVu Sans, sans-serif"><rect width="{W}" height="{H}" fill="#14100e"/>')
parts.append(f'<text x="40" y="52" font-size="26" font-weight="700" fill="#B48963">VGD · Logo chính và icon VGD BIM · bản xem trước</text>')
parts.append(f'<text x="40" y="78" font-size="14" fill="#B4ADA6">Màu theo chuẩn: nét chính #292B2D / #F1EDE6, điểm nhấn nâu đồng #B48963. Cột trái nền tối, cột phải nền sáng.</text>')
for i,t in enumerate(('dark','light')):
    c=T[t]; x0=40+i*730; y0=100; w=700
    parts.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{H-y0-40}" rx="14" fill="{c["page"]}" stroke="{c["line"]}"/>')
    parts.append(f'<text x="{x0+24}" y="{y0+36}" font-size="13" font-weight="700" letter-spacing="2" fill="#B48963">{"NỀN TỐI" if t=="dark" else "NỀN SÁNG"}</text>')
    # logo lớn + nhỏ
    parts.append(f'<g transform="translate({x0+24},{y0+60}) scale(1.35)">{logo(t)}</g>')
    parts.append(f'<text x="{x0+290}" y="{y0+120}" font-size="20" font-weight="700" fill="{c["text"]}">Logo VGD</text>')
    parts.append(f'<text x="{x0+290}" y="{y0+146}" font-size="13" fill="{c["muted"]}">Giữ hình khối đã chốt, tô thêm</text>')
    parts.append(f'<text x="{x0+290}" y="{y0+166}" font-size="13" fill="{c["muted"]}">các mặt phẳng theo bảng màu</text>')
    parts.append(f'<text x="{x0+290}" y="{y0+186}" font-size="13" fill="{c["muted"]}">của logo Center.</text>')
    for k,s in enumerate((64,32,24,16)):
        parts.append(f'<g transform="translate({x0+290+k*95},{y0+215}) scale({s/180})">{logo(t)}</g><text x="{x0+290+k*95}" y="{y0+300}" font-size="11" fill="{c["muted"]}">{s}px</text>')
    # icon BIM
    yb=y0+330
    parts.append(f'<text x="{x0+24}" y="{yb}" font-size="13" font-weight="700" letter-spacing="2" fill="#B48963">VGD BIM · BIỂU TƯỢNG VÀ CÔNG CỤ</text>')
    items=[('bim','Biểu tượng chính','Thông tin mô hình: ngôi nhà + danh sách dữ liệu'),('rename','Đổi tên','Khung tên + con trỏ gõ chữ'),('tag','Soạn tag','Thẻ tag có lỗ treo'),('scan','Quét / kiểm tra','Tài liệu + kính lúp')]
    for k,(n,t1,t2) in enumerate(items):
        yy=yb+20+k*128
        parts.append(f'<rect x="{x0+24}" y="{yy}" width="{w-48}" height="112" rx="10" fill="{c["panel"]}" stroke="{c["line"]}"/>')
        parts.append(f'<g transform="translate({x0+44},{yy+16}) scale(3.5)">{icon(n,t)}</g>')
        parts.append(f'<text x="{x0+150}" y="{yy+38}" font-size="17" font-weight="700" fill="{c["text"]}">{t1}</text>')
        parts.append(f'<text x="{x0+150}" y="{yy+60}" font-size="12.5" fill="{c["muted"]}">{t2}</text>')
        for j,s in enumerate((32,24,16)):
            parts.append(f'<g transform="translate({x0+150+j*60},{yy+72}) scale({s/24})">{icon(n,t)}</g>')
        parts.append(f'<text x="{x0+150+3*60+8}" y="{yy+92}" font-size="11" fill="{c["muted"]}">32 / 24 / 16 px</text>')
parts.append('</svg>')
open(out+'/preview.svg','w').write('\n'.join(parts))
cairosvg.svg2png(url=out+'/preview.svg',write_to=out+'/vgd_logo_bim_xem_truoc.png')
