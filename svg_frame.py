# -*- coding: utf-8 -*-
"""Экспорт кадра SWF в SVG без фона FFDec.

FFDec при экспорте `frame:svg` добавляет первым элементом прямоугольник
фона (#ffffff или #999999). Он нам не нужен: у объектов и аватара должна
быть прозрачность.

Использование как модуля:
    svg = export_frame_svg(mr_id, out_path)
"""
import json
import os
import re
import shutil
import subprocess
import tempfile

ROOT = os.path.dirname(os.path.abspath(__file__))
os.chdir(ROOT)

MR = json.load(open(os.path.join('godot_port', 'data', 'resmap_mr.json'),
                    encoding='utf-8'))
TOOLS = json.load(open(os.path.join('tools', 'tools_paths.json'), encoding='utf-8'))
JAVA = TOOLS.get('java') or os.path.join('tools', 'jre', 'bin', 'java.exe')
JAR = TOOLS.get('ffdec') or os.path.join('tools', 'ffdec', 'ffdec.jar')

_BG_RE = re.compile(
    r'\s*<rect\s+fill="#(?:ffffff|999999)"\s+height="[^"]*"\s+width="[^"]*"\s*/>')


def swf_path(mr_id):
    e = MR.get(str(mr_id))
    if not e:
        return None
    p = os.path.join('files_all', 'rfl', 'fs', e['Url'].replace('/', os.sep))
    return p if os.path.exists(p) else None


def strip_background(svg_text):
    """Убирает прямоугольник фона, который FFDec ставит первым в <g>."""
    return _BG_RE.sub('', svg_text, count=1)


def export_frame_svg(mr_id, tmp_parent='test_render'):
    """Возвращает текст SVG первого кадра без фона (или None)."""
    src = swf_path(mr_id)
    if not src:
        return None
    os.makedirs(tmp_parent, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix='ffsvg_', dir=tmp_parent)
    try:
        cmd = [JAVA, '-Xmx512m', '-jar', JAR, '-onerror', 'ignore',
               '-format', 'frame:svg', '-export', 'frame', tmp, src]
        subprocess.run(cmd, capture_output=True, timeout=180)
        files = sorted(f for f in os.listdir(tmp) if f.lower().endswith('.svg'))
        if not files:
            return None
        text = open(os.path.join(tmp, files[0]), encoding='utf-8',
                    errors='replace').read()
        return strip_background(text)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def is_empty_svg(svg_text):
    """Только фон/белый прямоугольник — значит это невидимый хотспот."""
    if svg_text is None:
        return True
    body = re.sub(r'<defs>.*?</defs>', '', svg_text, flags=re.S)
    body = re.sub(r'<use[^>]*/>', '', body)
    body = re.sub(r'<rect[^>]*/>', '', body)
    body = re.sub(r'<[^>]+>', '', body).strip()
    return body == ''


if __name__ == '__main__':
    import sys
    for arg in sys.argv[1:]:
        mr = int(arg)
        text = export_frame_svg(mr)
        print(mr, 'empty' if is_empty_svg(text) else 'art',
              len(text) if text else 0)
