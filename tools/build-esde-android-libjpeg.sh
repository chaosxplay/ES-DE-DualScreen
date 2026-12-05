#!/usr/bin/env bash
set -euo pipefail

TAG="3.1.4.1"
EXPECTED_COMMIT="9217719d3a58633923b096af4c1d50d304768a64"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-libjpeg-turbo"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
PREFIX="$WORK_DIR/prefix"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/libjpeg-turbo/libjpeg-turbo.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "libjpeg-turbo source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DENABLE_SHARED=ON \
  -DENABLE_STATIC=OFF \
  -DWITH_SIMD=OFF \
  -DWITH_TURBOJPEG=OFF \
  -DWITH_TOOLS=OFF \
  -DWITH_TESTS=OFF \
  -DWITH_JAVA=OFF \
  -DWITH_FUZZ=OFF

cmake --build "$BUILD_DIR" --target install --parallel 2

test -s "$PREFIX/lib/libjpeg.so"
OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-libjpeg"
mkdir -p "$OUT/include"
cp -L "$PREFIX/lib/libjpeg.so" "$OUT/libjpeg.so"
cp -a "$PREFIX/include/." "$OUT/include/"
cp "$SOURCE_DIR/LICENSE.md" "$OUT/LICENSE.md"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: libjpeg-turbo
Version: 3.1.4.1
Source repository: https://github.com/libjpeg-turbo/libjpeg-turbo
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android platform: android-29
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release shared library
Options: SIMD, TurboJPEG API, tools, tests, Java, fuzz targets disabled
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libjpeg.so | tee sha256.txt
)

echo "Built libjpeg-turbo 3.1.4.1 for Android arm64-v8a. ES-DE itself was not built."
