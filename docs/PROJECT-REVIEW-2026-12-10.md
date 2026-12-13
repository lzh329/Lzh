# FitTrack（简瘦 / 减肥嘎）项目评估报告

> **评估日期**：2026-12-10
> **评估对象**：`E:/fittrack`（Flutter 3.47.7 / Dart 3.x，version 2.8.1+2033，HEAD `ec0d858`）
> **评估方式**：静态扫描 + 全量门禁实跑 + 覆盖率实测 + 依赖/产物拆解，全部可复现（命令见附录 B）
> **口径声明**：本报告区分两个标尺 ——「个人自用/内测工具」与「可分发商业产品」。同一份代码，两者分数相差 20 分以上，混着说没有意义。

---

## 0. 结论先行

**一句话**：这是一个**工程质量明显高于同类个人项目、但发布工程几乎为零**的已成型产品。核心闭环（记录 → 趋势 → 反馈）真实可用，数据安全兜底（迁移/备份/恢复）做得比多数商业 App 更严谨；短板集中在**上架与分发的最后三公里**，以及**规范自身条款的长期欠账**（文件超限、死代码、令牌未落地）。

### 0.1 评分（加权模型）

| 维度 | 权重 | 得分 | 依据摘要 |
|---|---:|---:|---|
| 功能完成度（按 `PROJECT.md` 宪法） | 30% | 72 | 六问闭环覆盖 2.5/6；饮水 UI 断链、首页无热量 |
| 架构与可维护性 | 20% | 71 | 分层清晰、迁移健壮；15 个 Page 超 300 行、Notifier 超限 5 倍 |
| 测试与质量门禁 | 20% | 76 | 1463 用例全绿、59.2% 行覆盖；analysis 仅 1%，无 E2E |
| 发布就绪（签名/包名/CI/商店） | 15% | 35 | 包名 `com.example`、release 用 debug 签名、无 CI |
| 安全与合规 | 10% | 55 | API Key/PIN 明文入库、无崩溃上报、无隐私政策入口 |
| 文档与流程 | 5% | 58 | Playbook 优秀；PROJECT.md 已漂移、README 是模板、无 CHANGELOG |
| **加权总分** | 100% | **64.9** | |

| 标尺 | 分数 | 判定 |
|---|---:|---|
| 个人自用 / 小范围内测 | **81 / 100** | 已达到「可以放心天天用、数据不会丢」的水准 |
| 可分发商业产品（应用商店） | **58 / 100** | 现状**无法合规上架**；需 1 个发布工程 Sprint（约 5~8 人日） |

### 0.2 三个最关键的判断

1. **不要重写。** 架构选型（Clean + feature-first + Riverpod + Drift）与实际代码一致度约 85%，历史包袱是「局部超标」而非「全局腐烂」。`DEVELOPMENT_PLAYBOOK.md` 的重构方针已被执行验证（v1.2 → v2.8.1，242 次提交，无回滚）。
2. **真正的风险不在代码，在发布链。** `applicationId = com.example.fittrack` + release 用 debug 签名，意味着**当前所有 release APK 都无法作为正式产品持续升级**（换签名会导致老用户无法覆盖安装、数据看似丢失）。这是唯一「必须马上处理」的类别。
3. **工程纪律在退化，不是进步。** 设计令牌层（`AppText` / `AppSpacing` / `AppRadius`）已建立，但落地率只有 5%（`AppText.` 18 次 vs 手写 `TextStyle(` 356 次），这正是近期 130+ 次提交里 UI 反复微调的根因：**没有单一事实来源，就只能靠一次次手调对齐**。

---

## 1. 工程基线

| 指标 | 数值 | 说明 |
|---|---:|---|
| Dart 文件（lib） | 284 | 含 1 个生成文件 `database.g.dart` |
| 代码行（lib 全量） | 66,879 | |
| 业务代码行（排除 `.g.dart`） | 52,945 | 生成代码 13,934 行（20.8%） |
| 测试文件 | 164 | 另有 fakes/fixtures 5 个 |
| 测试用例 | 1,463 | 全绿 |
| 业务行覆盖率 | **59.2%** | 10,469 / 17,677（排除 `.g.dart`） |
| 数据库 | Drift，19 张表，schema **v36** | 幂等迁移 + 步骤级失败 marker |
| 路由 | GoRouter，38 条 | 4 个一级 Tab（今日/训练/趋势/我的） |
| 依赖 | 22 个直接依赖 | 含 1 个 vendor 本地包（`packages/edge_tts`） |
| 资源 | 19 MB / 40 文件 | 其中 **约 11.7 MB 无代码引用** |
| 分发产物 | `dist/*.apk` arm64 47 MB | 全 ABI fat APK 85 MB（历史产物） |
| Git | 242 提交，1 分支，2 个 tag | v1.2.0、v1.9.0；之后 20+ 版本无 tag |

### 模块体量分布（按业务价值排序，而非代码量）

