# FitTrack UI 改造交接说明

> **给接手方**：本文档是可直接执行的改造清单。每一项都给了「问题 → 证据（文件:行）→ 目标 → 改法 → 验收 → 风险」，按 §3 的顺序逐项做完即可，不需要重新调研。
>
> 生成时间：2026-12-13 ｜ 基线提交：`ec0d858`
> 已完成的前置工作：设计令牌层（`app_spacing` / `app_radius` / `app_typography` / 语义软色）、主题圆角收口、训练页配色收敛、首页字号阶梯与触控、趋势页结论卡合并、模板卡重排版。

---

## 0. 环境与红线（先读，违反会返工）

### 0.1 环境

```bash
# Flutter 不在 PATH
FLUTTER=/d/dev/flutter/bin/flutter.bat

# 本机有 Clash 代理，必须绕开，否则 flutter_tester 的 WebSocket 连不上
export NO_PROXY="127.0.0.1,localhost"
export HTTP_PROXY= HTTPS_PROXY= http_proxy= https_proxy=

# 每次提交前必须跑（analyze + 1463 个测试）
cd /e/fittrack && bash scripts/check.sh    # 期望输出：OK — 全部通过，可以提交
```

项目根目录：`E:/fittrack`（Windows，Git Bash）。

### 0.2 红线（**不要做**）

| 禁止 | 原因 |
|---|---|
| ❌ 改任何**用户可见文案** | 大量测试用 `find.text('...')` 精确断言，改文案会连锁破测试 |
| ❌ 改**交互结构**（点击后去哪、弹窗还是跳页） | 同上，且属于产品决策，不是视觉改造 |
| ❌ 删功能入口 | 历史教训：语音教练挪位置导致用户找不到 |
| ❌ 改**配色语义**（哪个颜色代表什么） | 力量=橙、有氧=蓝 已被 `template_filter_fix_test` 锁定 |
| ❌ 动**无障碍**（Semantics / semanticLabel / textScaler） | 本期明确不做 |
| ❌ 用 `sed`/脚本批量改文件后不逐文件 review | 换行符（LF）会被破坏，产生大量无意义 diff |
| ❌ 一次提交多个改造项 | 每项必须独立提交，便于回退 |

### 0.3 提交粒度

每完成一项（T1、T2…）单独提交，commit message 写清「问题 + 数值变化 + 验收方式」，例如：

```
style(theme): 小字号清洗 10/10.5/11 → 12（139 处）

理由：10 / 10.5 / 11 三档在手机上肉眼无差别，全是"灰糊糊一片"。
范围：全 lib，只改 fontSize 数值，不动颜色与字重。
验收：grep "fontSize: (8\.5|9|9\.5|10|10\.5|11)" lib → 期望 0 命中。
```

---

## 1. 现状基线（实测，2026-12-13）

| 指标 | 当前 | 目标 | 测量命令 |
|---|---|---|---|
| 字号唯一值 | **28 种**（8.5 → 62） | 7 档 | `grep -rho "fontSize: [0-9.]*" lib \| sort -n \| uniq -c` |
| <12px 文本 | **154 处 / 374 处**（其中 ≤11 有 139、11.5 有 15） | 0 | 见下方「统计口径」 |
| 圆角唯一值 | **18 种** | 4 档 + pill | `grep -rho "circular([0-9.]*)" lib \| sort -n \| uniq -c` |
| `Semantics` | 0 处 | （本期不做） | — |
| 全屏转圈 | **32 处** | ≤3 | `grep -rn "CircularProgressIndicator" lib` |
| `FutureBuilder` | **9 个文件** | 0 | `grep -rln "FutureBuilder" lib` |
| 统一空态组件 | 不存在（8+ 种写法） | 1 套 | — |
| 硬编码颜色 | **22 处** | 0 | `grep -rn "Color(0x" lib \| grep -v app_colors` |
| 图标尺寸 | **8 档**（12/13/14/15/16/18/20/22/24） | 3 档 | `grep -rho "size: [0-9]*" lib \| sort \| uniq -c` |
| 分隔线写法 | `Divider` 23 + `Container(height:1)` 6 = **29 处** | 1 种 | — |
| 超大文件 | 饮食页 **892 行**、今日卡 **846 行** | ≤300 | `wc -l` |

