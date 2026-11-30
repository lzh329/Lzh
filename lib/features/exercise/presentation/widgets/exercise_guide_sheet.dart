import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/exercise/domain/exercise_standards.dart';
import 'package:fittrack/features/exercise/presentation/exercise_providers.dart';
import 'package:fittrack/features/exercise/presentation/widgets/exercise_catalog_picker.dart';

/// 打开「看示范」弹层
Future<void> showExerciseGuide(
  BuildContext context, {
  required String exerciseName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => ExerciseGuideSheet(exerciseName: exerciseName),
  );
}

/// 动作示范弹层：动图 + 标准名 + 要点 + 常见错误
///
/// 动作库和训练页共用同一个弹层 —— 训练中被"这个动作到底怎么做"打断时，
/// 看到的必须和在动作库里翻到的完全一样。
class ExerciseGuideSheet extends ConsumerWidget {
  final String exerciseName;

  const ExerciseGuideSheet({super.key, required this.exerciseName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standard = standardOf(exerciseName);
    final mediaHeight = MediaQuery.of(context).size.height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: mediaHeight),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: standard == null
                    ? _MissingGuide(name: exerciseName)
                    : _GuideBody(standard: standard, name: exerciseName),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideBody extends ConsumerWidget {
  final ExerciseStandard standard;
  final String name;

  const _GuideBody({required this.standard, required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              standard.nameEn,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
              ),
            ),
            _Tag(text: standard.equipment),
            if (standard.standardCn != null)
              _Tag(text: '标准叫法：${standard.standardCn}', highlight: true),
          ],
        ),
        const SizedBox(height: 14),
        _DemoBox(name: name, hasDemo: standard.hasDemo),
        const SizedBox(height: 16),
        const _SectionTitle(text: '动作要点', icon: Icons.format_list_numbered),
        const SizedBox(height: 6),
        for (var i = 0; i < standard.cues.length; i++)
          _CueLine(index: i + 1, text: standard.cues[i]),
        if (standard.mistakes.isNotEmpty) ...[
          const SizedBox(height: 14),
          const _SectionTitle(text: '常见错误', icon: Icons.error_outline),
          const SizedBox(height: 6),
          for (final m in standard.mistakes) _MistakeLine(text: m),
        ],
        if (standard.note != null) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline,
                    size: 14, color: AppColors.textTertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    standard.note!,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// 动图区：加载中 / 成功 / 失败可重试 / 本来就没有
class _DemoBox extends ConsumerWidget {
  final String name;

  /// 静态表里明确"没有示范"的动作画占位；其余一律尝试（可能是自动匹配回来的）
  final bool hasDemo;

  const _DemoBox({required this.name, required this.hasDemo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const size = 200.0;
    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: !hasDemo
            ? _DemoPlaceholder(
                text: '这个动作没有动图示范\n按下面的要点做',
                onPick: () => showExerciseCatalogPicker(
                  context,
                  exerciseName: name,
                ),
              )
            // 先看"匹配到哪一条"，再看"文件下没下来"：
            // 没匹配到 = 目录里没有，引导手动挑；匹配到了但没文件 = 网不好，给重试
            : ref.watch(exerciseDemoIdProvider(name)).when(
                  loading: () => const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  error: (_, __) => _DemoFailed(
                    onRetry: () => ref.invalidate(exerciseDemoIdProvider(name)),
                    onPick: () => showExerciseCatalogPicker(
                      context,
                      exerciseName: name,
                    ),
                  ),
                  data: (id) => id == null
                      ? _DemoPlaceholder(
                          text: '目录里没找到这个动作\n可以从目录里手动挑一个',
                          onPick: () => showExerciseCatalogPicker(
                            context,
                            exerciseName: name,
                          ),
                        )
                      : ref.watch(exerciseDemoProvider(name)).when(
                            loading: () => const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                            error: (_, __) => _DemoFailed(
                              onRetry: () =>
                                  ref.invalidate(exerciseDemoProvider(name)),
                              onPick: () => showExerciseCatalogPicker(
                                context,
                                exerciseName: name,
                              ),
                            ),
                            data: (file) => file == null
                                ? _DemoFailed(
                                    onRetry: () => ref
                                        .invalidate(exerciseDemoProvider(name)),
                                    onPick: () => showExerciseCatalogPicker(
                                      context,
                                      exerciseName: name,
                                    ),
                                  )
                                : Image.file(
                                    file,
                                    width: size,
                                    height: size,
                                    fit: BoxFit.contain,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, __, ___) => _DemoFailed(
                                      onRetry: () => ref.invalidate(
                                          exerciseDemoProvider(name)),
                                      onPick: () => showExerciseCatalogPicker(
                                        context,
                                        exerciseName: name,
                                      ),
                                    ),
                                  ),
                          ),
                ),
      ),
    );
  }
}

class _DemoPlaceholder extends StatelessWidget {
  final String text;
  final VoidCallback? onPick;

  const _DemoPlaceholder({required this.text, this.onPick});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.image_not_supported_outlined,
              size: 28, color: AppColors.textTertiary),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textTertiary,
            ),
          ),
          if (onPick != null)
            TextButton(
              onPressed: onPick,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: const TextStyle(fontSize: 12),
              ),
              child: const Text('手动挑一个'),
            ),
        ],
      ),
    );
  }
}

class _DemoFailed extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback? onPick;

  const _DemoFailed({required this.onRetry, this.onPick});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded,
              size: 24, color: AppColors.textTertiary),
          const SizedBox(height: 6),
          const Text(
            '示范加载失败',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(fontSize: 12),
                ),
                child: const Text('重试'),
              ),
              if (onPick != null)
                TextButton(
                  onPressed: onPick,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  child: const Text('手动挑一个'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 自定义动作：库里没有它的标准内容
class _MissingGuide extends StatelessWidget {
  final String name;

  const _MissingGuide({required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          '自己加的动作',
          style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
        ),
        const SizedBox(height: 14),
        // 没收录标准要点，但示范动图仍会按名字自动去匹配
        _DemoBox(name: name, hasDemo: true),
        const SizedBox(height: 16),
        const Text(
          '这个动作的要点还没收录，先照着动图做。\n'
          '想让我补精确要点，跟嘎教练说一句「讲讲 <动作名> 怎么做」。',
          style: TextStyle(
            fontSize: 13,
            height: 1.6,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final IconData icon;

  const _SectionTitle({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.primaryText),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryText,
          ),
        ),
      ],
    );
  }
}

class _CueLine extends StatelessWidget {
  final int index;
  final String text;

  const _CueLine({required this.index, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(32),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.55,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MistakeLine extends StatelessWidget {
  final String text;

  const _MistakeLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 5, color: AppColors.danger),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.55,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final bool highlight;

  const _Tag({required this.text, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final color = highlight ? AppColors.primaryText : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color:
            highlight ? AppColors.primary.withAlpha(28) : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, color: color),
      ),
    );
  }
}
