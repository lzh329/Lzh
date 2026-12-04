import 'plan_day_entity.dart';

class PlanEntity {
  final int id;
  final String name;
  final String? note;
  final bool isActive;
  final List<PlanDayEntity> days;

  /// 练法：`sets`（组次，默认）/ `timed`（跟练，按秒连播）
  final String mode;

  /// 跟练计划的循环轮数：一天把整段动作做几轮（组次计划恒为 1）
  final int rounds;

  const PlanEntity({
    required this.id,
    required this.name,
    this.note,
    this.isActive = true,
    this.days = const [],
    this.mode = PlanRepositoryDefaults.mode,
    this.rounds = 1,
  });

  /// 跟练计划：每个动作一个时长，练完自动进下一个
  bool get isTimed => mode == 'timed';

  /// 动作里最大的组数（老口径的轮数）
  int get maxSets =>
      days.fold(1, (m, d) => d.targetSets > m ? d.targetSets : m);

  /// **实际会跑几轮**
  ///
  /// 跟练计划的轮数由 `rounds` 决定，但历史数据里可能有"每个动作 3 组"的
  /// 跟练计划（早期没归一化）—— 那种情况按组数当轮数，不能把组数吞掉。
  /// 组次计划的轮数一直是"最大组数"。
  int get effectiveRounds => isTimed && rounds > maxSets ? rounds : maxSets;

  /// 预计总时长（分钟）。跟练按「单轮时长 × 轮数」，每轮之间还揣一次长休息
  int get estimatedMinutes {
    var oneRound = 0;
    for (final d in days) {
      oneRound += (d.targetDurationSec ?? 0) + d.restSec;
    }
    if (!isTimed) return (oneRound / 60).ceil();
    final r = effectiveRounds;
    final total = oneRound * r + (r > 1 ? 60 * (r - 1) : 0);
    return (total / 60).ceil();
  }
}

/// 默认值放在实体旁边，避免仓库层和 UI 各写一份字符串
class PlanRepositoryDefaults {
  static const mode = 'sets';
  static const timed = 'timed';
}
