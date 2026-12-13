import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/theme/app_colors.dart';

/// 首页「体重」卡 —— 大字 + 变化 + 目标进度 + 记录入口
class TodayWeightCard extends StatelessWidget {
  final double? currentJin;
  final double? weekChangeJin;
  final double? targetJin;
  final double progress;
  final DateTime? lastRecordedAt;
  final VoidCallback onRecord;
  final VoidCallback onTap;

  const TodayWeightCard({
    super.key,
    this.currentJin,
    this.weekChangeJin,
    this.targetJin,
    this.progress = 0,
    this.lastRecordedAt,
    required this.onRecord,
    required this.onTap,
  });

  static const _orange = AppColors.primary;
  static const _green = AppColors.success;
  static const _red = AppColors.danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = weekChangeJin;
    final changeColor = change == null
        ? AppColors.textTertiary
        : (change < -0.05
            ? _green
            : (change > 0.05 ? _red : AppColors.textTertiary));
    final remain = (targetJin != null && currentJin != null)
        ? (currentJin! - targetJin!).clamp(0.0, 999.0).toDouble()
        : null;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.rLg,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('体重', style: theme.textTheme.titleSmall),
                  const Spacer(),
                  Text(
                    lastRecordedAt != null
                        ? '${DateFormat('M月d日 HH:mm').format(lastRecordedAt!)} 记录'
                        : '今天还没记录',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.textTertiary, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    currentJin?.toStringAsFixed(1) ?? '--.--',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text('斤',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.textTertiary)),
                  if (change != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: changeColor.withAlpha(28),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${change < 0 ? '' : '+'}${change.toStringAsFixed(1)}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: changeColor),
                      ),
                    ),
                  ],
                  const Spacer(),
                  TextButton.icon(
                    onPressed: onRecord,
                    style: TextButton.styleFrom(
                      foregroundColor: _orange,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('记录',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: AppColors.surfaceMuted,
                  color: _orange,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                remain != null
                    ? '离目标还差 ${remain.toStringAsFixed(1)} 斤'
                    : '还没有设置目标体重',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: AppColors.textTertiary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
