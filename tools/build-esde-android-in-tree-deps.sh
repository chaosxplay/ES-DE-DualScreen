#!/usr/bin/env bash
set -euo pipefail

ESDE_TAG="v3.5.0"
ESDE_SHA256="9dcff4fc296936000b1e05c6dfc353a24db2a5a5ad78a8c851541f1df5741bdd"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-in-tree-deps"
ARCHIVE="$WORK_DIR/esde-source.zip"
SOURCE_DIR="$WORK_DIR/source"
PROBE_DIR="$WORK_DIR/probe"
BUILD_DIR="$WORK_DIR/build"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$SOURCE_DIR" "$PROBE_DIR"

URL="https://gitlab.com/es-de/emulationstation-de/-/archive/$ESDE_TAG/emulationstation-de-$ESDE_TAG.zip"
curl --fail --location --retry 4 --retry-delay 3 "$URL" --output "$ARCHIVE"
printf '%s  %s\n' "$ESDE_SHA256" "$ARCHIVE" | sha256sum --check -

unzip -q "$ARCHIVE" -d "$SOURCE_DIR"
ESDE_ROOT="$SOURCE_DIR/emulationstation-de-$ESDE_TAG"
test -f "$ESDE_ROOT/external/CMakeLists.txt"

cat > "$PROBE_DIR/CMakeLists.txt" <<EOF
cmake_minimum_required(VERSION 3.15)
project(ESDEAndroidInTreeDependencies LANGUAGES C CXX ASM)
add_subdirectory("$ESDE_ROOT/external" external)
EOF

cmake -S "$PROBE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=OFF \
  -DLOTTIE_THREAD=OFF \
  -DLOTTIE_MODULE=OFF \
  -DLOTTIE_TEST=OFF \
  -DLUNASVG_BUILD_EXAMPLES=OFF \
  -DPLUTOVG_BUILD_EXAMPLES=OFF

cmake --build "$BUILD_DIR" --target lunasvg rlottie --parallel 2

LIB_DIR="$PROBE_DIR/android_$ABI"
test -s "$LIB_DIR/liblunasvg.a"
test -s "$LIB_DIR/librlottie.a"

mkdir -p "${GITHUB_WORKSPACE:-$PWD}/dependency-output"
cp "$LIB_DIR/liblunasvg.a" "$LIB_DIR/librlottie.a" "${GITHUB_WORKSPACE:-$PWD}/dependency-output/"

cat > "${GITHUB_WORKSPACE:-$PWD}/dependency-output/build-manifest.txt" <<EOF
ES-DE tag: $ESDE_TAG
ES-DE archive SHA-256: $ESDE_SHA256
Android ABI: $ABI
Android platform: android-29
CMake build type: Release
NDK: 25.2.9519653
LunaSVG source version: 3.5.0
rlottie source version: 0.2
Build mode: static libraries
LOTTIE_THREAD: OFF
LOTTIE_MODULE: OFF
EOF

(
  cd "${GITHUB_WORKSPACE:-$PWD}/dependency-output"
  sha256sum liblunasvg.a librlottie.a | tee sha256.txt
)

echo "Built ES-DE's in-tree Android static dependencies. ES-DE itself was not built."
