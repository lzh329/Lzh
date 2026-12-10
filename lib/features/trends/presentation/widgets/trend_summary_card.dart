import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_spacing.dart';
import 'package:fittrack/core/theme/app_typography.dart';
import 'package:fittrack/features/trends/presentation/trends_providers.dart';
import 'package:fittrack/features/trends/presentation/widgets/weight_chart_card.dart';

/// 趋势页「结论卡」—— 把原来的三张卡合成一张。
///
/// 合并前三张卡各说一遍同一件事：
/// - GoalProgressCard：「距离目标还差 3.8 斤」+ 起始基准 + 当前/锻炼日
/// - WeightChartCard：一条贴住数据范围的曲线（1.5kg 波动被拉成瀑布）
/// - StoryCard：「你已经坚持 36 天 / 累计减重 4.2 斤」
///
/// 合并后：**一个主数字 + 一条带目标线的曲线 + 三格事实**。
/// 用户打开趋势页第一眼就有结论，不用滚到第三张卡自己拼。
class TrendSummaryCard extends StatelessWidget {
  final TrendsData data;

  const TrendSummaryCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (!data.hasWeight) {
      return const Card(
        margin: EdgeInsets.only(bottom: AppSpacing.sm),
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: Text(
              '记录第一条体重，开始追踪你的减脂趋势',
              style: AppText.bodySm,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final remaining = data.remainingJin;
    final loss = data.totalLossJin;
    final targetKg = data.targetJin != null ? data.targetJin! / 2 : null;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 一句话结论 ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('距离目标还差',
                    style: AppText.bodySm.copyWith(fontSize: 13)),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  remaining != null && remaining > 0
                      ? remaining.toStringAsFixed(1)
                      : '—',
                  style: AppText.number,
                ),
                const SizedBox(width: 2),
                Text('斤', style: AppText.bodySm.copyWith(fontSize: 13)),
                const Spacer(),
                if (loss != null && loss > 0)
                  Text(
                    '已减 ${loss.toStringAsFixed(1)} 斤',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              _paceText(),
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.sm),

            // ── 曲线（带目标线，y 轴固定跨度） ──
            WeightChartCard(
              metrics: data.metrics,
              targetKg: targetKg,
              bare: true,
            ),

            const SizedBox(height: AppSpacing.xxs),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),

            // ── 三格事实 ──
            Row(
              children: [
                _Cell(
                  value: data.currentJin!.toStringAsFixed(1),
                  unit: '斤',
                  label: '当前',
                ),
                _Cell(
                  value: '${data.workoutDays}',
                  unit: '天',
                  label: '锻炼日',
                ),
                _Cell(
                  value: loss != null && loss > 0
                      ? loss.toStringAsFixed(1)
                      : '—',
                  unit: '斤',
                  label: '累计减重',
                  highlight: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 「按最近速度，约 X 天后达成」/ 没有预测时的兜底文案
  String _paceText() {
    final days = data.daysToTarget;
    if (days != null && days > 0) {
      return '按最近 4 周的速度，约 $days 天后达成目标';
    }
    final start = data.startDate;
    if (start != null) {
      return '以 ${start.month}月${start.day}日 的 ${data.startJin!.toStringAsFixed(1)} 斤为起始基准，已记录 ${data.daysRecorded} 天';
    }
    return '';
  }
}

class _Cell extends StatelessWidget {
  final String value;
  final String unit;
  final String label;
  final bool highlight;

  const _Cell({
    required this.value,
    required this.unit,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppText.subtitle.copyWith(
                  color: highlight ? AppColors.success : AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 1),
              Text(unit, style: AppText.caption),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}
