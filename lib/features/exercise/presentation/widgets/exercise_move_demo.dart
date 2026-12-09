import 'dart:async';

import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_colors.dart';

/// 动作演示：两帧交叉淡化循环
///
/// 为什么不用 GIF/视频：
/// 1. 两帧素材本身只有 100 多 KB，做成 GIF 反而更大，还要额外解码器；
/// 2. Flutter 自带的 AnimatedCrossFade 就能做出"呼吸式"过渡，比 GIF 的
///    硬跳帧更顺，而且能跟主题/圆角保持一致；
/// 3. 以后帧数从 2 涨到 4~6，只要换 assets 里的文件，这个组件不用改。
class ExerciseMoveDemo extends StatefulWidget {
  /// 资源目录，如 `assets/exercise_demo/squat`（里面是 1.png / 2.png）
  final String assetDir;
  final double size;

  /// 每帧停留时长；两帧一共 2×interval 一个循环
  final Duration interval;

  const ExerciseMoveDemo({
    super.key,
    required this.assetDir,
    this.size = 96,
    this.interval = const Duration(milliseconds: 800),
  });

  @override
  State<ExerciseMoveDemo> createState() => _ExerciseMoveDemoState();
}

class _ExerciseMoveDemoState extends State<ExerciseMoveDemo> {
  Timer? _timer;
  bool _second = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted) return;
      setState(() => _second = !_second);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.size * 0.14),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedCrossFade(
        duration: const Duration(milliseconds: 260),
        firstChild: Image.asset('${widget.assetDir}/1.png', fit: BoxFit.contain),
        secondChild:
            Image.asset('${widget.assetDir}/2.png', fit: BoxFit.contain),
        crossFadeState:
            _second ? CrossFadeState.showSecond : CrossFadeState.showFirst,
        layoutBuilder: (topChild, topKey, bottomChild, bottomKey) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(key: bottomKey, child: bottomChild),
            Positioned.fill(key: topKey, child: topChild),
          ],
        ),
      ),
    );
  }
}
