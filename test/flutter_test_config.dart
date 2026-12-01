import 'dart:async';

import 'package:fittrack/core/database/database.dart';

/// 全局测试钩子：默认关掉"建库时导入 1254 条动作目录"
///
/// 每个用例建库都灌一遍目录，整个套从 ~1 分钟涨到 4 分钟，还会把恢复类
/// 用例拖到超时。要验目录本身的用例（动作总数、中文名）自己在 setUpAll 里
/// 把 [importCatalogLibraryOnOpen] 打开。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  importCatalogLibraryOnOpen = false;
  await testMain();
}
