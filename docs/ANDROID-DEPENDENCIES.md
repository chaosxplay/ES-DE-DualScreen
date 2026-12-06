# ES-DE 3.5.0 Android native dependency inventory

## Evidence and scope

This inventory combines two directly inspected sources:

1. The supplied ES-DE 3.5.0 source archive, especially the Android branches in the root `CMakeLists.txt`, `es-app/CMakeLists.txt`, and `external/CMakeLists.txt`.
2. The official ES-DE 3.5.0 / 3.5.0-65 release notes, which explicitly list several Android dependency versions.

The source archive contains the CMake references and the in-tree LunaSVG/rlottie source, but omits the Android ABI libraries and most Android dependency source directories. A version stated in the release notes is a strong version candidate for the matching release; it is not a substitute for checking the actual binary/source artifact checksum and ABI.

## Direct Android link inputs

The Android branch of the source CMake configuration directly links the following files from `android/libs/${ANDROID_CPU_ARCH}/`:

| Artifact | Release-note version evidence | Status |
|---|---|---|
| `libavcodec.so` | FFmpeg 8.1.1 alternate candidate; Android pin not stated | Built for arm64-v8a; candidate pending ES-DE integration |
| `libavfilter.so` | FFmpeg 8.1.1 alternate candidate; Android pin not stated | Built for arm64-v8a; candidate pending ES-DE integration |
| `libavformat.so` | FFmpeg 8.1.1 alternate candidate; Android pin not stated | Built for arm64-v8a; candidate pending ES-DE integration |
| `libavutil.so` | FFmpeg 8.1.1 alternate candidate; Android pin not stated | Built for arm64-v8a; candidate pending ES-DE integration |
| `libswresample.so` | FFmpeg 8.1.1 alternate candidate; Android pin not stated | Built for arm64-v8a; candidate pending ES-DE integration |
| `libswscale.so` | FFmpeg 8.1.1 alternate candidate; Android pin not stated | Built for arm64-v8a; candidate pending ES-DE integration |
| `libcurl.so` | curl 8.20.0 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libcrypto.so` | OpenSSL 4.0.1 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libfreeimage.so` | ES-DE 3.5.0 release notes do not state a version; maintained fork 3.19.29 built as an alternate candidate | Alternate candidate built; exact upstream pin unresolved |
| `libfreetype.so` | FreeType 2.14.3 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libgit2.so` | libgit2 1.9.4 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libharfbuzz.so` | HarfBuzz 14.2.1 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libicudata.a` | ICU 78.3 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libicui18n.a` | ICU 78.3 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libicuuc.a` | ICU 78.3 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libintl.so` | gettext/libintl 1.0 | Candidate pinned |
| `libjpeg.so` | libjpeg-turbo 3.1.4.1 | Built for arm64-v8a; candidate pending ES-DE integration |
| `libpoppler.so` | Poppler 26.06.0 | Candidate pinned |
| `libpugixml.a` | v1.15 is a candidate based on the previous release's dependency update; v3.5.0 does not restate the version | Candidate built; exact release pin still needs confirmation |
| `libSDL2.so` | SDL 2.30.7 | Candidate pinned |
| `libssl.so` | OpenSSL 4.0.1 | Built for arm64-v8a; candidate pending ES-DE integration |

The source also expects generated static archives:

- `android_${ANDROID_ABI}/liblunasvg.a`
- `android_${ANDROID_ABI}/librlottie.a`

The public source archive builds these from the included subprojects in `external/CMakeLists.txt`:

- LunaSVG: version 3.5.0, declared directly in its CMake project.
- rlottie: version 0.2, declared directly in its CMake project.

The Android include list additionally expects source/header directories for curl, FFmpeg-kit, FreeImage, FreeType, gettext, HarfBuzz, ICU, libgit2, pugixml, and SDL Android. Those directories are absent from the supplied archive.

## Additional Android dependency versions named in the 3.5.0 release notes

The official release notes list these Android dependency updates:

| Component | Version listed |
|---|---:|
| libiconv | 1.19 |
| gettext/libintl | 1.0 |
| ICU | 78.3 |
| libpng | 1.6.58 |
| libjpeg-turbo | 3.1.4.1 |
| LibTIFF | 4.7.1 |
| OpenJPEG | 2.5.4 |
| HarfBuzz | 14.2.1 |
| FreeType | 2.14.3 |
| Poppler | 26.06.0 |
| OpenSSL | 4.0.1 |
| curl | 8.20.0 |
| libgit2 | 1.9.4 |

