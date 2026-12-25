#!/bin/sh
# Claude Code PostToolUse hook: lint the .gd file an agent just edited. Exit 2 shows it the errors.
PATH="$PATH:$HOME/.local/bin"
file=$(jq -r '.tool_input.file_path // empty')
case $file in *.gd) ;; *) exit 0 ;; esac
[ -f "$file" ] && command -v gdlint >/dev/null || exit 0
cd "$(dirname "$0")/.." || exit 0
out=$(gdlint "$file" 2>&1) || { printf '%s\n' "$out" >&2; exit 2; }
