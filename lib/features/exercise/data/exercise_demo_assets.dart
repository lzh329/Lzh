/// 动作演示资源：中文动作名 → 包内两帧目录
///
/// 演示是"两帧交叉淡化"，不是视频也不是 GIF：
/// 一帧动画的帧数越少，越依赖两帧之间的动作差异够大 —— 所以只给
/// 差异明显、且这个 Q 版形象能看清的动作配图（下肢动作暂时没有）。
const kExerciseDemoAssets = <String, String>{
  '深蹲': 'assets/exercise_demo/squat',
  '徒手深蹲': 'assets/exercise_demo/squat',
  '开合跳': 'assets/exercise_demo/jack',
  '俯卧撑': 'assets/exercise_demo/pushup',
  '哑铃弯举': 'assets/exercise_demo/curl',
  '哑铃交替弯举': 'assets/exercise_demo/curl',
};

/// 取某个动作的演示目录；没有配图返回 null（界面就不显示演示位）
String? demoAssetFor(String exerciseName) {
  final exact = kExerciseDemoAssets[exerciseName];
  if (exact != null) return exact;
  // 名字带前缀/后缀的（「哑铃弯举（左）」之类）按包含匹配兜底
  for (final entry in kExerciseDemoAssets.entries) {
    if (exerciseName.contains(entry.key)) return entry.value;
  }
  return null;
}