**统计口径**（字号必须用数值比较，正则会把 `11.5` 混进 `11`）：

```bash
# <12px 的总量（本清单的要清理对象）
grep -rho "fontSize: [0-9.]*" lib --include='*.dart' | sed 's/fontSize: //' \
  | awk '$1+0 < 12.0' | wc -l
```

### 已有令牌（**改的时候直接用，不要再写裸数值**）

- `lib/core/theme/app_spacing.dart` — `xxs 4 / xs 8 / sm 12 / md 16 / lg 20 / xl 24 / xxl 32`，`minTapTarget 44`，`pageH 16`
- `lib/core/theme/app_radius.dart` — `xs 4 / sm 8 / md 12 / lg 16 / xl 24 / pill`，对应 `rXs / rSm / rMd / rLg / rXl / rPill`
- `lib/core/theme/app_typography.dart` — `caption 12 / bodySm 13 / body 15 / title 17 / subtitle 20 / number 26 / display 40`
- `lib/core/theme/app_colors.dart` — 语义色 + 6 个软底（`primarySoft / successSoft / infoSoft / warningSoft / analysisSoft / dangerSoft`）

---

## 2. 改造项

### T1 小字号清洗：<12px 共 154 处 → 12

**问题**
减脂 App 的核心用户是 25–45 岁，其中相当比例有轻微视力下降。现在 154 处文本低于 12px（`≤11` 139 处 + `11.5` 15 处），且 `10 / 10.5 / 11` 三档肉眼无差别——不是"层级"，是"糊"。用户此前反馈过"字看不全"，根因就在这里。

**证据（Top 文件，按处数降序）**

```
7  lib/features/workout/presentation/pages/workout_active_page.dart
7  lib/features/settings/presentation/pages/character_page.dart
7  lib/features/diet/presentation/pages/diet_page.dart
6  lib/features/plan/presentation/pages/plan_edit_page.dart
5  lib/features/workout/presentation/pages/workout_stats_page.dart
5  lib/features/settings/presentation/widgets/voice_source_card.dart
5  lib/features/plan/presentation/pages/plan_detail_page.dart
5  lib/features/body_log/presentation/widgets/weight_bar_chart.dart
5  lib/features/analysis/presentation/pages/monthly_compare_page.dart
4  lib/features/workout/presentation/pages/workout_detail_page.dart
4  lib/features/settings/presentation/widgets/profile_body_info.dart
4  lib/features/dashboard/presentation/widgets/photo_compare_card.dart
4  lib/features/ai/presentation/widgets/ai_coach_settings_widgets.dart
4  lib/features/ai/presentation/pages/coach_abilities_page.dart
3  ...（其余 20+ 文件各 1–3 处）
```

**目标**
`8.5 / 9 / 9.5 / 10 / 10.5 / 11 / 11.5` 全部 → **12**。这是下限，任何文本不得小于 12。

**改法（按顺序）**

1. 逐个文件把 `fontSize: 10` / `10.5` / `11` / `9` / `9.5` / `8.5` 改成 `12`。
2. **改完必须目视检查容器是否够宽**：原来放 10px 的容器，换成 12px 可能溢出（多 20% 宽）。判断标准：
   - 若该 Text 有 `Expanded` / `Flexible` 包裹 → 安全
   - 若在固定宽度容器里（如 `SizedBox(width: 60)`）→ 需要同时放大容器，或改用 `FittedBox(fit: BoxFit.scaleDown)` 兜底（参考 `today_plan_card.dart` 的 `_MiniChip`，那是本项目已验证的做法）
3. **图表内的轴标签（10px）允许保留**，但必须确认 `reservedSize` 相应调整。涉及文件：
   - `weight_bar_chart.dart`
   - `weight_chart_card.dart`（`getTitlesWidget` 里的 10px）
   - `monthly_compare_page.dart`
   - `workout_stats_page.dart`
   
   > 例外原因：图表密集刻度 12px 会重叠。这些位置改用 **11 → 12 但缩小 `reservedSize`**，或保持 10 并在报告中标注「图表轴例外」。

**验收**

