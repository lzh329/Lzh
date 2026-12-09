#!/usr/bin/env python3
"""把两帧 PNG 合成循环 GIF（带交叉淡化）。

为什么要自己写：机器上没有 PIL / ImageMagick / ffmpeg，而这套动画只需要
"两帧 + 中间补几帧淡化"，用标准库（zlib + struct）就够，不引第三方依赖。

用法：
    python tools/make_gif.py <目录> <输出.gif> [--size 512] [--hold 320] [--blend 4]

目录里的帧按文件名排序（1.png, 2.png ...），每帧停留 hold 毫秒，
相邻两帧之间插入 blend 个交叉淡化帧（每帧 80ms），首尾自动回环。
"""
from __future__ import annotations

import argparse
import glob
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from normalize_frames import read_png, to_rgb  # noqa: E402


# ── 缩放 / 混帧 ─────────────────────────────────────────────

def resize(rgb: bytes, w: int, h: int, size: int) -> bytes:
    """双线性缩放到 size×size（等比拉伸，输入本来就是正方形）。"""
    out = bytearray(size * size * 3)
    for y in range(size):
        sy = (y + 0.5) * h / size - 0.5
        y0 = max(0, int(sy))
        fy = sy - y0
        y1 = min(h - 1, y0 + 1)
        for x in range(size):
            sx = (x + 0.5) * w / size - 0.5
            x0 = max(0, int(sx))
            fx = sx - x0
            x1 = min(w - 1, x0 + 1)
            i00 = (y0 * w + x0) * 3
            i01 = (y0 * w + x1) * 3
            i10 = (y1 * w + x0) * 3
            i11 = (y1 * w + x1) * 3
            o = (y * size + x) * 3
            for c in range(3):
                top = rgb[i00 + c] * (1 - fx) + rgb[i01 + c] * fx
                bot = rgb[i10 + c] * (1 - fx) + rgb[i11 + c] * fx
                out[o + c] = int(top * (1 - fy) + bot * fy)
    return bytes(out)


def blend(a: bytes, b: bytes, t: float) -> bytes:
    """线性混合两帧（t=0 → a，t=1 → b）。"""
    return bytes(int(x + (y - x) * t) for x, y in zip(a, b))


# ── 中位切分量化 ────────────────────────────────────────────

def median_cut(pixels: list[tuple[int, int, int]], max_colors: int = 256):
    boxes = [pixels]
    while len(boxes) < max_colors:
        # 挑"跨度最大"的盒子继续切
        best_i, best_range = -1, -1
        for i, box in enumerate(boxes):
            if len(box) < 2:
                continue
            for c in range(3):
                vals = [p[c] for p in box]
                r = max(vals) - min(vals)
                if r > best_range:
                    best_range, best_i = r, i
        if best_i < 0 or best_range <= 0:
            break
        box = boxes.pop(best_i)
        ch = 0
        best = -1
        for c in range(3):
            vals = [p[c] for p in box]
            r = max(vals) - min(vals)
            if r > best:
                best, ch = r, c
        box.sort(key=lambda p: p[ch])
        mid = len(box) // 2
        boxes.append(box[:mid])
        boxes.append(box[mid:])

    palette = []
    for box in boxes:
        n = len(box)
        palette.append((
            sum(p[0] for p in box) // n,
            sum(p[1] for p in box) // n,
            sum(p[2] for p in box) // n,
        ))
    return palette


def build_lut(palette) -> bytes:
    """32×32×32 的查表：把颜色粗分到最近调色板项，避免逐像素全表搜索。"""
    lut = bytearray(32768)
    for r in range(32):
        for g in range(32):
            for b in range(32):
                cr, cg, cb = r * 8 + 4, g * 8 + 4, b * 8 + 4
                best, best_d = 0, 1 << 30
                for i, (pr, pg, pb) in enumerate(palette):
                    d = (cr - pr) ** 2 + (cg - pg) ** 2 + (cb - pb) ** 2
                    if d < best_d:
                        best_d, best = d, i
                lut[(r << 10) | (g << 5) | b] = best
    return bytes(lut)


