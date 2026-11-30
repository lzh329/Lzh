import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
}

/// 示范弹层：三种状态都要有话说（能看 / 拉不到 / 本来就没有）
void main() {
  Widget appWith(String exerciseName, {File? file}) => ProviderScope(
        overrides: [
          exerciseMediaServiceProvider.overrideWithValue(_FakeMedia(file)),
        ],
        child: MaterialApp(
          home: Scaffold(body: ExerciseGuideSheet(exerciseName: exerciseName)),
        ),
      );

  testWidgets('有标准内容的动作：要点 + 常见错误都在', (tester) async {
    await tester.pumpWidget(appWith('深蹲'));
    await tester.pump(); // 让 future 先跑一轮

    expect(find.text('深蹲'), findsOneWidget);
    expect(find.text('Bodyweight Squat'), findsOneWidget);
    expect(find.text('自重'), findsOneWidget);
    expect(find.text('动作要点'), findsOneWidget);
    expect(find.text('常见错误'), findsOneWidget);
    expect(find.textContaining('先屈髋把屁股往后坐'), findsOneWidget);
    expect(find.text('膝盖内扣'), findsOneWidget);
  });

  testWidgets('拉不到动图：显示失败 + 重试，但要点照常可看', (tester) async {
    await tester.pumpWidget(appWith('深蹲', file: null));
    await tester.pump();
    await tester.pump();

    expect(find.text('示范加载失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('动作要点'), findsOneWidget, reason: '没网也不能挡住文字要点');
  });

  testWidgets('本来就没有动图：说清楚原因，不是"加载失败"', (tester) async {
    await tester.pumpWidget(appWith('平板支撑'));
    await tester.pump();

    expect(find.textContaining('没有动图示范'), findsOneWidget);
    expect(find.text('示范加载失败'), findsNothing);
    expect(find.textContaining('按要点做'), findsOneWidget);
  });

  testWidgets('标准叫法不同的动作会标出来', (tester) async {
    await tester.pumpWidget(appWith('弓步蹲'));
    await tester.pump();

    expect(find.text('标准叫法：箭步蹲'), findsOneWidget);
  });

  testWidgets('没登记的自定义动作：引导找教练补', (tester) async {
    await tester.pumpWidget(appWith('我自创的动作'));
    await tester.pump();

    expect(find.text('我自创的动作'), findsOneWidget);
    expect(find.textContaining('还没有标准要点'), findsOneWidget);
  });
}
