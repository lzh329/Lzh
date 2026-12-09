import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

import 'migration_failure_marker.dart';
import 'migration_helpers.dart';

part 'database.g.dart';

// ───────────────────── 表定义 ─────────────────────

class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get category => text()(); // bodyweight, gym, cardio, stretch
  TextColumn get muscleGroup => text().nullable()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  IntColumn get defaultReps => integer().nullable()();
  RealColumn get defaultWeightKg => real().nullable()();
  IntColumn get defaultDurationSec => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_workouts_date', columns: {#date})
class Workouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get type => text()(); // free, plan
  IntColumn get planId => integer().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get durationSec => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_workout_sets_workout_id', columns: {#workoutId})
class WorkoutSets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutId =>
      integer().references(Workouts, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get setNumber => integer()();
  IntColumn get reps => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  IntColumn get durationSec => integer().nullable()();
  BoolColumn get isWarmup => boolean().withDefault(const Constant(false))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(true))();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_body_metrics_date', columns: {#date})
class BodyMetrics extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  RealColumn get weightKg => real()();
  RealColumn get waistCm => real().nullable()();
  RealColumn get hipCm => real().nullable()();
  RealColumn get chestCm => real().nullable()();
  RealColumn get neckCm => real().nullable()();
  TextColumn get note => text().nullable()();
}

// ─────────── V1.1 表（预留，MVP 不操作） ───────────

class Plans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get note => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// 练法：sets（组次，默认）/ timed（跟练，按秒连播）
  ///
  /// 不是两套计划：同一张表，只在"每个动作记什么、训练页怎么推进"上分叉。
  TextColumn get planMode => text().withDefault(const Constant('sets'))();

  /// 跟练计划的循环轮数：一天把整段动作做几轮（组次计划用不到，恒为 1）
  IntColumn get planRounds => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_plan_days_plan_id', columns: {#planId})
class PlanDays extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId =>
      integer().references(Plans, #id, onDelete: KeyAction.cascade)();
  IntColumn get dayOfWeek => integer()(); // 0=周日, 6=周六
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get targetSets => integer().withDefault(const Constant(3))();
  IntColumn get targetReps => integer().nullable()();
  RealColumn get targetWeightKg => real().nullable()();
  IntColumn get targetDurationSec => integer().nullable()();
  IntColumn get restSec => integer().withDefault(const Constant(90))();
}

// ─────────── V2 表（预留） ───────────

class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // weight, frequency, custom
  TextColumn get category => text().nullable()(); // 目标分类标签
  RealColumn get targetValue => real()();
  RealColumn get currentValue => real().withDefault(const Constant(0))();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_photos_date', columns: {#date})
class Photos extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get filePath => text()();
  TextColumn get note => text().nullable()();

  /// 拍摄角度分类：front / side / back；null = 未分类（允许跳过）
  TextColumn get category => text().nullable()();
}

class UserSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get heightCm => real().nullable()();
  RealColumn get targetWeightKg => real().nullable()();
  DateTimeColumn get birthDate => dateTime().nullable()();
  TextColumn get gender => text().nullable()(); // male / female
  TextColumn get activityLevel => text()
      .nullable()(); // sedentary / light / moderate / active / very_active
  TextColumn get pinCode => text().nullable()();
  BoolColumn get lockEnabled => boolean().withDefault(const Constant(false))();
  RealColumn get speechRate => real().nullable()();
  RealColumn get speechPitch => real().nullable()();
  TextColumn get ttsVoice => text().nullable()();
  // 云端音色（MiniMax）：整块 JSON 存一列，别开 4 个列 ——
  // {provider, apiKey, groupId, baseUrl, presetId}，加字段不用再动 schema
  TextColumn get ttsConfig => text().nullable()();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderHour => integer().nullable()();
  IntColumn get reminderMinute => integer().nullable()();
  TextColumn get themeMode => text().nullable()();
  IntColumn get defaultTrainingSec => integer().nullable()();
  IntColumn get defaultRestSec => integer().nullable()();
  // 循环模式休息时长（动作间 / 轮间）—— 用户在训练设置里改过就记住
  IntColumn get restShortSec => integer().nullable()();
  IntColumn get restLongSec => integer().nullable()();
  // 每周自动备份数据库开关（默认开）
  BoolColumn get autoBackupEnabled =>
      boolean().withDefault(const Constant(true))();
  // AI 教练：智谱开放平台 API Key（--dart-define 优先，此处兜底）
  TextColumn get aiApiKey => text().nullable()();
  // AI 教练：选用的服务商 id（见 ai_providers.dart，空 = deepseek）
  TextColumn get aiProviderId => text().nullable()();
  // AI 教练调教设定：风格（doubao/guga/gentle/strict，空值 = doubao）、
  // 自定义约束（JSON 数组）、回复长度（short/medium/long）、自由度 temperature
  TextColumn get aiStyle => text().nullable()();
  TextColumn get aiConstraints => text().nullable()();
  TextColumn get aiReplyLength => text().nullable()();
  RealColumn get aiTemperature => real().nullable()();
  // 用户自定义人设文案（只替换 system prompt 的「角色」段；空值 = 用风格默认）
  TextColumn get aiPersonaCustom => text().nullable()();
  // AI 教练「联网搜索」开关（默认开）：关闭后不注册 web_search / fetch_url，
  // 提示词里也不出现联网规则 —— 直接掐掉搜索费用（¥5 / 1000 次成功请求）
  /// 倒计时朗读模式：'every'（全亮，每秒都读）/ 'last3'（321 版，只读最后 3 秒）
  /// null = 未设置，按 last3（历史行为）
  TextColumn get countdownVoiceMode => text().nullable()();

  BoolColumn get aiWebSearchEnabled =>
      boolean().withDefault(const Constant(true))();
  // 饮食目标
  IntColumn get dailyCalorieTarget => integer().nullable()();
  RealColumn get proteinTargetG => real().nullable()();
  RealColumn get carbsTargetG => real().nullable()();
  RealColumn get fatTargetG => real().nullable()();
  // v21：生病拦截被「我没事，继续」撤销的累计次数
  // （只计数，**不记录病名/症状**；「我的 → 数据管理」仅在 > 0 时展示）
  IntColumn get aiHealthOverrideCount =>
      integer().withDefault(const Constant(0))();

  // v22：用户自定义头像与昵称
  // 两列都允许 null；**null = 用户没设置**，绝不用空串冒充 ——
  // 空串会让"清除昵称"和"从没设过"分不清，问候语就会显示成空。
  TextColumn get nickname => text().nullable()();

  /// 头像文件路径（应用私有目录下的副本，不是系统相册路径）
  TextColumn get avatarPath => text().nullable()();

  /// v24：教练记忆开关（默认开）。关掉 = 不写、不注入、不留痕，**数据保留**。
  ///
  /// ⚠️ 必须 `withDefault(Constant(true))`：`ALTER TABLE ADD COLUMN` 加 NOT NULL
  /// 列时 SQLite 要求有默认值，缺了在老库升级时直接抛错 —— 本地无云，等于数据全丢。
  BoolColumn get coachMemoryEnabled =>
      boolean().withDefault(const Constant(true))();

  /// v24：主动消息总开关（默认开）。关掉 = 不生成、不排通知、气泡不出现。
  BoolColumn get coachProactiveEnabled =>
      boolean().withDefault(const Constant(true))();

  /// v25：当前角色（`guga` / `nuonuo` / `phoebe`）。
  ///
  /// ⚠️ 同上：NOT NULL 列必须有 `withDefault`，否则老库（有行）升级直接抛。
  /// 默认 `guga` 是三条路径的共同结论（C3）：新装、老库升级、清空数据后都是咕嘎 ——
  /// 老用户升级后突然换脸是惊吓不是惊喜，咕嘎也是 App 图标与通知标题里的那只。
  ///
  /// 读路径**永不写回**：非法值（空串/大写/未来角色名）只影响渲染，不改数据（C4）。
  TextColumn get characterId =>
      text().withDefault(const Constant('guga'))();
}

