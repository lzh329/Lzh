# FitTrack（简瘦）优化建议书

> **版本**：2026-12-10 / 对应代码基线 `2.8.1+2033`（HEAD `ec0d858`）
> **适用范围**：`E:/fittrack` 全仓（Flutter 3.47.7 / Android 为主，Windows 桌面为辅）
> **配套文档**：`docs/PROJECT-REVIEW-2026-12-10.md`（评估报告，含全部实测数据来源）
> **本文档定位**：可执行清单。每条建议都给出「证据 → 根因 → 动作 → 验收 → 风险」，不做无依据的泛泛而谈。

---

## 0. 使用说明

### 0.1 优先级定义

| 级别 | 含义 | 时间要求 |
|---|---|---|
| **P0** | 不修就会有损失（数据/密钥/用户信任），或阻塞发布 | 本周内 |
| **P1** | 不修会让后续每次改动都变慢或变危险 | 2 周内 |
| **P2** | 产品化与体验增强，可在分发前或分发后做 | 按节奏 |

### 0.2 工作量口径

以「单人、熟悉本代码库」计，单位为**人日（pd）**，含自测与提交，不含真机长时间观察。全部事项合计约 **22~30 pd**，其中 P0 约 **4.5 pd**。

### 0.3 执行铁律（沿用 `DEVELOPMENT_PLAYBOOK.md` 五步法）

1. 先写测试锁住现有行为；
2. 纯搬运式拆分，**同一提交内不改逻辑**；
3. 测试全绿；
4. 才允许优化行为；
5. 单独提交，`bash scripts/check.sh` 必须绿。

> 本文件里所有「拆文件」「抽组件」类动作都受这条约束，后文不再重复。

---

## 1. 优化总览

| 编号 | 事项 | 优先级 | 类型 | 收益 | 工时 |
|---|---|---|---|---|---|
| OP-01 | 签名体系与 `applicationId` 定稿 | **P0** | 发布 | 消除「换签名丢用户」风险，解锁上架 | 1.0 pd |
| OP-02 | API Key / PIN 迁出明文 | **P0** | 安全 | 消除密钥与凭据泄漏路径 | 0.5 pd |
| OP-03 | 全局异常捕获与本地崩溃日志 | **P0** | 稳定性 | 线上异常从「静默」变「可查」 | 0.5 pd |
| OP-04 | CI 门禁（GitHub Actions） | **P0** | 流程 | 门禁不再依赖本机环境 | 1.0 pd |
| OP-05 | 版本号 / Tag / CHANGELOG 规范化 | **P0** | 流程 | 回归可二分定位 | 0.5 pd |
| OP-06 | 删无引用资源 + 收紧 assets 白名单 | **P0** | 体积 | arm64 包 **−11.7 MB** | 0.5 pd |
| OP-07 | 拆 `workout_session_notifier`（1015 行） | P1 | 可维护 | 训练状态机可测、可改 | 3.0 pd |
| OP-08 | 拆 3 个 850+ 行 Page | P1 | 可维护 | 回归风险与行数解耦 | 3.0 pd |
| OP-09 | 清 900 行死代码与空目录 | P1 | 卫生 | 减少误读与误改 | 0.5 pd |
| OP-10 | 补 `analysis` / `water` 测试（含 1 个真实缺陷） | P1 | 质量 | 覆盖率 59.2% → 64%+ | 2.0 pd |
| OP-11 | 消除 12 处 `FutureBuilder` | P1 | 架构 | 回归宪法 6.2，去掉手写重拉 | 3.0 pd |
| OP-12 | 排版令牌落地 + 守卫测试 | P1 | 一致性 | 终结「UI 反复手调」 | 2.5 pd |
| OP-13 | 饮水功能闭环（二选一） | P1 | 产品 | 消除孤儿路由与断链 | 1.0 pd |
| OP-14 | Rive 决策（补素材 / 去依赖） | P1 | 体积/复杂度 | −3.4 MB 或 +动效 | 1.0 pd |
| OP-15 | 主题链路收敛（删 `themeMode` 或补深色） | P1 | 一致性 | 去掉半成品特性 | 0.5 pd |
| OP-16 | 首页补「六问」中的 2 项 | P1 | 产品 | 宪法 P0 达成度 2.5/6 → 4/6 | 1.5 pd |
| OP-17 | AAB + 商店提审 | P2 | 发布 | 可分发 | 3.0 pd |
| OP-18 | 隐私政策与合规披露 | P2 | 合规 | 上架硬要求 | 1.5 pd |
| OP-19 | 战报 / 周报分享卡片 | P2 | 增长 | 宪法 P1 承诺项 | 2.0 pd |
| OP-20 | Golden 测试（3 页 × 3 尺寸） | P2 | 质量 | UI 回归有基线 | 2.0 pd |
| OP-21 | 启动与帧率基线 | P2 | 性能 | 可量化的性能门槛 | 1.0 pd |
| OP-22 | AI 成本护栏 + 重试退避 | P2 | 成本 | 防止无声烧钱 | 1.0 pd |
| OP-23 | 无障碍语义 | P2 | 合规/体验 | 屏幕阅读器可用 | 2.0 pd |
| OP-24 | 依赖分批升级 | P2 | 技术债 | 摘掉 4~5 个落后大版本 | 3.0 pd |
| OP-25 | 仓库瘦身（.git 95 MB） | P2 | 流程 | 克隆与备份成本 | 0.5 pd |

---

## 2. P0：止损与解锁分发

### OP-01 签名体系与 `applicationId` 定稿

**证据**
- `android/app/build.gradle.kts:12` `namespace = "com.example.fittrack"`
- `android/app/build.gradle.kts:28` `applicationId = "com.example.fittrack"`
- `android/app/build.gradle.kts:36` `signingConfig = signingConfigs.getByName("debug")`
- 同文件 `23`、`35` 行仍是 Flutter 模板的 `TODO` 注释

**根因**：项目从未走过「正式发布」这条路径，release 构建只是为了让 `flutter run --release` 能跑。

**两个后果，严重性不同**
1. `com.example.*` 是 Google Play 明确拒收的示例域 → 无法上架（影响分发）。
2. 换成正式签名后，**同包名的 debug 签名包无法被覆盖安装**（Android 要求签名一致）→ 用户必须卸载重装，而卸载会清空 `/data/data/<pkg>`（含 `fittrack.sqlite`、`photos/`）。这才是数据风险，与上架无关。

**动作（必须分两步，不要合并）**

**步 1：只换签名，包名不动**（先把「重装 + 恢复」链路验证通）

1. 生成 keystore（离线保管，绝不入库）：
   ```bash
   keytool -genkeypair -v -keystore ~/keys/fittrack-release.jks \
     -alias fittrack -keyalg RSA -keysize 4096 -validity 10000
   ```
