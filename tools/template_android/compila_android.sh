#!/usr/bin/env bash
# Compila il template di esportazione Android alleggerito (solo arm64, solo OpenGL, moduli inutili spenti).
# Uso: tools/template_android/compila_android.sh <cartella sorgenti Godot> <file apk di uscita>
# Servono: ANDROID_HOME con l'NDK della versione chiesta da Godot (platform/android/detect.py), Java 17, scons.
# Le opzioni sono in tools/template_android/custom.py.
set -euo pipefail
sorgenti="$1"
uscita="$2"
profilo="$(cd "$(dirname "$0")" && pwd)/custom.py"
cd "$sorgenti"
# Swappy (frame pacing di Android): senza, Godot avvisa che il gioco andrà a scatti. Lo scarica lo script ufficiale.
python3 misc/scripts/install_swappy_android.py
scons platform=android target=template_release arch=arm64 profile="$profilo" -j"$(nproc)"
# Impacchetta la libreria nell'APK modello (android_release.apk): Gradle compila solo i tipi di cui c'è la libreria.
(cd platform/android/java && ./gradlew --no-daemon generateGodotTemplates)
cp bin/android_release.apk "$uscita"
ls -la "$uscita"
