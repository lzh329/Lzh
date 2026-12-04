import 'dart:convert';

import 'package:fittrack/features/ai/data/ai_exercise_writer.dart';
import 'package:fittrack/features/ai/data/ai_tool_handler.dart';
import 'package:fittrack/features/ai/domain/ai_plan_args.dart';
import 'package:fittrack/features/ai/domain/ai_plan_inputs.dart';
import 'package:fittrack/features/ai/domain/ai_tool.dart';
import 'package:fittrack/features/exercise/domain/entities/exercise.dart';
import 'package:fittrack/features/plan/data/plan_repository_impl.dart';
import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/domain/repositories/plan_repository.dart';

/// 训练计划类操作：query_plans / create_plan / update_plan / delete_plan / activate_plan
///
/// 三条设计约束：
///
/// 1. **`saveDays` 是全量替换**（仓储层先删该计划所有天再插）。所以 update
///    必须先把原有排期读出来、合并改动、再整体写回 —— 直接传"要改的那几天"
///    会把其余几天全部删掉。
/// 2. **动作名 → id 的映射复用 [AiExerciseWriter]**：与模板同一条路径，
///    库里缺动作时的补建行为也保持一致。
/// 3. **新建计划会顶掉旧的当前计划**：用户让教练排计划就是要现在用，
///    建完首页没变化比多一个 active 计划更让人困惑。旧计划保留但不激活。
class AiPlanWriters extends AiToolHandler {
  const AiPlanWriters(super.repos);

  /// 仓储是无状态的薄封装，直接用 db 现建，避免往 AiToolRepos 里加字段
  /// （那会波及 8 处测试的构造调用）
  PlanRepository get _plans => PlanRepositoryImpl(repos.database);

  AiExerciseWriter get _writer => AiExerciseWriter(repos);

  @override
  Set<String> get toolNames => const {
        AiToolSpecs.queryPlans,
        AiToolSpecs.createPlan,
        AiToolSpecs.updatePlan,
        AiToolSpecs.deletePlan,
        AiToolSpecs.activatePlan,
      };

  @override
  Future<AiToolPreview> preview(AiToolCall call) async {
    switch (call.name) {
      case AiToolSpecs.queryPlans:
        // 只读：不会被弹确认卡，仍给一个合法 preview 以防被误调
        return AiToolPreview(
          call: call,
          label: '查看训练计划',
          detail: '读取计划与今日排期',
          needsConfirm: false,
        );

      case AiToolSpecs.createPlan:
        final cmd = AiPlanArgs.createCommand(call.arguments);
        final missing = _missingOf(cmd, await _writer.library());
        _ensureMissingAllowed(cmd, missing);
        return AiToolPreview(
          call: call,
          label: '新建训练计划',
          detail: '「${cmd.name}」· ${cmd.detailWith(missingCount: missing.length)}',
          needsConfirm: true,
          rows: cmd.previewRows(),
          confirmLabel: '就这样，建吧',
          cancelLabel: '重新排',
        );

      case AiToolSpecs.updatePlan:
        final id = AiPlanArgs.planId(call.arguments);
        final cmd = AiPlanArgs.updateCommand(call.arguments);
        final plan = await _plans.getById(id);
        if (plan == null) throw AiToolException('找不到 id=$id 的训练计划');
        final missing = _missingOf(cmd, await _writer.library());
        _ensureMissingAllowed(cmd, missing);
        final namePart = cmd.name.isEmpty ? '' : '改名为「${cmd.name}」· ';
        return AiToolPreview(
          call: call,
          label: '修改训练计划',
          detail: '「${plan.name}」· $namePart${cmd.detailWith(missingCount: missing.length)}',
          needsConfirm: true,
          rows: cmd.previewRows(),
          confirmLabel: '就这样改',
          cancelLabel: '再改改',
        );

      case AiToolSpecs.deletePlan:
        final id = AiPlanArgs.planId(call.arguments);
        final plan = await _plans.getById(id);
        if (plan == null) throw AiToolException('找不到 id=$id 的训练计划');
        final dayCount = plan.days.map((d) => d.dayOfWeek).toSet().length;
        return AiToolPreview(
          call: call,
          label: '删除训练计划',
          detail: '「${plan.name}」· 含 $dayCount 天排期，删了无法恢复',
          needsConfirm: true,
          isDestructive: true,
        );

      case AiToolSpecs.activatePlan:
        final id = AiPlanArgs.planId(call.arguments);
        final plan = await _plans.getById(id);
        if (plan == null) throw AiToolException('找不到 id=$id 的训练计划');
        return AiToolPreview(
          call: call,
          label: '设为当前计划',
          detail: '「${plan.name}」· 首页和训练页都按它排',
          needsConfirm: true,
          confirmLabel: '就练这个',
          cancelLabel: '算了',
        );

      default:
        unsupported(call);
    }
  }

