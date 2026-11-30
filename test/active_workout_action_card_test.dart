import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/workout/presentation/widgets/active_workout_action_card.dart';

/// 训练大卡片：背景动图是"可选的一层"，不能改变原有排版
void main() {
  Widget wrap({
    Widget? backdrop,
    VoidCallback? onShowDemo = _noop,
  }) =>
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 480,
            child: ActiveWorkoutActionCard(
              exerciseName: '深蹲',
              targetText: '3 组 × 12 次',
              statusText: '第 2 组 / 共 3 组',
              isResting: false,
              isTraining: false,
              isLastSet: false,
              isTimed: false,
              targetReps: 12,
              displaySeconds: 0,
              onSkipRest: _noop,
              onShowDemo: onShowDemo,
              backdrop: backdrop,
            ),
          ),
        ),
      );

  testWidgets('没有示范时：不画背景层，外观与旧版一致', (tester) async {
    await tester.pumpWidget(wrap());

    expect(find.text('深蹲'), findsOneWidget);
    expect(find.text('×12'), findsOneWidget);
    // 背景层是 Positioned.fill 里唯一的 DecoratedBox 渐变遮罩
    expect(find.byType(DecoratedBox), findsNothing);
  });

  testWidgets('有示范时：动图铺在卡片里、文字仍在上层', (tester) async {
    await tester.pumpWidget(wrap(
      backdrop: const ColoredBox(
        key: ValueKey('demo-bg'),
        color: Colors.black12,
      ),
    ));

    expect(find.byKey(const ValueKey('demo-bg')), findsOneWidget);
    // 动作名与次数都必须还在（背景不能把内容顶掉）
    expect(find.text('深蹲'), findsOneWidget);
    expect(find.text('×12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('没有标准动作时不显示「看示范」入口', (tester) async {
    await tester.pumpWidget(wrap(onShowDemo: null));
    expect(find.text('看示范'), findsNothing);
  });

  testWidgets('有入口时能点到，回调只负责弹层', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(wrap(onShowDemo: () => tapped++));

    await tester.tap(find.text('看示范'));
    await tester.pump();
    expect(tapped, 1);
  });
}

void _noop() {}
