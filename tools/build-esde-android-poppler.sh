#!/usr/bin/env bash
set -euo pipefail

POPPLER_URL="https://poppler.freedesktop.org/poppler-26.06.0.tar.xz"
POPPLER_SHA256="4cb4e5a3dc8cb5eec751c8a23c8ba19f61f96dedc0cd07d2aee6b0c8e2cf6ba4"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-poppler"
ARCHIVE="$WORK_DIR/poppler-26.06.0.tar.xz"
SOURCE_DIR="$WORK_DIR/source"
BUILD_DIR="$WORK_DIR/build"
PREFIX="$WORK_DIR/prefix"
DEPS_PREFIX="$WORK_DIR/deps"
ARTIFACTS="${RUNNER_TEMP:-/tmp}/esde-poppler-deps"
ABI="arm64-v8a"
API="29"
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
SYSROOT="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$SOURCE_DIR" "$DEPS_PREFIX/include" "$DEPS_PREFIX/lib" "$DEPS_PREFIX/lib/pkgconfig"

# Populate a single target prefix from the separately built, pinned candidates.
copy_candidate() {
  local root="$1"
  local name="$2"
  local dest="$3"
  local found
  found="$(find "$root" -type f -name "$name" -print -quit)"
  if [[ -z "$found" ]]; then
    echo "Missing dependency candidate: $name in $root" >&2
    exit 1
  fi
  cp "$found" "$dest"
}

copy_candidate "$ARTIFACTS/freetype" "libfreetype.so" "$DEPS_PREFIX/lib/libfreetype.so"
copy_candidate "$ARTIFACTS/libjpeg" "libjpeg.so" "$DEPS_PREFIX/lib/libjpeg.so"
copy_candidate "$ARTIFACTS/png-openjpeg" "libpng16.a" "$DEPS_PREFIX/lib/libpng16.a"
copy_candidate "$ARTIFACTS/png-openjpeg" "libopenjp2.a" "$DEPS_PREFIX/lib/libopenjp2.a"
copy_candidate "$ARTIFACTS/libtiff" "libtiff.a" "$DEPS_PREFIX/lib/libtiff.a"

cp -a "$ARTIFACTS/freetype/include/." "$DEPS_PREFIX/include/"
cp -a "$ARTIFACTS/libjpeg/include/." "$DEPS_PREFIX/include/"
cp -a "$ARTIFACTS/png-openjpeg/include/libpng/." "$DEPS_PREFIX/include/"
cp -a "$ARTIFACTS/png-openjpeg/include/openjpeg/." "$DEPS_PREFIX/include/"
cp -a "$ARTIFACTS/libtiff/include/." "$DEPS_PREFIX/include/"

# Poppler's FindOpenJPEG module uses pkg-config; provide a target .pc file.
cat > "$DEPS_PREFIX/lib/pkgconfig/libopenjp2.pc" <<EOF
prefix=$DEPS_PREFIX
exec_prefix=\${prefix}
libdir=\${prefix}/lib
includedir=\${prefix}/include/openjpeg-2.5
Name: libopenjp2
Description: JPEG 2000 codec
Version: 2.5.4
Libs: -L\${libdir} -lopenjp2
Cflags: -I\${includedir}
EOF

# The OpenJPEG build artifact intentionally contains only its library and
# headers. Recreate the small upstream CMake package config for consumers.
mkdir -p "$DEPS_PREFIX/lib/cmake/openjpeg"
cat > "$DEPS_PREFIX/lib/cmake/openjpeg/OpenJPEGConfig.cmake" <<EOF
set(OPENJPEG_FOUND TRUE)
set(OpenJPEG_FOUND TRUE)
set(OPENJPEG_MAJOR_VERSION 2)
set(OPENJPEG_MINOR_VERSION 5)
set(OPENJPEG_BUILD_VERSION 4)
set(OPENJPEG_VERSION 2.5.4)
set(OpenJPEG_VERSION 2.5.4)
set(OPENJPEG_INCLUDE_DIRS "$DEPS_PREFIX/include/openjpeg-2.5")
set(OPENJPEG_LIBRARIES openjp2)
if(NOT TARGET openjp2)
  add_library(openjp2 STATIC IMPORTED)
  set_target_properties(openjp2 PROPERTIES
    IMPORTED_LOCATION "$DEPS_PREFIX/lib/libopenjp2.a"
    INTERFACE_INCLUDE_DIRECTORIES "$DEPS_PREFIX/include/openjpeg-2.5")
endif()
if(NOT TARGET OpenJPEG::openjp2)
  add_library(OpenJPEG::openjp2 ALIAS openjp2)
