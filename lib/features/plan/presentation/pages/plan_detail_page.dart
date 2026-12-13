import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fittrack/core/widgets/app_loading.dart';
import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/providers.dart';
import 'package:fittrack/core/theme/app_theme.dart';
import 'package:fittrack/features/exercise/domain/entities/exercise.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';
import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/presentation/plan_providers.dart';

import 'package:fittrack/core/theme/app_colors.dart';

const _brand = AppColors.primary;

class PlanDetailPage extends ConsumerStatefulWidget {
  final int planId;
  const PlanDetailPage({super.key, required this.planId});

  @override
  ConsumerState<PlanDetailPage> createState() => _PlanDetailPageState();
}

class _PlanDetailPageState extends ConsumerState<PlanDetailPage> {
  late Future<PlanEntity?> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(planRepoProvider).getById(widget.planId);
  }

  /// 编辑回来后重拉：FutureBuilder 不会自己重新求值
  void _reload() {
    setState(() {
      _future = ref.read(planRepoProvider).getById(widget.planId);
    });
  }

  Future<void> _delete(PlanEntity plan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除计划'),
        content: Text('确定要删除「${plan.name}」吗？删了就找不回来了。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('再想想')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.surface,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    await ref.read(planRepoProvider).delete(plan.id);
    invalidatePlanViews(ref.invalidate);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('已删除「${plan.name}」')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('计划详情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: '让嘎教练改',
            onPressed: () => context.push('/ai/coach'),
          ),
          TextButton.icon(
            onPressed: () => context.push('/plan/${widget.planId}/execute'),
            icon: const Icon(Icons.play_arrow, size: AppIcon.sm),
            label: const Text('开始'),
          ),
        ],
      ),
      body: FutureBuilder<PlanEntity?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoading();
          }

          final plan = snapshot.data;
          if (plan == null) {
            return const Center(child: Text('计划不存在'));
          }

          final groupedByDay = <int, List<PlanDayEntity>>{};
          for (final day in plan.days) {
            groupedByDay.putIfAbsent(day.dayOfWeek, () => []).add(day);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _brand.withAlpha(32),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.calendar_month,
                                size: AppIcon.sm, color: _brand),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              plan.name,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${plan.days.map((d) => d.dayOfWeek).toSet().length} 天',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText),
                          ),
                        ],
                      ),
                      if (plan.note != null && plan.note!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          plan.note!,
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary, height: 1.5),
                        ),
                      ],
                      if (plan.isTimed) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _brand.withAlpha(28),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            plan.effectiveRounds > 1
                                ? '跟练 · ${plan.effectiveRounds} 轮 · 约 ${plan.estimatedMinutes} 分钟'
                                : '跟练 · 约 ${plan.estimatedMinutes} 分钟 · 自动连播',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryText),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        '共 ${plan.days.length} 个动作',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textTertiary, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      // 手动改：改名字、加/减动作、调组次都在这；不想自己动就去
                      // 右上角的「让嘎教练改」
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final changed = await context.push<bool>(
                                '/plan/edit',
                                extra: plan,
                              );
                              if (changed == true) _reload();
                            },
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('编辑计划'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              textStyle: const TextStyle(fontSize: 12.5),
                              foregroundColor: AppColors.primaryText,
                              side: const BorderSide(
                                  color: AppColors.borderStrong),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => _delete(plan),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              textStyle: const TextStyle(fontSize: 12.5),
                              foregroundColor: AppColors.danger,
                            ),
                            child: const Text('删除'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...PlanDayEntity.dayLabels.asMap().entries.map((entry) {
                final day = entry.key;
                final label = entry.value;
                final exercises = groupedByDay[day] ?? [];

                if (exercises.isEmpty) return const SizedBox.shrink();

                final isToday = DateTime.now().weekday % 7 == day;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: isToday ? _brand.withAlpha(14) : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isToday) ...[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _brand,
                                ),
                              ),
                              const SizedBox(width: 7),
                            ],
                            Text(
                              label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isToday ? AppColors.primaryText : null,
                              ),
                            ),
                            if (isToday)
                              const Padding(
                                padding: EdgeInsets.only(left: 6),
                                child: Text(
                                  '今天',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.primaryText),
                                ),
                              ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => context.push(
                                  '/plan/${widget.planId}/execute',
                                  extra: day),
                              icon: const Icon(Icons.play_arrow, size: 16),
                              label: const Text('开始',
                                  style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primaryText,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ...exercises.map((de) => FutureBuilder<ExerciseEntity?>(
                              future: ref
                                  .read(exerciseRepoProvider)
                                  .getById(de.exerciseId),
                              builder: (context, snap) {
                                final ex = snap.data;
                                final catColor =
                                    AppTheme.categoryColors[ex?.category] ??
                                        AppColors.textTertiary;
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          color: catColor.withAlpha(26),
                                        ),
                                        child: Icon(
                                          AppTheme.categoryIcons[
                                                  ex?.category] ??
                                              Icons.fitness_center,
                                          size: 16,
                                          color: catColor,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                ex?.name ??
                                                    '动作 #${de.exerciseId}',
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w600)),
                                            Text(_formatTarget(de),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                        color: AppColors
                                                            .textTertiary,
                                                        fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      Text('休息 ${de.restSec}s',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                  color: AppColors.textTertiary,
                                                  fontSize: 12)),
                                      const SizedBox(width: 8),
                                    ],
                                  ),
                                );
                              },
                            )),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  String _formatTarget(PlanDayEntity de) {
    final parts = <String>[];
    parts.add('${de.targetSets} 组');
    if (de.targetReps != null) parts.add('${de.targetReps} 次');
    if (de.targetWeightKg != null) {
      parts.add('${de.targetWeightKg!.toStringAsFixed(1)} kg');
    }
    if (de.targetDurationSec != null) {
      final m = de.targetDurationSec! ~/ 60;
      final s = de.targetDurationSec! % 60;
      parts.add(m > 0 ? '$m 分 $s 秒' : '$s 秒');
    }
    return parts.join(' · ');
  }
}
