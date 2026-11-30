#!/bin/bash
# Installiert Godot (kopflos nutzbar) nach /usr/local/bin/godot.
set -e
V=4.7.2-stable
cd /tmp
curl -sSLo godot.zip "https://github.com/godotengine/godot/releases/download/$V/Godot_v${V}_linux.x86_64.zip"
unzip -oq godot.zip
sudo mv "Godot_v${V}_linux.x86_64" /usr/local/bin/godot
sudo chmod +x /usr/local/bin/godot
godot --version
