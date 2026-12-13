# FitTrack 体重数据页重构交接说明

> **给接手方**：本文档针对 `体重数据` 页（`BodyMetricPage`）的一次重构。每一项都给了「问题 → 代码位置 → 改法 → 验收 → 风险」，按 §3 顺序做即可。
>
> 生成时间：2026-12-13 ｜ 基线提交：`36eb9d0`
> **前置决策已定**：累计减重口径采用 **A —— 第一次体重记录 → 今天**（不随筛选范围变化）。

---

## 0. 为什么改

用户反馈「体重统计有点奇怪」。实测定位到 5 个问题，其中 3 个是 bug：

| # | 问题 | 性质 |
|---|---|---|
| B1 | 「累计减重」随「周/月/季/全部」筛选变化，四个数字都叫"累计" | **bug（口径错误）** |
| B2 | 体重用**柱状图**画，且 y 轴截断到数据范围 | **设计/图表选型错误** |
| B3 | 「体重/腰围/臀围/胸围」四个 Chip 没有点击事件，是假控件 | **bug（死控件）** |
| B4 | 「平均 + 最低」双柱语义重叠，1 条记录时两根柱完全一样高 | 设计问题 |
| B5 | 录入表单夹在统计卡与历史之间，记一笔要先滑过图表 | 信息层级问题 |

### 为什么 B1 是真 bug

```dart
// weight_highlight_card.dart:39-40
final firstJin = metrics.first.weightKg * 2;   // ← metrics 是「当前筛选范围」的数据
final totalLossJin = metrics.length >= 2 ? firstJin - currentJin : null;
```

`metrics` 来自 `bodyPageDataProvider(_timeRange)`，只含所选范围的记录。所以：

- 选「周」→ 显示的是"本周内第一条到今天"的差
- 选「全部」→ 才是真正的累计

而趋势页用的是全量口径（`TrendsData.startJin` = 全部记录第一条）。**同一份数据，两页显示两个不同的"累计减重"。**

### 为什么 B2 是图表选型错误

`weight_bar_chart.dart:44-49`：

```dart
var minY = values.reduce((a, b) => a < b ? a : b);
minY = (minY - pad).floorToDouble();   // y 轴从数据最小值开始，不是 0
```

柱状图的语义是「从 0 累计的量」。体重 80→75kg 只变化 6%：

- 从 0 开始画 → 所有柱子几乎等高，看不出变化
- 截断 y 轴 → 柱子高度**既不是绝对值也不是比例**，是失真

体重是连续量，正确图表是**折线**（趋势）。柱状图适合「每周训练次数」这种离散量。

---

## 1. 代码地图（改之前先看这张表）

| 文件 | 行数 | 角色 |
|---|---|---|
| `lib/features/body_log/presentation/pages/body_metric_page.dart` | 196 | 页面骨架 + `bodyPageDataProvider` |
| `lib/features/body_log/presentation/widgets/weight_highlight_card.dart` | 189 | 当前体重 / 本周变化 / **累计减重(bug)** / 达标预测 |
| `lib/features/body_log/presentation/widgets/weight_bar_chart.dart` | 200 | **柱状图（要删）** |
| `lib/features/body_log/domain/weight_bucket.dart` | 231 | 纯函数：`bucketWeightSeries` / `predictWeightTrend` / `weekChangeKg` |
| `lib/features/body_log/presentation/widgets/body_history_list.dart` | 123 | 历史行 + **`BodyPageData` 定义（在 widget 文件里，位置不对）** |
| `lib/features/body_log/presentation/widgets/add_metric_form.dart` | — | 录入表单（内部 setState，遗留债） |
| `lib/features/trends/presentation/widgets/weight_chart_card.dart` | 195 | 趋势页折线（含目标线 + y 轴固定跨度），**要抽出共享** |

### 测试覆盖情况（**重要，决定你能改多狠**）

| 测试 | 测什么 | 影响 |
|---|---|---|
| `test/weight_bucket_test.dart` | **纯函数** `bucketWeightSeries` / `predictWeightTrend` 的 avg/min/count/预测 | **不测 UI**。保留 `weight_bucket.dart` 就能保持绿 |
| `test/weight_entry_dashboard_sync_test.dart` | 页面内录入 → 保存 → 首页数据源同步 | **依赖 `AddMetricForm` 在页面内**。所以 B5 只做"上移"，不做"弹层" |
| 其余 1461 个测试 | 与本页无关 | — |

