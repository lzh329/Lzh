import 'dart:async';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fittrack/core/providers.dart';
import 'package:fittrack/core/services/cloud_voice_config.dart';
import 'package:fittrack/core/services/countdown_controller.dart';
import 'package:fittrack/core/services/workout_coach.dart';
import 'package:fittrack/features/ai/data/coach_proactive_providers.dart';
import 'package:fittrack/core/services/notification_service.dart';
import 'package:fittrack/features/ai/data/sick_day_gate.dart';
import 'package:fittrack/features/trends/presentation/trends_providers.dart';
import 'package:fittrack/features/workout/domain/repositories/workout_repository.dart';

import 'workout_session_state.dart';

// 状态模型已下沉到 workout_session_state.dart；这里 export 一次，
// 老代码 `import 'workout_session_notifier.dart'` 拿 ExerciseSlot /
// WorkoutSessionState 的地方全部不用改（零涟漪）。
export 'workout_session_state.dart';

// ───────────────────── Notifier ─────────────────────

class WorkoutSessionNotifier extends StateNotifier<WorkoutSessionState> {
  final Ref _ref;
  final _restCtrl = CountdownController();
  final _trainingCtrl = CountdownController();
  final _coach = WorkoutCoach();
  bool _coachEnabled = true;

  /// 本次计时倒计时的总时长（用于跳过开场播报的静默期）
  int _trainingTotal = 0;

  // ── 前后台切换（避免回到桌面后计时与语音仍在继续）──
  bool _paused = false;
  int _pausedRestSec = 0;
  int _pausedRestTotalSec = 0;
  int _pausedTrainingSec = 0;
  int _pausedTrainingTotalSec = 0;

  WorkoutSessionNotifier(this._ref) : super(const WorkoutSessionState());

  // ── 初始化 ──

  /// 从自由训练初始化（page 已将 SelectedExercise 转为 ExerciseSlot）
  Future<void> initFree(List<ExerciseSlot> slots) async {
    _paused = false;
    _pausedRestSec = 0;
    _pausedTrainingSec = 0;
    _applyVoiceSettings();
    _loadTimerDefaults();
    final scaled = await _sickDayScaled(slots);
    state = WorkoutSessionState(
      slots: scaled,
      sessionType: 'free',
      startTime: DateTime.now(),
      restDurationSec: _defaultRestSec(),
      trainingDurationSec: _defaultTrainingSec(),
      restShortSec: _defaultRestShortSec(),
      restLongSec: _defaultRestLongSec(),
      countdownVoiceMode: _defaultCountdownMode(),
      totalRounds:
          scaled.map((s) => s.targetSets).fold(1, (a, b) => a > b ? a : b),
    );
  }

  /// 从计划训练初始化（异步加载计划数据和动作名称）
  Future<void> initPlan(int planId, int dayOfWeek) async {
    _paused = false;
    _pausedRestSec = 0;
    _pausedTrainingSec = 0;
    _applyVoiceSettings();
    _loadTimerDefaults();
    final planRepo = _ref.read(planRepoProvider);
    final exerciseRepo = _ref.read(exerciseRepoProvider);

    final plan = await planRepo.getById(planId);
    if (plan == null) return;

    final dayExercises =
        plan.days.where((d) => d.dayOfWeek == dayOfWeek).toList();
    final allEx = await exerciseRepo.getAll();
    final exMap = {for (final e in allEx) e.id: e};

    final slots = dayExercises.map((d) {
      final ex = exMap[d.exerciseId];
      return ExerciseSlot(
        exerciseId: d.exerciseId,
        exerciseName: ex?.name ?? '动作 #${d.exerciseId}',
        category: ex?.category ?? 'strength',
        targetSets: d.targetSets,
        targetReps: d.targetReps,
        targetWeightKg: d.targetWeightKg,
        targetDurationSec: d.targetDurationSec,
        restSec: d.restSec,
      );
    }).toList();

    final scaled = await _sickDayScaled(slots);
    state = WorkoutSessionState(
      slots: scaled,
      sessionType: 'plan',
      planId: planId,
      startTime: DateTime.now(),
      restDurationSec: _defaultRestSec(),
      trainingDurationSec: _defaultTrainingSec(),
      countdownVoiceMode: _defaultCountdownMode(),
      restShortSec: _defaultRestShortSec(),
      restLongSec: _defaultRestLongSec(),
      // 跟练计划：轮数由计划自己定（"整段动作做 3 轮"），
      // 否则沿用老口径 —— 哪个动作组数最多，就循环几轮
      totalRounds: scaled.isEmpty
          ? 1
          : plan.effectiveRounds,
      // 注意：跟练计划里 sets 已经归一成 1，轮数走 plan.rounds；
      // 历史数据若还带着"3 组"，effectiveRounds 会把它当 3 轮，组数不会被吞
    );
  }

