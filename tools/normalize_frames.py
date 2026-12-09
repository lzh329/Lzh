#!/usr/bin/env python3
"""把一组动作帧归一化：裁掉白边 → 统一高度 → 底部对齐 → 输出同尺寸 PNG。

为什么需要它：出图模型给的"机位"不可靠，同一动作的两帧经常一大一小、
脚底不在一条线上，直接拼动画就会跳。这个脚本用像素级包围盒把每帧的
角色缩放到同一高度、贴到同一条基线上，动画就稳了。

只处理 8bit RGB/RGBA、非隔行的 PNG（出图工具给的都是这种）。

用法：
    python tools/normalize_frames.py <目录> [--height 850] [--canvas 1024]
"""
from __future__ import annotations

import argparse
import glob
import os
import struct
import zlib


# ── PNG 读写 ────────────────────────────────────────────────

def read_png(path: str) -> tuple[int, int, int, bytes]:
    """返回 (w, h, channels, 像素字节)。支持 colortype 2(RGB) / 6(RGBA)。"""
    data = open(path, 'rb').read()
    assert data[:8] == b'\x89PNG\r\n\x1a\n', '不是 PNG'

    pos = 8
    idat = bytearray()
    w = h = bit = ct = 0
    while pos < len(data):
        (length,) = struct.unpack('>I', data[pos:pos + 4])
        ctype = data[pos + 4:pos + 8]
        body = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if ctype == b'IHDR':
            w, h, bit, ct, _, _, interlace = struct.unpack('>IIBBBBB', body)
            assert bit == 8 and ct in (2, 6) and interlace == 0, \
                f'只支持 8bit RGB/RGBA 非隔行，实际 bit={bit} ct={ct} interlace={interlace}'
        elif ctype == b'IDAT':
            idat += body
        elif ctype == b'IEND':
            break

    ch = 3 if ct == 2 else 4
    raw = zlib.decompress(bytes(idat))
    stride = w * ch
    out = bytearray(w * h * ch)

    prev = bytearray(stride)
    p = 0
    for y in range(h):
        f = raw[p]
        p += 1
        line = bytearray(raw[p:p + stride])
        p += stride
        if f == 1:      # Sub
            for i in range(ch, stride):
                line[i] = (line[i] + line[i - ch]) & 0xFF
        elif f == 2:    # Up
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif f == 3:    # Average
            for i in range(stride):
                a = line[i - ch] if i >= ch else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 0xFF
        elif f == 4:    # Paeth
            for i in range(stride):
                a = line[i - ch] if i >= ch else 0
                b = prev[i]
                c = prev[i - ch] if i >= ch else 0
                pp = a + b - c
                pa, pb, pc = abs(pp - a), abs(pp - b), abs(pp - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 0xFF
        out[y * stride:(y + 1) * stride] = line
        prev = line

    return w, h, ch, bytes(out)


def write_png(path: str, w: int, h: int, rgb: bytes) -> None:
    """写 8bit RGB PNG（filter 0）。"""
    stride = w * 3
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += rgb[y * stride:(y + 1) * stride]

    def chunk(tag: bytes, body: bytes) -> bytes:
        return (struct.pack('>I', len(body)) + tag + body +
                struct.pack('>I', zlib.crc32(tag + body) & 0xFFFFFFFF))

    png = (b'\x89PNG\r\n\x1a\n' +
           chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) +
           chunk(b'IDAT', zlib.compress(bytes(raw), 6)) +
           chunk(b'IEND', b''))
    open(path, 'wb').write(png)


# ── 归一化 ──────────────────────────────────────────────────

def to_rgb(w: int, h: int, ch: int, px: bytes) -> bytearray:
    """RGBA → 白底 RGB。"""
    if ch == 3:
        return bytearray(px)
    out = bytearray(w * h * 3)
    for i in range(w * h):
        r, g, b, a = px[i * 4:i * 4 + 4]
        if a == 255:
            out[i * 3] = r
            out[i * 3 + 1] = g
            out[i * 3 + 2] = b
        else:
            out[i * 3] = (r * a + 255 * (255 - a)) // 255
            out[i * 3 + 1] = (g * a + 255 * (255 - a)) // 255
            out[i * 3 + 2] = (b * a + 255 * (255 - a)) // 255
    return out


