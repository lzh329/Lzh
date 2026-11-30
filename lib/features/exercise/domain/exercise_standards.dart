/// 动作标准库 —— 动作库里每个动作"到底怎么做才对"
///
/// 为什么单独一层：`exercises` 表只存了「名字 + 分类 + 肌群」，
/// 这够用来组队排计划，但不够用来纠正动作。标准叫法、器材、
/// 要点、常见错误、示范素材 id 都是**内容的属性**，跟"我库里有哪些动作"
/// 不是一回事，所以放代码里（可 diff、可测），不进数据库。
///
/// 示范素材来自 ExerciseDB（`https://static.exercisedb.dev/media/<id>.gif`，
/// 180×180、3 秒循环）。素材**运行时拉取 + 本地缓存**，不打进安装包：
/// 免费档条款没明写可否再分发，打包风险比缓存大。
class ExerciseStandard {
  /// 标准英文名（动作库里只有中文名，英文名用来对齐教程与搜索）
  final String nameEn;

  /// 更规范的中文叫法；null 表示动作库里那个名字已经够标准
  final String? standardCn;

  /// ExerciseDB 的 exerciseId；null = 没有对应示范（有氧 / 静态动作）
  final String? demoId;

  /// 主要器械（自重 / 杠铃 / 哑铃 / 器械 / 弹力带…）
  final String equipment;

  /// 动作要点，按"照做"的顺序写
  final List<String> cues;

  /// 常见错误（做错会伤哪儿 / 白练）
  final List<String> mistakes;

  /// 额外提醒（可选）
  final String? note;

  const ExerciseStandard({
    required this.nameEn,
    required this.equipment,
    required this.cues,
    this.mistakes = const [],
    this.standardCn,
    this.demoId,
    this.note,
  });

  bool get hasDemo => demoId != null;

  /// 展示用中文名：优先标准叫法
  String get displayName => standardCn ?? '';

  /// 示范动图地址（没有映射时为 null）
  String? get demoUrl =>
      demoId == null ? null : 'https://static.exercisedb.dev/media/$demoId.gif';
}

