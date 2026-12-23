#!/bin/sh
# Lint and format check, then headless: import, compile scripts, run the tests and a short match.
cd "$(dirname "$0")/.." || exit 1
if ! command -v gdlint >/dev/null; then
	echo "gdlint is missing. Install it with: uv tool install 'gdtoolkit==4.*'" >&2
	exit 1
fi
fail=0
scripts=$(find . -name '*.gd' -not -path './.godot/*')
# Script paths are snake_case, so word splitting is safe.
gdlint $scripts || fail=1
gdformat --check $scripts || fail=1
run() {
	out=$(godot --headless --path . "$@" 2>&1)
	status=$?
	case $out in *ERROR*) status=1 ;; esac
	[ $status = 0 ] && return
	fail=1
	printf 'godot %s failed (%s)\n%s\n' "$*" "$status" "$out"
}
run --import
# --quit-after stops a script that crashed before reaching quit().
run --script res://tools/check_scripts.gd --quit-after 600
# The tests say so when they reach the end; being cut off by --quit-after still exits 0.
for suite in tests/test_*.gd; do
	run --fixed-fps 60 --script "res://$suite" --quit-after 20000
	case $out in *"tests ok"*) ;; *) fail=1; echo "$suite failed or did not finish" ;; esac
done
# The same seeded fight must go the same way whatever the drawing speed.
for fps in 30 144; do
	run --fixed-fps $fps --script res://tests/frame_rate.gd --quit-after 20000
	print=$(echo "$out" | grep '^fingerprint [1-9]')
	[ -n "$print" ] && [ "${first:=$print}" = "$print" ] && continue
	fail=1
	echo "the fight changed at $fps fps, or did not finish"
done
# --fixed-fps runs the frames without waiting for real time.
run --fixed-fps 60 --quit-after 900
[ $fail = 0 ] && echo "check ok"
exit $fail
