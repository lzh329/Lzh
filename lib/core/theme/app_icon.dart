import 'package:flutter/material.dart';

/// 图标尺寸唯一来源 —— 3 档。
///
/// 历史上出现过 12/13/14/15/16/18/20/22/24 八种，18 和 16 视觉几乎无差别，
/// 混用只会显得粗糙。现在只保留：
/// - [sm] 16：行内小图标、状态点、chip 内
/// - [md] 20：按钮内、列表 trailing、AppBar
/// - [lg] 24：强调、空态、导航选中
///
/// 头像、插画、骨架块等"非图标"尺寸不在此列，按各自场景取值。
abstract final class AppIcon {
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;

  /// 常用 IconTheme / 按钮前置图标尺寸
  static const IconThemeData theme = IconThemeData(size: md);
}
