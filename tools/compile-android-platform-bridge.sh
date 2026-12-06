#!/usr/bin/env bash
set -euo pipefail

ESDE_URL="https://gitlab.com/es-de/emulationstation-de/-/archive/v3.5.0/emulationstation-de-v3.5.0.zip"
ESDE_SHA256="9dcff4fc296936000b1e05c6dfc353a24db2a5a5ad78a8c851541f1df5741bdd"
SDL_TAG="release-2.30.7"
SDL_COMMIT="9519b9916cd29a14587af0507292f2bd31dd5752"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-platform-bridge-compile"
ARCHIVE="$WORK_DIR/esde-v3.5.0.zip"
SOURCE_ROOT="$WORK_DIR/source"
SDL_DIR="$WORK_DIR/SDL"
INCLUDE_ROOT="$WORK_DIR/include"
ARTIFACT_ROOT="${RUNNER_TEMP:-/tmp}/esde-overlay-deps"
API=29
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$SOURCE_ROOT" "$INCLUDE_ROOT/SDL2"

curl --fail --location --retry 4 --retry-delay 3 "$ESDE_URL" --output "$ARCHIVE"
printf '%s  %s\n' "$ESDE_SHA256" "$ARCHIVE" | sha256sum --check -
unzip -q "$ARCHIVE" -d "$SOURCE_ROOT"
SOURCE_DIR="$(find "$SOURCE_ROOT" -mindepth 1 -maxdepth 1 -type d -print -quit)"
test -f "$SOURCE_DIR/es-core/src/Log.h"
cp "$GITHUB_WORKSPACE/android-host/native/PlatformUtilAndroid.h" "$SOURCE_DIR/es-core/src/utils/PlatformUtilAndroid.h"
cp "$GITHUB_WORKSPACE/android-host/native/PlatformUtilAndroid.cpp" "$SOURCE_DIR/es-core/src/utils/PlatformUtilAndroid.cpp"
python3 "$GITHUB_WORKSPACE/tools/prepare-esde-android-overlay.py" "$SOURCE_DIR"
git clone --depth 1 --branch "$SDL_TAG" https://github.com/libsdl-org/SDL.git "$SDL_DIR"
test "$(git -C "$SDL_DIR" rev-parse HEAD)" = "$SDL_COMMIT"
cp -a "$SDL_DIR/include/." "$INCLUDE_ROOT/SDL2/"

CXX="$TOOLCHAIN/aarch64-linux-android$API-clang++"
"$CXX" \
  --target=aarch64-linux-android$API \
  --sysroot="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot" \
  -std=c++17 -fPIC -fsyntax-only \
  -D__ANDROID__ \
  -DANDROID_APPLICATION_ID='"org.es_de.frontend.ds"' \
  -I"$SOURCE_DIR/es-core/src" \
  -I"$SOURCE_DIR/es-app/src" \
  -I"$SOURCE_DIR/external/utfcpp/source" \
  -I"$SOURCE_DIR/external/glm" \
  -I"$SOURCE_DIR/external/pugixml/src" \
  -I"$SOURCE_DIR/external/rapidjson/include" \
  -I"$INCLUDE_ROOT" \
  -I"$INCLUDE_ROOT/SDL2" \
  -I"$ARTIFACT_ROOT/freetype/include" \
  -I"$ARTIFACT_ROOT/harfbuzz/include/harfbuzz" \
  -I"$ARTIFACT_ROOT/gettext/include" \
  -I"$ARTIFACT_ROOT/gettext/include/intl" \
  -I"$ARTIFACT_ROOT/gettext/include/iconv" \
  "$SOURCE_DIR/es-core/src/utils/PlatformUtilAndroid.cpp"

for source in \
  "$SOURCE_DIR/es-core/src/InputOverlayModel.cpp" \
  "$SOURCE_DIR/es-core/src/InputOverlay.cpp"; do
  "$CXX" \
    --target=aarch64-linux-android$API \
    --sysroot="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot" \
    -std=c++17 -fPIC -fsyntax-only \
    -D__ANDROID__ \
    -DANDROID_APPLICATION_ID='"org.es_de.frontend.ds"' \
    -I"$SOURCE_DIR/es-core/src" \
    -I"$SOURCE_DIR/es-app/src" \
    -I"$SOURCE_DIR/external/utfcpp/source" \
    -I"$SOURCE_DIR/external/glm" \
    -I"$SOURCE_DIR/external/pugixml/src" \
    -I"$SOURCE_DIR/external/rapidjson/include" \
    -I"$INCLUDE_ROOT" \
    -I"$INCLUDE_ROOT/SDL2" \
    -I"$ARTIFACT_ROOT/freetype/include" \
    -I"$ARTIFACT_ROOT/harfbuzz/include/harfbuzz" \
  -I"$ARTIFACT_ROOT/gettext/include" \
  -I"$ARTIFACT_ROOT/gettext/include/intl" \
  -I"$ARTIFACT_ROOT/gettext/include/iconv" \
    "$source"
done

mkdir -p "$GITHUB_WORKSPACE/platform-bridge-compile-output"
cat > "$GITHUB_WORKSPACE/platform-bridge-compile-output/compile-manifest.txt" <<EOF
Source: ES-DE 3.5.0
Source archive SHA-256: $ESDE_SHA256
SDL: 2.30.7 ($SDL_COMMIT)
NDK: 27.2.12479018
Android API: $API
Target: arm64-v8a
Files syntax-checked: PlatformUtilAndroid.cpp, InputOverlayModel.cpp and InputOverlay.cpp
JNI Activity package: org.esde.frontend.ds.EsdeActivity
Result: Android platform bridge and touch overlay C++ syntax-only compiles passed; no ES-DE application link performed.
EOF
echo "PlatformUtilAndroid.cpp and both touch-overlay translation units passed syntax checks for arm64-v8a."
