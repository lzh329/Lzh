import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/core/database/database.dart';
import 'package:fittrack/features/workout/data/workout_template_repository_impl.dart';
import 'package:fittrack/features/workout/domain/repositories/workout_template_repository.dart';

/// 模板「整段做几轮」：用户要的是"4 个动作一组，做 3 组"
void main() {
  late AppDatabase db;
  late WorkoutTemplateRepositoryImpl repo;

  setUp(() {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    repo = WorkoutTemplateRepositoryImpl(db);
  });

  tearDown(() async => db.close());

  test('建模板时能存轮数，读回来还是 3 轮', () async {
    final squat = await db.into(db.exercises).insert(
          ExercisesCompanion.insert(name: '深蹲', category: 'strength'),
        );

    final id = await repo.create(
      name: '四动作三组',
      difficulty: '入门',
      focus: '全身',
      minutes: 15,
      rounds: 3,
      items: [TemplateItemInput(exerciseId: squat, targetSets: 1, targetReps: 15)],
    );

    final loaded = await repo.getById(id);
    expect(loaded, isNotNull);
    expect(loaded!.rounds, 3);
  });

  test('不传轮数默认 1（老模板不受影响）', () async {
    final squat = await db.into(db.exercises).insert(
          ExercisesCompanion.insert(name: '深蹲', category: 'strength'),
        );
    final id = await repo.create(
      name: '普通模板',
      difficulty: '入门',
      focus: '全身',
      minutes: 10,
      items: [TemplateItemInput(exerciseId: squat)],
    );
    expect((await repo.getById(id))!.rounds, 1);
  });

  test('改模板能改轮数', () async {
    final squat = await db.into(db.exercises).insert(
          ExercisesCompanion.insert(name: '深蹲', category: 'strength'),
        );
    final id = await repo.create(
      name: '普通模板',
      difficulty: '入门',
      focus: '全身',
      minutes: 10,
      items: [TemplateItemInput(exerciseId: squat)],
    );

    final loaded = await repo.getById(id);
    await repo.update(
      id: id,
      name: loaded!.name,
      difficulty: loaded.difficulty,
      focus: loaded.focus,
      minutes: loaded.minutes,
      rounds: 4,
      items: [TemplateItemInput(exerciseId: squat)],
    );

    expect((await repo.getById(id))!.rounds, 4);
  });
}