class FoodLibrary extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  RealColumn get caloriesPer100g => real()();
  RealColumn get proteinPer100g => real().nullable()();
  RealColumn get fatPer100g => real().nullable()();
  RealColumn get carbsPer100g => real().nullable()();
  TextColumn get category =>
      text()(); // staple / meat / vegetable / fruit / snack / drink / other
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_food_log_date', columns: {#date})
class FoodLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get foodId => integer().references(FoodLibrary, #id)();
  RealColumn get grams => real()(); // 摄入克数
  TextColumn get mealType => text()(); // breakfast / lunch / dinner / snack
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_water_log_date', columns: {#date})
class WaterLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get cups => integer()(); // 杯数（约200ml/杯）
}

// ─────────── v16: AI 教练聊天记录 ───────────

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(name: 'idx_ai_chat_messages_created_at', columns: {#createdAt})
class AiChatMessages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get role => text()(); // user / assistant
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// v24：动作芯片（JSON 数组字符串，如 `[{"k":"log_weight"}]`）。
  ///
  /// null = 这条消息没有芯片（老库全部是 null，天然兼容，无需 backfill）。
  /// **不给默认空串 `''`**：`''` 与 `null` 会被解析成同一种"没有"却写了两套
  /// 口径，将来统计"多少条消息带芯片"时会算错。
  TextColumn get chips => text().nullable()();
}

// ─────────── v12: 训练模板 ───────────

class WorkoutTemplates extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get difficulty => text()(); // 入门 / 中阶 / 高阶
  TextColumn get focus => text()(); // 全身 / 放松 / 碎片

  /// 模板类型：strength（力量）/ cardio（有氧）
  ///
  /// 非空 + 默认 strength：老库里的模板全是"组×次"形态，默认归类为力量
  /// 是安全的；迁移里再把"含 cardio 动作"的模板改成 cardio。
  /// `focus` 列保留不删（兼容风险），但代码不再读它。
  TextColumn get type => text().withDefault(const Constant('strength'))();
  IntColumn get minutes => integer().withDefault(const Constant(15))();

  /// 整段动作做几轮（跟练式循环；1 = 每个动作按自己的组数做一遍）
  IntColumn get rounds => integer().withDefault(const Constant(1))();
  TextColumn get description => text().nullable()();
  TextColumn get accentKey => text().withDefault(const Constant('green'))();
  BoolColumn get isRecommended =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 与 v21 迁移块里的 CREATE INDEX IF NOT EXISTS 名字必须逐字一致
@TableIndex(
    name: 'idx_workout_template_exercises_template_id', columns: {#templateId})
class WorkoutTemplateExercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get templateId => integer()
      .references(WorkoutTemplates, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get targetSets => integer().withDefault(const Constant(3))();
  IntColumn get targetReps => integer().nullable()();
  IntColumn get targetDurationSec => integer().nullable()();
}

// ─────────── v21: 按日覆盖 + 周报缓存 ───────────

/// v21：按日覆盖 —— 用户主动暂停 / 系统按健康状况降级。
///
/// **只作用于当天**：读取时按 `date == 今天 0 点` 精确匹配，无记录就回到默认
/// 行为。不允许"昨天降级了今天继续降"。
///
/// 一天最多一条：用 `uniqueKeys` 表达（SQLite 会自动建 `sqlite_autoindex_*`，
/// 按该列查已经走索引），**不要再额外建 `idx_daily_overrides_date`** ——
/// 重复索引只会拖慢写入。
class DailyOverrides extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 归属日期（本地时区当天 0 点），一天最多一条
  DateTimeColumn get date => dateTime()();

  /// 今天的热量目标（null = 沿用 UserSettings.dailyCalorieTarget）
  IntColumn get calorieTargetOverride => integer().nullable()();

  /// 组数系数（0.5~1.0，null = 不缩减）
  RealColumn get setsScale => real().nullable()();

  /// 今天不排称重/训练提醒
  BoolColumn get reminderPaused =>
      boolean().withDefault(const Constant(false))();

  /// 今天是否跳过宏量/热量缺口评判：normal / skip
  ///
  /// 这是**语义开关**而不是数值覆盖：`skip` 时 AI 不做任何主动评判与催促，
  /// 但用户主动问必须如实回答。数值下调只会把催促变得温和，本质还在催。
  TextColumn get macroJudgement =>
      text().withDefault(const Constant('normal'))();

  /// 来源：`user`（用户主动）/ `ai_health`（AI 生病闸门判定降级）。
  ///
  /// `sleep` 为**预留值，本期不写入**（还没有睡眠数据来源）。
  /// 本期只有 AI 生病闸门会写这张表。
  TextColumn get source => text()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {date},
      ];
}

/// v21：周报缓存（只建表，功能进 P1 —— 本迭代**不许有任何代码读写它**）。
///
/// token 必须分列存：DeepSeek 输入/输出单价不同，只存总数算不出成本。
class WeeklyReportCache extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 该周周一 0 点
  DateTimeColumn get weekStart => dateTime()();

  TextColumn get content => text()();
  TextColumn get model => text().nullable()();
  IntColumn get promptTokens => integer().nullable()();
  IntColumn get completionTokens => integer().nullable()();
  IntColumn get totalTokens => integer().nullable()();

  /// 风格 + 长度 + 自定义人设的指纹；变化则缓存失效重生成
  TextColumn get personaFingerprint => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {weekStart},
      ];
}

