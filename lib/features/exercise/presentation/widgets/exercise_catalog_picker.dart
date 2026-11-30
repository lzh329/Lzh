import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/exercise/data/exercise_catalog.dart';
import 'package:fittrack/features/exercise/presentation/exercise_providers.dart';

/// 打开「从动作目录里挑一个」弹层
Future<void> showExerciseCatalogPicker(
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
    builder: (_) => ExerciseCatalogPickerSheet(exerciseName: exerciseName),
  );
}

/// 手动指定示范：目录里 1500 个动作，搜到什么挑什么
///
/// 为什么需要它：目录里没有「开合跳 / 面拉」这类动作，名字匹配再聪明也
/// 变不出动图。与其让用户对着"没有示范"干瞪眼，不如让他自己挑一个最接近的
/// —— 挑完记住，下次直接出图。
class ExerciseCatalogPickerSheet extends ConsumerStatefulWidget {
  final String exerciseName;

  const ExerciseCatalogPickerSheet({super.key, required this.exerciseName});

  @override
  ConsumerState<ExerciseCatalogPickerSheet> createState() =>
      _ExerciseCatalogPickerSheetState();
}

class _ExerciseCatalogPickerSheetState
    extends ConsumerState<ExerciseCatalogPickerSheet> {
  final _ctrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _pick(CatalogEntry entry) async {
    if (_saving) return;
    setState(() => _saving = true);
    await ref
        .read(exerciseDemoResolverProvider)
        .setManualPick(widget.exerciseName, entry.id);
    ref.invalidate(exerciseDemoProvider(widget.exerciseName));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final resolver = ref.watch(exerciseDemoResolverProvider);
    final query = _ctrl.text.trim();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '给「${widget.exerciseName}」挑一个示范',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                controller: _ctrl,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '搜英文或中文关键词，如 squat / 深蹲',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  filled: true,
                  fillColor: AppColors.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Flexible(
              child: FutureBuilder<List<CatalogEntry>>(
                future: query.isEmpty
                    ? resolver.suggestions(widget.exerciseName)
                    : resolver.searchCatalog(query),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  final list = snapshot.data ?? const <CatalogEntry>[];
                  if (list.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        '没搜到。换个关键词试试（目录是英文的，可以搜 squat / press / row）',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final e = list[i];
                      return ListTile(
                        dense: true,
                        title: Text(
                          e.name,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        subtitle: Text(
                          [
                            if (e.part.isNotEmpty) e.part,
                            if (e.equipment.isNotEmpty) e.equipment,
                          ].join(' · '),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        onTap: () => _pick(e),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
