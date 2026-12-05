#!/usr/bin/env bash
set -euo pipefail

SDL_TAG="release-2.30.7"
SDL_COMMIT="9519b9916cd29a14587af0507292f2bd31dd5752"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-sdl2-host-probe"
SDL_DIR="$WORK_DIR/SDL"
PROJECT_DIR="$WORK_DIR/project"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$SDL_TAG" https://github.com/libsdl-org/SDL.git "$SDL_DIR"
actual_commit="$(git -C "$SDL_DIR" rev-parse HEAD)"
if [[ "$actual_commit" != "$SDL_COMMIT" ]]; then
  echo "SDL source pin mismatch: expected $SDL_COMMIT, got $actual_commit" >&2
  exit 1
fi

cp -a "$SDL_DIR/android-project" "$PROJECT_DIR"
mkdir -p "$PROJECT_DIR/app/jni"
cp -a "$SDL_DIR" "$PROJECT_DIR/app/jni/SDL"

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

    SDL_Log("SDL2 Android host probe started successfully");
    SDL_Quit();
    return 0;
}
EOF

python3 - "$PROJECT_DIR/app/build.gradle" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
needle = "    defaultConfig {"
if needle not in text:
    raise SystemExit("Could not locate defaultConfig in SDL Android template")
text = text.replace(
    needle,
    needle + '\n        applicationId "org.es_de.frontend.ds"\n',
    1,
)
text = text.replace(
    "abiFilters 'armeabi-v7a', 'arm64-v8a', 'x86', 'x86_64'",
    "abiFilters 'arm64-v8a'",
    1,
)
path.write_text(text, encoding="utf-8")

manifest = path.parent / "src/main/AndroidManifest.xml"
manifest_text = manifest.read_text(encoding="utf-8")
manifest_text = manifest_text.replace('android:name="SDLActivity"', 'android:name="org.libsdl.app.SDLActivity"', 1)
manifest.write_text(manifest_text, encoding="utf-8")

application_mk = path.parent.parent / "jni/Application.mk"
application_text = application_mk.read_text(encoding="utf-8")
application_text = application_text.replace("# APP_STL := c++_shared", "APP_STL := c++_shared", 1)
application_text = application_text.replace("APP_PLATFORM=android-16", "APP_PLATFORM=android-29", 1)
application_mk.write_text(application_text, encoding="utf-8")

root_build = path.parent.parent / "build.gradle"
root_text = root_build.read_text(encoding="utf-8")
mirror = 'maven { url "https://maven-central.storage-download.googleapis.com/maven2/" }'
root_text = root_text.replace("mavenCentral()", mirror + "\n        mavenCentral()")
root_build.write_text(root_text, encoding="utf-8")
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

mkdir -p "${GITHUB_WORKSPACE:-$PWD}/probe-output"
cp "$APK" "${GITHUB_WORKSPACE:-$PWD}/probe-output/esde-sdl2-host-probe.apk"
sha256sum "${GITHUB_WORKSPACE:-$PWD}/probe-output/esde-sdl2-host-probe.apk" \
  | tee "${GITHUB_WORKSPACE:-$PWD}/probe-output/sha256.txt"

echo "SDL2 Android host probe APK built. This is not an ES-DE APK."
