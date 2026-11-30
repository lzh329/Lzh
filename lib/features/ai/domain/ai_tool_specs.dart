import 'package:fittrack/features/ai/domain/ai_merged_specs.dart';
/// 工具名常量、OpenAI function schema 与工具分类（纯数据，便于单测）
class AiToolSpecs {
  AiToolSpecs._();

  /// **回滚开关**：true 时模型看到旧的 20 个写工具（一个工具一个动作），
  /// false 时看到合并后的 8 个（工具名 + action）。
  ///
  /// 真机上如果模型对 action 枚举不适应（漏 action / 选错 action），
  /// 把这里改成 true 就能一行回到旧工具面 —— 底下 handler 完全没动过。
  static const bool useLegacyTools = false;

  // ── 记录类（写，需确认） ──
  static const logWeight = 'log_weight';
  static const logWater = 'log_water';
  static const logFood = 'log_food';
  static const logWorkout = 'log_workout';
  static const logMeasurements = 'log_measurements';
  static const updateWorkout = 'update_workout';

  // ── 设置类（写，需确认） ──
  static const setTargetWeight = 'set_target_weight';
  static const updateProfile = 'update_profile';
  static const setDietTarget = 'set_diet_target';
  static const setReminder = 'set_reminder';

  // ── 身体记录类（围度/体脂，body_metrics 表） ──
  static const queryMeasurements = 'query_measurements';
  static const updateMeasurement = 'update_measurement';
  static const deleteMeasurement = 'delete_measurement';

  // ── 管理类（写，需确认；delete_records / wipe_all_data 为危险操作） ──
  static const manageGoal = 'manage_goal';
  static const deleteRecords = 'delete_records';
  static const deleteTemplate = 'delete_template';
  static const deleteWorkout = 'delete_workout';
  static const wipeAllData = 'wipe_all_data';

  // ── 动作库 / 模板类（create_* 写需确认，query_exercises 只读） ──
  static const createExercise = 'create_exercise';
  static const createExercises = 'create_exercises';
  static const createTemplate = 'create_template';

  // ── 训练计划类（query 只读；其余写需确认，delete 为危险操作） ──
  //
  // 与「训练模板」的区别：模板是一组动作、不带日期；计划是「星期几 + 一组动作」。
  // 首页的今日训练、到点开练都由计划驱动，模板只是搭积木的素材。
  static const queryPlans = 'query_plans';
  static const createPlan = 'create_plan';
  static const updatePlan = 'update_plan';
  static const deletePlan = 'delete_plan';
  static const activatePlan = 'activate_plan';

  // ── 训练启动类（写语义：走确认卡；不落库，所以不算危险操作） ──
  static const startWorkout = 'start_workout';

  // ── 只读类（自动执行） ──
  static const queryStats = 'query_stats';
  static const searchFood = 'search_food';
  static const queryExercises = 'query_exercises';
  static const queryWorkouts = 'query_workouts';

  // ── 联网类（只读，自动执行） ──
  static const webSearch = 'web_search';
  static const fetchUrl = 'fetch_url';

  /// 危险工具（删除数据）：确认卡必须用警示样式
  static const Set<String> destructiveTools = {
    deleteRecords,
    deleteTemplate,
    deleteMeasurement,
    deleteWorkout,
    deletePlan,
    wipeAllData,
  };

  /// 只读工具：无需用户确认，直接执行
  ///
  /// 联网搜索 / 读网页也只读：不碰本地数据，不需要确认卡。
  static const Set<String> readOnlyTools = {
    queryStats,
    searchFood,
    queryExercises,
    queryMeasurements,
    queryWorkouts,
    queryPlans,
    webSearch,
    fetchUrl,
  };

