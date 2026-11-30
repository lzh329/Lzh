import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/exercise/data/exercise_catalog.dart';
import 'package:fittrack/features/exercise/data/exercise_demo_resolver.dart';

/// 中文动作名 → 目录条目：拆词、本地打分、手动指定、缓存
void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('ex_match_'));
  tearDown(() => dir.delete(recursive: true));

  const catalog = ExerciseCatalog([
    CatalogEntry(id: 'kneeSide', name: 'side knee raise'),
    CatalogEntry(id: 'kneeLong', name: 'side lying knee raise with band'),
    CatalogEntry(id: 'kneePlain', name: 'knee raise'),
    CatalogEntry(id: 'squat', name: 'bodyweight squat'),
    CatalogEntry(id: 'barbellSquat', name: 'barbell full squat'),
    CatalogEntry(id: 'burpee', name: 'burpee'),
    CatalogEntry(id: 'jack', name: 'jack burpee'),
    CatalogEntry(id: 'plank', name: 'front plank with twist'),
  ]);

  ExerciseDemoResolver resolver({ExerciseCatalog cat = catalog}) =>
      ExerciseDemoResolver(dir: () async => dir, catalog: cat);

  group('中文拆词', () {
    test('侧提膝 → side / knee / raise', () {
      expect(ExerciseDemoResolver.englishTokensOf('侧提膝'),
          containsAll(['side', 'knee', 'raise']));
    });

    test('器械 + 动作 + 姿态能一起拆出来', () {
      expect(ExerciseDemoResolver.englishTokensOf('杠铃深蹲'),
          containsAll(['barbell', 'squat']));
      expect(ExerciseDemoResolver.englishTokensOf('坐姿绳索划船'),
          containsAll(['seated', 'cable', 'row']));
      expect(ExerciseDemoResolver.englishTokensOf('哑铃侧平举'),
          containsAll(['dumbbell', 'lateral', 'raise']));
    });

    test('最长匹配优先：侧平举不会拆成 侧 + 平举', () {
      expect(ExerciseDemoResolver.englishTokensOf('侧平举'), ['lateral', 'raise']);
    });

    test('夹杂英文也能拆', () {
      expect(ExerciseDemoResolver.englishTokensOf('HIIT 开合跳'),
          containsAll(['hiit', 'jumping', 'jack']));
    });

    test('一个词都没收录 → 空（不去匹配）', () {
      expect(ExerciseDemoResolver.englishTokensOf('某某玄学动作'), isEmpty);
    });

    test('纯数字词会被丢掉（「90度卷腹」不能因为 90 匹配不上）', () {
      final tokens = ExerciseDemoResolver.englishTokensOf('90度卷腹');
      expect(tokens, ['crunch']);
    });
  });

  group('本地匹配', () {
    test('多个候选时，名字最短最贴切的胜出', () async {
      expect(await resolver().resolveId('侧提膝'), 'kneeSide');
    });

    test('少一个关键词的动作不会被当成同一个（宁可不给）', () async {
      // 只有 "knee raise"，没有 side —— 是另一个动作
      const onlyPlain = ExerciseCatalog([
        CatalogEntry(id: 'kneePlain', name: 'knee raise'),
      ]);
      expect(await resolver(cat: onlyPlain).resolveId('侧提膝'), isNull);
    });

    test('完全没收录的词 → null', () async {
      expect(await resolver().resolveId('某某玄学动作'), isNull);
    });

    test('目录里没有的动作词（面拉）→ null，不会硬凑一个', () async {
      expect(await resolver().resolveId('绳索面拉'), isNull);
    });
  });

  group('手动指定', () {
    test('手动指定优先于自动匹配', () async {
      final r = resolver();
      expect(await r.resolveId('侧提膝'), 'kneeSide');

      await r.setManualPick('侧提膝', 'kneeLong');
      expect(await r.resolveId('侧提膝'), 'kneeLong');
    });

    test('手动指定会落盘，新实例也认', () async {
      await resolver().setManualPick('开合跳', 'jack');
      expect(await resolver().resolveId('开合跳'), 'jack');
    });

    test('手动指定 null 表示"确认没有"，不会再退回自动匹配', () async {
      final r = resolver();
      await r.setManualPick('侧提膝', null);
      expect(await r.resolveId('侧提膝'), isNull);
    });

    test('自动匹配结果也会落盘，避免每次重算', () async {
      await resolver().resolveId('深蹲');
      final file = File('${dir.path}/matches.json');
      expect(await file.exists(), isTrue);
      final raw = jsonDecode(await file.readAsString()) as Map;
      expect((raw['auto'] as Map)['深蹲'], 'squat');
      expect(raw['v'], 2);
    });
  });

  group('给"手动挑一个"的候选', () {
    test('能按拆出来的英文词给出候选', () async {
      final list = await resolver().suggestions('深蹲');
      expect(list.map((e) => e.id), contains('squat'));
    });

    test('匹配不到时退回目录前几条（保证列表非空）', () async {
      final list = await resolver().suggestions('某某玄学动作');
      expect(list, isNotEmpty);
    });

    test('搜索支持中文：开合跳 → 目录里没有 jumping jack，结果为空', () async {
      final list = await resolver().searchCatalog('开合跳');
      expect(list, isEmpty);
    });

    test('搜索支持英文关键词', () async {
      final list = await resolver().searchCatalog('burpee');
      expect(list.map((e) => e.id), containsAll(['burpee', 'jack']));
    });
  });
}
