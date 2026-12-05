#!/usr/bin/env bash
set -euo pipefail

TAG="3.19.29"
EXPECTED_COMMIT="b9475264c1e4a61a8eadfad70515864e5f39da16"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-freeimage"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
PREFIX="$WORK_DIR/prefix"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/danoli3/FreeImage.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "FreeImage source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_STANDARD=17 \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DBUILD_SHARED_LIBS=OFF \
  -DFREEIMAGE_STATIC=OFF \
  -DFREEIMAGE_LINUX_PACKAGE_LAYOUT=OFF \
  -DFREEIMAGE_OPENJPH_SIMD=OFF \
  -DBUILD_ZLIB=ON \
  -DBUILD_LIBPNG=ON \
  -DBUILD_LIBTIFF=ON \
  -DBUILD_LIBJPEG=ON \
  -DBUILD_LIBOPENJPEG=ON \
  -DBUILD_WEBP=OFF \
  -DBUILD_LIBRAWLITE=OFF \
  -DBUILD_OPENEXR=OFF \
  -DBUILD_JXR=OFF \
  -DBUILD_TESTS=OFF

cmake --build "$BUILD_DIR" --target FreeImage --parallel 2

FREEIMAGE_LIB="$(find "$BUILD_DIR" -type f -name 'libFreeImage.so' -print -quit)"
if [[ -z "$FREEIMAGE_LIB" ]]; then
  FREEIMAGE_LIB="$(find "$BUILD_DIR" -type f -name 'libFreeImage.so.*' -print -quit)"
fi
test -n "$FREEIMAGE_LIB"

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-freeimage"
mkdir -p "$OUT/include"
cp -L "$FREEIMAGE_LIB" "$OUT/libfreeimage.so"
cp "$SOURCE_DIR/Source/FreeImage.h" "$OUT/include/"
cp "$SOURCE_DIR/license-fi.txt" "$OUT/license-fi.txt"
cp "$SOURCE_DIR/license-gplv2.txt" "$OUT/license-gplv2.txt"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: FreeImage maintained fork
Version: 3.19.29
Source repository: https://github.com/danoli3/FreeImage
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android platform: android-29
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release shared library
Build shared libraries: OFF for bundled sub-dependencies
FreeImage library: shared
Enabled bundled codecs: zlib, libpng, libtiff, libjpeg, OpenJPEG
Disabled codecs/components: WebP, LibRawLite, OpenEXR, JPEG-XR, tests, OpenJPH x86 SIMD
License selected for integration review: FreeImage Public License 1.0 (license-fi.txt); GPLv2 alternative also included
Compatibility status: alternate candidate only; not the verified ES-DE 3.5.0 Android FreeImage version
EOF

(
  cd "$OUT"
  sha256sum libfreeimage.so | tee sha256.txt
)

echo "Built FreeImage 3.19.29 for Android arm64-v8a. ES-DE itself was not built."
