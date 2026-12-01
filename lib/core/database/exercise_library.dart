import 'package:flutter/services.dart';

/// ExerciseDB 全量动作库（1255 条），运行时从 assets 读取
///
/// 为什么是资源文件而不是 Dart 常量：100 KB 的字符串常量会被编进**每一个**
/// 引用到 database.dart 的测试文件，整个测试套从 1 分钟涨到 4 分钟。
/// 放 assets 只多一次 IO，编译立刻回到原来的量级。
///
/// 文件由 `tools/gen_exercise_library.py` 生成，格式：
/// `中文名\t英文名\texerciseId\t分类\t肌群`
class CatalogExerciseRow {
  final String name;
  final String nameEn;
  final String catalogId;
  final String category;
  final String muscleGroup;

  const CatalogExerciseRow(
    this.name,
    this.nameEn,
    this.catalogId,
    this.category,
    this.muscleGroup,
  );
}

const _assetPath = 'assets/exercise_library.tsv';

List<CatalogExerciseRow>? _rows;
Future<List<CatalogExerciseRow>>? _loading;

/// 解析一次，之后走内存
Future<List<CatalogExerciseRow>> loadCatalogLibrary() {
  final cached = _rows;
  if (cached != null) return Future.value(cached);
  return _loading ??= _load();
}

Future<List<CatalogExerciseRow>> _load() async {
  try {
    final raw = await rootBundle.loadString(_assetPath);
    final rows = <CatalogExerciseRow>[];
    for (final line in raw.split('\n')) {
      if (line.isEmpty) continue;
      final parts = line.split('\t');
      if (parts.length < 5) continue;
      rows.add(CatalogExerciseRow(
        parts[0],
        parts[1],
        parts[2],
        parts[3],
        parts[4],
      ));
    }
    return _rows = rows;
  } catch (_) {
    // 没有 Flutter 绑定时（纯 dart:io 的迁移测试）读不到 assets：
    // 当作"没有目录"，不影响老数据迁移
    return _rows = const [];
  }
}

/// 名字 → 目录 id：导入的动作一眼就能找到示范，不用再拆词匹配
Map<String, String>? _byName;

Future<Map<String, String>> catalogLibraryIdByName() async {
  final cached = _byName;
  if (cached != null) return cached;
  final rows = await loadCatalogLibrary();
  return _byName = {for (final r in rows) r.name: r.catalogId};
}
