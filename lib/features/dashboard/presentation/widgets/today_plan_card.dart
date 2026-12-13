import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/theme/app_spacing.dart';
import 'package:fittrack/core/theme/app_typography.dart';
import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';

/// 首页「今日训练」卡 —— 计划当骨架，打卡降为状态行
///
/// 三种形态，按数据自动切换：
/// 1. **训练日**：计划摘要 + 动作清单（默认收起）+ 开始训练 + 体重/照片状态
/// 2. **休息日**：有计划但今天没排课，给恢复建议和「还是想动一动」
/// 3. **没有计划**：引导卡，把用户推向嘎教练
///
/// 为什么不再用三宫格打卡：训练这件事的关键信息是"今天练什么、几组几次"，
/// 一个写着「开始」的 108px 方块说不出这些。体重和照片是顺手做的事，
/// 一行小 chip 就够，不该和训练抢同一层的视觉权重。
class TodayPlanCard extends StatefulWidget {
  /// 当前激活的计划；null = 还没建计划
  final PlanEntity? plan;

  /// 今天该练的动作（已按 dayOfWeek 过滤）
  final List<PlanDayEntity> todayItems;

  /// 动作 id → 名称
  final Map<int, String> exerciseNames;

  final double? todayWeightJin;
  final double? latestWeightJin;
  final int workoutCount;
  final bool photoDone;

  final VoidCallback onStart;
  final VoidCallback onWeight;
  final VoidCallback onPhoto;
  final VoidCallback onOpenPlan;
  final VoidCallback onAskCoach;

  const TodayPlanCard({
    super.key,
    this.plan,
    this.todayItems = const [],
    this.exerciseNames = const {},
    this.todayWeightJin,
    this.latestWeightJin,
    this.workoutCount = 0,
    this.photoDone = false,
    required this.onStart,
    required this.onWeight,
    required this.onPhoto,
    required this.onOpenPlan,
    required this.onAskCoach,
  });

  @override
  State<TodayPlanCard> createState() => _TodayPlanCardState();
}

class _TodayPlanCardState extends State<TodayPlanCard> {
  /// 动作清单默认收起 —— 首屏主角是角色，日程卡不该抢位置
  bool _expanded = false;

  bool get _isRestDay => widget.plan != null && widget.todayItems.isEmpty;
  bool get _noPlan => widget.plan == null;

  /// 粗算单次时长：每组按「做 + 歇」算，动作间不计换器械时间。
  /// 只用于文案（「约 45 分钟」），不参与任何排期逻辑。
  int get _estimateMinutes {
    var seconds = 0;
    for (final item in widget.todayItems) {
      final workSec = item.targetDurationSec ??
          ((item.targetReps ?? 10) * 4); // 约 4 秒一次
      seconds += item.targetSets * (workSec + item.restSec);
    }
    if (seconds <= 0) return 0;
    return (seconds / 60).ceil();
  }

  int get _totalSets =>
      widget.todayItems.fold(0, (sum, e) => sum + e.targetSets);

  @override
  Widget build(BuildContext context) {
    if (_noPlan) return _buildEmpty(context);
    if (_isRestDay) return _buildRest(context);
    return _buildTraining(context);
  }

  // ─────────── 训练日 ───────────

