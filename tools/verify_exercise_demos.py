#!/usr/bin/env python3
"""校验动作示范动图 id 是否真的能下载。

为什么需要这个脚本：ExerciseDB 的目录里有**同名重复条目**，其中一部分
只在 API 里存在、动图却是 404（例如 Forward Lunge 有两个 id，只有一个能下）。
加新动作时手抄 id 很容易抄到坏的那个，界面表现为"示范加载失败"，很容易
被当成网络问题。

用法：
    python tools/verify_exercise_demos.py            # 逐个 HEAD 校验
    python tools/verify_exercise_demos.py --print    # 只打印 id 列表

依赖：系统 curl（不引第三方库）。
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
STANDARDS = ROOT / "lib/features/exercise/domain/exercise_standards.dart"
URL = "https://static.exercisedb.dev/media/{}.gif"

ID_RE = re.compile(r"demoId:\s*'([^']+)'")
NAME_RE = re.compile(r"'([^']+)':\s*ExerciseStandard\(")


def collect():
    text = STANDARDS.read_text(encoding="utf-8")
    # 按条目切块：名字在 ExerciseStandard 前面，demoId 在块内
    out = []
    for match in re.finditer(r"'([^']+)':\s*ExerciseStandard\((.*?)\n  \),", text, re.S):
        name, body = match.group(1), match.group(2)
        demo = ID_RE.search(body)
        out.append((name, demo.group(1) if demo else None))
    return out


def check(exercise_id):
    proc = subprocess.run(
        ["curl", "-s", "-L", "-o", "/dev/null", "-w", "%{http_code}",
         "--max-time", "20", URL.format(exercise_id)],
        capture_output=True,
        text=True,
    )
    return proc.stdout.strip()


def main():
    entries = collect()
    if not entries:
        print("没有解析到任何条目，检查正则是否跟文件格式对不上", file=sys.stderr)
        return 1

    if "--print" in sys.argv:
        for name, demo in entries:
            print(f"{demo or '-':<10} {name}")
        return 0

    bad = []
    for name, demo in entries:
        if demo is None:
            continue
        code = check(demo)
        if code != "200":
            bad.append((name, demo, code))

    total = sum(1 for _, d in entries if d)
    print(f"共 {len(entries)} 个动作，{total} 个配置了示范动图")
    if bad:
        print("以下 id 下载失败（换一个同名条目）：")
        for name, demo, code in bad:
            print(f"  {code}  {demo}  {name}")
        return 1
    print("全部可下载 ✔")
    return 0


if __name__ == "__main__":
    sys.exit(main())