  /// 今日组数 = `scaleSets(原组数, 当天覆盖.setsScale)`；无覆盖 → 原样返回。
  ///
  /// 两点不能改：
  /// 1. 只缩**执行值**，动作名 / 顺序 / 卡片照常显示 —— 缩组数不等于藏计划。
  ///    把训练计划藏起来比不拦更糟：用户会以为数据丢了。
  /// 2. 下限 1 组由 [SickDayGate.scaleSets] 保证，不在外面自己算一遍。
  ///
  /// 闸门读不到（库还没开 / 迁移中）→ 今天按原计划练：宁可不缩，也不能因为
  /// 一次读库失败把会话卡住或把组数算成 0。
  Future<List<ExerciseSlot>> _sickDayScaled(List<ExerciseSlot> src) async {
    double? setsScale;
    try {
      final o =
          await _ref.read(sickDayGateProvider).overrideFor(DateTime.now());
      setsScale = o?.setsScale;
    } catch (_) {
      return src;
    }
    if (setsScale == null) return src;

    return src
        .map((s) => ExerciseSlot(
              exerciseId: s.exerciseId,
              exerciseName: s.exerciseName,
              category: s.category,
              targetSets: SickDayGate.scaleSets(s.targetSets, setsScale),
              targetReps: s.targetReps,
              targetWeightKg: s.targetWeightKg,
              targetDurationSec: s.targetDurationSec,
              restSec: s.restSec,
            ))
        .toList();
  }

  void _applyVoiceSettings() {
    final s = _ref.read(userSettingsProvider).valueOrNull;
    _coach.applySettings(
      rate: s?.speechRate ?? 0.45,
      pitch: s?.speechPitch ?? 1.0,
      voiceName: s?.ttsVoice,
    );
    // 云端音色：没配 Key / 选了系统音色 → applyTo 内部会关掉云端，
    // 后面的播报自动走系统 TTS（训练播报不能哑）
    CloudVoiceConfig.fromJsonString(s?.ttsConfig).applyTo(_coach);
    // 预热倒计时短语：让「3/2/1」等 tick 时瞬时播放、跟读秒同步
    _coach.prewarmCountdown();
    _coachEnabled = (s?.speechRate ?? 0.45) > 0;
    _coach.enabled = _coachEnabled;
  }

  void _loadTimerDefaults() {
    // 设置已加载完（常见路径）：时长在 init 里已同步取过，
    // 但**播报模式**必须在这里补 —— 之前直接 return，导致用户选过的模式
    // 每次进训练都被重置成默认值（"退出去重新打开又恢复原状"）。
    final loaded = _ref.read(userSettingsProvider).valueOrNull;
    if (loaded != null) {
      state = state.copyWith(
        countdownVoiceMode:
            loaded.countdownVoiceMode == 'last3' ? 'last3' : 'every',
      );
      return;
    }

    // 冷启动直接开练时 provider 可能还没 resolve → 异步补一次
    _ref.read(userSettingsRepoProvider).get().then((s) {
      if (!mounted || s == null) return;
      state = state.copyWith(
        restShortSec: (s.restShortSec != null && s.restShortSec! > 0)
            ? s.restShortSec!
            : state.restShortSec,
        countdownVoiceMode: s.countdownVoiceMode == 'last3' ? 'last3' : 'every',
        restLongSec: (s.restLongSec != null && s.restLongSec! > 0)
            ? s.restLongSec!
            : state.restLongSec,
        trainingDurationSec:
            (s.defaultTrainingSec != null && s.defaultTrainingSec! > 0)
                ? s.defaultTrainingSec!
                : state.trainingDurationSec,
      );
    }).catchError((Object e) {
      debugPrint('加载计时器默认值失败: $e');
    });
  }

  /// 设置里已保存的播报模式（没存过 → 默认逐秒）
  String _defaultCountdownMode() {
    final s = _ref.read(userSettingsProvider).valueOrNull;
    return s?.countdownVoiceMode == 'last3' ? 'last3' : 'every';
  }

  int _defaultTrainingSec() {
    final s = _ref.read(userSettingsProvider).valueOrNull;
    return (s?.defaultTrainingSec != null && s!.defaultTrainingSec! > 0)
        ? s.defaultTrainingSec!
        : 60;
  }

  int _defaultRestSec() {
    final s = _ref.read(userSettingsProvider).valueOrNull;
    return (s?.defaultRestSec != null && s!.defaultRestSec! > 0)
        ? s.defaultRestSec!
        : 90;
  }