endif()
EOF
cp "$DEPS_PREFIX/lib/cmake/openjpeg/OpenJPEGConfig.cmake" "$DEPS_PREFIX/lib/cmake/openjpeg/openjpeg-config.cmake"
cp "$DEPS_PREFIX/lib/cmake/openjpeg/OpenJPEGConfig.cmake" "$DEPS_PREFIX/lib/cmake/openjpeg/OPENJPEGConfig.cmake"

curl --fail --location --retry 4 --retry-delay 3 "$POPPLER_URL" --output "$ARCHIVE"
printf '%s  %s\n' "$POPPLER_SHA256" "$ARCHIVE" | sha256sum --check -
tar -xJf "$ARCHIVE" --strip-components=1 -C "$SOURCE_DIR"


export PKG_CONFIG_PATH="$DEPS_PREFIX/lib/pkgconfig"
export PKG_CONFIG_LIBDIR="$DEPS_PREFIX/lib/pkgconfig"
export PKG_CONFIG_ALLOW_CROSS=1

cmake -S "$SOURCE_DIR" -B "$BUILD_DIR" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-$API \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_PREFIX_PATH="$DEPS_PREFIX" \
  -DCMAKE_INCLUDE_PATH="$DEPS_PREFIX/include" \
  -DCMAKE_LIBRARY_PATH="$DEPS_PREFIX/lib" \
  -DFREETYPE_INCLUDE_DIRS="$DEPS_PREFIX/include" \
  -DFREETYPE_INCLUDE_DIR_ft2build="$DEPS_PREFIX/include" \
  -DFREETYPE_INCLUDE_DIR_freetype2="$DEPS_PREFIX/include" \
  -DFREETYPE_LIBRARY="$DEPS_PREFIX/lib/libfreetype.so" \
  -DFREETYPE_LIBRARY_RELEASE="$DEPS_PREFIX/lib/libfreetype.so" \
  -DJPEG_INCLUDE_DIR="$DEPS_PREFIX/include" \
  -DJPEG_LIBRARY="$DEPS_PREFIX/lib/libjpeg.so" \
  -DJPEG_LIBRARY_RELEASE="$DEPS_PREFIX/lib/libjpeg.so" \
  -DPNG_PNG_INCLUDE_DIR="$DEPS_PREFIX/include" \
  -DPNG_INCLUDE_DIR="$DEPS_PREFIX/include" \
  -DPNG_LIBRARY="$DEPS_PREFIX/lib/libpng16.a" \
  -DPNG_LIBRARY_RELEASE="$DEPS_PREFIX/lib/libpng16.a" \
  -DTIFF_INCLUDE_DIR="$DEPS_PREFIX/include" \
  -DTIFF_LIBRARY="$DEPS_PREFIX/lib/libtiff.a" \
  -DOPENJPEG_INCLUDE_DIRS="$DEPS_PREFIX/include/openjpeg-2.5" \
  -DOpenJPEG_DIR="$DEPS_PREFIX/lib/cmake/openjpeg" \
  -DOPENJPEG_LIBRARIES="$DEPS_PREFIX/lib/libopenjp2.a" \
  -DFONT_CONFIGURATION=android \
  -DENABLE_UTILS=OFF \
  -DENABLE_CPP=ON \
  -DENABLE_GLIB=OFF \
  -DENABLE_GTK_DOC=OFF \
  -DENABLE_QT5=OFF \
  -DENABLE_QT6=OFF \
  -DENABLE_BOOST=OFF \
  -DENABLE_LIBOPENJPEG=openjpeg2 \
  -DENABLE_LIBJPEG=ON \
  -DENABLE_LCMS=OFF \
  -DENABLE_LIBCURL=OFF \
  -DENABLE_LIBTIFF=ON \
  -DENABLE_NSS3=OFF \
  -DENABLE_GPGME=OFF \
  -DENABLE_ZLIB_UNCOMPRESS=ON \
  -DENABLE_UNSTABLE_API_ABI_HEADERS=ON \
  -DBUILD_GTK_TESTS=OFF \
  -DBUILD_QT5_TESTS=OFF \
  -DBUILD_QT6_TESTS=OFF \
  -DBUILD_CPP_TESTS=OFF \
  -DBUILD_MANUAL_TESTS=OFF \
  -DRUN_GPERF_IF_PRESENT=OFF

cmake --build "$BUILD_DIR" --target poppler poppler-cpp --parallel 2
cmake --build "$BUILD_DIR" --target install --parallel 2