2. 仓库根建 `android/key.properties`（`android/.gitignore` 里加 `key.properties` 与 `*.jks`）：
   ```properties
   storePassword=********
   keyPassword=********
   keyAlias=fittrack
   storeFile=C:/Users/<you>/keys/fittrack-release.jks
   ```
3. `android/app/build.gradle.kts` 改为（**保留 `namespace` 与 `applicationId` 原值**）：
   ```kotlin
   import java.util.Properties
   import java.io.FileInputStream

   val keystoreFile = rootProject.file("key.properties")
   val keystoreProps = Properties().apply {
       if (keystoreFile.exists()) FileInputStream(keystoreFile).use { load(it) }
   }

   android {
       signingConfigs {
           create("release") {
               if (keystoreFile.exists()) {
                   keyAlias = keystoreProps["keyAlias"] as String
                   keyPassword = keystoreProps["keyPassword"] as String
                   storeFile = file(keystoreProps["storeFile"] as String)
                   storePassword = keystoreProps["storePassword"] as String
               }
           }
       }
       buildTypes {
           release {
               // 本地没配 key.properties 时回落到 debug，保证新机器能跑 --release
               signingConfig = if (keystoreFile.exists()) {
                   signingConfigs.getByName("release")
               } else {
                   signingConfigs.getByName("debug")
               }
               isMinifyEnabled = true
               isShrinkResources = true
               proguardFiles(
                   getDefaultProguardFile("proguard-android-optimize.txt"),
                   "proguard-rules.pro",
               )
           }
       }
   }
   ```
4. 验证存量用户迁移路径（**这一步不能跳**）：
   - 旧包内 `设置 → 数据管理 → 备份`，把 zip **分享到文件管理器 / 云盘**（不能在 App 私有目录，卸载即丢）；
   - 卸载旧包；
   - 装新签名包；
   - `设置 → 数据管理 → 恢复`，选刚才的 zip；
   - 校验：体重条数、训练条数、照片数、AI 对话条数与 `manifest.json` 一致。

**步 2：换 `applicationId`（仅在决定上架时做）**

- 改 `namespace` 与 `applicationId` 为自有域反写（如 `com.lzh.fittrack`）。
- 同时改 `MainActivity` 的包路径与 `AndroidManifest` 中的 `.MainActivity` 引用（Kotlin 包名需与 namespace 一致）。
- 换包名 = **全新的 App**，与旧包共存不冲突，但用户的旧数据必须按步 1 的备份/恢复流程迁移。

**验收**
- `flutter build apk --release` 产出包经 `apksigner verify --print-certs` 显示自有证书（非 `CN=Android Debug`）；
- 备份 zip 能在新包恢复且计数一致；
- `bash scripts/check.sh` 绿（R8 开启后需回归：Drift、`archive`、通知插件、Rive 反射类均不得被裁掉）。

**风险与回滚**
- R8 首次开启最容易出现「release 闪退、debug 正常」。**必须**先在真机跑一遍全流程（启动/迁移/备份/恢复/AI 调用/语音/通知），确认后再分发。
- 若 R8 出问题，回滚只需把 `isMinifyEnabled` 置回 `false`，签名配置保留。
- keystore 与 `key.properties` **永不入库**；丢失 keystore = 无法再发同签名更新，请在两个离线位置各存一份。

---

### OP-02 API Key / PIN 迁出明文

**证据**
- `lib/core/database/database.dart:134` `TextColumn get pinCode => text().nullable()();`
- `lib/core/database/database.dart:156` `TextColumn get aiApiKey => text().nullable()();`
- `pubspec.yaml` 无 `flutter_secure_storage`；全库无任何加密实现（`grep encrypt` 0 命中）
- 备份包 `backup_service.dart` 打包完整 `fittrack.sqlite` → **分享备份 = 分享密钥与 PIN**

**根因**：早期为了「备份即完整可迁移」牺牲了敏感字段的隔离，没有做字段级脱敏。

**动作**

1. 加依赖 `flutter_secure_storage`（当前 9.x 线；引入前先 `flutter pub add` 让 pub 解析可用版本，不要手写死版本号），Android 侧走 Keystore + EncryptedSharedPreferences。
2. 建立 `lib/core/services/secret_store.dart`，统一两个字段的读写：
   ```dart
   class SecretStore {
     static const _kAiKey = 'ai_api_key';
     static const _kPin = 'pin_code';
     final _s = const FlutterSecureStorage(
       aOptions: AndroidOptions(encryptedSharedPreferences: true),
     );

     Future<String?> readAiKey() => _s.read(key: _kAiKey);
     Future<void> writeAiKey(String? v) =>
         v == null ? _s.delete(key: _kAiKey) : _s.write(key: _kAiKey, value: v);
   }
   ```
3. **迁移（一次性、启动期、幂等）**：放在 `bootstrap.dart` 的「试开库成功之后」，逻辑为：
   - 读 `user_settings.ai_api_key` / `pin_code`；
   - 非空且 secure storage 里没有 → 写入 secure storage；
   - 写成功后再执行 `UPDATE user_settings SET ai_api_key = NULL, pin_code = NULL`；
   - 任一步失败：**保留旧值不删**，下次启动重试（宁可留明文，也不让用户丢配置）。
4. 读取点改造：`AiService.resolveKey(settings?.aiApiKey)` 的 **5 处调用**（`ai_tool_web_readers.dart:188`、`coach_memory_service.dart:127`、`coach_proactive_scheduler.dart:82`、`ai_chat_notifier.dart:207`、`ai_chat_session.dart:54`）改为先查 `SecretStore`，再回落到旧列（兼容未迁移设备）。
5. 备份脱敏：`backup_service.dart` 在 staging 副本上执行（**只改副本，不碰原库**）
   ```sql
   UPDATE user_settings SET ai_api_key = NULL, pin_code = NULL;
   ```
   并在 `manifest.json` 增加 `"redacted": ["ai_api_key", "pin_code"]`，恢复侧读取时无需特殊处理（用户重新输入即可）。
6. PIN 存储形态：不要存明文，也不要假装是加密。4 位数字的全空间只有 10⁴，任何本地哈希都能在秒级被穷举。**诚实的做法**：
   - 存 `saltedHash = sha256(pin + perDeviceSalt)` + `salt`（防「读库直接看到 1234」）；
   - 校验失败 5 次后进入递增延时（1s/2s/4s/8s/30s，存 `failed_attempts` 与 `lock_until`）；
   - 在设置页明确文案：这是「防误触的隐私锁」，不是「抗攻击的加密」。

