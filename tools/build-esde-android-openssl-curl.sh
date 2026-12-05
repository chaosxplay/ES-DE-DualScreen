#!/usr/bin/env bash
set -euo pipefail

OPENSSL_TAG="openssl-4.0.1"
CURL_TAG="curl-8_20_0"
WORK_DIR="${RUNNER_TEMP:-/tmp}/esde-android-openssl-curl"
OPENSSL_SOURCE="$WORK_DIR/openssl"
OPENSSL_PREFIX="$WORK_DIR/openssl-prefix"
CURL_SOURCE="$WORK_DIR/curl"
CURL_BUILD="$WORK_DIR/curl-build"
ABI="arm64-v8a"
API="29"
TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"

export ANDROID_NDK_ROOT="$ANDROID_NDK_HOME"
export PATH="$TOOLCHAIN:$PATH"

git clone --depth 1 --branch "$OPENSSL_TAG" https://github.com/openssl/openssl.git "$OPENSSL_SOURCE"
OPENSSL_COMMIT="$(git -C "$OPENSSL_SOURCE" rev-parse HEAD)"
(
  cd "$OPENSSL_SOURCE"
  perl ./Configure android-arm64 -D__ANDROID_API__="$API" shared no-tests \
    --prefix="$OPENSSL_PREFIX" \
    --openssldir="$OPENSSL_PREFIX/ssl"
  make -j2
  make install_sw
)

test -s "$OPENSSL_PREFIX/lib/libssl.so"
test -s "$OPENSSL_PREFIX/lib/libcrypto.so"

git clone --depth 1 --branch "$CURL_TAG" https://github.com/curl/curl.git "$CURL_SOURCE"
CURL_COMMIT="$(git -C "$CURL_SOURCE" rev-parse HEAD)"

cmake -S "$CURL_SOURCE" -B "$CURL_BUILD" \
  -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ABI" \
  -DANDROID_PLATFORM=android-$API \
  -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=ON \
  -DBUILD_STATIC_LIBS=OFF \
  -DBUILD_CURL_EXE=OFF \
  -DBUILD_TESTING=OFF \
  -DBUILD_EXAMPLES=OFF \
  -DCURL_USE_OPENSSL=ON \
  -DOPENSSL_ROOT_DIR="$OPENSSL_PREFIX" \
  -DOPENSSL_INCLUDE_DIR="$OPENSSL_PREFIX/include" \
  -DOPENSSL_SSL_LIBRARY="$OPENSSL_PREFIX/lib/libssl.so" \
  -DOPENSSL_CRYPTO_LIBRARY="$OPENSSL_PREFIX/lib/libcrypto.so" \
  -DOPENSSL_USE_STATIC_LIBS=OFF \
  -DCURL_USE_LIBPSL=OFF \
  -DCURL_USE_LIBSSH2=OFF \
  -DCURL_USE_LIBSSH=OFF \
  -DCURL_USE_GSSAPI=OFF \
  -DCURL_USE_GSASL=OFF \
  -DCURL_ZLIB=OFF \
  -DCURL_BROTLI=OFF \
  -DCURL_ZSTD=OFF

cmake --build "$CURL_BUILD" --parallel 2

CURL_LIB="$(find "$CURL_BUILD" -type f -name 'libcurl.so' -print -quit)"
test -n "$CURL_LIB"
OUT="${GITHUB_WORKSPACE:-$PWD}/dependency-output-openssl-curl"
mkdir -p "$OUT/include/curl"
cp -L "$OPENSSL_PREFIX/lib/libssl.so" "$OUT/libssl.so"
cp -L "$OPENSSL_PREFIX/lib/libcrypto.so" "$OUT/libcrypto.so"
cp -L "$CURL_LIB" "$OUT/libcurl.so"
cp -a "$CURL_SOURCE/include/curl/." "$OUT/include/curl/"
if [[ -f "$CURL_BUILD/lib/curl_config.h" ]]; then
  cp "$CURL_BUILD/lib/curl_config.h" "$OUT/include/curl/"
fi
if [[ -f "$CURL_BUILD/include/curl/curlbuild.h" ]]; then
  cp "$CURL_BUILD/include/curl/curlbuild.h" "$OUT/include/curl/"
fi
cp "$OPENSSL_SOURCE/LICENSE.txt" "$OUT/LICENSE-OpenSSL.txt"
cp "$CURL_SOURCE/COPYING" "$OUT/COPYING-curl"

cat > "$OUT/build-manifest.txt" <<EOF
Dependencies: OpenSSL and libcurl
OpenSSL version: 4.0.1
OpenSSL tag: $OPENSSL_TAG
OpenSSL source commit: $OPENSSL_COMMIT
curl version: 8.20.0
curl tag: $CURL_TAG
curl source commit: $CURL_COMMIT
Android ABI: $ABI
Android API: $API
NDK: 25.2.9519653
CMake: 3.22.1
OpenSSL build: shared, no tests
curl build: shared, HTTP/HTTPS support, OpenSSL TLS
Disabled curl integrations: libpsl, libssh2, libssh, GSSAPI, GSASL, zlib, Brotli, zstd
Compatibility status: candidate only; not yet linked into ES-DE
EOF

(
  cd "$OUT"
  sha256sum libssl.so libcrypto.so libcurl.so | tee sha256.txt
)

echo "Built OpenSSL 4.0.1 and curl 8.20.0 for Android arm64-v8a. ES-DE itself was not built."