// ─────────── v24: 教练主动消息 + 结构化记忆 ───────────

/// v24：主动消息的投递记录（周消息 / 训练后点评）。
///
/// `dedupe_key` 的唯一性用 `uniqueKeys` 表达，**不额外建命名唯一索引**：
/// drift 会把它写进 `CREATE TABLE ... UNIQUE(dedupe_key)`，而
/// `createTableIfNotExists` 在新装（`onCreate → createAll`）与老库升级
/// （`onUpgrade`）两条路径上都会执行 —— 约束天然"两处生效"。
/// 再手写一条 `CREATE UNIQUE INDEX` 会让 SQLite 同时维护
/// `sqlite_autoindex_*` 与那条命名索引，纯写放大。
/// 先例见 [DailyOverrides] 的注释。
///
/// `workout_id` 刻意**不建外键**：`DataWipeService` 是 `DELETE FROM workouts`
/// （不是级联删），挂了外键在 `PRAGMA foreign_keys=ON` 时会整段回滚。而投递
/// 记录是"已经发出去的历史"，训练被删了这条文案依然成立 —— 弱引用才是正确语义。
@TableIndex(name: 'idx_coach_proactive_created_at', columns: {#createdAt})
@DataClassName('CoachProactiveRow')
class CoachProactiveMessages extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// `weekly`（周消息）/ `workout_recap`（训练后点评）
  TextColumn get kind => text()();

  /// `weekly:{yyyy-MM-dd}` / `recap:{workoutId}` —— 只由常量拼装，不手工拼串
  TextColumn get dedupeKey => text()();

  TextColumn get content => text()();

  /// `ai` / `template`（点评恒为 `template`）
  TextColumn get source => text()();

  /// 该周周一 00:00（本地）；点评为空
  DateTimeColumn get weekStart => dateTime().nullable()();

  /// 点评对应的训练 id（弱引用，见类注释）
  IntColumn get workoutId => integer().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// 被渲染时写入；null = 未读
  DateTimeColumn get seenAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {dedupeKey},
      ];
}

/// v24：教练记住的事 —— 「用户亲口说过的长期情况」。
///
/// 唯一键 `(category, topic)` 用 `uniqueKeys` 表达：同键即覆盖，不新增行。
/// 这张表的天花板是 20 行，**不建 category 索引**（收益 0、写放大为正）。
///
/// `quote` NOT NULL 是"防腐层"的物理落点：它把「AI 的推断」挡在门外，只允许
/// 「用户真说过的话」进来。没有它，模型会把"你说你膝盖不舒服"二次加工成
/// "用户有慢性膝伤"，几轮之后记忆里全是幻觉。
@DataClassName('CoachMemoryRow')
class CoachMemories extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 5 值白名单：injury / diet / schedule / agreement / preference
  /// （白名单写在 repository / policy 里做写侧校验，不在 SQL 上做 CHECK ——
  /// 改白名单不该要求一次迁移）
  TextColumn get category => text()();

  /// 归一化后的短标签（≤20 字），与 category 一起构成唯一键
  TextColumn get topic => text()();

  /// 给用户看的一句话（≤60 字）
  TextColumn get content => text()();

  /// 用户原话片段（≤60 字），本地校验必须是原话的子串
  TextColumn get quote => text()();

  /// 来源 user 消息 id；**不建外键**（清聊天记录不清记忆，见 P-1）
  IntColumn get sourceMessageId => integer().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// 覆盖时更新
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// 被注入进 prompt 时更新 —— 超限淘汰的依据
  DateTimeColumn get lastUsedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {category, topic},
      ];
}

// ───────────────────── 数据库 ─────────────────────

/// 当前 schema 版本（唯一事实来源）。
///
/// 单独提成常量是为了让启动期健探测（`database_health.dart` 读文件头
/// `user_version` 判断 marker 是否僵尸）与真实版本**不可能不同步** ——
/// 硬编码两份版本号迟早会漂，而漂了的后果是把健康库误判成失败库。
const int kSchemaVersion = 36;

/// v21 新增的 9 条索引（迁移侧定义）。
///
/// ⚠️ 索引必须**两处定义**，只写一处不会有任何测试变红，属于"上线三个月后
/// 才会发现"的坑：
///   ① 各表类上的 `@TableIndex(...)` → 只影响 `onCreate → createAll`，即**新装用户**；
///   ② 本常量 → 只影响**老库升级**（`if (from < 21)` 块里逐条执行）。
/// 两处的名字必须逐字一致，`IF NOT EXISTS` 才能自然去重。
/// 改一处必须同时改另一处，反之亦然。
const List<String> kV21Indexes = [
  'CREATE INDEX IF NOT EXISTS idx_workouts_date ON workouts (date)',
  'CREATE INDEX IF NOT EXISTS idx_body_metrics_date ON body_metrics (date)',
  'CREATE INDEX IF NOT EXISTS idx_food_log_date ON food_log (date)',
  'CREATE INDEX IF NOT EXISTS idx_water_log_date ON water_log (date)',
  'CREATE INDEX IF NOT EXISTS idx_photos_date ON photos (date)',
  'CREATE INDEX IF NOT EXISTS idx_ai_chat_messages_created_at '
      'ON ai_chat_messages (created_at)',
  'CREATE INDEX IF NOT EXISTS idx_workout_sets_workout_id '
      'ON workout_sets (workout_id)',
  'CREATE INDEX IF NOT EXISTS idx_plan_days_plan_id ON plan_days (plan_id)',
  'CREATE INDEX IF NOT EXISTS idx_workout_template_exercises_template_id '
      'ON workout_template_exercises (template_id)',
];

/// v24 新增的普通索引（迁移侧定义）。
///
/// 名字必须与 `CoachProactiveMessages` 上的 `@TableIndex` 逐字一致，否则
/// 老库升级后少一条索引、而新装用户有 —— 两边查询计划会不同，且**不会有任何
/// 测试变红**。
const List<String> kV24Indexes = [
  'CREATE INDEX IF NOT EXISTS idx_coach_proactive_created_at '
      'ON coach_proactive_messages (created_at)',
];

/// 迁移中判断表是否存在（半迁移现场 / 极老库可能还没建）
Future<bool> _tableExists(AppDatabase db, String name) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
        variables: [Variable.withString(name)],
      )
      .get();
  return rows.isNotEmpty;
}

/// 从 `CREATE INDEX IF NOT EXISTS idx_xxx ON ...` 里取出索引名，用于步骤级诊断。
String _indexNameOf(String sql) {
  final match =
      RegExp(r'INDEX\s+IF\s+NOT\s+EXISTS\s+(\w+)', caseSensitive: false)
          .firstMatch(sql);
  return match?.group(1) ?? 'unknown';
}

