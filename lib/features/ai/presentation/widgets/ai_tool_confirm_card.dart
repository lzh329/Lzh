import 'package:flutter/material.dart';

import 'package:fittrack/core/theme/app_icon.dart';
import 'package:fittrack/core/theme/app_radius.dart';
import 'package:fittrack/core/theme/app_colors.dart';
import 'package:fittrack/features/ai/domain/ai_tool.dart';

/// 写操作确认卡 —— AI 想改数据时必须由你点头
///
/// 危险操作（删除类）走警示样式：红色边框 + 警示图标 + 「确认删除」，
/// 普通写记录保持橙色 + 「确认记录」。
class AiToolConfirmCard extends StatelessWidget {
  final AiToolPreview preview;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const AiToolConfirmCard({
    super.key,
    required this.preview,
    required this.onConfirm,
    required this.onCancel,
  });

  /// 毁灭性操作的二次确认：只在用户再次点「确定」时才真正回调 onConfirm
  ///
  /// Stateless 拿不到成员 context，由 build 把 BuildContext 传进来。
  Future<void> _confirmDestructively(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('再次确认'),
        content: const Text(
          '即将清空全部数据，已自动保留一份备份，确定？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('再想想'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (confirmed == true) onConfirm();
  }

  @override
  Widget build(BuildContext context) {
    final destructive = preview.isDestructive;
    final accent = destructive ? AppColors.danger : AppColors.primary;
    final titleColor = destructive ? AppColors.danger : AppColors.primaryText;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withAlpha(destructive ? 12 : 14),
        borderRadius: AppRadius.rLg,
        border: Border.all(color: accent, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                destructive ? Icons.warning_amber_rounded : Icons.edit_note,
                size: AppIcon.sm,
                color: titleColor,
              ),
              const SizedBox(width: 6),
              Text(
                '嘎教练想${preview.label}',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: titleColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(preview.detail,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          if (preview.rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final row in preview.rows) _PreviewRowLine(row: row),
          ],
          if (destructive) ...[
            const SizedBox(height: 4),
            const Text('删除后无法恢复',
                style: TextStyle(fontSize: 12, color: AppColors.danger)),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onCancel,
                child: Text(preview.cancelLabel ?? '取消'),
              ),
              const SizedBox(width: 6),
              FilledButton(
                // 毁灭性工具（wipe_all_data / delete_records）确认按钮必须先弹
                // 系统对话框二次确认：卡片本身的红色样式还不够 —— 误触成本太高
                onPressed: destructive
                    ? () => _confirmDestructively(context)
                    : onConfirm,
                style: destructive
                    ? FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                      )
                    : null,
                child: Text(preview.confirmLabel ??
                    (preview.call.name == AiToolSpecs.wipeAllData
                        ? '继续'
                        : (destructive ? '确认删除' : '确认记录'))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 一行排期预览：左边「周一」，右边「卧推 4×10 · 上斜卧推 3×12」
///
/// 长内容最多两行就截断 —— 确认卡不是详情页，用户要看全可以进计划页。
class _PreviewRowLine extends StatelessWidget {
  final AiPreviewRow row;

  const _PreviewRowLine({required this.row});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 38,
            child: Text(
              row.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              row.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
