#!/bin/sh
# 语法检查：sh tools/check.sh car main …（不写名字就检查全部）；没问题什么都不输出
cd "$(dirname "$0")/.."
[ $# -eq 0 ] && set -- $(ls scripts/*.gd | sed 's#scripts/##; s#\.gd##')
for f in "$@"; do
	"/c/Users/myh87/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --check-only --script res://scripts/$f.gd 2>&1 | grep -i "error\|  at:" | head -6
done
