import 'dart:async';

/// 全局测试钩子（暂时留空：动作目录已下线，不再需要开关）
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await testMain();
}