def quantize(rgb: bytes, lut: bytes) -> bytes:
    out = bytearray(len(rgb) // 3)
    for i in range(len(out)):
        j = i * 3
        out[i] = lut[((rgb[j] >> 3) << 10) | ((rgb[j + 1] >> 3) << 5) | (rgb[j + 2] >> 3)]
    return bytes(out)


# ── GIF 编码（LZW） ─────────────────────────────────────────

def lzw_encode(indices: bytes, min_code_size: int = 8) -> bytes:
    clear = 1 << min_code_size
    end = clear + 1
    dict_size = end + 1
    code_size = min_code_size + 1
    table = {bytes([i]): i for i in range(clear)}

    out = bytearray()
    bitbuf, bitcnt = 0, 0

    def emit(code: int) -> None:
        nonlocal bitbuf, bitcnt
        bitbuf |= code << bitcnt
        bitcnt += code_size
        while bitcnt >= 8:
            out.append(bitbuf & 0xFF)
            bitbuf >>= 8
            bitcnt -= 8

    emit(clear)
    if not indices:
        emit(end)
    else:
        cur = bytes([indices[0]])
        for b in indices[1:]:
            nxt = cur + bytes([b])
            if nxt in table:
                cur = nxt
                continue
            emit(table[cur])
            if dict_size < 4096:
                table[nxt] = dict_size
                dict_size += 1
                if dict_size > (1 << code_size) and code_size < 12:
                    code_size += 1
            else:
                emit(clear)
                table = {bytes([i]): i for i in range(clear)}
                dict_size = end + 1
                code_size = min_code_size + 1
            cur = bytes([b])
        emit(table[cur])
        emit(end)
    if bitcnt:
        out.append(bitbuf & 0xFF)

    # 切成 255 字节的分块
    blocks = bytearray()
    for i in range(0, len(out), 255):
        chunk = out[i:i + 255]
        blocks.append(len(chunk))
        blocks += chunk
    blocks.append(0)
    return bytes(blocks)


def write_gif(path: str, frames: list[bytes], palette, delays: list[int]) -> None:
    size = 512  # 由调用方保证
    w = h = int(len(frames[0]) ** 0.5 / 1) if False else size
    gif = bytearray()
    gif += b'GIF89a'
    gif += struct.pack('<HH', w, h)
    gif += bytes([0xF7, 0, 0])  # 全局调色板 256 色
    pal = bytearray()
    for i in range(256):
        if i < len(palette):
            pal += bytes(palette[i])
        else:
            pal += b'\x00\x00\x00'
    gif += pal

    # NETSCAPE 循环扩展
    gif += b'\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00'

    lut = build_lut(palette)
    for frame, delay in zip(frames, delays):
        idx = quantize(frame, lut)
        gif += b'\x21\xF9\x04\x04' + struct.pack('<H', delay) + b'\x00\x00'
        gif += b'\x2C' + struct.pack('<HHHH', 0, 0, w, h) + b'\x00'
        gif += bytes([8])
        gif += lzw_encode(idx, 8)
    gif += b'\x3B'
    open(path, 'wb').write(bytes(gif))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('dir')
    ap.add_argument('out')
    ap.add_argument('--size', type=int, default=512)
    ap.add_argument('--hold', type=int, default=320)
    ap.add_argument('--blend', type=int, default=4)
    args = ap.parse_args()

    files = sorted(glob.glob(os.path.join(args.dir, '*_norm.png')))
    if not files:
        files = sorted(f for f in glob.glob(os.path.join(args.dir, '*.png'))
                       if not f.endswith('_norm.png'))
    if len(files) < 2:
        print(f'{args.dir}: 至少需要两帧')
        return

    base = []
    for f in files:
        w, h, ch, px = read_png(f)
        rgb = to_rgb(w, h, ch, px)
        base.append(resize(rgb, w, h, args.size))

    # 帧序列：A 停 → 淡化到 B → B 停 → 淡化回 A
    frames: list[bytes] = []
    delays: list[int] = []
    for i in range(len(base)):
        a = base[i]
        b = base[(i + 1) % len(base)]
        frames.append(a)
        delays.append(args.hold)
        for k in range(1, args.blend + 1):
            t = k / (args.blend + 1)
            frames.append(blend(a, b, t))
            delays.append(80)

    # 调色板从所有帧里采样
    samples = []
    for fr in frames:
        for i in range(0, len(fr), 3 * 37):  # 稀疏采样，够用
            samples.append((fr[i], fr[i + 1], fr[i + 2]))
    palette = median_cut(samples, 256)

    os.makedirs(os.path.dirname(args.out) or '.', exist_ok=True)
    write_gif(args.out, frames, palette, delays)
    kb = os.path.getsize(args.out) / 1024
    print(f'{args.out}: {len(frames)} 帧, {args.size}px, {kb:.0f} KB')


if __name__ == '__main__':
    main()
