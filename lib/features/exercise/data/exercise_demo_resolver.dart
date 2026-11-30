import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:fittrack/features/exercise/data/exercise_catalog.dart';

/// 把一个动作名（大概率是中文）解析成 ExerciseDB 的 exerciseId
///
/// 为什么需要它：静态映射只覆盖内置的 32 个动作，用户自己加的动作
/// （「侧提膝」「绳索面拉」…）永远是"没有示范"。这里做三件事：
///
/// 1. **中文拆词**：把「侧提膝」拆成 side + knee + raise。ExerciseDB 只有
///    英文目录，不翻译就搜不到任何东西。
/// 2. **搜索 + 打分**：按拆出的英文词查接口，只接受"词基本都命中"的候选，
///    宁可没有也不给错的动作示范 —— 教错动作比不给示范更糟。
/// 3. **落盘缓存**：同一个名字只查一次；查不到也记下来，避免每次打开都发请求。
class ExerciseDemoResolver {
  /// 缓存文件版本：词典或算法大改时 +1，旧结果自动作废
  static const _cacheVersion = 2;

  /// 随包发布的 1500 条目录（懒加载，第一次匹配时才读资产）
  ExerciseCatalog? _catalog;
  final ExerciseCatalog? _injectedCatalog;

  final Future<Directory> Function() _dir;

  /// 进程内缓存（名字 → id / null）
  final Map<String, String?> _memo = {};

  _MatchStore? _store;

  ExerciseDemoResolver({
    Future<Directory> Function()? dir,
    ExerciseCatalog? catalog,
  })  : _dir = dir ?? _defaultDir,
        _injectedCatalog = catalog;

  static Future<Directory> _defaultDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'exercise_demo'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<ExerciseCatalog> _ensureCatalog() async =>
      _catalog ??= _injectedCatalog ?? await ExerciseCatalog.load();

  /// 解析入口：拿到一个可下载的 exerciseId（拿不到返回 null）
  ///
  /// 优先级：手动指定 > 本地自动匹配（有缓存）。
  /// 自动匹配只在本机算，不联网 —— 目录已经随包发布了。
  Future<String?> resolveId(String exerciseName) async {
    final key = exerciseName.trim();
    if (key.isEmpty) return null;

    final store = await _ensureStore();
    if (store.manual.containsKey(key)) return store.manual[key];
    if (_memo.containsKey(key)) return _memo[key];
    if (store.auto.containsKey(key)) {
      return _memo[key] = store.auto[key];
    }

    final id = await _autoMatch(key);
    _memo[key] = id;
    store.auto[key] = id;
    await _save(store);
    return id;
  }

  /// 手动指定（用户从目录里挑了一个）；传 null 表示"这个动作确实没有"
  Future<void> setManualPick(String exerciseName, String? id) async {
    final key = exerciseName.trim();
    if (key.isEmpty) return;
    final store = await _ensureStore();
    store.manual[key] = id;
    _memo[key] = id;
    await _save(store);
  }

  /// 给"手动挑一个"用的候选：先按拆词匹配，匹配不到就把整个目录给出去
  Future<List<CatalogEntry>> suggestions(String exerciseName) async {
    final catalog = await _ensureCatalog();
    final tokens = englishTokensOf(exerciseName);
    final matched = catalog.match(tokens, limit: 30);
    if (matched.isNotEmpty) return matched;
    return catalog.search('', limit: 40);
  }

  Future<List<CatalogEntry>> searchCatalog(String query) async {
    final catalog = await _ensureCatalog();
    // 中文关键词先翻译成英文再搜
    final tokens = englishTokensOf(query);
    final effective = tokens.isEmpty ? query : tokens.join(' ');
    return catalog.search(effective);
  }

  Future<String?> _autoMatch(String name) async {
    final tokens = englishTokensOf(name);
    if (tokens.isEmpty) return null;
    final catalog = await _ensureCatalog();
    final hits = catalog.match(tokens, limit: 1);
    return hits.isEmpty ? null : hits.first.id;
  }

  // ───────────── 中文 → 英文 ─────────────

  /// 把动作名拆成英文检索词（覆盖不到的词直接丢弃）
  static List<String> englishTokensOf(String name) {
    final out = <String>[];
    final lower = name.toLowerCase();
    var i = 0;
    while (i < lower.length) {
      // 英文/数字：整段原样保留（"HIIT 开合跳"、"T 字划船"）
      final ch = lower.codeUnitAt(i);
      if (_isAsciiWord(ch)) {
        var j = i;
        while (j < lower.length && _isAsciiWord(lower.codeUnitAt(j))) {
          j++;
        }
        out.add(lower.substring(i, j));
        i = j;
        continue;
      }

      // 中文：从长到短找词典里最长的匹配（"侧平举"优先于"侧"+"平举"）
      var matched = false;
      for (var len = _maxTermLength; len >= 1; len--) {
        if (i + len > lower.length) continue;
        final slice = lower.substring(i, i + len);
        final en = _terms[slice];
        if (en != null) {
          out.addAll(en.split(' '));
          i += len;
          matched = true;
          break;
        }
      }
      if (!matched) i++; // 没收录的字跳过
    }
    // 纯数字（"90度卷腹"的 90、"3秒"的 3）在目录里几乎不存在，
    // 留着只会把覆盖率拉到 70% 以下，让整条动作匹配失败
    return out.where((t) => int.tryParse(t) == null).toList();
  }