| 模块 | 行数 | 占比 | 文件 | 评价 |
|---|---:|---:|---:|---|
| `core`（扣生成代码约 8,700） | 22,658 | 33.9% | 48 | 基建偏厚：备份/恢复/迁移/健康检查都有独立实现 |
| `features/ai` | 14,397 | **21.5%** | 77 | **代码量最大的业务模块**，是训练的 1.4 倍 |
| `features/workout` | 9,953 | 14.9% | 50 | 核心闭环，体量合理 |
| `features/settings` | 4,274 | 6.4% | 22 | |
| `features/body_log` | 4,011 | 6.0% | 28 | 体重/围度/相册/对比 |
| `features/dashboard` | 3,437 | 5.1% | 18 | 首页 |
| `features/plan` | 2,126 | 3.2% | 9 | 宪法已标「冻结迭代」 |
| `features/trends` | 1,362 | 2.0% | 8 | |
| `features/diet` | 1,288 | 1.9% | 4 | |
| `features/analysis` | 1,130 | 1.7% | 2 | 周报 713 行 / 月对比 417 行，**覆盖率 1%** |
| `features/exercise` | 757 | 1.1% | 8 | |
| `features/water` | 432 | 0.6% | 2 | **有页面无入口** |

> **结构性观察**：AI 教练占 21.5%，而宪法里的 P0 闭环（diet 1.9% + trends 2.0% + analysis 1.7%）合计 5.6%。这不是「做错了」，而是**产品重心已经从减脂工具漂移到 AI 陪伴**。如果这是有意决策，应更新宪法；如果不是，这是当前最大的资源错配。

---

## 2. 质量门禁：真实通过，且设计得比多数团队好

实跑 `bash scripts/check.sh`（含生成物守卫 → `flutter analyze` → `flutter test --concurrency=4`）：

```
==> [0/3] 生成物守卫（.g.dart 不入库，缺了或比源码旧就重新生成）    生成物是最新的
==> [1/3] 静态分析（要求 0 issue）                                  通过
==> [2/3] 单元测试                                                 +1463 All tests passed!
OK — 全部通过，可以提交
耗时 1 分 19 秒
```

值得肯定的三点：
- **生成物守卫**：`.g.dart` 不入库，但检测「缺失/比源码旧」自动重建 —— 解决了「本地能跑、CI 挂掉」的经典问题。
- **代理规避写进脚本**：`NO_PROXY` + 清空 `HTTP_PROXY`，把「本机 Clash 导致 flutter_tester WebSocket 失败」这个环境坑固化了，不依赖记忆。
- **并发限流有理由**：`--concurrency=4` 并注释了根因（restore 测试做真实 rename+fsync，全核并发撞 Windows 文件锁）。这是「用证据调参」，不是玄学。

### 2.1 覆盖率：总数尚可，分布极不均

| 模块 | 行覆盖 | 判断 |
|---|---:|---|
| `features/ai` | **83.4%** | 优秀（工具路由/确认卡/错误路径都测了） |
| `features/dashboard` | 84.2% | 优秀 |
| `core/services` | 69.5% | 良好 |
| `core/database` | 70.1% | 良好（含 v21~v29 逐版本迁移测试） |
| `features/body_log` | 62.1% | 合格 |
| `app.dart` | **0.9%** | **风险**：启动/恢复/PIN 门全链路几乎裸奔 |
| `features/diet` | 52.2% | 偏弱（热量闭环的核心却不如 AI） |
| `features/workout` | **42.9%** | **风险**：最大业务模块，估值低于均值 16 点 |
| `features/plan` | 42.8% | 偏弱 |
| `features/trends` | 39.1% | 偏弱 |
| `features/exercise` | 27.2% | 弱 |
| `features/water` | 13.3% | 近乎未测 |
| `features/analysis` | **1.0%** | **风险**：713 行周报 + 417 行月对比，等于零保护 |

**15 个文件完全 0 覆盖**，其中体量最大的：`plan_detail_page.dart`(157)、`template_edit_page.dart`(131)、`settings_actions.dart`(98)、`exercise_picker_sheet.dart`(83)、`weight_chart_card.dart`(78)、`photo_compare_card.dart`(57)。

> 判定：测试策略是「**攻坚高风险处（AI 副作用、DB 迁移、恢复），放过纯 UI**」。这个取舍本身是对的；但 `workout`（最复杂的状态机 1015 行）和 `analysis`（纯计算逻辑，最容易测）不该落在盲区里。

### 2.2 缺失的测试层级

| 层级 | 状态 |
|---|---|
| 单元 / widget 测试 | 充分（1463 例） |
| Golden / 截图回归 | **无**（UI 反复微调却无基线保护） |
| E2E（`integration_test`） | **无**（无真机链路验证：通知、拍照、TTS、恢复） |
| 性能基线（启动耗时/帧率） | **无** |
| 多语言/大字号/深色 | 仅零星 widget 测试（如 chip FittedBox） |

---

## 3. 架构与代码质量

### 3.1 做得好的部分（应当保留并写进规范）

