# 减肥嘎 UI 设计审计报告

> 审计对象：`lib/` 全量演示层（279 个 Dart 文件）
> 审计日期：2026-12-10
> 版本：2.8.1+2033
> 方法：源码静态扫描（grep 量化）+ 逐文件人工阅读（首页 / 训练 / 趋势 / 我的 / 计划 / 分析）
> 说明：本报告不含截图对比（仓库内无 App 运行时截图），所有结论均可通过文中给出的 grep 命令在本地复现。

---

## 0. 体检总表

| 维度 | 评分 | 一句话结论 |
|---|---|---|
| 色彩体系 | 8.0 / 10 | 全站唯一色源，对比度已手算，做得比多数项目好；扣分在「淡色靠 alpha 临时调」 |
| 排版体系 | 3.0 / 10 | **29 种字号，152 处 ≤11px，含 8.5/9.5/10.5 半像素值** —— 没有阶梯 |
| 间距体系 | 3.5 / 10 | **71 个间距值**，一张卡内 7 种垂直间距，无 4/8 栅格 |
| 圆角体系 | 4.0 / 10 | **22 种圆角**，同一列表内卡片 14 与 16 并存 |
| 组件复用 | 3.0 / 10 | `core/widgets` 仅 3 个组件 vs **135 处自绘 BoxDecoration 卡片** |
| 信息架构 | 5.0 / 10 | Tab 命名与内容错位；首屏主角是角色不是任务 |
| 交互反馈 | 5.5 / 10 | 加载态两套语言（7 处全屏转圈 / 2 处骨架屏）、死入口 |
| 无障碍 | 2.0 / 10 | **0 个 Semantics、0 个 semanticLabel、0 处字体缩放适配** |
| 数据可视化 | 6.0 / 10 | y 轴动态截断放大波动；无目标线 / 起始基线 |

**综合 4.6 / 10** —— 底层色板是好的，但缺少「系统」这一层：所有页面都在用一次性数值手绘，导致视觉碎片化和不可维护。

---

## 1. 排版：没有阶梯，这是最严重的问题

### 证据

```bash
grep -rho "fontSize: [0-9.]*" lib --include="*.dart" | sed 's/fontSize: //' | sort -u | wc -l
# → 29
```

29 个唯一字号：`8.5 9 9.5 10 10.5 11 11.5 12 12.5 13 13.5 14 14.5 15 16 17 18 20 22 25 26 30 32 36 40 52 56 62`

分布（出现次数）：

| 字号 | 次数 | 判定 |
|---|---|---|
| 12 | 77 | 正文/说明主力 |
| 11 | 62 | 偏小 |
| 10 | 46 | **过小** |
| 13 | 37 | 可用 |
| 10.5 | 22 | **半像素 + 过小** |
| 11.5 | 19 | 半像素 |
| 9 / 9.5 | 19 | **不可读** |
| 8.5 | 3 | **不可读** |
| 12.5 / 13.5 / 14.5 | 15 | 半像素 |

**152 处 ≤11px**（占全部文本声明的 ~42%）。

### 为什么这是硬伤

1. **中文 <12px 的笔画会糊**：10px 的中文（如「今天 · 周三」「已减 3.2 斤」）在 375dp 宽 + 2.75x DPR 下，单字仅 27.5 物理像素，横画只有 1-2px，屏幕上一片灰糊。
2. **半像素字号会落在非整数逻辑像素上**：`10.5 / 11.5 / 12.5 / 13.5 / 14.5` 在 Flutter 里乘 DPR 后产生亚像素基线，Android 的 text rendering 不做子像素定位 → 边缘发虚，且不同机型表现不同。
3. **层级失效**：10 / 10.5 / 11 三档肉眼无差别。用户无法通过字号判断"哪个是标题、哪个是辅助说明"，只能靠位置猜。这是层级系统崩溃，不是细节问题。
4. **不可维护**：改一次"卡片说明文字大一点"要动 152 处。