**验收**
- 反编译或 `adb pull` 拿到 db：`ai_api_key` 与 `pin_code` 均为 NULL；
- 备份 zip 解出的 db 同样为 NULL；
- 老设备升级后 AI 教练仍能直接工作（不需要用户重新填 key）；
- 新增单测：`secret_store_test.dart`（迁移幂等、失败不删值）、备份 redact 断言。

**风险**
- `flutter_secure_storage` 在部分低端 ROM 上 `EncryptedSharedPreferences` 存在初始化失败案例 → 必须 `try/catch` 降级到普通 prefs 并记录，**不能因为读不到 key 就让 AI 功能崩**。

---

### OP-03 全局异常捕获与本地崩溃日志

**证据**
- `grep FlutterError.onError / runZonedGuarded` → **0 命中**
- `lib/main.dart` 仅 `runApp(await buildStartupRoot())`，无 zone 包裹
- `app.dart` 覆盖率 0.9%（启动链路几乎无测试）

**根因**：启动加固只覆盖了「预期的失败」（DB 打不开），没覆盖「非预期的异常」（widget build 抛错、异步未捕获）。

**动作**

1. 新增 `lib/core/services/crash_log.dart`：
   - 写入 `getApplicationDocumentsDirectory()/crashes/`；
   - 单文件上限 256 KB，最多保留 5 个文件（滚动删除最旧）；
   - 记录：时间、`error`、`stack`、`library`、`context`（页面名）；
   - **异步写入一律 `unawaited` + 内部 try/catch**，日志器自身不能成为崩溃源。
2. `main.dart` 改为：
   ```dart
   Future<void> main() async {
     runZonedGuarded(() async {
       WidgetsFlutterBinding.ensureInitialized();
       FlutterError.onError = (details) {
         FlutterError.presentError(details);   // debug 下仍打印
         CrashLog.write(details.exception, details.stack,
             library: details.library, context: details.context?.toString());
       };
       PlatformDispatcher.instance.onError = (e, st) {
         CrashLog.write(e, st, library: 'platform');
         return true;                           // 已处理，不再向上抛
       };
       runApp(await buildStartupRoot());
     }, (e, st) => CrashLog.write(e, st, library: 'zone'));
   }
   ```
3. 在「我的 → 关于」加一个隐藏入口（连续点版本号 7 次）导出崩溃日志，走已有的 `share_plus` 链路。
4. 后续接入上报时，只需在 `CrashLog.write` 里加一个 sink，不改调用点。

**验收**
- 人为在某个页面 `build` 里 `throw StateError('boom')` → App 不白屏（显示 ErrorWidget 或降级 UI），`crashes/` 下出现含栈文件；
- `flutter test` 全绿（`main.dart` 改动不影响现有测试）；
- 日志滚动：连续写 300 KB → 目录内文件数 ≤ 5。

**风险**：`PlatformDispatcher.onError` 返回 `true` 会吞掉错误。必须确保 `CrashLog.write` 自身不抛（全部 try/catch），否则会变成「静默 + 无日志」双输。

---

### OP-04 CI 门禁

**证据**：无 `.github/`、无 `.gitlab-ci.yml`；门禁只存在于 `scripts/check.sh` 与本机环境（Flutter 路径、JDK 17、代理规避都写在记忆里）。

**动作**

`.github/workflows/check.yml`：

```yaml
name: check
on:
  push:
    branches: [master]
  pull_request:

jobs:
  gate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.47.7'
          channel: stable
          cache: true
      - run: flutter pub get
      - name: 生成物（.g.dart 不入库，必须重建）
        run: flutter pub run build_runner build --delete-conflicting-outputs
      - run: flutter analyze
      - run: flutter test --concurrency=4
```

要点：
1. **不要直接调 `check.sh`**：它写死了 `/d/dev/flutter/bin/flutter.bat`（Windows 路径）与 `NO_PROXY`，CI 上不适用。抽公共部分或直接写上面的步骤。
2. `hooks: user_defines: sqlite3` 里 `windows: system` 只影响 Windows target，Linux runner 走 `default`（从 GitHub 下载预编译库），CI 网络可达，无需打补丁。
3. 覆盖率上报可选：`flutter test --coverage` + `codecov`，但**先别设门槛**（当前 59.2%，一刀切卡 80% 只会逼人造假）。
4. 构建单独 workflow，仅在 `tag` 或手动触发时跑：`flutter build apk --release --split-per-abi` → 上传 artifact。避免每次 push 都等 Gradle。

**验收**：故意提交一个 `analyze` 报错 → PR 上红；修掉 → 绿。

**风险**：首次跑 `build_runner` 可能因 `drift_dev` 版本与 lock 不一致失败 → 提交 `pubspec.lock`（已入库，确认 `!pubspec.lock` 生效）。

---

### OP-05 版本号 / Tag / CHANGELOG 规范化

**证据**：`version: 2.8.1+2033`；`git tag` 只有 `v1.2.0-baseline`、`v1.9.0-ai`；无 `CHANGELOG.md`；242 次提交。

**动作**
1. `CHANGELOG.md`（Keep a Changelog 格式，倒序）：
   ```markdown
   ## [2.8.1] - 2026-12-10
   ### Added
   - 训练模板卡按预览重排版，信息上封面
   ### Fixed
   - 系统大字号下 Dashboard chip 文案被 ellipsis 截断
   ```
   追溯时用 `git log --oneline v2.8.0..v2.8.1` 生成，再人工归并。
2. 每次 `dist/` 出包必须打 tag：`git tag -a v2.8.1 -m "dist/FitTrack-2.8.1-arm64.apk"`。
3. `+2033` 这个 build number 明显是调试期随手递增的产物。规则改为：**build number 只在出包时 +1，且与 tag 一一对应**；日常 `flutter run` 不改 `pubspec.yaml`。
4. 可选：`tool/version_lint.dart` 校验「pubspec version 的 tag 存在」，挂进 CI。

**验收**：`git tag --list` 与 `ls dist/` 一一对应；`CHANGELOG.md` 最新条目版本号 = `pubspec.yaml version`。

---

### OP-06 删无引用资源 + 收紧 assets 白名单

**证据**（`grep` 全库 0 命中，但均在 `pubspec.yaml` 声明并被 APK 打包）

| 资源 | 体积 | 现状 |
|---|---:|---|
| `assets/kp.png` | 2.34 MB | 0 引用 |
| `assets/planet/`（4 张） | 5.24 MB | 0 引用 |
| `assets/guga/`（4 张） | 2.70 MB | 0 引用（立绘已切 `guga3d/`） |
| `assets/guga2d/` | 1.00 MB | 0 引用 |
| `assets/exercise_demo_gif/` | 0.46 MB | 0 引用 |

**根因**：资源按目录声明（`- assets/`、`- assets/planet/` 等），角色系统换版后旧目录没人回头删。

