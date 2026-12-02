import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 「今天」的唯一来源（当天 0 点）
///
/// 为什么要有它：`dashboardDataProvider` 之前在**计算那一刻**取
/// `DateTime.now()`，而 provider 只在数据变更 / 下拉刷新时失效。
/// App 从后台恢复时不会重算 → 隔夜回来还显示"昨天"的打卡状态。
///
/// 规则：
/// - 所有日维度数据（今日训练 / 今日体重 / 今日热量 / 打卡）都从这里取日期，
///   不各自 `DateTime.now()`
/// - App 回到前台时调 [applyToday]，**日期变了才**写新值（同一天 resume 不重建）
/// - 跨零点：app 里挂了一个一次性定时器，到点调 [applyToday] 并续上明天；
///   回前台还会再补一次（后台被冻结时定时器可能没轮到）
final todayKeyProvider = StateProvider<DateTime>((ref) => todayMidnight());

/// 取某时刻的当天 0 点（默认现在）
DateTime todayMidnight([DateTime? now]) {
  final d = now ?? DateTime.now();
  return DateTime(d.year, d.month, d.day);
}

/// 距离"下一个零点"还有多久（多给 1 秒，避免定时器提前几毫秒落在 23:59:59）
///
/// 抽成纯函数是为了能测：跨零点不靠 resume 也要翻页（手机常亮、用户 0 点
/// 还在用 App 时没有 resume 事件）。
Duration untilNextMidnight([DateTime? now]) {
  final d = now ?? DateTime.now();
  final next = DateTime(d.year, d.month, d.day + 1);
  return next.difference(d) + const Duration(seconds: 1);
}

/// 把「今天」同步进 [ctrl]；返回是否真的变了
///
/// 只在日期不同才写：避免每次 resume 都让下游 provider 白重建一轮。
bool applyToday(StateController<DateTime> ctrl, {DateTime? now}) {
  final t = todayMidnight(now);
  if (ctrl.state == t) return false;
  ctrl.state = t;
  return true;
}