### 典型现场（`today_plan_card.dart`）

- L382 `_kickerStyle` → `fontSize: 10`（"今天 · 周三"）
- L388 `_subStyle` → `fontSize: 10.5`（"4 个动作 · 12 组 · 约 45 分钟"）
- L432 动作名 → `fontSize: 11.5`
- L440 动作参数 → `fontSize: 10.5`
- L640 "今天已练 N 次" → `fontSize: 10.5`
- L688 记录 chip → `fontSize: 11.5`
- L821 迷你 chip → `fontSize: 11.5`
- L193 休息日标题 → `fontSize: 14.5`
- L233 "让肌肉长一长" → `fontSize: 12.5`
- L125 计划名 → `fontSize: 17`

一张卡里 **8 档字号**，且 10.5 与 11.5 交替出现——没有任何一条规则能解释为什么"动作参数"是 10.5 而"动作名"是 11.5。

### 修复：6 级台阶（+1 个例外档）

| Token | 字号 | 行高 | 字重 | 用途 |
|---|---|---|---|---|
| `caption` | 12 | 1.4 | 500 | 最小信息：日期、单位、"约 X 分钟" |
| `bodySm` | 13 | 1.5 | 400 | 卡片说明、副标题 |
| `body` | 15 | 1.55 | 400 | 正文、列表主文本 |
| `title` | 17 | 1.35 | 600 | 卡片标题、页面内分节标题 |
| `subtitle` | 20 | 1.3 | 600 | AppBar 标题、大数字说明 |
| `headline` | 26 | 1.2 | 700 | 核心数字（体重、减重斤数） |
| `display` | 40 | 1.1 | 700 | 训练计时、成就页大数字（例外档） |

**硬性规则：禁止 12 以下、禁止 .5 结尾。** 现状里 152 处 ≤11px 全部上收到 12（`caption`），视觉密度损失用「字距 letterSpacing 0.2 + 色彩 textSecondary」补回来，不要用缩小字号换密度。

---

## 2. 间距：71 个值，没有栅格

### 证据

```bash
grep -rhoE "(height|width|top|bottom|left|right|horizontal|vertical|all): ?[0-9.]+" lib --include="*.dart" | grep -oE "[0-9.]+$" | sort -n -u | wc -l
# → 71
```

`SizedBox(height:)` 出现频次前 10：`8(65) 12(55) 10(40) 4(37) 6(35) 14(33) 16(31) 2(29) 18(26) 20(19)`

其中 `10 / 14 / 18 / 2 / 6` 全是 8 栅格的破坏者。同一张 `today_plan_card` 训练日卡片的垂直间距序列：

`6 → 5 → 12 → 14 → 12 → (divider) → 10`

七个间距，没有公约数。这不是"设计"，是七次独立的手工微调。

### 页面级边距也不统一

| 页面 | ListView padding |
|---|---|
| 首页 dashboard | `fromLTRB(20, 14, 20, 120)` |
| 训练 quick_start | `fromLTRB(16, 4, 16, 24)` |
| 趋势 trends | `fromLTRB(16, 6, 16, 24)` |
| 我的 settings | `fromLTRB(16, 6, 16, 28)` |

**左右 20 vs 16**：切 Tab 时内容边界会横向跳 4px。**底部 120 vs 24**：首页多留了 96px 空白（原本可能是给 FAB 留的，但训练页已经没有 FAB 了）。

### 修复：4pt 栅格，只允许 7 档

`4 / 8 / 12 / 16 / 20 / 24 / 32`（`0` 除外）

- 卡片内 padding：`16`（现为 13/15/14/12 四种）
- 卡片间距：`12`
- 分节间距：`24`
- 页面左右边距：**全局统一 `16`**（首页 20 → 16）
- 图标与文字：`8`（现为 4/6/9/10 混用）

---

## 3. 圆角：22 种，且主题与实际不一致

### 证据