/// 数据库迁移 SQL 常量（便于单测锁住行为）
class AiStyleMigration {
  AiStyleMigration._();

  /// v18：把老的默认风格 guga 一次性切到豆包感
  /// （guga 长期是默认值，大概率不是用户主动选择；用户仍可在「教练设定」改回）
  static const sqlLegacyGugaToDoubao =
      "UPDATE user_settings SET ai_style = 'doubao' WHERE ai_style = 'guga'";
}

@DriftDatabase(
  tables: [
    Exercises,
    Workouts,
    WorkoutSets,
    BodyMetrics,
    Plans,
    PlanDays,
    Goals,
    Photos,
    UserSettings,
    FoodLibrary,
    FoodLog,
    WaterLog,
    WorkoutTemplates,
    WorkoutTemplateExercises,
    AiChatMessages,
    DailyOverrides,
    WeeklyReportCache,
    CoachMemories,
    CoachProactiveMessages,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// 迁移失败标记的落盘目录（null = 应用文档目录）。
  /// 单测注入临时目录，避免碰平台通道。
  final Directory? markerBaseDir;

  AppDatabase({this.markerBaseDir}) : super(_openConnection());

  /// 仅用于测试：注入自定义 [QueryExecutor]（例如 `NativeDatabase.memory()`），
  /// 避免单测触碰真实用户数据库文件。
  AppDatabase.withExecutor(super.executor, {this.markerBaseDir});

  @override
  // v20: AI 教练「联网搜索」开关（ai_web_search_enabled）
  int get schemaVersion => kSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedExercises(this);
          await _seedFoodLibrary(this);
          await seedBuiltInTemplates(this);
        },
        // ⚠️ drift 的 onUpgrade **不在事务里**（全包唯一事务在 alterTable() 内部）。
        // 因此下面每个迁移块里的建表 / 加列一律走 migration_helpers.dart 的
        // createTableIfNotExists / addColumnIfNotExists：先查 sqlite_master /
        // PRAGMA table_info，已存在就跳过。这样即使上一次迁移只跑了一半
        // （DDL 成功但 user_version 未推进），下次启动重跑也能收敛，不会因为
        // "table already exists" / "duplicate column name" 启动即死。
        // 注意：这不解决原子性 —— 失败仍可能留下半迁移数据，但重跑不再崩。
        // ⚠️ 失败时写 marker（步骤级），重跑由幂等助手收敛。
        //
        // 事务策略（已定稿）：**v21 及之前全部不包事务**。v21 是纯 DDL，
        // 失败现场只是"多两张空表 / 少几条索引"，用户数据一个字节都没动；
        // 而裸 BEGIN 与 drift 执行器混用是新增风险。靠幂等收敛兜住更稳。
        // 含数据变换（backfill / 删列 / 改类型）的迁移才必须整段包事务，
        // 见 DEVELOPMENT_PLAYBOOK.md 第七章。
        onUpgrade: (m, from, to) async {
          // 当前执行到哪一步（步骤级，不是表级）：v21 有 9 条 CREATE INDEX，
          // 只记表名等于没记 —— 用户截图回来我们定位不到是哪一条。
          var step = 'start';
          try {
            // Baseline migration (consolidates v2→v9 into single block)
            if (from < 10) {
              if (from < 2) await createTableIfNotExists(m, userSettings);
              if (from < 3) {
                await addColumnIfNotExists(
                    m, userSettings, userSettings.birthDate);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.gender);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.activityLevel);
              }
              if (from < 4) {
                await createTableIfNotExists(m, foodLibrary);
                await createTableIfNotExists(m, foodLog);
                await _seedFoodLibrary(this);
              }
              if (from < 5) await createTableIfNotExists(m, waterLog);
              if (from < 6) {
                await addColumnIfNotExists(
                    m, userSettings, userSettings.pinCode);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.lockEnabled);
              }
              if (from < 7) {
                await addColumnIfNotExists(
                    m, userSettings, userSettings.speechRate);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.speechPitch);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.ttsVoice);
              }
              if (from < 8) {
                await addColumnIfNotExists(
                    m, userSettings, userSettings.reminderEnabled);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.reminderHour);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.reminderMinute);
              }
              if (from < 9) {
                await addColumnIfNotExists(m, exercises, exercises.defaultReps);
                await addColumnIfNotExists(
                    m, exercises, exercises.defaultWeightKg);
                await addColumnIfNotExists(
                    m, exercises, exercises.defaultDurationSec);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.themeMode);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.defaultTrainingSec);
                await addColumnIfNotExists(
                    m, userSettings, userSettings.defaultRestSec);
              }
            }
            // v11: neck_cm + goal_category + diet targets
            if (from < 11) {
              await addColumnIfNotExists(m, bodyMetrics, bodyMetrics.neckCm);
              await addColumnIfNotExists(m, goals, goals.category);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.dailyCalorieTarget);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.proteinTargetG);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.carbsTargetG);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.fatTargetG);
            }
            // v12: 训练模板
            if (from < 12) {
              await createTableIfNotExists(m, workoutTemplates);
              await createTableIfNotExists(m, workoutTemplateExercises);
              await seedBuiltInTemplates(this);
            }
            // v13: 平板支撑等静力动作默认计时（已有数据补默认时长）
            if (from < 13) {
              await customStatement(
                'UPDATE exercises SET default_duration_sec = 30 '
                "WHERE name = '平板支撑' AND default_duration_sec IS NULL",
              );
            }
            // v14: 循环模式休息时长持久化（动作间 / 轮间）
            if (from < 14) {
              await addColumnIfNotExists(
                  m, userSettings, userSettings.restShortSec);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.restLongSec);
            }
            // v15: 自动备份开关
            if (from < 15) {
              await addColumnIfNotExists(
                  m, userSettings, userSettings.autoBackupEnabled);
            }
            // v16: AI 教练 —— 聊天记录表 + API Key 设置列
            if (from < 16) {
              await createTableIfNotExists(m, aiChatMessages);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiApiKey);
            }
            // v17: AI 教练调教设定
            if (from < 17) {
              await addColumnIfNotExists(m, userSettings, userSettings.aiStyle);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiConstraints);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiReplyLength);
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiTemperature);
            }
            // v18: 老的默认风格 guga 一次性切到豆包感（用户仍可在设置里改回）
            if (from < 18) {
              await customStatement(AiStyleMigration.sqlLegacyGugaToDoubao);
            }
            // v19: 用户自定义人设文案（只替换提示词「角色」段，不覆盖安全规则）
            if (from < 19) {
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiPersonaCustom);
            }
            // v20: AI 教练「联网搜索」开关（老用户默认开，保持原有行为）
            if (from < 20) {
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiWebSearchEnabled);
            }
            // v21: 按日覆盖 + 周报缓存 + 生病撤销计数 + 9 条索引
            if (from < 21) {
              step = 'createTable:daily_overrides';
              await createTableIfNotExists(m, dailyOverrides);
              step = 'createTable:weekly_report_cache';
              await createTableIfNotExists(m, weeklyReportCache);
              step = 'addColumn:ai_health_override_count';
              await addColumnIfNotExists(
                  m, userSettings, userSettings.aiHealthOverrideCount);
              for (final sql in kV21Indexes) {
                step = 'index:${_indexNameOf(sql)}';
                await customStatement(sql);
              }
            }

            // v22: 自定义头像 + 昵称（两列都可空；ADD COLUMN 幂等）
            if (from < 22) {
              step = 'addColumn:nickname';
              await addColumnIfNotExists(m, userSettings, userSettings.nickname);
              step = 'addColumn:avatar_path';
              await addColumnIfNotExists(
                  m, userSettings, userSettings.avatarPath);
            }

            // v23: 模板类型 + 动作分类合并（bodyweight/gym → strength）
            if (from < 23) {
              step = 'addColumn:workout_templates.type';
              // 表可能还没建（半迁移现场 / 极老库）→ 先确认再 ALTER
              if (await _tableExists(this, 'workout_templates')) {
                await addColumnIfNotExists(
                    m, workoutTemplates, workoutTemplates.type);
              }

              // 半迁移现场（表还没建全）也要能继续：先确认表在再改数据，
              // 否则会在 v20→v21 之前的残缺库上直接崩
              step = 'update:exercises.category';
              if (await _tableExists(this, 'exercises')) {
                // 动作库三类：strength / cardio / stretch
                // （bodyweight、gym 都是"按组按次"的力量动作，合并成一个）
                await customStatement(
                  "UPDATE exercises SET category = 'strength' "
                  "WHERE category IN ('bodyweight', 'gym')",
                );
              }

              // 含 cardio 动作的模板自动归为有氧
              // ⚠️ 注意：工作表中的 category 在 exercises 上，不在 items 上 ——
              // 必须 JOIN 动作表，否则会报 "no such column: category"
              step = 'update:workout_templates.type';
              if (await _tableExists(this, 'workout_templates') &&
                  await _tableExists(this, 'workout_template_items') &&
                  await _tableExists(this, 'exercises')) {
                await customStatement(
                "UPDATE workout_templates SET type = 'cardio' "
                'WHERE id IN ('
                'SELECT DISTINCT i.template_id FROM workout_template_items i '
                'JOIN exercises e ON e.id = i.exercise_id '
                  "WHERE e.category = 'cardio')",
                );
              }
            }

            // v24: 教练主动消息 + 结构化记忆 + 两个开关列 + 芯片列
            //
            // 纯 DDL + 加列，**没有任何数据变换** → 按 playbook 7.4 不包事务，
            // 靠 migration_helpers 的幂等助手收敛（半迁移现场重跑不会崩）。
            if (from < 24) {
              step = 'createTable:coach_memories';
              await createTableIfNotExists(m, coachMemories);
              step = 'createTable:coach_proactive_messages';
              await createTableIfNotExists(m, coachProactiveMessages);

              // 两个布尔列必须带 withDefault(true)：ALTER TABLE 加 NOT NULL 列
              // 时没有默认值会直接抛，老库升级即死。
              //
              // ⚠️ 先确认 user_settings 真的在：`addColumnIfNotExists` 靠
              // `PRAGMA table_info` 判存在，表**不存在**时它拿到的列清单是空的，
              // 于是会去执行 `ALTER TABLE user_settings ...` 直接报
              // "no such table"。半迁移现场 / 极老库里确实会出现这种库。
              if (await _tableExists(this, 'user_settings')) {
                step = 'addColumn:coach_memory_enabled';
                await addColumnIfNotExists(
                    m, userSettings, userSettings.coachMemoryEnabled);
                step = 'addColumn:coach_proactive_enabled';
                await addColumnIfNotExists(
                    m, userSettings, userSettings.coachProactiveEnabled);
              }

              // 半迁移现场 / 极老库兜底：表不在就跳过（v16 块本应已建过）
              step = 'addColumn:ai_chat_messages.chips';
              if (await _tableExists(this, 'ai_chat_messages')) {
                await addColumnIfNotExists(
                    m, aiChatMessages, aiChatMessages.chips);
              }

              for (final sql in kV24Indexes) {
                step = 'index:${_indexNameOf(sql)}';
                await customStatement(sql);
              }
            }

            // v25：user_settings.character_id（三角色形象系统，纯加一列）
            //
            // 不建表、不建索引、不写种子 DML、也不包事务（playbook 7.4：纯加列）。
            // `character_id` 的默认值写在列定义的 `withDefault(Constant('guga'))` 上 ——
            // `addColumnIfNotExists` 没有 defaultValue 参数（migration_helpers.dart:88
            // 只有 3 个位置参数），drift 的 `m.addColumn` 会把列定义里的默认值
            // 一起带进 `ALTER TABLE ... ADD COLUMN ... NOT NULL DEFAULT 'guga'`。
            if (from < 25) {
              // 半迁移现场兜底：极老库里 user_settings 可能还没建起来，
              // `addColumnIfNotExists` 靠 PRAGMA table_info 判存在，
              // 表不在会直接执行 ALTER 报 "no such table"（v24 块同款注释）。
              if (await _tableExists(this, 'user_settings')) {
                step = 'addColumn:character_id';
                await addColumnIfNotExists(
                    m, userSettings, userSettings.characterId);
              }
            }

            // v26：user_settings.ai_provider_id（多 AI 服务商，纯加一列可空）
            if (from < 26) {
              if (await _tableExists(this, 'user_settings')) {
                step = 'addColumn:ai_provider_id';
                await addColumnIfNotExists(
                    m, userSettings, userSettings.aiProviderId);
              }
            }

            // v27：user_settings.tts_config（云端音色，纯加一列可空）
            if (from < 27) {
              if (await _tableExists(this, 'user_settings')) {
                step = 'addColumn:tts_config';
                await addColumnIfNotExists(m, userSettings, userSettings.ttsConfig);
              }
            }

            // v29：倒计时朗读模式（every / last3）
            if (from < 29) {
              if (await _tableExists(this, 'user_settings')) {
                step = 'addColumn:countdown_voice_mode';
                await addColumnIfNotExists(
                    m, userSettings, userSettings.countdownVoiceMode);
              }
            }

            // v36：动作库瘦身 —— 演示下线后，随包导入的 1200 多条目录动作
            // 只剩"搜的时候碍事"。删掉没被任何计划/模板/训练记录引用的那些；
            // 被引用的保留（删了历史会挂空），它们从此就是普通动作。
            if (from < 36) {
              // 老库（v22 那种）可能还没有这些表，逐张确认再删
              final canClean = await _tableExists(this, 'exercises') &&
                  await _tableExists(this, 'workout_sets') &&
                  await _tableExists(this, 'plan_days') &&
                  await _tableExists(this, 'workout_template_exercises');
              if (canClean) {
                step = 'cleanup:catalog_exercises';
                final placeholders =
                    List.filled(kSeedExerciseRows.length, '?').join(',');
                await customStatement(
                  'DELETE FROM exercises '
                  'WHERE is_custom = 0 '
                  '  AND name NOT IN ($placeholders) '
                  '  AND id NOT IN (SELECT exercise_id FROM workout_sets) '
                  '  AND id NOT IN (SELECT exercise_id FROM plan_days) '
                  '  AND id NOT IN '
                  '      (SELECT exercise_id FROM workout_template_exercises)',
                  [for (final r in kSeedExerciseRows) r.$1],
                );
              }
              if (await _tableExists(this, 'exercises')) {
                // 删完把"常用动作"补齐（这一版新增了 26 条）
                await _seedMissingExercises(this);
              }
            }

            // v35：训练模板支持"整段做几轮"
            if (from < 35) {
              if (await _tableExists(this, 'workout_templates')) {
                step = 'addColumn:workout_templates.rounds';
                await addColumnIfNotExists(m, workoutTemplates, workoutTemplates.rounds);
              }
            }

            // v34：跟练计划支持"整段做几轮"
            if (from < 34) {
              if (await _tableExists(this, 'plans')) {
                step = 'addColumn:plans.plan_rounds';
                await addColumnIfNotExists(m, plans, plans.planRounds);
              }
            }

            // v33：计划增加练法（组次 / 跟练）
            if (from < 33) {
              if (await _tableExists(this, 'plans')) {
                step = 'addColumn:plans.plan_mode';
                await addColumnIfNotExists(m, plans, plans.planMode);
              }
            }

            // v30：动作库补齐标准动作（历史迁移，标准条目已随演示一起下线）
            //
            // 只插不改：老动作的 id 被 plan_days / workout_sets 引用，
            // 改名或删行都会让历史记录挂空。
            if (from < 30) {
              if (await _tableExists(this, 'exercises')) {
                step = 'seedExercises:v30';
                // 只查名字，别用 select(exercises)：极老库可能缺 created_at 之类
                // 后加的列，整行映射会直接空指针
                final existing = (await customSelect('SELECT name FROM exercises')
                        .get())
                    .map((r) => r.data['name'] as String)
                    .toSet();
                for (final row in kSeedExerciseRows) {
                  if (existing.contains(row.$1)) continue;
                  await into(exercises).insert(ExercisesCompanion.insert(
                        name: row.$1,
                        category: row.$2,
                        muscleGroup: Value(row.$3),
                        isCustom: const Value(false),
                      ));
                }
              }
            }

            // v28：身体照片增加拍摄角度分类（可空，允许跳过分类）
            if (from < 28) {
              if (await _tableExists(this, 'photos')) {
                step = 'addColumn:photos.category';
                await addColumnIfNotExists(m, photos, photos.category);
              }
            }

            // 成功：清掉可能存在的旧失败标记（清不掉不影响正确性）
            //
            // ⚠️ 这一行必须是独立语句，不能和上面注释并成一行 ——
            // 并进注释 = 静默不再清标记（迁移"失败过一次、重试成功"的用户，
            // 旧标记会留到下次冷启动，可能被启动期健检判成 unreadable 进失败页）。
            await MigrationFailureMarker.clear(baseDir: markerBaseDir);
          } catch (e) {
            // 迁移失败不是崩溃，是"可以重试的状态"：先留下可诊断的痕迹再上抛。
            // 写 marker 自身失败绝不能盖掉原始异常。
            try {
              await MigrationFailureMarker.record(
                fromVersion: from,
                targetVersion: to,
                failingStep: step,
                baseDir: markerBaseDir,
              );
            } catch (_) {
              // 忽略：原始异常更重要
            }
            rethrow;
          }
        },
      );
}

QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'fittrack.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

/// 内置动作种子数据
/// 内置动作表：(中文名, 分类, 肌群)
///
/// 动作库里只留这些"常用动作"：够排计划、够记组数，搜的时候也不会被
/// 一千多条冷门动作淹没（演示下线后，目录动作只剩干扰）。
const kSeedExerciseRows = <(String, String, String)>[
  // 徒手
  ('俯卧撑', 'strength', '胸部'),
  ('钻石俯卧撑', 'strength', '肱三头肌'),
  ('宽距俯卧撑', 'strength', '胸部'),
  ('平板支撑', 'strength', '核心'),
  ('侧平板支撑', 'strength', '核心'),
  ('仰卧起坐', 'strength', '腹部'),
  ('卷腹', 'strength', '腹部'),
  ('深蹲', 'strength', '腿部'),
  ('弓步蹲', 'strength', '腿部'),
  ('臀桥', 'strength', '臀部'),
  ('引体向上', 'strength', '背部'),
  ('悬垂举腿', 'strength', '腹部'),
  ('波比跳', 'cardio', '全身'),
  // 器械
  ('杠铃深蹲', 'strength', '腿部'),
  ('杠铃卧推', 'strength', '胸部'),
  ('杠铃硬拉', 'strength', '背部'),
  ('罗马尼亚硬拉', 'strength', '腿部'),
  ('杠铃划船', 'strength', '背部'),
  ('杠铃推举', 'strength', '肩部'),
  ('坐姿哑铃推肩', 'strength', '肩部'),
  ('哑铃弯举', 'strength', '肱二头肌'),
  ('哑铃侧平举', 'strength', '肩部'),
  ('哑铃飞鸟', 'strength', '胸部'),
  ('俯身飞鸟', 'strength', '背部'),
  ('绳索夹胸', 'strength', '胸部'),
  ('绳索下压', 'strength', '肱三头肌'),
  ('山羊挺身', 'strength', '背部'),
  ('农夫行走', 'strength', '全身'),
  ('腿举', 'strength', '腿部'),
  ('腿弯举', 'strength', '腿部'),
  ('腿屈伸', 'strength', '腿部'),
  ('坐姿划船', 'strength', '背部'),
  ('高位下拉', 'strength', '背部'),
  // 有氧
  ('跑步', 'cardio', '全身'),
  ('跳绳', 'cardio', '全身'),
  ('骑自行车', 'cardio', '腿部'),
  ('游泳', 'cardio', '全身'),
  ('椭圆机', 'cardio', '全身'),
  ('划船机', 'cardio', '全身'),
  // 拉伸
  ('腿部拉伸', 'stretch', '腿部'),
  ('肩背拉伸', 'stretch', '肩部'),
  ('全身拉伸', 'stretch', '全身'),
  ('站姿体侧拉伸', 'stretch', '核心'),

  // ── 常见徒手 / 核心 ──
  ('开合跳', 'cardio', '全身'),
  ('登山跑', 'cardio', '核心'),
  ('高抬腿', 'cardio', '腿部'),
  ('死虫式', 'strength', '核心'),
  ('鸟狗式', 'strength', '核心'),
  ('保加利亚分腿蹲', 'strength', '腿部'),
  ('相扑深蹲', 'strength', '腿部'),
  ('靠墙静蹲', 'strength', '腿部'),
  ('反向卷腹', 'strength', '腹部'),
  ('俄罗斯转体', 'strength', '腹部'),

  // ── 哑铃 / 器械（家用常见） ──
  ('哑铃卧推', 'strength', '胸部'),
  ('哑铃深蹲', 'strength', '腿部'),
  ('哑铃硬拉', 'strength', '背部'),
  ('哑铃划船', 'strength', '背部'),
  ('锤式弯举', 'strength', '肱二头肌'),
  ('仰卧臂屈伸', 'strength', '肱三头肌'),
  ('面拉', 'strength', '肩部'),
  ('直臂下压', 'strength', '背部'),
  ('壶铃摇摆', 'strength', '全身'),

  // ── 有氧 ──
  ('快走', 'cardio', '全身'),
  ('爬楼梯', 'cardio', '腿部'),
  ('动感单车', 'cardio', '腿部'),

  // ── 拉伸 ──
  ('猫牛式', 'stretch', '背部'),
  ('髋屈肌拉伸', 'stretch', '腿部'),
  ('胸部拉伸', 'stretch', '胸部'),
  ('腘绳肌拉伸', 'stretch', '腿部'),
];