Some of these are likely transitive or statically linked components of FreeImage/Poppler rather than standalone files in the CMake link list. The release notes do not specify their exact link arrangement, so the build must verify the actual dependency graph rather than create extra shared libraries by assumption.

The release notes mention FFmpeg 8.1.1 for macOS and Windows, but do not explicitly state an Android FFmpeg version. Do not silently apply the desktop version to Android.

The previous release notes explicitly mentioned pugixml 1.15, but the 3.5.0 Android dependency update list does not restate a pugixml version. Treat 1.15 as historical evidence only, not a verified 3.5.0 Android pin.

## Build strategy implications

1. Preserve the known-good SDL 2.30.7 baseline.
2. Build LunaSVG 3.5.0 and rlottie 0.2 from the public source archive using the existing Android CMake output layout.
3. For dependencies with explicit Android versions above, fetch and build those exact upstream releases where their build systems support Android.
4. Do not guess the Android FFmpeg, FreeImage, or pugixml versions. Locate their original build recipe or select a documented compatible version and validate it against ES-DE.
5. Verify the license and redistribution conditions of every fetched source and binary before publishing it in this public repository or APK.
6. Prefer a reproducible dependency build manifest with source URL, tag/commit, checksum, build options, ABI, and resulting artifact checksum.
7. Link dependencies through imported CMake targets where possible, rather than relying on undocumented files copied into hard-coded directories.

## References

- ES-DE 3.5.0 release notes: https://git.es-de.org/application/es-de-frontend/releases
- ES-DE 3.5.0 source archive and Android CMake paths: supplied archive recorded in `SOURCES.md`
- SDL 2.30.7: https://github.com/libsdl-org/SDL/tree/release-2.30.7

## First successful in-tree Android dependency build

The cloud workflow `Build ES-DE Android In-Tree Dependencies` succeeded on 2026-12-05:

- Workflow run: [run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540056623)
- Project commit: `dc7b7c1252e6ca98e293a2a6bed871b530889b43`
- Source archive: ES-DE `v3.5.0`; SHA-256 verified against `9dcff4fc296936000b1e05c6dfc353a24db2a5a5ad78a8c851541f1df5741bdd`
- ABI: `arm64-v8a`
- Android API: 29
- NDK: 25.2.9519653
- CMake: 3.22.1
- Build type: Release; static libraries; rlottie threading and module support disabled

Verified outputs:

| Output | SHA-256 |
|---|---|
| `liblunasvg.a` | `dedafc4b5f4bd397c0f6f6f538d553a5e49f95a3d661311423711b198ecc00e1` |
| `librlottie.a` | `f60a9fa37bb324d55930c52cac30f89f5aaf42e78ec008a8735d8afa95f204ea` |

Artifact: [esde-android-in-tree-deps-arm64-v8a](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540056623/artifacts/15941237029), retained for 14 days.

This proves that the two in-tree static dependencies can be rebuilt from the pinned public ES-DE source archive for arm64-v8a. It does **not** compile the ES-DE application or any of the missing Android third-party dependencies.

## pugixml 1.15 Android candidate build

A separate GitHub Actions workflow successfully built the upstream pugixml 1.15 static library for `arm64-v8a`:

- Workflow: [pugixml candidate run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540558591)
- Source tag: `v1.15`
- Source commit: `ee86beb30e4973f5feffe3ce63bfa4fbadf72f38`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Output: `libpugixml.a`, `pugixml.hpp`, and `pugiconfig.hpp`
- Library SHA-256: `9810f60221696f4abeddc8abdd739386510909ec2d9ebccf3f7ea78f0f1d836b`
- Artifact: [pugixml-1.15-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540558591/artifacts/15941183234), retained for 14 days.

This is a candidate, not yet an approved ES-DE 3.5.0 Android pin. The prior ES-DE 3.4.0 release notes listed pugixml 1.15, but the 3.5.0 release notes do not explicitly repeat that version. The 3.5.0 CMake package finder requires at least 1.09 on non-Windows desktop builds; the Android branch links the static archive directly. The candidate still needs to be linked into the real ES-DE Android target and runtime-tested.

## FreeType 2.14.3 Android candidate build

