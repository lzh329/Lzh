import 'package:flutter/material.dart';

import 'active_workout_style.dart';

import 'package:fittrack/core/theme/app_colors.dart';

/// 训练执行页中部主区大卡片（Keep「训练中」风格）。
///
/// 纯展示组件：动作名 / 目标 / 当前组状态大字 / 休息倒计时大字。
/// 所有数值、状态文案与回调都由页面计算后传入，卡片内不含业务逻辑。
class ActiveWorkoutActionCard extends StatelessWidget {
  /// 动作名称
  final String exerciseName;

  /// 目标文案，例如 `3 组 × 15 次`
  final String targetText;

  /// 状态文案，例如 `第 2 组 / 共 3 组`、`休息中`、`训练中`、`本动作已完成`
  final String statusText;

  /// 是否处于休息倒计时
  final bool isResting;

  /// 是否处于训练倒计时（自动模式）
  final bool isTraining;

  /// 当前动作所有组是否已完成
  final bool isLastSet;

  /// 是否为计时类动作（有氧 / 拉伸）
  final bool isTimed;

  /// 目标次数（可能为 null）
  final int? targetReps;

  /// 大字区域待展示的秒数（休息剩余 / 训练剩余 / 动作目标时长）
  final int displaySeconds;

  /// 本次休息总时长（用于休息态环形进度）
  final int restTotalSec;

  /// 点击「跳过休息」
  final VoidCallback onSkipRest;

  /// 点击「看示范」；为 null 时不显示（没有标准内容的动作）
  final VoidCallback? onShowDemo;

  /// 铺在整张卡片背后的动图（动作示范）
  ///
  /// 由页面传进来而不是卡片自己 watch：卡片保持纯展示，测试不必套 ProviderScope；
  /// 没有示范时传 null，卡片外观与以前完全一致。
  final Widget? backdrop;

  const ActiveWorkoutActionCard({
    super.key,
    required this.exerciseName,
    required this.targetText,
    required this.statusText,
    required this.isResting,
    required this.isTraining,
    required this.isLastSet,
    required this.isTimed,
    required this.targetReps,
    required this.displaySeconds,
    this.restTotalSec = 0,
    required this.onSkipRest,
    this.onShowDemo,
    this.backdrop,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: ActiveWorkoutStyle.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      // 动图要铺满整张卡片，必须裁掉圆角外溢出的部分
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(ActiveWorkoutStyle.cardRadius),
        ),
        side: BorderSide(color: ActiveWorkoutStyle.border),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (backdrop != null) Positioned.fill(child: backdrop!),
          if (backdrop != null)
            // 只在顶部盖一层很轻的白色渐变：动作名压在图的人头上时还要读得清，
            // 中下部的倒计时区域保持通透（遮罩盖满会把动图洗没）
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, 0.42],
                      colors: [Color(0xCCFFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    exerciseName,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: ActiveWorkoutStyle.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    targetText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: ActiveWorkoutStyle.textSecondary,
                    ),
                  ),
                  if (onShowDemo != null) ...[
                    const SizedBox(height: 2),
                    TextButton.icon(
                      onPressed: onShowDemo,
                      icon: const Icon(Icons.play_circle_outline, size: 15),
                      label: const Text('看示范'),
                      style: TextButton.styleFrom(
                        foregroundColor: ActiveWorkoutStyle.textSecondary,
                        textStyle: const TextStyle(fontSize: 12),
                        minimumSize: const Size(0, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    statusText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isResting
                          ? ActiveWorkoutStyle.orange
                          : ActiveWorkoutStyle.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildMainValue(),
                  if (isResting) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onSkipRest,
                      style: TextButton.styleFrom(
                        foregroundColor: ActiveWorkoutStyle.textSecondary,
                        textStyle: const TextStyle(fontSize: 13),
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('跳过休息'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 大字区域：休息（环形 + 跳动数字）/ 计时倒计时 / 目标次数 / 已完成
  Widget _buildMainValue() {
    if (isLastSet && !isResting && !isTraining) {
      return const Icon(
        Icons.check_circle_outline,
        size: 56,
        color: ActiveWorkoutStyle.green,
      );
    }

    // 休息态：环形进度 + 数字弹性跳动（不用纯数字计时器）
    if (isResting) {
      final total = restTotalSec > 0 ? restTotalSec : 1;
      final value = (displaySeconds / total).clamp(0.0, 1.0);
      return SizedBox(
        width: 186,
        height: 186,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 186,
              height: 186,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                builder: (_, v, __) => CircularProgressIndicator(
                  value: v,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.surfaceMuted,
                  color: ActiveWorkoutStyle.green,
                ),
              ),
            ),
            // 数字每次变化都从 1.16 弹回 1.0
            TweenAnimationBuilder<double>(
              key: ValueKey<int>(displaySeconds),
              tween: Tween(begin: 1.16, end: 1.0),
              duration: const Duration(milliseconds: 340),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Text(
                '$displaySeconds',
                style: const TextStyle(
                  fontSize: 62,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  color: ActiveWorkoutStyle.orange,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final String value;
    final Color color;
    if (isTimed) {
      value = _formatClock(displaySeconds);
      color = ActiveWorkoutStyle.green;
    } else {
      value = '×${targetReps ?? '—'}';
      color = ActiveWorkoutStyle.textPrimary;
    }

    return Text(
      value,
      style: TextStyle(
        fontSize: isTimed ? 60 : 56,
        fontWeight: FontWeight.w700,
        height: 1.05,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  /// 秒 -> mm:ss（负数按 0 处理）
  String _formatClock(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
