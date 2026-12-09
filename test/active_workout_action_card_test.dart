import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/workout/presentation/widgets/active_workout_action_card.dart';

/// 训练大卡片的基本排版
///
/// 背景动图 / 「看示范」入口已整体下线（用户要求去掉演示），
/// 这里只锁"动作名、目标、状态、主数字"四件事还在原位。
void main() {
  Widget wrap({
    bool isResting = false,
    bool isTimed = false,
    int displaySeconds = 0,
    VoidCallback? onSkipRest,
  }) =>
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 480,
            child: ActiveWorkoutActionCard(
              exerciseName: '深蹲',
              targetText: '3 组 × 12 次',
              statusText: isResting ? '休息' : '第 2 组 / 共 3 组',
              isResting: isResting,
              isTraining: false,
              isLastSet: false,
              isTimed: isTimed,
              targetReps: 12,
              displaySeconds: displaySeconds,
              onSkipRest: onSkipRest ?? () {},
            ),
          ),
        ),
      );

  testWidgets('动作名 / 目标 / 状态都在，不再有背景层和看示范', (tester) async {
    await tester.pumpWidget(wrap());

    expect(find.text('深蹲'), findsOneWidget);
    expect(find.text('3 组 × 12 次'), findsOneWidget);
    expect(find.text('第 2 组 / 共 3 组'), findsOneWidget);
    // 演示下线后卡片上不该再有这两个东西
    expect(find.text('看示范'), findsNothing);
    expect(find.byType(DecoratedBox), findsNothing);
  });

  testWidgets('休息态给「跳过休息」，点了会回调', (tester) async {
    var skipped = 0;
    await tester.pumpWidget(wrap(isResting: true, onSkipRest: () => skipped++));

    await tester.tap(find.text('跳过休息'));
    await tester.pump();
    expect(skipped, 1);
  });

  testWidgets('计时动作的主数字是 mm:ss', (tester) async {
    await tester.pumpWidget(wrap(isTimed: true, displaySeconds: 40));
    expect(find.text('00:40'), findsOneWidget);
  });
}
