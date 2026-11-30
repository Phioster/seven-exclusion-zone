#!/bin/bash
# Signiert eine APK mit dem lokalen Schluessel. Aufruf: bash tools/sign.sh ein.apk aus.apk
set -e
K=~/.sevenzone-release
export SEVEN_KS_PASS="$(cat "$K/password.txt")"
apksigner sign --ks "$K/sevenzone.keystore" --ks-key-alias sevenzone \
  --ks-pass env:SEVEN_KS_PASS --key-pass env:SEVEN_KS_PASS --out "$2" "$1"
apksigner verify "$2" && echo "signiert: $2"
