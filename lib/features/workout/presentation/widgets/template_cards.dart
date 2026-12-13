import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/theme/app_spacing.dart';
import 'package:fittrack/core/theme/app_typography.dart';
import 'package:fittrack/features/workout/domain/entities/workout_template_entity.dart';

import 'template_palette.dart';

/// 模板卡的配色 —— 由「类型（力量/有氧）× 难度（入门/中阶/高阶）」决定。
///
/// 为什么不再用模板自带的 `accentKey`：accentKey 是种子随机派的（green/orange/
/// red…），和难度、类型毫无关系，用户看不出"这张卡是入门还是有氧"。
/// 改成类型×难度驱动后：
/// - 力量走暖色系，有氧走冷色系 → 色相一眼分清类型
/// - 难度越大颜色越深 → 强度一眼看清难度
/// 按钮复用同一个主色（accent），做到"背景和按钮同色"。

/// 类型 × 难度 → 主色（用于「开始训练」按钮、类型角标等）
Color templateAccent(WorkoutTemplateEntity t) => templatePalette(t).$1;

/// 类型 × 难度 → 封面渐变双色（深色收尾，保证白字可读）
List<Color> templateGradient(WorkoutTemplateEntity t) => templatePalette(t).$2;

/// 返回 (主色, 渐变)
(Color, List<Color>) templatePalette(WorkoutTemplateEntity t) {
  // 色相只有两个，且都取自品牌色板 —— 力量走 primary 橙系，有氧走 info 蓝系。
  // 难度只控制**明度**（入门浅 → 高阶深），不换色相。
  //
  // 旧实现用了 6 组 Material 700 原色（青绿 #00897B / 蓝 #0277BD / 紫 #5E35B1
  // / 橙 #EF6C00 / 深橙 #E64A19 / 红 #D32F2F），渐变还跨色相跳变（#4DD0E1 →
  // #00838F 是两种色）。在一屏暖白 + 单一橙的基底上，那是视觉断裂而不只是"丰富"。
  //
  // 设计意图（类型分色相、难度分明度）被 test/template_filter_fix_test.dart
  // 锁定，所以这里必须保持"同类型不同难度不同色、不同类同难度不同色"。
  if (t.isCardio) {
    switch (t.difficulty) {
      case '入门':
        return (
          TemplatePalette.cardioEntry,
          const [
            TemplatePalette.cardioEntryLight,
            TemplatePalette.cardioEntry,
          ]
        );
      case '中阶':
        return (
          TemplatePalette.cardioMid,
          const [TemplatePalette.cardioMidLight, TemplatePalette.cardioMid]
        );
      default:
        return (
          TemplatePalette.cardioAdvanced,
          const [TemplatePalette.cardioEntry, TemplatePalette.cardioAdvanced]
        );
    }
  }
  switch (t.difficulty) {
    case '入门':
      return (
        TemplatePalette.strengthEntry,
        const [TemplatePalette.strengthEntryLight, TemplatePalette.strengthEntry]
      );
    case '中阶':
      return (
        TemplatePalette.strengthMid,
        const [TemplatePalette.strengthEntry, TemplatePalette.strengthMidLight]
      );
    default:
      return (
        TemplatePalette.strengthAdvanced,
        const [
          TemplatePalette.strengthMidLight,
          TemplatePalette.strengthAdvancedEnd
        ]
      );
  }
}

/// 难度标签色：越难越红，和类型无关（只用来给分组标题点个色）
Color difficultyColor(String difficulty) {
  switch (difficulty) {
    case '入门':
      return TemplatePalette.difficultyEntry;
    case '中阶':
      return TemplatePalette.difficultyMid;
    case '高阶':
      return TemplatePalette.difficultyAdvanced;
    default:
      return AppColors.textTertiary;
  }
}

/// 训练模板相关的展示型组件：区段标题 / 封面卡 / 空态 / 提示。
class TemplateSectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final Widget? trailingAction;

  const TemplateSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            title,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const Spacer(),
        // 数量与动作按钮**可以同时出现**：原来二选一，导致"模板 ≤2 个"时
        // 只剩「新建」、展开/收起按钮整个消失（用户报的第 1 条）
        if (trailing != null)
          Padding(
            padding: EdgeInsets.only(right: trailingAction == null ? 2 : 6),
            child: Text(
              trailing!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.textTertiary, fontSize: 12),
            ),
          ),
        if (trailingAction != null) trailingAction!,
      ],
    );
  }
}

