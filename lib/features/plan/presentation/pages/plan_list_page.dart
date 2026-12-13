import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/providers.dart';
import 'package:fittrack/core/widgets/shimmer.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';
import 'package:fittrack/features/plan/domain/repositories/plan_repository.dart';
import 'package:fittrack/features/plan/presentation/plan_providers.dart';

import 'package:fittrack/core/theme/app_colors.dart';

const _brand = AppColors.primary;
const _grey = AppColors.textTertiary;

class PlanListPage extends ConsumerStatefulWidget {
  const PlanListPage({super.key});

  @override
  ConsumerState<PlanListPage> createState() => _PlanListPageState();
}

class _PlanListPageState extends ConsumerState<PlanListPage> {
  bool _selectMode = false;
  final Set<int> _selectedIds = {};

  void _toggleSelectMode() {
    setState(() {
      _selectMode = !_selectMode;
      if (!_selectMode) _selectedIds.clear();
    });
  }

  /// 数据写完的重拉：FutureProvider 不会因为 setState 重新求值，
  /// 只 setState 的写法会让新建 / 删除后的列表停在旧数据上
  void _refresh() {
    invalidatePlanViews(ref.invalidate);
    if (mounted) setState(() {});
  }

  void _toggleSelectAll(List<PlanEntity> plans) {
    setState(() {
      if (_selectedIds.length == plans.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(plans.map((p) => p.id));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(planRepoProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_selectMode ? '已选 ${_selectedIds.length} 项' : '训练计划'),
        leading: _selectMode
            ? IconButton(
                icon: const Icon(Icons.close), onPressed: _toggleSelectMode)
            : null,
        actions: [
          if (_selectMode) ...[
            TextButton(
              onPressed: () => _toggleSelectAll((_cachedPlans)),
              child: Text(
                  _selectedIds.length == _cachedPlans.length ? '反选' : '全选'),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline,
                  color: _selectedIds.isEmpty
                      ? AppColors.textTertiary
                      : AppColors.danger),
              onPressed: _selectedIds.isEmpty
                  ? null
                  : () => _confirmBatchDelete(context, repo),
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.checklist),
              onPressed: _toggleSelectMode,
              tooltip: '批量管理',
            ),
            // 手动建计划页已下线：排计划统一交给嘎教练（按周排期一步到位）
            IconButton(
              icon: const Icon(Icons.auto_awesome),
              tooltip: '让嘎教练排',
              onPressed: () => context.push('/ai/coach'),
            ),
          ],
        ],
      ),
      body: ref.watch(planListProvider).when(
            loading: () => const ShimmerList(),
            error: (_, __) => const Center(child: Text('加载失败')),
            data: (plans) {
              _cachedPlans = plans;

              if (plans.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: _brand.withAlpha(26),
                          borderRadius: AppRadius.rPill,
                        ),
                        child: const Icon(Icons.calendar_month,
                            size: 38, color: _brand),
                      ),
                      const SizedBox(height: 18),
                      Text('还没有训练计划', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        '创建计划，让每次训练都有章可循',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.textTertiary),
                      ),
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _brand,
                          foregroundColor: AppColors.onPrimary,
                        ),
                        onPressed: () => context.push('/ai/coach'),
                        icon: const Icon(Icons.auto_awesome, size: AppIcon.sm),
                        label: const Text('让嘎教练排一个',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: plans.length,
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  final dayCount =
                      plan.days.map((d) => d.dayOfWeek).toSet().length;
                  final isSelected = _selectedIds.contains(plan.id);
                  final activeColor = plan.isActive ? _brand : _grey;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 2),
                      leading: _selectMode
                          ? Checkbox(
                              value: isSelected,
                              onChanged: (_) {
                                setState(() {
                                  if (isSelected) {
                                    _selectedIds.remove(plan.id);
                                  } else {
                                    _selectedIds.add(plan.id);
                                  }
                                });
                              },
                            )
                          : Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: activeColor.withAlpha(30),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                plan.isActive
                                    ? Icons.calendar_month
                                    : Icons.calendar_today,
                                size: 20,
                                color: activeColor,
                              ),
                            ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              plan.name,
                              style: theme.textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (plan.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _brand.withAlpha(26),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                '进行中',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _brand),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        '$dayCount 天训练 · ${plan.days.length} 个动作',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.textTertiary),
                      ),
                      trailing: _selectMode
                          ? null
                          : PopupMenuButton<String>(
                              onSelected: (action) async {
                                if (action == 'edit') {
                                  // 手动改：改名 / 加减动作 / 调组次
                                  final changed = await context.push<bool>(
                                    '/plan/edit',
                                    extra: plan,
                                  );
                                  if (changed == true) _refresh();
                                } else if (action == 'coach') {
                                  await context.push('/ai/coach');
                                  _refresh();
                                } else if (action == 'start') {
                                  if (!mounted) return;
                                  context.push('/plan/${plan.id}/execute');
                                } else if (action == 'toggle') {
                                  await repo.toggleActive(
                                      plan.id, !plan.isActive);
                                  _refresh();
                                } else if (action == 'delete') {
                                  if (!mounted) return;
                                  _confirmDelete(context, repo, plan);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                    value: 'start', child: Text('开始训练')),
                                const PopupMenuItem(
                                    value: 'edit', child: Text('编辑计划')),
                                const PopupMenuItem(
                                    value: 'coach', child: Text('让教练改')),
                                const PopupMenuItem(
                                  value: 'toggle',
                                  child: Text('启用/停用'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('删除',
                                      style:
                                          TextStyle(color: AppColors.danger)),
                                ),
                              ],
                            ),
                      onTap: _selectMode
                          ? () {
                              setState(() {
                                if (isSelected) {
                                  _selectedIds.remove(plan.id);
                                } else {
                                  _selectedIds.add(plan.id);
                                }
                              });
                            }
                          : () => context.push('/plan/${plan.id}'),
                    ),
                  );
                },
              );
            },
          ),
    );
  }

  List<PlanEntity> _cachedPlans = [];

  void _confirmDelete(
      BuildContext context, PlanRepository repo, PlanEntity plan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除计划'),
        content: Text('确定要删除「${plan.name}」吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.surface,
            ),
            onPressed: () async {
              await repo.delete(plan.id);
              _selectedIds.remove(plan.id);
              if (ctx.mounted) Navigator.pop(ctx);
              _refresh();
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  void _confirmBatchDelete(BuildContext context, PlanRepository repo) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('批量删除计划'),
        content: Text('确定要删除选中的 ${_selectedIds.length} 个计划吗？此操作不可恢复。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.surface,
            ),
            onPressed: () async {
              for (final id in _selectedIds.toList()) {
                await repo.delete(id);
              }
              _selectedIds.clear();
              _selectMode = false;
              if (ctx.mounted) Navigator.pop(ctx);
              _refresh();
            },
            child: const Text('全部删除'),
          ),
        ],
      ),
    );
  }
}
