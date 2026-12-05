# Cloud build strategy

## Goal

Contributors should not need to install Android Studio, Android SDK, Android NDK, or CMake locally. The intended build environment is GitHub Actions on a standard GitHub-hosted Linux runner.

## Current status

There is not yet a complete Android Gradle project or a verified end-to-end APK build. Consequently, this repository intentionally does not contain a placeholder workflow that reports success without building the application.

## Planned CI characteristics

- Standard GitHub-hosted Ubuntu runner.
- Pinned JDK version compatible with the selected Android Gradle Plugin.
- Pinned Android SDK platform/build-tools versions.
- Pinned NDK and CMake versions.
- Explicit ABI configuration, initially targeting the AYN Thor's supported Android ABI after device/build verification.
- Dependency caching keyed by Gradle files, CMake configuration, NDK version, and dependency lock/provenance data.
- Manual workflow dispatch for full builds during early development.
- Upload APKs and relevant build logs as workflow artifacts.
- Do not store signing keys or passwords in the repository. Release signing, if needed, must use protected GitHub secrets and a documented release process.

## Build stages

1. **Toolchain validation:** verify JDK, Gradle, SDK, NDK, and CMake versions.
2. **Dependency acquisition/build:** fetch only pinned and license-reviewed sources or redistributable artifacts.
3. **Native build:** compile the ES-DE core and Android platform layer for the selected ABI.
4. **APK assembly:** package native libraries, Android host, resources, and integrated Companion module.
5. **Verification:** inspect APK contents, package ID, ABI, manifest, and signing state; run available automated tests.
6. **Artifact publication:** upload a debug/test APK for device validation. Publish a release only after licensing and device testing.

## Trigger policy

Initially use `workflow_dispatch` for full builds. Add pull-request or push validation only after a fast, meaningful validation job exists. Avoid rebuilding large native dependencies for documentation-only changes.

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
