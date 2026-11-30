import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack/features/ai/domain/ai_tool.dart';
import 'package:fittrack/features/ai/presentation/widgets/ai_tool_confirm_card.dart';

/// 确认卡：一句话 + 可选分行预览 + 可覆盖按钮文案
///
/// 计划类操作靠这三件事说清"答应的是什么"，所以逐项锁住。
void main() {
  const call = AiToolCall(
    id: 'c1',
    name: AiToolSpecs.createPlan,
    argumentsJson: '{}',
  );

  Widget wrap(AiToolPreview preview,
          {VoidCallback? onConfirm, VoidCallback? onCancel}) =>
      MaterialApp(
        home: Scaffold(
          body: AiToolConfirmCard(
            preview: preview,
            onConfirm: onConfirm ?? () {},
            onCancel: onCancel ?? () {},
          ),
        ),
      );

  testWidgets('没有 rows 时保持旧样式：标题 + 一句话 + 默认按钮', (tester) async {
    await tester.pumpWidget(wrap(const AiToolPreview(
      call: AiToolCall(id: 'c0', name: AiToolSpecs.logWeight, argumentsJson: '{}'),
      label: '记录体重',
      detail: '161 斤 · 今天',
      needsConfirm: true,
    )));

    expect(find.text('嘎教练想记录体重'), findsOneWidget);
    expect(find.text('161 斤 · 今天'), findsOneWidget);
    expect(find.text('确认记录'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
  });

  testWidgets('rows 渲染成「哪天 → 练什么」两列', (tester) async {
    await tester.pumpWidget(wrap(const AiToolPreview(
      call: call,
      label: '新建训练计划',
      detail: '「一周三练」· 周一 2 个动作 · 共 2 个动作',
      needsConfirm: true,
      rows: [
        AiPreviewRow('周一', '杠铃卧推 4×8 · 深蹲 3×10'),
        AiPreviewRow('周三', '休息'),
      ],
      confirmLabel: '就这样，建吧',
      cancelLabel: '重新排',
    )));

    expect(find.text('周一'), findsOneWidget);
    expect(find.text('杠铃卧推 4×8 · 深蹲 3×10'), findsOneWidget);
    expect(find.text('周三'), findsOneWidget);
    expect(find.text('休息'), findsOneWidget);
    expect(find.text('就这样，建吧'), findsOneWidget);
    expect(find.text('重新排'), findsOneWidget);
    // 覆盖了文案就不该再出现默认值
    expect(find.text('确认记录'), findsNothing);
    expect(find.text('取消'), findsNothing);
  });

  testWidgets('点按钮回调到外面（卡片不做业务判断）', (tester) async {
    var confirmed = 0;
    var cancelled = 0;
    await tester.pumpWidget(wrap(const AiToolPreview(
      call: call,
      label: '新建训练计划',
      detail: '「一周三练」',
      needsConfirm: true,
      rows: [AiPreviewRow('周一', '深蹲 3×10')],
      confirmLabel: '就这样，建吧',
      cancelLabel: '重新排',
    ), onConfirm: () => confirmed++, onCancel: () => cancelled++));

    await tester.tap(find.text('就这样，建吧'));
    await tester.pump();
    expect(confirmed, 1);

    await tester.tap(find.text('重新排'));
    await tester.pump();
    expect(cancelled, 1);
  });
}