  @override
  Future<String> execute(AiToolCall call) async {
    switch (call.name) {
      case AiToolSpecs.queryPlans:
        return _query();
      case AiToolSpecs.createPlan:
        return _create(AiPlanArgs.createCommand(call.arguments));
      case AiToolSpecs.updatePlan:
        return _update(
          AiPlanArgs.planId(call.arguments),
          AiPlanArgs.updateCommand(call.arguments),
        );
      case AiToolSpecs.deletePlan:
        return _delete(AiPlanArgs.planId(call.arguments));
      case AiToolSpecs.activatePlan:
        return _activate(AiPlanArgs.planId(call.arguments));
      default:
        unsupported(call);
    }
  }

  // ───────────── query ─────────────

  Future<String> _query() async {
    final all = await _plans.getAll();
    final lib = await _writer.library();
    final active = all.where((p) => p.isActive).firstOrNull;
    final today = DateTime.now().weekday % 7;

    Map<String, dynamic> dayJson(PlanDayEntity d) => {
          'day_of_week': d.dayOfWeek,
          'weekday': PlanDayEntity.dayLabels[d.dayOfWeek],
          'exercise_name': lib.values
              .where((e) => e.id == d.exerciseId)
              .map((e) => e.name)
              .firstOrNull,
          'sets': d.targetSets,
          'reps': d.targetReps,
          'duration_sec': d.targetDurationSec,
          'weight_kg': d.targetWeightKg,
          'rest_sec': d.restSec,
        };

    return jsonEncode({
      'ok': true,
      'active_plan_id': active?.id,
      'today_weekday': today,
      'today_items': active == null
          ? const []
          : active.days
              .where((d) => d.dayOfWeek == today)
              .map(dayJson)
              .toList(),
      'plans': [
        for (final p in all)
          {
            'id': p.id,
            'name': p.name,
            'note': p.note,
            'is_active': p.isActive,
            'training_days': p.days.map((d) => d.dayOfWeek).toSet().toList()
              ..sort(),
            'items': p.days.map(dayJson).toList(),
          },
      ],
    });
  }

  // ───────────── create ─────────────

  Future<String> _create(AiPlanCommand cmd) async {
    final writer = _writer;
    final lib = await writer.library();
    final missing = _missingOf(cmd, lib);
    _ensureMissingAllowed(cmd, missing);

    // 1) 缺的动作先补齐（同名复用，不重复建）
    final createdNames = <String>[];
    for (final name in cmd.allItemNames) {
      final key = AiExerciseWriter.nameKey(name);
      if (lib.containsKey(key)) continue;
      final entity = await writer.insert(_baseOf(cmd, key).toNewExercise());
      lib[key] = entity;
      createdNames.add(entity.name);
    }

    // 2) 建计划
    final plan = await _plans.create(cmd.name,
        note: cmd.note, mode: cmd.mode, rounds: cmd.rounds);
    final id = plan.id;

    // 3) 写排期：动作名映射成库内 id
    await _plans.saveDays(id, _toDayInputs(cmd.days, lib, timed: cmd.isTimed));

    // 4) 顶掉旧的当前计划（新计划默认 isActive=true）
    for (final p in await _plans.getAll()) {
      if (p.id != id && p.isActive) await _plans.toggleActive(p.id, false);
    }

    return jsonEncode({
      'ok': true,
      'plan_id': id,
      'name': cmd.name,
      'created_exercises': createdNames,
      'training_days': cmd.days.map((d) => d.dayOfWeek).toList(),
      'item_count': cmd.itemCount,
      'note': '已设为当前计划',
    });
  }

  // ───────────── update ─────────────

