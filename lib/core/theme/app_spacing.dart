import 'package:flutter/material.dart';

/// 间距唯一来源 —— 4pt 栅格，只允许 7 档（0 除外）。
///
/// 规矩：
/// - 卡片内 padding 一律 [md]（16）
/// - 卡片之间 [sm]（12）
/// - 分节之间 [xl]（24）
/// - 图标与文字 [xs]（8）
/// - 页面左右边距 [pageH]（16）
///
/// 历史上出现过 71 个间距取值（2/3/5/6/7/9/11/13/14/15/18…），
/// 光「今日训练」一张卡里就有 7 种垂直间距，纯手工微调的产物。
/// 新代码一律引用这里的令牌，不要再写裸数字。
abstract final class AppSpacing {
  /// 4 — 图标内部、极紧贴的元素
  static const double xxs = 4;

  /// 8 — 图标与文字、相邻 chip
  static const double xs = 8;

  /// 12 — 卡片之间
  static const double sm = 12;

  /// 16 — 卡片内 padding / 页面左右边距
  static const double md = 16;

  /// 20 — 大块留白
  static const double lg = 20;

  /// 24 — 分节之间 / 页面底部留白
  static const double xl = 24;

  /// 32 — 章节之间
  static const double xxl = 32;

  // ── 常用尺寸常量（省掉到处 new SizedBox） ──
  static const SizedBox vXxs = SizedBox(height: xxs);
  static const SizedBox vXs = SizedBox(height: xs);
  static const SizedBox vSm = SizedBox(height: sm);
  static const SizedBox vMd = SizedBox(height: md);
  static const SizedBox vLg = SizedBox(height: lg);
  static const SizedBox vXl = SizedBox(height: xl);

  static const SizedBox hXxs = SizedBox(width: xxs);
  static const SizedBox hXs = SizedBox(width: xs);
  static const SizedBox hSm = SizedBox(width: sm);
  static const SizedBox hMd = SizedBox(width: md);

  /// 页面左右统一边距（所有 Tab 页 / 子页）
  static const double pageH = md;

  /// 列表底部留白（不再为已删除的 FAB 预留 120）
  static const double pageBottom = xl;

  /// 可点击元素的最小边长（Material 48 / HIG 44，取 44 兼容两端）
  static const double minTapTarget = 44;
}