| 项 | 证据 |
|---|---|
| 分层一致 | `data / domain / presentation` 三件套在 11 个 feature 里结构统一，无越层 import（有 `architecture_layering_test.dart` 自动守卫） |
| 迁移工程 | schema v36，`createTableIfNotExists` / `addColumnIfNotExists` 幂等助手 + 步骤级 marker + 「僵尸 marker 自愈」三态判定，注释写明「drift 的 onUpgrade 不在事务里」这一真实陷阱 |
| 启动加固 | `bootstrap.dart` 把「读 marker → 探 user_version → 试开库 → 降级页」做成可注入流水线，且 `main.dart` 只有 10 行；`app.dart` 用零点 Timer 修「跨天不刷新」的真机 bug |
| 数据兜底 | 备份 zip 含 `dbSha256` / `journalMode` / `photoCount` + 恢复前风险确认 + 封存页；836 行 `restore_service` 配 4 个测试文件（含崩溃注入） |
| AI 副作用管控 | 工具调用走 `ai_tool_router` + 确认卡 + 批量确认 + 写入意图守卫（`ai_write_intent_guard` / `ai_claim_guard` 均有测试）——这一层的设计水准超过多数商用 AI 助手 |
| 零 lint 抑制 | `// ignore:` **0 处**。说明 analyze 0 issue 是真干净，不是压出来的 |

### 3.2 规范违背：自己定的线，自己没守

`PROJECT.md` §2.3 定「文件不超过 300 行」，`记忆/纪律` 进一步收紧为 Page 300 / Notifier 200 / Repo 150。

| 类别 | 阈值 | 超限数 | 最严重的 |
|---|---:|---:|---|
| Page | 300 | **15 / 34**（44%） | `workout_active_page.dart` **998**、`diet_page.dart` 892、`plan_edit_page.dart` 850 |
| Notifier / State | 200 | 2 / 11 | `workout_session_notifier.dart` **1,015**（超 5 倍）、`ai_chat_notifier.dart` 414 |
| RepositoryImpl | 150 | 4 / 10 | `user_settings_repository_impl.dart` **362** |
| Service | 200 | 6 / 14 | `restore_service.dart` **836**、`ai_service.dart` 469 |
| 数据库定义 | — | 1 | `database.dart` **1,354**（19 张表 + 36 版迁移，可拆 `tables/` + `migrations/`） |

**单函数最长 335 行**（`plan_edit_page.dart` 的 `build`），其次 `workout_detail_page.dart` 292、`plan_detail_page.dart` 289、`profile_body_info.dart` 227、`plan_list_page.dart` 227。四位数行数的 `build` 意味着：改一个按钮要滚 300 行上下文，回归风险与行数成正比。

**为什么这条特别值得管**：项目已经证明了「小文件 + 测试锁行为」能稳定前进（`workout` 拆出 18 个 widget 后测试才好写）；而 15 个超标 Page 恰好是**覆盖率最低的那批**（plan/workout/analysis）。这不是巧合，是同一因果。

### 3.3 死代码与孤儿路由（可安全清理，约 900 行 + 11.7 MB 资源）

| 文件 | 行数 | 状态 |
|---|---:|---|
| `core/widgets/timer_card.dart` | 79 | 全库 0 引用 |
| `dashboard/widgets/milestone_celebration.dart` | 176 | 全库 0 引用 |
| `dashboard/widgets/today_training_card.dart` | 124 | 全库 0 引用（已被 `today_plan_card` 取代） |
| `dashboard/widgets/today_weight_card.dart` | 142 | 全库 0 引用 |
| `trends/widgets/goal_progress_card.dart` | 129 | 全库 0 引用（目标已并入「身体信息」） |
| `workout/widgets/recommended_section.dart` | 81 | 全库 0 引用 |
| `exercise/data/exercise_catalog.dart` | 121 | 全库 0 引用（改由 DB seed 驱动） |
| `exercise/presentation/exercise_providers.dart` | 3 | 空壳 Provider |
| `core/services/guga_level.dart` | 109 | 被 `character_loss.dart` 取代后未删 |
| `lib/features/goal/presentation/` | — | **空目录**（违反「空目录不允许提交」） |

**孤儿路由 2 条**：
- `/water`（`WaterPage` 317 行）：**全库无任何 `push`/`go` 指向**。饮水数据只能由 AI 工具写入、由趋势页读取展示 —— 用户手动记水**物理上不可达**。这是「功能闭环断了一环」，不是死代码问题。
- `/goals`、`/settings/body-info`：已显式 redirect 到 `/settings/profile`（合理保留，用于老深链兼容），不算缺陷。

**资源死重 11.7 MB**（`kp.png` 2.34 MB、`planet/` 5.24 MB、`guga2d/` 1.0 MB、`assets/guga/` 2.7 MB、`exercise_demo_gif/` 0.46 MB）全部声明进 `pubspec.yaml` 并被 APK 打包，但**代码 0 引用**（角色立绘已切到 `guga3d/`）。

### 3.4 状态管理：宪法条款 6.2 被系统性违背

