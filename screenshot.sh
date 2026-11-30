#!/bin/bash
# uso: ROKU_IP=<ip-do-roku> ROKU_PASS=<senha-dev> ./screenshot.sh [saida.jpg]
set -e
OUT="${1:-/tmp/roku-screen.jpg}"
curl -s --digest -u "rokudev:${ROKU_PASS}" -F "mysubmit=Screenshot" -F "archive=" "http://${ROKU_IP}/plugin_inspect" -o /tmp/roku-inspect.html
curl -s --digest -u "rokudev:${ROKU_PASS}" "http://${ROKU_IP}/pkgs/dev.jpg" -o "$OUT"
echo "$OUT"
