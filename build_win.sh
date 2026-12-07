#!/bin/sh
# 打 Windows 安装包：sh tools/build_win.sh  → build/RoadSurvival3D-Setup-版本.exe
cd "$(dirname "$0")/.."
T=/c/Users/myh87/Tools
mkdir -p build/win; touch build/.gdignore; rm -f build/win/*
$T/Godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release Windows build/win/RoadSurvival3D.exe 2>&1 | grep -i "error\|warn\|at:"
[ -f build/win/RoadSurvival3D.exe ] || exit 1
MSYS_NO_PATHCONV=1 $T/InnoSetup/ISCC.exe /Q tools/setup.iss && ls -l build/*.exe
