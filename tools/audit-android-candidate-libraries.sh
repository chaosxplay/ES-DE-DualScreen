#!/usr/bin/env bash
set -euo pipefail

ARTIFACT_ROOT="${RUNNER_TEMP:-/tmp}/esde-candidate-artifacts"
OUT="${GITHUB_WORKSPACE:-$PWD}/android-abi-audit"
NDK="$ANDROID_NDK_HOME"
READELF="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-readelf"
AR="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-ar"
ABI="arm64-v8a"

rm -rf "$OUT"
mkdir -p "$OUT"

# Each directory is populated by actions/download-artifact from a successful
# candidate build. The artifacts are temporary CI evidence, not source inputs.
LIB_DIR="$OUT/lib/$ABI"
mkdir -p "$LIB_DIR"

copy_lib() {
  local root="$1"
  local name="$2"
  local found
  found="$(find "$root" -type f -name "$name" -print -quit)"
  if [[ -z "$found" ]]; then
    echo "Missing candidate library: $name in $root" >&2
    exit 1
  fi
  cp "$found" "$LIB_DIR/$name"
}

copy_lib "$ARTIFACT_ROOT/in-tree" "liblunasvg.a"
copy_lib "$ARTIFACT_ROOT/in-tree" "librlottie.a"
copy_lib "$ARTIFACT_ROOT/freeimage" "libfreeimage.so"
copy_lib "$ARTIFACT_ROOT/ffmpeg" "libavcodec.so"
copy_lib "$ARTIFACT_ROOT/ffmpeg" "libavfilter.so"
copy_lib "$ARTIFACT_ROOT/ffmpeg" "libavformat.so"
copy_lib "$ARTIFACT_ROOT/ffmpeg" "libavutil.so"
copy_lib "$ARTIFACT_ROOT/ffmpeg" "libswresample.so"
copy_lib "$ARTIFACT_ROOT/ffmpeg" "libswscale.so"
copy_lib "$ARTIFACT_ROOT/gettext" "libintl.so"
copy_lib "$ARTIFACT_ROOT/gettext" "libiconv.so"
copy_lib "$ARTIFACT_ROOT/gettext" "libcharset.so"
copy_lib "$ARTIFACT_ROOT/poppler" "libpoppler.so"
copy_lib "$ARTIFACT_ROOT/pugixml" "libpugixml.a"
copy_lib "$ARTIFACT_ROOT/freetype" "libfreetype.so"
copy_lib "$ARTIFACT_ROOT/harfbuzz" "libharfbuzz.so"
copy_lib "$ARTIFACT_ROOT/icu" "libicudata.a"
copy_lib "$ARTIFACT_ROOT/icu" "libicui18n.a"
copy_lib "$ARTIFACT_ROOT/icu" "libicuuc.a"
copy_lib "$ARTIFACT_ROOT/openssl-curl-libgit2" "libssl.so"
copy_lib "$ARTIFACT_ROOT/openssl-curl-libgit2" "libcrypto.so"
copy_lib "$ARTIFACT_ROOT/openssl-curl-libgit2" "libcurl.so"
copy_lib "$ARTIFACT_ROOT/openssl-curl-libgit2" "libgit2.so"
copy_lib "$ARTIFACT_ROOT/libjpeg" "libjpeg.so"
copy_lib "$ARTIFACT_ROOT/png-openjpeg" "libpng16.a"
copy_lib "$ARTIFACT_ROOT/png-openjpeg" "libopenjp2.a"
copy_lib "$ARTIFACT_ROOT/libtiff" "libtiff.a"

# Extract the SDL2 host probe's native libraries from its APK.
APK="$(find "$ARTIFACT_ROOT/sdl-host" -type f -name 'esde-sdl2-host-probe.apk' -print -quit)"
if [[ -z "$APK" ]]; then
  echo "SDL2 host probe APK not found." >&2
  exit 1
fi
unzip -p "$APK" "lib/$ABI/libSDL2.so" > "$LIB_DIR/libSDL2.so"
unzip -p "$APK" "lib/$ABI/libmain.so" > "$LIB_DIR/libmain.so"

# libc++_shared is a runtime dependency of some C++ shared libraries and must
# be packaged with the final application if any candidate requires it.
CXX_SHARED="$NDK/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so"
if [[ -s "$CXX_SHARED" ]]; then
  cp "$CXX_SHARED" "$LIB_DIR/libc++_shared.so"
fi

SYSTEM_LIBS='libc.so libm.so libdl.so liblog.so libandroid.so libEGL.so libGLESv1_CM.so libGLESv2.so libOpenSLES.so libjnigraphics.so libz.so libmediandk.so libvulkan.so libatomic.so libsync.so libaaudio.so'

: > "$OUT/shared-library-report.txt"
: > "$OUT/static-library-report.txt"
: > "$OUT/missing-dependencies.txt"

for file in "$LIB_DIR"/*.so; do
  name="$(basename "$file")"
  machine="$("$READELF" -h "$file" | awk -F: '/Machine:/{gsub(/^[[:space:]]+/, "", $2); print $2; exit}')"
  if [[ "$machine" != "AArch64" ]]; then
    echo "$name has unexpected machine: $machine" >&2
    exit 1
  fi
  echo "[$name] AArch64" >> "$OUT/shared-library-report.txt"

  needed="$("$READELF" -d "$file" | sed -n 's/.*Shared library: \[\([^]]*\)\].*/\1/p')"
  while IFS= read -r dep; do
    [[ -z "$dep" ]] && continue
    if [[ -f "$LIB_DIR/$dep" ]]; then
      echo "  OK bundled: $dep" >> "$OUT/shared-library-report.txt"
    elif [[ " $SYSTEM_LIBS " == *" $dep "* ]]; then
      echo "  OK Android system: $dep" >> "$OUT/shared-library-report.txt"
    else
      echo "$name -> $dep" >> "$OUT/missing-dependencies.txt"
    fi
  done <<< "$needed"
done

for file in "$LIB_DIR"/*.a; do
  name="$(basename "$file")"
  members="$("$AR" t "$file" | wc -l)"
  machines="$("$READELF" -h "$file" | awk -F: '/Machine:/{gsub(/^[[:space:]]+/, "", $2); print $2}' | sort -u)"
  if [[ "$machines" != "AArch64" ]]; then
    echo "$name has unexpected archive object machine(s): $machines" >&2
    exit 1
  fi
  echo "[$name] AArch64 objects=$members" >> "$OUT/static-library-report.txt"
done

if [[ -s "$OUT/missing-dependencies.txt" ]]; then
  echo "Unresolved shared-library dependencies detected:" >&2
  cat "$OUT/missing-dependencies.txt" >&2
  exit 1
fi

(
  cd "$LIB_DIR"
  sha256sum *.so *.a > "$OUT/library-sha256.txt"
)

cat > "$OUT/audit-summary.txt" <<EOF
ABI: $ABI
NDK: 27.2.12479018 (audit toolchain; some candidate libraries were built with r25)
Android API baseline: 29
Shared libraries inspected: $(find "$LIB_DIR" -maxdepth 1 -type f -name '*.so' | wc -l)
Static libraries inspected: $(find "$LIB_DIR" -maxdepth 1 -type f -name '*.a' | wc -l)
Result: all inspected ELF objects are AArch64 and all shared-library DT_NEEDED entries resolve either to a bundled candidate library or an Android system library.
Scope limitation: this is an ABI/dependency audit, not an ES-DE link or runtime test.
EOF

echo "Android candidate ABI/dependency audit passed."
