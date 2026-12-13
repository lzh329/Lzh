import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/body_log/domain/entities/body_metric_entity.dart';

/// 体重趋势曲线卡（近 30 条记录）
class WeightChartCard extends StatelessWidget {
  final List<BodyMetricEntity> metrics; // 升序

  /// 目标体重（kg）：画一条虚线目标线，让"离目标多远"在图上可见
  final double? targetKg;

  /// true = 只画曲线（供结论卡内嵌，不带 Card 外壳与标题）
  final bool bare;

  const WeightChartCard({
    super.key,
    required this.metrics,
    this.targetKg,
    this.bare = false,
  });

  static const _brand = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recent =
        metrics.length > 30 ? metrics.sublist(metrics.length - 30) : metrics;
    final fmt = DateFormat('M/d');

    // 裸图模式：只画曲线，不带 Card 外壳与标题 —— 供「趋势结论卡」内嵌，
    // 避免卡片里再套一张卡片（双层边框）。
    if (bare) {
      if (recent.length < 2) {
        return SizedBox(
          height: 120,
          child: Center(
            child: Text(
              '记录 2 条以上体重后显示曲线',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.textTertiary),
            ),
          ),
        );
      }
      return SizedBox(height: 150, child: _chart(recent));
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('体重趋势', style: theme.textTheme.titleSmall),
                const Spacer(),
                if (recent.length >= 2)
                  Text(
                    '${fmt.format(recent.first.date)} - ${fmt.format(recent.last.date)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.textTertiary),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (recent.length < 2)
              SizedBox(
                height: 140,
                child: Center(
                  child: Text(
                    '记录 2 条以上体重后显示曲线',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.textTertiary),
                  ),
                ),
              )
            else
              SizedBox(height: 180, child: _chart(recent)),
          ],
        ),
      ),
    );
  }

  Widget _chart(List<BodyMetricEntity> recent) {
    final weights = recent.map((m) => m.weightKg).toList();
    var minW = weights.reduce((a, b) => a < b ? a : b);
    var maxW = weights.reduce((a, b) => a > b ? a : b);
    // 目标线也要在画面里，否则"离目标多远"这件事在图上看不见
    if (targetKg != null) {
      if (targetKg! < minW) minW = targetKg!;
      if (targetKg! > maxW) maxW = targetKg!;
    }
    // ── y 轴固定最小跨度 ──
    // 旧实现 minY/maxY 贴住数据范围（padding 只给 0.2~2kg），
    // 1.5kg 的水分波动会被拉满整张 180px 的图，看起来像瀑布式暴涨暴跌。
    // 对一个减脂 App 来说这是心理误导：用户会为「昨天涨 0.4 斤」焦虑。
    // 固定 4kg（8 斤）下限后，波动回归真实的平缓程度。
    final span = (maxW - minW).clamp(4.0, 999.0);
    final center = (maxW + minW) / 2;
    final rawMin = center - span / 2 - 0.4;
    final rawMax = center + span / 2 + 0.4;
    final interval = ((rawMax - rawMin) / 4).clamp(0.5, 10.0).toDouble();
    // 上下界吸附到 interval 的整数倍：否则 fl_chart 会在轴的两端
    // 额外画一条"边界标签"，与首/末刻度重叠成一团（真机上看是
    // 两个数字叠在一起，例如 70.2 和 69.6）。
    final minY = (rawMin / interval).floorToDouble() * interval;
    final maxY = (rawMax / interval).ceilToDouble() * interval;
    final labelStep = (recent.length / 3).ceil();

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (v) => const FlLine(
            color: AppColors.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (targetKg != null)
              HorizontalLine(
                y: targetKg!,
                color: AppColors.success,
                strokeWidth: 1.2,
                dashArray: const [5, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600),
                  labelResolver: (_) => '目标',
                ),
              ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              interval: interval,
              getTitlesWidget: (v, meta) => Text(
                v.toStringAsFixed(1),
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textTertiary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, meta) {
                final i = v.round();
                if (i < 0 || i >= recent.length) return const SizedBox.shrink();
                if (i % labelStep != 0 && i != recent.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${recent[i].date.month}/${recent[i].date.day}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textTertiary),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (int i = 0; i < recent.length; i++)
                FlSpot(i.toDouble(), recent[i].weightKg),
            ],
            isCurved: true,
            curveSmoothness: 0.3,
            color: _brand,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: _brand.withAlpha(26),
            ),
          ),
        ],
      ),
    );
  }
}