| 违规模式 | 宪法原文 | 实际 |
|---|---|---|
| `FutureBuilder` 在 Page 里管理异步 | 禁止 | **12 处活跃**：`diet_page`(3)、`plan_detail`(2，其一在 `...map` 内)、`workout_detail`(2)、`weekly_report`、`monthly_compare`、`exercise_manage`、`custom_workout`、`plan_edit` |
| `setState` 在 Page 里管业务态 | 禁止 | 155 处 / 44 个 StatefulWidget |

客观地说：其中相当一部分是**合法的局部 UI 态**（相册多选、表单草稿、动画 tick、`app.dart` 的生命周期标志），不该一刀切。但 `diet_page` / `plan_detail` / `workout_detail` 用 `FutureBuilder` 拉数据库数据并用 `setState` 触发重拉（`plan_detail_page.dart:32` 注释「编辑回来后重拉：FutureBuilder 不会自己重新求值」），是**明确的架构倒退**——每加一个入口就要手写一次 invalidate，这正是 Riverpod 要消灭的模式。

`StateProvider` 仍有 5 处（河 3 的推荐写法是 `NotifierProvider`），其中 `themeModeProvider` 是半成品（见 3.5）。

### 3.5 设计系统：建好了，但没被使用

| 令牌 | 定义 | 实际使用 | 落地率 |
|---|---|---:|---|
| `AppColors` | 完整色板 | 855 次 | 高（88 处 `Color(0x...)` 残留可接受） |
| `AppRadius` | 圆角收口 | 30 次 | 中 |
| `AppSpacing` | 间距台阶 | 83 次 / **8 个文件** | 低（284 文件里只有 8 个用） |
| `AppText`（排版） | 6 级台阶 + 硬规则（禁 <12、禁 .5） | **18 次** | **≈5%** |
| 手写 `TextStyle(` | — | **356 次** | 主路径 |
| 硬编码 `fontSize: 数字` | — | 371 次 | — |
| 硬编码 `EdgeInsets.all(数字)` | — | 72 次 | — |

**连带缺陷**：`providers.dart:231` 的 `initThemeMode` **忽略传入参数，硬编码 `ThemeMode.light`**；`app_theme.dart` 只构造 `Brightness.light`。当前「只有浅色」是**有意决策**（v3 深色已废弃），但 `themeModeProvider` + `userSettings.themeMode` 字段 + 迁移 v9 的加列全部还在 —— 这是「半成品特性」占据了代码与心智成本。要么补深色主题，要么把整条链路删干净。

### 3.6 无障碍（Accessibility）

`Semantics` / `semanticLabel` 全库 **0 处**。触控热区做到了 44px（近期提交可见），但屏幕阅读器用户听到的是一堆无标签的容器。对一个「每天要打开看一眼」的工具类 App，VoiceOver/TalkBack 可用性 ≈ 不可用。

---

## 4. 产品完成度：按宪法逐条对账

`PROJECT.md` §1.4 规定「用户每天打开 App 必须得到答案」的 6 个问题：

| # | 宪法要求 | 首页/主路径现状 | 判定 |
|---|---|---|---|
| 1 | 我瘦了吗？（本周变化） | 趋势页有周变化卡；首页无 | 部分（需点进趋势） |
| 2 | 瘦了多少？（累计） | 趋势页 CompanionCard + 累计减重 | 达成 |
| 3 | 离目标还有多远？ | 目标并入「我的→身体信息」，首页无倒计时 | 部分 |
| 4 | 我的训练有效吗？（训练-体重关联） | 训练统计有，关联图无 | 未达成 |
| 5 | 什么时候到目标？（倒计时） | 无预测/倒计时 | **未达成** |
| 6 | 今天吃多了吗？（热量 vs 消耗） | `diet_page` 内有缺口；首页无，且入口在「我的」二级 | 部分 |

**首页（今日 Tab）实际只有 3 个 Card**：`TodayPlanCard`（今日训练）+ `PhotoCompareCard`（条件渲染）+ 角色区。宪法要求的「减脂仪表盘」被拆到趋势页 —— 这是**有意的 IA 简化**（v5「训练优先」），但与宪法原文冲突。**结论：文档与产品已经分叉，必须先修文档，再谈要不要修产品。**

### 功能矩阵

