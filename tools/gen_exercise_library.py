#!/usr/bin/env python3
"""把 ExerciseDB 的英文动作名翻成中文，生成 lib/core/database/exercise_library_data.dart

为什么要"能翻就翻、翻不准留英文"：1500 条里大量是复合器械动作，硬逐词翻
会出现「辅助悬垂带甩腿提膝」这种读不懂的名字。规则是**所有词都认识才翻**，
只要有一个词不认识就保留英文原名 —— 至少搜 `squat` 能搜到。

用法：
    python tools/gen_exercise_library.py --catalog .tools/exdb/exercises.json
    python tools/gen_exercise_library.py --fetch        # 直接抓 API

注意：改了词典后要同步给 ExerciseDemoResolver 的中文词典（反向），
否则用户在「手动挑一个」里用中文搜不到新词。
"""
from __future__ import print_function

import argparse
import json
import re
import sys
import urllib.parse
import urllib.request
from collections import Counter

# 英文 → 中文。只收意思明确、在动作名里高频的词。
# 顺序无关，翻译时按英文原词的顺序拼（英文语序 = 中文器械+姿态+动作的语序）。
TERMS = {
    # 器械
    'barbell': '杠铃', 'dumbbell': '哑铃', 'cable': '绳索', 'machine': '器械',
    'smith': '史密斯', 'kettlebell': '壶铃', 'band': '弹力带', 'bodyweight': '徒手',
    'assisted': '辅助', 'weighted': '负重', 'ez': '曲杆', 'stability': '稳定',
    'suspension': '悬吊', 'sled': '倒蹬', 'leverage': '器械', 'rope': '绳索',
    'bosu': '波速球', 'ball': '球', 'roller': '滚轮', 'towel': '毛巾',
    'medicine': '药球', 'v': 'V', 'bar': '杆', 'attachment': '附件',
    # 动作
    'squat': '深蹲', 'deadlift': '硬拉', 'bench': '卧推', 'press': '推举',
    'row': '划船', 'pulldown': '下拉', 'pull': '拉', 'push': '推',
    'curl': '弯举', 'extension': '伸展', 'fly': '飞鸟', 'raise': '平举',
    'lunge': '箭步蹲', 'crunch': '卷腹', 'plank': '平板支撑', 'dip': '臂屈伸',
    'dips': '臂屈伸', 'shrug': '耸肩', 'thrust': '顶髋', 'bridge': '臀桥',
    'kickback': '后踢', 'pullover': '仰卧上拉', 'pushdown': '下压',
    'crossover': '交叉', 'twist': '转体', 'rotation': '旋转', 'clean': '翻举',
    'jump': '跳', 'run': '跑', 'walk': '走', 'swim': '游泳', 'hold': '保持',
    'stretch': '拉伸', 'pose': '式', 'step': '台阶', 'march': '踏步',
    'climber': '爬山', 'burpee': '波比', 'kick': '踢', 'touch': '触',
    'raise': '平举', 'lift': '上举', 'swing': '摆荡', 'carry': '提',
    # 姿态 / 修饰
    'side': '侧', 'front': '前', 'rear': '后', 'back': '背', 'reverse': '反',
    'incline': '上斜', 'decline': '下斜', 'seated': '坐姿', 'standing': '站姿',
    'lying': '俯卧', 'kneeling': '跪姿', 'prone': '俯卧', 'supine': '仰卧',
    'single': '单', 'two': '双', 'arm': '臂', 'arms': '臂', 'leg': '腿',
    'alternate': '交替', 'alternating': '交替', 'close': '窄', 'wide': '宽',
    'narrow': '窄', 'grip': '握', 'bent': '屈', 'straight': '直', 'full': '全',
    'split': '分腿', 'parallel': '平行', 'hanging': '悬垂', 'upright': '直立',
    'overhead': '过头', 'military': '军式', 'lateral': '侧', 'hammer': '锤式',
    'preacher': '牧师椅', 'concentration': '集中', 'cross': '交叉',
    'twisting': '转体', 'behind': '后', 'floor': '地面', 'wall': '靠墙',
    'head': '头', 'toe': '脚尖', 'knees': '膝', 'hands': '手', 'lower': '下',
    'high': '高', 'low': '低', 'middle': '中', 'front': '前',
    # 肌群 / 身体
    'hip': '髋', 'glute': '臀', 'calf': '小腿', 'hamstring': '腘绳肌',
    'quad': '股四头肌', 'ab': '腹', 'abs': '腹', 'oblique': '腹斜肌',
    'chest': '胸', 'shoulder': '肩', 'biceps': '肱二头肌', 'triceps': '肱三头肌',
    'forearm': '前臂', 'wrist': '腕', 'neck': '颈', 'knee': '膝', 'delt': '三角肌',
    'lat': '背阔肌', 'pec': '胸肌', 'trap': '斜方肌', 'spine': '脊柱',
    'erector': '竖脊肌', 'core': '核心', 'thigh': '大腿', 'ankle': '踝',
    'elbow': '肘', 'scapula': '肩胛', 'adductor': '内收肌', 'abductor': '外展肌',
    # 二轮补充：常见修饰与动作变式
    'forward': '前', 'inverse': '反', 'inverted': '倒', 'neutral': '中立',
    'stiff': '直腿', 'suspended': '悬吊', 'bend': '屈', 'bent': '屈',
    'palm': '掌', 'palms': '掌', 'hand': '手', 'muscle': '肌', 'support': '支撑',
    'abduction': '外展', 'adduction': '内收', 'extension': '伸展', 'flexion': '屈曲',
    'rollout': '滚出', 'planche': '水平支撑', 'russian': '俄罗斯', 'sumo': '相扑',
    'snatch': '抓举', 'tap': '触', 'double': '双', 'vertical': '垂直', 'pike': '屈体',
    'inner': '内', 'outer': '外', 'underhand': '反握', 'overhand': '正握',
    'french': '法式', 'twisted': '转体', 'flexor': '屈肌', 'extensor': '伸肌',
    'hack': '哈克', 'blaster': '轰炸式', 'spider': '蜘蛛式', 'iron': '铁',
    'against': '靠', 'extended': '伸直', 'through': '穿', 'bars': '杠',
    'range': '幅度', 'jack': '跳', 'sit': '坐', 'chin': '颏', 'body': '身体',
    'grip': '握', 'hold': '保持', 'thigh': '大腿', 'hip': '髋', 'legs': '腿',
}

