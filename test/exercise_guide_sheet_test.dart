import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/exercise/data/exercise_catalog.dart';
import 'package:fittrack/features/exercise/data/exercise_demo_resolver.dart';
import 'package:fittrack/features/exercise/data/exercise_media_service.dart';
import 'package:fittrack/features/exercise/domain/exercise_standards.dart';
import 'package:fittrack/features/exercise/presentation/exercise_providers.dart';
import 'package:fittrack/features/exercise/presentation/widgets/exercise_guide_sheet.dart';

/// 假服务：不打网络、不碰磁盘，直接给结论
class _FakeMedia extends ExerciseMediaService {
  final File? file;

  _FakeMedia(this.file);

  @override
  Future<File?> ensure(ExerciseStandard standard) async => file;

  @override
  Future<File?> ensureById(String id) async => file;
}

/// 假解析器：不查目录，直接给定匹配结果
class _FakeResolver extends ExerciseDemoResolver {
  final String? id;

  _FakeResolver(this.id);

  @override
  Future<String?> resolveId(String exerciseName) async => id;

  @override
  Future<List<CatalogEntry>> suggestions(String exerciseName) async => const [];

  @override
  Future<List<CatalogEntry>> searchCatalog(String query) async => const [];
}

/// 示范弹层：三种状态都要有话说（能看 / 拉不到 / 本来就没有）
void main() {
  Widget appWith(
    String exerciseName, {
    File? file,
    String? matched,
  }) =>
      ProviderScope(
        overrides: [
          exerciseMediaServiceProvider.overrideWithValue(_FakeMedia(file)),
          exerciseDemoResolverProvider.overrideWithValue(_FakeResolver(matched)),
        ],
        child: MaterialApp(
          home: Scaffold(body: ExerciseGuideSheet(exerciseName: exerciseName)),
        ),
      );

  testWidgets('有标准内容的动作：要点 + 常见错误都在', (tester) async {
    await tester.pumpWidget(appWith('深蹲'));
    await tester.pump();

    expect(find.text('深蹲'), findsOneWidget);
    expect(find.text('Bodyweight Squat'), findsOneWidget);
    expect(find.text('自重'), findsOneWidget);
    expect(find.text('动作要点'), findsOneWidget);
    expect(find.text('常见错误'), findsOneWidget);
    expect(find.textContaining('先屈髋把屁股往后坐'), findsOneWidget);
    expect(find.text('膝盖内扣'), findsOneWidget);
  });

  testWidgets('匹配到了但下载失败：显示失败 + 重试，但要点照常可看', (tester) async {
    await tester.pumpWidget(appWith('深蹲', file: null));
    await tester.pump();
    await tester.pump();

    expect(find.text('示范加载失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('动作要点'), findsOneWidget, reason: '没网也不能挡住文字要点');
  });

  testWidgets('本来就没有动图：说清楚原因，不是"加载失败"', (tester) async {
    // 有氧类（跑步 / 游泳 / 骑行）在目录里没有动作可示范
    await tester.pumpWidget(appWith('跑步'));
    await tester.pump();

    expect(find.text('示范加载失败'), findsNothing);
    expect(find.textContaining('按下面的要点做'), findsOneWidget,
        reason: '占位文案要说清"没有示范"，而不是给个重试');
    expect(find.textContaining('按下面的要点做'), findsOneWidget);
  });

  testWidgets('标准叫法不同的动作会标出来', (tester) async {
    await tester.pumpWidget(appWith('弓步蹲'));
    await tester.pump();

    expect(find.text('标准叫法：箭步蹲'), findsOneWidget);
  });

  testWidgets('没登记的自定义动作：仍会尝试匹配动图，并说明要点未收录', (tester) async {
    await tester.pumpWidget(appWith('我自创的动作'));
    await tester.pump();
    await tester.pump();

    expect(find.text('我自创的动作'), findsOneWidget);
    expect(find.text('自己加的动作'), findsOneWidget);
    expect(find.textContaining('要点还没收录'), findsOneWidget);
    // 假解析器没匹配到 → 说"目录里没找到"并引导手动挑，而不是"加载失败"
    expect(find.textContaining('目录里没找到'), findsOneWidget);
    expect(find.text('手动挑一个'), findsOneWidget);
    expect(find.text('示范加载失败'), findsNothing);
  });

  testWidgets('自定义动作匹配到动图时，演示区就是图，不再说"没有示范"', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('ex_sheet_');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final gif = File('${tempDir.path}/matched.gif')
      ..writeAsBytesSync(List<int>.filled(64, 0));

    await tester.pumpWidget(appWith('侧提膝', file: gif, matched: 'abc1234'));
    await tester.pump();
    await tester.pump();

    expect(find.text('自己加的动作'), findsOneWidget);
    expect(find.textContaining('没有动图示范'), findsNothing);
    expect(find.text('示范加载失败'), findsNothing);
  });
}