```bash
# 必须用数值比较，正则会把 11.5 混进 11 的口径
grep -rho "fontSize: [0-9.]*" lib --include='*.dart' | sed 's/fontSize: //' \
  | awk '$1+0 < 12.0' | wc -l
# 期望：0（图表轴例外允许 ≤8 处，必须在 commit message 里列出文件与行号）
```

**风险**
低。测试不断言字号（已验证：`grep -rn "fontSize" test/` 无命中）。唯一风险是布局溢出，故第 2 步的目视检查不可跳过。

---

### T2 自绘卡片圆角 14 → 16（26 处）

**问题**
主题的 `cardTheme` 已是 16，但 26 处**自绘 Container / Material** 仍写 `BorderRadius.circular(14)`。同一屏里两种圆角并存，用户说不清哪里不对但会觉得"不整齐"。

**证据（全量，26 处）**

```
lib/features/ai/presentation/pages/ai_persona_page.dart:208,212,216
lib/features/ai/presentation/widgets/ai_chat_bubbles.dart:95,96
lib/features/ai/presentation/widgets/ai_chat_panels.dart:34,76
lib/features/ai/presentation/widgets/ai_coach_settings_widgets.dart:46,51,133,174
lib/features/ai/presentation/widgets/ai_tool_confirm_card.dart:60
lib/features/body_log/presentation/widgets/compare_panel.dart:86,88
lib/features/dashboard/presentation/widgets/photo_compare_card.dart:39
lib/features/dashboard/presentation/widgets/today_training_card.dart:45
lib/features/dashboard/presentation/widgets/today_weight_card.dart:48
lib/features/diet/presentation/pages/diet_page.dart:221,224
lib/features/trends/presentation/widgets/companion_card.dart:35
lib/features/workout/presentation/pages/workout_active_page.dart:957,962
lib/features/workout/presentation/widgets/active_workout_complete_view.dart:100
lib/features/workout/presentation/widgets/active_workout_footer.dart:55
lib/features/workout/presentation/widgets/plan_segment.dart:79
lib/features/workout/presentation/widgets/workout_week_summary.dart:36
```

**目标**
卡片 → `AppRadius.lg`（16）。

**改法**

```dart
// 前
borderRadius: BorderRadius.circular(14),
// 后
borderRadius: AppRadius.rLg,      // 记得 import app_radius.dart
```

**三个例外，先判断再改**

1. `ai_chat_bubbles.dart:95-96` — 是 `BorderRadius.only(topLeft: ..., topRight: ...)` 的气泡圆角。气泡不是卡片，保留 14（或统一到 12 更贴合"气泡"语义）。**建议改 `AppRadius.md`（12）**，因为 16 会让小气泡显得过圆。
2. `workout_active_page.dart:957,962` — 若这些是"训练中主卡"，用 16；若是弹层，用 24。
3. `plan_segment.dart:79` — 若容器高度 < 32，16 会变成接近半圆的胶囊，应改用 `AppRadius.md`（12）。

**验收**

```bash
grep -rn "circular(14)" lib --include="*.dart" | wc -l
# 期望：≤2（仅气泡与半圆例外，需在 commit message 说明）
```

---

### T3 弹层圆角 20 → 24，胶囊 22/26 → pill

**问题**
主题里 `bottomSheetTheme` 已是 24，但**手写的 bottomSheet** 仍写死 20，导致同一个 App 里弹层有两种圆角。另有 `22` / `26` 用于"高度一半"的伪胶囊，散落各处。

**证据**

```
# 弹层 20（主题已是 24，这些是手写覆盖）
lib/features/body_log/presentation/widgets/album_action_sheets.dart:37,85,144
lib/features/body_log/presentation/widgets/compare_photo_picker.dart:27
lib/features/settings/presentation/widgets/database_restore_sheet.dart:32
lib/features/workout/presentation/pages/template_edit_page.dart:164
lib/features/workout/presentation/pages/workout_active_page.dart:450

# 胶囊 22 / 26
lib/features/ai/presentation/widgets/ai_chat_input_bar.dart:106   (22)
lib/features/exercise/presentation/pages/exercise_manage_page.dart:91  (22)
lib/features/body_log/presentation/widgets/album_body.dart:29      (26)
lib/features/plan/presentation/pages/plan_list_page.dart:109       (26)
lib/features/workout/presentation/pages/workout_stats_page.dart:124,173  (26)
lib/features/workout/presentation/widgets/plan_segment.dart:37     (26)
```

