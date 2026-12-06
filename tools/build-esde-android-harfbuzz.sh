#!/usr/bin/env bash
set -euo pipefail

TAG="14.2.1"
EXPECTED_COMMIT="56feae4035bdd48f62ba2b8d8c16232d4d89b3a4"
EXPECTED_ARCHIVE_SHA256="a54a5d8e9380a41fbb762ce367bcbf7704792dfca0d93f1bbca86c5a57902e0e"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-harfbuzz"
ARCHIVE="$WORK_DIR/harfbuzz-$TAG.tar.xz"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
PREFIX="$WORK_DIR/prefix"
DEPS_PREFIX="$WORK_DIR/deps"
ARTIFACTS="${RUNNER_TEMP:-/tmp}/esde-harfbuzz-deps"
ABI="arm64-v8a"
API="29"
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$SOURCE_DIR" "$DEPS_PREFIX/include" "$DEPS_PREFIX/lib"

copy_candidate() {
  local root="$1" name="$2" dest="$3" found
  found="$(find "$root" -type f -name "$name" -print -quit)"
  if [[ -z "$found" ]]; then
    echo "Missing dependency candidate: $name in $root" >&2
    exit 1
  fi
  cp "$found" "$dest"
}

copy_candidate "$ARTIFACTS/freetype" "libfreetype.so" "$DEPS_PREFIX/lib/libfreetype.so"
cp -a "$ARTIFACTS/freetype/include/." "$DEPS_PREFIX/include/"
copy_candidate "$ARTIFACTS/icu" "libicuuc.a" "$DEPS_PREFIX/lib/libicuuc.a"
copy_candidate "$ARTIFACTS/icu" "libicudata.a" "$DEPS_PREFIX/lib/libicudata.a"
ICU_INCLUDE="$(find "$ARTIFACTS/icu" -type d -path '*/include' -print -quit)"
if [[ -z "$ICU_INCLUDE" || ! -f "$ICU_INCLUDE/unicode/uvernum.h" ]]; then
  echo "ICU public headers not found in downloaded artifact" >&2
  exit 1
fi
cp -a "$ICU_INCLUDE/." "$DEPS_PREFIX/include/"

# Merge ICU's uc and data archives so the HarfBuzz shared-library link
# resolves all ICU data references from one imported archive.
(
  cd "$DEPS_PREFIX/lib"
  cat > merge-icu.mri <<EOF
create libicuuc-with-data.a
addlib libicuuc.a
addlib libicudata.a
save
end
EOF
  "$TOOLCHAIN/llvm-ar" -M < merge-icu.mri
  "$TOOLCHAIN/llvm-ranlib" libicuuc-with-data.a
)

curl --fail --location --retry 4 --retry-delay 3 \
  "https://github.com/harfbuzz/harfbuzz/releases/download/$TAG/harfbuzz-$TAG.tar.xz" \
  --output "$ARCHIVE"
printf '%s  %s\n' "$EXPECTED_ARCHIVE_SHA256" "$ARCHIVE" | sha256sum --check -
tar -xJf "$ARCHIVE" --strip-components=1 -C "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD 2>/dev/null || true)"
# The release archive does not contain Git metadata; the source tag and archive
# checksum above provide the immutable source pin.

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-$API \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=ON \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DCMAKE_PREFIX_PATH="$DEPS_PREFIX" \
  -DCMAKE_INCLUDE_PATH="$DEPS_PREFIX/include" \
  -DCMAKE_LIBRARY_PATH="$DEPS_PREFIX/lib" \
  -DFREETYPE_INCLUDE_DIRS="$DEPS_PREFIX/include" \
  -DFREETYPE_INCLUDE_DIR_ft2build="$DEPS_PREFIX/include" \
  -DFREETYPE_INCLUDE_DIR_freetype2="$DEPS_PREFIX/include" \
  -DFREETYPE_LIBRARY="$DEPS_PREFIX/lib/libfreetype.so" \
  -DFREETYPE_LIBRARY_RELEASE="$DEPS_PREFIX/lib/libfreetype.so" \
  -DICU_INCLUDE_DIR="$DEPS_PREFIX/include" \
  -DICU_UC_LIBRARY_RELEASE="$DEPS_PREFIX/lib/libicuuc-with-data.a" \
  -DHB_BUILD_UTILS=OFF \
  -DHB_BUILD_SUBSET=OFF \
  -DHB_BUILD_RASTER=OFF \
  -DHB_BUILD_VECTOR=OFF \
  -DHB_BUILD_GPU=OFF \
  -DHB_HAVE_ICU=ON \
  -DHB_HAVE_FREETYPE=ON \
  -DHB_HAVE_GLIB=OFF \
  -DHB_HAVE_GRAPHITE2=OFF \
  -DHB_HAVE_GOBJECT=OFF \
  -DHB_HAVE_CAIRO=OFF

