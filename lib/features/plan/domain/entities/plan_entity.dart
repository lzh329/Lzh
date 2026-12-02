import 'plan_day_entity.dart';

class PlanEntity {
  final int id;
  final String name;
  final String? note;
  final bool isActive;
  final List<PlanDayEntity> days;

  /// 练法：`sets`（组次，默认）/ `timed`（跟练，按秒连播）
  final String mode;

  const PlanEntity({
    required this.id,
    required this.name,
    this.note,
    this.isActive = true,
    this.days = const [],
    this.mode = PlanRepositoryDefaults.mode,
  });

  /// 跟练计划：每个动作一个时长，练完自动进下一个
  bool get isTimed => mode == 'timed';

  /// 预计总时长（分钟，跟练计划用；组次计划只有动作数）
  int get estimatedMinutes {
    var seconds = 0;
    for (final d in days) {
      seconds += (d.targetDurationSec ?? 0) + d.restSec;
    }
    return (seconds / 60).ceil();
  }
}

/// 默认值放在实体旁边，避免仓库层和 UI 各写一份字符串
class PlanRepositoryDefaults {
  static const mode = 'sets';
  static const timed = 'timed';
}
