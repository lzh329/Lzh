import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fittrack/core/providers.dart';
import 'package:fittrack/features/plan/domain/entities/plan_entity.dart';

/// 计划列表（带整周排期）
///
/// 从计划页里搬出来的：嘎教练现在能增删改计划和排期，写完必须能让
/// 计划页失效重拉（`applyAiToolSideEffects`）。provider 定义在页面文件里
/// 时是私有的，外部没法 invalidate —— 会出现"教练建好了，计划页还是空的"。
final planListProvider = FutureProvider<List<PlanEntity>>(
  (ref) => ref.watch(planRepoProvider).getAll(),
);