  /// 需要用户确认的写操作
  ///
  /// [startWorkout] 也在这里：它不写库，但会把用户带进训练页（界面跳转
  /// 属于"用户可感知的副作用"），所以同样必须先弹确认卡。
  static const Set<String> writeTools = {
    logWeight,
    logWater,
    logFood,
    logWorkout,
    logMeasurements,
    updateWorkout,
    setTargetWeight,
    updateProfile,
    setDietTarget,
    setReminder,
    manageGoal,
    deleteRecords,
    deleteTemplate,
    deleteMeasurement,
    deleteWorkout,
    updateMeasurement,
    wipeAllData,
    createExercise,
    createExercises,
    createTemplate,
    createPlan,
    updatePlan,
    deletePlan,
    activatePlan,
    startWorkout,
  };

  static bool isDestructive(String name) => destructiveTools.contains(name);

  static bool isReadOnly(String name) => readOnlyTools.contains(name);

  /// 联网类工具（web_search / fetch_url）——「联网搜索」开关关闭时整体摘掉
  static const Set<String> webTools = {webSearch, fetchUrl};

  /// 按开关裁剪后的工具清单。**搜索与读网页是两个独立开关**：
  ///
  /// - [searchEnabled]：`web_search` 走服务商的搜索接口（按次计费，且只有
  ///   DeepSeek 有），关掉就摘掉；
  /// - [fetchEnabled]：`fetch_url` 有**本地抓取兜底**，任何服务商都能用，
  ///   只有用户把「联网」总开关关掉时才摘。
  ///
  /// 把两者拆开是因为旧实现一关就两个一起摘 → 非 DeepSeek 用户连"打开链接"
  /// 都做不到（用户反馈"嘎教练打不开链接"的直接原因）。
  /// [defs] 本身保持 28 个不变（单测锁全集、执行器仍认识这两个名字）。
  static List<Map<String, dynamic>> defsFor({
    bool searchEnabled = true,
    bool fetchEnabled = true,
  }) {
    if (searchEnabled && fetchEnabled) return defs;
    final dropped = <String>{
      if (!searchEnabled) webSearch,
      if (!fetchEnabled) fetchUrl,
    };
    return [
      for (final def in defs)
        if (!dropped.contains(_nameOf(def))) def,
    ];
  }

  /// 取一条 function schema 的工具名（结构固定，取不到就返回空串）
  static String _nameOf(Map<String, dynamic> def) {
    final function = def['function'];
    if (function is! Map) return '';
    final name = function['name'];
    return name is String ? name : '';
  }

  /// 模型看到的工具清单：7 个只读 + 8 个合并写 = 15 个
  ///
  /// [useLegacyTools] 为 true 时回落到旧的 20 个写工具 + 只读（共 28 个）。
  static List<Map<String, dynamic>> get defs => useLegacyTools
      ? legacyDefs
      : <Map<String, dynamic>>[
          ...mergedWriteDefs,
          for (final d in legacyDefs)
            if (readOnlyTools.contains(_nameOf(d))) d,
        ];

  /// 计划排期参数：create_plan / update_plan 共用一份，避免两处 schema 走样
  static const _planDaysParam = <String, dynamic>{
    'type': 'array',
    'description': '周排期：每天给 day_of_week（0=周日 … 6=周六）加动作清单。'
        'update 时只传要改的那几天，没传的天保持不变。',
    'items': {
      'type': 'object',
      'properties': {
        'day_of_week': {
          'type': 'integer',
          'description': '0=周日 1=周一 … 6=周六',
        },
        'items': {
          'type': 'array',
          'items': {
            'type': 'object',
            'properties': {
              'exercise_name': {'type': 'string'},
              'sets': {'type': 'integer'},
              'reps': {'type': 'integer'},
              'seconds': {
                'type': 'integer',
                'description': '计时类动作的每组秒数（5~600）',
              },
              'weight_kg': {'type': 'number', 'description': '目标重量（公斤）'},
              'rest_sec': {'type': 'integer', 'description': '组间休息（秒），默认 90'},
              'category': {
                'type': 'string',
                'enum': ['strength', 'cardio', 'stretch'],
                'description': '仅当这个动作库里没有、需要新建时用：分类（徒手 / 器械 / 有氧 / 拉伸）',
              },
              'muscle_group': {
                'type': 'string',
                'description': '仅当这个动作需要新建时用：目标肌群，如"腿部"，10 字以内',
              },
            },
            'required': ['exercise_name'],
          },
        },
      },
      'required': ['day_of_week', 'items'],
    },
  };

