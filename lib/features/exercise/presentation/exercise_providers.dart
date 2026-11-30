import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fittrack/features/exercise/data/exercise_demo_resolver.dart';
import 'package:fittrack/features/exercise/data/exercise_media_service.dart';
import 'package:fittrack/features/exercise/domain/exercise_standards.dart';

/// 示范素材服务（测试里 override 成假实现，不碰网络与磁盘）
final exerciseMediaServiceProvider =
    Provider<ExerciseMediaService>((ref) => ExerciseMediaService());

/// 中文动作名 → ExerciseDB 条目（拆词 + 搜索 + 磁盘缓存）
final exerciseDemoResolverProvider =
    Provider<ExerciseDemoResolver>((ref) => ExerciseDemoResolver());

/// 按动作名取示范动图文件；`null` = 没有该动作的示范或拉取失败
///
/// 用 family 按名字缓存：同一个动作在一次训练里会被反复打开，只下载一次。
/// 失败也会被缓存成 null —— 界面上的「重试」要 `ref.invalidate` 自己。
final exerciseDemoProvider = FutureProvider.family<File?, String>(
  (ref, exerciseName) async {
    final service = ref.watch(exerciseMediaServiceProvider);
    final standard = standardOf(exerciseName);

    // 静态表里有映射：直接用（这类动作的要点最准）
    if (standard != null) {
      return standard.hasDemo ? service.ensure(standard) : null;
    }

    // 没收录的动作（内置里没有的、用户自己加的）：
    // 拆词 → 在随包的 1500 条目录里找最像的 → 下载。
    // 找不到时返回 null，界面上给"手动挑一个"的出口。
    final id = await ref
        .watch(exerciseDemoResolverProvider)
        .resolveId(exerciseName);
    if (id == null) return null;
    return service.ensureById(id);
  },
);
