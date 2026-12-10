import 'package:flutter/material.dart';

import 'active_workout_style.dart';

import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/exercise/presentation/widgets/exercise_move_demo.dart';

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

  /// 动作演示资源目录（null = 这个动作没有配图，不显示演示位）
  final String? demoAsset;

  /// 点演示缩略图（页面负责放大展示，并顺手暂停计时）
  final VoidCallback? onOpenDemo;

  /// 点击「跳过休息」
  final VoidCallback onSkipRest;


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
    this.demoAsset,
    this.onOpenDemo,
    required this.onSkipRest,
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
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (demoAsset != null)
                    _buildDemoHeader()
                  else ...[
                    _buildNameText(TextAlign.center),
                    const SizedBox(height: 8),
                    _buildTargetText(TextAlign.center),
                  ],
                  const SizedBox(height: 18),
                  // 休息时标题已经是「休息中」，这里不再重复；
                  // 但「休息已暂停」这类提示要留着（否则用户不知道能继续）
                  if (!isResting || statusText.contains('暂停'))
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

  /// 顶部"动作条"：左边演示缩略，右边动作名与目标（左对齐）
  ///
  /// 为什么要分区而不是浮一张图在角落：
  /// 1. 倒计时是训练中唯一要读的信息，动图浮在旁边会抢注意力；
  /// 2. 浮层在窄屏上会压到居中排版的动作名；
  /// 3. 休息态（大圆环 + 跳动数字）本来就够热闹，再加一张动图就乱了。
  /// 分区之后两者物理上不重叠，"冲突"从布局层面消失。
  Widget _buildDemoHeader() {
    // 训练中（倒计时在跑）缩小并降透明度，把注意力让给数字
    final compact = isTraining && !isResting;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onOpenDemo,
          behavior: HitTestBehavior.opaque,
          child: Opacity(
            opacity: compact ? 0.85 : 1,
            child: ExerciseMoveDemo(
              assetDir: demoAsset!,
              size: compact ? 48 : 64,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNameText(TextAlign.start),
              const SizedBox(height: 4),
              _buildTargetText(TextAlign.start),
            ],
          ),
        ),
      ],
    );
  }

  /// 休息态标题让位给"休息中"，动作名改成小字预告
  ///
  /// 原因：completeCurrentSet 会先把 currentSlotIndex 推进到下一个动作，
  /// 再 _startRest()。于是休息页拿到的是"下一个动作"，看起来像"没休息就开练"。
  /// 状态机不动（改了会牵动计时/播报），只在展示层把主次分开。
  Widget _buildNameText(TextAlign align) => Text(
        isResting ? '休息中' : exerciseName,
        textAlign: align,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: ActiveWorkoutStyle.textPrimary,
        ),
      );

  Widget _buildTargetText(TextAlign align) => Text(
        isResting ? '下一个 · $exerciseName  $targetText' : targetText,
        textAlign: align,
        style: const TextStyle(
          fontSize: 13,
          color: ActiveWorkoutStyle.textSecondary,
        ),
      );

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
