import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/workout/domain/entities/workout_template_entity.dart';
import 'package:fittrack/features/workout/domain/template_filter.dart';
import 'template_cards.dart';

/// 「我的模板」区：默认展开，超过 2 个可收起。
class MyTemplatesSection extends StatefulWidget {
  final List<WorkoutTemplateEntity> templates;
  final bool starting;
  final ValueChanged<WorkoutTemplateEntity> onStart;
  final VoidCallback onCreate;
  final ValueChanged<WorkoutTemplateEntity> onEdit;

  const MyTemplatesSection({
    super.key,
    required this.templates,
    required this.starting,
    required this.onStart,
    required this.onCreate,
    required this.onEdit,
  });

  @override
  State<MyTemplatesSection> createState() => MyTemplatesSectionState();
}

class MyTemplatesSectionState extends State<MyTemplatesSection> {
  // 需求 #1：我的模板默认展开（用户来这里就是要点自己的模板）
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final list = widget.templates;
    // 收起 = **全部收掉**（用户语义预期）。原来收起显示前 2 个，
    // 用户看到"收起后还剩两张"，以为没收干净。
    final visible = _expanded ? list : const <WorkoutTemplateEntity>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TemplateSectionHeader(
          title: '我的模板',
          trailing: list.isEmpty ? null : '${list.length} 个',
          // 只要列表非空就给展开/收起 —— 原来 >2 才有，模板少时按钮直接消失
          trailingAction: list.isNotEmpty
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _expanded = !_expanded),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(64, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: AppColors.primaryText,
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: Text(_expanded ? '收起' : '展开'),
                    ),
                    IconButton(
                      onPressed: widget.onCreate,
                      tooltip: '新建模板',
                      iconSize: 20,
                      visualDensity: VisualDensity.compact,
                      color: AppColors.primary,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                )
              : TextButton.icon(
                  onPressed: widget.onCreate,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('新建'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: AppColors.primaryText,
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          EmptyMineCard(onCreate: widget.onCreate)
        else
          // 按难度分档摆放：模板一多，平铺 list 看起来就是一堆一样的卡片，
          // 找"上周那个入门热身"全靠翻。分档后每档一个小标题，空档不出现。
          ..._buildGroups(visible),
      ],
    );
  }

  /// 按固定四档顺序分组渲染；不在四档里的历史值统一落到「其他」
  List<Widget> _buildGroups(List<WorkoutTemplateEntity> list) {
    final groups = <String, List<WorkoutTemplateEntity>>{
      for (final d in kDifficultyOrder) d: <WorkoutTemplateEntity>[],
    };
    final others = <WorkoutTemplateEntity>[];
    for (final t in list) {
      final bucket = groups[t.difficulty];
      if (bucket == null) {
        others.add(t);
      } else {
        bucket.add(t);
      }
    }

    final out = <Widget>[];
    for (final entry in groups.entries) {
      if (entry.value.isEmpty) continue;
      out.add(_GroupHeader(difficulty: entry.key, count: entry.value.length));
      out.addAll(entry.value.map(_card));
    }
    if (others.isNotEmpty) {
      out.add(_GroupHeader(difficulty: '其他', count: others.length));
      out.addAll(others.map(_card));
    }
    return out;
  }

  Widget _card(WorkoutTemplateEntity t) => TemplateCard(
        template: t,
        starting: widget.starting,
        coverHeight: 92,
        onStart: () => widget.onStart(t),
        onEdit: () => widget.onEdit(t),
      );
}

/// 一个难度档的小标题：色点 + 档位名 + 数量
class _GroupHeader extends StatelessWidget {
  final String difficulty;
  final int count;

  const _GroupHeader({required this.difficulty, required this.count});

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(difficulty);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            difficulty,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count 个',
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}
