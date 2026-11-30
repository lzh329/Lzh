import 'dart:convert';

import 'package:flutter/services.dart';

/// ExerciseDB 的动作目录（1500 条），随包发布
///
/// 为什么把它塞进 App 而不是每次查接口：
/// - 接口的 `name` 是模糊全文搜索，"cable row" 会返回 Cable Crossover，命中率很差；
/// - 只有本地全量才有得挑 —— 可以对着 1500 个名字算覆盖率，选出最像的那个；
/// - 匹配不再依赖网络，离线也能用（只有动图要下载）。
///
/// 体积：1500 条 × 约 90 字节 ≈ 130 KB，打进 APK 后压缩到几十 KB。
class CatalogEntry {
  final String id;
  final String name;
  final String part;
  final String equipment;

  const CatalogEntry({
    required this.id,
    required this.name,
    this.part = '',
    this.equipment = '',
  });

  factory CatalogEntry.fromJson(Map<String, dynamic> json) => CatalogEntry(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        part: json['part'] as String? ?? '',
        equipment: json['eq'] as String? ?? '',
      );
}

class ExerciseCatalog {
  final List<CatalogEntry> entries;

  const ExerciseCatalog(this.entries);

  static const assetPath = 'assets/exercise_catalog.json';

  /// 从资产加载（App 启动时调一次，之后走内存）
  static Future<ExerciseCatalog> load({
    Future<String> Function(String)? reader,
  }) async {
    final raw = await (reader ?? _readAsset)(assetPath);
    return ExerciseCatalog.parse(raw);
  }

  static Future<String> _readAsset(String path) =>
      rootBundle.loadString(path);

  static ExerciseCatalog parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const ExerciseCatalog([]);
    return ExerciseCatalog([
      for (final item in decoded)
        if (item is Map<String, dynamic>) CatalogEntry.fromJson(item),
    ]);
  }

  bool get isEmpty => entries.isEmpty;

  /// 按英文词组打分，返回最像的几个（可能为空）
  ///
  /// 规则：命中词比例 < 70% 的候选直接淘汰。宁可"没匹配到、让你手动选"，
  /// 也不要给一个名字沾边但动作完全不同的动图 —— 用户是照着它练的。
  List<CatalogEntry> match(List<String> tokens, {int limit = 3}) {
    if (tokens.isEmpty) return const [];
    final scored = <(int, CatalogEntry)>[];
    for (final e in entries) {
      final score = scoreName(e.name, tokens);
      if (score > 0) scored.add((score, e));
    }
    if (scored.isEmpty) return const [];
    scored.sort((a, b) {
      final byScore = b.$1.compareTo(a.$1);
      return byScore != 0 ? byScore : a.$2.name.length - b.$2.name.length;
    });
    return [for (final s in scored.take(limit)) s.$2];
  }

  /// 手动挑选用：名字里包含关键词就算命中（不讲究词覆盖）
  List<CatalogEntry> search(String query, {int limit = 60}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return entries.take(limit).toList();
    final words = q.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final hits = [
      for (final e in entries)
        if (words.every(e.name.toLowerCase().contains)) e,
    ];
    // 完全以关键词开头的排前面，短名字优先
    hits.sort((a, b) {
      int rank(CatalogEntry e) {
        final n = e.name.toLowerCase();
        return n.startsWith(q) ? 0 : (n.contains(q) ? 1 : 2);
      }

      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.name.length - b.name.length;
    });
    return hits.take(limit).toList();
  }

  /// 候选打分：词覆盖率高 + 装饰词少 → 分高；覆盖率 < 70% 返回 -1
  static int scoreName(String candidate, List<String> tokens) {
    final name = candidate.toLowerCase();
    var hit = 0;
    for (final t in tokens) {
      if (name.contains(t)) hit++;
    }
    final coverage = hit / tokens.length;
    if (coverage < 0.7) return -1;

    final words = name
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .length;
    final extra = (words - tokens.length).clamp(0, 99);
    return (coverage * 100).round() - extra * 6;
  }
}
