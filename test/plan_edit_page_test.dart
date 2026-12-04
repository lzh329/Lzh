import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:fittrack/core/providers.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';
import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/domain/repositories/plan_repository.dart';
import 'package:fittrack/features/plan/presentation/pages/plan_edit_page.dart';

/// 计划编辑页：从详情页「编辑计划」进来，必须带上原有内容，改完能存回去
///
/// 背景：v2 曾经把"手动建计划"整页删掉、只留嘎教练，用户想调一个组数都没地方调。
class _FakePlanRepo implements PlanRepository {
  final PlanEntity plan;
  String? savedName;
  String? savedMode;
  int? savedRounds;
  List<PlanDayInput>? savedDays;
  int updatedId = 0;

  _FakePlanRepo(this.plan);

  @override
  Future<List<PlanEntity>> getAll() async => [plan];

  @override
  Future<PlanEntity?> getById(int id) async => id == plan.id ? plan : null;

  @override
  Future<PlanEntity> create(String name,
      {String? note, String mode = 'sets', int rounds = 1}) async =>
      PlanEntity(id: 99, name: name, note: note, isActive: false, days: const []);

  @override
  Future<void> updateName(int id, String name,
      {String? note, String? mode, int? rounds}) async {
    updatedId = id;
    savedName = name;
    savedMode = mode;
    savedRounds = rounds;
  }

  @override
  Future<void> delete(int id) async {}

  @override
  Future<void> toggleActive(int id, bool isActive) async {}

  @override
  Future<void> saveDays(int planId, List<PlanDayInput> days) async {
    savedDays = days;
  }
}

void main() {
  const plan = PlanEntity(
    id: 7,
    name: '一周五练',
    note: '晚上练',
    isActive: true,
    days: [
      PlanDayEntity(
        id: 1,
        planId: 7,
        dayOfWeek: 1,
        exerciseId: 1,
        targetSets: 4,
        targetReps: 10,
        restSec: 90,
        sortOrder: 0,
      ),
      PlanDayEntity(
        id: 2,
        planId: 7,
        dayOfWeek: 3,
        exerciseId: 2,
        targetSets: 4,
        targetReps: 12,
        restSec: 90,
        sortOrder: 0,
      ),
    ],
  );

  Future<GoRouter> pumpEditor(
    WidgetTester tester,
    _FakePlanRepo repo,
  ) async {
    // 页面比默认 800×600 高：不加高的话底部「保存修改」不会被 ListView 建出来
    tester.view.physicalSize = const Size(520, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('首页')),
        ),
        GoRoute(
          path: '/plan/edit',
          builder: (_, __) => const PlanEditPage(),
        ),
      ],
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [planRepoProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ));
    router.push('/plan/edit', extra: plan);
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('带着原计划进来：标题、名称、动作都在', (tester) async {
    final repo = _FakePlanRepo(plan);
    await pumpEditor(tester, repo);

    expect(find.text('编辑计划'), findsOneWidget);
    expect(find.text('一周五练'), findsOneWidget);
    // 周一到周日七个切换按钮都在，进来就能改某一天
    expect(find.text('周一'), findsWidgets);
    expect(find.text('周日'), findsWidgets);
  });

  testWidgets('改名后保存：走 updateName + saveDays，不新建计划', (tester) async {
    final repo = _FakePlanRepo(plan);
    await pumpEditor(tester, repo);

    final nameField = find.byType(TextField).first;
    await tester.enterText(nameField, '减脂期计划');
    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();

    expect(repo.updatedId, 7, reason: '改的是原来那条，不能新建');
    expect(repo.savedName, '减脂期计划');
    expect(repo.savedDays, isNotNull);
  });

  testWidgets('切到「跟练」保存：写回 mode=timed，动作只剩时长', (tester) async {
    final repo = _FakePlanRepo(plan);
    await pumpEditor(tester, repo);

    // 排期在周一/周三，先切到周一才看得到那几个动作
    await tester.tap(find.text('周一'));
    await tester.pumpAndSettle();
    expect(find.textContaining('× 4 组'), findsWidgets);

    await tester.tap(find.text('跟练'));
    await tester.pumpAndSettle();

    // 切换是有损的（4 组 × 12 次 → 40 秒），必须先确认
    expect(find.text('切换练法'), findsOneWidget);
    expect(find.textContaining('不会保留'), findsOneWidget);
    await tester.tap(find.text('切换'));
    await tester.pumpAndSettle();

    // 切过去后，原本"× 4 组"的地方应该变成秒数（注意"组次"是切换按钮本身）
    expect(find.textContaining('× '), findsNothing);

    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();

    expect(repo.savedMode, 'timed');
    expect(repo.savedDays, isNotNull);
    for (final d in repo.savedDays!) {
      expect(d.targetSets, 1, reason: '跟练一个动作只做一遍');
      expect(d.targetReps, isNull);
      expect(d.targetDurationSec, greaterThan(0));
    }
  });

  testWidgets('跟练模式能调「整段做几轮」，保存带上轮数', (tester) async {
    final repo = _FakePlanRepo(plan);
    await pumpEditor(tester, repo);

    await tester.tap(find.text('周一'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('跟练'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('切换'));
    await tester.pumpAndSettle();

    // 默认 1 轮；点两次「+」→ 3 轮
    expect(find.text('整段动作做 1 轮'), findsOneWidget);
    final plus = find.byIcon(Icons.add_circle_outline).last;
    await tester.tap(plus);
    await tester.pumpAndSettle();
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(find.text('整段动作做 3 轮'), findsOneWidget);

    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();

    expect(repo.savedMode, 'timed');
    expect(repo.savedRounds, 3);
  });

  testWidgets('切换练法时点「先不改」：模式和动作都不动', (tester) async {
    final repo = _FakePlanRepo(plan);
    await pumpEditor(tester, repo);

    await tester.tap(find.text('周一'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('跟练'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('先不改'));
    await tester.pumpAndSettle();

    expect(find.textContaining('× 4 组'), findsWidgets, reason: '还停在组次');

    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();
    expect(repo.savedMode, 'sets');
  });

  testWidgets('名称为空不保存（避免存出一个没名字的计划）', (tester) async {
    final repo = _FakePlanRepo(plan);
    await pumpEditor(tester, repo);

    await tester.enterText(find.byType(TextField).first, '   ');
    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();

    expect(repo.savedName, isNull);
    expect(find.text('保存修改'), findsOneWidget, reason: '还停在这一页');
  });
}
