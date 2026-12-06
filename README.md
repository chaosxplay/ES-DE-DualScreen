# ES-DE Dual Screen

**ES-DE Dual Screen Android Edition** is an independent community engineering project exploring a dual-display Android edition based on the publicly available ES-DE frontend source and the public ES-DE Companion project.

> This project is not affiliated with or endorsed by ES-DE or the ES-DE Companion maintainers.

## Project goals

- Run ES-DE and a Chinese-localized ES-DE Companion experience in one independently installed Android application.
- Support two-display layouts:
  - ES-DE on the upper display (default), Companion on the lower display.
  - Companion on the upper display, ES-DE on the lower display.
- Detect displays dynamically; do not hard-code display IDs or assume a fixed upper/lower display mapping.
- Keep Companion visible while a game is running where Android and the device's display/task policies permit it.
- Restore input focus to the ES-DE display after a game exits.
- Preserve ES-DE's existing per-system/per-game game-display selection behavior where the Android port can support it.
- Add native touch interaction to ES-DE's UI (tap, scroll, and configurable single/double-tap activation) while retaining the existing virtual-input overlay as an option.

## Baselines

| Component | Baseline |
|---|---|
| ES-DE frontend | 3.5.0 |
| ES-DE tag | `v3.5.0` |
| ES-DE commit | `50e4b600ae533d772bae3ff880d11a09b05dbe84` |
| SDL for ES-DE 3.5.0 Android | 2.30.7 |
| SDL tag | `release-2.30.7` |
| SDL commit | `9519b9916cd29a14587af0507292f2bd31dd5752` |
| ES-DE Companion | 1.1.2 |
| Companion localization project | `chaosxplay/ES-DE-Companion-Chinese` |
| Companion source baseline used by localization project | `8789c5723e6aa553841f5f0f67840e1c03eff472` |
| Android application ID target | `org.es_de.frontend.ds` |

The ES-DE native frontend and project Android host have now been built together in a CI debug APK. Companion remains a separate pending integration milestone.

## Current status

The first real arm64-v8a ES-DE Android debug APK has now been built in GitHub Actions. The workflow staged the pinned ES-DE 3.5.0 source, compiled the Android platform bridge and virtual-input overlay into the real CMake target `main`, linked the current native dependency candidates, packaged SDL 2.30.7 and Android resources, and verified the APK package ID and native libraries.

**Status: first ES-DE Android APK built**

- [Full Android build run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311)
- [Debug APK artifact](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311/artifacts/15967497265)
- Package: `org.es_de.frontend.ds`
- ABI: `arm64-v8a`; minimum Android API: 29
- APK SHA-256: `7a7ecfa9b8f32862cf5db607c499d4630ea212c648c190da4d74246438f46d4e`

This is a genuine ES-DE native build, but it is **not yet the finished dual-screen product**: Companion remains a placeholder activity, the direct-touch UI is not implemented, and the APK has not been installed or runtime-tested on AYN Thor. The current dependency set includes documented alternate candidates where the exact upstream Android pins are not yet verified. Licensing and redistribution review remains a release gate.

Work will proceed in verifiable stages:

1. Document source provenance, license obligations, and missing Android build inputs.
2. Establish a reproducible Android toolchain and dependency strategy in GitHub Actions.
3. Build or restore the required Android platform layer and native dependencies.
4. Integrate the Companion application module.
5. Implement dynamic dual-display placement and focus/lifecycle coordination.
6. Add native touch UI interaction while preserving the virtual input overlay.
7. Install and validate the debug APK on AYN Thor, integrate Companion and direct touch UI, then consider a release only after device and license checks.

