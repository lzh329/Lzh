import 'ai_tool.dart';

/// 围度输入：三项都可空，但至少要有一项（由 [AiToolArgs.measurements] 保证）
class AiMeasurements {
  final double? waistCm;
  final double? hipCm;
  final double? chestCm;

  const AiMeasurements({this.waistCm, this.hipCm, this.chestCm});

  bool get isEmpty => waistCm == null && hipCm == null && chestCm == null;

  /// 只列出有值的项，如「腰围 80cm · 臀围 95cm」
  String get label {
    final parts = <String>[];
    if (waistCm != null) parts.add('腰围 ${_num(waistCm!)}cm');
    if (hipCm != null) parts.add('臀围 ${_num(hipCm!)}cm');
    if (chestCm != null) parts.add('胸围 ${_num(chestCm!)}cm');
    return parts.join(' · ');
  }

  static String _num(double v) {
    final rounded = v.roundToDouble();
    return v == rounded ? rounded.round().toString() : v.toStringAsFixed(1);
  }
}

/// 身体信息输入：三项都可空，但至少要有一项
class AiProfileInput {
  final double? heightCm;
  final String? gender; // male / female
  final int? birthYear;

  /// 目标体重（**公斤**，内部口径；工具入参用斤）
  final double? targetWeightKg;

  /// 活动水平：sedentary / light / moderate / active / very_active
  final String? activityLevel;

  const AiProfileInput({
    this.heightCm,
    this.gender,
    this.birthYear,
    this.targetWeightKg,
    this.activityLevel,
  });

  bool get isEmpty =>
      heightCm == null &&
      gender == null &&
      birthYear == null &&
      targetWeightKg == null &&
      activityLevel == null;

  static const genderLabels = {'male': '男', 'female': '女'};

  /// 如「身高 175cm · 男 · 1995 年生」，只列有值的项
  String get label {
    final parts = <String>[];
    if (heightCm != null) {
      final rounded = heightCm!.roundToDouble();
      parts.add('身高 ${heightCm == rounded ? rounded.round() : heightCm!.toStringAsFixed(1)}cm');
    }
    if (gender != null) parts.add(genderLabels[gender!] ?? gender!);
    if (birthYear != null) parts.add('$birthYear 年生');
        if (targetWeightKg != null) {
      parts.add('目标体重 ${AiToolFormat.jinFromKg(targetWeightKg!)} 斤');
    }
    if (activityLevel != null) {
      parts.add(const {
        'sedentary': '久坐',
        'light': '轻度活动',
        'moderate': '中度活动',
        'active': '高活动',
        'very_active': '极高活动',
      }[activityLevel]!);
    }
    return parts.join(' · ');
  }
}

/// 饮食目标输入：四项都可空，但至少要有一项
class AiDietTargetInput {
  final int? calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  const AiDietTargetInput({
    this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
  });

  bool get isEmpty =>
      calories == null && proteinG == null && carbsG == null && fatG == null;

  /// 如「每日 1800 千卡 · 蛋白 120g · 碳水 150g」，只列有值的项
  String get label {
    final parts = <String>[];
    if (calories != null) parts.add('每日 $calories 千卡');
    if (proteinG != null) parts.add('蛋白 ${_g(proteinG!)}g');
    if (carbsG != null) parts.add('碳水 ${_g(carbsG!)}g');
    if (fatG != null) parts.add('脂肪 ${_g(fatG!)}g');
    return parts.join(' · ');
  }

  static String _g(double v) {
    final rounded = v.roundToDouble();
    return v == rounded ? rounded.round().toString() : v.toStringAsFixed(1);
  }
}

/// manage_goal 的参数集合（create / complete / delete 共用）
class AiGoalCommand {
  final String action; // create / complete / delete
  final int? goalId;
  final String? type; // weight / frequency / custom
  final double? targetValue;
  final String? category;
  final DateTime? endDate;

  const AiGoalCommand({
    required this.action,
    this.goalId,
    this.type,
    this.targetValue,
    this.category,
    this.endDate,
  });

  bool get isCreate => action == 'create';

  /// 删除动作属于危险操作：确认卡走警示样式
  bool get isDestructive => AiGoalActions.destructive.contains(action);

  /// 目标展示单位：体重目标按「斤」，频率目标按「次」，其他不带单位
  String get unitLabel => switch (type) {
        'weight' => ' 斤',
        'frequency' => ' 次',
        _ => '',
      };

  /// 新建目标的确认文案，如「新建体重目标：140 斤」
  String get createDetail {
    final typeLabel = _typeLabels[type] ?? '自定义目标';
    final value = targetValue ?? 0;
    final rounded = value.roundToDouble();
    final text = value == rounded
        ? rounded.round().toString()
        : value.toStringAsFixed(1);
    return '新建$typeLabel：$text$unitLabel';
  }