| 模块 | 完成度 | 证据 | 主要缺口 |
|---|---:|---|---|
| 训练执行（自由/计划/模板） | 95% | 1015 行状态机、18 个 widget、语音/计时/休息/循环、AI 开练 | Notifier 未拆、42.9% 覆盖 |
| 训练模板系统 | 90% | DB v12 化、编辑页、MyTemplates、按预览重排版 | 无模板导入导出 |
| 体重/围度记录 | 90% | 录入表单、趋势图、周条、highlight 卡 | — |
| 身体照片/对比 | 90% | 相册、对比、导入评审、双指缩放 | 无自动对齐/裁剪 |
| 趋势分析 | 85% | 8 卡合成结论卡、目标线、y 轴固定跨度 | 训练-体重关联缺失 |
| AI 教练 | 85% | 15+ 工具、确认卡、记忆、周报推送、多 Provider、TTS | Key 明文、无成本护栏、无失败上报 |
| 饮食/热量 | 70% | 三餐记录、食物库、缺口计算 | 入口深、首页无、52% 覆盖 |
| 周报 / 月对比 | 60% | 713 + 417 行，数据齐 | **1% 覆盖**、无分享卡片（宪法 P1 要求） |
| 目标系统 | 70% | entity + repo 存活，UI 已下线并入档案 | 无倒计时/里程碑（宪法 P0） |
| **饮水** | **30%** | schema + repo + 317 行页面 + 趋势读 | **零入口**，只能靠 AI 记 |
| 数据管理（备份/恢复/清空） | 90% | zip + sha256 + 风险确认 + 封存页 | 备份含明文密钥 |
| 通知提醒 | 80% | 精确闹钟、跨天重排、病假覆盖 | 重启后不恢复（有意取舍，已注释） |
| 角色/成长体系 | 85% | 4 档形态、Rive 适配（素材缺，走程序化降级） | 素材未补齐，付 3.4 MB 运行时成本 |
| 隐私锁 | 70% | PIN 门 | PIN 明文入库、无错误次数限制 |
| 分享/导出 | 40% | `share_plus` 用了 4 处（数据/备份） | 无战报/周报分享卡片（宪法承诺） |

---

## 5. 发布就绪度：**当前状态不可上架**

这一节是报告里唯一「必须立刻处理」的部分。逐项都是硬阻断，不是建议。

| # | 问题 | 位置 | 后果 |
|---|---|---|---|
| 1 | `applicationId = "com.example.fittrack"` | `android/app/build.gradle.kts:28` | Google Play 拒绝（示例包名占位）；与任何同名示例冲突 |
| 2 | `namespace = "com.example.fittrack"` | 同上:12 | 同上 |
| 3 | release 复用 **debug 签名** | 同上:36 `signingConfig = signingConfigs.getByName("debug")` | ①无法上架；②一旦将来换正式签名，**老用户无法覆盖安装**，表现为「装不上/数据丢失」——你已有 5 个 APK 产物（`dist/` 3 个：2.7.1 / 2.8.0 / 2.8.1，根目录 2 个：2.5.2 与早期的 app-release）的存量用户面临此风险 |
| 4 | 模板 `TODO` 注释仍在使用 | 同上:23/35 | 说明发布配置从未被真正配置过 |
| 5 | 无 R8/ProGuard 混淆 | `buildTypes.release` 无 `isMinifyEnabled` | `libapp.so` 12.6 MB 且符号可读，体积与逆向防护双损失 |
| 6 | 无 CI | 无 `.github/`、无 `.gitlab-ci.yml` | 门禁只在本地跑；换机器/协作者即失守 |
| 7 | 无 CHANGELOG、版本无 tag | 仓库根 | v2.5→v2.8 十余个版本无发布记录，回归时无法定位引入点 |
| 8 | `README.md` 仍是 Flutter 模板 | 仓库根 | 新环境上手需口口相传（Flutter 路径、代理、JDK 都在记忆里而非文档里） |
| 9 | 显式依赖 Flutter 默认 SDK 版本 | `minSdk = flutter.minSdkVersion` | 升级 Flutter 会静默改变 minSdk/targetSdk，破坏可复现性 |
| 10 | 无隐私政策 / 权限说明入口 | App 内无 | 上架必填；且已申请 `POST_NOTIFICATIONS` / `SCHEDULE_EXACT_ALARM` / `INTERNET`，需说明用途 |
| 11 | 无崩溃上报 | 全库 0 处 `FlutterError.onError` / `runZonedGuarded` | 线上未捕获异常**静默消失**，用户只看到「闪退」 |

> 公允地说：这是「个人自用工具」的合理形态 —— 不发布就不需要签名体系。但既然已有 `dist/` 分发和 `site/` 落地页，说明**事实上已在分发**，那么签名一致性就从「不必要」变成「数据安全事件」。优先级最高的一条是 **#3**，与上架无关：它保护的是已有 5 个 APK 产物的存量用户数据。

---

## 6. 体积与性能

### 6.1 arm64 分发包 47 MB 拆解（`dist/FitTrack-2.8.1-arm64.apk`）

| 成分 | 大小 | 可优化性 |
|---|---:|---|
| `libapp.so`（AOT 业务代码） | 12.58 MB | 开 R8/obfuscate 可降；AI 模块 14k 行是主要贡献 |
| `libflutter.so`（引擎） | 11.75 MB | 不可压缩（引擎基线） |
| `librive_text.so`（Rive 运行时） | **3.39 MB** | `assets/rive/` 只有 `PROVENANCE.md`，**无任何 `.riv`** → 全量走程序化降级。当前是纯成本 |
| `libsqlite3.so` | 1.53 MB | 必要 |
| `assets/` 资源 | ≈14 MB | **11.7 MB 为 0 引用死资源**，可直接删 |
| `res/`（启动图等） | 3.4 MB | `AE.png` 2.27 MB、`9X.png` 1.32 MB、`h7.png` 0.62 MB、`4d.png` 0.36 MB —— 4.5 MB 的启动/mipmap 图未做 WebP/尺寸收敛 |
| `classes*.dex` | 1.03 MB | 正常 |