The FreeType 2.14.3 shared library and headers were successfully built twice in GitHub Actions, with the second run verifying the pinned source commit:

- Workflow: [FreeType candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540812288)
- Source tag: `VER-2-14-3`
- Source commit: `0a0221a1347e2f1e07c395263540026e9a0aa7c7`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Output: `libfreetype.so` and generated/source headers
- Build options: Release shared library; zlib, bzip2, libpng, HarfBuzz, and Brotli integrations disabled
- Library SHA-256: `d5aed67cec00221e35804cf93c615349ebb81c89e3037ccdd9a29cce4afe719a`
- Artifact: [freetype-2.14.3-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540812288/artifacts/15941287317), retained for 14 days.

The disabled optional integrations are a deliberate first build profile to avoid introducing unbuilt transitive dependencies. This candidate has not yet been linked into ES-DE; font loading and shaping must be tested with the final HarfBuzz configuration before it can be treated as the production library.

## HarfBuzz 14.2.1 Android candidate build

HarfBuzz 14.2.1 was successfully built as a shared library for `arm64-v8a` in GitHub Actions, with a second run verifying the pinned source commit:

- Workflow: [HarfBuzz candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47541088387)
- Source tag: `14.2.1`
- Source commit: `56feae4035bdd48f62ba2b8d8c16232d4d89b3a4`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Output: `libharfbuzz.so` and the source/generated headers
- Build profile: Release shared library; ICU, FreeType, GLib, Graphite2, GObject, subset, raster, vector, GPU, and utilities disabled
- Library SHA-256: `8be689789e12a0b1427667bf959cbab9647558991606be8b4054f07df0e97b0b`
- Artifact: [harfbuzz-14.2.1-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47541088387/artifacts/15942025006), retained for 14 days.

ES-DE 3.5.0's `Font.cpp` uses HarfBuzz's core blob/face/font/buffer/shaping APIs and separately uses FreeType for glyph rasterization; no `hb-ft` bridge call was found in the inspected source. The candidate was therefore built without the HarfBuzz-FreeType integration. This still requires an end-to-end font and multilingual shaping test with the final ES-DE target.

## ICU 78.3 Android candidate build

ICU 78.3 was successfully cross-compiled for `arm64-v8a` in GitHub Actions. The workflow first built native Linux ICU tools, then used those tools to generate data while compiling the Android target with the NDK.

- Workflow: [ICU candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47541788977)
- Source tag: `release-78.3`
- Source commit: `21d1eb0f306e1141c10931e914dfc038c06121da`
- ABI: `arm64-v8a`
- Android API: 29
- NDK: 25.2.9519653
- Build type: Release static libraries, static ICU data packaging
- Outputs:
  - `libicudata.a` — SHA-256 `4ddaafcb4b74af2e24a4335a3ea5d5ff2317ecc092513245cc381e7530ec7eb3`
  - `libicui18n.a` — SHA-256 `9b06480ff198a0817bf217464c6606d5846cf942672a494a9b004b83b6a545aa`
  - `libicuuc.a` — SHA-256 `68d753b54b2042250ea9c9065defc8663adf8fb4ea3ef7543fd5c7374414fac9`
- Artifact: [icu-78.3-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47541788977/artifacts/15940954935), retained for 14 days.

The candidate includes ICU headers and the static data library. It has not yet been linked into ES-DE or exercised with ES-DE's locale/font initialization path.

## OpenSSL 4.0.1 and curl 8.20.0 Android candidate build

Both shared libraries were successfully built together for `arm64-v8a` in GitHub Actions. Curl was configured to use the just-built OpenSSL libraries:

- Workflow: [OpenSSL/curl candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47542766882)
- OpenSSL tag: `openssl-4.0.1`
- OpenSSL source commit: `1e963a8680ec78ad2072792c7a1a71f3c530bd2e`
- curl release archive: `curl-8.20.0.tar.xz`
- curl release archive SHA-256: `63fe2dc148ba0ceae89922ef838f7e5c946272c2e78b7c59fab4b79d3ce2b896`
- ABI: `arm64-v8a`
- Android API: 29
- NDK: 25.2.9519653
- CMake: 3.22.1
- Build profile: Release shared libraries; curl uses OpenSSL TLS; optional libpsl, SSH, GSSAPI, zlib, Brotli, and zstd integrations disabled.

