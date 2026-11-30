#!/bin/bash
# Signiert eine APK mit dem lokalen Schluessel. Aufruf: tools/sign.sh ein.apk aus.apk
set -e
K=~/.sevenzone-release
apksigner sign --ks "$K/sevenzone.keystore" --ks-key-alias sevenzone \
  --ks-pass "file:$K/password.txt" --key-pass "file:$K/password.txt" --out "$2" "$1"
apksigner verify "$2" && echo "signiert: $2"
