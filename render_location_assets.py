# -*- coding: utf-8 -*-
"""Рендерит ассеты локации и аватара для Godot-проекта.

Фоны локаций экспортируются в PNG (они закрывают весь кадр), а объекты
и части аватара — в SVG без подложки FFDec, чтобы у спрайтов была
прозрачность и не было белых прямоугольников.

Использование:
  python render_location_assets.py live_location_scene.xml
  python render_location_assets.py --all-known
  python render_location_assets.py --avatar live_profile.xml
  python render_location_assets.py --avatar live_profile.xml scene.xml
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor

from svg_frame import export_frame_svg, MR, JAVA, JAR

ROOT = os.path.dirname(os.path.abspath(__file__))
os.chdir(ROOT)

TEX_ROOT = os.path.join('godot_port', 'assets', 'textures', 'rfl', 'fs')
RENDERED = 'rendered_assets'  # не используется, оставлено для совместимости


def target_path(mr_id, ext):
    e = MR.get(str(mr_id))
    if not e:
        return None
    stem = e['Url'].rsplit('.', 1)[0]
    return os.path.join(TEX_ROOT, stem.replace('/', os.sep) + ext)


def swf_source(mr_id):
    e = MR.get(str(mr_id))
    if not e:
        return None
    p = os.path.join('files_all', 'rfl', 'fs', e['Url'].replace('/', os.sep))
    return p if os.path.exists(p) else None


MAGIC = {(0, 255, 0), (0, 0, 255), (0, 153, 204), (13, 4, 92),
         (153, 204, 0), (255, 0, 255)}


def trim_placeholder_rows(path):
    """Срезает нижние строки-заглушки SWF (чистый зелёный/синий и т.п.)."""
    try:
        from PIL import Image
        im = Image.open(path).convert('RGB')
        w, h = im.size
        cut = h
        for y in range(h - 1, max(h - 16, -1), -1):
            row = [im.getpixel((x, y)) for x in range(0, w, 4)]
            magic = sum(1 for c in row if c in MAGIC)
            if magic / max(1, len(row)) >= 0.02:
                cut = y
            else:
                break
        if cut < h:
            im.crop((0, 0, w, cut)).save(path)
            print('   обрезано %d px снизу: %s' % (h - cut, path))
    except Exception as exc:
        print('   trim skip:', exc)


def render_png(mr_id):
    dst = target_path(mr_id, '.png')
    if not dst:
        return (mr_id, 'no-resmap')
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        trim_placeholder_rows(dst)
        return (mr_id, 'exists')
    src = swf_source(mr_id)
    if not src:
        return (mr_id, 'no-swf')
    tmp = tempfile.mkdtemp(prefix='ffpng_', dir='test_render')
    try:
        cmd = [JAVA, '-Xmx512m', '-jar', JAR, '-onerror', 'ignore',
               '-format', 'frame:png', '-export', 'frame', tmp, src]
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=240,
                           encoding='utf-8', errors='replace')
        pngs = sorted(f for f in os.listdir(tmp) if f.lower().endswith('.png'))
        if not pngs:
            return (mr_id, 'no-png rc=%s' % p.returncode)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(os.path.join(tmp, pngs[0]), dst)
        trim_placeholder_rows(dst)
        return (mr_id, 'png %d bytes' % os.path.getsize(dst))
    except Exception as exc:
        return (mr_id, 'ERR %s' % str(exc)[:80])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def render_svg(mr_id):
    dst = target_path(mr_id, '.svg')
    if not dst:
        return (mr_id, 'no-resmap')
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        return (mr_id, 'exists')
    text = export_frame_svg(mr_id)
    if not text:
        return (mr_id, 'no-svg')
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, 'w', encoding='utf-8') as f:
        f.write(text)
    return (mr_id, 'svg %d bytes' % os.path.getsize(dst))


def ids_from_location(path):
    root = ET.parse(path).getroot()
    bg, obj = [], []
    mr = root.attrib.get('MediaResourceID')
    if mr:
        bg.append(int(mr))
    for e in root.iter('default'):
        v = e.attrib.get('LocationMRId')
        if v:
            bg.append(int(v))
    for o in root.iter('object'):
        v = o.attrib.get('MediaResourceID')
        if v:
            obj.append(int(v))
        for d in o.iter('default'):
            v = d.attrib.get('MRId')
            if v:
                obj.append(int(v))
    return bg, obj


def avatar_ids(path):
    root = ET.parse(path).getroot()
    out = []
    av = root.find('.//user_avatar')
    if av is None:
        for el in root.iter('user_avatar'):
            av = el
            break
    if av is None:
        return out
    for item in av.findall('item'):
        v = item.attrib.get('MediaResourceID')
        if v:
            out.append(int(v))
    return out


def main():
    args = sys.argv[1:]
    avatar_xml = None
    if '--avatar' in args:
        i = args.index('--avatar')
        avatar_xml = args[i + 1]
        del args[i:i + 2]

    xmls = []
    if not args or args[0] == '--all-known':
        xmls = [f for f in os.listdir('.')
                if f.startswith('live_location') and f.endswith('.xml')]
        if not xmls and os.path.exists('godot_port/data/location_sample.xml'):
            xmls = ['godot_port/data/location_sample.xml']
    else:
        xmls = args

    bg_ids, obj_ids = [], []
    for x in xmls:
        if not os.path.exists(x):
            print('skip', x)
            continue
        b, o = ids_from_location(x)
        for i in b:
            if i not in bg_ids:
                bg_ids.append(i)
        for i in o:
            if i not in obj_ids:
                obj_ids.append(i)

    av_ids = avatar_ids(avatar_xml) if avatar_xml and os.path.exists(avatar_xml) else []
    print('XML:', xmls)
    print('фоны:', len(bg_ids), 'объекты:', len(obj_ids), 'аватар:', len(av_ids))

    with ThreadPoolExecutor(max_workers=4) as ex:
        for mr, res in ex.map(render_png, bg_ids):
            print('  bg %-7d %s' % (mr, res))
        for mr, res in ex.map(render_svg, obj_ids + av_ids):
            print('  svg %-6d %s' % (mr, res))


if __name__ == '__main__':
    main()
