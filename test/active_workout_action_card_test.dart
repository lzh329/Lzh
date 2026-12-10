import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/exercise/presentation/widgets/exercise_move_demo.dart';
import 'package:fittrack/features/workout/presentation/widgets/active_workout_action_card.dart';

/// 训练大卡片的排版
///
/// 锁三件事：
/// 1. 动作名 / 目标 / 状态 / 主数字在原位；
/// 2. 有演示时名字左对齐（顶部动作条），不再浮一张图在角落；
/// 3. 休息态标题让给「休息中」，下一个动作降级成小字预告。
void main() {
  Widget wrap({
    String? demoAsset,
    bool isResting = false,
    bool isTraining = false,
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
              isTraining: isTraining,
              isLastSet: false,
              isTimed: isTimed,
              targetReps: 12,
              displaySeconds: displaySeconds,
              demoAsset: demoAsset,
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

  testWidgets('休息态：标题是「休息中」，下一个动作降级成小字预告', (tester) async {
    await tester.pumpWidget(wrap(isResting: true));
    await tester.pump();

    expect(find.text('休息中'), findsOneWidget);
    expect(find.textContaining('下一个 · 深蹲'), findsOneWidget);
    // 动作名不再当标题，也不会重复显示「休息」
    expect(find.text('深蹲'), findsNothing);
    expect(find.text('休息'), findsNothing);
  });

  testWidgets('演示常驻：训练中和休息时都展示，只是尺寸略不同', (tester) async {
    // 准备 / 休息 → 120
    await tester.pumpWidget(wrap(demoAsset: 'assets/exercise_demo/squat'));
    await tester.pump();
    expect(find.byType(ExerciseMoveDemo), findsOneWidget);
    expect(
      tester.widget<ExerciseMoveDemo>(find.byType(ExerciseMoveDemo)).size,
      120,
    );

    // 训练中 → 仍在，缩到 104 给数字让空间
    await tester.pumpWidget(
      wrap(demoAsset: 'assets/exercise_demo/squat', isTraining: true),
    );
    await tester.pump();
    expect(find.byType(ExerciseMoveDemo), findsOneWidget);
    expect(
      tester.widget<ExerciseMoveDemo>(find.byType(ExerciseMoveDemo)).size,
      104,
    );
  });

  testWidgets('没有演示的动作不出现演示位', (tester) async {
    await tester.pumpWidget(wrap(isTraining: true));
    await tester.pump();
    expect(find.byType(ExerciseMoveDemo), findsNothing);
  });

  testWidgets('计时动作的主数字是 mm:ss', (tester) async {
    await tester.pumpWidget(wrap(isTimed: true, displaySeconds: 40));
    expect(find.text('00:40'), findsOneWidget);
  });
}