**结论：不要改任何测试。** `weight_bar_chart.dart` 可以整文件删除（只被本页引用），但 `weight_bucket.dart` 必须保留（B4 要用它的 `avgKg/minKg`，测试也依赖它）。

---

## 2. 改造项

### B1 累计减重改为全量口径（P0，先做，改数据流）

**问题**
见 §0。累计减重必须基于**全部记录**，与筛选范围无关。

**改法（3 处）**

**① 给 `BodyPageData` 加 `allMetrics`**（`body_history_list.dart:116-123`）

```dart
class BodyPageData {
  /// 当前筛选范围内的记录（图表/历史列表用）
  final List<BodyMetricEntity> metrics;

  /// 全量记录（只用于「累计减重」这类不该随筛选变化的口径）
  ///
  /// 为什么不在页面里再查一次：页面 build 里禁止发起 IO；
  /// 为什么不用「范围内第一条」：那会让「累计减重」随筛选变成四个数字。
  final List<BodyMetricEntity> allMetrics;

  final int photoCount;

  const BodyPageData({
    this.metrics = const [],
    this.allMetrics = const [],
    this.photoCount = 0,
  });
}
```

> 顺手（可选）：把这个类移到新文件 `body_log/presentation/body_page_data.dart`，它不该住在 widget 文件里。纯搬运，不改变行为。

**② provider 多查一次全量**（`body_metric_page.dart:23-35`）

```dart
final bodyPageDataProvider =
    FutureProvider.family<BodyPageData, String>((ref, rangeKey) async {
  final now = DateTime.now();
  final range = WeightRange.fromKey(rangeKey);
  final days = range.days;
  final from =
      days == null ? DateTime(2020) : now.subtract(Duration(days: days));
  final repo = ref.watch(bodyMetricRepoProvider);

  final scoped = await repo.getAll(from: from, to: now);
  // 「全部」档本身就是全量，省一次查询
  final all = days == null
      ? scoped
      : await repo.getAll(from: DateTime(2020), to: now);

  final photos = await ref.watch(photoRepoProvider).getAll();
  return BodyPageData(
    metrics: scoped,
    allMetrics: all,
    photoCount: photos.length,
  );
});
```

**③ `WeightHighlightCard` 接收 `allMetrics` 并改用它**

```dart
// 新增参数
final List<BodyMetricEntity> allMetrics;

// 构造函数：required this.metrics, this.allMetrics = const [], ...

// 改这里（原 39-40 行）
final firstJin = allMetrics.isEmpty ? null : allMetrics.first.weightKg * 2;
final totalLossJin =
    (firstJin != null && allMetrics.length >= 2) ? firstJin - currentJin : null;
```

`currentJin` 保持用 `metrics.last`（范围内最新）—— 但如果范围是"周"且本周没记录，`metrics.last` 会是本周内的旧记录。

更稳：`latest` 改用 `allMetrics.last`（全量最新 = 真正的"当前体重"）：

```dart
final latest = allMetrics.isNotEmpty ? allMetrics.last : metrics.last;
```

**验收**

```bash
grep -n "allMetrics" lib/features/body_log/presentation/widgets/weight_highlight_card.dart | wc -l   # ≥ 3
# 手动：录 3 条不同日期的体重 → 切「周/月/季/全部」，「累计减重」四个值必须完全相同
```

**风险**
低。多一次本地 SQLite 查询（亚毫秒）。不改任何文案。

---

### B2 柱状图 → 折线图，并抽成共享组件（P0）

**问题**
见 §0。体重用柱状图 + 截断 y 轴是双重错误。

**方案：抽出 `WeightLineChart` 到 core，两页共用**

现在趋势页 `WeightChartCard` 里的折线实现（`weight_chart_card.dart:62-160`）已经解决了「体重该用什么图」这件事：折线 + 目标虚线 + y 轴固定 4kg 跨度。把它抽出来，两个页面共用，同时消除"两页图表不一致"的根源。

**① 新建 `lib/core/widgets/weight_line_chart.dart`**

> 注意架构方向：**core 不能依赖 features 的实体**。所以这个组件接收 `(DateTime, double)` 记录，由调用方做 map。

```dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fittrack/core/theme/app_colors.dart';

/// 体重折线（含目标线、y 轴固定跨度）
///
/// 为什么是折线而不是柱状：体重是连续量，80→75kg 只有 6% 变化。
/// 柱状图从 0 起画会几乎等高，截断 y 轴又会让柱高失真 —— 两头不讨好。
///
/// 为什么不接收 BodyMetricEntity：core 层不能依赖 features 的实体，
/// 否则依赖方向反转。调用方传 (日期, 公斤) 即可。
class WeightLineChart extends StatelessWidget {
  /// 按日期升序
  final List<({DateTime date, double kg})> points;

  /// 目标体重（kg）；null = 不画目标线
  final double? targetKg;

  final double height;

  /// 目标线右侧标签文案（默认「目标」）
  final String targetLabel;

  const WeightLineChart({
    super.key,
    required this.points,
    this.targetKg,
    this.height = 160,
    this.targetLabel = '目标',
  });

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            '记录 2 条以上体重后显示曲线',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
        ),
      );
    }

    var minW = points.first.kg;
    var maxW = points.first.kg;
    for (final p in points) {
      if (p.kg < minW) minW = p.kg;
      if (p.kg > maxW) maxW = p.kg;
    }
    if (targetKg != null) {
      if (targetKg! < minW) minW = targetKg!;
      if (targetKg! > maxW) maxW = targetKg!;
    }

    // y 轴固定 4kg（8 斤）最小跨度：避免日常 1~2kg 水分波动被拉满整张图，
    // 用户会为「昨天涨 0.4 斤」焦虑。
    final span = (maxW - minW).clamp(4.0, 999.0);
    final center = (maxW + minW) / 2;
    final minY = center - span / 2 - 0.4;
    final maxY = center + span / 2 + 0.4;
    final interval = ((maxY - minY) / 4).clamp(0.5, 10.0).toDouble();

    final labelStep = (points.length / 3).ceil();

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (v) =>
                const FlLine(color: AppColors.border, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              if (targetKg != null)
                HorizontalLine(
                  y: targetKg!,
                  color: AppColors.success,
                  strokeWidth: 1.2,
                  dashArray: const [5, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topRight,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.success,
                        fontWeight: FontWeight.w600),
                    labelResolver: (_) => targetLabel,
                  ),
                ),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: interval,
                getTitlesWidget: (v, _) => Text(
                  v.toStringAsFixed(1),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textTertiary),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: 1,
                getTitlesWidget: (v, meta) {
                  final i = v.round();
                  if (i < 0 || i >= points.length) {
                    return const SizedBox.shrink();
                  }
                  if (i % labelStep != 0 && i != points.length - 1) {
                    return const SizedBox.shrink();
                  }
                  final d = points[i].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('${d.month}/${d.day}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textTertiary)),
                  );
                },
              ),
            ),
          ),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].kg),
              ],
              isCurved: true,
              curveSmoothness: 0.3,
              color: AppColors.primary,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withAlpha(26),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

**② 趋势页 `WeightChartCard` 改为复用它**

删掉 `weight_chart_card.dart` 里的 `_chart` 方法整体（约 100 行），`build` 里改成：

```dart
// bare 模式
if (bare) {
  return WeightLineChart(
    points: [for (final m in recent) (date: m.date, kg: m.weightKg)],
    targetKg: targetKg,
    height: 150,
  );
}

