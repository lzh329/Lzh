import 'package:fittrack/features/ai/domain/ai_plan_inputs.dart';
import 'package:fittrack/features/ai/domain/ai_tool.dart';

/// 训练计划工具的参数解析（create_plan / update_plan / delete_plan …）
///
/// 单项动作的解析直接复用 [AiToolArgs.templateItem]：计划里的一个动作和
/// 模板里的一个动作是同一件事（名字 + 组数 + 次数/时长），没理由两套校验。
abstract final class AiPlanArgs {
  /// 计划名：1~30 字
  static String planName(Map<String, dynamic> args) {
    final raw = args['name'];
    final name = raw is String ? raw.trim() : '';
    if (name.isEmpty) throw const AiToolException('缺少计划名称');
    if (name.length > 30) throw const AiToolException('计划名称太长（30 字以内）');
    return name;
  }

  /// 说明（可选）：≤100 字，超长截断
  static String? optionalNote(Map<String, dynamic> args) {
    final raw = args['note'];
    if (raw is! String) return null;
    final v = raw.trim();
    if (v.isEmpty) return null;
    return v.length > 100 ? v.substring(0, 100) : v;
  }

  /// 星期几：0=周日 … 6=周六；兼容模型写 7（周日）
  static int dayOfWeek(dynamic raw) {
    final v = AiToolArgs.lenientIntOf(raw);
    if (v == null) throw const AiToolException('排期缺少 day_of_week');
    final d = v == 7 ? 0 : v;
    if (d < 0 || d > 6) {
      throw const AiToolException('day_of_week 只能是 0~6（0=周日，1=周一）');
    }
    return d;
  }

  /// 周排期：1~7 天，每天 1~20 个动作
  ///
  /// `requireDays` 为 true 时（create）不允许空；update 允许只改名字。
  static List<AiPlanDayInput> planDays(
    Map<String, dynamic> args, {
    required bool requireDays,
  }) {
    final raw = args['days'];
    if (raw is! List || raw.isEmpty) {
      if (requireDays) {
        throw const AiToolException('至少要排一天（days 不能为空）');
      }
      return const [];
    }
    if (raw.length > 7) {
      throw const AiToolException('一周最多 7 天排期');
    }

    final out = <AiPlanDayInput>[];
    final seen = <int>{};
    for (final entry in raw) {
      if (entry is! Map) throw const AiToolException('排期格式不正确');
      final map = Map<String, dynamic>.from(entry);
      final day = dayOfWeek(map['day_of_week']);
      if (!seen.add(day)) {
        throw AiToolException('${AiPlanDayInput.labels[day]}排了两次，请合并成一天');
      }
      final itemsRaw = map['items'];
      if (itemsRaw is! List || itemsRaw.isEmpty) {
        throw AiToolException(
            '${AiPlanDayInput.labels[day]}没有任何动作；不想练这天就别传它');
      }
      if (itemsRaw.length > 20) {
        throw AiToolException('${AiPlanDayInput.labels[day]}动作太多（一天最多 20 个）');
      }
      out.add(AiPlanDayInput(
        dayOfWeek: day,
        items: itemsRaw.map(_planItem).toList(),
      ));
    }
    out.sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
    return out;
  }

  /// 单个动作：复用模板的校验，再补上重量与休息
  static AiPlanItemInput _planItem(dynamic entry) {
    if (entry is! Map) throw const AiToolException('动作格式不正确');
    final map = Map<String, dynamic>.from(entry);
    return AiPlanItemInput(
      base: AiToolArgs.templateItem(map),
      targetWeightKg: _optionalWeight(map['weight_kg']),
      restSec: _optionalRest(map['rest_sec']),
    );
  }

  /// 目标重量：0.5~500 kg，超出直接抛（别猜用户想练多重）
  static double? _optionalWeight(dynamic raw) {
    if (raw == null) return null;
    final v = raw is num ? raw.toDouble() : double.tryParse(raw.toString());
    if (v == null) throw const AiToolException('目标重量不是有效数字');
    if (v <= 0 || v > 500) {
      throw const AiToolException('目标重量不合理（应在 0.5~500 公斤）');
    }
    return v;
  }