**动作**
1. 逐个确认后删除（**先 `git grep` 复核，再看 `docs/design/V2-DESIGN-REFERENCE.md` 有无引用**）：
   ```bash
   git grep -n "kp.png\|assets/planet/\|assets/guga/\|assets/guga2d/\|exercise_demo_gif"
   # 输出应只剩 pubspec.yaml 声明与历史文档
   git rm -r assets/planet assets/guga assets/guga2d assets/exercise_demo_gif
   git rm assets/kp.png
   ```
2. `pubspec.yaml` 的 `assets:` 段同步删除这 5 行（**保留 `assets/exercise_demo/{squat,jack,curl}/`，它们有引用**）。
3. 加守卫测试（沿用 `test/asset_guard_test.dart` 的「测试当 lint」风格）：
   ```dart
   test('pubspec 声明的资源目录不得无代码引用', () {
     // 白名单：动态注册的目录（characters/rive/planet 形态类）显式豁免
     const exempt = {'assets/characters/', 'assets/rive/', 'assets/'};
     for (final line in assetLines) {
       if (exempt.contains(line)) continue;
       final dir = line.substring(2);              // 去掉 "- "
       expect(FileSystemEntities.isReferenced(dir), isTrue,
           reason: '$line 无代码引用，删掉或加豁免');
     }
   });
   ```
   实现上允许「扫 lib/ 是否有该路径字符串」这种便宜做法，不必引入 AST。
4. `android/app/src/main/res`（3.4 MB，其中 `AE.png` 2.27 MB、`9X.png` 1.32 MB、`h7.png` 0.62 MB、`4d.png` 0.36 MB）：逐一确认是启动图还是 mipmap 各密度产物，转 WebP 或降到目标密度，预计再省 **2~3 MB**。

**验收**
- arm64 单包从 47 MB 降到 **≤ 35 MB**；
- `test/asset_guard_test.dart` 全绿；
- 真机回归：角色页、训练演示、首页全部素材正常显示（**这是必做的**，资源删除最容易伤到「没有测试覆盖的角色页」）。

**风险**：`assets/` 目录本身被整体声明（`- assets/`），删除 `kp.png` 不影响其他文件；但 `assets/characters/` 与 `assets/rive/` 是动态注册目录，**绝不可删**（`rive/` 目前只有 `PROVENANCE.md`，删了会导致构建报 "unable to find directory entry"）。

---

## 3. P1：可维护性与真实覆盖

### OP-07 拆 `workout_session_notifier`（1015 行）

**证据**：`lib/features/workout/presentation/notifiers/workout_session_notifier.dart` 1,015 行；同目录 `workout_session_state.dart` 另计。文件上限 200 行。

**根因**：训练执行天然包含四类关注点（组/轮推进、计时、语音、落库），历史上都堆在一个 Notifier 里，因为「它们共享状态」。

**动作（先测后拆，顺序不可换）**

1. **补 characterization test**（现有可复用：`workout_round_advance_test.dart`、`workout_timer_pause_test.dart`、`countdown_announce_order_test.dart`、`workout_single_list_guard_test.dart`、`test/fakes/workout_harness.dart`）。缺口是「跨关注点组合」：休息中切后台再回来、暂停后跳过当前组、最后一组完成即结束。
2. 按职责提取四个**纯协作者**（不是新 Notifier，避免状态分裂）：
   | 新文件 | 职责 | 输入/输出 |
   |---|---|---|
   | `domain/set_advancer.dart` | 计算下一组/下一轮/结束 | 纯函数，输入 `(state) → nextState` |
   | `domain/session_timer.dart` | 训练/休息倒计时 tick 与剩余时间 | 纯状态 + `Stream` |
   | `data/session_voice.dart` | 何时播报什么（顺序与去重） | 事件 → 播报意图 |
   | `data/session_persister.dart` | 组装 `WorkoutLogDraft` 并落库 | draft → repo |
3. Notifier 保留：`state` 持有 + 四个协作者的编排 + 副作用触发，目标 **≤ 200 行**。
4. 语音播报顺序是最容易回归的点（已有 `countdown_announce_order_test.dart` 兜底）——先把该测试跑绿再动语音。

**验收**
- 文件 ≤ 200 行；
- `flutter test` 全绿，其中训练相关测试**一条都不能改断言**（只能新增）；
- 真机跑一遍「开始 → 暂停 → 继续 → 跳过 → 完成 → 保存」，语音与计时行为与拆前一致。

**风险**：训练执行是用户每天用一次的路径，回归代价最高。**建议在独立分支做完，真机验证后再合 master**；不要和 OP-16（首页改动）同批提交。

---

### OP-08 拆 3 个 850+ 行 Page

**证据**

| 行数 | 文件 | 说明 |
|---:|---|---|
| 998 | `features/workout/presentation/pages/workout_active_page.dart` | 已有 8 个 `active_workout_*` widget，仍差一截 |
| 892 | `features/diet/presentation/pages/diet_page.dart` | 内嵌 3 个 `FutureBuilder`（69/439/784） |
| 850 | `features/plan/presentation/pages/plan_edit_page.dart` | 单 `build` 335 行，已知最长函数 |

**动作**
1. `workout_active_page`：把 `build` 里的三段直接提成 widget 文件——`ActiveWorkoutDemoBar`（演示区）、`ActiveWorkoutSetProgress`（组进度）、`ActiveWorkoutRestPanel`（休息态）。这些在 998 行里是连续的整块，搬运风险低。
2. `diet_page`：按「今日总览 / 三餐列表 / 缺口卡」拆三个 widget；顺手把 3 个 `FutureBuilder` 迁到 `FutureProvider`（与 OP-11 合并做，一次改完，避免改两遍）。
3. `plan_edit_page`：`build` 335 行按「基本信息 / 动作列表 / 保存栏」拆，`template_edit_page` 同理（131 行 0 覆盖，拆完正好补测试）。
4. 拆分只做「移动代码 + 传参」，**不改任何布局数值**——否则 UI 会漂移，且没有 Golden 测试能拦住（OP-20 之前）。

**验收**：三个文件 ≤ 300 行；`bash scripts/check.sh` 绿；三页截图与拆前 `qa-*.png` 逐像素目视一致。

---

### OP-09 清 900 行死代码与空目录

**证据**（`grep` 全库确认 0 引用）

| 文件 | 行数 |
|---|---:|
| `core/widgets/timer_card.dart` | 79 |
| `dashboard/widgets/milestone_celebration.dart` | 176 |
| `dashboard/widgets/today_training_card.dart` | 124 |
| `dashboard/widgets/today_weight_card.dart` | 142 |
| `trends/widgets/goal_progress_card.dart` | 129 |
| `workout/widgets/recommended_section.dart` | 81 |
| `exercise/data/exercise_catalog.dart` | 121 |
| `exercise/presentation/exercise_providers.dart` | 3 |
| `core/services/guga_level.dart` | 109 |
| `features/goal/presentation/`（空目录） | — |