Probe artifacts: [SDL2 Android Host Probe run #7](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47545130481) and [Android in-tree dependencies run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540056623), plus [pugixml candidate run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540558591) and [FreeType candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47540812288), plus [HarfBuzz candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47541088387) and [ICU candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47541788977), plus [OpenSSL/curl/libgit2 candidate run #5](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47543456358) and [libjpeg-turbo candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47543910516), plus [libpng/OpenJPEG candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47544280070), plus [libtiff candidate run #2](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47544553992) (temporary artifact retention).

## Build policy

- Development and source changes are managed in GitHub.
- Android builds are intended to run on standard GitHub-hosted Actions runners; no local Android Studio/SDK/NDK setup should be required for contributors following the documented workflow.
- The full APK workflow supports manual dispatch and is also triggered by changes to the Android host/build staging inputs; dependency artifacts are pinned to successful CI runs.
- A green workflow must represent a real build of the application. Placeholder workflows that report success without producing a valid APK are not acceptable.
- Build outputs are CI artifacts; release APKs will be published only after licensing and device testing.

## Licensing and redistribution

This repository does not relicense ES-DE, ES-DE Companion, or third-party dependencies. Each component retains its own license and redistribution conditions. Before adding source, binaries, assets, or build dependencies, verify the applicable license and whether redistribution in this public repository and in an APK is permitted.

Do not add proprietary Android-only ES-DE code, extracted official APK contents, credentials, signing keys, or third-party binaries without explicit redistribution rights.

## Target device

The primary validation device is the AYN Thor dual-screen Android handheld. The implementation must still discover displays at runtime and handle unsupported Android/OEM display-launch policies gracefully.

## Documentation

- [Roadmap](ROADMAP.md)
- [Source provenance and licensing](SOURCES.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Android port and source-gap notes](docs/ANDROID-PORT.md)
- [Missing Android platform API inventory](docs/ANDROID-PLATFORM-API.md)
- [Reproducible Android archive audit](docs/ANDROID-ARCHIVE-AUDIT.md)
- [SDL2 Android host investigation](docs/SDL-ANDROID-HOST.md)
- [Android native dependency inventory](docs/ANDROID-DEPENDENCIES.md)
- [Companion integration analysis](docs/COMPANION-INTEGRATION.md)
- [Native touch investigation](docs/TOUCH-INPUT.md)
- [Build strategy](docs/BUILD.md)

Latest real application build: [ES-DE DualScreen Android build run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311), with [debug APK artifact](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311/artifacts/15967497265). The native `main` target, PDF converter, SDL2 host and APK package all built successfully for arm64-v8a. No Thor runtime test has been performed yet.\n\nLatest native dependency audit: [Expanded Android arm64 candidate ABI/dependency audit](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47591202632) — 21 shared libraries and 9 static archives inspected; all AArch64 and no unresolved shared-library dependencies. This remains a dependency audit, not a full ES-DE build.

Dual-display Android host probe: [GitHub Actions run #1](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47591631518). The project-owned host Activities and manifest compile with the pinned SDL 2.30.7 template. The probe uses a test SDL native entry point and is not an ES-DE APK.

The tracked Android host Gradle project also compiles in Java-only CI probe mode: [Android host Gradle project probe](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47592151334). This validates the host Gradle configuration and Activity sources, but skips the ES-DE native CMake target.

Android platform bridge and virtual input overlay: [NDK syntax check run #19](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47595417918) passed against the ES-DE 3.5.0 source headers, pinned SDL 2.30.7, and the candidate FreeType, HarfBuzz, and gettext headers. The tracked host Java/JNI surface audit and Gradle build also passed in [host Gradle probe run #18](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593932453). These checks verify declared method names and compile-time structure; they do not exercise JNI calls at runtime or link the full ES-DE native target.

The Android host now contains the initial Java JNI platform bridge and storage setup screen. CI compilation checks: [Gradle host run #11](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593527856) and [SDL host run #15](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593527837). These remain host probes, not an ES-DE build.


The restored overlay is a virtual-controller layer, not the requested direct-touch UI. The direct-touch hit-testing/gesture work remains separate and incomplete.