// 完整卡片：保留 Card + 标题 + 日期范围，图换成 WeightLineChart
SizedBox(
  height: 180,
  child: WeightLineChart(
    points: [for (final m in recent) (date: m.date, kg: m.weightKg)],
    targetKg: targetKg,
  ),
)
```

> 注意：现有 `_chart` 里有一段"目标线也要进画面"的逻辑（把 target 纳入 min/max），已包含在新组件里，别丢。

**③ 体重页换图**

`body_metric_page.dart:125-131` 把 `WeightBarChart(...)` 换成：

```dart
WeightLineChart(
  points: [
    for (final m in metrics)
      if (m.weightKg > 0) (date: m.date, kg: m.weightKg),
  ],
  targetKg: settings?.targetWeightKg,
  height: 168,
),
```

然后**删除** `lib/features/body_log/presentation/widgets/weight_bar_chart.dart` 整个文件（只被本页引用，`grep -rn "WeightBarChart" lib` 应为空）。

**验收**

```bash
grep -rn "WeightBarChart" lib --include="*.dart"        # 期望：空
grep -rn "class WeightLineChart" lib --include="*.dart"  # 期望：1 处
bash scripts/check.sh                                    # 必须全绿（weight_bucket_test 不受影响）
```

**风险**
中。`weight_bucket.dart` 的 `bucketWeightSeries` 保留（B4 要用），所以它的测试仍然绿。只删 UI 组件，不删纯函数。

---

### B3 删掉 4 个死 Chip（P0）

**问题**
`body_metric_page.dart:110-123` 渲染「体重/腰围/臀围/胸围」四个 Chip，但 `Chip` 没有 `onSelected`，点任何一个都没反应。只有"体重"带浅橙底，误导用户以为可以切换。

**改法**

整段删除（`Wrap(...)` 及其 `for` 循环）。同时删掉 `_metricLabels` 常量（只被这里用）。

> 为什么不是"接上真实筛选"：页面只有体重的图表数据。腰围/臀围/胸围虽然录了，但没有对应的趋势图；接一个只能切标题的假筛选比删掉更糟。要做维度切换，得先有对应图表，属于另一个任务。

**验收**
```bash
grep -c "Chip(" lib/features/body_log/presentation/pages/body_metric_page.dart   # 期望 0
grep -c "_metricLabels" lib/features/body_log/presentation/pages/body_metric_page.dart  # 期望 0
```

---

### B4 统计摘要：柱子改成一行四个数字（P0）

**问题**
原来靠「平均柱 + 最低柱」表达统计量，柱子既失真又难读。改成文本，信息更准也更快读懂。

**改法**

在折线图下方加一行四格（复用 `bucketWeightSeries`，所以 `weight_bucket.dart` 继续有价值）：

```dart
// 计算（放在 build 里，纯函数无 IO）
final buckets = bucketWeightSeries(
  metrics,
  range: WeightRange.fromKey(_timeRange),
);

