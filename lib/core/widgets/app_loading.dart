import 'dart:async';

import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_colors.dart';

/// 延迟出现的加载指示器（整页/整块占位用）。
///
/// 本地 SQLite 查询通常在 50ms 内完成 —— 直接显示转圈会让用户看到"白屏闪一下"，
/// 比不显示更糟。这里 200ms 后才出现转圈：快速路径完全无感知，慢速路径仍有反馈。
///
/// 用法：把 `const Center(child: CircularProgressIndicator())` 换成 `const AppLoading()`。
class AppLoading extends StatefulWidget {
  final Duration delay;
  final double size;
  final double strokeWidth;

  const AppLoading({
    super.key,
    this.delay = const Duration(milliseconds: 200),
    this.size = 24,
    this.strokeWidth = 2.5,
  });

  @override
  State<AppLoading> createState() => _AppLoadingState();
}

class _AppLoadingState extends State<AppLoading> {
  bool _show = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return Center(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CircularProgressIndicator(
          strokeWidth: widget.strokeWidth,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

/// 行内小转圈（按钮内、气泡内、列表行内）——不延迟，尺寸由调用方给定。
///
/// 存在的意义只有一个：全项目只允许 [AppLoading] 和这里出现 `CircularProgressIndicator`，
/// 以后改粗细/颜色只改这一处。
class AppSpinner extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final Color color;

  const AppSpinner({
    super.key,
    this.size = 18,
    this.strokeWidth = 2,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(strokeWidth: strokeWidth, color: color),
    );
  }
}