/// 清掉没被任何计划 / 模板 / 训练记录引用的目录动作
///
/// v36 迁移里跑过一次，但真机上出现过"迁移没生效、列表还是 1200 条"，
/// 所以启动时再幂等跑一次（一条 DELETE，毫秒级）。
Future<int> pruneUnusedCatalogExercises(AppDatabase db) async {
  final placeholders = List.filled(kSeedExerciseRows.length, '?').join(',');
  return db.customUpdate(
    'DELETE FROM exercises '
    'WHERE is_custom = 0 '
    '  AND name NOT IN ($placeholders) '
    '  AND NOT EXISTS (SELECT 1 FROM workout_sets s '
    '       WHERE s.exercise_id = exercises.id) '
    '  AND NOT EXISTS (SELECT 1 FROM plan_days p '
    '       WHERE p.exercise_id = exercises.id) '
    '  AND NOT EXISTS (SELECT 1 FROM workout_template_exercises t '
    '       WHERE t.exercise_id = exercises.id)',
    variables: [for (final r in kSeedExerciseRows) Variable.withString(r.$1)],
    updates: {db.exercises},
  );
}

/// 补齐内置动作：按名字查重，只插缺的
///
/// 老库升级（v36）和"以后再加常用动作"都靠它 —— 不能用 [_seedExercises]，
/// 那是给全新库用的，会把用户的动作库灌成两份。
Future<void> _seedMissingExercises(AppDatabase db) async {
  final existing = (await db.customSelect('SELECT name FROM exercises').get())
      .map((r) => r.data['name'] as String)
      .toSet();
  final missing = kSeedExerciseRows.where((r) => !existing.contains(r.$1));
  if (missing.isEmpty) return;
  await db.batch((b) {
    for (final r in missing) {
      b.insert(
        db.exercises,
        ExercisesCompanion.insert(
          name: r.$1,
          category: r.$2,
          muscleGroup: Value(r.$3),
          isCustom: const Value(false),
        ),
      );
    }
  });
}

