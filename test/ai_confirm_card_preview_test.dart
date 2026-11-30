import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/ai/domain/ai_plan_args.dart';
import 'package:fittrack/features/ai/domain/ai_tool.dart';
import 'package:fittrack/features/ai/presentation/widgets/ai_tool_confirm_card.dart';

/// 「嘎教练要建东西」的确认卡：必须把**具体哪几个动作**列出来
///
/// 背景：用户在建模板时只看到「4 个动作 · 约 12 分钟」，点了确认也不知道
/// 里面是什么（原话：不应该把动作都列出来让我看一下吗）。
void main() {
  AiToolCall callOf(String name, Map<String, dynamic> args) => AiToolCall(
        id: 'call-1',
        name: name,
        argumentsJson: jsonEncode(args),
      );

  AiToolPreview previewOf(AiToolCall call) {
    final cmd = AiToolArgs.template(call.arguments);
    return AiToolPreview(
      call: call,
      label: '新建训练模板',
      detail: cmd.detailWith(),
      needsConfirm: true,
      rows: cmd.previewRows(),
      confirmLabel: '就这样，存起来',
      cancelLabel: '再改改',
    );
  }

  final createTemplateArgs = <String, dynamic>{
    'name': '居家燃脂12分钟',
    'difficulty': '入门',
    'focus': '全身',
    'minutes': 12,
    'items': [
      {'exercise_name': '交叉开合跳', 'sets': 3, 'duration_sec': 40},
      {'exercise_name': '仰卧抬腿', 'sets': 3, 'duration_sec': 40},
      {'exercise_name': 'V字卷腹', 'sets': 3, 'reps': 12},
      {'exercise_name': '交替肘触膝', 'sets': 3, 'reps': 20},
    ],
  };

  group('模板预览行', () {
    test('四个动作 = 四行，带组次/时长', () {
      final cmd = AiToolArgs.template(createTemplateArgs);
      final rows = cmd.previewRows();

      expect(rows, hasLength(4));
      expect(rows[0].text, '交叉开合跳 3×40s');
      expect(rows[2].text, 'V字卷腹 3×12');
      expect(rows.map((r) => r.label), ['1', '2', '3', '4']);
    });

    test('单个动作的模板也有一行（不能因为只有一条就不列）', () {
      final cmd = AiToolArgs.template({
        ...createTemplateArgs,
        'items': [
          {'exercise_name': '深蹲', 'sets': 3, 'reps': 12},
        ],
      });
      expect(cmd.previewRows(), hasLength(1));
      expect(cmd.previewRows().single.text, '深蹲 3×12');
    });
  });

  testWidgets('确认卡上能看到全部动作 + 两个按钮', (tester) async {
    final preview = previewOf(
      callOf(AiToolSpecs.createTemplate, createTemplateArgs),
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AiToolConfirmCard(
          preview: preview,
          onConfirm: () {},
          onCancel: () {},
        ),
      ),
    ));

    expect(find.text('嘎教练想新建训练模板'), findsOneWidget);
    expect(find.textContaining('居家燃脂12分钟'), findsWidgets);

    // 关键：四个动作一条不落地出现在卡上
    expect(find.text('交叉开合跳 3×40s'), findsOneWidget);
    expect(find.text('仰卧抬腿 3×40s'), findsOneWidget);
    expect(find.text('V字卷腹 3×12'), findsOneWidget);
    expect(find.text('交替肘触膝 3×20'), findsOneWidget);

    expect(find.text('就这样，存起来'), findsOneWidget);
    expect(find.text('再改改'), findsOneWidget);
  });

  testWidgets('计划预览：一天一行，写清当天动作', (tester) async {
    final call = callOf(AiToolSpecs.createPlan, {
      'name': '一周五练',
      'days': [
        {
          'day_of_week': 1,
          'items': [
            {'exercise_name': '杠铃卧推', 'sets': 4, 'reps': 10},
            {'exercise_name': '哑铃飞鸟', 'sets': 3, 'reps': 12},
          ],
        },
        {
          'day_of_week': 3,
          'items': [
            {'exercise_name': '深蹲', 'sets': 4, 'reps': 12},
          ],
        },
      ],
    });
    final cmd = AiPlanArgs.createCommand(call.arguments);
    final preview = AiToolPreview(
      call: call,
      label: '新建训练计划',
      detail: '「${cmd.name}」· ${cmd.detailWith()}',
      needsConfirm: true,
      rows: cmd.previewRows(),
      confirmLabel: '就这样，建吧',
      cancelLabel: '重新排',
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AiToolConfirmCard(
          preview: preview,
          onConfirm: () {},
          onCancel: () {},
        ),
      ),
    ));

    expect(find.text('周一'), findsOneWidget);
    expect(find.textContaining('杠铃卧推 4×10'), findsOneWidget);
    expect(find.textContaining('深蹲 4×12'), findsOneWidget);
    expect(find.text('就这样，建吧'), findsOneWidget);
  });
}
