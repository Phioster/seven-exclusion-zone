#!/bin/bash
# Tests im Codespace laufen lassen: Baum hinueberschieben, importieren, testen.
cd "$(dirname "$0")/.."
CS=$(cat tools/.codespace)
tar czf - --exclude=.git --exclude=.godot --exclude=build --exclude=.superpowers . | \
  gh codespace ssh -c "$CS" -- 'rm -rf ~/w && mkdir -p ~/w && tar xzf - -C ~/w && cd ~/w && (godot --headless --path . --import >/tmp/import.log 2>&1 || true) && bash tools/test.sh'