Future<void> _seedExercises(AppDatabase db) async {
  for (final e in kSeedExerciseRows) {
    await db.into(db.exercises).insert(ExercisesCompanion.insert(
          name: e.$1,
          category: e.$2,
          muscleGroup: Value(e.$3),
          isCustom: const Value(false),
        ));
  }

  // 静力动作默认计时（平板支撑 30 秒），供模板编辑识别为"时长"类型
  await db.customStatement(
    'UPDATE exercises SET default_duration_sec = 30 '
    "WHERE name = '平板支撑' AND default_duration_sec IS NULL",
  );
}

/// 内置食物库种子数据（每100g热量kcal）
Future<void> _seedFoodLibrary(AppDatabase db) async {
  // 幂等：v4 迁移块重跑时表已建好，种子已灌过就不再重复插入
  final existing = await db.select(db.foodLibrary).get();
  if (existing.isNotEmpty) return;

  final foods = [
    // 主食
    ('白米饭', 116, 2.6, 0.3, 25.9, 'staple'),
    ('馒头', 223, 7.0, 1.1, 44.2, 'staple'),
    ('面条(煮)', 110, 3.4, 0.3, 22.0, 'staple'),
    ('全麦面包', 246, 10.0, 3.4, 41.3, 'staple'),
    ('红薯', 86, 1.6, 0.1, 20.1, 'staple'),
    ('玉米', 112, 4.0, 1.2, 22.8, 'staple'),
    ('燕麦片', 377, 13.5, 6.7, 61.6, 'staple'),
    // 肉类
    ('鸡胸肉', 133, 31.0, 1.2, 0.0, 'meat'),
    ('鸡腿肉', 181, 20.0, 11.0, 0.0, 'meat'),
    ('猪瘦肉', 143, 20.3, 6.2, 1.5, 'meat'),
    ('牛肉(瘦)', 125, 20.2, 4.2, 0.2, 'meat'),
    ('鸡蛋', 144, 13.3, 8.8, 2.8, 'meat'),
    ('虾仁', 93, 20.0, 0.8, 0.0, 'meat'),
    ('三文鱼', 208, 20.4, 13.4, 0.0, 'meat'),
    // 蔬菜
    ('西兰花', 36, 4.1, 0.6, 4.3, 'vegetable'),
    ('番茄', 19, 0.9, 0.2, 3.5, 'vegetable'),
    ('黄瓜', 16, 0.8, 0.2, 2.9, 'vegetable'),
    ('菠菜', 28, 3.1, 0.4, 3.6, 'vegetable'),
    ('生菜', 16, 1.4, 0.2, 2.1, 'vegetable'),
    ('胡萝卜', 39, 1.0, 0.2, 8.8, 'vegetable'),
    // 水果
    ('苹果', 53, 0.2, 0.2, 13.5, 'fruit'),
    ('香蕉', 93, 1.4, 0.2, 22.0, 'fruit'),
    ('橙子', 48, 0.8, 0.2, 11.0, 'fruit'),
    ('西瓜', 31, 0.6, 0.1, 7.0, 'fruit'),
    // 零食/饮品
    ('牛奶(全脂)', 65, 3.0, 3.6, 4.9, 'drink'),
    ('豆浆', 31, 2.4, 1.3, 1.6, 'drink'),
    ('酸奶(原味)', 72, 3.5, 3.1, 8.4, 'drink'),
    ('坚果(杏仁)', 579, 21.2, 49.9, 21.6, 'snack'),
    ('黑巧克力', 546, 4.9, 31.3, 59.4, 'snack'),
  ];

  for (final f in foods) {
    await db.into(db.foodLibrary).insert(FoodLibraryCompanion.insert(
          name: f.$1,
          caloriesPer100g: f.$2.toDouble(),
          proteinPer100g: Value(f.$3),
          fatPer100g: Value(f.$4),
          carbsPer100g: Value(f.$5),
          category: f.$6,
        ));
  }
}

