import 'package:flutter/material.dart';

import 'active_workout_style.dart';

import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_colors.dart';

/// 训练执行页工具行（横向滚动的紧凑胶囊按钮）。
///
/// 承载原页面里的次级控制：上一组 / 计时训练 / 休息开关 / 训练与休息时长
/// 设置 / 节拍间隔 / 语音播报。纯展示 + 回调，具体逻辑由页面调用 notifier。
class ActiveWorkoutToolRow extends StatelessWidget {
  /// 是否显示「上一组」
  final bool showPrevSet;

  /// 是否处于自动（计时）模式
  final bool isAutoMode;

  /// 是否处于休息倒计时
  final bool isResting;

  /// 语音播报是否开启
  final bool voiceEnabled;

  /// 休息时长（秒）
  final int restDurationSec;

  /// 训练时长（秒）
  final int trainingDurationSec;

  /// 节拍间隔（秒）
  final int paceIntervalSec;

  final VoidCallback onPrevSet;
  final VoidCallback onStartTraining;

  /// 「停止计时」= 暂停并冻结当前秒数
  final VoidCallback onPauseTimer;

  /// 「继续计时」= 从冻结处接着倒数
  final VoidCallback onResumeTimer;

  /// 当前是否处于「已暂停」状态（决定按钮文案与图标）
  final bool isTimerPaused;

  /// 休息倒计时是否暂停
  final bool isRestPaused;

  final VoidCallback onPauseRest;
  final VoidCallback onResumeRest;

  /// 跳过休息（结束休息，可能自动开始下一段倒计时）——与"暂停"不同
  final VoidCallback onSkipRest;
  final VoidCallback onToggleRest;
  final VoidCallback onEditTrainingTime;
  final VoidCallback onEditRestTime;
  final VoidCallback onCyclePace;
  final VoidCallback onToggleVoice;

  /// true = 主界面紧凑模式（只留高频两个：上一组 / 计时训练）
  /// false = 训练设置弹层里的完整模式（休息、时长、节拍、语音都在这里）
  final bool compact;

  const ActiveWorkoutToolRow({
    super.key,
    required this.showPrevSet,
    required this.isAutoMode,
    required this.isResting,
    required this.voiceEnabled,
    required this.restDurationSec,
    required this.trainingDurationSec,
    required this.paceIntervalSec,
    required this.onPrevSet,
    required this.onStartTraining,
    required this.onPauseTimer,
    required this.onResumeTimer,
    required this.isTimerPaused,
    required this.isRestPaused,
    required this.onPauseRest,
    required this.onResumeRest,
    required this.onSkipRest,
    required this.onToggleRest,
    required this.onEditTrainingTime,
    required this.onEditRestTime,
    required this.onCyclePace,
    required this.onToggleVoice,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: _buildChips()),
      ),
    );
  }

  List<Widget> _buildChips() {
    final chips = <Widget>[];
    if (compact) return _buildCompactChips();

    if (showPrevSet && !isAutoMode) {
      chips.add(_chip('上一组', Icons.undo, onPrevSet));
    }

    if (isAutoMode) {
      chips.add(_chip('停止计时', Icons.pause_circle_outline, onPauseTimer,
          highlighted: true));
    } else if (isTimerPaused) {
      // 暂停中：数字冻结，点这里从冻结点接着倒数（不是从头开始）
      chips.add(_chip('继续计时', Icons.play_circle_filled, onResumeTimer,
          highlighted: true));
    } else if (!isResting) {
      chips.add(_chip('计时训练', Icons.play_circle_outline, onStartTraining));
    }

    if (isResting && isRestPaused) {
      chips.add(
          _chip('继续休息', Icons.play_circle_filled, onResumeRest, highlighted: true));
    } else if (isResting) {
      chips.add(_chip('暂停休息', Icons.pause_circle_outline, onPauseRest,
          highlighted: true));
      chips.add(_chip('跳过休息', Icons.skip_next, onSkipRest));
    } else {
      chips.add(_chip('开始休息 ${restDurationSec}s', Icons.timer_outlined,
          onToggleRest));
    }
    chips.add(_chip('训练 ${trainingDurationSec}s', Icons.fitness_center,
        onEditTrainingTime));
    chips.add(_chip('休息 ${restDurationSec}s', Icons.timelapse, onEditRestTime));
    chips.add(_chip('节拍 ${paceIntervalSec}s', Icons.graphic_eq, onCyclePace));
    chips.add(
      _chip(
        voiceEnabled ? '语音开' : '语音关',
        voiceEnabled ? Icons.volume_up : Icons.volume_off,
        onToggleVoice,
        highlighted: voiceEnabled,
      ),
    );

    return chips;
  }

  /// 单个工具胶囊
  /// 主界面只保留两个高频动作：上一组（有才显示）+ 计时训练/继续计时
  List<Widget> _buildCompactChips() {
    final chips = <Widget>[];
    if (showPrevSet && !isAutoMode) {
      chips.add(_chip('上一组', Icons.undo, onPrevSet));
    }
    if (isAutoMode) {
      chips.add(_chip('暂停计时', Icons.pause_circle_outline, onPauseTimer,
          highlighted: true));
    } else if (isTimerPaused) {
      chips.add(_chip('继续计时', Icons.play_circle_filled, onResumeTimer,
          highlighted: true));
    } else {
      chips.add(_chip('计时训练', Icons.play_circle_outline, onStartTraining));
    }
    return chips;
  }

  Widget _chip(
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool highlighted = false,
  }) {
    final color = highlighted
        ? ActiveWorkoutStyle.green
        : ActiveWorkoutStyle.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(ActiveWorkoutStyle.controlRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius:
                BorderRadius.circular(ActiveWorkoutStyle.controlRadius),
            border: Border.all(
              color: highlighted
                  ? ActiveWorkoutStyle.green.withAlpha(90)
                  : ActiveWorkoutStyle.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppIcon.sm, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 12, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
