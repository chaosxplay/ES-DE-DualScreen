#!/usr/bin/env bash
set -euo pipefail

TAG="v1.15"
EXPECTED_COMMIT="ee86beb30e4973f5feffe3ce63bfa4fbadf72f38"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-pugixml"
SOURCE_DIR="$WORK_DIR/source"
PROBE_DIR="$WORK_DIR/probe"
BUILD_DIR="$WORK_DIR/build"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/zeux/pugixml.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "pugixml source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi
grep -q 'PUGIXML_VERSION 1150' "$SOURCE_DIR/src/pugixml.hpp"

mkdir -p "$PROBE_DIR"
cat > "$PROBE_DIR/CMakeLists.txt" <<EOF
cmake_minimum_required(VERSION 3.15)
project(ESDEPugixmlAndroid LANGUAGES CXX)
add_subdirectory("$SOURCE_DIR" pugixml)
set_target_properties(pugixml-static PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "${PROBE_DIR}/android_$ABI")
EOF

cmake -S "$PROBE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=OFF \
  -DPUGIXML_BUILD_TESTS=OFF \
  -DPUGIXML_INSTALL=OFF

cmake --build "$BUILD_DIR" --target pugixml-static --parallel 2

LIB="$PROBE_DIR/android_$ABI/libpugixml.a"
test -s "$LIB"

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-pugixml"
mkdir -p "$OUT/include"
cp "$LIB" "$OUT/libpugixml.a"
cp "$SOURCE_DIR/src/pugixml.hpp" "$SOURCE_DIR/src/pugiconfig.hpp" "$OUT/include/"
cp "$SOURCE_DIR/LICENSE.md" "$OUT/LICENSE.md"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: pugixml
Version: 1.15
Source repository: https://github.com/zeux/pugixml
Source tag: $TAG
Source commit: $EXPECTED_COMMIT
Android ABI: $ABI
Android platform: android-29
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release static library
ES-DE compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libpugixml.a include/pugixml.hpp include/pugiconfig.hpp | tee sha256.txt
)

echo "Built pugixml 1.15 for Android arm64-v8a. ES-DE itself was not built."
