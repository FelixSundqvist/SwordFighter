#!/bin/sh
# Lint and format check, then headless: import, compile scripts, run the tests and a short match.
cd "$(dirname "$0")/.." || exit 1
if ! command -v gdlint >/dev/null; then
	echo "gdlint is missing. Install it with: uv tool install 'gdtoolkit==4.*'" >&2
	exit 1
fi
fail=0
failed=""
# Marks the run as failed and keeps one line for the summary at the end.
note() {
	fail=1
	failed="$failed
  $1"
}
scripts=$(find . -name '*.gd' -not -path './.godot/*')
# Script paths are snake_case, so word splitting is safe.
gdlint $scripts || note gdlint
gdformat --check $scripts || note gdformat
# AI assets stay findable, so that none of them ships.
for file in $(find assets/ai -type f ! -name 'ai_*' ! -name '.*'); do
	note "$file is not named ai_*"
done
for folder in assets/ai/*/; do
	grep -qF "| \`$(basename "$folder")/\` |" assets/AI_ASSETS.md || note "$folder has no row in AI_ASSETS.md"
done
# Every third-party pack says where it is from and under what licence.
for folder in assets/*/; do
	[ "$folder" = assets/ai/ ] && continue
	grep -qE "^\|.*\`$(basename "$folder")/\`" assets/CREDITS.md || note "$folder has no row in CREDITS.md"
done
# Godot keeps only the last few logs, and those are for playtests.
mkdir -p build && touch build/.gdignore
run() {
	out=$(godot --headless --path . --log-file build/check.log "$@" 2>&1)
	status=$?
	case $out in *ERROR*) status=1 ;; esac
	[ $status = 0 ] && return
	note "godot $* ($status)"
	lines=$(printf '%s\n' "$out" | sed -n 's/^ERROR: FAILED: /    /p')
	[ -n "$lines" ] && failed="$failed
$lines"
	# The fight log buries the error.
	printf 'godot %s failed (%s)\n' "$*" "$status"
	printf '%s\n' "$out" | grep -vE '^\[[0-9]+\.[0-9]+\] |^[A-Za-z]+ -> [A-Za-z]+: '
}
run --import
# --quit-after stops a script that crashed before reaching quit().
run --script res://tools/check_scripts.gd --quit-after 600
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
if [ $fail = 0 ]; then echo "check ok"; else printf 'check failed:%s\n' "$failed"; fi
exit $fail
