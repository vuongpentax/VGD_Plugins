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

data_txt=html.split('const data=[')[1].split('\n];')[0]
groups=[]
for l in [x for x in data_txt.split('\n') if x.strip()]:
    m=re.match(r"\['(VGD [^']+)',\[(.*)\]\],?$",l.strip())
    groups.append((m.group(1),re.findall(r"\['(\w+)','([^']*)'\]",m.group(2))))
main=re.findall(r'\["([^"]+)","(\w+)"\]',html.split('const mainVisuals=')[1].split(';')[0])
groups=[('BIỂU TƯỢNG CHÍNH CỦA TỪNG PLUGIN',[(i,n) for n,i in main])]+groups
for t in ('dark','light'):
    c=T[t]; cell=200; cols=7; W=cols*cell+80; y=30; body=[]
    for g,items in groups:
        rows=(len(items)+cols-1)//cols
        h=50+rows*150+20
        body.append(f'<rect x="20" y="{y}" width="{W-40}" height="{h}" rx="12" fill="{c["panel"]}" stroke="{c["line"]}"/>')
        body.append(f'<text x="44" y="{y+34}" font-size="15" font-weight="700" letter-spacing="2" fill="#B48963">{g}</text>')
        for n,(i,name) in enumerate(items):
            x=44+(n%cols)*cell; yy=y+56+(n//cols)*150
            body.append(f'<g transform="translate({x+10},{yy}) scale(3.5)">{style(paths[i],c)}</g>')
            body.append(f'<g transform="translate({x+112},{yy+10}) scale(1.33)">{style(paths[i],c)}</g><g transform="translate({x+112},{yy+52}) scale(.667)">{style(paths[i],c)}</g>')
            body.append(f'<text x="{x+4}" y="{yy+110}" font-size="12.5" fill="{c["text"]}">{name.replace("&","&amp;")}</text>')
        y+=h+16
    H=y+20
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="DejaVu Sans"><rect width="{W}" height="{H}" fill="{c["page"]}"/>'+''.join(body)+'</svg>'
    open(f'{out}_{t}.svg','w').write(svg); cairosvg.svg2png(url=f'{out}_{t}.svg',write_to=f'{out}_{t}.png')
    print(t,W,H,len(groups))