def bbox(w: int, h: int, rgb: bytearray, thr: int = 246) -> tuple[int, int, int, int]:
    """非白像素的包围盒（白底图专用）。"""
    x0, y0, x1, y1 = w, h, -1, -1
    stride = w * 3
    for y in range(h):
        row = rgb[y * stride:(y + 1) * stride]
        # 快速跳过整行全白
        if min(row) >= thr:
            continue
        for x in range(w):
            i = x * 3
            if row[i] < thr or row[i + 1] < thr or row[i + 2] < thr:
                if x < x0:
                    x0 = x
                if x > x1:
                    x1 = x
                if y < y0:
                    y0 = y
                if y > y1:
                    y1 = y
    if x1 < 0:
        return 0, 0, w - 1, h - 1
    return x0, y0, x1, y1


def blit_scaled(src: bytearray, sw: int, sh: int,
                sx0: int, sy0: int, sx1: int, sy1: int,
                dst: bytearray, dw: int, dh: int,
                ox: int, oy: int, tw: int, th: int) -> None:
    """把 src 的 (sx0,sy0)-(sx1,sy1) 区域双线性缩放到 dst 的 (ox,oy) 尺寸 tw×th。"""
    cw, chh = sx1 - sx0 + 1, sy1 - sy0 + 1
    for ty in range(th):
        sy_f = sy0 + (ty + 0.5) * chh / th - 0.5
        y0 = int(sy_f)
        fy = sy_f - y0
        y1 = min(y0 + 1, sy0 + chh - 1)
        y0 = max(y0, sy0)
        dy = oy + ty
        if dy < 0 or dy >= dh:
            continue
        drow = dy * dw * 3
        for tx in range(tw):
            sx_f = sx0 + (tx + 0.5) * cw / tw - 0.5
            x0 = int(sx_f)
            fx = sx_f - x0
            x1 = min(x0 + 1, sx0 + cw - 1)
            x0 = max(x0, sx0)
            dx = ox + tx
            if dx < 0 or dx >= dw:
                continue
            i00 = (y0 * sw + x0) * 3
            i01 = (y0 * sw + x1) * 3
            i10 = (y1 * sw + x0) * 3
            i11 = (y1 * sw + x1) * 3
            for c in range(3):
                top = src[i00 + c] * (1 - fx) + src[i01 + c] * fx
                bot = src[i10 + c] * (1 - fx) + src[i11 + c] * fx
                dst[drow + dx * 3 + c] = int(top * (1 - fy) + bot * fy)


def normalize(path: str, out_path: str, canvas: int, target_h: int,
              baseline: int, scale: float | None = None) -> tuple[str, float, int]:
    """返回 (日志, 本帧用的缩放比, 本帧 bbox 高度)。

    scale 传 None 时按"这一帧的高度拉满 target_h"（单帧用）；
    传了具体值时按它缩放 —— 同组多帧必须共用同一个 scale，
    否则深蹲这种"本来就矮一截"的姿势会被拉成和站姿一样高。
    """
    w, h, ch, px = read_png(path)
    rgb = to_rgb(w, h, ch, px)
    x0, y0, x1, y1 = bbox(w, h, rgb)

    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    use = scale if scale is not None else target_h / bh
    tw, th = max(1, int(bw * use)), max(1, int(bh * use))
    if tw > canvas * 0.96:
        # 太宽（比如开合跳张开腿）：按宽度收，纵向按同比例缩
        k = canvas * 0.96 / tw
        tw, th = int(tw * k), int(th * k)

    dst = bytearray(b'\xff' * (canvas * canvas * 3))
    ox = (canvas - tw) // 2
    oy = baseline - th
    blit_scaled(rgb, w, h, x0, y0, x1, y1, dst, canvas, canvas, ox, oy, tw, th)
    write_png(out_path, canvas, canvas, bytes(dst))
    log = f'{os.path.basename(path)}: bbox {bw}x{bh} → {tw}x{th} @({ox},{oy})'
    return log, use, bh


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('dir')
    ap.add_argument('--canvas', type=int, default=1024)
    ap.add_argument('--height', type=int, default=820)
    ap.add_argument('--baseline', type=int, default=940)
    args = ap.parse_args()

    files = sorted(glob.glob(os.path.join(args.dir, '*.png')))
    files = [f for f in files if not f.endswith('_norm.png')]
    if not files:
        print('目录里没有 png')
        return

    # 第一遍：量一遍每帧的高度，取最大值当"站立基准"
    heights = []
    for f in files:
        w, h, ch, px = read_png(f)
        x0, y0, x1, y1 = bbox(w, h, to_rgb(w, h, ch, px))
        heights.append(y1 - y0 + 1)
    scale = args.height / max(heights)
    print(f'同组缩放比 {scale:.3f}（最高帧 {max(heights)}px → {args.height}px）')

    for f in files:
        out = f[:-4] + '_norm.png'
        log, _, _ = normalize(f, out, args.canvas, args.height, args.baseline,
                              scale=scale)
        print(log)


if __name__ == '__main__':
    main()