# 直接丢掉的词（英文虚词，翻出来只会让中文更别扭）
STOP = {'the', 'a', 'an', 'of', 'on', 'in', 'at', 'to', 'and', 'with', 'for',
        'by', 'from', 'your', 'his', 'her', 'its', 'into', 'up', 'down'}

# 多词短语优先整体翻译（避免 "exercise ball" 变成"练习球"）
PHRASES = [
    ('exercise ball', '瑞士球'),
    ('pull-up', '引体向上'),
    ('push-up', '俯卧撑'),
    ('sit-up', '仰卧起坐'),
    ('chin-up', '反握引体'),
    ('good morning', '早安式'),
    ('face pull', '面拉'),
    ('farmers walk', '农夫行走'),
    ('farmer\'s walk', '农夫行走'),
    ('jumping jack', '开合跳'),
    ('mountain climber', '登山跑'),
    ('leg press', '腿举'),
    ('leg curl', '腿弯举'),
    ('leg extension', '腿屈伸'),
    ('calf raise', '提踵'),
    ('hip thrust', '臀推'),
    ('glute bridge', '臀桥'),
    ('front squat', '颈前深蹲'),
    ('romanian deadlift', '罗马尼亚硬拉'),
    ('lateral raise', '侧平举'),
    ('front raise', '前平举'),
    ('rear delt', '后束'),
    ('bent over', '俯身'),
    ('close grip', '窄距'),
    ('wide grip', '宽距'),
    ('reverse grip', '反握'),
    ('single arm', '单臂'),
    ('single leg', '单腿'),
    ('one arm', '单臂'),
    ('two arm', '双臂'),
    ('straight leg', '直腿'),
    ('high knees', '高抬腿'),
    ('bench press', '卧推'),
    ('muscle up', '双力臂'),
    ('hip raise', '抬髋'),
    ('leg raise', '举腿'),
    ('knee raise', '提膝'),
    ('calf press', '提踵'),
    ('shoulder press', '肩推举'),
    ('chest press', '胸推'),
    ('pallof press', '帕洛夫推'),
    ('push press', '借力推举'),
]

MUSCLE = {
    'chest': '胸部', 'back': '背部', 'upper legs': '腿部', 'lower legs': '小腿',
    'upper arms': '手臂', 'lower arms': '前臂', 'shoulders': '肩部',
    'waist': '核心', 'cardio': '全身', 'neck': '颈部',
}

# 翻出来只会添乱的词
DROP = {'attachment', 'exercise', 'over', 'version', 'position'}

SKIP_WORDS = re.compile(r"^(the|a|an|to|on|in|at|by|of|and|with|for|from)$")


def normalize(name):
    """小写、去掉连字符和撇号，多词短语先替换成占位"""
    s = name.lower().replace('’', "'")
    return s