**动作**
```bash
for f in core/widgets/timer_card dashboard/widgets/milestone_celebration \
         dashboard/widgets/today_training_card dashboard/widgets/today_weight_card \
         trends/widgets/goal_progress_card workout/widgets/recommended_section \
         exercise/data/exercise_catalog exercise/presentation/exercise_providers \
         core/services/guga_level; do
  echo "== $f =="
  git grep -n "$(basename $f)" -- lib test | grep -v "^lib/$f.dart"
done
# 全部无输出后
git rm <上面 9 个文件>
rmdir lib/features/goal/presentation
```
**注意**：`guga_level.dart` 被 `character_loss.dart` 的注释提到过一次，删前确认是纯注释引用。

**验收**：`flutter analyze` 0 issue；`grep -rn "timer_card\|milestone_celebration" lib` 无输出；测试全绿。

**风险**：极低。这些文件无任何 import，删除不影响编译产物。

---

### OP-10 补 `analysis` / `water` 测试（含 1 个真实缺陷）

**证据**
- `features/analysis` 行覆盖 **1.0%**（`weekly_report_page.dart` 713 行、`monthly_compare_page.dart` 417 行）
- `features/water` 13.3%，`test/` 下**没有任何 water 测试文件**
- 覆盖率整体 59.2%

**已发现的真实缺陷（water 模块）**
`water_repository_impl.dart` 三个方法 `incrementCup` / `decrementCup` / `setTodayCups` 都用
`... .getSingleOrNull()`，而 `waterLog` 表**允许同日多行**（`getTodayCups()` 是遍历求和）。
一旦同日存在两条记录（历史数据、并发写入、或 AI 与 UI 同时写），drift 会抛 `StateError: Too many elements`，表现是「点 +1 杯直接崩」。

**动作**
1. `analysis`：把聚合逻辑从 Page 抽成纯函数（`WeeklyReportBuilder` / `MonthCompareCalculator`），输入是三个 repo 的数据快照，输出是页面需要的结构体。这类代码**零依赖、易测**，是当前性价比最高的测试投入。
   - 目标：`monthly_compare` 的「两月均值差 / 记录天数 / 训练次数」三类计算，以及 `weekly_report` 的「周环比 / 缺口 / 达标判定」全部有断言。
2. `water`：
   - 先修缺陷：统一为「读多行 → 求和 → 写回单行 / 或 upsert 到当天唯一行」，并明确表约束（建议加 `UNIQUE(date)` 的日粒度约束或改为「按天聚合列」）。
   - 再补测试：跨天边界（23:59 / 00:01）、多行历史求和、`decrementCup` 到 0 后不再减、`setTodayCups(0)`。
3. 加一条**守卫测试**（与 `architecture_layering_test.dart` 同风格）：`test/repository_single_or_null_guard_test.dart`，扫描 `lib/` 里对「多行允许的表」使用 `getSingleOrNull()` 的地方，白名单化。

**验收**：`analysis` ≥ 70%，`water` ≥ 60%；同日多行场景下 +1 杯不再抛异常（新增用例覆盖）。

---

### OP-11 消除 12 处 `FutureBuilder`

**证据**（`PROJECT.md` §6.2 明令禁止）

| 文件 | 处数 |
|---|---:|
| `features/diet/presentation/pages/diet_page.dart` | 3（69 / 439 / 784） |
| `features/plan/presentation/pages/plan_detail_page.dart` | 2（91，其一在 `...map` 内） |
| `features/workout/presentation/pages/workout_detail_page.dart` | 2（52 / 138） |
| `features/analysis/presentation/pages/weekly_report_page.dart` | 1（37） |
| `features/analysis/presentation/pages/monthly_compare_page.dart` | 1（39） |
| `features/exercise/presentation/pages/exercise_manage_page.dart` | 1（74） |
| `features/workout/presentation/pages/custom_workout_page.dart` | 1（165） |
| `features/plan/presentation/pages/plan_edit_page.dart` | 1（811） |

**根因**：这些页面需要「一次拉多张表拼一个视图模型」，写 `FutureProvider` 要新建 provider + 定义 model，成本比 `FutureBuilder` 高；而 `FutureBuilder` 的代价是**每次数据变化都要手写重拉**（`plan_detail_page.dart:32` 的注释就是证据：「编辑回来后重拉：FutureBuilder 不会自己重新求值」）。

**动作**：统一 pattern（以 `plan_detail` 为例）
```dart
// 之前：Page 内 FutureBuilder + 手动 setState 重拉
// 之后：
final planDetailProvider = FutureProvider.autoDispose.family<PlanDetailData?, int>(
  (ref, planId) async {
    final plan = ref.watch(planRepoProvider);          // 依赖变化自动重算
    final ex = ref.watch(exerciseRepoProvider);
    return _compose(planId, plan, ex);
  },
);

class PlanDetailPage extends ConsumerWidget {
  Widget build(context, ref) {
    final async = ref.watch(planDetailProvider(planId));  // 编辑保存后无需手动重拉
    return async.when(data: ..., loading: ..., error: ...);
  }
}
```
关键点：
1. `autoDispose` 防止长会话累积；
2. 编辑保存后**不需要** `setState`/`invalidate`——`ref.watch(repoProvider)` 的上游失效会传播；
3. `_compose` 抽成纯函数，可直接单测（顺带提升 OP-10 的覆盖）。

**验收**：`grep -rn "FutureBuilder" lib` ≤ 3（仅保留「一次性、无状态、不需重算」的极端场景并注释原因）；`plan_detail` 编辑返回后列表自动更新（无需手动刷新）。

**风险**：`autoDispose` + `family` 在快速返回/重进时可能触发重复请求 → 配合 `keepAlive` 或 `ref.cacheFor`，从 `plan_detail` 单点验证后再批量推。

---

### OP-12 排版令牌落地 + 守卫测试

**证据**

| 令牌 | 使用次数 | 对照 |
|---|---:|---|
| `AppText.`（已定义 6 级台阶） | **18** | 手写 `TextStyle(` **356** |
| `AppSpacing.` | 83（仅 8 个文件） | 硬编码 `EdgeInsets.all(数字)` **72** |
| `AppRadius.` | 30 | — |
| `AppColors.` | 855 | `Color(0x...)` 46 |

**根因**：令牌层是「后加的」（近期提交 `ac3f2a5 feat(theme): 新增设计令牌层`），但历史 356 处 `TextStyle` 没人回头归并。于是每次 UI 微调都要重新找数值、重新对齐——这正是近 130 次提交中大量 `style(ui)` / `fix(dashboard)` 的结构性原因。

