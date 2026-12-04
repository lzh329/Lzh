import 'package:fittrack/features/ai/domain/ai_tool.dart';

/// 训练计划专用入参实体
///
/// 与模板（`AiTemplateCommand`）的区别只有一层：模板是一组动作，
/// 计划是「星期几 + 一组动作」的数组。单项动作的校验**完全复用**
/// [AiTemplateItemInput] / `AiToolArgs.templateItem`，避免两套口径。

/// 计划里某一天的一个动作（已校验）
class AiPlanItemInput {
  /// 动作名 / 组数 / 次数 / 时长 —— 与模板同一套校验结果
  final AiTemplateItemInput base;

  /// 目标重量（kg，可选）
  final double? targetWeightKg;

  /// 组间休息（秒）
  final int restSec;

  const AiPlanItemInput({
    required this.base,
    this.targetWeightKg,
    this.restSec = 90,
  });

  String get name => base.exerciseName;

  /// 查重键：忽略大小写与首尾空白
  String get nameKey => base.nameKey;

  String get targetLabel {
    if (base.durationSec != null) return '${base.sets} 组 × ${base.durationSec}秒';
    if (base.reps != null) return '${base.sets} 组 × ${base.reps}';
    return '${base.sets} 组';
  }

  /// 紧凑写法（`4×10` / `3×45s`），确认卡一行要放好几个动作，长的塞不下
  String get compactLabel {
    if (base.durationSec != null) return '${base.sets}×${base.durationSec}s';
    if (base.reps != null) return '${base.sets}×${base.reps}';
    return '${base.sets} 组';
  }
}

/// 计划里的某一天（已校验）
class AiPlanDayInput {
  /// 0=周日 … 6=周六（与 `plan_days.dayOfWeek` 一致）
  final int dayOfWeek;

  /// 该天的动作，按传入顺序即 sortOrder
  final List<AiPlanItemInput> items;

  const AiPlanDayInput({required this.dayOfWeek, required this.items});

  static const labels = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

  String get weekdayLabel => labels[dayOfWeek];
}

/// create_plan / update_plan 的完整入参
class AiPlanCommand {
  final String name;
  final String? note;

  /// 要写入的排期（create 是全部；update 是要替换的那几天）
  final List<AiPlanDayInput> days;

  /// update 专用：要清空的天
  final List<int> clearDays;

  /// 库里缺动作时是否顺手补齐（与模板同一开关）
  final bool createMissingExercises;

  /// 练法：sets（组次）/ timed（跟练，按秒连播）
  final String mode;

  /// 跟练计划的循环轮数（组次计划用不到）
  final int rounds;

  const AiPlanCommand({
    required this.name,
    this.note,
    this.days = const [],
    this.clearDays = const [],
    this.createMissingExercises = false,
    this.mode = 'sets',
    this.rounds = 1,
  });

  bool get isTimed => mode == 'timed';

  int get itemCount => days.fold(0, (sum, d) => sum + d.items.length);

  /// 确认卡上的一句话：`周一 4 个动作 / 周三 5 个动作`
  String get daysText => days
      .map((d) => '${d.weekdayLabel} ${d.items.length} 个动作')
      .join(' / ');

  /// 说明文案（确认卡 detail）
  ///
  /// 计划跨天，一句话必须把"哪天练多少个动作"说全，否则用户在确认卡上
  /// 没法判断自己同意了什么 —— 这是它和"记体重"最大的不同。
  String detailWith({int missingCount = 0}) {
    final parts = <String>[];
    if (daysText.isNotEmpty) parts.add(daysText);
    if (clearDays.isNotEmpty) {
      parts.add('${clearDays.map((d) => AiPlanDayInput.labels[d]).join('、')}改为休息');
    }
    if (isTimed) {
      parts.insert(0, rounds > 1 ? '跟练（按秒 · $rounds 轮）' : '跟练（按秒）');
    }
    parts.add('共 $itemCount 个动作');
    if (missingCount > 0) parts.add('顺带新建 $missingCount 个动作');
    return parts.join(' · ');
  }

  /// 排期里出现过的所有动作名（保持顺序、忽略重复）
  List<String> get allItemNames {
    final seen = <String>{};
    final out = <String>[];
    for (final day in days) {
      for (final item in day.items) {
        if (seen.add(item.nameKey)) out.add(item.name);
      }
    }
    return out;
  }

  /// 确认卡的分行预览：一天一行，右边是这天的动作（最多列 3 个）
  ///
  /// 一句话的 [detailWith] 说得出"哪天几个动作"，说不出"练什么"；
  /// 用户点「就这样，建吧」之前，得能一眼看到排期到底长什么样。
  List<AiPreviewRow> previewRows() => [
        for (final day in days) AiPreviewRow(day.weekdayLabel, _dayText(day)),
        for (final w in clearDays)
          AiPreviewRow(AiPlanDayInput.labels[w], '休息'),
      ];

  static String _dayText(AiPlanDayInput day) {
    final items = [
      for (final i in day.items) '${i.name} ${i.compactLabel}',
    ];
    if (items.length <= 3) return items.join(' · ');
    return '${items.take(3).join(' · ')} 等 ${items.length} 个';
  }
}
