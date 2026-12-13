import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_icon.dart';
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
  /// 已收起的档位（默认全展开：用户来这里就是要点自己的模板）
  final Set<String> _collapsed = {};

  /// 一档超过这个数就先只渲染这么多 —— 模板攒到几十个时，一次性 build
  /// 全部卡片会明显卡顿（每张卡都带封面图/胶囊），先给 10 张，想看再展开。
  static const _pageSize = 10;
  final Set<String> _expandedGroups = {};

  @override
  Widget build(BuildContext context) {
    final list = widget.templates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TemplateSectionHeader(
          title: '我的模板',
          trailing: list.isEmpty ? null : '${list.length} 个',
          // 整体不再提供"收起全部"：收起/展开下沉到每个难度档，
          // 想只看中阶就收掉入门和高阶，比一刀切全收更好用
          trailingAction: list.isNotEmpty
              ? IconButton(
                  onPressed: widget.onCreate,
                  tooltip: '新建模板',
                  iconSize: 20,
                  visualDensity: VisualDensity.compact,
                  color: AppColors.primary,
                  icon: const Icon(Icons.add),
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
          ..._buildGroups(list),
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
      out.add(_group(
        difficulty: entry.key,
        list: entry.value,
      ));
    }
    if (others.isNotEmpty) {
      out.add(_group(difficulty: '其他', list: others));
    }
    return out;
  }

  /// 一档 = 可点收起的小标题 + （展开时的）卡片
  Widget _group({
    required String difficulty,
    required List<WorkoutTemplateEntity> list,
  }) {
    final collapsed = _collapsed.contains(difficulty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GroupHeader(
          difficulty: difficulty,
          count: list.length,
          expanded: !collapsed,
          onToggle: () => setState(() {
            if (collapsed) {
              _collapsed.remove(difficulty);
            } else {
              _collapsed.add(difficulty);
            }
          }),
        ),
        if (!collapsed) ...[
          ...(_expandedGroups.contains(difficulty)
                  ? list
                  : list.take(_pageSize))
              .map(_card),
          if (!_expandedGroups.contains(difficulty) && list.length > _pageSize)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Center(
                child: TextButton(
                  onPressed: () =>
                      setState(() => _expandedGroups.add(difficulty)),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.textSecondary,
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  child: Text('还有 ${list.length - _pageSize} 个，展开全部'),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _card(WorkoutTemplateEntity t) => TemplateCard(
        template: t,
        starting: widget.starting,
        coverHeight: 120,
        onStart: () => widget.onStart(t),
        onEdit: () => widget.onEdit(t),
      );
}

/// 一个难度档的小标题：色点 + 档位名 + 数量
class _GroupHeader extends StatelessWidget {
  final String difficulty;
  final int count;
  final bool expanded;
  final VoidCallback onToggle;

  const _GroupHeader({
    required this.difficulty,
    required this.count,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final color = difficultyColor(difficulty);
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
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
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count 个',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textTertiary),
            ),
            const Spacer(),
            Icon(
              expanded ? Icons.expand_less : Icons.expand_more,
              size: AppIcon.sm,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