**改法**

```dart
// 弹层（顶部圆角）
BorderRadius.vertical(top: Radius.circular(20))
  → BorderRadius.vertical(top: Radius.circular(AppRadius.xl))   // 24

// 胶囊（高度一半的伪圆角）
BorderRadius.circular(26)  → AppRadius.rPill                     // 999
BorderRadius.circular(22)  → AppRadius.rPill
```

> 注意：改成 `rPill` 后如果容器高度变了（例如从 52 变 44），视觉仍是胶囊，不会变形——这正是用 pill 的意义。

**验收**

```bash
grep -rn "circular(20)" lib --include="*.dart" | wc -l   # 期望 0
grep -rn "circular(2[26])" lib --include="*.dart" | wc -l # 期望 0
```

---

### T4 加载态：32 处全屏转圈

**问题**
每次切 Tab、进子页都闪一下白色 + 转圈，即使数据在 50ms 内就绪。用户感知是"卡"。

**证据（32 处，按文件）**

```
2  lib/features/workout/presentation/pages/workout_stats_page.dart
2  lib/features/settings/presentation/widgets/database_restore_sheet.dart
1  lib/features/workout/presentation/pages/{quick_start,custom_workout,workout_detail,workout_records,template_edit}_page.dart
1  lib/features/workout/presentation/widgets/{workout_log_template_picker,plan_segment,exercise_picker_sheet,active_workout_placeholder,active_workout_action_card}.dart
1  lib/features/{water/water_page,trends/trends_page,diet/diet_page,dashboard/dashboard_page}.dart
1  lib/features/settings/presentation/pages/data_management_page.dart
1  lib/features/settings/presentation/widgets/{voice_preset_tile,data_management_danger_section}.dart
1  lib/features/plan/presentation/pages/{plan_edit,plan_detail}_page.dart
1  lib/features/body_log/presentation/pages/{body_metric,body_compare,body_album}_page.dart
1  lib/features/analysis/presentation/pages/{weekly_report,monthly_compare}_page.dart
1  lib/features/ai/presentation/widgets/ai_chat_bubbles.dart
1  lib/features/ai/presentation/pages/{coach_memory,ai_persona,ai_coach_settings}_page.dart
```

**改法（分两步，先做 a）**

**a) 延迟显示（统一封装，收益最大、风险最低）**

新建 `lib/core/widgets/app_loading.dart`：

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fittrack/core/theme/app_colors.dart';

/// 延迟出现的加载指示器。
///
/// 本地 SQLite 查询通常在 50ms 内完成——直接显示转圈会让用户看到
/// "白屏闪一下"，比不显示更糟。200ms 后才出现转圈，
/// 快速路径完全无感知，慢速路径仍有反馈。
class AppLoading extends StatefulWidget {
  final Duration delay;
  const AppLoading({super.key, this.delay = const Duration(milliseconds: 200)});

  @override
  State<AppLoading> createState() => _AppLoadingState();
}

