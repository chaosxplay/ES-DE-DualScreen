#!/usr/bin/env bash
set -euo pipefail

PNG_TAG="v1.6.58"
PNG_EXPECTED_COMMIT="3061454d980de7d53608f594194cfac722721d2a"
OPENJPEG_TAG="v2.5.4"
OPENJPEG_EXPECTED_COMMIT="6c4a29b00211eb0430fa0e5e890f1ce5c80f409f"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-png-openjpeg"
PNG_SOURCE="$WORK_DIR/libpng"
PNG_BUILD="$WORK_DIR/libpng-build"
PNG_PREFIX="$WORK_DIR/libpng-prefix"
OPENJPEG_SOURCE="$WORK_DIR/openjpeg"
OPENJPEG_BUILD="$WORK_DIR/openjpeg-build"
OPENJPEG_PREFIX="$WORK_DIR/openjpeg-prefix"
ABI="arm64-v8a"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$PNG_TAG" https://github.com/pnggroup/libpng.git "$PNG_SOURCE"
PNG_COMMIT="$(git -C "$PNG_SOURCE" rev-parse HEAD)"
if [[ "$PNG_COMMIT" != "$PNG_EXPECTED_COMMIT" ]]; then
  echo "libpng source pin mismatch: expected $PNG_EXPECTED_COMMIT, got $PNG_COMMIT" >&2
  exit 1
fi
cmake -S "$PNG_SOURCE" -B "$PNG_BUILD" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PNG_PREFIX" \
  -DPNG_SHARED=OFF \
  -DPNG_STATIC=ON \
  -DPNG_TESTS=OFF \
  -DPNG_TOOLS=OFF \
  -DPNG_EXECUTABLES=OFF
cmake --build "$PNG_BUILD" --target install --parallel 2
test -s "$PNG_PREFIX/lib/libpng16.a"

git clone --depth 1 --branch "$OPENJPEG_TAG" https://github.com/uclouvain/openjpeg.git "$OPENJPEG_SOURCE"
OPENJPEG_COMMIT="$(git -C "$OPENJPEG_SOURCE" rev-parse HEAD)"
if [[ "$OPENJPEG_COMMIT" != "$OPENJPEG_EXPECTED_COMMIT" ]]; then
  echo "OpenJPEG source pin mismatch: expected $OPENJPEG_EXPECTED_COMMIT, got $OPENJPEG_COMMIT" >&2
  exit 1
fi
cmake -S "$OPENJPEG_SOURCE" -B "$OPENJPEG_BUILD" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-29 \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$OPENJPEG_PREFIX" \
  -DBUILD_SHARED_LIBS=OFF \
  -DBUILD_STATIC_LIBS=ON \
  -DBUILD_CODEC=OFF \
  -DBUILD_JPIP=OFF \
  -DBUILD_VIEWER=OFF \
  -DBUILD_JAVA=OFF \
  -DBUILD_DOC=OFF \
  -DBUILD_TESTING=OFF
cmake --build "$OPENJPEG_BUILD" --target install --parallel 2
test -s "$OPENJPEG_PREFIX/lib/libopenjp2.a"

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-png-openjpeg"
mkdir -p "$OUT/include/libpng" "$OUT/include/openjpeg"
cp "$PNG_PREFIX/lib/libpng16.a" "$OUT/"
cp "$OPENJPEG_PREFIX/lib/libopenjp2.a" "$OUT/"
cp -a "$PNG_PREFIX/include/." "$OUT/include/libpng/"
cp -a "$OPENJPEG_PREFIX/include/." "$OUT/include/openjpeg/"
cp "$PNG_SOURCE/LICENSE" "$OUT/LICENSE-libpng"
cp "$OPENJPEG_SOURCE/LICENSE" "$OUT/LICENSE-openjpeg"

cat > "$OUT/build-manifest.txt" <<EOF
Dependencies: libpng and OpenJPEG
libpng version: 1.6.58
libpng source tag: $PNG_TAG
libpng source commit: $PNG_COMMIT
OpenJPEG version: 2.5.4
OpenJPEG source tag: $OPENJPEG_TAG
OpenJPEG source commit: $OPENJPEG_COMMIT
Android ABI: $ABI
Android platform: android-29
NDK: 25.2.9519653
CMake: 3.22.1
Build type: Release static libraries
libpng: tests, tools, executables disabled; NDK zlib used
OpenJPEG: codec tools, JPIP, viewer, Java, docs, tests disabled
Compatibility status: candidates only; not yet linked into FreeImage or Poppler
EOF

(
  cd "$OUT"
  sha256sum libpng16.a libopenjp2.a | tee sha256.txt
)

echo "Built libpng 1.6.58 and OpenJPEG 2.5.4 for Android arm64-v8a. ES-DE itself was not built."
