#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
if ! command -v "$godot_bin" >/dev/null 2>&1; then
    godot_bin=/Applications/Godot.app/Contents/MacOS/Godot
fi
renderer=${COCONUT_RENDERER:-mobile}
case "$renderer" in
    mobile|forward_plus) ;;
    *) printf '%s\n' 'COCONUT_RENDERER must be mobile or forward_plus.' >&2; exit 2 ;;
esac
scratch=$(mktemp -d "${TMPDIR:-/tmp}/coconut-visual.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT HUP INT TERM
"$godot_bin" --path . --rendering-method "$renderer" scenes/visual_benchmark.tscn -- "--profile=$scratch/passport.json" "$@"