/// key = `exercises.name`（动作库里的中文名，逐字一致）
const kExerciseStandards = <String, ExerciseStandard>{
  // ───────── 徒手 ─────────
  '俯卧撑': ExerciseStandard(
    nameEn: 'Push-Up',
    equipment: '自重',
    demoId: 'I4hDWkc',
    cues: [
      '手略宽于肩，掌根在肩线正下方，手指张开',
      '收腹夹臀，从头到脚跟一条直线',
      '肘部向后 45° 弯曲，胸口降到接近地面再推起',
    ],
    mistakes: ['塌腰或撅屁股', '肘部完全外展成 90°，肩膀容易疼'],
  ),
  '钻石俯卧撑': ExerciseStandard(
    nameEn: 'Diamond Push-Up',
    equipment: '自重',
    demoId: 'soIB2rj',
    cues: [
      '双手在胸口正下方，拇指食指相触成菱形',
      '肘部贴近身体向后，不要外翻',
      '下放到胸口接近手背，再推起',
    ],
    mistakes: ['手放得太靠后，手腕压得疼', '只动手臂不收核心，腰先塌'],
  ),
  '宽距俯卧撑': ExerciseStandard(
    nameEn: 'Wide Hand Push-Up',
    equipment: '自重',
    demoId: 'JmMVpR3',
    cues: [
      '手距约 1.5 倍肩宽，掌根朝前',
      '下放时肘朝外 45°，胸肌有拉伸感',
      '胸口到接近地面再推，肩胛不要死死锁住',
    ],
    mistakes: ['手张太宽，肩峰夹挤', '只降一半，胸肌没吃满幅度'],
  ),
  '平板支撑': ExerciseStandard(
    nameEn: 'Front Plank',
    equipment: '自重',
    cues: [
      '肘在肩正下方，前臂平行，不交叉',
      '收腹 + 夹臀，骨盆后倾一点，腰不要塌',
      '正常呼吸，别憋气；撑不住就停，别硬扛到塌腰',
    ],
    mistakes: ['塌腰（腰在代偿）', '撅臀省力', '低头看脚，颈椎跟着塌'],
    note: '库里没有这个动作的示范动图（免费的只有带转体/负重的变式，容易看错），按要点做。',
  ),
  '仰卧起坐': ExerciseStandard(
    nameEn: 'Sit-Up',
    equipment: '自重',
    demoId: 'Bn6TXyO',
    cues: [
      '屈膝约 90°，脚掌踩地，别让人压脚',
      '用腹部把上身卷起来，起来时呼气',
      '下放时一节一节躺回去，不要直接砸',
    ],
    mistakes: ['抱头用力拉脖子', '靠惯性甩起来', '下放失控，腰椎砸地'],
    note: '传统仰卧起坐对腰椎压力大，日常更推荐用「卷腹」替代。',
  ),
  '卷腹': ExerciseStandard(
    nameEn: 'Crunch',
    equipment: '自重',
    demoId: 'TFqbd8t',
    cues: [
      '下背始终贴地，只抬肩胛骨离地',
      '下巴与胸口留一拳距离，别往怀里收',
      '顶端呼气收紧腹肌停 1 秒，下放控制',
    ],
    mistakes: ['整个背都离地，做成仰卧起坐', '抱头把脖子拉起来'],
  ),
  '深蹲': ExerciseStandard(
    nameEn: 'Bodyweight Squat',
    equipment: '自重',
    demoId: '6YUfHPL',
    cues: [
      '脚与肩同宽，脚尖略外八，重心在全脚掌',
      '先屈髋把屁股往后坐，再屈膝下蹲',
      '膝盖跟脚尖同向，蹲到大腿平行或更深',
    ],
    mistakes: ['膝盖内扣', '脚跟离地、重心跑到脚尖', '弓腰，胸口先掉下去'],
  ),
  '弓步蹲': ExerciseStandard(
    nameEn: 'Forward Lunge',
    standardCn: '箭步蹲',
    equipment: '自重',
    demoId: 'Ql4g5s8',
    cues: [
      '前脚迈出一大步，后膝垂直向下接近地面',
      '躯干直立，重心落在两脚之间',
      '前膝对准脚尖方向，蹬回时用前脚发力',
    ],
    mistakes: ['步子太小，膝盖一路前冲', '前膝内扣', '上身前后晃着找平衡'],
  ),
  '臀桥': ExerciseStandard(
    nameEn: 'Glute Bridge',
    equipment: '自重',
    demoId: 'u0cNiij',
    cues: [
      '仰卧屈膝，脚跟离臀部约一掌',
      '顶髋到肩—髋—膝成一条线，顶端夹臀 1 秒',
      '下放时臀部轻触地面就起，别完全放松',
    ],
    mistakes: ['用腰往上顶，起来后腰疼', '脚放太远，变成练大腿后侧'],
  ),
  '引体向上': ExerciseStandard(
    nameEn: 'Pull-Up',
    equipment: '单杠',
    demoId: 'lBDjFxJ',
    cues: [
      '正握略宽于肩，先沉肩胛再拉',
      '胸口找杠，拉到下巴过杠',
      '下放控制到手臂接近伸直，别直接掉',
    ],
    mistakes: ['甩腿借力', '只拉半程', '耸肩，用斜方肌硬拽'],
  ),
  '悬垂举腿': ExerciseStandard(
    nameEn: 'Hanging Leg Raise',
    equipment: '单杠',
    demoId: 'I3tsCnC',
    cues: [
      '悬垂先收腹、骨盆后倾，再抬腿',
      '抬到与地面平行或更高，膝盖可以不伸直（降难度）',
      '下放慢，身体不摆',
    ],
    mistakes: ['只抬腿不收骨盆，练成了髋屈肌', '摆荡借力'],
  ),

  // ───────── 器械 ─────────
  '杠铃深蹲': ExerciseStandard(
    nameEn: 'Barbell Full Squat',
    equipment: '杠铃',
    demoId: 'qXTaZnJ',
    cues: [
      '杠放在斜方肌上部（不是颈椎），握距略宽于肩',
      '吸气收腹，髋膝同时屈，蹲到髋低于膝',
      '起身时脚掌均匀压地，膝髋同步上升',
    ],
    mistakes: ['弓腰或屁股先起，杠往前滚', '膝盖内扣', '杠压到颈椎上'],
  ),
  '杠铃卧推': ExerciseStandard(
    nameEn: 'Barbell Bench Press',
    equipment: '杠铃',
    demoId: 'EIeI8Vf',
    cues: [
      '肩胛后缩下沉贴住凳面，臀部不离凳',
      '握距约 1.5 倍肩宽，杠下落到乳线附近',
      '触胸不弹，推起时脚蹬地、肩胛保持收紧',
    ],
    mistakes: ['推起时肩往前送，肩前侧疼', '屁股离凳起大桥', '杠在胸口弹起来'],
  ),
  '杠铃硬拉': ExerciseStandard(
    nameEn: 'Barbell Deadlift',
    equipment: '杠铃',
    demoId: 'ila4NZS',
    cues: [
      '杠贴小腿，髋往后坐去握杠，背绷直',
      '起杠时腿蹬地 + 髋前送同时进行，杠贴身上行',
      '站直夹臀即可，不要后仰',
    ],
    mistakes: ['弓背起杠（腰最容易伤）', '杠离身体太远', '只用腰拉，腿没参与'],
  ),
  '杠铃划船': ExerciseStandard(
    nameEn: 'Barbell Bent Over Row',
    equipment: '杠铃',
    demoId: 'eZyBC3j',
    cues: [
      '屈髋前倾 45°~60°，背挺直，膝盖微屈',
      '杠拉向下腹，肘贴身后走',
      '顶端夹肩胛 1 秒，回程控制伸展',
    ],
    mistakes: ['用腰甩起来借力', '只用手臂拉，背没发力', '抬头看镜子，颈椎过伸'],
  ),
  '杠铃推举': ExerciseStandard(
    nameEn: 'Barbell Standing Military Press',
    standardCn: '站姿杠铃肩推',
    equipment: '杠铃',
    demoId: 'Kyd9Rz5',
    cues: [
      '站姿，杠放在锁骨前，握距略宽于肩',
      '收腹夹臀，杠走直线过头，头略后让',
      '顶端手臂在耳朵两侧，肘不锁死',
    ],
    mistakes: ['塌腰后仰代偿', '杠绕着头画弧', '手腕向后折'],
  ),
  '哑铃弯举': ExerciseStandard(
    nameEn: 'Dumbbell Biceps Curl',
    equipment: '哑铃',
    demoId: 'NbVPDMW',
    cues: [
      '肘固定在体侧，不前后摆',
      '弯到顶峰收缩 1 秒',
      '下放数 3 秒，控制住',
    ],
    mistakes: ['甩身体借力', '肘往前送，变成练前束', '下放直接掉'],
  ),
  '哑铃侧平举': ExerciseStandard(
    nameEn: 'Dumbbell Lateral Raise',
    equipment: '哑铃',
    demoId: 'DsgkuIt',
    cues: [
      '小重量起步，肘微屈固定',
      '抬到与肩同高，小指略高于拇指',
      '用肩膀带动，不要耸肩',
    ],
    mistakes: ['耸肩（斜方肌抢戏）', '甩起来', '抬过肩，肩峰夹挤'],
  ),
  '哑铃飞鸟': ExerciseStandard(
    nameEn: 'Dumbbell Fly',
    equipment: '哑铃',
    demoId: 'yz9nUhF',
    cues: [
      '仰卧，肘微屈并固定这个角度',
      '打开到胸肌有拉伸感就够，不下放到极限',
      '合拢时想"抱一棵大树"，不是推',
    ],
    mistakes: ['肘角一直在变，做成了卧推', '下放太深，肩前侧压力大', '重量选太大'],
  ),
  '腿举': ExerciseStandard(
    nameEn: 'Sled 45° Leg Press',
    equipment: '腿举机',
    demoId: '10Z2DXU',
    cues: [
      '脚与肩同宽踩踏板，腰背全程贴靠垫',
      '下放到膝约 90°，骨盆不后倾',
      '蹬起时膝盖别锁死，留一点弯',
    ],
    mistakes: ['下放太深导致屁股离垫、腰受伤', '膝盖锁死', '手推膝盖帮忙'],
  ),
  '腿弯举': ExerciseStandard(
    nameEn: 'Machine Lying Leg Curl',
    standardCn: '俯卧腿弯举',
    equipment: '腿弯举机',
    demoId: '17lJ1kr',
    cues: [
      '膝对准转轴，垫子压在小腿下段',
      '用大腿后侧卷起，顶端停 1 秒',
      '下放慢，不要让配重砸回去',
    ],
    mistakes: ['甩重量', '臀部拱起来借力', '只做半程'],
  ),
  '坐姿划船': ExerciseStandard(
    nameEn: 'Machine Seated Row',
    equipment: '划船机/器械',
    demoId: '1u36hhy',
    cues: [
      '胸口挺起，上身微前倾',
      '肘贴近身体，把手拉向腹部',
      '顶端夹肩胛 1 秒，回程让背完全伸展',
    ],
    mistakes: ['含胸弓背', '用腰往后仰借力', '耸肩'],
  ),
  '高位下拉': ExerciseStandard(
    nameEn: 'Cable Lat Pulldown',
    equipment: '高位下拉器',
    demoId: '0MlxeMn',
    cues: [
      '握距略宽于肩，先沉肩再拉',
      '拉向锁骨/上胸，肘向下向后走',
      '回程让背阔肌完全伸展，别停在半路',
    ],
    mistakes: ['拉到颈后（肩最容易伤）', '后仰过度用腰', '主要用手臂拉'],
  ),

  // ───────── 有氧 ─────────
  '跑步': ExerciseStandard(
    nameEn: 'Running',
    equipment: '无',
    cues: [
      '头正肩松，视线平视前方',
      '步频 170~180，脚落在身体重心下方',
      '呼吸配合步伐，两步一吸两步一呼',
    ],
    mistakes: ['跨大步用脚跟砸地，膝盖冲击大', '含胸', '手臂横过身体'],
    note: '跑步是周期性动作，没有动图示范，对着镜子看落地位置更有效。',
  ),
  '跳绳': ExerciseStandard(
    nameEn: 'Jump Rope',
    equipment: '跳绳',
    demoId: 'e1e76I2',
    cues: [
      '手腕摇绳，大臂夹紧身体',
      '跳起 2~3 cm 就够，前脚掌落地',
      '膝盖微屈缓冲，落地要轻',
    ],
    mistakes: ['跳太高，白耗体力', '全脚掌砸地', '耸肩甩大臂'],
  ),
  '骑自行车': ExerciseStandard(
    nameEn: 'Cycling',
    equipment: '自行车/动感单车',
    cues: [
      '座椅高度：踩到底时膝盖微屈',
      '踏频维持 80~90',
      '核心稳定，手轻扶把，不压手腕',
    ],
    mistakes: ['座椅太低（膝盖疼）', '只用脚尖踩', '上身僵直、耸肩'],
    note: '周期性动作，没有动图示范，先调座椅高度最要紧。',
  ),
  '游泳': ExerciseStandard(
    nameEn: 'Swimming',
    equipment: '泳池',
    cues: [
      '自由泳侧转换气，头不要抬起来',
      '划水先伸远再抱水，推到大腿边',
      '核心收紧，身体保持流线',
    ],
    mistakes: ['抬头呼吸导致腿下沉', '只用手臂划', '一直憋气'],
    note: '没有动图示范，建议先跟教练纠正一次呼吸节奏。',
  ),
  '椭圆机': ExerciseStandard(
    nameEn: 'Elliptical Cross Trainer',
    equipment: '椭圆机',
    demoId: 'rjtuP6X',
    cues: [
      '全脚掌踩实，脚跟不要抬起',
      '用腿和臀发力，手柄推拉配合',
      '阻力调到"有阻力但能维持 20 分钟"',
    ],
    mistakes: ['靠惯性滑', '身体前压扶在把手上', '阻力太低，等于白踩'],
  ),
  '划船机': ExerciseStandard(
    nameEn: 'Rowing Machine',
    equipment: '划船机',
    cues: [
      '发力顺序：腿 → 髋 → 手',
      '回程顺序：手 → 髋 → 腿',
      '背部中立，六成力量来自蹬腿',
    ],
    mistakes: ['先拉手（腰代偿）', '弓背', '回程太快，节奏乱'],
    note: '没有动图示范，记住"腿六手脚四"就不会只用手臂。',
  ),

  // ───────── 拉伸（组合动作） ─────────
  '腿部拉伸': ExerciseStandard(
    nameEn: 'Leg Stretch Routine',
    equipment: '自重',
    demoId: 'BWnJR72',
    cues: [
      '股四头肌：侧卧屈膝抓脚踝，把脚跟拉向臀部，保持 20~30 秒',
      '腘绳肌：坐姿一腿伸直，背挺直前倾够脚尖，每侧 20~30 秒',
      '小腿：面对墙撑手，后腿伸直脚跟压地，每侧 20~30 秒',
    ],
    mistakes: ['弹震式拉伸', '憋气', '拉到疼还硬撑（应该是"紧但不痛"）'],
    note: '这是三个拉伸的组合，示范动图用的是股四头肌拉伸。',
  ),
  '肩背拉伸': ExerciseStandard(
    nameEn: 'Shoulder & Back Stretch Routine',
    equipment: '自重',
    demoId: 'iDGtjyi',
    cues: [
      '三角肌：手臂横过胸前，另一手压住上臂，每侧 20 秒',
      '胸小肌：手扶门框，身体前转，感受胸前打开',
      '猫牛式：四肢着地，吸气塌腰抬头、呼气拱背低头，交替 8~10 次',
    ],
    mistakes: ['耸肩着拉', '只拉一侧', '腰跟着塌（猫牛要慢）'],
    note: '组合动作，示范动图用的是胸前/肩前侧拉伸。',
  ),
  '全身拉伸': ExerciseStandard(
    nameEn: 'Full Body Stretch Routine',
    equipment: '自重',
    cues: [
      '下犬式：臀部向上推高，脚跟尽量踩地，保持 20~30 秒',
      '婴儿式：跪坐前趴，手向前伸，深呼吸 30~60 秒',
      '全身伸展：双手举过头顶交叉，掌心向上推，踮脚保持 15 秒',
    ],
    mistakes: ['下犬式耸肩、弓背', '婴儿式憋气', '一次拉太久（每个动作别超 60 秒）'],
    note: '没有对应动图演示，按三条要点做，呼吸比幅度重要。',
  ),
};

/// 取某个动作的标准内容（没有登记返回 null）
ExerciseStandard? standardOf(String exerciseName) =>
    kExerciseStandards[exerciseName.trim()];
