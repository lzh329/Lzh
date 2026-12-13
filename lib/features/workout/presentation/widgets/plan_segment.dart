import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fittrack/core/widgets/app_loading.dart';
import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/features/plan/presentation/plan_providers.dart';

import 'package:fittrack/core/theme/app_colors.dart';

// 曾经这里是私有 provider：删除计划后只 invalidate 了 planListProvider，
// 这个分段还拿着旧列表 —— 用户看到"删了没消失"。


/// 训练页「计划」分段 —— 周排期训练计划
class PlanSegment extends ConsumerWidget {
  const PlanSegment({super.key});

  static const _orange = AppColors.primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(planListProvider);
    final theme = Theme.of(context);

    return async.when(
      loading: () => const AppLoading(),
      error: (_, __) => const Center(child: Text('加载失败')),
      data: (plans) {
        if (plans.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: _orange.withAlpha(26),
                    borderRadius: AppRadius.rPill,
                  ),
                  child: const Icon(Icons.calendar_month,
                      size: 38, color: _orange),
                ),
                const SizedBox(height: 16),
                Text('还没有训练计划', style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  '把每周的训练排成计划，到点直接开练',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: AppColors.onPrimary,
                  ),
                  onPressed: () => context.push('/ai/coach'),
                  icon: const Icon(Icons.auto_awesome, size: AppIcon.sm),
                  label: const Text('让嘎教练排一个'),
                ),
              ],
            ),
          );
        }

        final todayWeekday = DateTime.now().weekday % 7;

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: plans.length,
          itemBuilder: (context, i) {
            final plan = plans[i];
            final todayItems =
                plan.days.where((d) => d.dayOfWeek == todayWeekday).toList();
            final dayCount = plan.days.map((d) => d.dayOfWeek).toSet().length;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: AppRadius.rLg,
                onTap: () => context.push('/plan/${plan.id}'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: _orange.withAlpha(30),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.calendar_month,
                                size: 16, color: _orange),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.name,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$dayCount 天训练 · ${plan.days.length} 个动作',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textTertiary),
                                ),
                              ],
                            ),
                          ),
                          if (plan.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _orange.withAlpha(26),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                '进行中',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryText),
                              ),
                            ),
                          const SizedBox(width: 2),
                          const Icon(Icons.chevron_right,
                              size: AppIcon.sm, color: AppColors.textTertiary),
                        ],
                      ),
                      if (todayItems.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.today, size: AppIcon.sm, color: _orange),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '今天安排 ${todayItems.length} 个动作',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.primaryText,
                                    fontWeight: FontWeight.w500),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  context.push('/plan/${plan.id}/execute'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primaryText,
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: const Text(
                                '开始',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
