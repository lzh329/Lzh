#!/usr/bin/env python3
"""把「一段视频」转成 FitTrack 首页能播的透明动作素材。

两种输入，自动判断：

  1. 已带 alpha 通道的视频（dsh-pet 发布的 VP9-alpha .webm、ProRes 4444 .mov）
     —— 直接裁切缩放。
  2. 绿幕视频（AI 视频模型按 prompts/ 里的配方生成的 mp4）
     —— 先 chromakey 抠像再裁切。

输出：一个透明 WebP 动画（Flutter Image 可播）+ 一张首帧 PNG（静帧回落）。

用法：
    python tools/petpipe/make_pet.py -i video/待机.mp4 -n idle -o assets/pet/guga
    python tools/petpipe/make_pet.py -i main-animation/idle.webm -n idle -o out/guga --size 256

依赖：ffmpeg（默认取 .tools/bin/ffmpeg.exe，也可 --ffmpeg 指定）。
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_FFMPEG = ROOT / ".tools" / "bin" / ("ffmpeg.exe" if os.name == "nt" else "ffmpeg")


def run(ffmpeg: Path, args: list[str], allow_fail: bool = False) -> str:
    """跑一次 ffmpeg，返回 stderr（ffmpeg 的日志都在 stderr）。"""
    proc = subprocess.run(
        [str(ffmpeg), "-hide_banner", *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if proc.returncode != 0 and not allow_fail:
        tail = "\n".join((proc.stderr or "").strip().splitlines()[-8:])
        raise RuntimeError(f"ffmpeg 失败（退出码 {proc.returncode}）：\n{tail}")
    return proc.stderr or ""


def probe(ffmpeg: Path, src: Path) -> dict:
    """读出像素格式 / 尺寸 / 时长 —— 用来判断要不要抠像、要不要强制 vp9 解码。"""
    log = run(ffmpeg, ["-i", str(src)], allow_fail=True)
    video = re.search(r"Stream #\d+:\d+.*?: Video: (\w+).*?, (\d+)x(\d+)", log)
    if not video:
        raise RuntimeError(f"读不出视频流信息：{src}")
    duration = re.search(r"Duration: (\d+):(\d+):(\d+\.\d+)", log)
    secs = 0.0
    if duration:
        h, m, s = duration.groups()
        secs = int(h) * 3600 + int(m) * 60 + float(s)
    return {
        "codec": video.group(1),
        "width": int(video.group(2)),
        "height": int(video.group(3)),
        # VP9 的 alpha 存在 side data 里，pix_fmt 仍显示 yuv420p，只能靠 ALPHA_MODE 元数据判断
        "has_alpha": "ALPHA_MODE" in log
        or "yuva" in log
        or re.search(r"Video: .*?(rgba|argb|abgr|bgra)", log) is not None,
        "duration": secs,
    }


def decode_input(info: dict, src: Path) -> list[str]:
    """输入侧参数。

    VP9 alpha 藏在 side data 里，ffmpeg 默认解码器会把它丢掉 ——
    必须显式 `-c:v libvpx-vp9`，否则拿到的帧是全不透明的。
    """
    args: list[str] = []
    if info["codec"] == "vp9" and info["has_alpha"]:
        args += ["-c:v", "libvpx-vp9"]
    args += ["-i", str(src)]
    return args


def find_bbox(ffmpeg: Path, info: dict, src: Path) -> tuple[int, int, int, int]:
    """用 alpha 通道找人物包围盒：alphaextract 把 alpha 变成灰度，cropdetect 找非黑区。"""
    vf = "alphaextract,cropdetect=limit=8:round=2:reset=0"
    if not info["has_alpha"]:
        vf = f"{chroma_filter(info)},{vf}"
    log = run(ffmpeg, [*decode_input(info, src), "-vf", vf, "-f", "null", "-"])
    found = re.findall(r"crop=(\d+):(\d+):(\d+):(\d+)", log)
    if not found:
        raise RuntimeError("自动检测人物范围失败，可用 --bbox w:h:x:y 手动指定")
    w, h, x, y = (int(v) for v in found[-1])
    return w, h, x, y


def chroma_filter(info: dict) -> str:
    """绿幕抠像 + 去溢色。similarity 放宽一点，blend 留 2% 让边缘过渡。"""
    return "chromakey=0x00FF00:0.12:0.02,despill=type=green:mix=0.5"


def square_crop(info: dict, bbox: tuple[int, int, int, int], pad: float) -> str:
    """按包围盒中心取正方形画布。

    统一正方形是刻意的：首页上换动作时画布不跳，且角色脚底位置恒定。
    """
    w, h, x, y = bbox
    side = int(max(w, h) * (1 + pad))
    side = min(side, info["width"], info["height"])
    cx, cy = x + w // 2, y + h // 2
    left = max(0, min(cx - side // 2, info["width"] - side))
    top = max(0, min(cy - side // 2, info["height"] - side))
    return f"crop={side}:{side}:{left}:{top}"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="视频 → 透明动作素材（WebP 动画）")
    ap.add_argument("-i", "--input", required=True, help="源视频：绿幕 mp4 或带 alpha 的 webm/mov")
    ap.add_argument("-n", "--name", required=True, help="动作名，决定输出文件名（如 idle）")
    ap.add_argument("-o", "--out", required=True, help="输出目录")
    ap.add_argument("--size", type=int, default=192, help="输出边长像素（默认 192）")
    ap.add_argument("--fps", type=int, default=12, help="输出帧率（默认 12，桌宠够用）")
    ap.add_argument("--quality", type=int, default=50, help="WebP 质量 0-100（默认 50）")
    ap.add_argument("--pad", type=float, default=0.10, help="包围盒外留白比例（默认 0.10）")
    ap.add_argument("--seconds", type=float, default=0, help="只取前 N 秒（0 = 全片）")
    ap.add_argument("--bbox", help="手动指定人物范围 w:h:x:y，跳过自动检测")
    ap.add_argument("--force-green", action="store_true", help="强制按绿幕抠像处理")
    ap.add_argument("--ffmpeg", default=str(DEFAULT_FFMPEG), help="ffmpeg 可执行文件")
    args = ap.parse_args(argv)

    ffmpeg = Path(args.ffmpeg)
    if not ffmpeg.exists():
        print(f"找不到 ffmpeg：{ffmpeg}", file=sys.stderr)
        return 2

    src = Path(args.input).resolve()
    if not src.exists():
        print(f"找不到源视频：{src}", file=sys.stderr)
        return 2

    info = probe(ffmpeg, src)
    if args.force_green:
        info["has_alpha"] = False
    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)

    print(f"源：{src.name}  {info['width']}x{info['height']}  {info['codec']}  "
          f"{info['duration']:.1f}s  alpha={'是' if info['has_alpha'] else '否（按绿幕抠像）'}")

    if args.bbox:
        bbox = tuple(int(v) for v in args.bbox.split(":"))
        if len(bbox) != 4:
            print("--bbox 格式应为 w:h:x:y", file=sys.stderr)
            return 2
    else:
        bbox = find_bbox(ffmpeg, info, src)
    print(f"人物范围：{bbox[0]}x{bbox[1]} @{bbox[2]},{bbox[3]}")

    # 预处理：抠相（仅绿幕源）+ 正方形裁切；再统一缩放与降帧
    stages: list[str] = []
    if not info["has_alpha"]:
        stages.append(chroma_filter(info))
    stages.append(square_crop(info, bbox, args.pad))
    if args.seconds > 0:
        stages.append(f"trim=0:{args.seconds}")
    stages.append(f"fps={args.fps}")
    stages.append(f"scale={args.size}:{args.size}:flags=lanczos")
    vf = ",".join(stages)

    webp = out_dir / f"{args.name}.webp"
    run(ffmpeg, [
        "-loglevel", "error", "-y",
        *decode_input(info, src),
        "-vf", vf,
        "-c:v", "libwebp_anim", "-q:v", str(args.quality), "-loop", "0",
        str(webp),
    ])

    # 首帧静帧：低端机 / 首屏未解码时先显示它，避免空白
    poster = out_dir / f"{args.name}.png"
    run(ffmpeg, [
        "-loglevel", "error", "-y",
        *decode_input(info, src),
        "-vf", vf, "-frames:v", "1",
        str(poster),
    ])

    kb = webp.stat().st_size / 1024
    print(f"→ {webp.relative_to(ROOT) if webp.is_relative_to(ROOT) else webp}  {kb:.0f} KB")
    print(f"→ {poster.relative_to(ROOT) if poster.is_relative_to(ROOT) else poster}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
