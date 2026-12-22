#!/usr/bin/env python3
"""Xuất icon từ shared/VGD_ICON_SYSTEM_PREVIEW.html thành SVG cho plugin.

Mỗi SVG ghi màu trực tiếp (không class, không biến CSS) theo VGD_ICON_SYSTEM_RULES.md mục 8.
Dùng: python3 shared/icon-update/export_svg.py <id> <theme: light|dark> <file.svg>
      python3 shared/icon-update/export_svg.py --map <bảng.json>   # {"file": ["id","light"], ...}
"""
import json, re, subprocess, sys, tempfile, os
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PREVIEW = os.path.join(ROOT, 'shared', 'VGD_ICON_SYSTEM_PREVIEW.html')
THEMES = {
    'light': {'--icon-outline': '#292B2D', '--logo-top': '#FFFFFF', '--logo-left': '#E9E4DC', '--logo-right': '#F3F0EA', '--logo-inner': '#D6D0C6'},
    'dark': {'--icon-outline': '#F1EDE6', '--logo-top': '#292B2D', '--logo-left': '#222426', '--logo-right': '#343638', '--logo-inner': '#191A1B'},
}
ACCENT = '#B48963'
STROKE = {'stroke-width': '1', 'stroke-linecap': 'round', 'stroke-linejoin': 'round'}


def load_paths():
    html = open(PREVIEW, encoding='utf8').read()
    a = html.index('const paths={')
    b = html.index('};', a) + 2
    js = html[a:b] + '\n' + '\n'.join(l for l in html.splitlines() if l.startswith('paths.'))
    with tempfile.NamedTemporaryFile('w', suffix='.js', delete=False) as f:
        f.write(js + '\nconsole.log(JSON.stringify(paths))')
    try:
        return json.loads(subprocess.check_output(['node', f.name]))
    finally:
        os.unlink(f.name)


def export(inner, theme):
    colors = dict(THEMES[theme], **{'--icon-accent': ACCENT, '--center-accent': ACCENT})
    inner = re.sub(r'var\((--[\w-]+)\)', lambda m: colors[m.group(1)], inner)
    root = ET.fromstring('<svg xmlns="http://www.w3.org/2000/svg">%s</svg>' % inner)
    for el in root.iter():
        cls = (el.attrib.pop('class', '') or '').split()
        style = el.attrib.pop('style', '')
        if 'outline' in cls:
            el.attrib.update(STROKE, stroke=colors['--icon-outline'], fill='none')
        if 'accent' in cls:
            el.attrib.update(STROKE, stroke=ACCENT, fill='none')
        if 'fill-accent' in cls:
            el.attrib.update(STROKE, stroke=colors['--icon-outline'], fill=ACCENT)
            el.attrib['stroke-linecap'] = 'butt'
        for decl in filter(None, (s.strip() for s in style.split(';'))):
            k, v = decl.split(':', 1)
            el.attrib[k.strip()] = v.strip()
    root.attrib.update({'width': '24', 'height': '24', 'viewBox': '0 0 24 24'})
    ET.register_namespace('', 'http://www.w3.org/2000/svg')
    out = ET.tostring(root, encoding='unicode')
    return out.replace(' xmlns:ns0=', ' xmlns=') if 'ns0:' not in out else out


def main():
    paths = load_paths()
    if sys.argv[1] == '--map':
        jobs = {k: tuple(v) for k, v in json.load(open(sys.argv[2])).items()}
    else:
        jobs = {sys.argv[3]: (sys.argv[1], sys.argv[2])}
    for file, (icon, theme) in jobs.items():
        with open(os.path.join(ROOT, file) if not os.path.isabs(file) else file, 'w', encoding='utf8') as f:
            f.write(export(paths[icon], theme) + '\n')
        print('ghi', file, '<-', icon, theme)


if __name__ == '__main__':
    main()