  static bool _isAsciiWord(int c) =>
      (c >= 97 && c <= 122) || (c >= 48 && c <= 57);

  static final int _maxTermLength =
      _terms.keys.map((k) => k.length).reduce((a, b) => a > b ? a : b);

  /// 中文词 → 英文检索词（值可以多词）
  ///
  /// 只收"能提高命中率"的词，不求全：宁可拆不出来（→ 没有示范），
  /// 也不要拆出一堆泛词导致匹配到不相干的动作。
  static const Map<String, String> _terms = {
    // ── 动作族 ──
    '深蹲': 'squat',
    '硬拉': 'deadlift',
    '卧推': 'bench press',
    '推举': 'overhead press',
    '肩推': 'shoulder press',
    '划船': 'row',
    '下拉': 'pulldown',
    '弯举': 'curl',
    '臂屈伸': 'extension',
    '屈伸': 'extension',
    '飞鸟': 'fly',
    '夹胸': 'fly',
    '平举': 'raise',
    '侧平举': 'lateral raise',
    '前平举': 'front raise',
    '提膝': 'knee raise',
    '举腿': 'leg raise',
    '卷腹': 'crunch',
    '仰卧起坐': 'sit-up',
    '平板支撑': 'plank',
    '侧支撑': 'side plank',
    '俯卧撑': 'push-up',
    '引体向上': 'pull-up',
    '臂屈伸撑': 'dip',
    '双杠': 'dip',
    '臀桥': 'glute bridge',
    '臀推': 'hip thrust',
    '腿举': 'leg press',
    '腿弯举': 'leg curl',
    '腿屈伸': 'leg extension',
    '提踵': 'calf raise',
    '小腿': 'calf',
    '弓步': 'lunge',
    '箭步': 'lunge',
    '开合跳': 'jumping jack',
    '波比': 'burpee',
    '高抬腿': 'high knees',
    '登山跑': 'mountain climber',
    '转体': 'twist',
    '面拉': 'face pull',
    '耸肩': 'shrug',
    '早安式': 'good morning',
    '跳绳': 'jump rope',
    '跑步': 'running',
    '拉伸': 'stretch',
    '挺身': 'back extension',
    '俯身': 'bent over',
    // ── 器械 / 姿态修饰 ──
    '哑铃': 'dumbbell',
    '杠铃': 'barbell',
    '壶铃': 'kettlebell',
    '弹力带': 'band',
    '绳索': 'cable',
    '史密斯': 'smith',
    '器械': 'machine',
    '单臂': 'single arm',
    '单腿': 'single leg',
    '交替': 'alternate',
    '窄距': 'close grip',
    '宽距': 'wide grip',
    '反握': 'reverse grip',
    '上斜': 'incline',
    '下斜': 'decline',
    '坐姿': 'seated',
    '站姿': 'standing',
    '俯卧': 'lying',
    '仰卧': 'lying',
    '侧卧': 'side lying',
    '侧': 'side',
    '前': 'front',
    '后': 'rear',
    '俯身划船': 'bent over row',
    '直腿': 'straight leg',
    '屈腿': 'bent leg',
  };

  // ───────────── 磁盘缓存 ─────────────

  Future<_MatchStore> _ensureStore() async {
    if (_store != null) return _store!;
    try {
      final dir = await _dir();
      final file = File(p.join(dir.path, 'matches.json'));
      if (!await file.exists()) return _store = _MatchStore();
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map || raw['v'] != _cacheVersion) return _store = _MatchStore();
      return _store = _MatchStore.decode(raw);
    } catch (_) {
      return _store = _MatchStore();
    }
  }

  Future<void> _save(_MatchStore store) async {
    try {
      final dir = await _dir();
      final file = File(p.join(dir.path, 'matches.json'));
      await file.writeAsString(jsonEncode(store.encode()));
    } catch (_) {
      // 缓存写不进去不影响使用
    }
  }
}

/// matches.json 的结构：手动指定和自动匹配分开存
///
/// 分开是为了让"以后再点一次自动匹配"不会覆盖用户亲手选的那个。
class _MatchStore {
  final Map<String, String?> manual;
  final Map<String, String?> auto;

  _MatchStore({Map<String, String?>? manual, Map<String, String?>? auto})
      : manual = manual ?? {},
        auto = auto ?? {};

  factory _MatchStore.decode(Map raw) {
    Map<String, String?> read(Object? m) => {
          if (m is Map)
            for (final e in m.entries)
              e.key.toString(): e.value is String ? e.value as String : null,
        };
    return _MatchStore(manual: read(raw['manual']), auto: read(raw['auto']));
  }

  Map<String, dynamic> encode() => {
        'v': ExerciseDemoResolver._cacheVersion,
        'manual': manual,
        'auto': auto,
      };
}
