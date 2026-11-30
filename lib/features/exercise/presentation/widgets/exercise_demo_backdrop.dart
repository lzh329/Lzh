import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fittrack/features/exercise/presentation/exercise_providers.dart';

/// 训练卡片背景上的动作示范动图
///
/// 设计意图：练到第 2 组已经忘了怎么蹲的时候，动图**就在动作名和倒计时的
/// 背后**，不用点开任何东西；想看细节再点「看示范」。
///
/// 素材是白底的解剖插画，白底叠在白卡片上等于看不见，只有人形会显形，
/// 所以透明度可以给到 50%（换成照片素材就要往下调）。
///
/// 用 `contain` 贴底而不是 `cover`：横躺的动作（卧推 / 平板 / 眼镜蛇式）
/// 一旦铺满竖向卡片，会被裁得只剩躯干，反而看不清在做什么。
class ExerciseDemoBackdrop extends ConsumerWidget {
  final String exerciseName;
  final double opacity;

  const ExerciseDemoBackdrop({
    super.key,
    required this.exerciseName,
    this.opacity = 0.50,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(exerciseDemoProvider(exerciseName));

    // 加载中 / 没有映射 / 下载失败：什么也不画，卡片保持原来的样子。
    // 训练时不该因为一张背景图出现占位块或报错。
    final file = demo.maybeWhen(data: (f) => f, orElse: () => null);
    if (file == null) return const SizedBox.shrink();

    return Opacity(
      opacity: opacity,
      child: Image.file(
        file,
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        gaplessPlayback: true,
        // 动图循环播放；Flutter 的 Image 对 GIF 是自动循环的
        filterQuality: FilterQuality.low,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}

/// 只有真的拿到文件才画（给外部判断"有没有示范"用）
bool hasDemoFile(AsyncValue<File?> demo) =>
    demo.maybeWhen(data: (f) => f != null, orElse: () => false);
