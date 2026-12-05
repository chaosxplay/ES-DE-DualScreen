#!/usr/bin/env bash
set -euo pipefail

TAG="n8.1.1"
EXPECTED_COMMIT="239f2c733de417201d7ad3b3b8b0d9b63285b2b1"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-ffmpeg"
SOURCE_DIR="$WORK_DIR/source"
PREFIX="$WORK_DIR/prefix"
ABI="arm64-v8a"
API="29"
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
SYSROOT="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

git clone --depth 1 --branch "$TAG" https://github.com/FFmpeg/FFmpeg.git "$SOURCE_DIR"
ACTUAL_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
if [[ "$ACTUAL_COMMIT" != "$EXPECTED_COMMIT" ]]; then
  echo "FFmpeg source pin mismatch: expected $EXPECTED_COMMIT, got $ACTUAL_COMMIT" >&2
  exit 1
fi

(
  cd "$SOURCE_DIR"
  ./configure \
    --prefix="$PREFIX" \
    --target-os=android \
    --arch=aarch64 \
    --enable-cross-compile \
    --cc="$TOOLCHAIN/aarch64-linux-android$API-clang" \
    --cxx="$TOOLCHAIN/aarch64-linux-android$API-clang++" \
    --ar="$TOOLCHAIN/llvm-ar" \
    --ranlib="$TOOLCHAIN/llvm-ranlib" \
    --strip="$TOOLCHAIN/llvm-strip" \
    --sysroot="$SYSROOT" \
    --extra-cflags="-O2 -fPIC" \
    --extra-cxxflags="-O2 -fPIC" \
    --extra-ldflags="-fPIC" \
    --enable-shared \
    --disable-static \
    --enable-pic \
    --disable-programs \
    --disable-doc \
    --disable-debug \
    --disable-network \
    --disable-avdevice \
    --disable-encoders \
    --disable-muxers \
    --disable-devices \
    --disable-indevs \
    --disable-outdevs \
    --disable-x86asm \
    --disable-autodetect
  make -j2
  make install
)

OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-ffmpeg"
mkdir -p "$OUT/include"
for lib in libavcodec libavfilter libavformat libavutil libswresample libswscale; do
  test -s "$PREFIX/lib/$lib.so"
  cp -L "$PREFIX/lib/$lib.so" "$OUT/$lib.so"
done

# Public FFmpeg headers plus generated configuration headers.
for dir in libavcodec libavfilter libavformat libavutil libswresample libswscale; do
  mkdir -p "$OUT/include/$dir"
  cp -a "$SOURCE_DIR/$dir/." "$OUT/include/$dir/"
done
for header in config.h libavutil/avconfig.h; do
  if [[ -f "$SOURCE_DIR/$header" ]]; then
    mkdir -p "$OUT/include/$(dirname "$header")"
    cp "$SOURCE_DIR/$header" "$OUT/include/$header"
  fi
done
cp "$SOURCE_DIR/COPYING.LGPLv2.1" "$OUT/COPYING.LGPLv2.1"

cat > "$OUT/build-manifest.txt" <<EOF
Dependency: FFmpeg
Version candidate: 8.1.1
Source repository: https://github.com/FFmpeg/FFmpeg
Source tag: $TAG
Source commit: $ACTUAL_COMMIT
Android ABI: $ABI
Android platform: android-$API
NDK: 25.2.9519653
Build type: Release shared libraries
Enabled libraries: libavcodec, libavfilter, libavformat, libavutil, libswresample, libswscale
Disabled: programs, docs, debug, network, avdevice, postproc, encoders, muxers, devices, x86 assembly, autodetect
Compatibility status: version candidate only; ES-DE 3.5.0 Android FFmpeg version not stated in release notes
EOF

READELF="$TOOLCHAIN/llvm-readelf"
SYSTEM_LIBS='libc.so libm.so libdl.so liblog.so libandroid.so libEGL.so libGLESv1_CM.so libGLESv2.so libOpenSLES.so libjnigraphics.so libz.so libmediandk.so libvulkan.so libatomic.so libsync.so libaaudio.so'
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
  sha256sum libavcodec.so libavfilter.so libavformat.so libavutil.so libswresample.so libswscale.so | tee sha256.txt
)

echo "Built FFmpeg 8.1.1 candidate libraries for Android arm64-v8a. ES-DE itself was not built."
