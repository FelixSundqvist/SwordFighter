#!/bin/sh
# Imports the project headlessly and parses every script; fails on any error.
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
[ $fail = 0 ] && echo "check ok"
exit $fail
