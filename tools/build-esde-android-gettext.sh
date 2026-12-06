#!/usr/bin/env bash
set -euo pipefail

GETTEXT_URL="https://ftp.gnu.org/gnu/gettext/gettext-1.0.tar.xz"
GETTEXT_SHA256="71132a3fb71e68245b8f2ac4e9e97137d3e5c02f415636eb508ae607bc01add7"
ICONV_URL="https://ftp.gnu.org/pub/gnu/libiconv/libiconv-1.19.tar.gz"
ICONV_SHA256="88dd96a8c0464eca144fc791ae60cd31cd8ee78321e67397e25fc095c4a19aa6"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-gettext"
GETTEXT_ARCHIVE="$WORK_DIR/gettext-1.0.tar.xz"
ICONV_ARCHIVE="$WORK_DIR/libiconv-1.19.tar.gz"
GETTEXT_SOURCE="$WORK_DIR/gettext-1.0"
ICONV_SOURCE="$WORK_DIR/libiconv-1.19"
ICONV_PREFIX="$WORK_DIR/iconv-prefix"
GETTEXT_PREFIX="$WORK_DIR/gettext-prefix"
ABI="arm64-v8a"
API="29"
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

curl --fail --location --retry 4 --retry-delay 3 "$GETTEXT_URL" --output "$GETTEXT_ARCHIVE"
printf '%s  %s\n' "$GETTEXT_SHA256" "$GETTEXT_ARCHIVE" | sha256sum --check -
curl --fail --location --retry 4 --retry-delay 3 "$ICONV_URL" --output "$ICONV_ARCHIVE"
printf '%s  %s\n' "$ICONV_SHA256" "$ICONV_ARCHIVE" | sha256sum --check -

mkdir -p "$GETTEXT_SOURCE" "$ICONV_SOURCE"
tar -xJf "$GETTEXT_ARCHIVE" --strip-components=1 -C "$GETTEXT_SOURCE"
tar -xzf "$ICONV_ARCHIVE" --strip-components=1 -C "$ICONV_SOURCE"

export CC="$TOOLCHAIN/aarch64-linux-android$API-clang"
export CXX="$TOOLCHAIN/aarch64-linux-android$API-clang++"
export AR="$TOOLCHAIN/llvm-ar"
export RANLIB="$TOOLCHAIN/llvm-ranlib"
export STRIP="$TOOLCHAIN/llvm-strip"
export CFLAGS="-O2 -fPIC"
export CXXFLAGS="-O2 -fPIC -std=c++17"

# Build libiconv as a shared dependency of GNU gettext's libintl runtime.
(
  cd "$ICONV_SOURCE"
  ./configure --host=aarch64-linux-android \
    --prefix="$ICONV_PREFIX" \
    --enable-shared --disable-static
  make -j2
  make install
)

# Build only the GNU gettext runtime package; this is the source tree that
# supplies the intl headers expected by ES-DE's Android CMake branch.
(
  cd "$WORK_DIR"
  CPPFLAGS="-I$ICONV_PREFIX/include" \
  LDFLAGS="-L$ICONV_PREFIX/lib" \
  "$GETTEXT_SOURCE/gettext-runtime/configure" \
    --host=aarch64-linux-android \
    --prefix="$GETTEXT_PREFIX" \
    --enable-shared --disable-static \
    --with-libiconv-prefix="$ICONV_PREFIX"
  make -j2
  make install
)

test -s "$GETTEXT_PREFIX/lib/libintl.so"
test -s "$ICONV_PREFIX/lib/libiconv.so"

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-gettext"
mkdir -p "$OUT/include/intl" "$OUT/include/iconv"
cp -L "$GETTEXT_PREFIX/lib/libintl.so" "$OUT/libintl.so"
cp -L "$ICONV_PREFIX/lib/libiconv.so" "$OUT/libiconv.so"
if [[ -f "$ICONV_PREFIX/lib/libcharset.so" ]]; then
  cp -L "$ICONV_PREFIX/lib/libcharset.so" "$OUT/libcharset.so"
fi
cp -a "$GETTEXT_SOURCE/gettext-runtime/intl/." "$OUT/include/intl/"
test -s "$GETTEXT_PREFIX/include/libintl.h"
cp "$GETTEXT_PREFIX/include/libintl.h" "$OUT/include/libintl.h"
cp -a "$ICONV_PREFIX/include/." "$OUT/include/iconv/"
cp "$GETTEXT_SOURCE/COPYING" "$OUT/COPYING-gettext-package"
cp "$ICONV_SOURCE/COPYING.LIB" "$OUT/COPYING-libiconv"
LIBINTL_LICENSE=""
for candidate in \
  "$GETTEXT_SOURCE/gettext-runtime/intl/COPYING.LIB" \
  "$GETTEXT_SOURCE/gettext-runtime/COPYING.LIB" \
  "$GETTEXT_SOURCE/COPYING.LIB"; do
  if [[ -f "$candidate" ]]; then
    cp "$candidate" "$OUT/COPYING-libintl-LGPL"
    LIBINTL_LICENSE="$candidate"
    break
  fi
done
if [[ -z "$LIBINTL_LICENSE" ]]; then
  echo "Could not locate the LGPL license for the libintl runtime." >&2
  exit 1
fi

cat > "$OUT/build-manifest.txt" <<EOF
Dependencies: GNU gettext runtime and GNU libiconv
gettext/libintl version: 1.0
gettext source archive: gettext-1.0.tar.xz
gettext source SHA-256: $GETTEXT_SHA256
libiconv version: 1.19
libiconv source archive: libiconv-1.19.tar.gz
libiconv source SHA-256: $ICONV_SHA256
Android ABI: $ABI
Android platform: android-$API
NDK: 25.2.9519653
Build type: Release shared libraries
Outputs: libintl.so, libiconv.so, optional libcharset.so
Compatibility status: candidate only; not yet linked into ES-DE
EOF

READELF="$TOOLCHAIN/llvm-readelf"
SYSTEM_LIBS='libc.so libm.so libdl.so liblog.so libandroid.so libz.so libatomic.so'
: > "$OUT/elf-dependencies.txt"
for candidate in "$OUT"/*.so; do
  machine="$("$READELF" -h "$candidate" | awk -F: '/Machine:/{gsub(/^[[:space:]]+/, "", $2); print $2; exit}')"
  [[ "$machine" == "AArch64" ]] || { echo "$(basename "$candidate") has machine $machine" >&2; exit 1; }
  name="$(basename "$candidate")"
  echo "[$name] AArch64" >> "$OUT/elf-dependencies.txt"
  needed="$("$READELF" -d "$candidate" | sed -n 's/.*Shared library: \[\([^]]*\)\].*/\1/p')"
  while IFS= read -r dep; do
    [[ -z "$dep" ]] && continue
    if [[ -f "$OUT/$dep" ]]; then
      echo "  bundled: $dep" >> "$OUT/elf-dependencies.txt"
    elif [[ " $SYSTEM_LIBS " == *" $dep "* ]]; then
      echo "  Android system: $dep" >> "$OUT/elf-dependencies.txt"
    else
      echo "$name -> unresolved $dep" >&2
      exit 1
    fi
  done <<< "$needed"
done

(
  cd "$OUT"
  sha256sum *.so | tee sha256.txt
)

echo "Built GNU gettext 1.0/libintl and libiconv 1.19 for Android arm64-v8a. ES-DE itself was not built."