class TemplateCard extends StatelessWidget {
  final WorkoutTemplateEntity template;
  final bool starting;
  final double coverHeight;
  final VoidCallback onStart;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TemplateCard({
    super.key,
    required this.template,
    required this.starting,
    required this.coverHeight,
    required this.onStart,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: starting ? null : onStart,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TemplateCover(
              template: template,
              height: coverHeight,
              compact: coverHeight < 120,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
            // 信息行：左「时长 + 动作数」，右「开始」窄按钮。
            // 标题与类型角标已经上移到封面，这里不再重复 ——
            // 旧版是「类型角标 + 标题 + 废弃的 focus 字段 + 整宽按钮」四层堆叠，
            // 卡片高 214px，首屏只能露 1 张半。
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${template.minutes} 分钟',
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${template.items.length} 个动作'
                          '${template.rounds > 1 ? ' · ${template.rounds} 轮' : ''}',
                          style: AppText.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: 104,
                    height: AppSpacing.minTapTarget,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        // 按钮统一品牌主色 + 深字。
                        // 旧实现跟着封面 accent 走、配白字：#EF6C00 上白字 3.1:1、
                        // #00897B 上 3.4:1，都不达标；也让"全站只有一种主 CTA"失效。
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        disabledBackgroundColor: AppColors.surfaceMuted,
                        disabledForegroundColor: AppColors.textTertiary,
                        elevation: 0,
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.rMd,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: starting ? null : onStart,
                      child: const Text('开始'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TemplateCover extends StatelessWidget {
  final WorkoutTemplateEntity template;
  final double height;
  final bool compact;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TemplateCover({
    super.key,
    required this.template,
    required this.height,
    required this.compact,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = templateGradient(template);
    final icon =
        template.isCardio ? Icons.directions_run : Icons.fitness_center;
    final iconSize = compact ? 32.0 : 46.0;

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 渐变底
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
            ),
          ),
          // 底部压暗：封面文字是纯白，必须保证任何难度下都 ≥4.5:1。
          // 旧实现只靠"渐变收深色"，入门档底部是 #FFB74D / #4DD0E1，
          // 白字只有 1.8~2.1:1 —— 训练名基本糊在封面里。
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withAlpha(92),
                  Colors.black.withAlpha(0),
                ],
                stops: const [0, 0.62],
              ),
            ),
          ),
          // 装饰圆：制造层次，避免纯色块
          Positioned(
            right: -18,
            top: -26,
            child: DecorCircle(size: compact ? 74 : 104),
          ),
          Positioned(
            left: -14,
            bottom: -30,
            child: DecorCircle(size: compact ? 58 : 84),
          ),
          Positioned(
            right: compact ? 42 : 68,
            bottom: compact ? 10 : 18,
            child: DecorCircle(size: compact ? 24 : 34),
          ),
          // 中央动作图标
          //
          // 上移而不是垂直居中：底部要留给模板名（17px + 12px 两行），
          // 居中会让图标压到标题上。
          Align(
            alignment: const Alignment(0, -0.42),
            child: Icon(
              icon,
              size: iconSize,
              color: Colors.white.withAlpha(200),
            ),
          ),
          // 左上：难度
          Positioned(
            left: AppSpacing.xs,
            top: AppSpacing.xs,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs, vertical: 3),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadius.rXs,
              ),
              child: Text(
                template.difficulty,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          // 右上：编辑按钮（我的模板）/ 删除按钮（推荐模板），否则显示时长
          //
          // 热区 44 × 44，但视觉圆仍是 32 —— 用外层 SizedBox 撑开热区，
          // 避免为了达标把小圆放大到占封面 1/3。
          if (onEdit != null || onDelete != null)
            Positioned(
              right: 2,
              top: 2,
              child: SizedBox(
                width: AppSpacing.minTapTarget,
                height: AppSpacing.minTapTarget,
                child: Center(
                  child: Material(
                    color: Colors.black.withAlpha(46),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onEdit ?? onDelete,
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          onEdit != null
                              ? Icons.edit_note
                              : Icons.delete_outline,
                          size: AppIcon.sm,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // 左下：模板名 + 一行摘要（信息上封面 —— 卡片因此矮 30px，
          // 首屏能多露一张；封面上有底部压暗层保证白字可读）
          Positioned(
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            bottom: AppSpacing.sm,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${template.items.length} 个动作 · ${template.typeLabel} · ${template.difficulty}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withAlpha(220),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DecorCircle extends StatelessWidget {
  final double size;

  const DecorCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withAlpha(18),
      ),
    );
  }
}

class EmptyMineCard extends StatelessWidget {
  final VoidCallback onCreate;

  const EmptyMineCard({super.key, required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onCreate,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bookmark_add_outlined,
                    size: AppIcon.md, color: AppColors.textTertiary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '创建你的第一个组合',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '把常做的动作存成模板，一键开练',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 32,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: onCreate,
                  child: const Text('新建'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TemplateHintCard extends StatelessWidget {
  final String text;

  const TemplateHintCard({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
        child: Center(
          child: Text(
            text,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: AppColors.textTertiary, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