  Future<String> _update(int id, AiPlanCommand cmd) async {
    final existing = await _plans.getById(id);
    if (existing == null) throw AiToolException('找不到 id=$id 的训练计划');

    final writer = _writer;
    final lib = await writer.library();
    final missing = _missingOf(cmd, lib);
    _ensureMissingAllowed(cmd, missing);

    for (final name in cmd.allItemNames) {
      final key = AiExerciseWriter.nameKey(name);
      if (lib.containsKey(key)) continue;
      lib[key] = await writer.insert(_baseOf(cmd, key).toNewExercise());
    }

    // 合并：原排期里"既没被替换也没被清空"的天原样保留
    final replaced = cmd.days.map((d) => d.dayOfWeek).toSet();
    final kept = <PlanDayInput>[];
    for (final d in existing.days) {
      if (replaced.contains(d.dayOfWeek)) continue;
      if (cmd.clearDays.contains(d.dayOfWeek)) continue;
      kept.add(PlanDayInput(
        dayOfWeek: d.dayOfWeek,
        exerciseId: d.exerciseId,
        sortOrder: d.sortOrder,
        targetSets: d.targetSets,
        targetReps: d.targetReps,
        targetWeightKg: d.targetWeightKg,
        targetDurationSec: d.targetDurationSec,
        restSec: d.restSec,
      ));
    }
    final merged = [...kept, ..._toDayInputs(cmd.days, lib, timed: cmd.isTimed)];
    await _plans.saveDays(id, merged);

    if (cmd.name.isNotEmpty) {
      await _plans.updateName(id, cmd.name, note: cmd.note ?? existing.note);
    }

    return jsonEncode({
      'ok': true,
      'plan_id': id,
      'name': cmd.name.isEmpty ? existing.name : cmd.name,
      'replaced_days': cmd.days.map((d) => d.dayOfWeek).toList(),
      'cleared_days': cmd.clearDays,
      'kept_days': kept.map((d) => d.dayOfWeek).toSet().toList()..sort(),
    });
  }

  // ───────────── delete / activate ─────────────

  Future<String> _delete(int id) async {
    final existing = await _plans.getById(id);
    if (existing == null) throw AiToolException('找不到 id=$id 的训练计划');
    await _plans.delete(id);
    return jsonEncode({'ok': true, 'deleted_plan_id': id, 'name': existing.name});
  }

  Future<String> _activate(int id) async {
    final existing = await _plans.getById(id);
    if (existing == null) throw AiToolException('找不到 id=$id 的训练计划');
    for (final p in await _plans.getAll()) {
      final shouldBeActive = p.id == id;
      if (p.isActive != shouldBeActive) {
        await _plans.toggleActive(p.id, shouldBeActive);
      }
    }
    return jsonEncode({'ok': true, 'active_plan_id': id, 'name': existing.name});
  }

  // ───────────── 共用 ─────────────

  /// 排期里出现、但动作库里没有的动作（按名字去重）
  static List<String> _missingOf(
      AiPlanCommand cmd, Map<String, ExerciseEntity> library) {
    return cmd.allItemNames
        .where((n) => !library.containsKey(AiExerciseWriter.nameKey(n)))
        .toList();
  }

  static void _ensureMissingAllowed(AiPlanCommand cmd, List<String> missing) {
    if (missing.isEmpty || cmd.createMissingExercises) return;
    throw AiToolException('动作库里没有"${missing.first}"，先添加这个动作再排计划');
  }

  /// 从命令里捞出某个动作名对应的解析结果（补建动作时要用它的分类信息）
  static AiTemplateItemInput _baseOf(AiPlanCommand cmd, String nameKey) {
    for (final day in cmd.days) {
      for (final item in day.items) {
        if (item.nameKey == nameKey) return item.base;
      }
    }
    throw AiToolException('内部错误：找不到动作「$nameKey」');
  }

  /// 把命令里的排期映射成仓储入参（动作名 → id）
  static List<PlanDayInput> _toDayInputs(
      List<AiPlanDayInput> days, Map<String, ExerciseEntity> library,
      {bool timed = false}) {
    final out = <PlanDayInput>[];
    for (final day in days) {
      for (var i = 0; i < day.items.length; i++) {
        final item = day.items[i];
        final hit = library[item.nameKey];
        if (hit == null) {
          throw AiToolException('动作库里没有"${item.name}"，先添加这个动作再排计划');
        }
        // 跟练计划：一个动作只做一遍，练完自动进下一个（休息 0 = 连播），
        // 所以组数固定 1、不记次数和重量
        out.add(PlanDayInput(
          dayOfWeek: day.dayOfWeek,
          exerciseId: hit.id,
          sortOrder: i,
          targetSets: timed ? 1 : item.base.sets,
          targetReps: timed ? null : item.base.reps,
          targetWeightKg: timed ? null : item.targetWeightKg,
          targetDurationSec:
              timed ? (item.base.durationSec ?? 40) : item.base.durationSec,
          restSec: timed ? 0 : item.restSec,
        ));
      }
    }
    return out;
  }
}
