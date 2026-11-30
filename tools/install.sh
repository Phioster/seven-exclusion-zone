#!/bin/bash
# Baut die APK in GitHub Actions, laedt sie, signiert lokal, installiert per adb. Startet die App nicht.
set -e
cd "$(dirname "$0")/.."
gh workflow run build.yml
sleep 8
ID=$(gh run list --workflow build.yml --limit 1 --json databaseId -q '.[0].databaseId')
gh run watch "$ID" --exit-status
rm -rf build/dl && mkdir -p build/dl
gh run download "$ID" -n seven-apk -D build/dl
bash tools/sign.sh build/dl/seven.apk build/seven-signed.apk
adb install -r build/seven-signed.apk