```bash
grep -rho "circular([0-9.]*)" lib --include="*.dart" | sort | uniq -c | sort -rn
```

`10(39) 12(30) 14(27) 8(26) 20(11) 2(10) 6(8) 16(6) 3(5) 26(5) 4(4) 9(3) 5(3) 17(3) 22(2) 11(2) 99 24 18 13 7`

### 更严重的是：同一条列表里卡片圆角不同

- `app_theme.dart` L55：`cardTheme` 圆角 **14**
- `today_plan_card.dart` L375：自绘 Container 圆角 **16**
- `photo_compare_card.dart` L31：用 `Card` → **14**
- `companion_card.dart` L24：用 `Card` → **14**

趋势页连续 6 张卡（Companion / GoalProgress / WeightTimeline / WeightChart / Story / EffectAnalysis）全是 14，回头到首页的"今日训练"是 16 —— 用户滑上滑下时，圆角在 14↔16 之间无规律跳动。这是最容易被"感觉到但说不出口"的一类不一致。

### 修复：4 级 + pill

| Token | 值 | 用途 |
|---|---|---|
| `radiusSm` | 8 | chip、小标签、输入框内元素 |
| `radiusMd` | 12 | 按钮、次级容器 |
| `radiusLg` | 16 | **所有卡片（统一到这个）** |
| `radiusXl` | 24 | 底部弹层、dialog |
| `radiusPill` | 999 | 徽章、segmented |

`2 / 3 / 4 / 5 / 6 / 9 / 11 / 13 / 17 / 18 / 22 / 26` 全部淘汰——这些小数值毫无视觉意图，只是"随手写的"。

---

## 4. 语义淡色靠 alpha 临时调（141 处）

```bash
grep -rn "withOpacity\|withAlpha\|withValues" lib --include="*.dart" | wc -l  # → 141
```

`withAlpha` 值分布：`26(16) 32(15) 30(10) 28(8) 20(6) 18(3) 14(4) 24(5) 36 40 46 60 70 80 90 110 120 140 160 200...`

`primary.withAlpha(24)` vs `withAlpha(26)` vs `withAlpha(30)` vs `withAlpha(32)` —— **四种几乎相同的淡橙底**，肉眼不可辨，但维护上要改四遍。更麻烦的是：品牌主色一动，这 141 处混合结果全部偏色，而且没人知道每个 alpha 当初为什么这么定。

### 修复：定义语义淡色，禁止对品牌色做 alpha 运算

```dart
// 语义容器色（已按浅底算好，直接铺色即可）
static const Color primarySoft   = Color(0xFFFFF3E0); // 橙色淡底
static const Color successSoft   = Color(0xFFE9F9EF);
static const Color infoSoft      = Color(0xFFE6F4FE);
static const Color analysisSoft  = Color(0xFFF3ECFE);
static const Color dangerSoft    = Color(0xFFFDECEC);
static const Color neutralSoft   = Color(0xFFF1ECE6); // = surfaceAlt
```

允许 alpha 仅限两类：**overlay/遮罩**、**图片渐变**。其余一律用语义软色。

---

## 5. 命名误导：24 处 `_green` 指向橙色

```bash
grep -rn "_green = AppColors.primary" lib --include="*.dart" | wc -l  # → 24
```

出现在 `greeting_header.dart` L36、`companion_card.dart` L24、`settings_page.dart` L21、`weight_chart_card.dart` L12、`story_cards.dart`、`photo_compare_card.dart`（这里 `_green` 还同时指 `AppColors.success`）等。

这是深色主题 v3 时代的遗留（当时主色偏绿），切浅色主题后变量名没改。**后果不是审美问题，是协作事故**：任何新人看到 `_green` 会以为在调绿色强调，一改就把整站主色改了。

修复成本极低：全局重命名为 `_brand` / `_accent`，或直接删掉这些局部别名、统一用 `AppColors.primary`。

---

## 6. 信息架构：Tab 命名与内容错位

### 现状

