#!/bin/sh
# Starts a fight without printing its log; Godot still writes the log file.
# tools/play.sh --you=katana --them=shield --nodie
exec godot --path "$(dirname "$0")/.." -- "$@" >/dev/null
