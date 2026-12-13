#!/usr/bin/env bash
# UI 一致性自查（交接文档 §6）
#
# 说明：字号统计用「fontSize: 数字」而不是「fontSize: [0-9.]*」——
# 后者会把 `fontSize: isTimed ? 60 : 56` 这类三元表达式算成 0px，
# 误报"还有 <12px 文本"。
cd "$(dirname "$0")/.." || exit 1

fs_all=$(grep -rhoE 'fontSize: [0-9][0-9.]*' lib --include='*.dart' | sed 's/fontSize: //')
echo "字号种类:            $(echo "$fs_all" | sort -u | wc -l)   (目标 7)"
echo "<12px 处数:          $(echo "$fs_all" | awk '$1+0 < 12.0' | wc -l)   (目标 0)"
echo "圆角种类:            $(grep -rhoE 'circular\([0-9.]+\)' lib --include='*.dart' | sort -u | wc -l)   (目标 6)"
echo "circular(14):        $(grep -rc 'circular(14)' lib --include='*.dart' | awk -F: '{s+=$2} END{print s+0}')   (目标 ≤2)"
echo "circular(20):        $(grep -rc 'circular(20)' lib --include='*.dart' | awk -F: '{s+=$2} END{print s+0}')   (目标 0)"
echo "circular(22|26):     $(grep -rcE 'circular\(2[26]\)' lib --include='*.dart' | awk -F: '{s+=$2} END{print s+0}')   (目标 0)"
echo "转圈:                $(grep -rc 'CircularProgressIndicator' lib --include='*.dart' | awk -F: '{s+=$2} END{print s+0}')   (目标 ≤3)"
echo "硬编码色:            $(grep -rn 'Color(0x' lib --include='*.dart' | grep -v app_colors | grep -v template_palette | wc -l)   (目标 ≤2)"
echo "分隔线(Container):   $(grep -rn 'Container(height: 1,' lib --include='*.dart' | wc -l)   (目标 0)"
echo "FutureBuilder:       $(grep -rl 'FutureBuilder' lib --include='*.dart' | wc -l)   (本期不改)"
