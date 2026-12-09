import re,sys,io,cairosvg
from PIL import Image
src=open('/tmp/gen/sheet.py').read().split("ids=list(paths)")[0]
sys.argv=['x',sys.argv[1],'/tmp/work/_unused']
exec(src)
c=T['light']
res={}
for k,v in paths.items():
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="960" height="960" viewBox="0 0 24 24">{style(v,c)}</svg>'
    png=cairosvg.svg2png(bytestring=svg.encode())
    im=Image.open(io.BytesIO(png)).convert('RGBA'); bb=im.split()[3].point(lambda a:255 if a>8 else 0).getbbox()
    x0,y0,x1,y1=[b/40 for b in bb]; res[k]=(x0,y0,x1,y1)
for k,(x0,y0,x1,y1) in res.items(): print(f'{k:12s} w={x1-x0:5.1f} h={y1-y0:5.1f} cx={(x0+x1)/2:5.1f} cy={(y0+y1)/2:5.1f}')