// 期平均：按记录数加权，不是"桶平均的平均"——
// 一个只记了 1 天的桶和一个记了 7 天的桶，权重不该相同
double? periodAvgKg;
double? periodMinKg;
double? periodChangeKg;
if (buckets.isNotEmpty) {
  final totalCount = buckets.fold<int>(0, (s, b) => s + b.count);
  periodAvgKg = buckets.fold<double>(0, (s, b) => s + b.avgKg * b.count) /
      totalCount;
  periodMinKg = buckets.map((b) => b.minKg).reduce((a, b) => a < b ? a : b);
  if (buckets.length >= 2) {
    periodChangeKg = buckets.last.avgKg - buckets.first.avgKg;
  }
}
```

UI（放在折线图之后、`Divider` 之后）：

```dart
Row(
  children: [
    _stat('期平均', periodAvgKg, 'kg'),
    _stat('期最低', periodMinKg, 'kg'),
    _stat('期变化', periodChangeKg, 'kg', signed: true),
    _stat('累计减重', totalLossJin == null ? null : totalLossJin / 2, 'kg', signed: true, inverse: true),
  ],
)
```

> `累计减重` 的符号约定：显示为正数（"减了 4.6 kg"），与 `WeightHighlightCard` 的"累计减重 4.6 斤"一致。**单位要与卡片统一**。

**单位必须统一**：`WeightHighlightCard` 现在用**斤**，趋势页也用**斤**。所以这里也用斤，不要混 kg：

```dart
_stat('期平均', buckets.isEmpty ? null : periodAvgKg! * 2, '斤'),
```

**验收**
- 四个数字：期平均 / 期最低 / 期变化 / 累计减重
- 切换周/月/季/全部 → 前三个变、**累计减重不变**
- 只有 1 条记录 → 期变化显示 `—`，期平均=期最低=该值

---

### B5 录入表单上移（P1，**不做弹层**）

**问题**
当前顺序：高亮卡 → 统计卡（含图表）→ **录入表单** → 历史。
用户进这个页面的第一意图通常是"记一笔"，却要先滑过一整张统计卡。

**为什么不做弹层**
`test/weight_entry_dashboard_sync_test.dart` 直接 pump 页面并 `find` 体重输入框。改成弹层后初始态没有输入框，测试必破。**本项只做上移**，弹层列为后续任务（需同步改测试）。

**改法**

把「③ 录入表单」整块（`body_metric_page.dart:138-155`）移到「① 关键指标高亮卡」之后、「② 体重统计」之前：

```
高亮卡
录入表单        ← 移上来
体重统计（折线 + 四格）
历史记录
```

并加一个小标题，让用户知道这块是干什么的：

```dart
Text('记一笔', style: theme.textTheme.titleMedium),
const SizedBox(height: 8),
```

> 文案新增是安全的（不是修改已有文案，测试没有"findsNothing"类断言覆盖这里）。

**验收**
- 首屏（375×667）能看到：当前体重 + 录入表单的体重输入框
- 保存后统计与历史立即刷新（原有 `onSaved` 逻辑不动）

**风险**
低。只改顺序，不动 `AddMetricForm` 内部。

---

### B6 范围选择：下拉 → 分段控件（P1）

**问题**
`_rangeButton()` 用 `DropdownButton`，而训练页、模板筛选、AI 设置页都用分段控件/chip。同一个 App 里两套筛选控件语言。

**改法**

```dart
// 删除 _rangeButton() 整个方法
// 统计卡的标题行改成：
Row(
  children: [
    Text('体重趋势', style: theme.textTheme.titleSmall),
    const Spacer(),
  ],
),
const SizedBox(height: 10),
SizedBox(
  width: double.infinity,
  child: SegmentedButton<String>(
    segments: const [
      ButtonSegment(value: 'week', label: Text('周')),
      ButtonSegment(value: 'month', label: Text('月')),
      ButtonSegment(value: 'quarter', label: Text('季')),
      ButtonSegment(value: 'all', label: Text('全部')),
    ],
    selected: {_timeRange},
    onSelectionChanged: (s) => setState(() => _timeRange = s.first),
    showSelectedIcon: false,
    style: const ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, 44)),
      visualDensity: VisualDensity.compact,
    ),
  ),
),
```

> 44 高：与训练页顶部分段一致（那边原来是 40，已改成 44）。

**验收**
- 四个档位可点，切换后图表与统计即时变化
- 控件高度 ≥40，与其他页分段一致

---

### B7 本周变化统一口径（P2）

**问题**
`weight_bucket.dart:218-221` 自己写了注释承认：

> 注意这与趋势页的口径不一致（那边用的是"本周起点"），这是已知技术债

体重页 = "7 天前最后一条 → 今天最后一条"；趋势页 = "本周一 → 今天"。同一周，两页数字不同。

**改法**

统一到「本周一 00:00 → 今天」：

```dart
double? weekChangeKg(List<BodyMetricEntity> metrics, {DateTime? now}) {
  final valid = metrics.where((m) => m.weightKg > 0).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  if (valid.isEmpty) return null;

  final at = now ?? DateTime.now();
  final monday = startOfWeek(at);   // 本文件已有，周一起点
  final before = valid.where((m) => m.date.isBefore(monday)).toList();
  if (before.isEmpty) return null;  // 本周之前没有记录 = 算不出本周变化

  return valid.last.weightKg - before.last.weightKg;
}
```

> 语义变化：原来"7 天前"是滑动窗口，现在"本周一"是自然周。**这是有意的**：滑动窗口每天结果都变，用户对不上"上周到底多重"（`bucketWeightSeries` 的注释里也是同一个理由）。

**测试影响（已核验，不用猜）**

`test/weight_bucket_test.dart:149` 有个 group 叫：

```dart
group('weekChangeKg（沿用本页既有口径：7 天前最后一条）', () { ... });
```

它下面两个用例的断言是 `closeTo(-2)` 和 `isNull`，基准 `now = DateTime(2025, 3, 5)`（周三）：

| 用例 | 记录 | 旧口径（7 天前 = 2/26） | 新口径（本周一 = 3/3） | 结果 |
|---|---|---|---|---|
| 1 | 2/20:73, 3/4:71 | older=[2/20] → -2 | before=[2/20] → -2 | **两者都是 -2** |
| 2 | 3/4:71 | 无更早记录 → null | before 为空 → null | **两者都是 null** |

**断言不需要改**，两个用例在新口径下都通过。只需要把 group 的描述文字改成：

```dart
group('weekChangeKg（本周一起点，与趋势页一致）', () { ... });
```

> 这是描述性文字，不是断言，改它不影响测试通过；但不改会让后来人以为口径没变。

**验收**
- `bash scripts/check.sh` 全绿
- 体重页与趋势页的「本周变化」对同一份数据给出相同数值

---

### B8 历史记录「查看全部」（P2）

**问题**
`body_metric_page.dart:162` 硬截 `take(10)`，更早的记录看不到（数据库里还在，只是不显示）。

**改法（最小版）**

```dart
// 状态
bool _showAllHistory = false;

// 列表
...metrics.reversed.take(_showAllHistory ? metrics.length : 10).map(...)

// 列表末尾，超过 10 条时：
if (metrics.length > 10 && !_showAllHistory)
  Center(
    child: TextButton(
      onPressed: () => setState(() => _showAllHistory = true),
      child: Text('查看全部 ${metrics.length} 条'),
    ),
  ),
