import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fittrack/features/exercise/data/exercise_media_service.dart';
import 'package:fittrack/features/exercise/domain/exercise_standards.dart';

/// 示范素材服务（测试里 override 成假实现，不碰网络与磁盘）
final exerciseMediaServiceProvider =
    Provider<ExerciseMediaService>((ref) => ExerciseMediaService());

/// 按动作名取示范动图文件；`null` = 没有该动作的示范或拉取失败
///
/// 用 family 按名字缓存：同一个动作在一次训练里会被反复打开，只下载一次。
/// 失败也会被缓存成 null —— 界面上的「重试」要 `ref.invalidate` 自己。
final exerciseDemoProvider = FutureProvider.family<File?, String>(
  (ref, exerciseName) async {
    final standard = standardOf(exerciseName);
    if (standard == null) return null;
    return ref.watch(exerciseMediaServiceProvider).ensure(standard);
  },
);