  Widget _buildTraining(BuildContext context) {
    final done = widget.workoutCount > 0;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶行：日期 + 进计划详情（原来只有一个孤零零的箭头，找不到入口）
          Row(
            children: [
              Expanded(child: Text(_todayKicker(), style: AppText.caption)),
              InkWell(
                onTap: widget.onOpenPlan,
                borderRadius: AppRadius.rSm,
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('计划详情', style: AppText.caption),
                      Icon(Icons.chevron_right,
                          size: 16, color: AppColors.textTertiary),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            widget.plan!.name,
            style: AppText.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(_summaryText(), style: _subStyle),

          // 动作预览：先给两条，想看全展开 —— 比原来那个"4 个动作 ⌄"的小胶囊好认
          const SizedBox(height: 12),
          _PreviewBlock(
            items: widget.todayItems,
            names: widget.exerciseNames,
            timed: widget.plan?.isTimed ?? false,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
          ),

          const SizedBox(height: AppSpacing.sm),
          _PrimaryCta(
            label: done ? '再练一次' : '开始训练',
            trailing: '约 $_estimateMinutes 分钟',
            onTap: widget.onStart,
          ),

          // 记录区：和训练分开，别让"记体重"跟"开始训练"挤在同一排
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),
          _RecordRow(
            todayWeightJin: widget.todayWeightJin,
            latestWeightJin: widget.latestWeightJin,
            workoutCount: widget.workoutCount,
            photoDone: widget.photoDone,
            onWeight: widget.onWeight,
            onPhoto: widget.onPhoto,
          ),
        ],
      ),
    );
  }

  // ─────────── 休息日 ───────────
  // ─────────── 休息日 ───────────

  Widget _buildRest(BuildContext context) {
    final next = _nextTrainingDay();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_todayKicker(), style: _kickerStyle),
                    const SizedBox(height: AppSpacing.xxs),
                    const Text('休息日', style: AppText.title),
                  ],
                ),
              ),
              SizedBox(
                width: AppSpacing.minTapTarget,
                height: AppSpacing.minTapTarget,
                child: InkWell(
                  onTap: widget.onOpenPlan,
                  borderRadius: AppRadius.rPill,
                  child: const Center(
                    child: Icon(Icons.chevron_right,
                        size: 20, color: AppColors.textTertiary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.infoSoft,
                  borderRadius: AppRadius.rMd,
                ),
                child: const Icon(Icons.bedtime_outlined,
                    size: AppIcon.sm, color: AppColors.info),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '让肌肉长一长',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      next == null
                          ? '这个计划今天没排课，休息也是训练的一部分'
                          : '${PlanDayEntity.dayLabels[next]}还有一练，今晚早点睡，恢复效率高一截',
                      style: _subStyle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _GhostCta(label: '还是想动一动', onTap: widget.onStart),
          _StatusFooter(
            todayWeightJin: widget.todayWeightJin,
            latestWeightJin: widget.latestWeightJin,
            workoutCount: widget.workoutCount,
            photoDone: widget.photoDone,
            onWeight: widget.onWeight,
            onPhoto: widget.onPhoto,
          ),
        ],
      ),
    );
  }

  // ─────────── 没有计划 ───────────

  Widget _buildEmpty(BuildContext context) {
    return _card(
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xxs),
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.rMd,
            ),
            child: const Icon(Icons.event_note_outlined,
                size: 24, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            '还没有训练计划',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '让嘎教练按你的体重和目标排一个\n一分钟就能开始',
            textAlign: TextAlign.center,
            style: _subStyle.copyWith(height: 1.6),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PrimaryCta(label: '让嘎教练帮我排一个', onTap: widget.onAskCoach),
          const SizedBox(height: AppSpacing.xs),
          // 没有计划也要能记录；训练一项给自由练的出口
          Row(
            children: [
              Expanded(
                child: _MiniChip(
                  // 三个 chip 是等分的（375 屏下每个 ~114px，扣掉图标 16 与
                  // padding 后文字只剩 ~70px ≈ 5 个 13px 字）。
                  // 文案必须按"icon 已表意"来写，否则会在 done 态被 ellipsis 截成
                  // 「体重 …」「照片 …」——真机上就是这么断的。
                  label: widget.todayWeightJin != null
                      ? '${widget.todayWeightJin!.toStringAsFixed(1)} 斤'
                      : '记体重',
                  done: widget.todayWeightJin != null,
                  icon: Icons.monitor_weight_outlined,
                  onTap: widget.onWeight,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniChip(
                  label: widget.photoDone ? '已拍' : '拍照',
                  done: widget.photoDone,
                  icon: Icons.photo_camera_outlined,
                  onTap: widget.onPhoto,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniChip(
                  label: widget.workoutCount > 0
                      ? '${widget.workoutCount} 次'
                      : '自由练',
                  done: widget.workoutCount > 0,
                  icon: Icons.fitness_center,
                  onTap: widget.onStart,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────── 工具 ───────────

  /// 「今天 · 周X」
  String _todayKicker() {
    final weekday = DateTime.now().weekday % 7;
    return '今天 · ${PlanDayEntity.dayLabels[weekday]}';
  }

  String _summaryText() {
    final n = widget.todayItems.length;
    if (n == 0) return '';
    // 跟练计划没有"组"这个概念，显示总组数只会让人困惑
    if (widget.plan?.isTimed ?? false) {
      final rounds = widget.plan!.effectiveRounds;
      final head = rounds > 1 ? '$n 个动作 × $rounds 轮' : '$n 个动作';
      return '$head · 约 $_estimateMinutes 分钟';
    }
    return '$n 个动作 · $_totalSets 组 · 约 $_estimateMinutes 分钟';
  }

  /// 下一个有排课的星期几（找不到返回 null）
  int? _nextTrainingDay() {
    final days = widget.plan?.days.map((d) => d.dayOfWeek).toSet() ?? {};
    if (days.isEmpty) return null;
    final today = DateTime.now().weekday % 7;
    for (var i = 1; i <= 7; i++) {
      final d = (today + i) % 7;
      if (days.contains(d)) return d;
    }
    return null;
  }

  Widget _card({required Widget child}) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.rLg,
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: child,
      );

  /// 「今天 · 周X」等最小信息（旧 10px → 12）
  static const _kickerStyle = AppText.caption;

  /// 卡片说明（旧 10.5px → 13）
  static const _subStyle = AppText.bodySm;
}

// ─────────── 子弹组件 ───────────

class _ExerciseList extends StatelessWidget {
  final List<PlanDayEntity> items;
  final Map<int, String> names;

  /// 跟练计划不显示"几组"（组数已归一成 1，轮数在计划级）
  final bool timed;

  const _ExerciseList({
    required this.items,
    required this.names,
    this.timed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(
                bottom: i == items.length - 1 ? 0 : AppSpacing.xxs),
            child: Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.borderStrong, width: 1.5),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    names[items[i].exerciseId] ?? '动作 ${items[i].exerciseId}',
                    style: const TextStyle(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  timed ? '${items[i].targetDurationSec ?? 40} 秒' : _targetText(items[i]),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textTertiary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 「4 组 × 8」/「3 组 × 30 秒」；跟练计划（1 组）直接给秒数
  static String _targetText(PlanDayEntity d) {
    if (d.targetDurationSec != null) {
      if (d.targetSets <= 1) return '${d.targetDurationSec} 秒';
      return '${d.targetSets} 组 × ${d.targetDurationSec}秒';
    }
    if (d.targetReps != null) return '${d.targetSets} 组 × ${d.targetReps}';
    return '${d.targetSets} 组';
  }
}

class _PrimaryCta extends StatelessWidget {
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  const _PrimaryCta({required this.label, this.trailing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.minTapTarget,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.rMd),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          textStyle:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Text(
                trailing!,
                // 旧实现用 onPrimary.withAlpha(170)：橙底上只有 2.6:1。
                // 不透明 + 更轻字重，靠字重而不是透明度分主次。
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GhostCta extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _GhostCta({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.minTapTarget,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          side: const BorderSide(color: AppColors.primary, width: 1),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.rMd),
          padding: EdgeInsets.zero,
          textStyle:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        onPressed: onTap,
        child: Text(label),
      ),
    );
  }
}

/// 动作预览：默认两条，其余折叠
class _PreviewBlock extends StatelessWidget {
  final List<PlanDayEntity> items;
  final Map<int, String> names;
  final bool timed;
  final bool expanded;
  final VoidCallback onToggle;

  const _PreviewBlock({
    required this.items,
    required this.names,
    this.timed = false,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final shown = expanded ? items : items.take(2).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ExerciseList(items: shown, names: names, timed: timed),
        if (items.length > 2)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      expanded ? '收起' : '展开全部 ${items.length} 个动作',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textTertiary),
                    ),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: AppIcon.sm,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 记录区：体重 / 拍照（轻量，不再和主 CTA 抢）
class _RecordRow extends StatelessWidget {
  final double? todayWeightJin;
  final double? latestWeightJin;
  final int workoutCount;
  final bool photoDone;
  final VoidCallback onWeight;
  final VoidCallback onPhoto;

  const _RecordRow({
    this.todayWeightJin,
    this.latestWeightJin,
    this.workoutCount = 0,
    this.photoDone = false,
    required this.onWeight,
    required this.onPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final weightLabel = todayWeightJin != null
        ? '${todayWeightJin!.toStringAsFixed(1)} 斤'
        : (latestWeightJin != null
            ? '上次 ${latestWeightJin!.toStringAsFixed(1)}'
            : '记体重');

    return Row(
      children: [
        Expanded(
          child: _RecordChip(
            icon: Icons.monitor_weight_outlined,
            label: weightLabel,
            done: todayWeightJin != null,
            onTap: onWeight,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _RecordChip(
            icon: Icons.photo_camera_outlined,
            label: photoDone ? '已拍' : '拍照',
            done: photoDone,
            onTap: onPhoto,
          ),
        ),
        if (workoutCount > 0) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            '今天已练 $workoutCount 次',
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
        ],
      ],
    );
  }
}

class _RecordChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;
  final VoidCallback onTap;

  const _RecordChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.done = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.rMd,
      child: Container(
        height: AppSpacing.minTapTarget,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: AppRadius.rMd,
          border: Border.all(
            color: done
                ? AppColors.primary.withAlpha(90)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: done ? AppColors.primaryText : AppColors.textSecondary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: done ? AppColors.primaryText : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 底部一行：体重 / 照片 / 训练状态 + 右侧可选操作（展开）
class _StatusFooter extends StatelessWidget {
  final double? todayWeightJin;
  final double? latestWeightJin;
  final int workoutCount;
  final bool photoDone;
  final VoidCallback onWeight;
  final VoidCallback onPhoto;

  const _StatusFooter({
    this.todayWeightJin,
    this.latestWeightJin,
    this.workoutCount = 0,
    this.photoDone = false,
    required this.onWeight,
    required this.onPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final weightDone = todayWeightJin != null;
    final weightLabel = weightDone
        ? '${todayWeightJin!.toStringAsFixed(1)} 斤'
        : (latestWeightJin != null
            ? '上次 ${latestWeightJin!.toStringAsFixed(1)}'
            : '记体重');

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: _MiniChip(
                label: weightLabel,
                done: weightDone,
                icon: Icons.monitor_weight_outlined,
                onTap: onWeight,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _MiniChip(
                label: photoDone ? '已拍' : '拍照',
                done: photoDone,
                icon: Icons.photo_camera_outlined,
                onTap: onPhoto,
              ),
            ),
            if (workoutCount > 0) ...[
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MiniChip(
                  label: '$workoutCount 次',
                  done: true,
                  icon: Icons.fitness_center,
                  onTap: null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 首页那一排「记体重 / 拍照 / 自由练」
///
/// 之前是浅灰底 + 9.5px 字，在卡片上几乎看不出是按钮（用户原话"没有灰色、
/// 太不显眼"）。现在统一成和主按钮同一个主色块：橙底 + 深字 + 图标居中，
/// 三个等宽铺满，点哪块一目了然。
class _MiniChip extends StatelessWidget {
  final String label;
  final bool done;
  final IconData icon;

  /// 为 null 时只展示、不可点（例如"已练 3 次"）—— 这种用浅色描边，
  /// 不和可点的按钮抢注意力
  final VoidCallback? onTap;

  const _MiniChip({
    required this.label,
    required this.done,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tappable = onTap != null;
    final content = Container(
      height: AppSpacing.minTapTarget,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        // 可点的 chip 用「软底 + 描边」，不用实心主色。
        //
        // 空态卡里曾出现「主 CTA + 记体重 + 拍照 + 自由练」四个实心橙块并列
        // （真机 2026-12-10 截图确认）—— 一屏全在喊，主次全丢。
        // 实心橙只留给每屏唯一的主 CTA。
        color: tappable ? AppColors.primarySoft : AppColors.surfaceAlt,
        borderRadius: AppRadius.rMd,
        border: Border.all(
          color: tappable ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_outline : icon,
            size: 16,
            color: done ? AppColors.success : AppColors.primaryText,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            // FittedBox 兜底：系统字体放大（用户开了大字号）时，等宽 chip 的
            // 可用文字宽度会进一步缩水。靠 ellipsis 截断是最差的结果 ——
            // 宁可整体缩小一点，也不要把「160.0 斤」显示成「160. …」。
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                softWrap: false,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  color: done ? AppColors.success : AppColors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!tappable) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.rMd,
      child: content,
    );
  }
}
