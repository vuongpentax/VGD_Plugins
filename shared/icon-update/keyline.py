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

ids=list(paths); cols=14; cell=104
for t in ('light','dark'):
    c=T[t]; rows=(len(ids)+cols-1)//cols; W=cols*cell+40; H=rows*cell+40
    s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><rect width="{W}" height="{H}" fill="{c["page"]}"/>']
    for n,i in enumerate(ids):
        x=20+(n%cols)*cell+4; y=20+(n//cols)*cell+4
        s.append(f'<rect x="{x}" y="{y}" width="96" height="96" fill="none" stroke="{c["line"]}"/><rect x="{x+8}" y="{y+8}" width="80" height="80" fill="none" stroke="#B48963" stroke-opacity=".45" stroke-dasharray="3 3"/>')
        s.append(f'<g transform="translate({x},{y}) scale(4)">{style(paths[i],c)}</g>')
    s.append('</svg>')
    open(f'{out}_{t}.svg','w').write(''.join(s)); cairosvg.svg2png(url=f'{out}_{t}.svg',write_to=f'{out}_{t}.png')
