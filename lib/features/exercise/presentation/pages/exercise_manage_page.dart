import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/providers.dart';
import 'package:fittrack/core/widgets/shimmer.dart';
import 'package:fittrack/core/theme/app_theme.dart';
import 'package:fittrack/features/exercise/data/exercise_demo_assets.dart';
import 'package:fittrack/features/exercise/presentation/widgets/exercise_move_demo.dart';
import 'package:fittrack/features/exercise/domain/entities/exercise.dart';
import 'package:fittrack/features/exercise/domain/repositories/exercise_repository.dart';

import 'package:fittrack/core/theme/app_colors.dart';

class ExerciseManagePage extends ConsumerStatefulWidget {
  const ExerciseManagePage({super.key});

  @override
  ConsumerState<ExerciseManagePage> createState() => _ExerciseManagePageState();
}

class _ExerciseManagePageState extends ConsumerState<ExerciseManagePage> {
  String _selectedCategory = 'all';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(exerciseRepoProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('动作库'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showEditDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: '搜索动作...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                _CategoryChip(
                    label: '全部',
                    value: 'all',
                    selected: _selectedCategory,
                    onTap: (v) => setState(() => _selectedCategory = v)),
                ...AppTheme.categoryLabels.entries.map(
                  (e) => _CategoryChip(
                      label: e.value,
                      value: e.key,
                      selected: _selectedCategory,
                      onTap: (v) => setState(() => _selectedCategory = v)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<ExerciseEntity>>(
              future: _getExercises(repo),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const ShimmerList();
                }
                final exercises = snapshot.data ?? [];
                if (exercises.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withAlpha(22),
                            borderRadius: AppRadius.rPill,
                          ),
                          child: const Icon(Icons.fitness_center,
                              size: 30, color: AppColors.primary),
                        ),
                        const SizedBox(height: 14),
                        Text('暂无匹配动作',
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textTertiary)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
                  itemCount: exercises.length,
                  itemBuilder: (context, index) {
                    final ex = exercises[index];
                    final catColor = AppTheme.categoryColors[ex.category] ??
                        AppColors.textTertiary;
                    // 有演示的动作：左侧直接放循环动图，点行看大图
                    final demo = demoAssetFor(ex.name);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      leading: demo != null
                          ? ExerciseMoveDemo(assetDir: demo, size: 44)
                          : Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: catColor.withAlpha(32),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                AppTheme.categoryIcons[ex.category] ??
                                    Icons.fitness_center,
                                color: catColor,
                                size: AppIcon.sm,
                              ),
                            ),
                      onTap: demo == null
                          ? null
                          : () => _showDemoDialog(context, ex.name, demo),
                      title: Text(ex.name, style: theme.textTheme.bodyLarge),
                      subtitle: Text(
                        '${AppTheme.categoryLabels[ex.category] ?? ex.category}${ex.muscleGroup != null ? ' · ${ex.muscleGroup}' : ''}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.textTertiary),
                      ),
                      // 所有动作都有菜单：分类是"我的动作库怎么归类"，
                      // 不该因为是内置动作就不让改
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          switch (action) {
                            case 'demo':
                              _showDemoDialog(context, ex.name, demo!);
                            case 'category':
                              _showCategoryDialog(context, ex);
                            case 'edit':
                              _showEditDialog(context, exercise: ex);
                            case 'delete':
                              _confirmDelete(context, ex);
                          }
                        },
                        itemBuilder: (_) => [
                          if (demo != null)
                            const PopupMenuItem(
                                value: 'demo', child: Text('看动作')),
                          const PopupMenuItem(
                              value: 'category', child: Text('改分类')),
                          if (ex.isCustom) ...[
                            const PopupMenuItem(
                                value: 'edit', child: Text('编辑')),
                            const PopupMenuItem(
                                value: 'delete',
                                child: Text('删除',
                                    style:
                                        TextStyle(color: AppColors.danger))),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<List<ExerciseEntity>> _getExercises(ExerciseRepository repo) async {
    if (_searchQuery.isNotEmpty) return repo.search(_searchQuery);
    if (_selectedCategory == 'all') return repo.getAll();
    return repo.getByCategory(_selectedCategory);
  }

  void _showEditDialog(BuildContext context, {ExerciseEntity? exercise}) {
    final nameCtrl = TextEditingController(text: exercise?.name ?? '');
    String category = exercise?.category ?? 'strength';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(exercise == null ? '添加动作' : '编辑动作'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: '动作名称', isDense: true),
                  autofocus: true),

              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration:
                    const InputDecoration(labelText: '分类', isDense: true),
                items: AppTheme.categoryLabels.entries
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (v) => setDialogState(() => category = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final repo = ref.read(exerciseRepoProvider);
                if (exercise == null) {
                  // 部位不再可编辑：库里的旧值保留不动，新建时为空
                  await repo.create(name, category, null);
                } else {
                  await repo.update(ExerciseEntity(
                    id: exercise.id,
                    name: name,
                    category: category,
                    // 部位不再可编辑：沿用库里原值，不覆盖
                    muscleGroup: exercise.muscleGroup,
                    isCustom: exercise.isCustom,
                  ));
                }
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  /// 只改分类（内置动作也能改）
  ///
  /// 分类是 JOIN 动作表取的，模板条目本身不存 category —— 所以**不需要**
  /// 同步改模板数据，但用户要知道这件事会影响到哪些模板。
  /// 大图看动作：两帧循环，便于快速确认"这个动作长什么样"
  void _showDemoDialog(BuildContext context, String name, String assetDir) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExerciseMoveDemo(assetDir: assetDir, size: 220),
            const SizedBox(height: 10),
            Text(name, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _showCategoryDialog(BuildContext context, ExerciseEntity ex) {
    var category = ex.category;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('改分类 · ${ex.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration:
                    const InputDecoration(labelText: '分类', isDense: true),
                items: AppTheme.categoryLabels.entries
                    .map((e) =>
                        DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setDialogState(() => category = v!),
              ),
              const SizedBox(height: 10),
              const Text('改分类会影响已引用它的训练模板',
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textTertiary)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            FilledButton(
              onPressed: () async {
                await ref.read(exerciseRepoProvider).update(ExerciseEntity(
                      id: ex.id,
                      name: ex.name,
                      category: category,
                      muscleGroup: ex.muscleGroup,
                      isCustom: ex.isCustom,
                    ));
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ExerciseEntity exercise) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除动作'),
        content: Text('确定要删除「${exercise.name}」吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.surface,
            ),
            onPressed: () async {
              await ref.read(exerciseRepoProvider).delete(exercise.id);
              if (ctx.mounted) Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

}

class _CategoryChip extends StatelessWidget {
  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onTap;
  const _CategoryChip(
      {required this.label,
      required this.value,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: value == selected,
        onSelected: (_) => onTap(value),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