| Tab | Label | 路由 | 图标 | 实际内容 |
|---|---|---|---|---|
| 1 | **计划** | `/` | `today_outlined / today` | 问候 + 角色 + 今日训练 + 照片对比 |
| 2 | **训练** | `/workout` | `fitness_center` | 分段「**计划** \| 模板」 |
| 3 | 趋势 | `/trends` | `show_chart / trending_up` | 角色卡 + 目标 + 图表 + 周报入口 |
| 4 | 我的 | `/profile` | `person` | 设置 |

三处语义打架：

1. 用户点「**计划**」，看到的是卡通角色和问候——不是计划。
2. 用户点「**训练**」，第一眼看到的是「**计划**」分段——那"计划"到底在哪？
3. 首页的"今日训练"卡里还有一个「查看计划」链接 → 同一个词出现在三个层级。

### 修复

- Tab 1 改名 **「今日」**（图标 `today` 与之匹配，无需换图标），语义 = 今天要做什么。
- 训练页分段 `计划 | 模板` → **`跟计划 | 我的模板`**，去掉与 Tab 名冲突的裸"计划"。
- 首页卡片内的「查看计划」→ **「计划详情」**。

### 附：图标不成对

```dart
NavigationDestination(icon: Icon(Icons.show_chart), selectedIcon: Icon(Icons.trending_up), ...)
```

其余三个 Tab 都是 `xxx_outlined → xxx`（线框到实心），只有趋势是「折线图 → 上升箭头」两套完全不同的形状。切换时的形变幅度远大于其他三个，视觉上像另一个控件。

---

## 7. 首屏：主角是角色，不是"今天练什么"

### 高度预算（375 × 812）

| 区块 | 高度 |
|---|---|
| 状态栏 SafeArea | 44 |
| ListView top padding | 14 |
| SickDayBanner（不生效时） | 0 |
| 间隙 | 10 |
| GreetingHeader（46 头像 / 三行文本，取最大） | **64** |
| 间隙 | 10 |
| **角色卡**（`height: 195` + 上下 18×2 padding） | **231** |
| 间隙 | 14 |
| **小计（卡片起始 y）** | **377** |
| 可用给内容（812 − 377 − 底部导航 80） | **355** |

`TodayPlanCard` 训练日形态实测堆叠：`top 13 + 顶行 15 + 6 + 计划名 20 + 5 + 摘要 15 + 12 + 动作预览 39 + 14 + CTA 46 + 12 + divider 1 + 10 + 记录行 36 + bottom 12 ≈ 257`，即卡片止于 **y≈634**。

812 机型：导航从 y=732 起，卡片 634 止 → **完整可见**（余 98px，照片对比卡露出一点）。

**但 720 / 667 机型（大量安卓中端机、iPhone SE）**：
- 720：导航从 y=640 起 → 卡片 634 止，**刚好 6px 余量**，一张不差
- 667：导航从 **y=587** 起，而卡片止于 634 → **被抢走 47px**。CTA 本体（y 517–563）还看得见，但**记录行（记体重 / 拍照，y 586–622）整行落在导航之下**

也就是说：**在小屏设备上，「开始训练」能点，但每日打卡入口（记体重 / 拍照）看不见**——而这恰好是决定日活的两个动作。这是把情感化元素（角色）的权重排在核心任务之上所付的代价。

### 修复（不改角色，只改预算）

1. 角色 `height: 195 → 150`，卡片上下 padding `18 → 12`：省 **81px**
2. 问候区与角色卡合并为一个视觉块（头像 46 → 36 并并入标题行，删掉独立间距）：省 **18px**
3. 照片对比卡改为**条件渲染**：只在"已有 ≥2 张照片"或"今天还没拍照"时出现。当前 0 张照片时它也占一张整卡，纯占位。
4. 训练日卡片的动作预览默认收起为**单行摘要**（现为两条），展开后才铺开：省 **21px**

