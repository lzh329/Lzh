import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 排版唯一来源 —— 6 级台阶 + 1 例外档。
///
/// 硬性规则：
/// - **禁止 12 以下**（中文 <12px 横画会糊成一团灰）
/// - **禁止 `.5` 结尾**（10.5/11.5 这类值乘 DPR 后落在非整数逻辑像素上，
///   Android 文本渲染不做子像素定位，边缘发虚且机型表现不一）
///
/// 历史上出现过 29 个字号唯一值、152 处 ≤11px，导致层级失效：
/// 10 / 10.5 / 11 三档肉眼无差别，用户无法靠字号判断主次。
abstract final class AppText {
  /// 12 — 最小信息：日期、单位、「约 X 分钟」（旧 8.5~11 全部上收到这里）
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
  );

  /// 13 — 卡片说明 / 副标题
  static const TextStyle bodySm = TextStyle(
    fontSize: 13,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  /// 15 — 正文 / 列表主文本
  static const TextStyle body = TextStyle(
    fontSize: 15,
    height: 1.55,
    color: AppColors.textPrimary,
  );

  /// 17 — 卡片标题 / 分节标题
  static const TextStyle title = TextStyle(
    fontSize: 17,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 20 — AppBar 标题 / 大数字说明
  static const TextStyle subtitle = TextStyle(
    fontSize: 20,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 26 — 核心数字：体重、累计减重（等宽数字，避免跳动）
  static const TextStyle number = TextStyle(
    fontSize: 26,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// 40 — 例外档：训练计时、成就页超大数字
  static const TextStyle display = TextStyle(
    fontSize: 40,
    height: 1.1,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
