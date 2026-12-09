import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/core/database/database.dart';

/// 动作库瘦身：删掉"目录动作"，但**被引用的不能删**
///
/// 真机踩到过：v36 迁移在用户库里没生效，列表还是 1200 条。
/// 所以这段逻辑除了迁移，启动时也会幂等跑一次（见 bootstrap）。
void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
  });

  tearDown(() async => db.close());

  Future<int> addExercise(String name, {int custom = 0}) => db
      .into(db.exercises)
      .insert(ExercisesCompanion.insert(
        name: name,
        category: 'strength',
        isCustom: Value(custom == 1),
      ));

  test('没人引用的目录动作被清掉，内置动作保留', () async {
    final seed = await addExercise('深蹲');
    final catalog = await addExercise('冷门器械夹胸');

    final deleted = await pruneUnusedCatalogExercises(db);

    expect(deleted, 1);
    final names = (await db.select(db.exercises).get()).map((e) => e.name);
    expect(names, contains('深蹲'));
    expect(names, isNot(contains('冷门器械夹胸')));
    expect(seed, isPositive);
    expect(catalog, isPositive);
  });

  test('被训练记录引用的目录动作不删', () async {
    final kept = await addExercise('反向飞鸟');
    final workoutId = await db.into(db.workouts).insert(
        WorkoutsCompanion.insert(date: DateTime.now(), type: 'free'));
    await db.into(db.workoutSets).insert(WorkoutSetsCompanion.insert(
          workoutId: workoutId,
          exerciseId: kept,
          setNumber: 1,
        ));

    await pruneUnusedCatalogExercises(db);

    final names = (await db.select(db.exercises).get()).map((e) => e.name);
    expect(names, contains('反向飞鸟'));
  });

  test('用户自建动作永远不删', () async {
    await addExercise('我的自创动作', custom: 1);
    await pruneUnusedCatalogExercises(db);
    final names = (await db.select(db.exercises).get()).map((e) => e.name);
    expect(names, contains('我的自创动作'));
  });
}
