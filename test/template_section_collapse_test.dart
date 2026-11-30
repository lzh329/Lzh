import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/settings/domain/entities/user_settings_entity.dart';
import 'package:fittrack/features/settings/presentation/widgets/profile_header_card.dart';
import 'package:fittrack/features/workout/domain/entities/workout_template_entity.dart';
import 'package:fittrack/features/workout/presentation/widgets/my_templates_section.dart';
import 'package:fittrack/features/workout/presentation/widgets/template_cards.dart';

/// 用户实测报的 5 条里，能在 widget 层直接验的三条：
/// 标题行同时显示数量与动作；我的模板收起后 0 张；ProfileHeaderCard 显示昵称。

WorkoutTemplateEntity _t(String name, {String difficulty = '入门'}) =>
    WorkoutTemplateEntity(
      id: name.hashCode,
      name: name,
      difficulty: difficulty,
      focus: '全身',
      minutes: 20,
    );

void main() {
  testWidgets('标题行同时显示「N 个」与动作按钮（原来二选一）', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TemplateSectionHeader(
          title: '我的模板',
          trailing: '2 个',
          trailingAction: TextButton(
            onPressed: () {},
            child: const Text('收起'),
          ),
        ),
      ),
    ));

    expect(find.text('2 个'), findsOneWidget);
    expect(find.text('收起'), findsOneWidget);
  });

  testWidgets('我的模板按难度分档，每档单独收起/展开', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MyTemplatesSection(
            templates: [
              _t('A'),
              _t('B'),
              _t('C', difficulty: '中阶'),
            ],
            starting: false,
            onStart: (_) {},
            onCreate: () {},
            onEdit: (_) {},
          ),
        ),
      ),
    ));

    // 默认全展开：三张卡 + 两个档位的「收起」箭头
    expect(find.byType(TemplateCard), findsNWidgets(3));
    expect(find.byIcon(Icons.expand_less), findsNWidgets(2),
        reason: '入门 / 中阶 两档都在展开状态');
    expect(find.text('入门'), findsWidgets, reason: '档位标题 + 卡片角标');

    // 收起第一档（入门）：只影响那两张，中阶还开着
    await tester.tap(find.byIcon(Icons.expand_less).first);
    await tester.pump();
    expect(find.byType(TemplateCard), findsOneWidget,
        reason: '收起入门 = 只收这两张，不是全部收掉');
    expect(find.byIcon(Icons.expand_more), findsOneWidget,
        reason: '被收起的那档箭头朝下');
    expect(find.byIcon(Icons.expand_less), findsOneWidget, reason: '中阶仍展开');

    // 再点回来
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    expect(find.byType(TemplateCard), findsNWidgets(3));
  });

  testWidgets('ProfileHeaderCard：有昵称显示昵称，无昵称显示默认名', (tester) async {
    const settings = UserSettingsEntity(
      id: 1,
      lockEnabled: false,
      aiWebSearchEnabled: true,
      aiHealthOverrideCount: 0,
      nickname: '小嘎',
    );
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ProfileHeaderCard(settings: settings)),
    ));
    expect(find.text('小嘎'), findsOneWidget);
    expect(find.text(ProfileHeaderCard.defaultDisplayName), findsNothing);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ProfileHeaderCard()),
    ));
    expect(find.text(ProfileHeaderCard.defaultDisplayName), findsOneWidget);
  });

  test('ProfileHeaderCard.displayName：空串 / 全空格 / "null" 都回落默认名', () {
    UserSettingsEntity withNick(String? n) => UserSettingsEntity(
          id: 1,
          lockEnabled: false,
          aiWebSearchEnabled: true,
          aiHealthOverrideCount: 0,
          nickname: n,
        );
    const card = ProfileHeaderCard();
    expect(card.displayName, ProfileHeaderCard.defaultDisplayName);
    for (final n in ['', '   ', 'null']) {
      final c = ProfileHeaderCard(settings: withNick(n));
      expect(c.displayName, ProfileHeaderCard.defaultDisplayName,
          reason: '"$n" 应视为没设昵称');
    }
    expect(ProfileHeaderCard(settings: withNick(' 小嘎 ')).displayName, '小嘎');
  });

  test('色值常量可用（避免测试因主题常量变动静默失效）', () {
    expect(AppColors.primary, isNotNull);
  });
}
