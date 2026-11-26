#!/bin/bash
set -euo pipefail

[[ $# -eq 1 ]] || { echo "Usage: $0 INST_DIR" >&2; exit 1; }

saves="${1%/}/minecraft/saves"
[[ -d "$saves" ]] || { echo "Not found: $saves" >&2; exit 1; }

shopt -s nullglob
for d in "$saves"/"Random Speedrun"*/; do
  d="${d%/}"
  [[ -L "$d" ]] && continue
  rm -rf -- "$d"
done