  static const _typeLabels = {
    'weight': '体重目标',
    'frequency': '训练频率目标',
    'custom': '自定义目标',
  };
}

/// manage_goal 的 action 枚举
class AiGoalActions {
  AiGoalActions._();

  static const create = 'create';
  static const complete = 'complete';
  static const delete = 'delete';
  static const all = {create, complete, delete};

  /// 危险动作：删除目标（create / complete 不算）
  static const destructive = {delete};
}

/// delete_records 的记录类型
class AiRecordTypes {
  AiRecordTypes._();

  static const weight = 'weight';
  static const food = 'food';
  static const workout = 'workout';
  static const water = 'water';
  static const all = {weight, food, workout, water};

  static const labels = {
    weight: '体重',
    food: '饮食',
    workout: '训练',
    water: '饮水',
  };

  static String labelOf(String type) => labels[type] ?? '记录';

  /// 空记录时的提示，如「这天没有可删除的饮食记录」
  static AiToolException emptyOf(String type) =>
      AiToolException('这天没有可删除的${labelOf(type)}记录');
}

/// 动作库分类（数据库存英文：strength / cardio / stretch）
///
/// v23 迁移把 bodyweight/gym 合并成 strength —— 三类是唯一真相，
/// 再出现旧值就会在动作库卡片上 fallback 成英文 key。
class AiExerciseCategories {
  AiExerciseCategories._();

  static const strength = 'strength';
  static const cardio = 'cardio';
  static const stretch = 'stretch';

  static const all = {strength, cardio, stretch};

  /// 缺省分类（AI 没给 category 时新建动作用的兜底值）
  ///
  /// 数据库 `exercises.category` 列本身是无约束的 text，但整个 App 只认上面
  /// 四个值：分类筛选栏遍历 [all]、颜色 / 图标按 [labels] 取值（见 AppTheme）。
  /// 写 'other' 会让这个动作在筛选栏里消失、卡片上显示英文 'other'，
  /// 因此这里兜底到"力量"，保持动作库全部可取可用。
  static const fallback = strength;

  static const labels = {
    strength: '力量',
    cardio: '有氧',
    stretch: '拉伸',
  };

  /// 中文 / 英文别名 → 数据库枚举值
  static const aliases = <String, String>{
    strength: strength,
    '力量': strength,
    // 旧值兼容：老库 / 模型可能仍说 bodyweight / gym / 徒手 / 器械
    'bodyweight': strength,
    'body_weight': strength,
    'gym': strength,
    '徒手': strength,
    '自重': strength,
    '器械': strength,
    cardio: cardio,
    '有氧': cardio,
    stretch: stretch,
    '拉伸': stretch,
  };

  /// 归一化：非法 / 空值返回 null（由调用方决定抛异常还是忽略）
  static String? normalize(String raw) {
    final v = raw.trim().toLowerCase();
    if (v.isEmpty) return null;
    return aliases[v];
  }

  static String labelOf(String category) => labels[category] ?? category;
}

/// create_exercise 的入参（已校验、已归一化）
class AiExerciseInput {
  final String name;
  final String category; // bodyweight / gym / cardio / stretch
  final String? muscleGroup;
  final int? defaultReps;
  final int? defaultDurationSec;

  const AiExerciseInput({
    required this.name,
    required this.category,
    this.muscleGroup,
    this.defaultReps,
    this.defaultDurationSec,
  });

  String get categoryLabel => AiExerciseCategories.labelOf(category);

  /// 「器械 · 腿部 · 默认 12 次」：没有的项不出现
  String get metaLabel {
    final parts = <String>[
      categoryLabel,
      if (muscleGroup != null) muscleGroup!,
      if (defaultReps != null)
        '默认 $defaultReps 次'
      else if (defaultDurationSec != null)
        '默认 $defaultDurationSec 秒',
    ];
    return parts.join(' · ');
  }

  bool get hasDefaults => defaultReps != null || defaultDurationSec != null;
}

/// log_workout / update_workout 里的一行动作输入（与「记一笔」同口径）
///
/// 一行动作 = N 组 × 每组的次数/重量；不做逐组差异（补记是回忆，逐组记
/// 对用户和模型都是负担）。名字到 id 的映射在 writer 里查动作库。
class AiWorkoutExerciseInput {
  final String name;
  final int sets;
  final int? reps;
  final double? weightKg;

  /// 每组时长（秒）：由 schema 的 `minutes`（分钟）换算而来，
  /// 支持小数分钟（0.75 分钟 = 45 秒）。有氧/拉伸动作用它。
  final int? durationSec;