合计省下 **~120px**：667 机型上卡片起于 y=296、止于 547，距导航上沿 40px 余量，记录行完整可见，并露出下一张卡的边缘给出滚动意图。

---

## 8. 页面顶部结构不一致

首页是唯一**没有 AppBar** 的 Tab：

```dart
// dashboard_page.dart L192
return SafeArea(bottom: false, child: ListView(padding: ...));
```

其他三个都是 `Scaffold(appBar: AppBar(title: Text('...'), centerTitle: false))`。

后果：从首页切到趋势，内容整体下移 56px 并被标题栏覆盖；滚动时首页没有吸顶区、其他页有。用户感知是"这两个页面不属于同一个 App"。

### 两种修法（二选一，别混）

- **A（推荐）**：首页加同样的 `AppBar(title: Text('今日'))`，保留左侧标题。代价：首屏再少 56px——所以必须配合 §7 的瘦身一起做。
- **B**：四个 Tab 全部去掉 AppBar，改自定义大标题（滚动时收缩）。代价：工作量大，但更现代（iOS Large Title 风格），也最省首屏。

无论选哪种，**左右边距必须统一到 16**。

---

## 9. 触控目标：多处低于 44dp

| 组件 | 文件 | 尺寸 | 问题 |
|---|---|---|---|
| `_GhostCta` | today_plan_card L516 | 高 **38** | < 44 |
| `_MiniChip` | today_plan_card L792 | 高 **36** | < 44 |
| `_RecordChip` | today_plan_card L667 | 高 **36** | < 44 |
| 照片卡「看对比」 | photo_compare_card L78 | 52 × 64，文字 **9px** | 文字不可读 |

Material 规范 48dp、Apple HIG 44pt。这三个是全站点击频次最高的元素（记体重 / 拍照 / 开练），却最小。

修复：`_MiniChip` / `_RecordChip` → **44**（可用 `constraints: BoxConstraints(minHeight: 44)` 而不改视觉高度，靠 InkWell 扩展热区——但既然要改，直接 44 更省心）；`_GhostCta` → **44**。

---

## 10. 数据可视化：y 轴截断放大波动

```dart
// weight_chart_card.dart L68
final padding = ((maxW - minW) * 0.2).clamp(0.2, 2.0);
minY: minW - padding,
maxY: maxW + padding,
```

y 轴始终贴住数据范围。用户 1.5kg 的正常水分波动，会被拉满整张 180px 的图 —— 看起来像瀑布式暴跌暴涨。**对一个减脂 App 来说，这是设计层面的心理误导**：用户会因为"昨天涨了 0.4 斤"看到一条垂直上升的陡线而焦虑。

另外两个缺口：

1. **没有目标线**：`GoalProgressCard` 有目标数字，图表里没有对应水平线，用户无法在图上看到"离目标多远"。
2. **没有起始基线**：看不到"从起点到现在"的整段进度。
3. **涨跌同色**：曲线固定用 `AppColors.primary`（橙，中性语义）。中国用户语境里体重下降是好事，应正向色（`success`），上涨用 `danger`。

修复：

```dart
// y 轴最小跨度 5kg，避免小波动被放大成瀑布
final span = (maxW - minW).clamp(5.0, 999.0);
final center = (maxW + minW) / 2;
minY: center - span / 2 - 0.5,
maxY: center + span / 2 + 0.5,
// + ExtraLinesData 画目标线（dashArray）与起始基线（textSecondary，虚线）
```

---

## 11. 状态反馈：两套加载语言，错误页硬编码 7 遍

### 加载

```bash
grep -rln "loading: () => const Center(child: CircularProgressIndicator())" lib | wc -l  # → 7
grep -rln "Shimmer" lib | wc -l  # → 2（plan_list / exercise_manage）
```

7 个页面（首页 / 趋势 / 训练 / 计划 / …）用**全屏居中转圈**，只有 2 个页面用骨架屏。项目里明明有 `core/widgets/shimmer.dart`。

