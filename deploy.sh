#!/bin/bash
# uso: ROKU_IP=<ip-do-roku> ROKU_PASS=<senha-dev> ./deploy.sh
set -e
cd "$(dirname "$0")"
rm -f /tmp/stremio-roku.zip
zip -qr /tmp/stremio-roku.zip manifest source components images
curl -s --digest -u "rokudev:${ROKU_PASS}" -F "mysubmit=Install" -F "archive=@/tmp/stremio-roku.zip" "http://${ROKU_IP}/plugin_install" | sed -n 's/.*<font color="red">\(.*\)<\/font>.*/\1/p'