class _AppLoadingState extends State<AppLoading> {
  bool _show = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return const Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
```

替换规则：把 `const Center(child: CircularProgressIndicator())` 一律换成 `const AppLoading()`。

**b) 骨架屏（仅给三个主 Tab 做）**

`dashboard_page` / `quick_start_page` / `trends_page` 的首屏加载改为灰块骨架（`AppSkeleton`，宽高按真实卡片布局，用 `AnimatedOpacity` 呼吸）。其余页面不做骨架，只做延迟。

**验收**

```bash
grep -rn "CircularProgressIndicator" lib --include="*.dart" | wc -l
# 期望：≤3（app_loading.dart 内部 1 处 + 骨架屏实现 2 处）
```

**风险**
中。改的是加载时的视觉，不改数据流。**不要顺手把 `FutureBuilder` 改成 Riverpod**——那是 T7 之后的事，混在一起会破测试。

---

### T5 统一空态组件

**问题**
8+ 种空态写法，图标大小、文案层级、是否带引导按钮全不一样。用户在不同页面看到"空"的方式都不同。

**证据（现有写法举例）**

```
lib/features/body_log/presentation/widgets/album_body.dart:35        '还没有身体照片'
lib/features/dashboard/presentation/widgets/today_plan_card.dart:276 '还没有训练计划'（带主 CTA）
lib/features/dashboard/presentation/widgets/today_training_card.dart:81 '今天休息，好好恢复'
lib/features/exercise/presentation/pages/exercise_manage_page.dart:97 '暂无匹配动作'
lib/features/plan/presentation/pages/plan_list_page.dart:115        '还没有训练计划'（无 CTA）
lib/features/trends/presentation/widgets/weight_chart_card.dart:41   '记录 2 条以上体重后显示曲线'
lib/features/water/presentation/water_page.dart:200                 '还没有饮水记录\n点击上方「＋1 杯」开始打卡'
lib/features/settings/presentation/pages/data_management_page.dart:67 '还没有备份'
```

**改法**

新建 `lib/core/widgets/app_empty.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_spacing.dart';
import 'package:fittrack/core/theme/app_typography.dart';

/// 统一空态。
///
/// 三级结构：图标（可选）→ 一句结论 → 一句引导（可选）→ 一个动作（可选）。
/// 之前 8 种写法里，有的只有一句话、有的带按钮、图标尺寸从 32 到 64，
/// 用户在不同页面遇到"空"的方式都不一样。
class AppEmpty extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? message;
  final Widget? action;

  const AppEmpty({
    super.key,
    this.icon,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: AppRadius.rMd,
              ),
              child: Icon(icon, size: 24, color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(title,
              style: AppText.title.copyWith(fontSize: 15),
              textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(message!,
                style: AppText.bodySm,
                textAlign: TextAlign.center),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.sm),
            action!,
          ],
        ],
      ),
    );
  }
}
```

替换：8 处空态逐页替换。**注意：`title` 用原文案原样传入，不要改写**（测试锁文案的地方，例如 `today_plan_card_test` 断言 `'还没有训练计划'`）。

**验收**
- `grep -rn "还没有\|暂无" lib --include="*.dart"` 剩余命中应全部是 `AppEmpty(title: ...)` 的调用点
- 全项目空态视觉一致（图标 48 / 标题 15 / 说明 13 / 间距 24+32）

---

### T6 我的页：11 项 → 首屏 6 项 + 折叠

**问题**
11 个入口平铺在 3 个分组里，首屏只能看到 5–6 项，"隐私锁""数据管理"要滚到底。低频项和高频项（个人档案）视觉权重完全相同。

**证据** `lib/features/settings/presentation/pages/settings_page.dart`

```
分组「我的档案」（6 项）：个人档案 / 动作库 / 身体相册 / 我的形象 / 训练记录 / 饮食日记
分组「偏好设置」（3 项）：每日提醒 / 语音教练 / 隐私锁
分组「数据与关于」（2 项）：数据管理 / 关于减肥嘎
```

**目标（不删任何入口）**

```
我的档案：个人档案 / 我的形象 / 身体相册 / 动作库            ← 4 项（高频）
偏好设置：每日提醒 / 语音教练                                 ← 2 项（高频）
更多设置 ▾                                                   ← 折叠，展开后是：
    隐私锁 / 训练记录 / 饮食日记 / 数据管理 / 关于减肥嘎        ← 5 项（低频）
