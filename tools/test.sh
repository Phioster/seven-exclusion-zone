#!/bin/bash
# Laeuft dort, wo Godot installiert ist (Codespace oder CI), nie auf dem Handy.
cd "$(dirname "$0")/.."
out=$(godot --headless --path . -s tests/run_tests.gd 2>&1)
echo "$out" | tail -n 80
if echo "$out" | grep -q "SCRIPT ERROR\|SUITE KAPUTT\|Daten kaputt"; then echo "ROT: Skriptfehler"; exit 1; fi
if echo "$out" | grep -Eq "^[0-9]+ Tests, 0 fehlgeschlagen"; then echo "GRUEN"; exit 0; fi
echo "ROT"; exit 1
