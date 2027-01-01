#!/bin/bash
# All the checks, each part on its own core. Name parts to run only those: rules loot powers controls.
cd "$(dirname "$0")/../.."; G=${GODOT:-$HOME/godot/godot}; parts=${@:-rules loot powers controls}
for p in $parts; do timeout 280 "$G" --headless --path . --fixed-fps 60 -s tests/run_tests.gd -- $p > /tmp/t_$p.txt 2>&1 & done; wait
# The rules part breaks two save files on purpose, so two ConfigFile parse errors are expected there.
for p in $parts; do echo "== $p"; grep -E "FAILED|checks|SCRIPT ERROR|Parse" /tmp/t_$p.txt | sort | uniq -c | sort -rn | head -20; done