  /// 组间休息：0~600 秒，缺省 90
  static int _optionalRest(dynamic raw) {
    if (raw == null) return 90;
    final v = AiToolArgs.lenientIntOf(raw);
    if (v == null) throw const AiToolException('组间休息不是有效整数');
    if (v < 0 || v > 600) {
      throw const AiToolException('组间休息不合理（应在 0~600 秒）');
    }
    return v;
  }

  /// update 时要把哪些天改成休息
  static List<int> clearDays(Map<String, dynamic> args) {
    final raw = args['clear_days'];
    if (raw is! List || raw.isEmpty) return const [];
    return raw.map(dayOfWeek).toSet().toList()..sort();
  }

  /// 计划 id（update / delete / activate 必填）
  static int planId(Map<String, dynamic> args) {
    final v = AiToolArgs.lenientIntOf(args['id']);
    if (v == null) throw const AiToolException('缺少计划 id');
    if (v <= 0) throw const AiToolException('计划 id 不合法');
    return v;
  }

  /// 是否顺手补齐缺失动作（与模板同一开关）
  static bool createMissingExercises(Map<String, dynamic> args) =>
      AiToolArgs.boolOf(args['create_missing_exercises']) ?? false;

  /// create_plan 的完整入参
  static AiPlanCommand createCommand(Map<String, dynamic> args) {
    return AiPlanCommand(
      name: planName(args),
      note: optionalNote(args),
      days: planDays(args, requireDays: true),
      createMissingExercises: createMissingExercises(args),
      mode: planMode(args),
      rounds: planRounds(args),
    );
  }

  /// 跟练计划的循环轮数（1~10，默认 1 = 每个动作只做一遍）
  static int planRounds(Map<String, dynamic> args) {
    final raw = args['rounds'];
    final v = raw is int ? raw : int.tryParse('${raw ?? ''}');
    if (v == null) return 1;
    return v.clamp(1, 10);
  }

  /// 练法：sets（默认）/ timed
  ///
  /// 模型可能给中文（"跟练"/"组次"），也可能干脆不给 —— 缺省一律按组次，
  /// 因为老计划和绝大多数训练都是按组次记的。
  static String planMode(Map<String, dynamic> args) {
    final raw = args['mode'];
    if (raw is! String) return 'sets';
    final v = raw.trim().toLowerCase();
    if (v.isEmpty) return 'sets';
    if (v == 'timed' || v == '跟练' || v == '计时' || v == 'time') {
      return 'timed';
    }
    return 'sets';
  }

  /// update_plan 的完整入参
  ///
  /// 只改名字也合法（`days` 和 `clear_days` 都为空）——用户常说"把计划改名叫
  /// 减脂期"。但三者全空就是无意义调用，直接拒绝，别让它写一次空改动。
  static AiPlanCommand updateCommand(Map<String, dynamic> args) {
    final days = planDays(args, requireDays: false);
    final clear = clearDays(args);
    final hasName = args['name'] is String && (args['name'] as String).trim().isNotEmpty;
    if (days.isEmpty && clear.isEmpty && !hasName) {
      throw const AiToolException('没有要改的内容：请给出新名字，或要替换/清空的排期');
    }
    // 同一天既替换又清空 → 语义冲突，必须拒绝
    final daySet = days.map((d) => d.dayOfWeek).toSet();
    final conflict = clear.where(daySet.contains).toList();
    if (conflict.isNotEmpty) {
      throw AiToolException(
          '${conflict.map((d) => AiPlanDayInput.labels[d]).join('、')}同时出现在排期和清空里');
    }
    return AiPlanCommand(
      name: hasName ? planName(args) : '',
      note: optionalNote(args),
      days: days,
      clearDays: clear,
      createMissingExercises: createMissingExercises(args),
      mode: planMode(args),
    );
  }
}
