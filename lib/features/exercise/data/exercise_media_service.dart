import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:fittrack/features/exercise/domain/exercise_standards.dart';

/// 动作示范动图的获取与缓存
///
/// **为什么是"拉取 + 缓存"而不是"打包进 APK"**：素材来自 ExerciseDB 的免费档，
/// 条款没有明写可以再分发；只做运行时下载、本地缓存，授权上最干净，安装包也
/// 不会因此变大（每个 67 KB，24 个动作常看常新）。
///
/// 失败不抛异常：没网 / 超时 / 文件坏了都返回 null，界面上退化成"只给文字要点"，
/// 训练时不会因为拉不到图卡住。
class ExerciseMediaService {
  static const cacheDirName = 'exercise_demo';

  /// 小于这个字节数视为坏文件（动图 60 KB 上下，1 KB 只可能是错误页）
  static const _minBytes = 1024;

  final http.Client _client;
  final Future<Directory> Function() _dir;

  ExerciseMediaService({
    http.Client? client,
    Future<Directory> Function()? dir,
  })  : _client = client ?? http.Client(),
        _dir = dir ?? _defaultDir;

  static Future<Directory> _defaultDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, cacheDirName));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 拿到本地缓存文件；没有映射 / 下载失败 / 没网都返回 null
  Future<File?> ensure(ExerciseStandard standard) async {
    final id = standard.demoId;
    if (id == null) return null;
    return ensureById(id);
  }

  /// 按 exerciseId 取（自动匹配出来的动作走这条）
  Future<File?> ensureById(String id) async {
    final url = 'https://static.exercisedb.dev/media/$id.gif';
    try {
      final dir = await _dir();
      final file = File(p.join(dir.path, '$id.gif'));
      if (await file.exists() && await file.length() > _minBytes) return file;

      final res = await _client
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200 || res.bodyBytes.length < _minBytes) return null;
      await file.writeAsBytes(res.bodyBytes, flush: true);
      return file;
    } catch (_) {
      return null;
    }
  }

  /// 缓存目录占用（设置页 / 清理用）
  Future<int> cacheBytes() async {
    try {
      final dir = await _dir();
      var total = 0;
      await for (final f in dir.list()) {
        if (f is File) total += await f.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
  }
}