| Output | SHA-256 |
|---|---|
| `libssl.so` | `9369518b700d1a88bac6239c095be2ceac3f23b8280d3a02eba0e784cc17d91d` |
| `libcrypto.so` | `0d7548e86149b1c2c6267b6ff297dcff3fcfdbc3aecc039a34cd1a3e6f07f863` |
| `libcurl.so` | `37b5b1c38e8e46c3d07cdb726fad08c55364b65d964ae503905385b9327cec00` |

Artifact: [openssl-4.0.1-curl-8.20.0-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47542766882/artifacts/15942620587), retained for 14 days.

The build proves that these source versions can be cross-compiled and linked together. It does not yet verify ES-DE's runtime TLS trust-store configuration on Android, nor does it link these candidates into the ES-DE native target.

### libgit2 1.9.4 added to the OpenSSL/curl build

The dependency workflow was extended to build libgit2 1.9.4 against the same OpenSSL 4.0.1 candidate. The pinned run succeeded:

- Workflow: [OpenSSL/curl/libgit2 candidate run #5](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47543456358)
- libgit2 tag: `v1.9.4`
- libgit2 source commit: `f7164261c9bc0a7e0ebf767c584e5192810a8b24`
- Configuration: shared library, HTTPS via OpenSSL, builtin HTTP parser and regex, bundled zlib; SSH disabled
- `libgit2.so` SHA-256: `be0fff69c2a026ec761f59e0bd90a2abf43c318f9e53c3dd3bbac8be11421ff0`
- Companion OpenSSL/curl outputs are also present in the artifact; the exact hashes are listed in the preceding section.
- Artifact: [openssl-4.0.1-curl-8.20.0-libgit2-1.9.4-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47543456358/artifacts/15943005588), retained for 14 days.

The build log confirms libgit2 found OpenSSL 4.0.1 and linked `libgit2.so`. This candidate still needs to be linked into the ES-DE target and tested with the frontend's theme/update functionality.

## libjpeg-turbo 3.1.4.1 Android candidate build

The libjpeg-turbo shared library was successfully built for `arm64-v8a` in GitHub Actions, with a second run verifying the source commit:

- Workflow: [libjpeg-turbo candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47543910516)
- Source tag: `3.1.4.1`
- Source commit: `9217719d3a58633923b096af4c1d50d304768a64`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Build profile: Release shared library; SIMD, TurboJPEG API, tools, tests, Java and fuzz targets disabled
- `libjpeg.so` SHA-256: `a8ee55c37e483a1379c3766a83779c55b2c16a9db5550aec50271cbff3de297b`
- Artifact: [libjpeg-turbo-3.1.4.1-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47543910516/artifacts/15942502445), retained for 14 days.

This supplies the direct `libjpeg.so` link input expected by the Android CMake branch. The headers and library still need to be placed into the final FreeImage include/build layout and validated through image decoding tests.

## libpng 1.6.58 and OpenJPEG 2.5.4 Android candidates

Both libraries were successfully built as static libraries for `arm64-v8a`:

- Workflow: [libpng/OpenJPEG candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47544280070)
- libpng tag/commit: `v1.6.58` / `3061454d980de7d53608f594194cfac722721d2a`
- OpenJPEG tag/commit: `v2.5.4` / `6c4a29b00211eb0430fa0e5e890f1ce5c80f409f`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Build profile: Release static libraries; libpng tools/tests disabled; OpenJPEG codec tools, JPIP, viewer, Java, docs and tests disabled.

| Output | SHA-256 |
|---|---|
| `libpng16.a` | `dd385613e228a486f5ae60beccc0609b72c7ccb25721aff32a55630e8faa8b3c` |
| `libopenjp2.a` | `d23afcbbfa142494c86b20118e8bfd6bafe53645f94cec7a967502cf122f1ff9` |

Artifact: [libpng-1.6.58-openjpeg-2.5.4-android-arm64-candidates](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47544280070/artifacts/15942901588), retained for 14 days.

These are static dependency candidates for later FreeImage/Poppler builds. They have not yet been linked into either library.

## libtiff 4.7.1 Android candidate build

The libtiff static library was successfully built for `arm64-v8a`:

- Workflow: [libtiff candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47544553992)
- Source tag: `v4.7.1`
- Source commit: `5fe20d0e9aba49a6a350ed533459d1505203838f`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Build profile: Release static library; Android NDK zlib enabled; JPEG, LZMA, WebP, Zstandard and JBIG disabled; tools/tests/contrib/docs disabled
- `libtiff.a` SHA-256: `e8f9c540a5b7776c22b12e4d0f9d09b51d077d3a98b503ebbdd9784d90b4c877`
- Artifact: [libtiff-4.7.1-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47544553992/artifacts/15943465355), retained for 14 days.

This is a TIFF codec candidate for later FreeImage integration. JPEG-compressed TIFF support is not enabled in this initial profile and must be considered when configuring the final image stack.

## Combined arm64 ABI and shared-dependency audit

The candidate libraries from the individual build workflows were downloaded into one temporary assembly and inspected with NDK `llvm-readelf` / `llvm-ar`:

- Workflow: [Android candidate ABI audit run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47545339471)
- Project commit: `74ff4b1b6d11371e349e423aeac3d470365890ed`
- ABI: `arm64-v8a`
- NDK: `25.2.9519653`
- Result: **passed**
- Inspected: 10 shared libraries and 9 static libraries.
- Every ELF object in the static archives and every shared library reported machine `AArch64`.
- Every shared-library `DT_NEEDED` entry resolved to either another bundled candidate or an Android system library.
- The corrected SDL host set includes `libc++_shared.so`; no `libstdc++.so` dependency remains.
- Audit report artifact: [android-arm64-candidate-abi-audit](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47545339471/artifacts/15942893249).

This is a useful compatibility gate: the currently built native candidates agree on ABI and have a closed shared-library dependency set. It is **not** a link of the ES-DE CMake target, and it does not establish that the libraries' headers, compile definitions, symbol versions, or runtime behavior are compatible with ES-DE. The missing FFmpeg, FreeImage, gettext/libintl and final Poppler integration are also not covered.

## FreeImage 3.19.29 alternate Android candidate

Because the ES-DE 3.5.0 release notes do not identify the FreeImage version used by the Android build, a maintained fork was built as an explicitly alternate candidate:

- Workflow: [FreeImage alternate candidate run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47546130617)
- Source: `danoli3/FreeImage`
- Tag/commit: `3.19.29` / `b9475264c1e4a61a8eadfad70515864e5f39da16`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- CMake: `3.22.1`
- Output: `libfreeimage.so` and `FreeImage.h`
- Bundled codecs enabled: zlib, libpng, libtiff, libjpeg, OpenJPEG
- WebP, LibRawLite, OpenEXR, JPEG-XR and tests disabled
- ELF check: AArch64; all shared dependencies resolved; `libc++_shared.so` included
- `libfreeimage.so` SHA-256: `98435b4b0d19bb050149c511bdace31e1d8e194daea3da6426c965389408bbd4`
- `libc++_shared.so` SHA-256: `33f661fc80c90913fe365a2bb6ee0bb7ed4c01b9c797fcecf1e60070e00019d6`
- Artifact: [freeimage-3.19.29-android-arm64-alternate-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47546130617/artifacts/15943454081), retained for 14 days.

**Version and licensing caveat:** this is not proven to be the FreeImage version used by ES-DE 3.5.0. The maintained fork provides the FreeImage Public License 1.0 and a GPLv2 alternative; the artifact includes both license texts. Before using or redistributing this candidate, review the FIPL source-availability/notice obligations and all bundled codec licenses. It has not yet been linked into ES-DE or tested against the frontend's image-loading behavior.

## FFmpeg 8.1.1 alternate Android candidate

The six shared libraries referenced by the ES-DE Android CMake branch were successfully built from the official FFmpeg 8.1.1 source tag:

- Workflow: [FFmpeg alternate candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47546478710)
- Source tag/commit: `n8.1.1` / `239f2c733de417201d7ad3b3b8b0d9b63285b2b1`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- Build profile: Release shared libraries; programs/docs/debug/network/avdevice/encoders/muxers/devices disabled; decoders, demuxers, filters and local-file protocols retained
- ELF validation: all six libraries are AArch64 and their shared dependencies resolve within the set or Android system libraries.

| Output | SHA-256 |
|---|---|
| `libavcodec.so` | `faee96fbfd5410b04662c3b7f0145fc4dc15c18662f8991779b6013c4d06084b` |
| `libavfilter.so` | `25c9925638bd57eacbf88ca86154964bf5c089933eca5ec521e0f0eafeeebff1` |
| `libavformat.so` | `e5be562e1b59cd03b9bd9ecdaa5987990637b2df765e35876d1b66a3d4d93fb5` |
| `libavutil.so` | `79985f69da9804870b8384aa0fcbedb4d7640b1d1bfd3f99c0597836383aca47` |
| `libswresample.so` | `1c9bb82778cc7c24e93c62fef3ec4cc6eedde19fe34dad6bad85c8d8de3a7bab` |
| `libswscale.so` | `8209bed8cc7a29fec08101f42035db280a6b9731c4c72bcd0d91bcd2c24072c2` |

Artifact: [ffmpeg-8.1.1-android-arm64-alternate-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47546478710/artifacts/15943791824), retained for 14 days.

**Version caveat:** the ES-DE 3.5.0 release notes mention FFmpeg 8.1.1 for desktop platforms but do not explicitly state the Android FFmpeg version. This is therefore an alternate Android candidate, not a verified reproduction of the official Android binary. It still needs to be linked to ES-DE and tested with actual video metadata playback, audio resampling, filters, and hardware decoding expectations.

## GNU gettext 1.0 and libiconv 1.19 Android candidate

The GNU gettext runtime and its iconv dependency were successfully cross-compiled for `arm64-v8a`:

- Workflow: [gettext/libiconv candidate run #1](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47547033543)
- GNU gettext source: `gettext-1.0.tar.xz`; SHA-256 `71132a3fb71e68245b8f2ac4e9e97137d3e5c02f415636eb508ae607bc01add7`
- GNU libiconv source: `libiconv-1.19.tar.gz`; SHA-256 `88dd96a8c0464eca144fc791ae60cd31cd8ee78321e67397e25fc095c4a19aa6`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `25.2.9519653`
- Outputs: `libintl.so`, `libiconv.so`, and `libcharset.so`
- ELF validation: all outputs are AArch64 and all shared dependencies resolve within the candidate set or Android system libraries.

| Output | SHA-256 |
|---|---|
| `libintl.so` | `0eee6ddb5b3e084074c87d79cd2baee50c6656ea48252b2d1d27e661747bf34a` |
| `libiconv.so` | `b885113f12b6f56b0e37469dbae0c463a5ca18bebbe04fe88dee7e70a1e046ff` |
| `libcharset.so` | `bf492e2481fec52fa780e00651b17726a30bcf71450cd8f1cd6111d6beb11209` |

The artifact includes the full `gettext-runtime/intl` source/header directory, including `COPYING.LIB`, plus libiconv headers and license files: [gettext-1.0-libiconv-1.19-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47547033543/artifacts/15944056493), retained for 14 days.

This matches the version labels in the ES-DE 3.5.0 Android dependency inventory. The candidate still needs to be placed at the expected include path, linked into ES-DE, and tested with locale loading and translated strings.

## Poppler 26.06.0 Android candidate

The Poppler shared library was successfully built in GitHub Actions for Android `arm64-v8a`:

- Workflow: [Poppler candidate run #9](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47589839734)
- Source: official Poppler 26.06.0 release archive
- Source archive SHA-256: `4cb4e5a3dc8cb5eec751c8a23c8ba19f61f96dedc0cd07d2aee6b0c8e2cf6ba4`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `27.2.12479018`
- CMake: `3.28.1`
- Font backend: Android
- Enabled codecs: JPEG, OpenJPEG 2.5.4, TIFF 4.7.1, PNG 1.6.58, FreeType 2.14.3 and zlib
- Disabled: command-line utilities, C++ wrapper, GLib, Qt, Boost, LCMS, curl, NSS and GPGME
- ELF check: output is AArch64; its direct shared dependencies resolve to candidate libraries or Android system libraries.

| Output | SHA-256 |
|---|---|
| `libpoppler.so` | `1b06f769375645176cee2c55773cb0e9821718b775f45a8aa419fe9fd8e024bb` |
| `libc++_shared.so` | `f9992c4ba6b7c5a716e3a202fceb1ce029d6a2b0605838ac6b3219f489dd7970` |

Artifact: [poppler-26.06.0-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47589839734/artifacts/15961978039), retained until 2026-12-20.

**License note:** Poppler is GPL-2.0-or-later. Its license is included in the artifact. Before distributing a combined APK, we must review the obligations for the combined application, provide required license notices and corresponding source/offer, and make sure the overall distribution terms are compatible. This is a release-blocking legal review item, not merely a technical dependency.

This candidate matches the Poppler version explicitly listed in the ES-DE 3.5.0 Android release notes. It has not yet been linked into ES-DE or tested with the frontend PDF viewer.

## ICU4C 78.3 Android candidate

ICU4C 78.3 was successfully cross-compiled for Android `arm64-v8a` using native Linux host tools and Android NDK r27:

- Workflow: [ICU candidate run #4](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47590158689)
- Source repository/tag: `unicode-org/icu` / `release-78.3`
- Source commit: `21d1eb0f306e1141c10931e914dfc038c06121da`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `27.2.12479018`
- Build type: Release static libraries with static ICU data; tests, samples and extras disabled.
- Artifact: [icu-78.3-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47590158689/artifacts/15962850292), retained until 2026-12-20.

| Output | SHA-256 |
|---|---|
| `libicudata.a` | `4ddaafcb4b74af2e24a4335a3ea5d5ff2317ecc092513245cc381e7530ec7eb3` |
| `libicui18n.a` | `ddc6dd4496dc9ddcc17c4bd8d51f0d7976fc8275e6be383ee3de84c31d8ad01b` |
| `libicuuc.a` | `75a0c7cdb8bc43ff3ac6553e409714860cdb50371c0b0b06de36f67c2b79ff48` |

The build script verifies that the static archives contain AArch64 object code. This is a dependency candidate only; it has not yet been linked into ES-DE or exercised with actual locale and text-processing calls.

## HarfBuzz 14.2.1 Android candidate

HarfBuzz 14.2.1 was successfully built as a shared library for Android `arm64-v8a`, with both FreeType and ICU integrations enabled:

- Workflow: [HarfBuzz candidate run #4](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47590747660)
- Source repository/tag: `harfbuzz/harfbuzz` / `14.2.1`
- Source archive SHA-256: `a54a5d8e9380a41fbb762ce367bcbf7704792dfca0d93f1bbca86c5a57902e0e`
- ABI: `arm64-v8a`
- Android platform: `android-29`
- NDK: `27.2.12479018`
- CMake: `3.22.1`
- Integrations: FreeType 2.14.3 and ICU 78.3 (ICU uc + static data)
- Disabled: GLib, Graphite2, GObject, Cairo, utilities, subset, raster, vector and GPU.
- CMake confirmed it found FreeType 2.14.3 and ICU 78.3.
- Artifact: [harfbuzz-14.2.1-android-arm64-candidate](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47590747660/artifacts/15962562225), retained until 2026-12-20.

| Output | SHA-256 |
|---|---|
| `libharfbuzz.so` | `627dcb350a6cd0cb823cc0213cb04075c78ccdfaa4d0735c27811c270646ef2a` |

This candidate has not yet been linked into ES-DE or exercised with Chinese, Japanese, Arabic or other complex-script text rendering.

## Expanded native candidate ABI and dependency audit

After rebuilding Poppler, ICU and HarfBuzz with the current candidate set, the expanded audit workflow was rerun using the refreshed artifacts:

- Workflow: [Android candidate audit run #10](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47591202632)
- Artifact: [android-arm64-candidate-abi-audit](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47591202632/artifacts/15962318246)
- ABI: `arm64-v8a`
- Audit NDK: `27.2.12479018` (some candidates were independently built with NDK r25)
- Android API baseline: 29
- Shared libraries inspected: 21
- Static libraries inspected: 9
- All inspected ELF objects are AArch64.
- All shared-library `DT_NEEDED` entries resolve to another included candidate library or an Android system library.
- `missing-dependencies.txt` is empty.

The audit set includes the SDL2 host probe libraries, FreeImage, all six FFmpeg libraries, OpenSSL, curl, libgit2, FreeType, HarfBuzz (with ICU and FreeType enabled), ICU static archives, gettext/libiconv/libcharset, Poppler, pugixml, libjpeg-turbo, libpng, OpenJPEG, LibTIFF, LunaSVG and rlottie.

The artifact contains a per-library SHA-256 manifest and shared/static library reports. This verifies ABI architecture and direct dynamic dependency closure for the assembled candidate set. It does **not** prove that ES-DE links successfully against these exact candidates, that static link ordering is correct, or that the libraries behave correctly at runtime.
