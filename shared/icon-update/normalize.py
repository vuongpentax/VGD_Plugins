import re,sys,io,cairosvg
from PIL import Image
path=sys.argv[1]
html=open(path).read()
src=open('/tmp/gen/sheet.py').read().split("ids=list(paths)")[0]
sys.argv=['x',path,'/tmp/work/_unused']; g={}
exec(src,g); paths=g['paths']; style=g['style']; c=g['T']['light']
TARGET=17.0; MAXD=20.0
def bbox(v):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="960" height="960" viewBox="0 0 24 24">{style(v,c)}</svg>'
    im=Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode()))).convert('RGBA')
    bb=im.split()[3].point(lambda a:255 if a>8 else 0).getbbox(); return [b/40 for b in bb]
EL=re.compile(r'<g[^>]*>.*?</g>|<[a-z]+[^>]*/>',re.S)
def comp(tag,s):
    # chỉnh bề dày nét để sau khi scale vẫn đúng như cũ
    m=re.search(r'style="([^"]*)"',tag)
    if m:
        st=m.group(1)
        if 'stroke-width' in st:
            st=re.sub(r'stroke-width:([\d.]+)',lambda x:'stroke-width:%s'%fmt(float(x.group(1))/s),st)
        else: st=st.rstrip(';')+';stroke-width:%s'%fmt(1/s)
        return tag.replace(m.group(0),'style="%s"'%st)
    return re.sub(r'^(<[a-z]+)',lambda x:x.group(1)+' style="stroke-width:%s"'%fmt(1/s),tag)
def fmt(x): return ('%.3f'%x).rstrip('0').rstrip('.')
def wrap(k,v):
    if k=='center': pass
    x0,y0,x1,y1=bbox(v); w,h=x1-x0,y1-y0; cx,cy=(x0+x1)/2,(y0+y1)/2
    s=min(TARGET/(w*h)**.5, MAXD/max(w,h))
    if abs(s-1)<0.04 and abs(cx-12)<0.4 and abs(cy-12)<0.4: return v,(w,h,1,0)
    parts=EL.findall(v); assert ''.join(parts)==v,k
    def inner(e):
        if k=='center': return e
        if e.startswith('<g'):
            m=re.match(r'(<g[^>]*>)(.*)(</g>)$',e,re.S)
            kids=EL.findall(m.group(2))
            return m.group(1)+''.join(comp(x,s) for x in kids)+m.group(3)
        return comp(e,s)
    body=''.join(inner(e) for e in parts)
    tx,ty=12-s*cx,12-s*cy
    return f'<g transform="translate({fmt(tx)} {fmt(ty)}) scale({fmt(s)})">{body}</g>',(w,h,s,1)
log=[]
def fix_dict(m):
    k=m.group(1); v,info=wrap(k,m.group(2)); log.append((k,)+info); return k+':`'+v+'`,'
def fix_ext(m):
    k=m.group(1); v,info=wrap(k,m.group(2)); log.append((k,)+info); return 'paths.'+k+'=`'+v+'`;'
html=re.sub(r'^(\w+):`(.*?)`,?$',fix_dict,html,flags=re.M)
html=re.sub(r'^paths\.(\w+)=`(.*?)`;$',fix_ext,html,flags=re.M)
open(path,'w').write(html)
for k,w,h,s,ch in log:
    if ch: print(f'{k:12s} {w:5.1f}x{h:5.1f} -> scale {s:.2f}')
print(len(log),sum(1 for l in log if l[4]),'đã chỉnh')