```

即首屏 6 项 + 1 个折叠条。

**改法**
- 新增一个 `SettingsCollapsibleSection`（可折叠分组，标题行右侧 `Icons.expand_more`，`AnimatedSize` 展开）
- 把 5 个低频项移进去，**顺序按上面列的顺序**
- 「训练记录」「饮食日记」虽是高频功能，但它们在 Tab 里已有入口，放折叠区不损失可达性

**验收**
- 首屏（375×667，不滚动）可见项数 ≥ 6
- 全部 11 个入口仍可点到（展开后）
- `test/coach_settings_layout_test.dart` 不受影响（测的是 AI 教练设置页）

**风险**
中低。只改布局不改跳转。注意折叠状态不要持久化（避免用户困惑"我的设置项怎么没了"）。

---

### T7 饮食页拆分：892 行 → 4 个文件

**问题**
单文件 892 行，含 4 个 inline Widget 类 + 2 个数据方法，改任何一处都要滚动很久，且违反项目「Page ≤300 行」纪律。

**证据** `lib/features/diet/presentation/pages/diet_page.dart`

```
:46   build()                    ← 页面骨架
:176  _mealChip()                ← 餐次筛选 chip
:198  _buildMealCards()          ← 三餐卡片（1 个方法 ~150 行）
:347  _loadDay()                 ← 数据加载
:592  build()                    ← class _CalorieSummaryCard
:697  build()                    ← class _WeeklyDeficitChart
:743  build()                    ← class _DietDayData（数据类）
:855  _loadWeek()                ← 周缺口加载
```

**目标结构**

```
diet_page.dart                          ≤300 行（只剩页面骨架 + 状态）
widgets/meal_cards.dart                 (三段卡片 + 空餐次)
widgets/calorie_summary_card.dart       (_CalorieSummaryCard)
widgets/weekly_deficit_chart.dart       (_WeeklyDeficitChart)
widgets/diet_day_data.dart              (_DietDayData 数据类 + _loadDay/_loadWeek)
```

**改法（必须是纯搬运）**

1. 逐个类剪切到新文件，`private class` 改 `public class`（`_CalorieSummaryCard` → `CalorieSummaryCard`）
2. 只改可见性，**不改任何逻辑**，不要顺手重构
3. 每搬一个跑一次 `bash scripts/check.sh`
4. 最后确认 `diet_page.dart` ≤300 行

**验收**
```bash
wc -l lib/features/diet/presentation/pages/diet_page.dart   # ≤300
bash scripts/check.sh                                        # 必须全绿
```

**风险**
低（纯搬运），但**不要顺手把 `FutureBuilder` 改成 Riverpod**——那会让 9 个文件的改造混在一起。`FutureBuilder` 的替换单独开一个任务（不在本清单内）。

---

### T8 硬编码颜色归位：22 处

**证据**

```
lib/core/theme/app_theme.dart:24    primaryContainer: Color(0xFFFFE7C2)   ← 应进 AppColors
lib/core/theme/app_theme.dart:36    shadow: Color(0x0F000000)             ← 可保留（透明度常量）
lib/core/theme/app_theme.dart:172,174,178  Color(0xFFEFE7DE) 重复 3 次    ← 应进 AppColors.divider
lib/features/workout/presentation/pages/workout_detail_page.dart:554  Color(0xFF1A1A2E)  ← 深色背景，确认用途后进令牌
lib/features/workout/presentation/widgets/template_cards.dart:39-81   14 处色阶表  ← 应抽到独立 palette 文件
lib/features/workout/presentation/widgets/template_meta_chips.dart:32 Color(0xFF8A8F98) ← 改用 AppColors.textTertiary
```

**改法**

1. `app_colors.dart` 新增：
   ```dart
   /// 分隔线 / 网格线（现有 3 处硬编码统一）
   static const Color divider = Color(0xFFEFE7DE);
   /// 主色的容器态（chip 选中底、强调块）
   static const Color primaryContainer = Color(0xFFFFE7C2);
   ```
2. 替换 3 处 `Color(0xFFEFE7DE)` → `AppColors.divider`
3. `template_cards.dart` 的 14 处色阶抽到 `lib/features/workout/presentation/widgets/template_palette.dart`：
   ```dart
   /// 模板卡色阶：类型（力量橙/有氧蓝）× 难度（入门/中阶/高阶明度）
   ///
   /// 色相只有两个，都取自品牌色板；难度只控明度，不换色相。
   /// 这个表被 test/template_filter_fix_test.dart 锁定
   /// （同类型不同难度必须不同色、不同类同难度必须不同色），
   /// 改值可以，改"区分关系"不行。
   abstract final class TemplatePalette {
     static const strengthEntry = Color(0xFFFF8A00);
     ...
   }
   ```
4. `template_meta_chips.dart:32` 的 `Color(0xFF8A8F98)` → `AppColors.textTertiary`

**验收**

```bash
grep -rn "Color(0x" lib --include="*.dart" | grep -v "app_colors.dart" | grep -v "template_palette.dart" | wc -l
# 期望：≤2（app_theme 的 shadow 与 workout_detail 的深色背景，需说明）
```

---

### T9 图标尺寸：8 档 → 3 档

**现状**

```
56 处 size: 18      ← 行内图标（列表 trailing、按钮内）
39 处 size: 16      ← 行内小图标
37 处 size: 20      ← 导航、AppBar
 9 处 size: 14
 7 处 size: (空)
 6 处 size: 13
 6 处 size: 12
 5 处 size: 22
 5 处 size: 15