  /// 循环模式：动作间休息（上次设置的值，默认 15 秒）
  int _defaultRestShortSec() {
    final s = _ref.read(userSettingsProvider).valueOrNull;
    return (s?.restShortSec != null && s!.restShortSec! > 0)
        ? s.restShortSec!
        : 15;
  }

  /// 循环模式：轮间休息（上次设置的值，默认 60 秒）
  int _defaultRestLongSec() {
    final s = _ref.read(userSettingsProvider).valueOrNull;
    return (s?.restLongSec != null && s!.restLongSec! > 0)
        ? s.restLongSec!
        : 60;
  }

  // ── 动作执行（循环模式：每个动作每轮做 1 组，轮内短休息、轮间长休息）──

  /// 完成当前动作（本轮的这 1 组）
  void completeCurrentSet({
    required String? reps,
    required String? weight,
    required String? duration,
    bool isWarmup = false,
  }) {
    final slot = state.currentSlot;
    if (slot == null) return;

    // 保存输入到 last
    final lastReps = (reps != null && reps.isNotEmpty) ? reps : state.lastReps;
    final lastWeight =
        (weight != null && weight.isNotEmpty) ? weight : state.lastWeight;
    final lastDuration = (duration != null && duration.isNotEmpty)
        ? duration
        : state.lastDuration;

    // 计时类动作只记录时长，力量类只记录次数（避免平板支撑存成"次数"）
    final isTimed = slot.category == 'cardio' ||
        slot.category == 'stretch' ||
        slot.targetDurationSec != null;
    final newSet = NewSetData(
      exerciseId: slot.exerciseId,
      setNumber: state.currentRound,
      reps: isTimed
          ? null
          : (int.tryParse(reps ?? '') ??
              int.tryParse(state.lastReps ?? '') ??
              slot.targetReps),
      weightKg: isTimed
          ? null
          : (double.tryParse(weight ?? '') ??
              double.tryParse(state.lastWeight ?? '') ??
              slot.targetWeightKg),
      durationSec: isTimed
          ? (int.tryParse(duration ?? '') ??
              int.tryParse(state.lastDuration ?? '') ??
              slot.targetDurationSec ??
              state.trainingDurationSec)
          : null,
      isWarmup: isWarmup,
    );

    final newCompleted = [...state.completedSets, newSet];

    _coach.stopPace();
    _coach.announceSetEnd(state.currentRound);
    _saveExerciseDefaults(reps: reps, weight: weight, duration: duration);

    final isLastSlot = state.currentSlotIndex >= state.slots.length - 1;
    final isLastRound = state.currentRound >= state.totalRounds;

    // ① 最后一轮 · 最后一个动作 → 完成训练
    if (isLastSlot && isLastRound) {
      state = state.copyWith(
        completedSets: newCompleted,
        lastReps: lastReps,
        lastWeight: lastWeight,
        lastDuration: lastDuration,
        isResting: false,
        restSeconds: 0,
        isComplete: true,
      );
      if (_coachEnabled) _coach.announceWorkoutDone();
      NotificationService().hideWorkoutOngoing();
      return;
    }

    // ② 轮末 → 长休息，进入下一轮第一个动作
    if (isLastSlot) {
      state = state.copyWith(
        currentRound: state.currentRound + 1,
        currentSlotIndex: 0,
        completedSets: newCompleted,
        lastReps: lastReps,
        lastWeight: lastWeight,
        lastDuration: lastDuration,
      );
      _startRest(state.restLongSec, isRoundBreak: true);
      // 休息时长为 0（不休息）时直接开始下一轮的计时类动作
      if (!state.isResting) _autoStartTimedIfNeeded();
      return;
    }

    // ③ 轮内 → 短休息，进入下一个动作
    state = state.copyWith(
      currentSlotIndex: state.currentSlotIndex + 1,
      completedSets: newCompleted,
      lastReps: lastReps,
      lastWeight: lastWeight,
      lastDuration: lastDuration,
    );
    _startRest(state.restShortSec);
    // 休息时长为 0（不休息）时直接开始下一个计时类动作
    if (!state.isResting) _autoStartTimedIfNeeded();
  }

  /// 跳过当前组（无输入直接标记完成）
  void skipCurrentSet() {
    completeCurrentSet(reps: '', weight: '', duration: '');
  }

