# Cloud build strategy

## Goal

Contributors should not need to install Android Studio, Android SDK, Android NDK, or CMake locally. The intended build environment is GitHub Actions on a standard GitHub-hosted Linux runner.

## Current status

The real ES-DE Android debug APK has been built successfully in GitHub Actions for `arm64-v8a`. The latest full build (run #21, commit `4e74eec91187f3b0b2191944a9e3fa4dd800a818`) compiles and links the ES-DE CMake `main` target, the Android platform bridge, the restored virtual-input overlay, the PDF converter, the pinned SDL 2.30.7 host, and the Chinese-localized ES-DE Companion 1.1.2 Android library. The APK uses application ID `org.es_de.frontend.ds`.

The APK is a build milestone, not a release or a hardware-validated application. Companion is integrated in the same APK, but both Activities and display placement have not yet been runtime-tested on AYN Thor. Direct native touch UI interaction is not implemented; the existing virtual-input overlay is a separate feature. Several dependency versions remain compatible candidates rather than confirmed copies of the exact upstream Android pins; licensing and redistribution review remains outstanding.

## Thor runtime test: FreeImage SONAME packaging correction

The first user installation test of build #21 confirmed that the APK installs and the integrated Companion launches on the configured lower display, but ES-DE failed before startup with Android's dynamic linker reporting that `libFreeImage.so` was missing from the namespace while loading `libmain.so`.

Root cause: the native dependency assembly uses the CMake link filename `libfreeimage.so` (lowercase), while the ELF shared object advertises the runtime SONAME `libFreeImage.so` (uppercase I). Android resolves each `DT_NEEDED` entry by its exact, case-sensitive filename. The previous packaging step copied the CMake filename into `jniLibs`, so the required SONAME filename was absent even though the library binary was present under a differently cased name.

Correction committed:
- Keep the lowercase filename in the staged ES-DE CMake library directory so the existing upstream CMake link input remains unchanged.
- Read each shared library's ELF SONAME with the pinned Android NDK `llvm-readelf`.
- Stage runtime copies in `jniLibs` under the exact SONAME, rejecting conflicting binaries that claim the same SONAME.
- Add APK verification that requires `libFreeImage.so`, confirms `libmain.so` requests that exact SONAME, and checks the complete packaged `DT_NEEDED` closure against APK libraries and Android system libraries.

This addresses the reported startup blocker. A successful CI build and APK dependency audit will still need a second installation test on the Thor before ES-DE startup can be marked fixed.

## Planned CI characteristics

- Standard GitHub-hosted Ubuntu runner.
- Pinned JDK version compatible with the selected Android Gradle Plugin.
- Pinned Android SDK platform/build-tools versions.
- Pinned NDK and CMake versions.
- Explicit ABI configuration; the first successful build targets arm64-v8a. AYN Thor runtime compatibility still needs device verification.
- Dependency caching keyed by Gradle files, CMake configuration, NDK version, and dependency lock/provenance data.
- Manual workflow dispatch plus path-filtered push triggers for changes to the full Android build inputs.
- Upload APKs and relevant build logs as workflow artifacts.
- Do not store signing keys or passwords in the repository. Release signing, if needed, must use protected GitHub secrets and a documented release process.

## Build stages

1. **Toolchain validation:** verify JDK, Gradle, SDK, NDK, and CMake versions.
2. **Dependency acquisition/build:** fetch only pinned and license-reviewed sources or redistributable artifacts.
3. **Native build:** compile the ES-DE core and Android platform layer for the selected ABI.
4. **APK assembly:** package native libraries, Android host, ES-DE resources, and the pinned Chinese-localized Companion library in the same APK.
5. **Verification:** inspect APK contents, package ID, ABI, manifest, and signing state; run available automated tests.
6. **Artifact publication:** upload a debug/test APK for device validation. Publish a release only after licensing and device testing.

## Trigger policy

The full build currently supports `workflow_dispatch` and a path-filtered push trigger for the Android host/staging inputs. Dependency builds are pinned to retained CI artifacts, avoiding repeated native dependency compilation on every application build. Documentation-only changes do not trigger the full APK workflow.

## Reproducibility

Every build should record:

- Git commit SHA.
- ES-DE and Companion source baselines.
- JDK, Gradle, Android Gradle Plugin, SDK, NDK, and CMake versions.
- Native dependency versions and source URLs.
- ABI and build variant.
- Build result and artifact checksum.

## Local builds

A local build may be useful for maintainers, but it is not a project requirement. The supported contributor path is intended to be GitHub-based.

## Android host Gradle project probe

The tracked project under `android-host/` is compiled in CI using JDK 17, Gradle 8.9, Android Gradle Plugin 8.7.3, Android API 35, and the Java support classes/resources from the pinned SDL 2.30.7 source tree. The probe sets `HOST_PROBE` to skip the ES-DE CMake target. It validates the manifest, Java Activity sources, display/storage setup screens, and Gradle configuration only.

Workflow: [Android Host Gradle Project Probe](../.github/workflows/android-host-gradle-probe.yml).

## Android platform bridge syntax check

The clean-room `PlatformUtilAndroid.cpp` is compiled with the Android NDK in syntax-only mode against the exact ES-DE 3.5.0 source archive and SDL 2.30.7 headers. This catches C++/header/API errors but does not link the native target or validate Java JNI calls at runtime. A separate CI script audits that every C++ method lookup exists on `EsdeActivity` and that Java native declarations have matching JNI exports.

Workflow: [Compile Android Platform Bridge](../.github/workflows/android-platform-bridge-compile.yml).

## SDL2 host probe

A separate, manually triggered workflow named **SDL2 Android Host Probe** is being used to validate the pinned SDL 2.30.7 Android Java/JNI host with a minimal native `SDL_main` library.

- Workflow: [SDL2 Android Host Probe](../.github/workflows/sdl2-android-host-probe.yml)
- Runner: standard `ubuntu-latest`
- JDK: 17
- Android platform/build tools: API 34 / Build Tools 34.0.0
- Android NDK: 25.2.9519653
- SDL: `release-2.30.7`, commit `9519b9916cd29a14587af0507292f2bd31dd5752`
- ABI: `arm64-v8a`
- Output: a short-retention probe APK and SHA-256 checksum

This is a host/toolchain smoke test only. It does not compile ES-DE, does not include Companion, and must not be described as a working ES-DE Dual Screen APK. The first successful run is recorded in [SDL2 Android host investigation](SDL-ANDROID-HOST.md). The probe initially exposed a Gradle dependency-fetch HTTP 429 issue; the script now prefers a Maven Central mirror before the official Maven Central repository. The successful APK is a host smoke test only and has not been installed on a physical device.


## First successful full ES-DE Android build

- Workflow: [Build ES-DE DualScreen Android APK](../.github/workflows/android-full-build.yml)
- Successful run: [run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311)
- Artifact: [esde-dualscreen-arm64-v8a-debug-apk](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311/artifacts/15967497265)
- APK package: `org.es_de.frontend.ds`
- ABI: `arm64-v8a`
- Minimum Android API: 29
- JDK: 17; Gradle: 8.9; Android Gradle Plugin: 8.7.3
- Android NDK: 27.2.12479018
- CMake: 3.28.1
- SDL: 2.30.7, commit `9519b9916cd29a14587af0507292f2bd31dd5752`
- ES-DE source: `v3.5.0`, archive SHA-256 verified before staging
- APK SHA-256: `7a7ecfa9b8f32862cf5db607c499d4630ea212c648c190da4d74246438f46d4e`

The CI verifier confirmed the package identity and the presence of `libmain.so`, `libSDL2.so`, `libes-pdf-convert.so`, Poppler/Poppler-C++ and the FFmpeg/FreeType/HarfBuzz runtime libraries. The APK also contains generated `en_US` and `zh_CN` gettext catalogs and the bundled fonts, resources and themes.

The workflow stages the ES-DE 3.5.0 source archive, applies the documented Android application-ID/localization compatibility edits, inserts the project-owned Android platform bridge and MIT virtual-input overlay, converts and stages the pinned Chinese-localized Companion 1.1.2 module, restores the Android dependency include/library layout, and invokes the real Gradle/CMake Android build. The first package attempt exposed duplicate `libc++_shared.so` packaging; the staging script was corrected to let the NDK/AGP package that runtime once.

**What this verifies:** the real ES-DE Android CMake target and APK can be built and packaged for arm64-v8a in GitHub Actions.

**What this does not verify:** successful launch on Android hardware, JNI behavior at runtime, storage permission flow, game/emulator launch, display routing/focus behavior on Thor, direct-touch UI behavior, or release-license compliance. Companion is present as an integrated library and its display-role resolver has passed CI unit/package checks, but its runtime placement on the two Thor displays remains unverified.
