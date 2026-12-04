import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/dashboard/presentation/widgets/today_plan_card.dart';
import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';

void _noop() {}

/// 今天是星期几（0=周日），计划排期要靠它匹配
int get _today => DateTime.now().weekday % 7;

PlanDayEntity _item({
  required int day,
  required int exerciseId,
  int sets = 3,
  int? reps = 10,
}) =>
    PlanDayEntity(
      id: exerciseId,
      planId: 1,
      dayOfWeek: day,
      exerciseId: exerciseId,
      targetSets: sets,
      targetReps: reps,
      restSec: 90,
    );

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    );

void main() {
  group('TodayPlanCard 三种形态', () {
    testWidgets('没有计划 → 引导卡，并给出教练入口', (tester) async {
      await tester.pumpWidget(_wrap(
        const TodayPlanCard(
          onStart: _noop,
          onWeight: _noop,
          onPhoto: _noop,
          onOpenPlan: _noop,
          onAskCoach: _noop,
        ),
      ));

      expect(find.text('还没有训练计划'), findsOneWidget);
      expect(find.text('让嘎教练帮我排一个'), findsOneWidget);
      // 三种形态互斥：另外两种的标题不该同时出现
      expect(find.text('休息日'), findsNothing);
    });

    testWidgets('有计划但今天没排课 → 休息日，且不显示开始训练', (tester) async {
      // 排到「明天」，保证今天一定是空的
      final tomorrow = (_today + 1) % 7;
      await tester.pumpWidget(_wrap(
        TodayPlanCard(
          plan: PlanEntity(
            id: 1,
            name: '一周三练',
            days: [_item(day: tomorrow, exerciseId: 1)],
          ),
          todayItems: const [],
          onStart: _noop,
          onWeight: _noop,
          onPhoto: _noop,
          onOpenPlan: _noop,
          onAskCoach: _noop,
        ),
      ));

      expect(find.text('休息日'), findsOneWidget);
      expect(find.textContaining('开始训练'), findsNothing);
      // 休息日也要能点「还是想动一动」
      expect(find.text('还是想动一动'), findsOneWidget);
    });

    testWidgets('训练日直接给两条动作预览，超过两条才折叠', (tester) async {
      final items = [
        _item(day: _today, exerciseId: 1, sets: 4, reps: 8),
        _item(day: _today, exerciseId: 2, sets: 3, reps: 12),
      ];
      await tester.pumpWidget(_wrap(
        TodayPlanCard(
          plan: PlanEntity(id: 1, name: '一周三练', days: items),
          todayItems: items,
          exerciseNames: const {1: '杠铃卧推', 2: '绳索下压'},
          onStart: _noop,
          onWeight: _noop,
          onPhoto: _noop,
          onOpenPlan: _noop,
          onAskCoach: _noop,
        ),
      ));

      // 两条动作直接摆在卡上（不再藏在一个小胶囊后面）
      expect(find.text('杠铃卧推'), findsOneWidget);
      expect(find.text('绳索下压'), findsOneWidget);
      expect(find.text('4 组 × 8'), findsOneWidget);
      expect(find.textContaining('2 个动作 · 7 组'), findsOneWidget);
      // 只有两条，没有"展开全部"
      expect(find.textContaining('展开全部'), findsNothing);
    });

    testWidgets('超过两条：先给两条，点「展开全部」才显示第三条', (tester) async {
      final items = [
        _item(day: _today, exerciseId: 1, sets: 4, reps: 8),
        _item(day: _today, exerciseId: 2, sets: 3, reps: 12),
        _item(day: _today, exerciseId: 3, sets: 3, reps: 15),
      ];
      await tester.pumpWidget(_wrap(
        TodayPlanCard(
          plan: PlanEntity(id: 1, name: '一周三练', days: items),
          todayItems: items,
          exerciseNames: const {1: '杠铃卧推', 2: '绳索下压', 3: '侧平举'},
          onStart: _noop,
          onWeight: _noop,
          onPhoto: _noop,
          onOpenPlan: _noop,
          onAskCoach: _noop,
        ),
      ));

      expect(find.text('杠铃卧推'), findsOneWidget);
      expect(find.text('侧平举'), findsNothing);
      expect(find.textContaining('展开全部 3 个动作'), findsOneWidget);

      await tester.tap(find.textContaining('展开全部 3 个动作'));
      await tester.pumpAndSettle();

      expect(find.text('侧平举'), findsOneWidget);
      expect(find.text('收起'), findsOneWidget);
    });

    testWidgets('动作名缺失时不崩，回落到「动作 {id}」', (tester) async {
      final items = [_item(day: _today, exerciseId: 99)];
      await tester.pumpWidget(_wrap(
        TodayPlanCard(
          plan: PlanEntity(id: 1, name: '临时计划', days: items),
          todayItems: items,
          exerciseNames: const {},
          onStart: _noop,
          onWeight: _noop,
          onPhoto: _noop,
          onOpenPlan: _noop,
          onAskCoach: _noop,
        ),
      ));

      // 单个动作也要直接显示（预览不再需要展开）
      expect(find.text('动作 99'), findsOneWidget);
    });

    testWidgets('今天已练过 → CTA 变成「再练一次」', (tester) async {
      final items = [_item(day: _today, exerciseId: 1)];
      await tester.pumpWidget(_wrap(
        TodayPlanCard(
          plan: PlanEntity(id: 1, name: '一周三练', days: items),
          todayItems: items,
          exerciseNames: const {1: '深蹲'},
          workoutCount: 1,
          onStart: _noop,
          onWeight: _noop,
          onPhoto: _noop,
          onOpenPlan: _noop,
          onAskCoach: _noop,
        ),
      ));

      expect(find.text('再练一次'), findsOneWidget);
      expect(find.textContaining('开始训练'), findsNothing);
    });
  });
}
