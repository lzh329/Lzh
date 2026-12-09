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
  // 只允许「后缀加料」：哑铃弯举（左）/ 深蹲 3 组 能命中，
  // 交叉开合跳、单臂哑铃弯举这种"前缀不同 = 另一个动作"不能命中
  // （之前用 contains，结果「交叉开合跳」被当成「开合跳」）
  String? best;
  for (final entry in kExerciseDemoAssets.entries) {
    if (exerciseName.startsWith(entry.key)) {
      if (best == null || entry.key.length > best.length) {
        best = entry.key;
      }
    }
  }
  return best == null ? null : kExerciseDemoAssets[best];
}
