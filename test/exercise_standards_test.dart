import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/core/database/database.dart';
import 'package:fittrack/features/exercise/domain/exercise_standards.dart';

import 'fake_database.dart';

/// 动作标准库的完整性：
/// 库里每一个动作都要有标准内容，否则「看示范」在真机上就是空白弹层。
void main() {
  late AppDatabase db;

  setUp(() => db = fakeDatabase());
  tearDown(() => db.close());

  test('内置动作 100% 有标准内容（新增种子动作必须同时补标准）', () async {
    // 只要求内置那 43 条：从 ExerciseDB 全量导入的 1200 多条没有人工要点，
    // 它们的示范靠"导入时记下的 id"，不靠标准表
    final missing = [
      for (final row in kSeedExerciseRows)
        if (standardOf(row.$1) == null) row.$1,
    ];
    expect(missing, isEmpty, reason: '这些动作还没有标准要点：$missing');

    // 库里确实已经有这些内置动作
    final names = (await db.select(db.exercises).get()).map((e) => e.name);
    expect(names, containsAll(kSeedExerciseRows.map((r) => r.$1)));
  });

  test('同样的名字只登记一次（key 就是动作名，不能有别名分裂）', () {
    final names = kExerciseStandards.keys.toList();
    expect(names.toSet().length, names.length);
    for (final entry in kExerciseStandards.entries) {
      expect(entry.key.trim(), entry.key, reason: '${entry.key} 首尾有空格');
      expect(entry.value.nameEn.trim(), isNotEmpty);
      expect(entry.value.equipment.trim(), isNotEmpty);
    }
  });

  test('每个动作至少 2 条要点，且都有常见错误', () {
    for (final entry in kExerciseStandards.entries) {
      final s = entry.value;
      expect(s.cues.length, greaterThanOrEqualTo(2),
          reason: '${entry.key} 的要点太少，照着做不起来');
      for (final cue in s.cues) {
        expect(cue.trim(), isNotEmpty, reason: '${entry.key} 有空要点');
      }
      expect(s.mistakes, isNotEmpty, reason: '${entry.key} 没写常见错误');
    }
  });

  test('示范 id 不重复，URL 拼接正确', () {
    final seen = <String, String>{};
    for (final entry in kExerciseStandards.entries) {
      final id = entry.value.demoId;
      if (id == null) continue;
      expect(id.trim(), id);
      expect(seen.containsKey(id), isFalse,
          reason: '${entry.key} 和 ${seen[id]} 指向同一个示范（$id）');
      seen[id] = entry.key;
      expect(entry.value.demoUrl,
          'https://static.exercisedb.dev/media/$id.gif');
    }
    // 至少大半动作有动图，否则这个功能不值得做
    expect(seen.length, greaterThanOrEqualTo(20));
  });

  test('没有示范的动作必须有 note 说明为什么（不能留白）', () {
    for (final entry in kExerciseStandards.entries) {
      if (entry.value.hasDemo) continue;
      expect(entry.value.note, isNotNull,
          reason: '${entry.key} 没有动图，也没告诉用户为什么');
    }
  });

  test('标准叫法与现名不同时才给 standardCn（避免"标准叫法：深蹲"这种废话）', () {
    for (final entry in kExerciseStandards.entries) {
      final cn = entry.value.standardCn;
      if (cn == null) continue;
      expect(cn, isNot(entry.key), reason: '${entry.key} 的标准叫法跟现名一样');
    }
  });
}
