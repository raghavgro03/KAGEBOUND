#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for slot in 0 1 2 3; do
 XDG_DATA_HOME="$tmp/$slot" timeout 95 godot --headless --max-fps 30 -s tests/integration/party_four.gd -- "$slot" >"$tmp/$slot.log" 2>&1 &
 if [[ "$slot" == 0 ]]; then
  for i in {1..300}; do
   if grep -q 'HOST READY' "$tmp/0.log"; then break; fi
   sleep .1
  done
 fi
done
wait
cat "$tmp"/*.log
for slot in 0 1 2; do grep -q "RELAY PASS $slot" "$tmp/$slot.log"; done
grep -q 'LEAVE PASS' "$tmp/3.log"
if grep -q 'ERROR:' "$tmp"/*.log; then exit 1; fi