**可落地瘦身路径与预估**：

| 动作 | 预估收益 | 风险 |
|---|---:|---|
| 删 5 组零引用资源 + 收紧 `pubspec.assets` 白名单 | **−11.7 MB** | 低（有 `asset_guard_test.dart` 可加断言） |
| 启动图转 WebP @ 合适尺寸 | −3 MB | 低 |
| 决策 Rive：补 `.riv` 或移除依赖 | −3.4 MB | 中（需改 `character_rive_adapter` 的降级路径） |
| 开 `isMinifyEnabled=true` + `--obfuscate` | −1~2 MB + 反逆向 | 中（需验证 DB/序列化不受影响） |
| 用 AAB 或 `--split-per-abi` 发布 | 用户侧增量 47 → ~28 MB | 低（已有 arm64 单包经验） |

**目标**：arm64 单包 **≤ 30 MB**（当前 47 MB），无需牺牲任何现有功能。

### 6.2 启动与运行时风险

- **首帧不阻塞**已做到（`bootstrap` 失败即降级页），但 `app.dart` 在 `initState` 里做 `_bootstrap()` + 零点 Timer + `resolveIfReplaced`，且**全程无性能埋点**（无 `Timeline`、无启动耗时记录）→ 无法回答「冷启动是否 <2s」。
- **AI 请求**有 `timeout`（7 处），但**无重试/退避/限流**，也无 token 计费护栏 → 长对话可能无声烧钱。
- **图片**：`image_picker` 原图直接进 `photos/`，无压缩/缩略图管线 → 相册变大后对比页可能卡顿（`photo_compare` 已有 0 覆盖）。

---

## 7. 安全与隐私

| # | 发现 | 位置 | 风险等级 | 说明 |
|---|---|---|---|---|
| 1 | **API Key 明文存 SQLite**（`user_settings.ai_api_key`） | `database.dart:156` | **高** | 无 `flutter_secure_storage`；root 设备或 adb backup 可直读；更现实的是**备份包外泄 = 密钥外泄** |
| 2 | **PIN 明文存 SQLite**（4 位数字） | `database.dart:134` | 中 | 读库即得；且无尝试次数限制/锁定延时 |
| 3 | 备份 zip 含完整 DB | `backup_service.dart` | 中 | 用户分享备份文件时会连带泄漏 key/PIN；manifest 只校验完整性，不做脱敏 |
| 4 | 无全局异常捕获 / 崩溃上报 | 全库 | 中 | 线上问题不可观测 |
| 5 | 无隐私政策与数据处理说明 | App 内 | 中（上架阻断） | 涉及照片、体重、健康数据，属敏感个人信息 |
| 6 | 权限申请克制 ✅ | `AndroidManifest.xml` | — | 只有 INTERNET/NETWORK_STATE/NOTIFICATIONS/EXACT_ALARM，最小化做得好 |
| 7 | AI 写操作有确认卡 ✅ | `ai_tool_confirm_card.dart` | — | 工具调用前显式确认 + 批量确认 + 意图守卫，设计正确 |
| 8 | 无明文 HTTP ✅ | manifest 无 `usesCleartextTraffic` | — | 默认禁止明文，TTS/AI 全 HTTPS |
| 9 | 提示注入（Prompt Injection）无显式防护 | `ai_local_page_fetcher` / `web_tools_service` | 中 | 会把网页/抖音文案喂给模型；工具层有确认卡兜底，但**未把外部文本标记为不可信数据**，仍存在「读到恶意指令→请求写库」的路径（确认卡是最后一道闸，够用但应加一层「外部内容不可作为指令」的提示词隔离） |

**最小修复集（半天工作量）**：
1. Key/PIN 迁到 `flutter_secure_storage`（Android 走 Keystore），DB 只存引用；
2. 备份时对 `ai_api_key` / `pin_code` 置空，manifest 注明 `redactedFields`；
3. `main()` 外包 `runZonedGuarded` + `FlutterError.onError`，先写本地崩溃日志文件，后续再接上报。

---

## 8. 文档与工程流程

| 文档 | 状态 | 问题 |
|---|---|---|
| `PROJECT.md` | 2025-07，v2 规划 | **已漂移**：说 5 Tab（实际 4）、12 表（实际 19）、有 `shared/`（实际无）、feature 名 `weight_tracker/nutrition/goals/profile`（实际 `body_log/diet/goal/settings`） |
| `DEVELOPMENT_PLAYBOOK.md` | 2026-10-16 | **质量很高**（重构五步法、迁移事务策略、文件上限），是全项目最有价值的文档 |
| `VERSION_1.2_PLAN.md` | 停在 1.2 | 与 2.8.1 无关，应归档 |
| `docs/design/*` | UI 审计 + V2 参考 + 类图/时序图 | 优秀；`UI-AUDIT-2026-12.md` 与当前令牌体系一致 |
| `README.md` | **Flutter 模板** | 无构建/运行/推送说明 |
| `CHANGELOG` | **无** | 242 次提交无发布视图 |