  /// 下一个动作
  ///
  /// 走完最后一个动作**不等于练完**：还有下一轮就回到第一个动作接着练。
  void nextExercise() {
    _stopAutoMode();
    final step = decideNextStep(
      slotIndex: state.currentSlotIndex,
      slotCount: state.slots.length,
      round: state.currentRound,
      totalRounds: state.totalRounds,
    );

    switch (step) {
      case NextStep.finish:
        state = state.copyWith(isComplete: true);
        NotificationService().hideWorkoutOngoing();
        return;
      case NextStep.nextRound:
        state = state.copyWith(
          currentRound: state.currentRound + 1,
          currentSlotIndex: 0,
          currentSetIndex: 0,
          clearLastReps: true,
          clearLastWeight: true,
          clearLastDuration: true,
        );
        _startRest(state.restLongSec, isRoundBreak: true);
        if (!state.isResting) _autoStartTimedIfNeeded();
        return;
      case NextStep.nextSlot:
        state = state.copyWith(
          currentSlotIndex: state.currentSlotIndex + 1,
          currentSetIndex: 0,
          clearLastReps: true,
          clearLastWeight: true,
          clearLastDuration: true,
        );
        // 切过去的动作是计时类 → 直接开始倒计时
        _autoStartTimedIfNeeded();
    }
  }

  /// 保存当前输入作为动作默认值
  Future<void> _saveExerciseDefaults({
    String? reps,
    String? weight,
    String? duration,
  }) async {
    final slot = state.currentSlot;
    if (slot == null) return;
    final r = int.tryParse(reps ?? '') ?? int.tryParse(state.lastReps ?? '');
    final w = double.tryParse(weight ?? '') ??
        double.tryParse(state.lastWeight ?? '');
    final d =
        int.tryParse(duration ?? '') ?? int.tryParse(state.lastDuration ?? '');
    await _ref.read(exerciseRepoProvider).saveDefaults(
          slot.exerciseId,
          defaultReps: r,
          defaultWeightKg: w,
          defaultDurationSec: d,
        );
  }

  /// 保存计时器默认值
  ///
  /// 属于「顺手持久化」，与训练流程无关；UserSettings 尚未初始化或写库失败时
  /// 只记录日志，绝不能把异常抛给调用方（否则会出现未捕获异常红屏）。
  Future<void> _saveTimerDefaults() async {
    try {
      await _ref.read(userSettingsRepoProvider).save(
            defaultTrainingSec: state.trainingDurationSec,
            defaultRestSec: state.restDurationSec,
            restShortSec: state.restShortSec,
            restLongSec: state.restLongSec,
          );
    } catch (e) {
      debugPrint('保存计时器默认值失败: $e');
    }
  }

  // ── 休息计时器 ──

  /// 是否计时类动作（有氧 / 拉伸 / 带目标时长的静力动作如平板支撑）
  bool _isTimedSlot(ExerciseSlot? slot) {
    return slot != null &&
        (slot.category == 'cardio' ||
            slot.category == 'stretch' ||
            slot.targetDurationSec != null);
  }

  /// 当前动作是计时类、且当前既不在休息也不在计时 → 自动开始倒计时
  ///
  /// 用于所有「推进到新动作」的路径：完成一组、跳过休息、下一个动作、无休息直进。
  /// 这样不管用户中途手动停止过计时，下一组计时类动作都会自己跑起来。
  void _autoStartTimedIfNeeded() {
    if (state.isResting || _restCtrl.isActive) return;
    // 用控制器真实运行状态判断，避免状态里残留的 isAutoMode 挡住自动开始
    if (_trainingCtrl.isActive) return;
    if (_isTimedSlot(state.currentSlot)) {
      _startTraining();
    }
  }

  void _startRest(int durationSec, {bool isRoundBreak = false}) {
    _startRestAsync(durationSec, isRoundBreak: isRoundBreak);
  }

  /// 休息同样**先播报、播完再倒数**（否则"休息15秒"还没念完就少了两秒）
  Future<void> _startRestAsync(int durationSec,
      {bool isRoundBreak = false}) async {
    if (durationSec <= 0) return;
    _restCtrl.cancel();
    state = state.copyWith(
      restSeconds: durationSec,
      restDurationSec: durationSec,
      isResting: true,
      isRestPaused: false,
    );
    _syncOngoing();

    if (_coachEnabled) {
      await _coach.speakAndWait(
        isRoundBreak
            ? '第${state.currentRound}轮，休息$durationSec秒'
            : '休息$durationSec秒',
      );
    }

    // 播报期间被暂停 / 跳过 / 退出：不再启动
    if (!mounted || !state.isResting || state.isRestPaused) return;
    _restCtrl.start(
      durationSec,
      onTick: _onRestTick,
      onComplete: _onRestComplete,
    );
    _syncOngoing();
  }

  void startRest() {
    _startRest(state.restShortSec);
  }

  /// 暂停休息：冻结剩余秒数，**不**触发下一段计时
  ///
  /// 与 [stopRest]（跳过）区分：跳过会结束休息并可能自动开始下一段倒计时，
  /// 那正是用户看到的"点一下倒计时就从头开始"的来源。
  void pauseRest() {
    if (!state.isResting || state.isRestPaused) return;
    _restCtrl.cancel();
    _coach.stop();
    state = state.copyWith(isRestPaused: true);
    _syncOngoing();
  }

