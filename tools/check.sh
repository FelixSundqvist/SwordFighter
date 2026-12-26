#!/bin/sh
# Lint and format check, then headless: import, compile scripts, run the tests and a short match.
cd "$(dirname "$0")/.." || exit 1
. addons/workbench/tools/check_lib.sh
check_common
# The tests say so when they reach the end; being cut off by --quit-after still exits 0.
for suite in tests/test_*.gd; do
	run --fixed-fps 60 --script "res://$suite" --quit-after 20000
	case $out in *"tests ok"*) ;; *) note "$suite failed or did not finish" ;; esac
done
# The same seeded fight must go the same way whatever the drawing speed.
for fps in 30 144; do
	run --fixed-fps $fps --script res://tests/frame_rate.gd --quit-after 20000
	print=$(echo "$out" | grep '^fingerprint [1-9]')
	[ -n "$print" ] && [ "${first:=$print}" = "$print" ] && continue
	note "the fight changed at $fps fps, or did not finish"
done
# Sharing the balance duels among processes must not change the result.
run --script res://tools/balance.gd -- 4 1
alone=$(printf '%s\n' "$out" | grep -v '^Godot')
run --script res://tools/balance.gd -- 4 2
[ "$alone" = "$(printf '%s\n' "$out" | grep -v '^Godot')" ] || note "the balance tool differs when split"
# --fixed-fps runs the frames without waiting for real time.
run --fixed-fps 60 --quit-after 900
finish