**流程缺口**：
- 单分支 `master` 直推，无 PR/评审（个人项目可接受，但 15 个 900 行 Page 的改动无人复核是风险放大器）。
- 2 个 tag 停在 v1.2/v1.9，之后 20+ 版本无 tag → 出问题无法二分定位。
- `.git` 达 95 MB（历史大文件残留在 pack 里，`git count-objects` 已报 garbage）→ 克隆成本高，可用 `git gc --aggressive` 或 `filter-repo` 清理（**涉及历史重写，需谨慎并先备份**）。

---

## 9. 优化路线图

> 排序原则：**先止损（用户数据/密钥）→ 再解锁分发 → 再提可维护性 → 最后做产品增强**。每项都给验收标准，避免「改完不知道算不算完成」。

### P0 — 止损与解锁分发（约 5~8 人日）

| # | 任务 | 具体动作 | 验收 |
|---|---|---|---|
| P0-1 | **固定正式签名** | 生成 keystore（离线保管，绝不入库）；`key.properties` + `signingConfigs.release`；`applicationId = com.lzh.fittrack`（或你的域名反写） | `flutter build apk --release` 产出的 APK `apksigner verify` 显示非 debug 证书；旧 debug 包可覆盖安装（**先在测试机验证 package 名变更的影响**，或用同包名仅换签名并提示用户重装） |
| P0-2 | **密钥/PIN 迁出明文** | 加 `flutter_secure_storage`；迁移脚本读旧值写入 Keystore 后清空列；备份时 redact | 反编译/读库拿不到 key；备份 zip 内 `SELECT ai_api_key` 为空 |
| P0-3 | **全局错误捕获** | `runZonedGuarded` + `FlutterError.onError` → 落 `crashes/` 文本；降级页可上传 | 人为 `throw` 后 App 不白屏，日志文件有栈 |
| P0-4 | **CI 门禁** | GitHub Actions：`flutter analyze` + `flutter test` + `build apk`（缓存 pub/SDK）；复用 `check.sh` 逻辑 | PR 上红/绿可见；release 分支自动出 APK artifact |
| P0-5 | **发布记录** | `CHANGELOG.md`（Keep a Changelog）+ 每个 dist 版本打 tag `v2.8.1` | `git tag` 与 `dist/` 一一对应 |
| P0-6 | **删死资源** | 删 `kp.png`、`planet/`、`guga2d/`、`assets/guga/`、`exercise_demo_gif/`；`pubspec.assets` 改白名单；`asset_guard_test` 加「声明即引用」断言 | arm64 包 −11.7 MB；测试仍绿 |

### P1 — 可维护性与真实覆盖（约 10~15 人日）

| # | 任务 | 动作 | 验收 |
|---|---|---|---|
| P1-1 | **拆 3 个巨型 Notifier/Page** | `workout_session_notifier`(1015) 按「组推进 / 计时 / 语音 / 持久化」拆 4 个协作者；`workout_active_page`(998) 按「头部/演示/动作卡/底部」拆 widget | 每个文件 ≤ 300（Notifier ≤ 200）；**拆前先补测试锁行为**（沿用五步法） |
| P1-2 | **清 900 行死代码** | 删 3.3 节清单 + 空目录 `goal/presentation/` | `grep` 零引用；analyze 0 issue |
| P1-3 | **补 analysis / water 测试** | 周报/月对比是纯计算，直接单测；water 至少覆盖 `getTodayCups`/写入 | analysis ≥ 70%，water ≥ 60% |
| P1-4 | **消除 12 处 FutureBuilder** | 改 `FutureProvider` + `ref.watch`；`plan_detail` 的「编辑后手动重拉」改 `invalidate` 依赖链 | 全库 `FutureBuilder` 仅在「一次性无状态查询」处 ≤ 3 处 |
| P1-5 | **排版令牌落地** | 用脚本把 356 处 `TextStyle(fontSize:...)` 归并到 `AppText` 6 档；加 lint/测试守卫（禁 `fontSize:` 字面量） | 手写 `TextStyle(` ≤ 50；`AppText.` ≥ 300 |
| P1-6 | **饮水闭环（决策项）** | 方案 A：趋势页加水卡 + 一键 +1 杯，`/water` 从入口进入；方案 B：删 `WaterPage` 保留 AI 记录 | 二选一落地，无孤儿路由 |
| P1-7 | **首页六问补 2 项** | 首页加「本周体重变化」+「今日热量缺口」两个小 chip（复用 A 方案已有数据源） | 宪法 §1.4 第 1、6 问在首页可直接回答 |
| P1-8 | **Rive 决策** | 补 `.riv` 素材（或按形态逐帧导出）→ 保留；否则移除依赖，`character_rive_adapter` 全走程序化 | 二选一；任一路径都 −3.4 MB 或 +动效 |