  /// 继续休息：从冻结的剩余秒数接着倒
  void resumeRest() {
    if (!state.isRestPaused) return;
    final remain = state.restSeconds;
    state = state.copyWith(isRestPaused: false);
    if (remain <= 0) {
      _onRestComplete();
      return;
    }
    _restCtrl.start(remain, onTick: _onRestTick, onComplete: _onRestComplete);
    _syncOngoing();
  }

  void stopRest() {
    _restCtrl.cancel();
    // 清掉上一段计时残留的自动标记，否则自动开始会被 isAutoMode 挡住
    state = state.copyWith(
      isResting: false,
      isRestPaused: false,
      restSeconds: 0,
      isTraining: false,
      isTimerPaused: false,
      trainingSeconds: 0,
      isAutoMode: false,
    );
    // 跳过休息时立刻清空未播完的语音，避免「已经结束了还在念数字」
    _coach.stop();
    // 跳过休息后若当前动作是计时类 → 直接开始倒计时（不用再手动点）
    _autoStartTimedIfNeeded();
    _syncOngoing();
  }

  /// 休息每秒回调
  ///
  /// 只在最后 3 秒念「3 / 2 / 1」，其余秒静默。原先每秒都 speak 一次，
  /// 云端 TTS 有合成延迟，每秒打断 → 数字念不全、还越念越滞后（跟读秒不同步）。
  void _onRestTick() {
    final next = state.restSeconds - 1;
    state = state.copyWith(restSeconds: next);
    final everySecond = state.countdownVoiceMode == 'every';
    if (_coachEnabled && next >= 1 && (everySecond || next <= 3)) {
      // 报数：缓存命中走云端音色，否则就地系统 TTS（不等网络）
      _coach.speakCount('$next');
      _coach.prewarmNumbers(next);
    }
    if (next % 5 == 0) _syncOngoing();
  }

  void _onRestComplete() {
    state = state.copyWith(
        isResting: false, isRestPaused: false, restSeconds: 0);
    final slot = state.currentSlot;
    if (slot == null) return;

    // 下一动作是计时类 → 休息结束自动开始倒计时
    if (_isTimedSlot(slot)) {
      _startTraining();
      return;
    }

    if (_coachEnabled) {
      _coach.speakImmediate('${slot.exerciseName}，准备');
    }
  }

  // ── 训练计时器 ──

  void _startTraining() {
    _startTrainingAsync();
  }

  /// 真正的启动流程：**先播报，播完再开始倒数**
  ///
  /// 用户实测：名字报完 2~3 秒已经过去了，倒计时早就开始走。
  /// 所以这里把"开口"和"启动计时"拆成两步，中间等播报完成。
  Future<void> _startTrainingAsync() async {
    final slot = state.currentSlot;
    if (slot == null) return;
    // 计时类动作用动作自身的目标时长（平板支撑 30s / 拉伸 60s）
    final duration = slot.targetDurationSec ?? state.trainingDurationSec;
    _trainingTotal = duration;
    state = state.copyWith(
      trainingSeconds: duration,
      isTraining: true,
      isTimerPaused: false,
      isAutoMode: true,
    );

    final isTimed = slot.category == 'cardio' ||
        slot.category == 'stretch' ||
        slot.targetDurationSec != null;

    // 预热开头几个数字：后面的由 tick 滚动补齐（见 prewarmNumbers 注释）
    _coach.prewarmNumbers(duration, lookahead: 6);

    if (_coachEnabled) {
      if (isTimed) {
        // 计时动作不播 3/2/1（会和倒计时播报重叠），只播动作名 + 开始
        await _coach.speakAndWait('${slot.exerciseName}，开始');
      } else {
        // 非计时：完整的"第 N 组，准备……开始"播完再计时
        await _coach.announceSetStart(slot.exerciseName, state.currentRound);
      }
    }

    // 播报期间用户可能暂停 / 退出 / 切了动作：不再启动
    if (!mounted || !state.isTraining || state.isTimerPaused) return;
    if (state.currentSlot?.exerciseId != slot.exerciseId) return;

    if (!isTimed) {
      _coach.startPace(state.paceIntervalSec * 1000, () {});
    }

    _trainingCtrl.start(
      duration,
      onTick: _onTrainingTick,
      onComplete: _onTrainingComplete,
    );
    _syncOngoing();
  }

  void startTraining() {
    _startTraining();
  }

