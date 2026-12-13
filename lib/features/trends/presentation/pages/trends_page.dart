import 'package:flutter/material.dart';

import 'package:fittrack/core/widgets/app_loading.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_spacing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fittrack/core/widgets/info_link_card.dart';
import 'package:fittrack/features/trends/presentation/trends_providers.dart';
import 'package:fittrack/features/trends/presentation/widgets/companion_card.dart';
import 'package:fittrack/features/trends/presentation/widgets/story_cards.dart';
import 'package:fittrack/features/trends/presentation/widgets/trend_summary_card.dart';
import 'package:fittrack/features/trends/presentation/widgets/weight_timeline_card.dart';

/// 趋势页 —— 减脂进程全景（v2）
class TrendsPage extends ConsumerWidget {
  const TrendsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trendsDataProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('趋势'), centerTitle: false),
      body: async.when(
        loading: () => const AppLoading(),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('加载失败'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => ref.invalidate(trendsDataProvider),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(trendsDataProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              // 一屏之内先给结论：还差多少 + 带目标线的曲线 + 三格事实。
              // 原来是「咕嘎卡 → 目标卡 → 时间线 → 曲线 → 故事卡 → 效果分析」
              // 六张卡各说一遍同一件事，滚到底才能自己拼出结论。
              TrendSummaryCard(data: d),

              // 角色成长（情绪价值，不抢结论的位置）
              const CompanionCard(),

              // 里程碑与本周概览
              WeightTimelineCard(data: d),
              WeekOverviewCard(data: d),
              EffectAnalysisCard(data: d),

              const SizedBox(height: AppSpacing.xs),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text('分析报告', style: theme.textTheme.titleMedium),
              ),
              InfoLinkCard(
                icon: Icons.summarize_outlined,
                iconColor: AppColors.primary,
                title: '周报',
                subtitle: '本周训练天数 · 饮食总结',
                onTap: () => context.push('/analysis/weekly'),
              ),
              InfoLinkCard(
                icon: Icons.calendar_view_month,
                iconColor: AppColors.analysis,
                title: '月度对比',
                subtitle: '月度体重 · 训练 · 饮食变化对比',
                onTap: () => context.push('/analysis/monthly'),
              ),
              // 「减脂战报」已下线：之前点开只会弹「即将上线」的 SnackBar，
              // 在列表里却和真功能同权重 —— 假按钮比没有入口更伤人。
            ],
          ),
        ),
      ),
    );
  }
}
