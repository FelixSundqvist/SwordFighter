#!/bin/sh
# Headless: import, parse every script, run the tests and a short match. Fails on any error.
cd "$(dirname "$0")/.." || exit 1
fail=0
run() {
	out=$(godot --headless --path . "$@" 2>&1) || fail=1
	case $out in *ERROR*) fail=1; printf '%s\n' "$out" ;; esac
}
run --import
for f in $(find . -name '*.gd' -not -path './.godot/*'); do
	run --check-only --script "$f"
done
# --quit-after stops a test that crashed before reaching quit().
run --script res://tests/test_combat.gd --quit-after 600
run --quit-after 900
[ $fail = 0 ] && echo "check ok"
exit $fail
