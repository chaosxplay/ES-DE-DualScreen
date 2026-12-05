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
| ES-DE Companion | 1.1.2 |
| Companion localization project | `chaosxplay/ES-DE-Companion-Chinese` |
| Companion source baseline used by localization project | `8789c5723e6aa553841f5f0f67840e1c03eff472` |
| Android application ID target | `org.es_de.frontend.ds` |

These are project starting points, not a claim that the components have already been integrated or built together.

## Current status

This repository is at its initial planning stage. The ES-DE 3.5.0 source archive has been inspected, but the Android-specific source/dependency set required by its Android CMake path is incomplete in that archive. No integrated Android project or installable APK has been produced yet.

Work will proceed in verifiable stages:

1. Document source provenance, license obligations, and missing Android build inputs.
2. Establish a reproducible Android toolchain and dependency strategy in GitHub Actions.
3. Build or restore the required Android platform layer and native dependencies.
4. Integrate the Companion application module.
5. Implement dynamic dual-display placement and focus/lifecycle coordination.
6. Add native touch UI interaction while preserving the virtual input overlay.
7. Build, test, and publish APK artifacts only after the workflow genuinely builds the application.

## Build policy

- Development and source changes are managed in GitHub.
- Android builds are intended to run on standard GitHub-hosted Actions runners; no local Android Studio/SDK/NDK setup should be required for contributors following the documented workflow.
- Full APK builds will initially be manually dispatched to avoid unnecessary runs.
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
- [Companion integration analysis](docs/COMPANION-INTEGRATION.md)
- [Native touch investigation](docs/TOUCH-INPUT.md)
- [Build strategy](docs/BUILD.md)