cmake --build "$BUILD_DIR" --target harfbuzz --parallel 2
cmake --build "$BUILD_DIR" --target install --parallel 2

HARBZZ_LIB="$(find "$PREFIX/lib" -type f -name 'libharfbuzz.so*' -print -quit)"
test -n "$HARBZZ_LIB"
OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-harfbuzz"
mkdir -p "$OUT/include"
cp -L "$HARBZZ_LIB" "$OUT/libharfbuzz.so"
cp -a "$PREFIX/include/harfbuzz" "$OUT/include/"
CXX_SHARED="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so"
test -s "$CXX_SHARED"
cp "$CXX_SHARED" "$OUT/libc++_shared.so"
cp "$SOURCE_DIR/COPYING" "$OUT/COPYING"

READELF="$TOOLCHAIN/llvm-readelf"
SYSTEM_LIBS='libc.so libm.so libdl.so liblog.so libandroid.so libEGL.so libGLESv1_CM.so libGLESv2.so libOpenSLES.so libjnigraphics.so libz.so libmediandk.so libvulkan.so libatomic.so libsync.so libaaudio.so'
: > "$OUT/elf-dependencies.txt"
machine="$("$READELF" -h "$OUT/libharfbuzz.so" | awk -F: '/Machine:/{gsub(/^[[:space:]]+/, "", $2); print $2; exit}')"
[[ "$machine" == "AArch64" ]] || { echo "libharfbuzz.so has machine $machine" >&2; exit 1; }
echo "[libharfbuzz.so] AArch64" >> "$OUT/elf-dependencies.txt"
needed="$("$READELF" -d "$OUT/libharfbuzz.so" | sed -n 's/.*Shared library: \[\([^]]*\)\].*/\1/p')"
while IFS= read -r dep; do
  [[ -z "$dep" ]] && continue
  if [[ -f "$OUT/$dep" || -f "$DEPS_PREFIX/lib/$dep" ]]; then
    echo "  dependency candidate: $dep" >> "$OUT/elf-dependencies.txt"
  elif [[ " $SYSTEM_LIBS " == *" $dep "* ]]; then
    echo "  Android system: $dep" >> "$OUT/elf-dependencies.txt"
  else
    echo "libharfbuzz.so -> unresolved $dep" >&2
    exit 1
  fi
done <<< "$needed"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: HarfBuzz
Version: $TAG
Source repository: https://github.com/harfbuzz/harfbuzz
Source tag: $TAG
Source archive SHA-256: $EXPECTED_ARCHIVE_SHA256
Android ABI: $ABI
Android platform: android-$API
NDK: 27.2.12479018
CMake: 3.22.1
Build type: Release shared library
Enabled integrations: FreeType 2.14.3, ICU 78.3
Disabled: GLib, Graphite2, GObject, Cairo, utilities, subset, raster, vector, GPU
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libharfbuzz.so libc++_shared.so | tee sha256.txt
)

echo "Built HarfBuzz $TAG with FreeType and ICU support for Android arm64-v8a. ES-DE itself was not built."