问题：全屏转圈会让"有数据但查询稍慢"的页面变成空白+转圈，然后突然整屏填充 —— 视觉跳动（layout shift）比骨架屏难受得多，且丢掉了上下文。

修复：**所有首屏/列表页统一骨架屏**（结构镜像真实卡片），转圈仅保留给"用户主动触发的短操作"（按钮内 loading）。

### 错误

同样一段代码被复制了 7 次：

```dart
error: (e, _) => Center(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('加载失败'),
      const SizedBox(height: 8),
      TextButton(onPressed: () => ref.invalidate(xxxProvider), child: const Text('重试')),
    ],
  ),
),
```

没有图标、没有原因、没有兜底出口（比如"去数据管理页恢复备份"）。应抽 `AppErrorState(message, onRetry, onHelp)`。

### 空态

"我的模板"空态、图表空态（"记录 2 条以上体重后显示曲线"）、照片空态、训练记录空态——四套各写各的图标尺寸与文案语气。应抽 `AppEmptyState(icon, title, hint, action)`。

### 死入口

- `trends_page.dart` L78-88：**「减脂战报」** 在列表里和真功能完全同权重（同样的 InfoLinkCard），点下去只是 `SnackBar('减脂战报即将上线')`。
- `weekly_report_page.dart` L164：同样的 SnackBar。

对用户来说这是"点了没反应"的挫败点。修复：未上线功能**不要出现在功能列表里**（或加 `内测` 角标并置灰）。占位入口宁可没有，也不要假按钮。

---

## 12. 无障碍：目前是 0 分

```bash
grep -rn "Semantics("        lib | wc -l  # → 0
grep -rn "semanticLabel"     lib | wc -l  # → 0
grep -rn "textScaler\|textScaleFactor" lib | wc -l  # → 0
grep -rn "Tooltip("          lib | wc -l  # → 1
```

具体缺口：

1. **所有图片无语义**：角色立绘、身体照片（`Image.file`）、头像，TalkBack 读到的只有"图片"。身体照片是隐私内容，更应有中性标签（"身体照片，11 月 3 日"）。
2. **纯图标按钮无标签**：全站只有 2 个 `IconButton` 带 tooltip，其余靠图标猜。
3. **字体缩放全面失效**：29 种硬编码 `fontSize` + 31 处 `height: 30~39` 固定容器 + 大量 `maxLines: 1`。系统字体调到 1.3x，卡片内的「今天已练 2 次」「约 45 分钟」会被裁掉半行。
4. **对比度个别不达标**：`_PrimaryCta` 的 trailing 用 `AppColors.onPrimary.withAlpha(170)`（L497），橙色底上约 **2.6:1**，低于 4.5:1。`AppColors` 里认真算过大部分组合，唯独这里是用 alpha 现调的。
5. **动效无 reduceMotion 判断**：首页每 30s 自动播一次角色动作（`dashboard_page.dart` L131），没有检查 `MediaQuery.disableAnimations`。前庭敏感用户关不掉。

修复清单（按成本排序）：

- 图片加 `semanticLabel`：30 分钟
- 图标按钮加 `tooltip`：1 小时
- 10.5/11.5 归并 + `caption` 最小 12：连带解决一半缩放溢出
- 关键卡片改用 `Flexible`/`minHeight` 而非固定 `height`：半天
- 首页自动播放加入 `MediaQuery.of(context).disableAnimations` 判断：10 分钟

---

## 13. 工程结构对设计的反噬（根因）

| 事实 | 数字 |
|---|---|
| 自绘卡片（`BoxDecoration`） | **135 处** |
| 共享组件（`core/widgets`） | **3 个**（info_link_card 76 行 / shimmer 109 / timer_card 79） |
| 单文件最大（演示层） | `workout_active_page` 998 行、`diet_page` 874、`today_plan_card` 839 |
| 带 AppBar 的页面 | 31 个，各写各的 actions |