POPPLER_LIB="$(find "$PREFIX/lib" -type f -name 'libpoppler.so*' -print -quit)"
POPPLER_CPP_LIB="$(find "$PREFIX/lib" -type f -name 'libpoppler-cpp.so*' -print -quit)"
test -n "$POPPLER_LIB"
test -n "$POPPLER_CPP_LIB"

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-poppler"
mkdir -p "$OUT/include"
cp -L "$POPPLER_LIB" "$OUT/libpoppler.so"
cp -L "$POPPLER_CPP_LIB" "$OUT/libpoppler-cpp.so"
mkdir -p "$OUT/cpp" "$OUT/build-cpp"
cp -a "$SOURCE_DIR/cpp/." "$OUT/cpp/"
if [[ -d "$PREFIX/include/poppler/cpp" ]]; then
  cp -a "$PREFIX/include/poppler/cpp/." "$OUT/build-cpp/"
fi
if [[ -d "$PREFIX/include/poppler" ]]; then
  mkdir -p "$OUT/build-cpp/poppler"
  cp -a "$PREFIX/include/poppler/." "$OUT/build-cpp/poppler/"
fi
if [[ -d "$BUILD_DIR/cpp" ]]; then
  find "$BUILD_DIR/cpp" -type f \( -name "*.h" -o -name "*.hpp" \) -print0 | while IFS= read -r -d "" header; do
    relative="${header#"$BUILD_DIR/cpp/"}"
    mkdir -p "$OUT/build-cpp/$(dirname "$relative")"
    cp "$header" "$OUT/build-cpp/$relative"
  done
fi
CXX_SHARED="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so"
test -s "$CXX_SHARED"
cp "$CXX_SHARED" "$OUT/libc++_shared.so"
if [[ -d "$PREFIX/include/poppler" ]]; then
  cp -a "$PREFIX/include/poppler" "$OUT/include/"
fi
if [[ -f "$BUILD_DIR/poppler/poppler-config.h" ]]; then
  mkdir -p "$OUT/include/poppler"
  cp "$BUILD_DIR/poppler/poppler-config.h" "$OUT/include/poppler/"
fi
cp "$SOURCE_DIR/COPYING" "$OUT/COPYING"

READELF="$TOOLCHAIN/llvm-readelf"
SYSTEM_LIBS='libc.so libm.so libdl.so liblog.so libandroid.so libEGL.so libGLESv1_CM.so libGLESv2.so libOpenSLES.so libjnigraphics.so libz.so libmediandk.so libvulkan.so libatomic.so libsync.so libaaudio.so'
: > "$OUT/elf-dependencies.txt"
machine="$("$READELF" -h "$OUT/libpoppler.so" | awk -F: '/Machine:/{gsub(/^[[:space:]]+/, "", $2); print $2; exit}')"
[[ "$machine" == "AArch64" ]] || { echo "libpoppler.so has machine $machine" >&2; exit 1; }
echo "[libpoppler.so] AArch64" >> "$OUT/elf-dependencies.txt"
needed="$("$READELF" -d "$OUT/libpoppler.so" | sed -n 's/.*Shared library: \[\([^]]*\)\].*/\1/p')"
while IFS= read -r dep; do
  [[ -z "$dep" ]] && continue
  if [[ -f "$OUT/$dep" || -f "$DEPS_PREFIX/lib/$dep" ]]; then
    echo "  dependency candidate: $dep" >> "$OUT/elf-dependencies.txt"
  elif [[ " $SYSTEM_LIBS " == *" $dep "* ]]; then
    echo "  Android system: $dep" >> "$OUT/elf-dependencies.txt"
  else
    echo "libpoppler.so -> unresolved $dep" >&2
    exit 1
  fi
done <<< "$needed"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: Poppler
Version: 26.06.0 (two std::ranges::sort calls patched to iterator-based std::sort for NDK r25 libc++ compatibility)
Source archive: poppler-26.06.0.tar.xz
Source archive SHA-256: $POPPLER_SHA256
Android ABI: $ABI
Android platform: android-$API
NDK: 27.2.12479018
CMake: 3.28.1
Build type: Release shared library
Font backend: Android
Enabled codecs: JPEG, OpenJPEG 2.5.4, TIFF 4.7.1, PNG 1.6.58, FreeType 2.14.3, zlib
Enabled: C++ wrapper (required by ES-DE es-pdf-convert), JPEG, OpenJPEG 2.5.4, TIFF 4.7.1, PNG 1.6.58, FreeType 2.14.3, zlib; disabled: utilities, GLib, Qt, Boost, LCMS, curl, NSS, GPGME
License: GPL-2.0-or-later; include source and license when redistributing
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libpoppler.so libpoppler-cpp.so libc++_shared.so | tee sha256.txt
)

echo "Built Poppler 26.06.0 candidate for Android arm64-v8a. ES-DE itself was not built."
