import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fittrack/core/widgets/app_loading.dart';
import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/providers.dart';
import 'package:fittrack/features/plan/presentation/plan_providers.dart';
import 'package:fittrack/core/theme/app_theme.dart';
import 'package:fittrack/features/exercise/domain/entities/exercise.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';
import 'package:fittrack/features/plan/domain/entities/plan_day_entity.dart';
import 'package:fittrack/features/plan/domain/repositories/plan_repository.dart';

import 'package:fittrack/core/theme/app_colors.dart';

const _brand = AppColors.primary;
const _blue = AppColors.info;

/// 手动编辑计划（改名 / 加减动作 / 调组次）
///
/// 从 [PlanCreatePage] 恢复而来：v2 曾经把"手动建计划"下线、只留嘎教练，
/// 结果用户想改一个组数都得跟教练绕一圈。现在保留手动编辑这条路，
/// 建计划仍走教练（入口已统一），这里是"改"的出口。
class PlanEditPage extends ConsumerStatefulWidget {
  const PlanEditPage({super.key});

  @override
  ConsumerState<PlanEditPage> createState() => _PlanEditPageState();
}

class _PlanEditPageState extends ConsumerState<PlanEditPage> {
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  // dayOfWeek → list of (exerciseId, targetSets, targetReps, targetWeight, restSec)
  final Map<int, List<_DayExercise>> _schedule = {
    1: [],
    2: [],
    3: [],
    4: [],
    5: [],
    6: [],
    0: [],
  };

  int _selectedDay = DateTime.now().weekday % 7;

  /// 练法：sets（组次）/ timed（跟练，按秒连播）
  String _mode = PlanRepositoryDefaults.mode;
  bool get _timed => _mode == PlanRepositoryDefaults.timed;

