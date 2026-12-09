#!/usr/bin/env python3
"""把归一化后的两帧导出成 App 资源：512px、白底、assets/exercise_demo/<key>/1.png,2.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from normalize_frames import read_png, to_rgb, write_png  # noqa: E402
from make_gif import resize  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, '.tools', 'exercise_anim2')
DST = os.path.join(ROOT, 'assets', 'exercise_demo')

for key in ['squat', 'jack', 'pushup', 'curl']:
    out_dir = os.path.join(DST, key)
    os.makedirs(out_dir, exist_ok=True)
    for i, name in enumerate(['1_norm.png', '2_norm.png'], start=1):
        src = os.path.join(SRC, key, name)
        w, h, ch, px = read_png(src)
        rgb = resize(to_rgb(w, h, ch, px), w, h, 512)
        write_png(os.path.join(out_dir, f'{i}.png'), 512, 512, rgb)
        print(key, i, f'{os.path.getsize(os.path.join(out_dir, str(i) + ".png"))/1024:.0f} KB')
