#!/usr/bin/env bash
set -euo pipefail

SDL_TAG="release-2.30.7"
SDL_COMMIT="9519b9916cd29a14587af0507292f2bd31dd5752"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-dual-display-host-probe"
SDL_DIR="$WORK_DIR/SDL"
PROJECT_DIR="$WORK_DIR/project"
REPO_ROOT="${GITHUB_WORKSPACE:-$PWD}"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$SDL_TAG" https://github.com/libsdl-org/SDL.git "$SDL_DIR"
actual_commit="$(git -C "$SDL_DIR" rev-parse HEAD)"
if [[ "$actual_commit" != "$SDL_COMMIT" ]]; then
  echo "SDL source pin mismatch: expected $SDL_COMMIT, got $actual_commit" >&2
  exit 1
fi

cp -a "$SDL_DIR/android-project" "$PROJECT_DIR"
mkdir -p "$PROJECT_DIR/app/jni" "$PROJECT_DIR/app/src/main/java/org/esde/frontend/ds"
cp -a "$SDL_DIR" "$PROJECT_DIR/app/jni/SDL"
cp -a "$REPO_ROOT/android-host/app/src/main/java/org/esde/frontend/ds/." \
  "$PROJECT_DIR/app/src/main/java/org/esde/frontend/ds/"
cp "$REPO_ROOT/android-host/app/src/main/AndroidManifest.xml" \
  "$PROJECT_DIR/app/src/main/AndroidManifest.xml"

cat > "$PROJECT_DIR/app/jni/src/main.c" <<'EOF'
#include "SDL.h"

int SDL_main(int argc, char *argv[])
{
    (void)argc;
    (void)argv;
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_GAMECONTROLLER) != 0) {
        SDL_Log("SDL_Init failed: %s", SDL_GetError());
        return 1;
    }
    SDL_Log("Dual-screen host probe: SDL2 native module started");
    SDL_Quit();
    return 0;
}
EOF

python3 - "$PROJECT_DIR/app/build.gradle" "$PROJECT_DIR/app/jni/Application.mk" "$PROJECT_DIR/build.gradle" <<'PY'
from pathlib import Path
import sys

app = Path(sys.argv[1])
text = app.read_text(encoding="utf-8")
text = text.replace(
    "    defaultConfig {",
    '    defaultConfig {\n        applicationId "org.es_de.frontend.ds"\n',
    1,
)
text = text.replace(
    "minSdkVersion 19",
    "minSdkVersion 29",
    1,
)
text = text.replace(
    "targetSdkVersion 34",
    "targetSdkVersion 34",
    1,
)
text = text.replace(
    "abiFilters 'armeabi-v7a', 'arm64-v8a', 'x86', 'x86_64'",
    "abiFilters 'arm64-v8a'",
    1,
)
app.write_text(text, encoding="utf-8")

mk = Path(sys.argv[2])
text = mk.read_text(encoding="utf-8")
text = text.replace("# APP_STL := c++_shared", "APP_STL := c++_shared", 1)
text = text.replace("APP_PLATFORM=android-16", "APP_PLATFORM=android-29", 1)
mk.write_text(text, encoding="utf-8")

root = Path(sys.argv[3])
text = root.read_text(encoding="utf-8")
mirror = 'maven { url "https://maven-central.storage-download.googleapis.com/maven2/" }'
if mirror not in text:
    text = text.replace("mavenCentral()", mirror + "\n        mavenCentral()")
root.write_text(text, encoding="utf-8")
PY

cat > "$PROJECT_DIR/app/jni/src/Android.mk" <<'EOF'
LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)
LOCAL_MODULE := main
SDL_PATH := ../SDL
LOCAL_C_INCLUDES := $(LOCAL_PATH)/$(SDL_PATH)/include
LOCAL_SRC_FILES := main.c
LOCAL_SHARED_LIBRARIES := SDL2
LOCAL_LDLIBS := -lGLESv1_CM -lGLESv2 -lOpenSLES -llog -landroid
include $(BUILD_SHARED_LIBRARY)
EOF

chmod +x "$PROJECT_DIR/gradlew"
(
  cd "$PROJECT_DIR"
  ./gradlew --no-daemon assembleDebug
)

APK="$PROJECT_DIR/app/build/outputs/apk/debug/app-debug.apk"
test -s "$APK"
AAPT="$ANDROID_HOME/build-tools/34.0.0/aapt"
"$AAPT" dump badging "$APK" | grep -F "package: name='org.es_de.frontend.ds'"
unzip -l "$APK" | grep -E 'lib/arm64-v8a/lib(SDL2|main)\.so'

OUT="$REPO_ROOT/host-probe-output"
mkdir -p "$OUT"
cp "$APK" "$OUT/esde-dual-display-host-probe.apk"
sha256sum "$OUT/esde-dual-display-host-probe.apk" | tee "$OUT/sha256.txt"
echo "Dual-display Android host Java/manifest probe built. This is not an ES-DE APK and uses a placeholder native SDL_main."