**这是所有视觉碎片化的根源**：没有卡片组件 → 每张卡自己写 `Container + BoxDecoration + padding` → 每处数值独立漂移 → 圆角 14/16 并存、间距 7 种并存。

设计系统不是"写一个 app_colors.dart"就完成的。**系统 = 令牌 + 组件**，目前只有前半。

建议新建 `lib/core/ui/`：

```
lib/core/ui/
  app_card.dart        // 唯一卡片外壳：圆角 16 / padding 16 / 可选 onTap / 可选 border
  app_section.dart     // 分节标题 + 间距
  app_chip.dart        // 状态 chip（替代 _MiniChip / _RecordChip / template_meta_chips）
  app_button.dart      // primary / ghost / text 三型，统一 44 高
  app_loading.dart     // 骨架屏（替代 7 处全屏转圈）
  app_empty.dart
  app_error.dart
  app_stat.dart        // 大数字 + 单位 + 说明（体重/减重/目标复用）
```

---

## 14. 其他逐条速记

| 位置 | 问题 | 修复 |
|---|---|---|
| `settings_page.dart` L199 | 「关于减肥嘎」硬编码 `v1.2.0`，实际 2.8.1 | 读 `package_info_plus` 或 `pubspec` 注入 |
| `settings_page.dart` L17 注释 | 注释写"A → 外观 → 隐私 → 数据"，但代码里**没有"外观"分区** | 要么补上，要么改注释 |
| `app.dart` L205 / `providers.dart` L230 | `initThemeMode()` 忽略传入的 `themeMode`，恒设 `ThemeMode.light`；DB 里存了 `themeMode` 字段 | 死配置：要么实现深色，要么删字段，别留半截 |
| `greeting_header.dart` L138 | 徽章描边 `width: 0.8` | <1 的描边在 3x 屏上可能不渲染 → 改 1 |
| `today_plan_card.dart` L419 | 动作前的小圆圈 13×13（未完成状态指示） | 在 1.5px 描边下几乎不可见，改 16×16 |
| `photo_compare_card.dart` L83 | 「看对比」9px 加粗 | 改 12px |
| `quick_start_page.dart` L114 | 分段 label 硬写 `fontSize: 12` | 用 `caption` token |
| 全站 | 图标尺寸 13/14/15/16/17/18 六种 | 收敛到 16/20/24 三档 |

---

## 15. 优先级路线图

### P0 —— 纯令牌化，零视觉风险（1~2 天）

1. 新增 `app_spacing.dart` / `app_typography.dart` / `app_radius.dart`（代码见 §16）
2. 字号归并：29 → 7；**≤11px 全部上收到 12**
3. 圆角归并：22 → 4；`Theme.cardTheme` 与自绘卡片统一 16
4. 页面左右边距统一 16；首页底部 120 → 24
5. 触控目标 `<44` 的三处补齐
6. 删掉「减脂战报」死入口；版本号改读真实版本
7. `_green` → `_brand` 全局重命名（24 处）

### P1 —— 结构与体验（3~5 天）

8. 首屏重排：角色 195→150、问候合并、动作预览收单行、照片卡条件渲染（目标：667 机型记录行完整露出）
9. Tab 1 改名「今日」；训练页分段改「跟计划 | 我的模板」
10. 首页补顶部结构（AppBar 或自定义大标题，二选一）
11. 抽 `AppLoading / AppError / AppEmpty`，替换 7 处转圈与 7 处硬编码错误页
12. 体重图：y 轴最小跨度 5kg + 目标线 + 起始基线 + 涨跌语义色

### P2 —— 系统化与合规（1~2 周）

13. `core/ui` 组件库抽取，135 处自绘卡片收敛到 `AppCard`
14. 无障碍三件套：`semanticLabel` / 图标 `tooltip` / 关键页 `textScaler` 适配
15. 深色主题：实现或删除 `themeMode` 字段（当前是死配置）
16. 动效 reduceMotion 适配

---

