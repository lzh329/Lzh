import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';

/// 计划的"到底跑几轮"口径
///
/// 踩过的坑：跟练计划把组数归一成 1，轮数走 plan.rounds；但历史数据里
/// 还留着"每个动作 3 组"的跟练计划 —— 如果只看 rounds，那 3 组就被吞了，
/// 用户明明写着 3 组，训练页只跑 1 轮。
void main() {
  PlanDayEntity item({int sets = 1, int? durationSec = 40, int rest = 0}) =>
      PlanDayEntity(
        id: 1,
        planId: 1,
        dayOfWeek: 1,
        exerciseId: 1,
        targetSets: sets,
        targetDurationSec: durationSec,
        restSec: rest,
      );

  test('组次计划：轮数 = 最大组数', () {
    final plan = PlanEntity(
      id: 1,
      name: '一周三练',
      days: [item(sets: 4, durationSec: null), item(sets: 3, durationSec: null)],
    );
    expect(plan.maxSets, 4);
    expect(plan.effectiveRounds, 4);
  });

  test('跟练计划：轮数取 plan.rounds', () {
    final plan = PlanEntity(
      id: 1,
      name: '跟练',
      mode: 'timed',
      rounds: 3,
      days: [item(), item()],
    );
    expect(plan.effectiveRounds, 3);
  });

  test('历史跟练计划还带着 3 组：按 3 轮跑，组数不能被吞', () {
    final plan = PlanEntity(
      id: 1,
      name: '计时跟练版',
      mode: 'timed',
      rounds: 1,
      days: [item(sets: 3), item(sets: 3)],
    );
    expect(plan.effectiveRounds, 3);
  });

  test('跟练计划估算时长 = 单轮 × 轮数 + 轮间休息', () {
    final plan = PlanEntity(
      id: 1,
      name: '跟练',
      mode: 'timed',
      rounds: 3,
      days: [item(), item(), item(), item()], // 4 × 40s = 160s
    );
    // 160*3 + 60*2 = 600s → 10 分钟
    expect(plan.estimatedMinutes, 10);
  });
}
