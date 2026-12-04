import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/workout/presentation/notifiers/workout_session_notifier.dart';

/// 「下一个动作」该往哪走
///
/// 用户实测：跟练计划写着 3 轮，点完第一轮 4 个动作就整场结束 ——
/// 因为旧实现只看 slotIndex，走到最后一个 slot 就直接 isComplete，
/// 把轮数吃掉了。
void main() {
  test('轮内往前推', () {
    expect(
      decideNextStep(slotIndex: 0, slotCount: 4, round: 1, totalRounds: 3),
      NextStep.nextSlot,
    );
  });

  test('走到本轮最后一个动作 → 进入下一轮（不是结束）', () {
    expect(
      decideNextStep(slotIndex: 3, slotCount: 4, round: 1, totalRounds: 3),
      NextStep.nextRound,
    );
  });

  test('最后一轮的最后一个动作 → 才结束', () {
    expect(
      decideNextStep(slotIndex: 3, slotCount: 4, round: 3, totalRounds: 3),
      NextStep.finish,
    );
  });

  test('只有一轮时，最后一个动作就是结束', () {
    expect(
      decideNextStep(slotIndex: 3, slotCount: 4, round: 1, totalRounds: 1),
      NextStep.finish,
    );
  });

  test('单个动作 × 3 轮：第 1、2 轮都进下一轮', () {
    expect(
      decideNextStep(slotIndex: 0, slotCount: 1, round: 1, totalRounds: 3),
      NextStep.nextRound,
    );
    expect(
      decideNextStep(slotIndex: 0, slotCount: 1, round: 3, totalRounds: 3),
      NextStep.finish,
    );
  });
}