```

**目标（3 档）**

| 档 | 尺寸 | 用途 |
|---|---|---|
| `AppIcon.sm` | **16** | 行内小图标、状态点、chip 内 |
| `AppIcon.md` | **20** | 按钮内、列表 trailing、AppBar |
| `AppIcon.lg` | **24** | 强调、空态、导航选中 |

**改法**

在 `app_spacing.dart` 里加（或新建 `app_icon.dart`）：

```dart
abstract final class AppIcon {
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
}
```

替换映射：`12/13/14/15/18 → 16`，`22 → 20`，`24 保留`。**60+ 处 `size: 18` 是最大的统一收益**（18 和 16 视觉差别极小，但混用会显得粗糙）。

**验收**
```bash
grep -rho "size: [0-9]*" lib --include="*.dart" | sort -n | uniq -c
# 期望：只有 16 / 20 / 24 三档占多数（其余为头像、插图等特殊尺寸，需白名单说明）
```

---

### T10 分隔线：29 处 → 1 种写法

**现状**

```
Divider(                    23 处
Container(height: 1, ...)    6 处
```

两种写法在视觉上差 0.5px（`Divider` 受 `dividerTheme` 影响，`Container(height:1)` 是硬 1px）。

**目标**
统一用 `Divider`（受 `dividerTheme` 控制，改主题一处生效）。

**改法**

```dart
// 前
Container(height: 1, color: AppColors.border)
// 后
const Divider(height: 1, color: AppColors.border)
```

注意：`Divider` 有默认 `space`（8），会撑高。若原来是 `Container(height:1)` 紧贴在两个区块之间，改用 `Divider(height: 1)` 即可（`height` 参数控制占位）。

**验收**
```bash
grep -rn "Container(height: 1" lib --include="*.dart" | wc -l   # 期望 0
```

---

## 3. 执行顺序（按风险从低到高）

| 批次 | 项 | 预计改动量 | 风险 | 说明 |
|---|---|---|---|---|
| **第 1 批** | T1 + T2 + T3 | 139 + 26 + 13 处 | 低 | 纯数值替换，零语义变化，可一次提交或拆 3 次 |
| **第 2 批** | T10 + T9 + T8 | 40 + 80 + 22 处 | 低 | 同样是替换，但需要白名单判断 |
| **第 3 批** | T4(a) 延迟加载 | 32 处 | 中低 | 新增组件 + 替换，需目视验证不闪 |
| **第 4 批** | T5 空态统一 | 8 处 | 中 | 文案必须逐字保留 |
| **第 5 批** | T6 我的页折叠 | 1 个页面 | 中 | 新增折叠组件 |
| **第 6 批** | T7 饮食页拆分 | 892 行 → 5 文件 | 中（纯搬运） | 每搬一个跑一次门禁 |
| **第 7 批** | T4(b) 骨架屏 | 3 个页面 | 中高 | 涉及首屏布局，需真机看 |

每批结束必须：`bash scripts/check.sh` 全绿 + 真机装一次（见 §4）+ 单独推送。

---

## 4. 验收与真机验证

### 4.1 门禁

```bash
cd /e/fittrack
export NO_PROXY="127.0.0.1,localhost" HTTP_PROXY= HTTPS_PROXY= http_proxy= https_proxy=
bash scripts/check.sh
# 期望：No issues found! + 1463 测试全过 + "OK — 全部通过，可以提交"
```

**注意**：本批改造不新增/不修改测试。如果测试失败了，说明改到了行为，**不要改测试来迁就代码**，而要回退该处改动。

### 4.2 真机（vivo V2329A，无线调试已配对）

```bash
export PATH="/c/Users/Administrator/AppData/Local/Android/sdk/platform-tools:$PATH"
FLUTTER=/d/dev/flutter/bin/flutter.bat

# 1) 构建（必须带 --build-number，且要大于手机当前值）
$FLUTTER config --jdk-dir="D:\dev\jdk-17.0.20.1+1"
$FLUTTER build apk --debug --build-number <N+1>

# 2) 连接 + 安装必须同一条命令（沙箱会清理 adb daemon）
adb connect <手机IP:端口> && adb -s <手机IP:端口> install -r build/app/outputs/flutter-apk/app-debug.apk

# 3) 手机必须亮屏且已解锁，否则安装确认框弹不出来 →
#    INSTALL_FAILED_ABORTED: User rejected permissions

# 4) 截图自检
adb -s <手机IP:端口> exec-out screencap -p > qa-check.png
```

> 手机上的 build number 已经到 **4040**。每次构建必须 `--build-number` 递增（vivo 安装器会忽略 `-d` 允许降级参数）。最好同时把 `pubspec.yaml` 的 `version: 2.8.1+2033` 改成 `+4041` 起，避免以后每次都要带参数。

### 4.3 每批的目检要点

| 批次 | 看什么 |
|---|---|
| 第 1 批 | 卡片圆角是否统一；小字是否变大且**没有被裁**；弹层底部圆角 |
| 第 2 批 | 图标大小是否统一；分隔线是否有"双线"或"断开" |
| 第 3 批 | 切 Tab 是否还闪白；慢页面（趋势、周报）是否仍能看到转圈 |
| 第 4 批 | 8 个空态页面的视觉是否一致；文案是否**一字未改** |
| 第 5 批 | 我的页首屏能否看到 6 项；折叠展开后 11 项齐全 |
| 第 6/7 批 | 饮食页布局与拆分前**像素级一致**（拆分不应改变视觉） |

---

## 5. 已明确不做

| 项 | 原因 |
|---|---|
| 无障碍（Semantics / semanticLabel / textScaler） | 用户明确本期不做 |
| `FutureBuilder` → Riverpod | 涉及 9 个文件的数据流重构，与视觉改造混做会失控 |
| 2026-12-10 版 UI 审计里的「趋势页 8 卡→4 卡」 | 已完成（`ef573a9`） |
| 模板卡结构 | 已完成（`ec0d858`，信息上封面 + 104×44 窄按钮） |
| 配色语义调整 | 已被测试锁定，且属于品牌决策 |

---

## 6. 附：一次性自查脚本

放到 `scripts/ui-audit.sh`，改完任何一批后跑一遍对比：

```bash
#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
echo "字号种类:      $(grep -rho 'fontSize: [0-9.]*' lib --include='*.dart' | sort -u | wc -l)  (目标 7)"
echo "<12px 处数:    $(grep -rho 'fontSize: [0-9.]*' lib --include='*.dart' | sed 's/fontSize: //' | awk '$1+0 < 12.0' | wc -l)  (目标 0)"
echo "圆角种类:      $(grep -rho 'circular([0-9.]*)' lib --include='*.dart' | sort -u | wc -l)  (目标 6)"
echo "circular(14):  $(grep -rn 'circular(14)' lib --include='*.dart' | wc -l)  (目标 ≤2)"
echo "转圈:          $(grep -rn 'CircularProgressIndicator' lib --include='*.dart' | wc -l)  (目标 ≤3)"
echo "硬编码色:      $(grep -rn 'Color(0x' lib --include='*.dart' | grep -v app_colors | grep -v template_palette | wc -l)  (目标 ≤2)"
echo "分隔线(Container): $(grep -rn 'Container(height: 1,' lib --include='*.dart' | wc -l)  (目标 0)"
echo "FutureBuilder: $(grep -rln 'FutureBuilder' lib --include='*.dart' | wc -l)  (本期不改)"
```

---

**文档结束。** 有任何一项在本项目里"改了会破测试"的情况，优先回退该项并在 commit message 里记录原因，不要改测试来迁就。
