#!/usr/bin/env python3
"""一条命令：视频 → App 能直接用的动图 GIF。

不需要 ffmpeg、不需要 API key：
- 抽帧用系统的 Edge 无头模式（浏览器自带 H.264 解码）
- 合成用标准库写 GIF（中位切分调色板 + LZW）

用法（在项目根目录）：
    python tools/video_to_gif.py 输入.mp4 动作名 [--seconds 2] [--fps 12] [--size 480]

输出：assets/exercise_demo_gif/<动作名>.gif（同时写一份到 .tools/gif_out/ 便于预览）
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_gif import median_cut, build_lut, quantize, lzw_encode, write_gif, resize  # noqa: E402
from normalize_frames import read_png, to_rgb  # noqa: E402
import gif_check  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

EDGE_CANDIDATES = [
    r'C:/Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
    r'C:/Program Files\Microsoft\Edge\Application\msedge.exe',
]

FRAME_HTML = """<!DOCTYPE html><html><head><meta charset="utf-8">
<style>html,body{margin:0;background:#fff;overflow:hidden}
canvas{display:block;width:100vw;height:100vh}</style></head><body>
<canvas id="c"></canvas><script>
const p=new URLSearchParams(location.search);
const t=parseFloat(p.get('t')||'0');
const S=parseInt(p.get('s')||'480',10);
const c=document.getElementById('c');
c.width=S;c.height=S;
const ctx=c.getContext('2d');
const v=document.createElement('video');
v.src=p.get('src');v.muted=true;v.preload='auto';
v.addEventListener('loadedmetadata',function(){
  v.currentTime=Math.max(0,Math.min(t,(v.duration||t)-0.03));
});
v.addEventListener('seeked',function(){
  // 整帧等比缩放后居中，白底（跟 App 里的卡片一致），不裁掉任何部位
  const k=Math.min(S/v.videoWidth,S/v.videoHeight);
  const dw=v.videoWidth*k, dh=v.videoHeight*k;
  ctx.fillStyle='#fff';ctx.fillRect(0,0,S,S);
  ctx.drawImage(v,(S-dw)/2,(S-dh)/2,dw,dh);
  document.title='READY';
});
</script></body></html>"""


def find_edge() -> str:
    for p in EDGE_CANDIDATES:
        if os.path.exists(p):
            return p
    raise SystemExit('没找到 Edge —— 这个脚本靠它解码视频')


def probe_duration(video: str) -> float:
    """读 mp4 的 mvhd 时长（不依赖 ffprobe）。"""
    import struct
    with open(video, 'rb') as f:
        head = f.read(1024 * 1024)
    i = head.find(b'mvhd')
    if i < 0:
        return 0.0
    ver = head[i + 4]
    if ver == 0:
        ts, dur = struct.unpack('>II', head[i + 16:i + 24])
    else:
        ts, dur = struct.unpack('>IQ', head[i + 24:i + 36])
    return dur / ts if ts else 0.0


def extract(video: str, times: list[float], out_dir: str, size: int) -> list[str]:
    edge = find_edge()
    page = os.path.join(out_dir, 'frame.html')
    open(page, 'w', encoding='utf-8').write(FRAME_HTML)
    out = []
    for i, t in enumerate(times):
        png = os.path.join(out_dir, f'f{i:03d}.png')
        subprocess.run([
            edge, '--headless=new', '--disable-gpu', '--hide-scrollbars',
            f'--window-size={size},{size}', '--virtual-time-budget=6000',
            f'--screenshot={png}',
            f'file:///{page}?t={t}&s={size}&src={os.path.basename(video)}',
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        if os.path.exists(png):
            out.append(png)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('video')
    ap.add_argument('name', help='动作名，决定输出文件名')
    ap.add_argument('--seconds', type=float, default=2.0, help='取视频前几秒（默认 2）')
    ap.add_argument('--fps', type=int, default=12, help='抽帧频率（默认 12）')
    ap.add_argument('--size', type=int, default=480)
    args = ap.parse_args()

    video = os.path.abspath(args.video)
    if not os.path.exists(video):
        raise SystemExit(f'找不到视频：{video}')

    dur = probe_duration(video) or args.seconds
    span = min(args.seconds, dur)
    frames_wanted = max(4, int(span * args.fps))
    times = [span * i / frames_wanted for i in range(frames_wanted)]

    tmp = tempfile.mkdtemp(prefix='v2g_')
    # Edge 用相对路径取视频：把视频复制到同一目录
    shutil.copy(video, os.path.join(tmp, 'src.mp4'))
    print(f'抽帧 {frames_wanted} 张（0~{span:.1f}s）…')
    pngs = extract(os.path.join(tmp, 'src.mp4'), times, tmp, args.size)
    if len(pngs) < 2:
        raise SystemExit('抽帧失败：Edge 一张都没截出来')
    print(f'  抽到 {len(pngs)} 张')

    frames = []
    for p in pngs:
        w, h, ch, px = read_png(p)
        rgb = to_rgb(w, h, ch, px)
        if (w, h) == (args.size, args.size):
            frames.append(bytes(rgb))
        else:
            frames.append(resize(bytes(rgb), w, h, args.size))

    samples = []
    for fr in frames:
        for i in range(0, len(fr), 3 * 41):
            samples.append((fr[i], fr[i + 1], fr[i + 2]))
    palette = median_cut(samples, 256)

    delays = [int(1000 / args.fps)] * len(frames)
    out_dir = os.path.join(ROOT, 'assets', 'exercise_demo_gif')
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, f'{args.name}.gif')
    write_gif(out, frames, palette, delays, args.size)

    preview_dir = os.path.join(ROOT, '.tools', 'gif_out')
    os.makedirs(preview_dir, exist_ok=True)
    shutil.copy(out, os.path.join(preview_dir, f'{args.name}.gif'))

    kb = os.path.getsize(out) / 1024
    print(f'✔ {out}  ({args.size}px, {len(frames)} 帧, {kb:.0f} KB)')

    # 自检：解回来看看是不是坏图
    rc = subprocess.run([sys.executable, os.path.join(ROOT, 'tools', 'gif_check.py'), out]).returncode
    shutil.rmtree(tmp, ignore_errors=True)
    if rc != 0:
        raise SystemExit('自检失败：GIF 解码不通过，别直接用')


if __name__ == '__main__':
    main()