  const AiWorkoutExerciseInput({
    required this.name,
    required this.sets,
    this.reps,
    this.weightKg,
    this.durationSec,
  });
}

/// create_template 的单个动作（已校验）
class AiTemplateItemInput {
  final String exerciseName;
  final int sets;
  final int? reps;
  final int? durationSec;

  /// 该动作需要新建时才用到：分类（已归一化成 bodyweight 等英文值）
  ///
  /// null 表示模型没给，新建时按 [AiExerciseCategories.fallback] 兜底。
  final String? category;

  /// 该动作需要新建时才用到：目标肌群（≤10 字）
  final String? muscleGroup;

  const AiTemplateItemInput({
    required this.exerciseName,
    this.sets = 3,
    this.reps,
    this.durationSec,
    this.category,
    this.muscleGroup,
  });

  /// 「3×12」/「3×30s」
  String get targetLabel =>
      reps != null ? '$sets×$reps' : '$sets×${durationSec ?? 0}s';

  /// 查重用的键：trim + 小写（中文不受影响，英文 "Plank"/"plank" 视为同名）
  String get nameKey => exerciseName.trim().toLowerCase();

  /// 库里没有这个动作时，用于新建的入参（分类缺省走兜底值）
  AiExerciseInput toNewExercise() => AiExerciseInput(
        name: exerciseName,
        category: category ?? AiExerciseCategories.fallback,
        muscleGroup: muscleGroup,
      );
}

/// create_template 的入参（已校验、已归一化）
class AiTemplateCommand {
  final String name;
  final String difficulty; // 入门 / 中阶 / 高阶
  final String focus; // 全身 / 放松 / 碎片
  final int minutes;
  final String? description;
  final List<AiTemplateItemInput> items;

  /// 整段动作做几轮（1 = 各按自己的组数走一遍）
  final int rounds;

  /// 为 true 时，items 里库里没有的动作会在**同一次确认**里先创建再建模板
  ///
  /// 默认 false = 保持原行为（缺动作直接报错，让模型先 create_exercise）。
  final bool createMissingExercises;

  const AiTemplateCommand({
    required this.name,
    required this.difficulty,
    required this.focus,
    required this.minutes,
    this.description,
    required this.items,
    this.rounds = 1,
    this.createMissingExercises = false,
  });

  static const difficulties = ['入门', '中阶', '高阶'];
  static const focuses = ['全身', '放松', '碎片'];

  /// 难度别名（英文兼容）→ 中文枚举值
  static const difficultyAliases = <String, String>{
    '入门': '入门',
    'beginner': '入门',
    'easy': '入门',
    '中阶': '中阶',
    'intermediate': '中阶',
    'medium': '中阶',
    '高阶': '高阶',
    'advanced': '高阶',
    'hard': '高阶',
  };

  /// 侧重别名（英文兼容）→ 中文枚举值
  static const focusAliases = <String, String>{
    '全身': '全身',
    'full_body': '全身',
    'fullbody': '全身',
    'full': '全身',
    '放松': '放松',
    'relax': '放松',
    'relaxation': '放松',
    '碎片': '碎片',
    'fragment': '碎片',
    '碎片化': '碎片',
  };

  static String? difficultyOf(String raw) =>
      difficultyAliases[raw.trim().toLowerCase()];

  static String? focusOf(String raw) => focusAliases[raw.trim().toLowerCase()];

  /// 确认卡文案，如「新建模板：下肢力量 · 中阶 · 4 个动作 · 约 35 分钟」
  ///
  /// [missingCount] 是本次会顺手新建的动作数（预览阶段查库得到），
  /// 大于 0 时追加「（含新建 N 个动作）」，让用户一次看清到底要写多少数据。
  /// 确认卡上的逐条预览：一个动作一行
  ///
  /// 之前只给"4 个动作 · 约 12 分钟"这种汇总，用户点「确认记录」时根本不知道
  /// 里面是哪几个动作（用户原话：不应该把动作都列出来让我看一下吗）。
  List<AiPreviewRow> previewRows() => [
        for (var i = 0; i < items.length; i++)
          AiPreviewRow('${i + 1}', '${items[i].exerciseName} ${items[i].targetLabel}'),
      ];

  String detailWith({int missingCount = 0}) {
    final roundsPart = rounds > 1 ? ' × $rounds 轮' : '';
    final base = '新建模板：$name · $difficulty · ${items.length} 个动作$roundsPart · '
        '约 $minutes 分钟';
    return missingCount > 0 ? '$base（含新建 $missingCount 个动作）' : base;
  }

  /// 不需要新建动作时的文案（等价 [detailWith] 的默认值）
  String get detail => detailWith();
}