// ───────────────────── 训练模板种子 ─────────────────────

class _TemplateItemSeed {
  final String exerciseName;
  final int sets;
  final int? reps;
  final int? durationSec;

  const _TemplateItemSeed(
    this.exerciseName,
    this.sets, {
    this.reps,
    this.durationSec,
  });
}

class _TemplateSeed {
  final String name;
  final String difficulty;
  final String focus;
  final String type; // strength / cardio
  final int minutes;
  final String accent;
  final String description;
  final List<_TemplateItemSeed> items;

  const _TemplateSeed({
    required this.name,
    required this.difficulty,
    required this.focus,
    this.type = 'strength',
    required this.minutes,
    required this.accent,
    required this.description,
    required this.items,
  });
}

const _templateSeeds = [
  _TemplateSeed(
    name: '新手减脂',
    difficulty: '入门',
    focus: '全身',
    minutes: 15,
    accent: 'green',
    description: '低强度全身训练，适合刚开始减脂的用户',
    items: [
      _TemplateItemSeed('深蹲', 3, reps: 15),
      _TemplateItemSeed('俯卧撑', 3, reps: 10),
      _TemplateItemSeed('平板支撑', 3, durationSec: 30),
      _TemplateItemSeed('卷腹', 3, reps: 12),
    ],
  ),
  _TemplateSeed(
    name: '燃脂训练',
    difficulty: '中阶',
    focus: '全身',
    type: 'cardio',
    minutes: 20,
    accent: 'orange',
    description: '中等强度全身燃脂，高效消耗热量',
    items: [
      _TemplateItemSeed('深蹲', 4, reps: 15),
      _TemplateItemSeed('弓步蹲', 3, reps: 12),
      _TemplateItemSeed('俯卧撑', 3, reps: 12),
      _TemplateItemSeed('仰卧起坐', 4, reps: 15),
    ],
  ),
  _TemplateSeed(
    name: '高效HIIT',
    difficulty: '高阶',
    focus: '全身',
    type: 'cardio',
    minutes: 15,
    accent: 'red',
    description: '高强度间歇训练，快速燃烧',
    items: [
      _TemplateItemSeed('深蹲', 4, reps: 20),
      _TemplateItemSeed('俯卧撑', 3, reps: 15),
      _TemplateItemSeed('跳绳', 3, durationSec: 60),
      _TemplateItemSeed('卷腹', 3, reps: 20),
    ],
  ),
  _TemplateSeed(
    name: '办公室运动',
    difficulty: '入门',
    focus: '碎片',
    minutes: 10,
    accent: 'cyan',
    description: '无需器械，10 分钟碎片化训练',
    items: [
      _TemplateItemSeed('深蹲', 2, reps: 15),
      _TemplateItemSeed('俯卧撑', 2, reps: 10),
      _TemplateItemSeed('平板支撑', 2, durationSec: 30),
      _TemplateItemSeed('肩背拉伸', 2, durationSec: 60),
    ],
  ),
  _TemplateSeed(
    name: '睡前拉伸',
    difficulty: '入门',
    focus: '放松',
    minutes: 10,
    accent: 'purple',
    description: '放松全身肌肉，改善睡眠质量',
    items: [
      _TemplateItemSeed('全身拉伸', 2, durationSec: 60),
      _TemplateItemSeed('腿部拉伸', 3, durationSec: 60),
      _TemplateItemSeed('肩背拉伸', 2, durationSec: 60),
    ],
  ),
];

/// 写入内置训练模板（动作按名称匹配动作库）。
///
/// **幂等**：只在「一条内置模板都没有」时补种。
///
/// 为什么不按名字逐条补：用户可能改过内置模板的名字，逐条补会凭空多出一份
/// 默认模板（5 个变 6 个）。而"一条内置模板都不剩"只可能是被整体删掉了
/// （例如清空数据的旧实现），这时整组补回来才是对的。
///
/// 调用点三处：onCreate、v12 迁移块、`DataWipeService` 清空后的兜底补种。
Future<void> seedBuiltInTemplates(AppDatabase db) async {
  final builtIn = await (db.select(db.workoutTemplates)
        ..where((t) => t.isRecommended.equals(true)))
      .get();
  if (builtIn.isNotEmpty) return;

  final exercises = await db.select(db.exercises).get();
  final idByName = {for (final e in exercises) e.name: e.id};

  for (final t in _templateSeeds) {
    final templateId = await db.into(db.workoutTemplates).insert(
          WorkoutTemplatesCompanion.insert(
            name: t.name,
            difficulty: t.difficulty,
            focus: t.focus,
            type: Value(t.type),
            minutes: Value(t.minutes),
            description: Value(t.description),
            accentKey: Value(t.accent),
            isRecommended: const Value(true),
          ),
        );
    var order = 0;
    for (final item in t.items) {
      final exerciseId = idByName[item.exerciseName];
      if (exerciseId == null) continue;
      await db.into(db.workoutTemplateExercises).insert(
            WorkoutTemplateExercisesCompanion.insert(
              templateId: templateId,
              exerciseId: exerciseId,
              sortOrder: Value(order++),
              targetSets: Value(item.sets),
              targetReps: Value(item.reps),
              targetDurationSec: Value(item.durationSec),
            ),
          );
    }
  }
}