**动作**
1. **按页归并，不要按全局正则替换**。顺序：`dashboard` → `trends` → `workout` → `settings` → `body_log` → `ai`（按用户接触频次）。
2. 归并规则（`app_typography.dart` 现有 7 档：`caption` / `bodySm` / `body` / `title` / `subtitle` / `number` / `display`，直接复用，**不要再新增档位**）：
   | 现值 | 归到 |
   |---|---|
   | ≤ 11 / 10.5 | `AppText.caption`（12，**禁止 12 以下**） |
   | 12~13 | `AppText.caption` / `AppText.bodySm` |
   | 14~15 | `AppText.body` |
   | 16~17 | `AppText.title` |
   | 18~20 | `AppText.subtitle` |
   | 21~23 | `AppText.number`（数值大字）/ `AppText.display`（标题大字） |
   | ≥ 24 | `AppText.display` |
3. 只改「继承自主题默认色」的 `TextStyle`；带业务语义色（如 `AppColors.danger`）的，改为 `AppText.body.copyWith(color: ...)`，**不要**给 `AppText` 加颜色参数。
4. 守卫（**关键**）：新增 `test/design_token_guard_test.dart`，统计 `lib/` 中 `fontSize:` 字面量数量，超过阈值即红：
   ```dart
   test('fontSize 字面量不得超过基线（只减不增）', () {
     final count = Directory('lib')
         .listSync(recursive: true)
         .whereType<File>()
         .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
         .expand((f) => f.readAsLinesSync())
         .where((l) => RegExp(r'fontSize:\s*\d').hasMatch(l))
         .length;
     expect(count, lessThanOrEqualTo(baseline));   // 每次归并后手动下调 baseline
   });
   ```
   这种「只减不增」的棘轮机制，比一次性重构 356 处更现实，也符合本仓「测试当 lint」的既有风格。

**验收**
- `AppText.` ≥ 300，`TextStyle(` ≤ 60，`fontSize:` 字面量 ≤ 80（当前 371）；
- 守卫测试上线且 baseline 随每次归并下调；
- 真机对比：首页/趋势/训练三页在系统字号 1.0 与 1.3 下不截断、不重叠（已有 chip `FittedBox` 经验可复用）。

**风险**：字号归并会改变视觉层级，**必须逐页截图比对**（`qa-*.png` 已有先例）。建议一页一提交，方便回滚。

---

### OP-13 饮水功能闭环（二选一）

**证据**
- `app_router.dart:298` 有 `/water` → `WaterPage`（317 行）
- `grep "'/water'" lib` 的结果**只有路由定义本身**，全库无 `push`/`go`
- 数据层完整：`WaterRepository` 有 `getTodayCups` / `incrementCup` / `decrementCup` / `setTodayCups`
- `trends_providers.dart:90` 已读取 `getTodayCups()` 并在趋势页展示
- 结论：**能看不能记**（除非绕道 AI 对话让教练记）

**方案 A（推荐）：接回 UI**
1. 趋势页加 `WaterCard`：显示今日杯数 + 「+1 / −1」两个 44px 热区，直接调 `incrementCup()` / `decrementCup()`（API 已存在，无需改数据层）。
2. `/water` 保留为「历史明细页」，由 `WaterCard` 右上角「查看全部」进入。
3. 记录后 `ref.invalidate(trendsProvider)` 或让 provider 依赖 water repo（后者更好，符合 OP-11 的方向）。

**方案 B：下线功能**
1. 删 `WaterPage`、`/water` 路由、`WaterRepository` 与 `waterLog` 表（注意：删表要写迁移 v37，或保留表只删 UI——**推荐保留表**，因为 AI 教练与趋势页仍在读）。
2. 趋势页的「今日饮水」展示改为只读，或一并移除。

**决策建议**：饮水是减脂场景的高频轻操作（用户每天点几次），且数据层已 100% 就绪。**建议走 A**，成本约 1 pd；走 B 也要 0.5 pd 删干净，还丢一个功能。

**验收**：`grep "'/water'" lib` 至少 1 处来自非路由文件；点击 +1 杯后趋势页数字立即变化；OP-10 的 water 测试覆盖新增交互。

---

### OP-14 Rive 决策（补素材 / 去依赖）

**证据**
- `pubspec.yaml:41` `rive: 0.13.20`（精确锁版本，注释说明 0.14+ 会引入 `rive_native` 网络依赖）
- `assets/rive/` 目录只有 `PROVENANCE.md`，**无任何 `.riv`**
- `character_catalog.dart:297` `rivPath: 'assets/rive/${def.id.wire}_${formSpec.form}.riv'`，`:168` 注释明确写「必然降级」
- APK 内 `lib/arm64-v8a/librive_text.so` **3.39 MB**
- 全库仅 `character_rive_adapter.dart` 允许 import `package:rive`

**结论**：当前为「零收益付 3.4 MB + 精确锁版本的维护成本 + 构建复杂度（native assets hooks 风险）」。

**动作（二选一）**

**A. 补素材（若确实想要动效）**
1. 按 `character_catalog` 的命名规则产出 `{id}_{form}.riv`（4 档形态 × 角色数）；
2. `PROVENANCE.md` 记录来源与许可；
3. 验证：`character_rive_fixture_test.dart` 已有 fixture 机制，补真实文件后跑一遍首帧测试；
4. 保留 3.4 MB，换取首页角色动效。

**B. 去依赖（推荐，若无明确产出计划）**
1. `pubspec.yaml` 删 `rive` 与 `- assets/rive/`；
2. `character_rive_adapter.dart` 整体删除，`character_view.dart` 走已有的程序化降级路径（`character_procedural.dart`）；
3. 同步删 `test/fakes/fake_rive_controller.dart`、`test/fixtures/*.riv`、4 个 rive 相关测试文件（`character_rive_fallback_test` / `character_rive_fixture_test` / `character_first_frame_test` 等，逐个判断是否仍对其他路径有效）；
4. 收益：**−3.4 MB**，且摘掉「精确锁版本 + hooks 补丁」这条长期维护线。

**验收**：`flutter build apk --release` 成功，包内无 `librive_text.so`；首页角色显示正常（程序化）；`flutter test` 绿。

**风险**：删依赖后若将来想加动效，需重新引入（届时 rive 已是 native assets 模式，需再处理网络问题）。这是**放弃一项未来选项**的决策，需你确认。

---

### OP-15 主题链路收敛

**证据**
- `core/providers.dart:228` `themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light)`
- `core/providers.dart:230-231` `initThemeMode(...)` **忽略入参，硬编码 `ThemeMode.light`**
- `app_theme.dart:13/16` 只有 `Brightness.light`
- `user_settings.themeMode` 列仍在（迁移 v9 加的），写入/读取链路存在但无效

