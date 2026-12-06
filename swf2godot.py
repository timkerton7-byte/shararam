# -*- coding: utf-8 -*-
"""Собирает извлечённые ассеты в Godot-проект + генерирует manifest.json.

Источники (если существуют):
  files_all/           — оригинальные PNG/JPG (уже готовые картинки)
  extracted_all/       — картинки/звуки из SWF (extract_swf_assets.py)
  decompiled/          — исходники (в проект не копируются, только в ref)

Использование:
  python swf2godot.py            # картинки из files_all + extracted_all
  python swf2godot.py --all      # без лимитов
  python swf2godot.py --max 50000
"""
import os, sys, json, shutil, argparse, time

ROOT = os.path.dirname(os.path.abspath(__file__))
os.chdir(ROOT)
PROJ = 'godot_port'
TEX = os.path.join(PROJ, 'assets', 'textures')
AUD = os.path.join(PROJ, 'assets', 'audio')
MAN = os.path.join(PROJ, 'assets', 'manifest.json')
IMG_EXT = {'.png', '.jpg', '.jpeg', '.webp', '.svg', '.bmp', '.gif'}
AUD_EXT = {'.mp3', '.wav', '.ogg', '.flac'}


def iter_files(src):
    for d, _, fs in os.walk(src):
        for f in fs:
            yield os.path.join(d, f)


def dest_name(src, base):
    rel = os.path.relpath(src, base)
    return rel.replace('\\', '/').replace('..', '_')


def copy_asset(src, base, dst_root):
    rel = dest_name(src, base)
    dst = os.path.join(dst_root, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if not os.path.exists(dst) or os.path.getsize(dst) != os.path.getsize(src):
        shutil.copy2(src, dst)
    return 'res://' + os.path.relpath(dst, PROJ).replace('\\', '/')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--max', type=int, default=40000)
    args = ap.parse_args()
    cap = 10**9 if args.all else args.max
    os.makedirs(TEX, exist_ok=True); os.makedirs(AUD, exist_ok=True)
    items = []
    seen = set()
    t0 = time.time()

    sources = []
    if os.path.isdir('files_all'):
        sources.append('files_all')
    for s in ('extracted_all', 'extracted_v2'):
        if os.path.isdir(s):
            sources.append(s)

    for base in sources:
        for p in iter_files(base):
            ext = os.path.splitext(p)[1].lower()
            if ext in IMG_EXT:
                gpath = copy_asset(p, base, TEX)
                kind = 'texture'
            elif ext in AUD_EXT:
                gpath = copy_asset(p, base, AUD)
                kind = 'audio'
            else:
                continue
            if gpath in seen:
                continue
            seen.add(gpath)
            items.append({
                'name': os.path.basename(p),
                'path': gpath,
                'source': p.replace('\\', '/'),
                'kind': kind,
            })
            if len(items) >= cap:
                print('cap reached', cap, flush=True)
                break
        if len(items) >= cap:
            break
        print('after %s: %d' % (base, len(items)), flush=True)

    with open(MAN, 'w', encoding='utf-8') as f:
        json.dump({'count': len(items), 'items': items}, f, ensure_ascii=False)
        f.write('\n')
    print('MANIFEST %s items=%d %.0fs' % (MAN, len(items), time.time() - t0), flush=True)


if __name__ == '__main__':
    main()
