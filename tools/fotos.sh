#!/bin/bash
# Bildschirmfotos im Codespace: Baum hinueberschieben, mit Software-Darstellung starten, Fotos zurueckholen.
cd "$(dirname "$0")/.."
CS=$(cat tools/.codespace)
mkdir -p build/fotos
tar czf - --exclude=.git --exclude=.godot --exclude=build --exclude=.superpowers . | \
  gh codespace ssh -c "$CS" -- 'rm -rf ~/f && mkdir -p ~/f && tar xzf - -C ~/f && cd ~/f && (godot --headless --path . --import >/tmp/import.log 2>&1 || true) && LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --rendering-driver opengl3 --resolution 720x1280 -s tools/fotos.gd 2>&1 | grep -v "^$" | tail -25'
gh codespace ssh -c "$CS" -- 'cd ~/f/build/fotos && tar czf - .' | tar xzf - -C build/fotos
ls build/fotos
