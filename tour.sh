#!/bin/sh
# 六个地区各截一张拼在一起看画面：sh tools/tour.sh 输出名 额外参数…
cd "$(dirname "$0")/.."; o=$1; shift
for s in "a1 region=0 time=0.35" "a2 region=1 time=0.5" "a3 region=2 time=0.6" "a4 region=3 time=0.4" "a5 region=4 time=0.45" "a6 region=5 time=0.95"; do
	set -- $s "$@"; a=$1; b=$2; c=$3; shift 3
	sh run_test.sh $a nohud $b $c zoom=30 at=3 "$@" | grep "ERR\|at:"
done
python tools/sheet.py $o 3 a1 a2 a3 a4 a5 a6