  /// 暂停倒计时：秒数**冻结在当前值**，等用户点「继续计时」
  ///
  /// 与「停止」不同：这里不清零、不退出本组，恢复时从冻结点接着倒数。
  /// 原先「停止计时」直接 cancel + 清零，界面回落到动作目标时长（看起来像
  /// 从头开始），用户也没法接着倒 —— 这是本次修复的根因。
  void pauseTraining() {
    if (!state.isTraining) return;
    _trainingCtrl.cancel();
    _coach.stop();
    state = state.copyWith(
      isTraining: false,
      isTimerPaused: true,
      isAutoMode: false,
    );
    _syncOngoing();
  }

  /// 继续倒计时：从冻结的剩余秒数接着走
  void resumeTraining() {
    if (!state.isTimerPaused) return;
    final remain = state.trainingSeconds;
    if (remain <= 0) {
      _startTraining();
      return;
    }
    state = state.copyWith(
      isTraining: true,
      isTimerPaused: false,
      isAutoMode: true,
    );
    _trainingCtrl.start(
      remain,
      onTick: _onTrainingTick,
      onComplete: _onTrainingComplete,
    );
    _syncOngoing();
  }

  /// 训练每秒回调：只在最后 3 秒念「3 / 2 / 1」，其余秒静默
  /// （同休息计时：每秒都念会互相打断、不同步）
  void _onTrainingTick() {
    final next = state.trainingSeconds - 1;
    state = state.copyWith(trainingSeconds: next);
    final everySecond = state.countdownVoiceMode == 'every';
    if (_coachEnabled && next >= 1 && (everySecond || next <= 3)) {
      // 报数：缓存命中走云端音色，否则就地系统 TTS（不等网络）
      _coach.speakCount('$next');
      _coach.prewarmNumbers(next);
    }
    if (next % 5 == 0) _syncOngoing();
  }

  void _onTrainingComplete() {
    _stopAutoModeStateOnly();
    if (state.currentSlot == null) return;

    // 计时结束 = 完成本轮该动作的 1 组 → 复用循环推进
    // （短/长休息 → 下一动作；下一动作是计时类 → 休息结束自动倒计时）
    completeCurrentSet(
      reps: null,
      weight: null,
      duration: _trainingTotal > 0 ? '$_trainingTotal' : null,
    );
  }

  // ── 训练常驻通知（锁屏/通知栏可见，切出去也能看到进度）──

