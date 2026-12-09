import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/exercise/data/exercise_demo_assets.dart';

/// 动作演示资源映射
///
/// 只给"这个 Q 版形象能看清"的动作配图；名字带前后缀的要能兜底匹配，
/// 否则用户自建的「哑铃弯举（左）」就看不到演示。
void main() {
  test('内置动作名能取到资源目录', () {
    expect(demoAssetFor('深蹲'), 'assets/exercise_demo/squat');
    expect(demoAssetFor('开合跳'), 'assets/exercise_demo/jack');
    expect(demoAssetFor('俯卧撑'), 'assets/exercise_demo/pushup');
    expect(demoAssetFor('哑铃弯举'), 'assets/exercise_demo/curl');
  });

  test('只有"后缀加料"能命中，前缀不同算另一个动作', () {
    // 同一个动作的补充说明 / 左右手
    expect(demoAssetFor('哑铃弯举（左）'), 'assets/exercise_demo/curl');
    expect(demoAssetFor('深蹲 3 组'), 'assets/exercise_demo/squat');
    // 前缀不同 = 另一个动作，不能套用演示
    expect(demoAssetFor('交叉开合跳'), isNull);
    expect(demoAssetFor('单臂哑铃弯举'), isNull);
  });

  test('没配图的动作返回 null（界面不显示演示位）', () {
    expect(demoAssetFor('杠铃卧推'), isNull);
    expect(demoAssetFor('胯下击掌'), isNull);
  });

  test('资源目录都指向 assets/exercise_demo 下', () {
    for (final dir in kExerciseDemoAssets.values) {
      expect(dir.startsWith('assets/exercise_demo/'), isTrue);
    }
  });
}