def translate(name):
    """返回 (中文名, 未识别词数)"""
    s = normalize(name)
    # 短语先整体替换（长短语优先）
    for en, zh in sorted(PHRASES, key=lambda x: -len(x[0])):
        s = s.replace(en, ' ' + zh + ' ')
    # 连字符/撇号/斜杠当分隔符
    s = re.sub(r"[-/'()]", ' ', s)
    out = []
    miss = 0
    for w in re.findall(r"[a-z0-9]+|[\u4e00-\u9fff]+", s):
        if re.match(r"^[\u4e00-\u9fff]+$", w):
            out.append(w)
            continue
        if w.isdigit() or SKIP_WORDS.match(w) or w in STOP:
            continue
        zh = TERMS.get(w)
        if zh:
            out.append(zh)
        elif w in DROP:
            continue
        else:
            miss += 1
    text = ''.join(out)
    # 「卧推」+「推举」= 卧推推举：相邻重复的两字词只留一个
    text = re.sub(r"(.{2,3})\1", r"\1", text)
    # 单字重复：「直腿腿硬拉」→「直腿硬拉」
    text = re.sub(r"(.)\1", r"\1", text)
    return text, miss


# 「结构干净」才翻：带方位介词 / 括号 / 太长的一律留英文。
# 硬翻的结果是「高膝靠靠墙」「倒划船卧推」这种读不懂的名字，
# 不如直接显示英文 —— 至少是准确的。
BAD_WORDS = {'on', 'against', 'with', 'behind', 'through', 'to', 'into',
             'from', 'over', 'under', 'inside', 'outside', 'across', 'along'}


def is_clean(name):
    s = name.lower()
    if any(ch in s for ch in '()[]/'):
        return False
    words = s.replace('-', ' ').split()
    if len(words) > 5:
        return False
    if any(w in BAD_WORDS for w in words):
        return False
    return True


def category_of(e):
    n = e['name'].lower()
    part = (e.get('bodyParts') or [''])[0]
    if part == 'cardio':
        return 'cardio'
    if 'stretch' in n or 'pose' in n:
        return 'stretch'
    return 'strength'


def fetch_catalog():
    base = 'https://oss.exercisedb.dev/api/v1/exercises'
    out, after = [], None
    while True:
        q = {'limit': '25'}
        if after:
            q['after'] = after
        url = base + '?' + urllib.parse.urlencode(q)
        with urllib.request.urlopen(url, timeout=30) as r:
            d = json.load(r)
        out.extend(d['data'])
        if not d['meta'].get('hasNextPage'):
            break
        after = d['meta']['nextCursor']
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--catalog')
    ap.add_argument('--fetch', action='store_true')
    ap.add_argument('--out',
                    default='lib/core/database/exercise_library_data.dart')
    args = ap.parse_args()

    if args.fetch:
        data = fetch_catalog()
    else:
        data = json.load(open(args.catalog, encoding='utf-8'))

    # 内置 43 条已占用这些 id，目录里重复的剔除
    std = open('lib/features/exercise/domain/exercise_standards.dart',
               encoding='utf-8').read()
    used = set(re.findall(r"demoId: '([^']+)'", std))

    rows, seen_en, seen_zh = [], set(), set()
    stats = Counter()
    for e in sorted(data, key=lambda x: x['name'].lower()):
        en = e['name']
        if e['exerciseId'] in used or en.lower() in seen_en:
            continue
        seen_en.add(en.lower())
        zh, miss = translate(en)
        ok = (miss == 0 and len(zh) >= 2 and zh not in seen_zh
              and not re.search(r"\d", en) and is_clean(en))
        name = zh if ok else en
        seen_zh.add(name)
        stats['zh' if name != en else 'en'] += 1
        rows.append((name, en, e['exerciseId'], category_of(e),
                     MUSCLE.get((e.get('bodyParts') or [''])[0], '全身')))

    tsv = '\n'.join('\t'.join(r) for r in rows)
    header = '''/// ExerciseDB 全量动作库（随包发布，v31 起导入）
///
/// 由 `tools/gen_exercise_library.py` 生成，**不要手改**：
/// 每行 `中文名\\t英文名\\texerciseId\\t分类\\t肌群`。
///
/// 中文名规则：所有词都认识才翻成中文，只要有一个词不认识就保留英文原名。
/// 硬逐词翻出来会出现「辅助悬垂带甩腿提膝」这种读不懂的名字，
/// 不如留英文 —— 至少搜 squat 能搜到。
const String kCatalogLibraryRaw = \'\'\'
'''
    footer = "\n''';\n"
    with open(args.out, 'w', encoding='utf-8', newline='\n') as f:
        f.write(header + tsv + footer)
        # 解析器追加在文件末尾（保持数据与代码同文件，导入处只依赖一个文件）
        f.write(open('tools/_library_parser.dart.txt', encoding='utf-8').read())

    print('导入 %d 条：中文 %d / 英文 %d'
          % (len(rows), stats['zh'], stats['en']), file=sys.stderr)


if __name__ == '__main__':
    main()