```

**验收**
- 记录 ≤10 条时不出现按钮
- >10 条时点按钮展开全部

---

## 3. 执行顺序（每项单独提交）

| 批次 | 项 | 风险 | 说明 |
|---|---|---|---|
| **1** | B1 累计减重口径 | 低 | 改数据流，先修 bug |
| **2** | B3 删死 Chip | 极低 | 纯删除 |
| **3** | B2 折线图 + 抽 `WeightLineChart` | **中** | 涉及趋势页，改完必须两页都看 |
| **4** | B4 统计四宫格 | 低 | 依赖 B2 完成后的布局位置 |
| **5** | B5 录入上移 | 低 | 只改顺序 |
| **6** | B6 范围分段 | 低 | 换控件 |
| **7** | B7 本周变化口径 | 低 | 断言已核验兼容，只需改 group 描述 |
| **8** | B8 历史展开 | 低 | — |

**B2 必须单独提交**：它同时动了 `trends` 和 `body_log` 两个模块，回退时不能连带其他项。

---

## 4. 环境与红线

### 4.1 环境

```bash
FLUTTER=/d/dev/flutter/bin/flutter.bat
export NO_PROXY="127.0.0.1,localhost" HTTP_PROXY= HTTPS_PROXY= http_proxy= https_proxy=
cd /e/fittrack && bash scripts/check.sh     # 期望：OK — 全部通过，可以提交
```

### 4.2 红线

| 禁止 | 原因 |
|---|---|
| ❌ 改 `test/weight_bucket_test.dart` 的**断言** | 它测的是纯函数；B7 只改 group 描述文字，断言值不动 |
| ❌ 改 `test/weight_entry_dashboard_sync_test.dart` | 它锁着"保存后同步"这个行为 |
| ❌ 删 `weight_bucket.dart` | B4 要用 `bucketWeightSeries`，测试也依赖 |
| ❌ 把「斤 / kg」混用 | 全站体重展示单位是**斤**，只有图表轴用 kg |
| ❌ 顺手把 `FutureBuilder` 改成 Riverpod | 本页已是 Riverpod；`AddMetricForm` 内部的 setState 是已知遗留债，不在本任务范围 |
| ❌ 把录入改成弹层 | 会破同步测试（见 B5） |

### 4.3 真机验证

```bash
export PATH="/c/Users/Administrator/AppData/Local/Android/sdk/platform-tools:$PATH"
$FLUTTER config --jdk-dir="D:\dev\jdk-17.0.20.1+1"
$FLUTTER build apk --debug --build-number <N+1>    # 手机当前是 4040，必须递增
adb connect <手机IP:端口> && adb -s <手机IP:端口> install -r build/app/outputs/flutter-apk/app-debug.apk
```

> 手机必须**亮屏解锁**，否则安装确认框弹不出来（`INSTALL_FAILED_ABORTED`）。
> vivo 安装器忽略 `-d`（允许降级），所以只能靠递增 build number。

### 4.4 验证清单（改完逐条过）

| # | 操作 | 期望 |
|---|---|---|
| 1 | 录 3 条不同日期的体重（如 61.0 / 60.5 / 60.0 kg） | 保存后页面立即更新 |
| 2 | 切「周」「月」「季」「全部」 | **「累计减重」四个值完全相同** |
| 3 | 看图表 | 是**折线**，有绿色虚线目标线，波动平缓（不贴边） |
| 4 | 只有 1 条记录时 | 显示"记录 2 条以上体重后显示曲线"，不显示柱状图 |
| 5 | 点原来的 Chip 位置 | 已无 Chip（不再有假控件） |
| 6 | 首屏不滚动 | 能看到当前体重 + 体重输入框 |
| 7 | 对比趋势页 | 两页的「本周变化」数字一致（B7 完成后） |

---

## 5. 明确不做

| 项 | 原因 |
|---|---|
| 录入改底部弹层 | 会破 `weight_entry_dashboard_sync_test`，需同步改测试，单独评估 |
| 腰围/臀围/胸围的趋势图 | 需要先有对应数据可视化设计，不是删 Chip 能解决的 |
| `AddMetricForm` 内部 setState → Riverpod | 遗留债，与本次重构无关 |
| 趋势页其他卡片 | 已在本轮之前完成（8 卡→4 卡） |

---

**文档结束。** 测试失败时优先回退该处改动，不要改测试来迁就代码。