  /// 旧工具面（一个工具一个动作），保留给回滚用
  @Deprecated('合并后由 AiMergedTools + ai_tool_router 提供，仅 useLegacyTools 时使用')
  ///
  /// ⚠️ 没有必填参数的工具**不要**写 `'required': []`：
  /// 空数组会被部分 OpenAI 兼容网关判为非法 schema 并返回 400，直接省略该键即可。
  static const legacyDefs = <Map<String, dynamic>>[
    // ───────── 记录类 ─────────
    {
      'type': 'function',
      'function': {
        'name': logWeight,
        'description': '记录用户某一天称的体重。用户明确说"我称了/体重是 xx 斤"时才调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'weight_jin': {
              'type': 'number',
              'description': '体重，单位斤（1 斤 = 0.5 公斤），范围 40~600',
            },
            'date': {
              'type': 'string',
              'description': '日期 YYYY-MM-DD，默认今天；不允许未来日期',
            },
          },
          'required': ['weight_jin'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': logWater,
        'description': '记录用户今天喝了几杯水（每杯约 200ml）',
        'parameters': {
          'type': 'object',
          'properties': {
            'cups': {'type': 'integer', 'description': '今天累计杯数，1~30'},
          },
          'required': ['cups'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': logFood,
        'description': '记录用户吃了什么。需要你估算每 100 克热量后一起提交。',
        'parameters': {
          'type': 'object',
          'properties': {
            'food_name': {
              'type': 'string',
              'description': '食物名称，如"牛肉面""米饭"',
            },
            'grams': {'type': 'number', 'description': '估算重量（克），1~2000'},
            'meal_type': {
              'type': 'string',
              'enum': ['breakfast', 'lunch', 'dinner', 'snack'],
              'description': '餐次：早餐/午餐/晚餐/加餐',
            },
            'calories_per_100g': {
              'type': 'number',
              'description': '你估算的每 100 克热量（千卡），0~900',
            },
            'protein_per_100g': {
              'type': 'number',
              'description': '你估算的每 100 克蛋白质（克），0~100；估不出来就别给',
            },
            'fat_per_100g': {
              'type': 'number',
              'description': '你估算的每 100 克脂肪（克），0~100；估不出来就别给',
            },
            'carbs_per_100g': {
              'type': 'number',
              'description': '你估算的每 100 克碳水（克），0~100；估不出来就别给',
            },
          },
          'required': ['food_name', 'grams', 'meal_type', 'calories_per_100g'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': logWorkout,
        'description': '记录用户完成的一次训练。给了 exercises 就按动作+组次重记（记一笔格式），'
            '不给则只记时长。',
        'parameters': {
          'type': 'object',
          'properties': {
            'workout_type': {
              'type': 'string',
              'enum': ['力量', '有氧', '拉伸', '其他'],
              'description': '训练类型',
            },
            'minutes': {'type': 'integer', 'description': '训练时长（分钟），1~300'},
            'note': {
              'type': 'string',
              'description': '训练内容简述，如"深蹲 4 组 × 12 次、卧推 4 组 × 10 次"',
            },
            'date': {
              'type': 'string',
              'description': '日期 YYYY-MM-DD，默认今天；补记过去几天时给日期',
            },
            'template_name': {
              'type': 'string',
              'description': '按模板补记时给模板名（与 query_stats 的 templates '
                  '一致）。给了它就不用再列 exercises —— 组次/时长由模板决定。'
                  '用户说"用 XX 模板补记"时**优先用它，不要自己把模板翻译成 '
                  'exercises**（翻译会丢组次）',
            },
            'exercises': {
              'type': 'array',
              'description': '动作清单（可空）。动作名必须是动作库里的名字，'
                  '不确定先查 query_exercises。',
              'items': {
                'type': 'object',
                'properties': {
                  'name': {'type': 'string', 'description': '动作名，如"深蹲"'},
                  'sets': {
                    'type': 'integer',
                    'description': '组数，默认 1',
                  },
                  'reps': {
                    'type': 'integer',
                    'description': '每组次数。**力量动作必须填**，'
                        '如"深蹲 4 组 × 12 次"→ reps=12',
                  },
                  'minutes': {
                    'type': 'number',
                    'description': '每组时长（分钟）。**有氧/拉伸动作必须填**，'
                        '如"跑步 30 分钟"→ minutes=30；可带小数（0.75 = 45 秒）',
                  },
                  'weight_kg': {
                    'type': 'number',
                    'description': '每组重量（kg），自重/空杠不填',
                  },
                },
                'required': ['name'],
              },
            },
          },
          'required': ['workout_type', 'minutes'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': logMeasurements,
        'description': '记录腰围 / 臀围 / 胸围围度。用户说"腰围 80 了""量了下三围"时调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'waist_cm': {'type': 'number', 'description': '腰围（厘米），30~200'},
            'hip_cm': {'type': 'number', 'description': '臀围（厘米），30~200'},
            'chest_cm': {'type': 'number', 'description': '胸围（厘米），30~200'},
            'weight_jin': {
              'type': 'number',
              'description': '同时记录的体重（斤），40~600；不给就用最新一次体重',
            },
            'date': {
              'type': 'string',
              'description': '日期 YYYY-MM-DD，默认今天；不允许未来日期',
            },
          },
        },
      },
    },
    // ───────── 设置类 ─────────
    {
      'type': 'function',
      'function': {
        'name': setTargetWeight,
        'description': '设置用户的体重目标（"我想瘦到 140 斤""定个目标 140 斤"）。',
        'parameters': {
          'type': 'object',
          'properties': {
            'target_jin': {
              'type': 'number',
              'description': '目标体重，单位斤，40~600',
            },
          },
          'required': ['target_jin'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': updateProfile,
        'description': '更新身体信息（身高 / 性别 / 出生年份），用于算 BMI 与基础代谢。',
        'parameters': {
          'type': 'object',
          'properties': {
            'height_cm': {'type': 'number', 'description': '身高（厘米），100~250'},
            'gender': {
              'type': 'string',
              'enum': ['male', 'female'],
              'description': '性别：男 / 女',
            },
            'birth_year': {
              'type': 'integer',
              'description': '出生年份，如 1995；1920 到（今年-10）之间',
            },
            'target_weight_jin': {
              'type': 'number',
              'description': '目标体重（斤），50~500；注意是斤不是公斤',
            },
            'activity_level': {
              'type': 'string',
              'enum': [
                'sedentary',
                'light',
                'moderate',
                'active',
                'very_active',
              ],
              'description': '活动水平：久坐 / 轻度 / 中度 / 高 / 极高（用于算 TDEE）',
            },
          },
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': setDietTarget,
        'description': '设置每日饮食目标（热量与三大宏量）。用户说"每天吃 1800 千卡"时调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'calories': {
              'type': 'integer',
              'description': '每日热量目标（千卡），800~5000',
            },
            'protein_g': {'type': 'number', 'description': '每日蛋白目标（克），0~500'},
            'carbs_g': {'type': 'number', 'description': '每日碳水目标（克），0~500'},
            'fat_g': {'type': 'number', 'description': '每日脂肪目标（克），0~500'},
          },
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': setReminder,
        'description': '开启 / 关闭每日称重提醒，可指定时间。用户说"每天 9 点提醒我称重"时调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'enabled': {
              'type': 'boolean',
              'description': 'true 开启每日提醒，false 关闭',
            },
            'hour': {'type': 'integer', 'description': '提醒小时 0~23，默认 9'},
            'minute': {'type': 'integer', 'description': '提醒分钟 0~59，默认 0'},
          },
          'required': ['enabled'],
        },
      },
    },
    // ───────── 管理类 ─────────
    {
      'type': 'function',
      'function': {
        'name': manageGoal,
        'description': '管理训练 / 体重目标：新建、标记完成、删除。不确定 id 时先 query_stats。',
        'parameters': {
          'type': 'object',
          'properties': {
            'action': {
              'type': 'string',
              'enum': ['create', 'complete', 'delete'],
              'description': 'create 新建 / complete 标记完成 / delete 删除',
            },
            'goal_id': {
              'type': 'integer',
              'description':
                  '目标 id（complete / delete 必填，来自 query_stats 的 goals）',
            },
            'type': {
              'type': 'string',
              'enum': ['weight', 'frequency', 'custom'],
              'description': '目标类型（create 必填）：体重 / 训练频率 / 自定义',
            },
            'target_value': {
              'type': 'number',
              'description': '目标数值（create 必填，大于 0）；体重目标的单位是斤',
            },
            'category': {
              'type': 'string',
              'description': '自定义目标的分类标签，可省略',
            },
            'end_date': {
              'type': 'string',
              'description': '结束日期 YYYY-MM-DD，可省略',
            },
          },
          'required': ['action'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': deleteTemplate,
        'description': '删除一个训练模板。id 来自 query_stats 的 templates 列表；危险操作，先说清后果。',
        'parameters': {
          'type': 'object',
          'properties': {
            'id': {
              'type': 'integer',
              'description': '模板 id（来自 query_stats 的 templates）',
            },
          },
          'required': ['id'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': deleteRecords,
        'description': '删除某一天的记录（体重 / 饮食 / 训练 / 饮水）。危险操作，先说清后果。',
        'parameters': {
          'type': 'object',
          'properties': {
            'type': {
              'type': 'string',
              'enum': ['weight', 'food', 'workout', 'water'],
              'description': '要删除的记录类型',
            },
            'date': {
              'type': 'string',
              'description': '日期 YYYY-MM-DD，默认今天；不允许未来日期',
            },
          },
          'required': ['type'],
        },
      },
    },
    // ───────── 只读类 ─────────
    {
      'type': 'function',
      'function': {
        'name': queryStats,
        'description': '查询用户的体重、训练、饮水、饮食统计，以及目标与训练模板列表'
            '（只读，不修改数据）',
        'parameters': {
          'type': 'object',
          'properties': {
            'range': {
              'type': 'string',
              'enum': ['week', 'month', 'all'],
              'description': '统计范围：本周 / 本月 / 全部',
            },
          },
          'required': ['range'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': searchFood,
        'description': '在食物库里搜索食物的热量（只读）。想确认热量再记录时先搜一下。',
        'parameters': {
          'type': 'object',
          'properties': {
            'query': {
              'type': 'string',
              'description': '搜索关键词，如"牛肉面"，20 字以内',
            },
          },
          'required': ['query'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': queryExercises,
        'description': '查看动作库里有哪些动作（只读）。建训练模板前、或不确定某个动作是否已在库里时先查。',
        'parameters': {
          'type': 'object',
          'properties': {
            'query': {
              'type': 'string',
              'description': '动作名关键词，如"深蹲"，20 字以内；不给则列出前 8 个动作',
            },
            'category': {
              'type': 'string',
              'enum': ['strength', 'cardio', 'stretch'],
              'description': '分类筛选：徒手 / 器械 / 有氧 / 拉伸，可省略',
            },
          },
        },
      },
    },
    // ───────── 动作库 / 模板类（写，需确认） ─────────
    {
      'type': 'function',
      'function': {
        'name': createExercise,
        'description': '往动作库里新增一个自定义动作。动作库里没有这个动作、但用户想练 / 想加进模板时调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'name': {
              'type': 'string',
              'description': '动作名称，如"保加利亚分腿蹲"，1~30 字',
            },
            'category': {
              'type': 'string',
              'enum': ['strength', 'cardio', 'stretch'],
              'description': '分类：徒手 / 器械 / 有氧 / 拉伸',
            },
            'muscle_group': {
              'type': 'string',
              'description': '目标肌群，如"腿部""胸部"，10 字以内，可省略',
            },
            'default_reps': {
              'type': 'integer',
              'description': '默认次数，1~100，可省略',
            },
            'default_duration_sec': {
              'type': 'integer',
              'description': '默认时长（秒），5~600，可省略；计时类动作用',
            },
          },
          'required': ['name', 'category'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': createExercises,
        'description': '一次往动作库批量新增多个动作（最多 10 个）。用户一次列出好几个库里没有的动作时用这个，'
            '不要逐个调用 create_exercise。同名动作会自动跳过。',
        'parameters': {
          'type': 'object',
          'properties': {
            'exercises': {
              'type': 'array',
              'description': '要新增的动作，1~10 个',
              'items': {
                'type': 'object',
                'properties': {
                  'name': {
                    'type': 'string',
                    'description': '动作名称，如"开合跳"，1~30 字',
                  },
                  'category': {
                    'type': 'string',
                    'enum': ['strength', 'cardio', 'stretch'],
                    'description': '分类：徒手 / 器械 / 有氧 / 拉伸',
                  },
                  'muscle_group': {
                    'type': 'string',
                    'description': '目标肌群，如"腿部"，10 字以内，可省略',
                  },
                  'default_reps': {
                    'type': 'integer',
                    'description': '默认次数，1~100，可省略',
                  },
                  'default_duration_sec': {
                    'type': 'integer',
                    'description': '默认时长（秒），5~600，可省略；计时类动作用',
                  },
                },
                'required': ['name', 'category'],
              },
            },
          },
          'required': ['exercises'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': createTemplate,
        'description': '新建一个训练模板（一组动作 + 组数次数）。用户一次列出多个动作要建模板时，'
            '直接一次调用本工具：把 create_missing_exercises 设成 true，'
            '动作的 category / muscle_group 一并给出，缺失的动作会和模板在同一次确认里一起建好。',
        'parameters': {
          'type': 'object',
          'properties': {
            'name': {
              'type': 'string',
              'description': '模板名称，如"下肢力量"，1~30 字',
            },
            'difficulty': {
              'type': 'string',
              'enum': ['入门', '中阶', '高阶'],
              'description': '难度：入门 / 中阶 / 高阶',
            },
            'focus': {
              'type': 'string',
              'enum': ['全身', '放松', '碎片'],
              'description': '侧重：全身 / 放松 / 碎片（碎片=碎片时间短练）',
            },
            'minutes': {
              'type': 'integer',
              'description': '预计时长（分钟），5~180',
            },
            'description': {
              'type': 'string',
              'description': '一句话说明，100 字以内，可省略',
            },
            'create_missing_exercises': {
              'type': 'boolean',
              'description': 'true = 动作库里没有的动作在同一次确认里先建好再建模板；'
                  'false / 省略 = 缺动作时直接失败，需要你先 create_exercise',
            },
            'items': {
              'type': 'array',
              'description': '动作列表，1~40 项（超过 40 会拒绝，请分两次建）',
              'items': {
                'type': 'object',
                'properties': {
                  'exercise_name': {
                    'type': 'string',
                    'description': '动作名，须与动作库里的名称一致',
                  },
                  'sets': {
                    'type': 'integer',
                    'description': '组数，1~10，默认 3',
                  },
                  'reps': {
                    'type': 'integer',
                    'description': '每组次数，1~100',
                  },
                  'duration_sec': {
                    'type': 'integer',
                    'description': '每组时长（秒），5~600；计时类动作（平板支撑等）用',
                  },
                  'category': {
                    'type': 'string',
                    'enum': ['strength', 'cardio', 'stretch'],
                    'description': '仅当这个动作库里没有、需要新建时用：分类（徒手 / 器械 / 有氧 / 拉伸）',
                  },
                  'muscle_group': {
                    'type': 'string',
                    'description': '仅当这个动作需要新建时用：目标肌群，如"腿部"，10 字以内',
                  },
                },
                'required': ['exercise_name'],
              },
            },
          },
          'required': ['name', 'difficulty', 'focus', 'minutes', 'items'],
        },
      },
    },
    // ───────── 训练启动类（写语义，需确认；不落库） ─────────
    {
      'type': 'function',
      'function': {
        'name': startWorkout,
        'description': '按训练模板直接开始训练（会跳进训练页并初始化好组数 / 计时）。'
            '用户说"用 XX 模板开练""直接开始训练""帮我打开模板"时调用，不要只描述模板内容。',
        'parameters': {
          'type': 'object',
          'properties': {
            'template_name': {
              'type': 'string',
              'description': '模板名称，须与已有模板一致（不区分大小写），1~30 字',
            },
            'rest_sec': {
              'type': 'integer',
              'description': '动作间休息时长（秒），10~300；不给就用用户设置里的默认休息',
            },
          },
          'required': ['template_name'],
        },
      },
    },
    // ───────── 训练记录增删改查（写需确认；query 只读） ─────────
    {
      'type': 'function',
      'function': {
        'name': updateWorkout,
        'description': '修改一条已有训练记录（按 id）。会整体替换这条记录的动作清单，'
            '需要先 query_workouts 拿到 workout_id。',
        'parameters': {
          'type': 'object',
          'properties': {
            'workout_id': {'type': 'integer', 'description': '要改的训练记录 id'},
            'note': {
              'type': 'string',
              'description': '可选，更新备注',
            },
            'minutes': {
              'type': 'integer',
              'description': '可选：把这条记录的时长改成 N 分钟（1~600）。'
                  '**用户没说要改时长就不要传**，不传则时长保持不变。',
            },
            'exercises': {
              'type': 'array',
              'description': '替换后的动作清单（动作名须在库里，不确定先查 query_exercises）。'
                  '**不传 = 不动动作清单**（只改时长/备注时用）；传了则整体替换。',
              'items': {
                'type': 'object',
                'properties': {
                  'name': {'type': 'string', 'description': '动作名，如"深蹲"'},
                  'sets': {'type': 'integer', 'description': '组数，默认 1'},
                  'reps': {'type': 'integer', 'description': '每组次数'},
                  'weight_kg': {'type': 'number', 'description': '每组重量（kg）'},
                },
                'required': ['name'],
              },
            },
          },
          'required': ['workout_id'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': deleteWorkout,
        'description': '删除一条训练记录（按 id）。删除前必须先 query_workouts 拿到 workout_id 并跟用户确认。',
        'parameters': {
          'type': 'object',
          'properties': {
            'workout_id': {'type': 'integer', 'description': '要删除的训练记录 id'},
          },
          'required': ['workout_id'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': queryWorkouts,
        'description': '查看最近的训练记录明细（日期 / 类型 / 时长 / 动作与组次重）。'
            '用户问"我最近练了啥""上次深蹲多重"或要改/删某条训练时先查。',
        'parameters': {
          'type': 'object',
          'properties': {
            'count': {
              'type': 'integer',
              'description': '返回最近几条（默认 7，最多 20）',
            },
          },
        },
      },
    },
    // ───────── 联网类（只读，自动执行） ─────────
    {
      'type': 'function',
      'function': {
        'name': webSearch,
        'description': '联网搜索最新信息（只读）。新闻、价格、赛事、政策、产品发布这类'
            '有时效性的事实先搜一下，别凭记忆答。',
        'parameters': {
          'type': 'object',
          'properties': {
            'query': {
              'type': 'string',
              'description': '搜索关键词，1~128 字，写清楚要查什么',
            },
            'count': {
              'type': 'integer',
              'description': '要几条结果，1~10，默认 5；回传给模型的最多 5 条',
            },
          },
          'required': ['query'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': fetchUrl,
        'description': '读取一个公开网页的正文（只读，返回 Markdown）。用户发来链接、'
            '或需要看搜索结果全文时调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'url': {
              'type': 'string',
              'description': '要读取的网址，必须是 http / https 公网链接（内网地址读不了）',
            },
          },
          'required': ['url'],
        },
      },
    }, // ───────── 身体记录类：围度 / 体脂（body_metrics 表） ─────────
    {
      'type': 'function',
      'function': {
        'name': queryMeasurements,
        'description': '查询围度/体脂记录（腰围、臀围、胸围、体重）与各部位最新值。'
            '用户问"我腰围多少 / 最近身体记录"时调用。',
        'parameters': {
          'type': 'object',
          'properties': {
            'limit': {
              'type': 'integer',
              'description': '最近几条（1~30，默认 10）',
            },
          },
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': updateMeasurement,
        'description': '修改一条围度/体脂记录的数值。给出 id，或"日期 + 部位"来定位；'
            '至少给出一个要改的数值字段。',
        'parameters': {
          'type': 'object',
          'properties': {
            'id': {
              'type': 'integer',
              'description': '记录 id（query_measurements 里能看到）'
            },
            'date': {
              'type': 'string',
              'description': '记录日期，如 2025-03-04（与 part 搭配定位）'
            },
            'part': {
              'type': 'string',
              'enum': ['waist', 'hip', 'chest', 'weight'],
              'description': '部位：waist=腰围 / hip=臀围 / chest=胸围 / weight=体重',
            },
            'value': {'type': 'number', 'description': '新数值（厘米或公斤）'},
            'note': {'type': 'string', 'description': '备注（可选）'},
          },
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': deleteMeasurement,
        'description': '删除一条围度/体脂记录（危险操作，需要用户确认）。按 id 删除。',
        'parameters': {
          'type': 'object',
          'properties': {
            'id': {
              'type': 'integer',
              'description': '要删除的记录 id（query_measurements 里能看到）'
            },
          },
        },
      },
    },
    // ───────── 管理类：清空全部数据（毁灭性，红卡 + 二次确认） ─────────
    {
      'type': 'function',
      'function': {
        'name': wipeAllData,
        'description': '清空 APP 内的全部数据（训练/体重/饮食/饮水/目标/聊天记录/照片），'
            '并自动保留一份完整备份。只在用户明确说"清空/删除全部数据"时才可调用，'
            '调用前必须先告知会自动留备份。不可逆。',
        'parameters': {
          'type': 'object',
          'properties': {
            'confirm': {
              'type': 'string',
              'description': '用户原话，例如"清空全部数据"（用于留痕）',
            },
          },
        },
      },
    },

    // ───────── 训练计划类 ─────────
    {
      'type': 'function',
      'function': {
        'name': queryPlans,
        'description': '查看训练计划与今日排期（只读）。排计划前先调它，别重复建。',
        'parameters': {'type': 'object', 'properties': {}},
      },
    },
    {
      'type': 'function',
      'function': {
        'name': createPlan,
        'description': '新建按周排期的训练计划（首页「今日训练」按它排）。'
            '用户说"一周三练 / 周一练胸周三练背"时用它，不要用 create_template。',
        'parameters': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string', 'description': '计划名（30 字以内）'},
            'note': {'type': 'string', 'description': '说明（可选）'},
            'days': _planDaysParam,
            'create_missing_exercises': {
              'type': 'boolean',
              'description': '库里缺的动作是否顺手新建（默认 false）',
            },
          },
          'required': ['name', 'days'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': updatePlan,
        'description': '修改训练计划：可改名、替换某几天的排期、把某天改成休息。',
        'parameters': {
          'type': 'object',
          'properties': {
            'id': {'type': 'integer', 'description': '计划 id（先 query_plans 拿）'},
            'name': {'type': 'string', 'description': '新的计划名（可选）'},
            'days': _planDaysParam,
            'clear_days': {
              'type': 'array',
              'items': {'type': 'integer'},
              'description': '把这些星期几改成休息',
            },
          },
          'required': ['id'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': deletePlan,
        'description': '删除训练计划（连同整周排期，删了无法恢复）。',
        'parameters': {
          'type': 'object',
          'properties': {
            'id': {'type': 'integer', 'description': '计划 id（先 query_plans 拿）'},
          },
          'required': ['id'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': activatePlan,
        'description': '把某个训练计划设为当前计划（同时只保留一个）。',
        'parameters': {
          'type': 'object',
          'properties': {
            'id': {'type': 'integer', 'description': '计划 id（先 query_plans 拿）'},
          },
          'required': ['id'],
        },
      },
    },
  ];
}
