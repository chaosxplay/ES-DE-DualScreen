#!/usr/bin/env bash
set -euo pipefail

TAG="release-78.3"
EXPECTED_COMMIT="21d1eb0f306e1141c10931e914dfc038c06121da"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-icu"
SOURCE_DIR="$WORK_DIR/source"
HOST_BUILD="$WORK_DIR/host-build"
TARGET_BUILD="$WORK_DIR/target-build"
PREFIX="$WORK_DIR/prefix"
ABI="arm64-v8a"
API="29"
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/unicode-org/icu.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "ICU source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi

# Build native ICU host tools first; cross-compilation uses these tools to generate ICU data.
mkdir -p "$HOST_BUILD"
(
  cd "$HOST_BUILD"
  "$SOURCE_DIR/icu4c/source/runConfigureICU" Linux \
    --prefix="$WORK_DIR/host-prefix" \
    --with-data-packaging=static \
    --enable-static --disable-shared \
    --disable-tests --disable-samples --disable-strict
  make -j2
)

# Cross-compile the target libraries using the native host tools.
mkdir -p "$TARGET_BUILD"
export CC="$TOOLCHAIN/aarch64-linux-android$API-clang"
export CXX="$TOOLCHAIN/aarch64-linux-android$API-clang++"
export AR="$TOOLCHAIN/llvm-ar"
export RANLIB="$TOOLCHAIN/llvm-ranlib"
export STRIP="$TOOLCHAIN/llvm-strip"
export AS="$CC"
export CFLAGS="-O2 -fPIC"
export CXXFLAGS="-O2 -fPIC -std=c++17"
export CPPFLAGS="-DANDROID -D__ANDROID_API__=$API"
(
  cd "$TARGET_BUILD"
  "$SOURCE_DIR/icu4c/source/configure" \
    --host=aarch64-linux-android \
    --prefix="$PREFIX" \
    --with-cross-build="$HOST_BUILD" \
    --with-data-packaging=static \
    --enable-static --disable-shared \
    --disable-tests --disable-samples --disable-strict
  make -j2
  make install
)

for lib in libicudata.a libicui18n.a libicuuc.a; do
  test -s "$PREFIX/lib/$lib"
done

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-icu"
mkdir -p "$OUT/include"
cp "$PREFIX/lib/libicudata.a" "$PREFIX/lib/libicui18n.a" "$PREFIX/lib/libicuuc.a" "$OUT/"
cp -a "$PREFIX/include/." "$OUT/include/"
cp "$SOURCE_DIR/icu4c/LICENSE" "$OUT/LICENSE"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: ICU4C
Version: 78.3
Source repository: https://github.com/unicode-org/icu
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android API: $API
NDK: 27.2.12479018
Host tools: native Linux ICU 78.3
Build type: Release static libraries
Data packaging: static
Libraries: libicudata.a, libicui18n.a, libicuuc.a
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libicudata.a libicui18n.a libicuuc.a | tee sha256.txt
)

echo "Built ICU 78.3 static libraries for Android arm64-v8a. ES-DE itself was not built."
