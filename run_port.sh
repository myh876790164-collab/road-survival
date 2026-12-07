#!/bin/sh
# 测试手机竖屏：和 run_test.sh 一样用，例：sh run_port.sh p1 garage at=4
name=$1; shift
cd "$(dirname "$0")"
timeout ${TMO:-60} "/c/Users/myh87/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe" --path . --resolution 540x1170 -- fresh testsave shot=shots/$name.png "$@" 2>&1 | grep "ERROR\|at:"