  String _fmtClock(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// 按当前状态刷新常驻通知（秒级 tick 每 5 秒调一次即可）
  void _syncOngoing() {
    final slot = state.currentSlot;
    if (slot == null || state.isComplete) {
      NotificationService().hideWorkoutOngoing();
      return;
    }
    final title = '训练中 · 第${state.currentRound}/${state.totalRounds}轮 · '
        '动作${state.currentSlotIndex + 1}/${state.slots.length}';

    String status;
    if (state.isResting) {
      final nextIdx = state.currentSlotIndex + 1;
      final nextName = nextIdx < state.slots.length
          ? state.slots[nextIdx].exerciseName
          : '下一轮';
      status = '休息 ${_fmtClock(state.restSeconds)} · 下一个：$nextName';
    } else if (state.isTraining) {
      status = '${slot.exerciseName} · 倒计时 ${_fmtClock(state.trainingSeconds)}';
    } else {
      status = '${slot.exerciseName} · 继续完成本轮';
    }

    NotificationService().showWorkoutOngoing(title: title, text: status);
  }

  // ── 前后台切换 / 离开页面 ──

  /// 应用切到后台：暂停休息/训练倒计时并立刻停掉语音
  ///
  /// 不这么做的话，Dart 定时器在后台会继续 tick，TTS 会在桌面上一直念数字。
  void pauseForBackground() {
    if (_paused) return;
    _paused = true;

    _pausedRestSec = state.isResting ? state.restSeconds : 0;
    _pausedRestTotalSec = state.isResting ? state.restDurationSec : 0;
    _pausedTrainingSec = state.isTraining ? state.trainingSeconds : 0;
    _pausedTrainingTotalSec = _trainingTotal;

    _restCtrl.cancel();
    _trainingCtrl.cancel();
    _coach.stopPace();
    _coach.stop();

    if (_pausedRestSec > 0 || _pausedTrainingSec > 0) {
      // 暂停期间 UI 不显示倒计时，回来时再恢复
      state = state.copyWith(
        isResting: false,
        isTraining: false,
        isAutoMode: false,
        restSeconds: 0,
        trainingSeconds: 0,
      );
      NotificationService().showWorkoutOngoing(
        title: '训练已暂停',
        text: '回到 App 从暂停处继续',
      );
    }
  }

  /// 回到前台：从暂停处继续（休息 / 计时各自恢复剩余秒数）
  void resumeFromBackground() {
    if (!_paused) return;
    _paused = false;

    if (_pausedRestSec > 0) {
      final remain = _pausedRestSec;
      final total =
          _pausedRestTotalSec > 0 ? _pausedRestTotalSec : _pausedRestSec;
      _pausedRestSec = 0;
      state = state.copyWith(
        restSeconds: remain,
        restDurationSec: total,
        isResting: true,
      );
      if (_coachEnabled) _coach.speakImmediate('继续休息$remain秒');
      _restCtrl.start(remain, onTick: _onRestTick, onComplete: _onRestComplete);
      return;
    }

    if (_pausedTrainingSec > 0) {
      final remain = _pausedTrainingSec;
      _pausedTrainingSec = 0;
      _trainingTotal = _pausedTrainingTotalSec > 0
          ? _pausedTrainingTotalSec
          : _pausedTrainingSec;
      state = state.copyWith(
        trainingSeconds: remain,
        isTraining: true,
        isAutoMode: true,
      );
      if (_coachEnabled) _coach.speakImmediate('继续，还剩$remain秒');
      _trainingCtrl.start(remain,
          onTick: _onTrainingTick, onComplete: _onTrainingComplete);
    }
  }

  /// 离开训练页：彻底停掉计时与语音（不保留恢复点）
  ///
  /// 除了 cancel 定时器，还必须**复位状态标志** —— 否则 `isTraining`
  /// 会一直是 true，任何读这个状态的界面（以及通知的 post 判断）
  /// 都会以为"还在训练"，用户看到的就是"退出了还在倒计时"。
  void stopAllTimersAndVoice() {
    _paused = false;
    _pausedRestSec = 0;
    _pausedTrainingSec = 0;
    _restCtrl.cancel();
    _trainingCtrl.cancel();
    _coach.stopPace();
    _coach.stop();
    NotificationService().hideWorkoutOngoing();
    if (state.isTraining ||
        state.isResting ||
        state.isAutoMode ||
        state.isTimerPaused ||
        state.isRestPaused) {
      state = state.copyWith(
        isAutoMode: false,
        isTraining: false,
        isTimerPaused: false,
        isResting: false,
        isRestPaused: false,
        trainingSeconds: 0,
        restSeconds: 0,
      );
    }
  }

  // ── 自动模式控制 ──

  void _stopAutoMode() {
    _trainingCtrl.cancel();
    _restCtrl.cancel();
    _coach.stopPace();
    // 停止计时后同步清空语音队列
    _coach.stop();
    state = state.copyWith(
      isAutoMode: false,
      isTraining: false,
      isTimerPaused: false,
      isResting: false,
      isRestPaused: false,
      trainingSeconds: 0,
      restSeconds: 0,
    );
  }

  /// 只停止自动模式状态（不 cancel timer，timer 已自然结束）
  ///
  /// 注意：此处不清空语音（不调用 `_coach.stop()`），
  /// 因为紧接着会播报「第 X 组已结束」，避免平台通道竞态把播报吞掉。
  void _stopAutoModeStateOnly() {
    _trainingCtrl.cancel();
    _restCtrl.cancel();
    _coach.stopPace();
    // 计时已结束：清掉训练态（否则界面会停在最后一次的秒数/自动标记上）
    state = state.copyWith(
      isTraining: false,
      isTimerPaused: false,
      trainingSeconds: 0,
      isAutoMode: false,
    );
  }

  void stopAutoMode() => _stopAutoMode();

  // ── 设置 ──

  /// 设置休息时长（秒）
  ///
  /// - 正数才生效；先更新状态再异步落盘，落盘异常已被 [_saveTimerDefaults] 吞掉
  /// - 若当前正处于休息中，立即按新时长重启倒计时（符合用户「改了马上生效」的预期）
  /// 循环模式：动作间休息（秒）
  void setRestShortSec(int sec) {
    if (sec <= 0) return;
    state = state.copyWith(restShortSec: sec);
    // 落盘：下次开始训练仍是这个值
    _saveTimerDefaults();
  }

  /// 循环模式：轮间休息（秒）
  void setRestLongSec(int sec) {
    if (sec <= 0) return;
    state = state.copyWith(restLongSec: sec);
    _saveTimerDefaults();
  }

  void setRestDurationSec(int sec) {
    if (sec <= 0) return;
    final wasResting = state.isResting;
    state = state.copyWith(restDurationSec: sec);
    if (wasResting) {
      _startRest(sec);
    }
    _saveTimerDefaults();
  }

  /// 设置训练时长（秒）
  ///
  /// 训练计时进行中不打断当前倒计时，只更新默认值，下一组生效。
  void setTrainingDurationSec(int sec) {
    if (sec <= 0) return;
    state = state.copyWith(trainingDurationSec: sec);
    _saveTimerDefaults();
  }

  /// 调整「当前动作」的目标时长（计时类动作，从训练设置里修改）
  ///
  /// 与 [setTrainingDurationSec]（计时类动作的默认时长）区分：
  /// 单个动作若已带目标时长，会覆盖默认值，所以需要能按动作改。
  void setCurrentSlotDurationSec(int sec) {
    if (sec <= 0) return;
    final idx = state.currentSlotIndex;
    if (idx < 0 || idx >= state.slots.length) return;

    final slot = state.slots[idx];
    final slots = [...state.slots];
    slots[idx] = ExerciseSlot(
      exerciseId: slot.exerciseId,
      exerciseName: slot.exerciseName,
      category: slot.category,
      targetSets: slot.targetSets,
      targetReps: slot.targetReps,
      targetWeightKg: slot.targetWeightKg,
      targetDurationSec: sec,
      restSec: slot.restSec,
    );
    state = state.copyWith(slots: slots);

    // 正在倒数该动作 → 立即按新时长重启（避免"改了没生效"）
    if (state.isTraining) {
      _startTraining();
    }
  }

  void setPaceIntervalSec(int sec) {
    state = state.copyWith(paceIntervalSec: sec);
  }

  /// 倒计时朗读模式：'every'（全亮，每秒都读）/ 'last3'（321 版）
  void setCountdownVoiceMode(String mode) {
    final m = mode == 'every' ? 'every' : 'last3';
    state = state.copyWith(countdownVoiceMode: m);
    _saveCountdownVoiceMode(m);
  }

  Future<void> _saveCountdownVoiceMode(String mode) async {
    try {
      await _ref.read(userSettingsRepoProvider).save(countdownVoiceMode: mode);
    } catch (e) {
      debugPrint('保存倒计时朗读模式失败: $e');
    }
  }

  void setVoiceEnabled(bool enabled) {
    _coachEnabled = enabled;
    _coach.enabled = enabled;
    if (!enabled) _coach.stopPace();
  }

  bool get voiceEnabled => _coachEnabled;

  // ── 保存训练 ──

  Future<void> saveWorkout() async {
    _coach.announceWorkoutDone().catchError((_) {});
    final repo = _ref.read(workoutRepoProvider);
    final durationSec = state.startTime != null
        ? DateTime.now().difference(state.startTime!).inSeconds
        : null;
    final workout = await repo.createWorkout(
      date: DateTime.now(),
      type: state.sessionType,
      planId: state.planId,
      durationSec: durationSec,
      sets: state.completedSets,
    );
    // 训练后点评：**已落库**的训练才点评（`recap:{workoutId}` 需要 id）。
    // 本地模板、不调模型、不推送，只在首页咕嘎气泡露出。
    await _generateRecap(workout.id, durationSec);
    // 自动更新训练频率目标
    final goals = await _ref.read(goalRepoProvider).getAll();
    for (final g
        in goals.where((g) => g.type == 'frequency' && !g.isCompleted)) {
      await _ref
          .read(goalRepoProvider)
          .updateProgress(g.id, g.currentValue + 1);
    }

    // 让所有依赖训练数据的页面立即刷新（训练历史 / 首页 / 趋势 / 目标）
    _ref.invalidate(workoutHistoryProvider);
    _ref.invalidate(dashboardDataProvider);
    _ref.invalidate(trendsDataProvider);
    _ref.invalidate(goalListProvider);
  }

  /// 生成训练后点评（失败静默：点评绝不能把"已经保存成功的训练"拖成失败）
  ///
  /// 形态取自本轮槽位的动作分类（`workouts.type` 只有 free / plan，
  /// 分辨不出力量还是有氧），时长取真实计时。
  Future<void> _generateRecap(int workoutId, int? durationSec) async {
    try {
      await _ref.read(coachWorkoutRecapServiceProvider).generateFor(
            workoutId: workoutId,
            exerciseCategories: state.slots.map((s) => s.category).toSet(),
            durationSec: durationSec,
          );
      _ref.invalidate(coachUnreadRecapProvider);
    } catch (e) {
      debugPrint('训练后点评生成失败（不影响训练保存）: $e');
    }
  }

  // ── 上一组回退 ──

  void prevSet() {
    if (state.currentSetIndex > 0 && !state.isAutoMode) {
      state = state.copyWith(currentSetIndex: state.currentSetIndex - 1);
    }
  }

  // ── 清理 ──

  @override
  void dispose() {
    _restCtrl.dispose();
    _trainingCtrl.dispose();
    _coach.stopPace();
    super.dispose();
  }
}

// ── Provider ──

final workoutSessionProvider =
    StateNotifierProvider<WorkoutSessionNotifier, WorkoutSessionState>(
  (ref) => WorkoutSessionNotifier(ref),
);
