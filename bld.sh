#!/bin/sh
# 拍建筑近照并拼成一张：sh tools/bld.sh 输出名 pharmacy garage …
cd "$(dirname "$0")/.."
out=$1; shift; L=""
for b in "$@"; do TMO=${TMO:-25} sh run_test.sh b_$b nohud manual building=$b px=60 time=${T:-0.4} zoom=${Z:-30} pitch=${P:--24} at=2 | grep "SCRIPT\|res://" | head -5; L="$L b_$b"; done
python tools/sheet.py $out ${C:-2} $L
