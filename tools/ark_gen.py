#!/usr/bin/env python3
"""火山方舟（Ark）首尾帧 → 视频 → 动图，一条命令跑完。

前置：一个 ARK_API_KEY（火山引擎控制台 → 方舟 → API Key），
    以及已开通的视频生成模型 ID（控制台模型广场里复制）。

Key 放哪：
  - 环境变量 ARK_API_KEY，或
  - 项目根目录 `.ark_key` 文件（已 gitignore，只放 key 一行）

用法：
  # 单条：首帧 + 尾帧 → mp4 → gif
  python tools/ark_gen.py --first a.png --last b.png --name squat \
      --prompt "同一个角色做徒手深蹲，白底，无文字"

  # 只看请求体（不发请求，用来核对字段）
  python tools/ark_gen.py --first a.png --last b.png --name squat --dry-run

  # 批量：jobs.json 里逐个跑
  python tools/ark_gen.py --jobs jobs.json
"""
from __future__ import annotations

import argparse
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = 'https://ark.cn-beijing.volces.com/api/v3'
DEFAULT_MODEL = 'doubao-seedance-1-0-pro-250528'


def read_key() -> str:
    key = os.environ.get('ARK_API_KEY', '').strip()
    if key:
        return key
    p = os.path.join(ROOT, '.ark_key')
    if os.path.exists(p):
        return open(p, encoding='utf-8').read().strip()
    raise SystemExit(
        '没找到 ARK_API_KEY。把它放进环境变量，或写到项目根目录 .ark_key（一行）')


def data_url(path: str) -> str:
    ext = os.path.splitext(path)[1].lower().lstrip('.') or 'png'
    mime = 'image/jpeg' if ext in ('jpg', 'jpeg') else f'image/{ext}'
    b = open(path, 'rb').read()
    return f'data:{mime};base64,' + base64.b64encode(b).decode()


def build_body(args) -> dict:
    # 尾帧、时长、比例这些"生成参数"走 prompt 尾部的小参数约定
    # 参数名按方舟示例：--duration / --resolution / --camerafixed / --watermark
    # （早期我按 --dur / --ratio 写，模型不认）
    text = args.prompt.strip()
    extras = [f'--resolution {args.resolution}',
              f'--duration {args.duration}',
              '--camerafixed true',
              '--watermark false']
    full_text = text + ' ' + ' '.join(extras)

    content = [{'type': 'text', 'text': full_text}]
    if args.first:
        content.append({
            'type': 'image_url',
            'image_url': {'url': data_url(args.first)},
            'role': 'first_frame',
        })
    if args.last:
        content.append({
            'type': 'image_url',
            'image_url': {'url': data_url(args.last)},
            'role': 'last_frame',
        })
    return {'model': args.model, 'content': content}


def call(method: str, url: str, key: str, body: dict | None = None) -> dict:
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header('Authorization', f'Bearer {key}')
    req.add_header('Content-Type', 'application/json')
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.loads(r.read().decode())
    except urllib.error.HTTPError as e:
        detail = e.read().decode('utf-8', 'ignore')[:600]
        raise SystemExit(f'HTTP {e.code}: {detail}')


def run_one(args) -> None:
    body = build_body(args)
    if args.dry_run:
        shown = json.loads(json.dumps(body))
        for c in shown['content']:
            if c['type'] == 'image_url':
                c['image_url']['url'] = c['image_url']['url'][:64] + '…(base64 省略)'
        print(json.dumps(shown, ensure_ascii=False, indent=2))
        return

    key = read_key()
    task = call('POST', f'{BASE}/contents/generations/tasks', key, body)
    tid = task.get('id')
    if not tid:
        raise SystemExit(f'创建任务失败：{task}')
    print(f'任务已创建：{tid}，等待生成…')

    deadline = time.time() + args.timeout
    url = None
    while time.time() < deadline:
        time.sleep(5)
        info = call('GET', f'{BASE}/contents/generations/tasks/{tid}', key)
        st = info.get('status')
        if st == 'succeeded':
            url = (info.get('content') or {}).get('video_url')
            break
        if st in ('failed', 'cancelled'):
            raise SystemExit(f'任务失败：{json.dumps(info, ensure_ascii=False)[:500]}')
        print(f'  {st}…')
    if not url:
        raise SystemExit('超时，任务还没完成')

    out_dir = os.path.join(ROOT, '.tools', 'ark_out')
    os.makedirs(out_dir, exist_ok=True)
    mp4 = os.path.join(out_dir, f'{args.name}.mp4')
    urllib.request.urlretrieve(url, mp4)
    print(f'视频已下载：{mp4}（{os.path.getsize(mp4)/1024:.0f} KB）')

    # 立刻转成动图（复用已有的转换器，自带解码自检）
    subprocess.run([
        sys.executable, os.path.join(ROOT, 'tools', 'video_to_gif.py'),
        mp4, args.name,
        '--seconds', str(args.duration or 4),
        '--fps', '12',
        '--size', '480',
    ], check=True)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('--first')
    ap.add_argument('--last')
    ap.add_argument('--name')
    ap.add_argument('--prompt', default='同一个角色完成这个训练动作，白底，画风统一，无文字')
    ap.add_argument('--model', default=os.environ.get('ARK_VIDEO_MODEL', DEFAULT_MODEL))
    ap.add_argument('--duration', type=int, default=4)
    ap.add_argument('--resolution', default='720p', help='480p / 720p / 1080p')
    ap.add_argument('--fps', type=int, default=24)
    ap.add_argument('--timeout', type=int, default=600)
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--jobs', help='批量：json 文件，元素同命令行参数')
    args = ap.parse_args()

    if args.jobs:
        jobs = json.load(open(args.jobs, encoding='utf-8'))
        for i, job in enumerate(jobs, 1):
            print(f'=== [{i}/{len(jobs)}] {job.get("name")}')
            one = argparse.Namespace(**{**vars(args), **job, 'jobs': None})
            run_one(one)
        return

    if not (args.first and args.name):
        ap.error('至少要给 --first 和 --name')
    run_one(args)


if __name__ == '__main__':
    main()
