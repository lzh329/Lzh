import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/core/providers.dart';
import 'package:fittrack/features/ai/domain/ai_tool.dart';
import 'package:fittrack/features/ai/presentation/notifiers/ai_chat_side_effects.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';
import 'package:fittrack/features/plan/domain/repositories/plan_repository.dart';
import 'package:fittrack/features/plan/presentation/plan_providers.dart';

/// 教练改完计划后，计划页的数据源必须失效
///
/// 回归点：`planListProvider` 原本是计划页文件里的私有 provider，什么都
/// 不能 invalidate 它 —— 教练建好计划、回到计划页还是旧列表。
class _MutablePlanRepo implements PlanRepository {
  List<PlanEntity> rows = const [];

  @override
  Future<List<PlanEntity>> getAll() async => rows;

  @override
  Future<PlanEntity?> getById(int id) async =>
      rows.where((p) => p.id == id).firstOrNull;

  @override
  Future<PlanEntity> create(String name,
      {String? note, String mode = 'sets', int rounds = 1}) {
    throw UnimplementedError('副作用测试不该走到写路径');
  }

  @override
  Future<void> updateName(int id, String name,
      {String? note, String? mode, int? rounds}) {
    throw UnimplementedError('副作用测试不该走到写路径');
  }

  @override
  Future<void> delete(int id) {
    throw UnimplementedError('副作用测试不该走到写路径');
  }

  @override
  Future<void> toggleActive(int id, bool isActive) {
    throw UnimplementedError('副作用测试不该走到写路径');
  }

  @override
  Future<void> saveDays(int planId, List<PlanDayInput> days) {
    throw UnimplementedError('副作用测试不该走到写路径');
  }
}

/// 副作用函数要 Ref；在容器里用一个探针 provider 代跑（同 ai_workout_side_effects_test）
late AiToolCall _currentCall;

final _probe = Provider<Object?>((ref) {
  applyAiToolSideEffects(ref, _currentCall);
  return null;
});

void main() {
  test('create_plan 之后 planListProvider 能读到新计划', () async {
    final repo = _MutablePlanRepo();
    final container = ProviderContainer(
      overrides: [planRepoProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    expect(await container.read(planListProvider.future), isEmpty);

    // 模拟教练 create_plan 落库成功
    repo.rows = const [PlanEntity(id: 7, name: '一周三练')];
    _currentCall = const AiToolCall(
      id: 'c1',
      name: AiToolSpecs.createPlan,
      argumentsJson: '{"name":"一周三练"}',
    );
    container.read(_probe);

    final after = await container.read(planListProvider.future);
    expect(after.single.name, '一周三练',
        reason: '教练建完计划，计划页必须能看到（否则像是没建成）');
  });

  test('delete_plan / 任意写工具都会失效计划列表（不按工具名逐个 if）', () async {
    for (final name in const [
      AiToolSpecs.deletePlan,
      AiToolSpecs.updatePlan,
      AiToolSpecs.logWeight,
    ]) {
      final repo = _MutablePlanRepo()
        ..rows = const [PlanEntity(id: 1, name: '旧计划')];
      final container = ProviderContainer(
        overrides: [planRepoProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      expect(await container.read(planListProvider.future), hasLength(1));

      repo.rows = const [];
      _currentCall =
          AiToolCall(id: 'c-$name', name: name, argumentsJson: '{"id":1}');
      container.read(_probe);

      expect(await container.read(planListProvider.future), isEmpty,
          reason: '$name 之后计划列表没失效');
    }
  });
}
