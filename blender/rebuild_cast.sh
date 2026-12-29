#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
roster=(Ren Aya Goro Sora Yuki Daichi Hana Akio Sentry Warden Ronin Kuroha Suzu Ibara Kagami Nuime Sakuya Rengan Shion)
if [[ $# == 0 ]]; then
 set -- "${roster[@]}"
fi
for who in "$@"; do
 if [[ ! -f blender/human/maps/$who/albedo2048.png ]]; then
  python3 blender/human/maps.py
  break
 fi
done
printf "%s\n" "$@" | xargs -n1 -P2 blender -b --threads 2 --factory-startup --python-exit-code 1 --python blender/human/forest.py --
python3 blender/human/catalog.py