  /// 跟练计划的循环轮数：一天把整段动作做几轮
  int _rounds = 1;
  bool _isEditing = false;
  int? _editingPlanId;
  final Map<int, String> _exerciseNameCache = {};
  bool _namesLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = GoRouterState.of(context).extra;
    if (args is PlanEntity && !_isEditing) {
      _isEditing = true;
      _editingPlanId = args.id;
      _mode = args.mode;
      _rounds = args.rounds;
      _nameCtrl.text = args.name;
      _noteCtrl.text = args.note ?? '';
      for (final day in args.days) {
        _schedule[day.dayOfWeek]?.add(_DayExercise(
          exerciseId: day.exerciseId,
          targetSets: day.targetSets,
          targetReps: day.targetReps,
          targetWeightKg: day.targetWeightKg,
          targetDurationSec: day.targetDurationSec,
          restSec: day.restSec,
        ));
      }
    }
    if (!_namesLoaded) {
      _namesLoaded = true;
      ref.read(exerciseRepoProvider).getAll().then((exercises) {
        if (!mounted) return;
        setState(() {
          for (final e in exercises) {
            _exerciseNameCache[e.id] = e.name;
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final todayActions = _schedule[_selectedDay] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '编辑计划' : '新建计划'),
        actions: [
          TextButton(
            onPressed: () => _save(),
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // ── 基本信息 ──
          _groupCard(
            theme,
            icon: Icons.edit_note,
            color: _brand,
            title: '基本信息',
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: '计划名称',
                  hintText: '例如: 三分化训练',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: '备注（可选）',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              // 练法：决定了"每个动作记什么"和"训练页怎么推进"
              Row(
                children: [
                  const Text('练法', style: TextStyle(fontSize: 12.5)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'sets',
                          label: Text('组次', style: TextStyle(fontSize: 12)),
                        ),
                        ButtonSegment(
                          value: 'timed',
                          label: Text('跟练', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                      selected: {_mode},
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle: WidgetStateProperty.all(
                            const TextStyle(fontSize: 12)),
                      ),
                      onSelectionChanged: (v) async {
                        final next = v.first;
                        if (next == _mode) return;
                        // 切换是**有损**的：4 组 × 12 次 会被换算成 40 秒，
                        // 切回来不会变回原值，所以必须先问一句
                        final hasItems =
                            _schedule.values.any((l) => l.isNotEmpty);
                        if (hasItems) {
                          final ok = await _confirmModeSwitch(next);
                          if (ok != true || !mounted) return;
                        }
                        setState(() {
                        _mode = next;
                        // 切换练法时把已排的动作换算过来：跟练只保留时长，
                        // 组次反过来给一个默认 3×12，避免出现"0 组 0 秒"
                        for (final list in _schedule.values) {
                          for (var i = 0; i < list.length; i++) {
                            final de = list[i];
                            list[i] = _timed
                                ? _DayExercise(
                                    exerciseId: de.exerciseId,
                                    targetSets: 1,
                                    targetDurationSec:
                                        de.targetDurationSec ?? 40,
                                    restSec: 0,
                                  )
                                : _DayExercise(
                                    exerciseId: de.exerciseId,
                                    targetSets: de.targetSets <= 1
                                        ? 3
                                        : de.targetSets,
                                    targetReps: de.targetReps ?? 12,
                                    targetWeightKg: de.targetWeightKg,
                                    restSec: de.restSec == 0 ? 90 : de.restSec,
                                  );
                          }
                        }
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _timed
                    ? '每个动作只记时长，练完自动进下一个，不用点'
                    : '按组数 × 次数 / 重量记录，一组一停',
                style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
              ),
              if (_timed) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.repeat, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('整段动作做 $_rounds 轮',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                            const Text(
                              '一天把当天动作走完算一轮',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textTertiary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _rounds > 1
                            ? () => setState(() => _rounds--)
                            : null,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                      ),
                      Text('$_rounds',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      IconButton(
                        onPressed: _rounds < 10
                            ? () => setState(() => _rounds++)
                            : null,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          // ── 排期 ──
          _groupCard(
            theme,
            icon: Icons.calendar_month,
            color: _blue,
            title: '排期',
            children: [
              Row(
                children: [
                  for (final entry in PlanDayEntity.dayLabels.asMap().entries)
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final isSelected = entry.key == _selectedDay;
                          final count = (_schedule[entry.key] ?? []).length;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedDay = entry.key),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _brand.withAlpha(26)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected ? _brand : AppColors.border,
                                  width: isSelected ? 1.4 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    entry.value,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isSelected
                                          ? _brand
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: count > 0
                                          ? AppColors.textPrimary
                                          : AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (todayActions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Center(
                    child: Text(
                      '${PlanDayEntity.dayLabels[_selectedDay]}还没有动作，点击下方添加',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.textTertiary),
                    ),
                  ),
                )
              else
                ...todayActions.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final de = entry.value;
                  final label = _exerciseNameCache[de.exerciseId] ??
                      '动作 #${de.exerciseId}';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: _brand,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(label,
                              style: theme.textTheme.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        Text(
                            _timed
                                ? '${de.targetDurationSec ?? 0} 秒'
                                : '× ${de.targetSets} 组',
                            style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textTertiary, fontSize: 12)),
                        const SizedBox(width: 2),
                        IconButton(
                          icon: const Icon(Icons.tune, size: AppIcon.sm),
                          visualDensity: VisualDensity.compact,
                          tooltip: '调整组数',
                          onPressed: () => _editDayExercise(context, de, idx),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: AppIcon.sm),
                          visualDensity: VisualDensity.compact,
                          tooltip: '移除',
                          onPressed: () {
                            setState(
                                () => _schedule[_selectedDay]?.removeAt(idx));
                          },
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showExercisePicker(context),
                  icon: const Icon(Icons.add, size: AppIcon.sm),
                  label: Text('给${PlanDayEntity.dayLabels[_selectedDay]}添加动作'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryText,
                    side: BorderSide(color: _brand.withAlpha(80)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: AppColors.onPrimary,
              ),
              onPressed: () => _save(),
              child: Text(
                _isEditing ? '保存修改' : '创建计划',
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard(
    ThemeData theme, {
    required IconData icon,
    required Color color,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withAlpha(32),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: AppIcon.sm, color: color),
                ),
                const SizedBox(width: 10),
                Text(title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }

  void _showExercisePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ExercisePickerSheet(
        onSelect: (exercise) {
          setState(() {
            _schedule[_selectedDay]?.add(_DayExercise(
              exerciseId: exercise.id,
              targetSets: _timed ? 1 : 3,
              targetDurationSec: _timed ? 40 : null,
              restSec: _timed ? 0 : 90,
            ));
          });
          Navigator.pop(ctx);
        },
      ),
    );
  }

  void _editDayExercise(BuildContext context, _DayExercise de, int index) {
    int sets = de.targetSets;
    final repsCtrl =
        TextEditingController(text: de.targetReps?.toString() ?? '');
    final weightCtrl =
        TextEditingController(text: de.targetWeightKg?.toString() ?? '');
    final durationCtrl =
        TextEditingController(text: de.targetDurationSec?.toString() ?? '');
    int rest = de.restSec;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(_timed ? '这个动作练多久' : '编辑训练参数'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _timed
                  ? [
                      TextField(
                        controller: durationCtrl,
                        keyboardType: TextInputType.number,
                        autofocus: true,
                        decoration: const InputDecoration(
                            labelText: '时长（秒）', isDense: true),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final sec in [20, 30, 45, 60, 90])
                            ActionChip(
                              label: Text('$sec 秒',
                                  style: const TextStyle(fontSize: 12)),
                              onPressed: () => setDialogState(
                                  () => durationCtrl.text = '$sec'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('动作间停顿：'),
                          IconButton(
                            onPressed: rest > 0
                                ? () => setDialogState(
                                    () => rest = rest >= 15 ? rest - 15 : 0)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(rest == 0 ? '不停' : '$rest 秒'),
                          IconButton(
                            onPressed: rest < 60
                                ? () => setDialogState(() => rest += 15)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      const Text(
                        '0 秒 = 练完这个动作自动开始下一个',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textTertiary),
                      ),
                    ]
                  : [
                      Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('目标组数：'),
                    IconButton(
                      onPressed:
                          sets > 1 ? () => setDialogState(() => sets--) : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$sets',
                        style: Theme.of(context).textTheme.headlineSmall),
                    IconButton(
                      onPressed:
                          sets < 10 ? () => setDialogState(() => sets++) : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: repsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: '目标次数（可选）', isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: weightCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: '目标重量 kg（可选）', isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: durationCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: '目标时长 秒（可选）', isDense: true),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('组间休息：'),
                    IconButton(
                      onPressed: rest > 15
                          ? () => setDialogState(() => rest -= 15)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('${rest}s'),
                    IconButton(
                      onPressed: rest < 300
                          ? () => setDialogState(() => rest += 15)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            FilledButton(
              onPressed: () {
                setState(() {
                  _schedule[_selectedDay]?[index] = _DayExercise(
                    exerciseId: de.exerciseId,
                    targetSets: sets,
                    targetReps: int.tryParse(repsCtrl.text),
                    targetWeightKg: double.tryParse(weightCtrl.text),
                    targetDurationSec: int.tryParse(durationCtrl.text),
                    restSec: rest,
                  );
                });
                Navigator.pop(ctx);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  /// 切换练法的二次确认：说清"会怎么改写"
  Future<bool?> _confirmModeSwitch(String next) {
    final toTimed = next == PlanRepositoryDefaults.timed;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('切换练法'),
        content: Text(
          toTimed
              ? '已排的动作会改写成「1 组 + 40 秒 + 不停顿」，'
                  '原来的组数/次数/重量不会保留。确定切到跟练？'
              : '已排的动作会改写成「3 组 × 12 次 + 组间 90 秒」，'
                  '原来的时长不会保留。确定切回组次？',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('先不改')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('切换')),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入计划名称')),
      );
      return;
    }

    final repo = ref.read(planRepoProvider);

    // 兜底：跟练计划不允许出现"3 组 12 次"或空时长
    if (_timed) {
      for (final list in _schedule.values) {
        for (var i = 0; i < list.length; i++) {
          final de = list[i];
          list[i] = _DayExercise(
            exerciseId: de.exerciseId,
            targetSets: 1,
            targetDurationSec: de.targetDurationSec ?? 40,
            restSec: de.restSec,
          );
        }
      }
    }

    try {
      if (_isEditing && _editingPlanId != null) {
        await repo.updateName(_editingPlanId!, name,
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            mode: _mode,
            rounds: _timed ? _rounds : 1);

        final days = <PlanDayInput>[];
        for (final entry in _schedule.entries) {
          for (final de in entry.value) {
            days.add(PlanDayInput(
              dayOfWeek: entry.key,
              exerciseId: de.exerciseId,
              sortOrder: days.where((d) => d.dayOfWeek == entry.key).length,
              targetSets: de.targetSets,
              targetReps: de.targetReps,
              targetWeightKg: de.targetWeightKg,
              targetDurationSec: de.targetDurationSec,
              restSec: de.restSec,
            ));
          }
        }
        await repo.saveDays(_editingPlanId!, days);
      } else {
        final plan = await repo.create(name,
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            mode: _mode,
            rounds: _timed ? _rounds : 1);

        final days = <PlanDayInput>[];
        for (final entry in _schedule.entries) {
          for (int i = 0; i < entry.value.length; i++) {
            final de = entry.value[i];
            days.add(PlanDayInput(
              dayOfWeek: entry.key,
              exerciseId: de.exerciseId,
              sortOrder: i,
              targetSets: de.targetSets,
              targetReps: de.targetReps,
              targetWeightKg: de.targetWeightKg,
              targetDurationSec: de.targetDurationSec,
              restSec: de.restSec,
            ));
          }
        }
        await repo.saveDays(plan.id, days);
      }

      if (mounted) {
        invalidatePlanViews(ref.invalidate);
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }
}

class _DayExercise {
  final int exerciseId;
  final int targetSets;
  final int? targetReps;
  final double? targetWeightKg;
  final int? targetDurationSec;
  final int restSec;

  const _DayExercise({
    required this.exerciseId,
    this.targetSets = 3,
    this.targetReps,
    this.targetWeightKg,
    this.targetDurationSec,
    this.restSec = 90,
  });
}

class _ExercisePickerSheet extends ConsumerWidget {
  final void Function(ExerciseEntity) onSelect;
  const _ExercisePickerSheet({required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(exerciseRepoProvider);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      builder: (context, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('选择动作', style: theme.textTheme.titleMedium),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<ExerciseEntity>>(
              future: repo.getAll(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const AppLoading();
                }
                return ListView.builder(
                  controller: scrollCtrl,
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, index) {
                    final ex = snapshot.data![index];
                    final catColor = AppTheme.categoryColors[ex.category] ??
                        AppColors.textTertiary;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: catColor.withAlpha(40),
                        child: Icon(
                          AppTheme.categoryIcons[ex.category] ??
                              Icons.fitness_center,
                          color: catColor,
                          size: 20,
                        ),
                      ),
                      title: Text(ex.name),
                      subtitle: Text(
                        AppTheme.categoryLabels[ex.category] ?? ex.category,
                        style: theme.textTheme.bodySmall,
                      ),
                      onTap: () => onSelect(ex),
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
}
