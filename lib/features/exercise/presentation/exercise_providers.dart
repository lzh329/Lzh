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
/// 这个动作最终对应目录里的哪一条（null = 没匹配到）
///
/// 和"文件有没有下载成功"分开，界面才分得清「目录里没有这个动作」
/// 和「有对应动作但网不好」—— 前者引导手动挑，后者给重试。
final exerciseDemoIdProvider = FutureProvider.family<String?, String>(
  (ref, exerciseName) async {
    final standard = standardOf(exerciseName);
    // 静态表里有映射：直接用（这类动作的要点最准）
    if (standard != null) return standard.hasDemo ? standard.demoId : null;
    return ref.watch(exerciseDemoResolverProvider).resolveId(exerciseName);
  },
);

/// 示范动图文件；null = 没匹配到或下载失败（用 [exerciseDemoIdProvider] 区分）
final exerciseDemoProvider = FutureProvider.family<File?, String>(
  (ref, exerciseName) async {
    final id = await ref.watch(exerciseDemoIdProvider(exerciseName).future);
    if (id == null) return null;
    return ref.watch(exerciseMediaServiceProvider).ensureById(id);
  },
);
