import 'package:flutter/material.dart';

/// 圆角唯一来源 —— 4 级 + pill。
///
/// 规矩：**所有卡片一律 [lg]（16）**，包括 [ThemeData.cardTheme] 与自绘
/// `Container + BoxDecoration` 的卡片。历史上并存过 14（主题）/ 16（首页自绘）
/// / 18（我的页头）/ 20（训练进行中主卡）四种，同一屏里就能看出形状不一致。
abstract final class AppRadius {
  /// 4 — 微元素：角标、进度条、小标记
  static const double xs = 4;

  /// 8 — chip、小标签
  static const double sm = 8;

  /// 12 — 按钮、次级容器、输入框
  static const double md = 12;

  /// 16 — 卡片（唯一值）
  static const double lg = 16;

  /// 24 — 底部弹层、dialog
  static const double xl = 24;

  /// 999 — 徽章、胶囊
  static const double pill = 999;

  static const BorderRadius rXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius rPill = BorderRadius.all(Radius.circular(pill));
}
