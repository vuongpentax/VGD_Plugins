import re,sys,cairosvg
html=open(sys.argv[1]).read(); out=sys.argv[2]
body=html.split('const paths={')[1].split('\n};')[0]+'\n'+'\n'.join(re.findall(r'^paths\.(\w+)=`(.*?)`;$',html,re.M) and ['%s:`%s`,'%m for m in re.findall(r'^paths\.(\w+)=`(.*?)`;$',html,re.M)])
paths={m.group(1):m.group(2) for m in re.finditer(r'^(\w+):`(.*?)`,?$',body,re.M)}
T={'dark':dict(page='#191A1B',panel='#222426',line='#393B3D',text='#F1EDE8',o='#F1EDE6',a='#B48963',top='#292B2D',l='#222426',r='#343638',i='#191A1B'),
   'light':dict(page='#F3F1ED',panel='#FFFFFF',line='#DED9D2',text='#282522',o='#292B2D',a='#B48963',top='#FFFFFF',l='#E9E4DC',r='#F3F0EA',i='#D6D0C6')}
def style(p,c):
    p=p.replace('var(--icon-outline)',c['o']).replace('var(--icon-accent)',c['a'])
    for k,v in (('--center-top',c['top']),('--center-accent',c['a']),('--center-left',c['l']),('--center-right',c['r']),('--center-inner',c['i']),('--logo-top',c['top']),('--logo-left',c['l']),('--logo-right',c['r']),('--logo-inner',c['i'])):
        p=p.replace(f'var({k})',v)
    base=f'stroke-width="1" stroke-linecap="round" stroke-linejoin="round"'
    p=re.sub(r'class="outline"',f'fill="none" stroke="{c["o"]}" {base}',p)
    p=re.sub(r'class="accent"',f'fill="none" stroke="{c["a"]}" {base}',p)
    p=re.sub(r'class="fill-accent"',f'fill="{c["a"]}" stroke="{c["o"]}" stroke-width="1" stroke-linejoin="round"',p)
    p=re.sub(r'class="fill-deep"',f'fill="{c["o"]}" stroke="{c["o"]}" stroke-width="1" stroke-linejoin="round"',p)
    return p
ids=list(paths); cols=8; cell=170; rows=(len(ids)+cols-1)//cols
W=2*cols*cell+60; H=rows*cell+60
s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="DejaVu Sans"><rect width="{W}" height="{H}" fill="#14100e"/>']
for ti,t in enumerate(('dark','light')):
    c=T[t]; x0=20+ti*(cols*cell+20)
    s.append(f'<rect x="{x0}" y="20" width="{cols*cell}" height="{H-40}" rx="12" fill="{c["page"]}"/>')
    for n,i in enumerate(ids):
        x=x0+(n%cols)*cell+20; y=40+(n//cols)*cell
        s.append(f'<g transform="translate({x},{y}) scale(4)">{style(paths[i],c)}</g>')
        s.append(f'<g transform="translate({x+105},{y+10}) scale(1.33)">{style(paths[i],c)}</g><g transform="translate({x+105},{y+50}) scale(1)">{style(paths[i],c)}</g>')
        s.append(f'<text x="{x}" y="{y+118}" font-size="12" fill="{c["text"]}">{i}</text>')
s.append('</svg>')
open(out+'.svg','w').write('\n'.join(s)); cairosvg.svg2png(url=out+'.svg',write_to=out+'.png')
