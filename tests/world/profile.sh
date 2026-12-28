#!/usr/bin/env bash
# Run from a committed revision with a 1920x1080 display.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p tests/world/.run
out=$(mktemp -d "$PWD/tests/world/.run/profile.XXXXXXXX")
echo "Isolated logs, project and screenshots in $out"
mkdir "$out/project"
git archive HEAD | tar -xC "$out/project"
cd "$out/project"
export XDG_DATA_HOME="$out/data"
engine="${GODOT:-godot}"
run() {
    local name=$1
    shift
    timeout 240 "$engine" "$@" 2>&1 | tee "$out/$name.log"
    if grep -Eq 'ERROR:|SCRIPT ERROR|FATAL:' "$out/$name.log"; then exit 1; fi
}
run import --headless --import
flags=(--audio-driver Dummy --rendering-method gl_compatibility --disable-vsync --max-fps 0 --resolution 1920x1080)
for size in 26 12 18; do
    run "cell$size" "${flags[@]}" -s tests/world/profile.gd -- "$size"
    grep -q '^Profile PASS' "$out/cell$size.log"
    test "$(grep -c '^FRAME ' "$out/cell$size.log")" = 60
done
for test in pop bursts gallery; do
    run "$test" "${flags[@]}" -s "tests/world/$test.gd"
    grep -q ' PASS' "$out/$test.log"
done