## 16. 附录：可直接落地的令牌代码

### `lib/core/theme/app_spacing.dart`

```dart
/// 间距唯一来源：4pt 栅格，只允许 7 档（0 除外）。
/// 规则：卡片内 padding 一律 16；卡片间距 12；分节间距 24；图标与文字 8。
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// 页面左右统一边距（所有 Tab 页 / 子页必须用这个）
  static const double pageH = md;

  /// 列表底部留白（不再为 FAB 预留 120）
  static const double pageBottom = xl;

  static const SizedBox vXs = SizedBox(height: xs);
  static const SizedBox vSm = SizedBox(height: sm);
  static const SizedBox vMd = SizedBox(height: md);
  static const SizedBox vLg = SizedBox(height: lg);
  static const SizedBox vXl = SizedBox(height: xl);
}
```

### `lib/core/theme/app_typography.dart`

```dart
import 'package:flutter/material.dart';
import 'app_colors.dart';

/// 排版唯一来源：6 级台阶 + 1 例外档。
/// 硬性规则：禁止 12 以下，禁止 .5 结尾。
abstract final class AppText {
  /// 最小信息：日期、单位、"约 X 分钟"（旧 8.5~11 全部上收到这里）
  static const TextStyle caption = TextStyle(
    fontSize: 12, height: 1.4, fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
  );

  /// 卡片说明 / 副标题
  static const TextStyle bodySm = TextStyle(
    fontSize: 13, height: 1.5, color: AppColors.textSecondary,
  );

  /// 正文 / 列表主文本
  static const TextStyle body = TextStyle(
    fontSize: 15, height: 1.55, color: AppColors.textPrimary,
  );

  /// 卡片标题 / 分节标题
  static const TextStyle title = TextStyle(
    fontSize: 17, height: 1.35, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// AppBar 标题 / 大数字说明
  static const TextStyle subtitle = TextStyle(
    fontSize: 20, height: 1.3, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 核心数字：体重、累计减重
  static const TextStyle number = TextStyle(
    fontSize: 26, height: 1.2, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// 例外档：训练计时、成就页超大数字
  static const TextStyle display = TextStyle(
    fontSize: 40, height: 1.1, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
```

### `lib/core/theme/app_radius.dart`

```dart
import 'package:flutter/material.dart';

/// 圆角唯一来源：4 级 + pill。
/// 卡片一律 lg(16)——包括 ThemeData.cardTheme（现为 14）。
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius rPill = BorderRadius.all(Radius.circular(pill));
}
```

### 语义软色（追加到 `app_colors.dart`）

```dart
  // ── 语义软底（替代 141 处 withAlpha 临时调） ──
  static const Color primarySoft  = Color(0xFFFFF3E0);
  static const Color successSoft  = Color(0xFFE9F9EF);
  static const Color infoSoft     = Color(0xFFE6F4FE);
  static const Color analysisSoft = Color(0xFFF3ECFE);
  static const Color dangerSoft   = Color(0xFFFDECEC);
```

### 卡片组件（替代 135 处自绘）

```dart
// lib/core/ui/app_card.dart
import 'package:flutter/material.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/theme/app_spacing.dart';

/// 全站唯一卡片外壳。禁止在业务代码里再写 Container + BoxDecoration 卡片。
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool dense; // 紧凑卡（内嵌卡片）

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = dense ? AppRadius.rMd : AppRadius.rLg;
    final content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: content,
        ),
      ),
    );
  }
}
```

---

## 17. 一句话总结

> 这个 App 不缺点子，也不缺像素级的耐心（`AppColors` 里连"橙底必须用深字，白字只有 3.3:1"都写清楚了），缺的是**把这份耐心固化成规则**的那一层：29 种字号、22 种圆角、71 个间距，本质上都是同一个问题的 122 次重演。
>
> P0 的令牌化只要 1~2 天，就能让"下一屏"自动长得对；之后所有的体验优化，成本都会因此降一个数量级。
