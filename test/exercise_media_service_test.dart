import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;

import 'package:fittrack/features/exercise/data/exercise_media_service.dart';
import 'package:fittrack/features/exercise/domain/exercise_standards.dart';

/// 示范素材的下载与缓存：能省流量、不能把界面卡住
void main() {
  late Directory dir;
  late int requests;

  const standard = ExerciseStandard(
    nameEn: 'Push-Up',
    equipment: '自重',
    demoId: 'I4hDWkc',
    cues: ['a', 'b'],
  );

  /// 造一份"够大"的字节，骗过 _minBytes 检查
  List<int> payload([int size = 2048]) => List<int>.filled(size, 7);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ex_demo_');
    requests = 0;
  });
  tearDown(() => dir.delete(recursive: true));

  ExerciseMediaService serviceWith(Future<http.Response> Function() reply) {
    return ExerciseMediaService(
      dir: () async => dir,
      client: MockClient((_) {
        requests++;
        return reply();
      }),
    );
  }

  test('第一次下载并落盘，第二次直接用缓存（不再发请求）', () async {
    final service = serviceWith(() async => http.Response.bytes(payload(), 200));

    final first = await service.ensure(standard);
    expect(first, isNotNull);
    expect(await first!.exists(), isTrue);
    expect(p.basename(first.path), 'I4hDWkc.gif');
    expect(requests, 1);

    final second = await service.ensure(standard);
    expect(second!.path, first.path);
    expect(requests, 1, reason: '缓存命中就不该再下载（训练时反复打开同一个动作）');
  });

  test('没有映射的自定义动作：直接返回 null，不发请求', () async {
    const custom = ExerciseStandard(
      nameEn: 'X',
      equipment: '自重',
      cues: ['a', 'b'],
    );
    final service = serviceWith(() async => http.Response.bytes(payload(), 200));

    expect(await service.ensure(custom), isNull);
    expect(requests, 0);
  });

  test('404 / 内容太小 / 抛异常都返回 null，不把异常抛给界面', () async {
    for (final reply in <Future<http.Response> Function()>[
      () async => http.Response('', 404),
      () async => http.Response.bytes(payload(10), 200),
      () async => throw const SocketException('no network'),
    ]) {
      final service = serviceWith(reply);
      expect(await service.ensure(standard), isNull);
    }
  });

  test('坏缓存（小于 1 KB）会被重新下载', () async {
    final broken = File(p.join(dir.path, 'I4hDWkc.gif'));
    await broken.writeAsBytes(payload(100));

    final service = serviceWith(() async => http.Response.bytes(payload(), 200));
    final file = await service.ensure(standard);
    expect(requests, 1);
    expect(await file!.length(), 2048);
  });

  test('cacheBytes 统计缓存目录占用（设置页清理用）', () async {
    final service = serviceWith(() async => http.Response.bytes(payload(), 200));
    expect(await service.cacheBytes(), 0);
    await service.ensure(standard);
    expect(await service.cacheBytes(), greaterThan(0));
  });
}
