#!/usr/bin/env bash
set -euo pipefail

TAG="VER-2-14-3"
EXPECTED_COMMIT="0a0221a1347e2f1e07c395263540026e9a0aa7c7"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-freetype"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/freetype/freetype.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "FreeType source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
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
  -DFT_DISABLE_ZLIB=ON \
  -DFT_DISABLE_BZIP2=ON \
  -DFT_DISABLE_PNG=ON \
  -DFT_DISABLE_HARFBUZZ=ON \
  -DFT_DISABLE_BROTLI=ON \
  -DSKIP_INSTALL_HEADERS=OFF \
  -DSKIP_INSTALL_LIBRARIES=OFF

cmake --build "$BUILD_DIR" --target freetype --parallel 2

test -s "$BUILD_DIR/libfreetype.so"
OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-freetype"
mkdir -p "$OUT/include"
cp -L "$BUILD_DIR/libfreetype.so" "$OUT/libfreetype.so"
cp -a "$SOURCE_DIR/include/." "$OUT/include/"
mkdir -p "$OUT/include/freetype/config"
cp "$BUILD_DIR/include/freetype/config/ftconfig.h" "$OUT/include/freetype/config/"
cp "$BUILD_DIR/include/freetype/config/ftoption.h" "$OUT/include/freetype/config/"
cp "$SOURCE_DIR/LICENSE.TXT" "$OUT/LICENSE.TXT"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: FreeType
Version: 2.14.3
Source repository: https://github.com/freetype/freetype
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android platform: android-29
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release shared library
Disabled optional dependencies: zlib, bzip2, libpng, HarfBuzz, Brotli
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libfreetype.so | tee sha256.txt
)

echo "Built FreeType 2.14.3 for Android arm64-v8a. ES-DE itself was not built."
