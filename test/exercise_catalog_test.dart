import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/exercise/data/exercise_catalog.dart';

/// 随包的动作目录：能加载、能匹配、能搜
///
/// 这个测试同时守住"资源真的打进包了" —— 资产漏配时 load() 会抛，
/// 而不是等到用户点开示范才发现空白。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ExerciseCatalog catalog;

  setUpAll(() async => catalog = await ExerciseCatalog.load());

  test('1500 条目录能加载，字段都可用', () {
    expect(catalog.entries.length, 1500);
    for (final e in catalog.entries.take(200)) {
      expect(e.id.trim(), isNotEmpty);
      expect(e.name.trim(), isNotEmpty);
    }
  });

  test('目录里的 id 不重复', () {
    final ids = catalog.entries.map((e) => e.id).toSet();
    expect(ids.length, catalog.entries.length);
  });

  test('按英文词组能匹配到标准条目', () {
    final squat = catalog.match(['bodyweight', 'squat'], limit: 3);
    expect(squat, isNotEmpty);
    expect(squat.first.name.toLowerCase(), contains('squat'));

    final bench = catalog.match(['barbell', 'bench', 'press'], limit: 3);
    expect(bench.first.name.toLowerCase(), contains('bench press'));
  });

  test('搜索：英文关键词能命中，中文关键词走翻译', () {
    expect(
      catalog.search('burpee').map((e) => e.name.toLowerCase()),
      contains('burpee'),
    );
    // 目录是英文的，中文搜不到属于预期（由解析器先翻译）
    expect(catalog.search('开合跳'), isEmpty);
  });

  test('覆盖率不足的候选会被淘汰', () {
    expect(ExerciseCatalog.scoreName('side bridge', ['side', 'knee', 'raise']),
        -1);
    expect(ExerciseCatalog.scoreName('side knee raise', ['side', 'knee', 'raise']),
        greaterThan(0));
  });
}
