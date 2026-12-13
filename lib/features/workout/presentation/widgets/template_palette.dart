import 'package:flutter/material.dart';

/// 模板卡色阶：类型（力量 / 有氧）× 难度（入门 / 中阶 / 高阶）。
///
/// 规则（被 `test/template_filter_fix_test.dart` 锁定）：
/// - 色相只两个：力量走品牌橙、有氧走品牌蓝
/// - 难度只控明度（入门浅 → 高阶深），**不换色相**
/// - 同类型不同难度必须不同色；不同类型同难度必须不同色
///
/// 数值可以调，但"区分关系"不能改 —— 改了用户就分不清卡片强度。
abstract final class TemplatePalette {
  // ── 有氧（蓝）────────────────────────────
  static const Color cardioEntry = Color(0xFF0284C7);
  static const Color cardioEntryLight = Color(0xFF7DD3F8);
  static const Color cardioMid = Color(0xFF0369A1);
  static const Color cardioMidLight = Color(0xFF38BDF8);
  static const Color cardioAdvanced = Color(0xFF075985);

  // ── 力量（橙）────────────────────────────
  static const Color strengthEntry = Color(0xFFFF8A00);
  static const Color strengthEntryLight = Color(0xFFFFC46B);
  static const Color strengthMid = Color(0xFFE07400);
  static const Color strengthMidLight = Color(0xFFD96A00);
  static const Color strengthAdvanced = Color(0xFFA63C05);
  static const Color strengthAdvancedEnd = Color(0xFF8F3204);

  // ── 难度标签（与类型无关，只给分组标题点色）──────
  static const Color difficultyEntry = Color(0xFF16A34A);
  static const Color difficultyMid = Color(0xFFEA580C);
  static const Color difficultyAdvanced = Color(0xFFDC2626);
}
