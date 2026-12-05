#!/usr/bin/env bash
# Compila il template di esportazione web alleggerito (Godot senza i moduli che il gioco non usa).
# Uso: tools/template/compila_web.sh <cartella sorgenti Godot> <file zip di uscita>
# Servono emscripten (EM_VERSION in build-web.yml) e scons. Le opzioni sono in tools/template/custom.py.
set -euo pipefail
sorgenti="$1"
uscita="$2"
profilo="$(cd "$(dirname "$0")" && pwd)/custom.py"
cd "$sorgenti"
scons platform=web target=template_release profile="$profilo" -j"$(nproc)"
cp bin/godot.web.template_release.wasm32.nothreads.zip "$uscita"
ls -la "$uscita"