**判断**：v3 深色主题已明确废弃（项目已切浅色暖系），当前是**半成品残留**。

**动作（推荐：删干净）**
1. `initThemeMode` 与 `themeModeProvider` 删除，`app.dart` 直接用 `AppTheme.light`；
2. `user_settings.themeMode` 列**保留不删**（SQLite 删列需重建表，风险大于收益），但不再读写；
3. 设置页若有「深色模式」开关，一并移除。

**动作（若确实要深色）**：补齐 `AppTheme.dark` + `AppColors` 深色变体 + 全库 `Color(0x...)` 硬编码清理（46 处），实际工作量 ≥ 5 pd，与「浅色暖系」品牌定位冲突，**不建议**。

**验收**：`grep -rn "themeMode" lib` 仅在迁移代码里出现；App 启动与切换无异常。

---

### OP-16 首页补「六问」中的 2 项

**证据**（`PROJECT.md` §1.4 要求首页回答 6 个问题，实际 2.5/6）

| # | 问题 | 现状 |
|---|---|---|
| 1 | 我瘦了吗（本周变化） | 只在趋势页 |
| 6 | 今天吃多了吗（热量缺口） | 只在 `diet_page`（入口在「我的」二级） |

而 `trends_providers.dart` 已经算好了 `weekChangeJin` 与 `todayCalories`——**数据现成，只是没在首页露出**。

**动作**
1. 首页（`dashboard_page.dart`）在 `TodayPlanCard` 下方加一行两个 chip：
   - `本周 −1.2 斤`（红/绿按中国习惯：**减重是好事**，用主色或绿色表达「下降」，需与现有 `weight_highlight_card` 的配色规范保持一致）；
   - `热量 缺口 320 千卡` 或 `超 180 千卡`。
2. 数据来源复用 `trendsProvider`（若首页不想依赖它，抽一个轻量 `dashboardGlanceProvider` 只取这两个数）。
3. 点击分别跳 `/trends` 与 `/diet`。
4. **不要**因此把首页做回「统计面板」——v5 的「训练优先」IA 是对的，这两个 chip 是「一眼可见的答案」，不是图表。

**验收**：首页首屏可见这两个数字；无数据时显示「—」而不是 0（0 是误导）；点击可跳转。

**风险**：首页已有「字号上到 12 起、触控 44」的严格规范，新增 chip 必须遵守（`AppText.caption` + 44 热区），否则会重演截断问题（`5397fac` 提交刚修过 chip 截断）。

---

## 4. P2：产品化与体验

### OP-17 AAB + 商店提审
- `flutter build appbundle --release`（AAB 由 Play 生成 split，用户侧下载量比 arm64 APK 再降 ~30%）。
- Play Console：内测轨 → 封闭测试 → 正式；Data safety 表单需逐项声明（见 OP-18）。
- `targetSdk` 建议显式写死（当前 `flutter.targetSdkVersion` 跟随 Flutter 版本，升级即变化），避免「某次 Flutter 升级后 targetSdk 超期被下架」。
- **上架前自查两条时效性硬要求**（以提交当日商店政策为准，本文件不作版本断言）：
  1. **16 KB page size** 支持（含 `libsqlite3.so` / `librive_text.so` 等原生 .so 的对齐检查，可用 `zipalign` / Play 的 pre-launch report 验证）；
  2. **targetSdk 不得低于当年最低要求**。两条都可能因依赖未升级而卡住，建议在 OP-24 之后再做上架。
- 验收：内测轨可安装、可更新、崩溃率为 0（需 OP-03 的日志能力）。

### OP-18 隐私政策与合规披露
必填清单：
1. 收集的数据：体重/围度/照片（敏感健康数据，仅本地）、训练记录、饮食记录、AI 对话内容；
2. 第三方传输：AI 请求会发送到所选 Provider（DeepSeek/Kimi/通义/智谱/火山/百度/讯飞/混元/MiniMax）、Edge TTS 会发送待朗读文本；
3. 存储位置：本地 SQLite + App 私有目录，**无自建服务端**；
4. 用户权利：导出（已有）、删除（已有「清空数据」）、撤回（关闭 AI 开关）；
5. 未成年人：建议标注「不适配 14 岁以下」或做年龄提示；
6. 权限用途：通知（提醒）、精确闹钟（准点提醒）、网络（AI 与语音）。
- 落地：`/settings/about/privacy` 页面 + 首次启动同意勾选（合规上架必需）。

### OP-19 战报 / 周报分享卡片
- `RepaintBoundary` 包裹战报卡 → `toImage` → 存临时文件 → `share_plus`。
- 内容：累计减重、坚持天数、本周训练次数、一句角色台词；**不含**体重绝对值以外的隐私字段（分享前让用户确认）。
- 宪法 P1 明确承诺「分享卡片」，当前只有数据导出，没有传播物料。

### OP-20 Golden 测试
- 三页（今日/趋势/训练）× 三尺寸（375×667 / 393×852 / 412×915）× 两字号（1.0 / 1.3），共 18 张基线。
- 价值：近期 UI 微调密集（chip 截断、圆角收口、字号上调），**没有基线就只能靠肉眼**。
- 注意 Flutter 版本升级会导致 golden 抖动，需在 playbook 里写明「升级 Flutter 必须重刷基线并人工比对」。

### OP-21 启动与帧率基线
- 用 `Timeline` 在 `buildStartupRoot` 首尾打点，记录到本地文件（不引入第三方）。
- 目标：冷启动首帧 ≤ 1.5s（中端机）、首页滑动 60fps、训练页演示动画不掉帧。
- 测量方式：`flutter run --profile` + DevTools Performance，把数字写进 `DEVELOPMENT_PLAYBOOK.md` 作为回归门槛。

### OP-22 AI 成本护栏 + 重试退避
- 现状：7 处 `.timeout(...)`，**无重试、无退避、无用量上限、无计费提示**。
- 动作：
  1. `ai_service.dart` 统一包一层 `RetryPolicy`（仅对 429/5xx/网络错误重试 2 次，指数退避 1s/3s，**不对 4xx 重试**）；
  2. 单日 token 估算上限（存在 `user_settings`），超限时提示「今日额度已用完」而不是静默失败；
  3. 设置页展示「本周调用次数 / 估算 token」，让用户对成本有感知（DeepSeek 便宜，但混元/MiniMax 不便宜）。
- 验收：断网时提示可读、不无限转圈；额度用尽有明确文案。

### OP-23 无障碍语义
- 现状：`Semantics` / `semanticLabel` **全库 0 处**。
- 最小集：首页（角色区、今日训练卡、两个 chip）、训练执行页（计时、当前动作、下一动作、完成按钮）、趋势页（关键数字）。
- 用 `Semantics(label:, value:, button:)` 包一层即可，不需要重构布局。
- 收益：TalkBack/VoiceOver 可用；也顺带满足部分商店的可访问性检查。

