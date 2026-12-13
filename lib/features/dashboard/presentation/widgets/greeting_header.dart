import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/theme/app_spacing.dart';
import 'package:fittrack/core/theme/app_typography.dart';

/// 首页问候区 —— 角色小头像 + 时间段问候 + 日期 + 连续打卡徽章（非卡片，直接排版）
class GreetingHeader extends StatelessWidget {
  final int streakDays;

  /// 当前角色立绘（传入后显示圆形头像；路径只来自注册表）
  final String? avatarAsset;

  /// 当前**角色名**（如「糯糯」）。**不带形态名** ——
  /// 「晚上好，糯糯（蓝发版）」在中文里读不通，还会把问候语挤成两行（C19）。
  final String? characterName;

  /// 用户自定义昵称（null / 空串 = 没设 → 回落角色名）
  final String? nickname;

  /// 距升级提示（如"距升级 12.0 斤"）
  final String? upgradeHint;

  const GreetingHeader({
    super.key,
    this.streakDays = 0,
    this.avatarAsset,
    this.characterName,
    this.nickname,
    this.upgradeHint,
  });

  static const _brand = AppColors.primary;

  static const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];

  /// 拼「问候语，称呼」；称呼为空时只返回问候语（不留空尾）
  static String greetingWithName(String greeting, String? name) {
    final n = name?.trim();
    if (n == null || n.isEmpty || n == 'null') return greeting;
    return '$greeting，$n';
  }

  static String greetingOf(DateTime now) {
    final h = now.hour;
    if (h < 6) return '夜深了';
    if (h < 11) return '早上好';
    if (h < 14) return '中午好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateLabel =
        '${now.month}月${now.day}日 · 周${_weekdays[now.weekday - 1]}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (avatarAsset != null) ...[
          Container(
            // 46 → 36：问候区整体从 64px 压到 48px，首屏把这 16px 让给记录行
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: _brand.withAlpha(90), width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              avatarAsset!,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // 称呼优先级：昵称 → 角色名 → 什么都不加。
                // 三处都可能为空，所以拼之前必须过滤空串，
                // 否则会出现「下午好，」这种空尾（或更糟的「下午好，null」）。
                greetingWithName(greetingOf(now), nickname ?? characterName),
                style: AppText.subtitle,
                // 带上角色名（「晚上好，糯糯」）一般一行够；昵称很长时放宽到
                // 2 行：截断成"你好呀，小…"比换行更伤
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                // 日期行只放日期：原来「11月30日 · 周一 · 再打卡 8 天解锁下一个
                // 样子」太长，末尾的"子"掉到第二行，看起来像没显示完。
                dateLabel,
                style: AppText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (upgradeHint != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  upgradeHint!,
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (streakDays > 0)
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.rPill,
              border: Border.all(color: _brand.withAlpha(110), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_fire_department,
                    size: AppIcon.sm, color: _brand),
                const SizedBox(width: AppSpacing.xxs),
                Text(
                  '连续 $streakDays 天',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
