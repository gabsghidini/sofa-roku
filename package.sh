#!/bin/bash
# Gera dist/sofa-roku.zip, o pacote pra instalar em outro Roku (modo desenvolvedor).
set -e
cd "$(dirname "$0")"
mkdir -p dist
rm -f dist/sofa-roku.zip
zip -qr dist/sofa-roku.zip manifest source components images -x "*.DS_Store"
echo "dist/sofa-roku.zip ($(du -h dist/sofa-roku.zip | cut -f1))"