### P2 — 产品化与体验（按需启动）

| # | 任务 | 说明 |
|---|---|---|
| P2-1 | 上架双商店 | AAB + Play Console 内测轨；`applicationId` 定稿后不可改 |
| P2-2 | 隐私政策 + 数据安全表单 | 健康数据/照片/AI 第三方（DeepSeek 等）必须披露 |
| P2-3 | 分享卡片 | 减脂战报/周报图片（`share_plus` 已有）；宪法 P1 承诺项 |
| P2-4 | Golden 测试 | 首页/趋势/训练三页各 3 个尺寸，锁住 UI 回归 |
| P2-5 | 启动与帧率基线 | `Timeline` + 一次冷启动测量，写进 playbook 作为回归门槛 |
| P2-6 | AI 成本护栏 | 单日 token 上限 + 用量展示；失败重试退避 |
| P2-7 | i18n 预留 | 已有 `flutter_localizations`，无 `.arb`；不做多语言则删依赖（减复杂度） |
| P2-8 | 无障碍 | 关键卡片加 `Semantics(label:)`，至少首页/训练执行页 |
| P2-9 | 依赖升级评估 | `riverpod 2.5→3.x`、`fl_chart 0.68→1.x`、`go_router 14→16`、`drift 2.20→2.28`。**不要一次性跳**，按 playbook 小步走 |

---

## 10. 不建议做的事（防止过度改造）

1. **不要推倒重写**：architecture 一致性 85%，重写会丢掉迁移/恢复/启动兜底这些真正值钱的资产。
2. **不要为覆盖率而覆盖率**：59.2% 的分布已经证明「测试打在副作用上」是对的。把 analysis/water 补上即可，不必追求 85%。
3. **不要一次性大版本升级依赖**：`rive 0.13.20` 的精确锁定、`edge_tts` 的本地修补、`sqlite3` 的 hooks 补丁都是「被网络环境逼出来的解」，升级会同时引爆三处。
4. **不要引入 Bloc/Redux 重写状态层**：Riverpod 已够用，问题在「没遵守自己定的用法」，不在框架。
5. **不要为了深色模式补完而补完**：如果产品定位是「浅色暖系」，就删掉 `themeMode` 链路，而不是造一个没人用的暗色主题。
6. **不要清空迁移链重建 schema**：v2→v36 的幂等迁移 + marker 是真金白银的用户数据保险，35 版迁移的维护成本远低于一次数据事故。

---

## 附录 A：超限文件全量清单（>300 行 Page）

| 行数 | 文件 |
|---:|---|
| 998 | `features/workout/presentation/pages/workout_active_page.dart` |
| 892 | `features/diet/presentation/pages/diet_page.dart` |
| 850 | `features/plan/presentation/pages/plan_edit_page.dart` |
| 713 | `features/analysis/presentation/pages/weekly_report_page.dart` |
| 615 | `features/workout/presentation/pages/workout_detail_page.dart` |
| 561 | `features/workout/presentation/pages/workout_stats_page.dart` |
| 417 | `features/analysis/presentation/pages/monthly_compare_page.dart` |
| 394 | `features/ai/presentation/pages/ai_chat_page.dart` |
| 384 | `features/migration/presentation/pages/migration_failure_page.dart` |
| 383 | `features/exercise/presentation/pages/exercise_manage_page.dart` |
| 381 | `features/body_log/presentation/pages/body_compare_page.dart` |
| 377 | `features/plan/presentation/pages/plan_detail_page.dart` |
| 339 | `features/plan/presentation/pages/plan_list_page.dart` |
| 317 | `features/water/presentation/water_page.dart` |
| 313 | `features/dashboard/presentation/pages/dashboard_page.dart` |

## 附录 B：复现命令

```bash
# 门禁（分析 + 全量测试 + 生成物守卫）
bash scripts/check.sh                          # → analyze 0 issue / 1463 tests passed

# 覆盖率（注意绕代理，否则 flutter_tester WebSocket 失败）
export NO_PROXY="127.0.0.1,localhost" HTTP_PROXY= HTTPS_PROXY=
/d/dev/flutter/bin/flutter.bat test --coverage --concurrency=4
# 解析 lcov.info：LF/LH 汇总 → 59.2%（排除 .g.dart）

# 包体拆解
unzip -l dist/FitTrack-2.8.1-arm64.apk | sort -k1 -rn | head -20

# 规范超限
find lib -name "*.dart" -exec wc -l {} + | sort -rn | head -30

# 死资源核验（应为 0）
grep -rn "kp.png\|planet/\|guga3d/\|exercise_demo_gif" lib --include=*.dart

# 授权/路由孤儿
grep -rn "'/water'" lib --include=*.dart   # 仅路由定义，无 push
```

---

**报告边界声明**：本报告基于静态代码、实跑门禁与产物拆解，未做真机运行与商店实审。构建/签名/上架的最终结果需在本地或 CI 执行；`check.sh` 在本机（Windows + Flutter 3.47.7 + JDK 17）实跑通过，耗时 1 分 19 秒。
