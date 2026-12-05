#!/usr/bin/env bash
set -euo pipefail

TAG="v4.7.1"
EXPECTED_COMMIT="5fe20d0e9aba49a6a350ed533459d1505203838f"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-libtiff"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
PREFIX="$WORK_DIR/prefix"
ABI="arm64-v8a"
API="29"
SYSROOT="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
ZLIB_LIB="$SYSROOT/usr/lib/aarch64-linux-android/$API/libz.so"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://gitlab.com/libtiff/libtiff.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "libtiff source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi

test -f "$SYSROOT/usr/include/zlib.h"
test -s "$ZLIB_LIB"

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-$API \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DBUILD_SHARED_LIBS=OFF \
  -Dtiff-tools=OFF \
  -Dtiff-tests=OFF \
  -Dtiff-contrib=OFF \
  -Dtiff-docs=OFF \
  -Dtiff-install=ON \
  -Dtiff-jpeg=OFF \
  -Dtiff-zlib=ON \
  -Dtiff-lzma=OFF \
  -Dtiff-webp=OFF \
  -Dtiff-zstd=OFF \
  -Dtiff-jbig=OFF \
  -DZLIB_INCLUDE_DIR="$SYSROOT/usr/include" \
  -DZLIB_LIBRARY="$ZLIB_LIB"

cmake --build "$BUILD_DIR" --target install --parallel 2
test -s "$PREFIX/lib/libtiff.a"

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-libtiff"
mkdir -p "$OUT/include"
cp "$PREFIX/lib/libtiff.a" "$OUT/"
cp -a "$PREFIX/include/." "$OUT/include/"
if [[ -f "$SOURCE_DIR/COPYRIGHT" ]]; then
  cp "$SOURCE_DIR/COPYRIGHT" "$OUT/COPYRIGHT"
elif [[ -f "$SOURCE_DIR/LICENSE" ]]; then
  cp "$SOURCE_DIR/LICENSE" "$OUT/LICENSE"
fi

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: libtiff
Version: 4.7.1
Source repository: https://gitlab.com/libtiff/libtiff
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android platform: android-$API
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release static library
Enabled codec: zlib from Android NDK
Disabled codecs: JPEG, LZMA, WebP, Zstandard, JBIG
Disabled components: tools, tests, contrib, docs
Compatibility status: candidate only; not yet linked into FreeImage
EOF

(
  cd "$OUT"
  sha256sum libtiff.a | tee sha256.txt
)

echo "Built libtiff 4.7.1 for Android arm64-v8a. ES-DE itself was not built."
