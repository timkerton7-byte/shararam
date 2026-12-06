# -*- coding: utf-8 -*-
"""Берёт последнюю локацию и профиль из user:// Godot и рендерит ассеты.

Перед запуском Godot должен хотя бы раз войти в мир — тогда рядом с
сохранениями появятся location.xml и profile.xml.

  python render_live.py
"""
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
os.chdir(ROOT)
USER_DIR = os.path.join(os.environ['APPDATA'], 'Godot', 'app_userdata',
                        'Shararam Port')


def pull(name, dst):
    src = os.path.join(USER_DIR, name)
    if not os.path.exists(src):
        print('нет', src)
        return None
    shutil.copyfile(src, dst)
    print('%s -> %s (%d байт)' % (src, dst, os.path.getsize(dst)))
    return dst


def main():
    loc = pull('location.xml', 'live_location_scene_live.xml')
    prof = pull('profile.xml', 'live_profile_live.xml')
    if not loc:
        raise SystemExit('сначала войдите в мир через Godot')
    import render_location_assets as rla
    argv = [sys.argv[0]]
    if prof:
        argv += ['--avatar', prof]
    argv.append(loc)
    sys.argv = argv
    rla.main()


if __name__ == '__main__':
    main()
