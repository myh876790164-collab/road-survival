#!/bin/sh
# 测试用：跑一次游戏并截图。例：sh run_test.sh a style=1 at=6
name=$1; shift
cd "$(dirname "$0")"
timeout ${TMO:-90} "/c/Users/myh87/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --resolution 1280x720 -- fresh testsave shot=shots/$name.png "$@" 2>&1 | grep -v "^$" | grep -iv "vulkan\|godot engine v\|OpenGL\|D3D12\|Direct3D" | head -30
