# Android port and source-gap notes

## Source baseline

- ES-DE: tag `v3.5.0`
- Commit: `50e4b600ae533d772bae3ff880d11a09b05dbe84`
- Companion: 1.1.2
- Companion localization source baseline: `8789c5723e6aa553841f5f0f67840e1c03eff472`

The ES-DE source archive supplied for this project is the basis for the initial inspection. The archive is not assumed to be a complete Android release source bundle.

## Observed gaps in the inspected archive

The archive inspection found that the following Android-related paths were not present in the supplied source archive, while the Android CMake configuration references Android-specific inputs:

- `android/` and the expected Android library/dependency directory.
- Android-specific SDL integration paths under `external/`.
- `es-core/src/InputOverlay.cpp` and `es-core/src/InputOverlay.h`.
- `es-core/src/utils/PlatformUtilAndroid.cpp` and `es-core/src/utils/PlatformUtilAndroid.h`.

The exact dependency list and every referenced path must be re-verified against the checked-in archive and CMake files before writing build scripts. This note is an inventory starting point, not a complete forensic report.

## Functional implications

### CMake and native linking

Missing Android dependency artifacts prevent the existing Android CMake configuration from being assumed buildable as-is. The required libraries, versions, ABI filters, compiler flags, and source/binary provenance must be inventoried. No dependency should be downloaded or redistributed until its license and provenance are checked.

### Android platform functions

The missing Android platform utility implementation means Android-specific calls required by the frontend need a compatible implementation or a legitimately available source counterpart. The interface declarations and call sites must be inspected before implementing replacements.

### Virtual input overlay

The Android developer documentation describes a virtual touch input overlay. The missing overlay source files therefore need to be restored from an authorized source or reimplemented against the inspected input interfaces if the feature is to be retained.

This virtual overlay is distinct from native touch interaction. The user's AYN Thor test confirmed that the stock ES-DE Android build accepts the virtual input overlay but does not directly operate game lists, menu items, or on-screen UI content by tapping. This project plans to retain the overlay and add native touch interaction.

## Important legal and technical boundary

- Do not reverse engineer, decompile, extract, or copy proprietary code from the official Android APK.
- Do not assume that a path omitted by `.gitignore` is necessarily closed-source; verify its origin and license independently.
- Prefer public upstream source, independently written compatible implementations, and dependencies with explicit redistribution permission.
- Keep source notices and license files with imported components as required.
- Do not place official APK payloads, private keys, credentials, or unlicensed binaries in this public repository.

## Required next investigation

1. Parse the Android branches of the root and `es-core` CMake files.
2. Produce a complete list of referenced files, libraries, imported targets, and generated artifacts.
3. Compare that list against the supplied archive's actual contents.
4. Inspect the public Companion pinned commit's Gradle configuration, manifest, providers, services, and package assumptions.
5. Choose reproducible source-build or redistributable dependency paths.
6. Only then define the first real Android CI workflow.
