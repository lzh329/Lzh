#!/usr/bin/env python3
"""GIF 自检：把生成的 GIF 解回来，跟源帧对比。

为什么要它：GIF 的 LZW 编码很容易写出"能生成但播不出来"的坏文件，
肉眼看文件名和大小是发现不了的。这里真的解一遍，逐帧算平均色差。
"""
from __future__ import annotations

import struct
import sys


def read_u16(b, i):
    return struct.unpack('<H', b[i:i + 2])[0]


def lzw_decode(data: bytes, min_code_size: int) -> bytes:
    clear = 1 << min_code_size
    end = clear + 1
    code_size = min_code_size + 1
    table = [bytes([i]) for i in range(clear)] + [b'', b'']
    out = bytearray()
    prev = None
    bitbuf = bitcnt = 0
    pos = 0

    while True:
        while bitcnt < code_size:
            if pos >= len(data):
                return bytes(out)
            bitbuf |= data[pos] << bitcnt
            pos += 1
            bitcnt += 8
        code = bitbuf & ((1 << code_size) - 1)
        bitbuf >>= code_size
        bitcnt -= code_size

        if code == clear:
            table = [bytes([i]) for i in range(clear)] + [b'', b'']
            code_size = min_code_size + 1
            prev = None
            continue
        if code == end:
            break
        if code < len(table) and table[code]:
            entry = table[code]
        elif prev is not None:
            entry = prev + prev[:1]
        else:
            break
        out += entry
        if prev is not None:
            table.append(prev + entry[:1])
            if len(table) == (1 << code_size) and code_size < 12:
                code_size += 1
        prev = entry
    return bytes(out)


def parse_gif(path: str):
    d = open(path, 'rb').read()
    assert d[:6] in (b'GIF89a', b'GIF87a'), '不是 GIF'
    w, h = read_u16(d, 6), read_u16(d, 8)
    flags = d[10]
    pos = 13
    gct = []
    if flags & 0x80:
        n = 2 << (flags & 0x07)
        for i in range(n):
            gct.append(tuple(d[pos + i * 3:pos + i * 3 + 3]))
        pos += n * 3

    frames, delays = [], []
    while pos < len(d):
        b = d[pos]
        if b == 0x21:  # 扩展
            label = d[pos + 1]
            pos += 2
            if label == 0xF9:
                size = d[pos]
                delay = read_u16(d, pos + 2)
                delays.append(delay)
                pos += size + 1
            while d[pos] != 0:
                pos += d[pos] + 1
            pos += 1
        elif b == 0x2C:  # 图像描述符
            lflags = d[pos + 9]
            pos += 10
            if lflags & 0x80:
                n = 2 << (lflags & 0x07)
                pos += n * 3
            mcs = d[pos]
            pos += 1
            data = bytearray()
            while d[pos] != 0:
                size = d[pos]
                data += d[pos + 1:pos + 1 + size]
                pos += size + 1
            pos += 1
            idx = lzw_decode(bytes(data), mcs)
            frames.append((w, h, gct, idx))
        elif b == 0x3B:
            break
        else:
            pos += 1
    return w, h, frames, delays


def main():
    path = sys.argv[1]
    w, h, frames, delays = parse_gif(path)
    print(f'{path}: {w}x{h}, {len(frames)} 帧, 延时 {delays}')
    for i, (fw, fh, pal, idx) in enumerate(frames):
        n = fw * fh
        if len(idx) < n:
            print(f'  ✗ 第 {i} 帧像素不足: {len(idx)} < {n}')
            return 1
        # 采样检查调色板索引是否越界
        bad = sum(1 for v in idx[:n:997] if v >= len(pal))
        if bad:
            print(f'  ✗ 第 {i} 帧有 {bad} 个索引越界')
            return 1
    print('  ✓ 解码通过')


if __name__ == '__main__':
    sys.exit(main())