### OP-24 依赖分批升级
| 批次 | 依赖 | 现值 → 目标 | 风险 |
|---|---|---|---|
| 1 | `fl_chart` | 0.68 → 1.x | 趋势图 API 有破坏性变更，需重跑 `weight_chart_card` 视觉 |
| 2 | `go_router` | 14 → 16 | 路由 API 变更，`app_router.dart` 462 行需逐条回归（`qa_router_real_test` 可兜底） |
| 3 | `drift` / `drift_dev` | 2.20 → 2.28 | 需重新 `build_runner` + 全量迁移测试（已有 v21~v29 逐版测试） |
| 4 | `flutter_riverpod` | 2.5 → 3.x | **破坏性最大**（`StateProvider` 弃用、`Notifier` 语义变化），建议放最后且单独 Sprint |
| 5 | `flutter_local_notifications` | 18 → 19 | 需重验精确闹钟与 receiver 配置（manifest 有针对性注释，勿动） |
| 不升级 | `rive`（若保留）、`edge_tts`（vendor 版）、`sqlite3` hooks | — | 三条都是「被网络环境逼出来的解」，升级会同时引爆 |

每批单独提交、单独出包、真机回归，**不要合并成一次大升级**。

### OP-25 仓库瘦身
- `.git` 已 95 MB，`git count-objects` 报 1 个 garbage pack（`tmp_pack_ZHTyaa`，432 KB）。
- 安全做法：
  ```bash
  cp -r .git ../fittrack-git-backup     # 先备份
  git gc --aggressive --prune=now
  ```
- 若仍大（历史提交过 APK/大图），需 `git filter-repo --strip-blobs-bigger-than 5M`，**这会重写全部历史哈希**，`origin` 上的旧提交将无法与本地对应 → 必须团队/单人均确认后再做，并重新 push（需 force）。

---

## 5. 执行批次建议

| Sprint | 内容 | 工时 | 出口标准 |
|---|---|---|---|
| **S0（本周，1 天）** | OP-01（仅步 1 换签名）+ OP-02 + OP-03 + OP-05 | 2.5 pd | 正式签名包可覆盖安装；读库拿不到 key；异常有日志；版本有 tag |
| **S1（3~4 天）** | OP-04 + OP-06 + OP-09 + OP-10 | 4.0 pd | CI 红绿可见；包 ≤35 MB；死代码清零；覆盖 ≥64% |
| **S2（5~6 天）** | OP-07 + OP-13 + OP-15 + OP-16 | 6.5 pd | 状态机 ≤200 行；饮水闭环；首页 4/6 问 |
| **S3（5~6 天）** | OP-08 + OP-11 + OP-12 | 8.5 pd | 无 850 行页面；FutureBuilder ≤3；AppText ≥300 |
| **S4（按需）** | OP-14 决策 + OP-17/18 + OP-19~23 + OP-24/25 | 12+ pd | 可上架、可分享、可观测 |

**顺序理由**
1. 先做 P0，因为 OP-01 的签名决策会决定「要不要换包名 → 要不要商店」，越晚做返工越大；
2. OP-07 独立成 Sprint，因为训练执行是最高频路径，不能和别的改动混在一个发布里；
3. OP-11 + OP-12 一起做，因为都要逐页改 UI 文件，合并能省一遍回归；
4. OP-14（Rive）必须在 OP-08 之后决策，否则拆 `character_view` 时要改两遍。

---

## 6. 度量与验收（优化前后对比）

| 指标 | 当前 | 目标 | 验证方式 |
|---|---:|---:|---|
| `flutter analyze` issue | 0 | 0 | `check.sh` |
| 测试用例 | 1,463 | ≥1,600 | `flutter test` |
| 业务行覆盖 | 59.2% | ≥68% | `--coverage` + lcov 解析 |
| `analysis` 覆盖 | 1.0% | ≥70% | 同上 |
| `water` 覆盖 | 13.3% | ≥60% | 同上 |
| Page > 300 行 | 15 | ≤5 | `find + wc -l` |
| Notifier > 200 行 | 2 | 0 | 同上 |
| `FutureBuilder` | 12 | ≤3 | `grep -c` |
| `fontSize:` 字面量 | 371 | ≤80 | 守卫测试 |
| `AppText.` 使用 | 18 | ≥300 | `grep -c` |
| 死代码文件 | 9 | 0 | 引用扫描 |
| arm64 包体 | 47 MB | ≤32 MB | `unzip -l` |
| 全局异常捕获 | 无 | 有 | 人工 throw 验证 |
| release 签名 | debug | 自有证书 | `apksigner verify` |
| CI | 无 | 有 | PR 红绿 |
| 崩溃日志 | 无 | 本地可导出 | 人工验证 |

---

## 7. 不该做的事（防止过度改造）

1. **不要推倒重写**。分层一致性约 85%，把迁移/恢复/启动兜底这三块重做，风险远大于收益。
2. **不要为覆盖率而覆盖率**。当前测试打在「AI 副作用 + DB 迁移 + 恢复」上是对的；把 `analysis`/`water` 补上就够，不必追求 85%。
3. **不要一次性升级依赖**。`rive` 精确锁、`edge_tts` 本地修补、`sqlite3` hooks 补丁是同一类「环境适配」，同时动会连环失败（OP-24 已给分批策略）。
4. **不要引入 Bloc/Redux 重写状态层**。问题不在框架，在「没遵守自己定的 Riverpod 用法」。
5. **不要为了深色而深色**。品牌是浅色暖系；`themeMode` 链路是残留，删掉比补完更划算（OP-15）。
6. **不要清空迁移链重建 schema**。v2→v36 的幂等迁移 + 步骤级 marker 是真实数据保险，35 版迁移的维护成本远低于一次数据事故。
7. **不要在没有 Golden 基线时批量改布局数值**。OP-08 的拆分必须「只移动不改值」，否则 UI 漂移无法自动发现。

---

## 附录：待你确认的 3 个决策点

| 决策 | 选项 | 影响 |
|---|---|---|
| 是否上架商店 | A. 上架（换包名 + AAB + 隐私政策）／ B. 只侧载（保包名，仅换签名） | 决定 OP-01 步 2 与 OP-17/18 是否做 |
| 饮水功能 | A. 接回 UI（1 pd）／ B. 下线（0.5 pd） | 决定 OP-13 走哪条 |
| Rive 动效 | A. 补 `.riv` 素材（保留 3.4 MB）／ B. 去依赖（省 3.4 MB，放弃动效） | 决定 OP-14 方向 |

这三项都是产品判断，不是技术判断，需要你定；其余 22 项可以直接按批次开工。
