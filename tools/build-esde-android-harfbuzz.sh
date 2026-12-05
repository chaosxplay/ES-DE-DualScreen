#!/usr/bin/env bash
set -euo pipefail

TAG="14.2.1"
EXPECTED_COMMIT="56feae4035bdd48f62ba2b8d8c16232d4d89b3a4"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-harfbuzz"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/harfbuzz/harfbuzz.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "HarfBuzz source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=ON \
  -DHB_BUILD_UTILS=OFF \
  -DHB_BUILD_SUBSET=OFF \
  -DHB_BUILD_RASTER=OFF \
  -DHB_BUILD_VECTOR=OFF \
  -DHB_BUILD_GPU=OFF \
  -DHB_HAVE_ICU=OFF \
  -DHB_HAVE_FREETYPE=OFF \
  -DHB_HAVE_GLIB=OFF \
  -DHB_HAVE_GRAPHITE2=OFF \
  -DHB_HAVE_GOBJECT=OFF

cmake --build "$BUILD_DIR" --target harfbuzz --parallel 2

test -s "$BUILD_DIR/libharfbuzz.so"
OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-harfbuzz"
mkdir -p "$OUT/include"
cp -L "$BUILD_DIR/libharfbuzz.so" "$OUT/libharfbuzz.so"
cp -a "$SOURCE_DIR/src/." "$OUT/include/"
if [[ -f "$BUILD_DIR/src/hb-version.h" ]]; then
  cp "$BUILD_DIR/src/hb-version.h" "$OUT/include/"
fi
cp "$SOURCE_DIR/COPYING" "$OUT/COPYING"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: HarfBuzz
Version: 14.2.1
Source repository: https://github.com/harfbuzz/harfbuzz
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android platform: android-29
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release shared library
Disabled integrations: ICU, FreeType, GLib, Graphite2, GObject
Disabled optional components: subset, raster, vector, GPU, utilities
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libharfbuzz.so | tee sha256.txt
)

echo "Built HarfBuzz 14.2.1 for Android arm64-v8a. ES-DE itself was not built."
