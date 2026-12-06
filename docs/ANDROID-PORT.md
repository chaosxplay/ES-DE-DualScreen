# Android port and source-gap notes

## Source baseline

- ES-DE: tag `v3.5.0`
- Commit: `50e4b600ae533d772bae3ff880d11a09b05dbe84`
- Companion: 1.1.2
- Companion localization source baseline: `8789c5723e6aa553841f5f0f67840e1c03eff472`

The supplied ES-DE archive was inspected directly (6,130 ZIP entries; approximately 81.7 MB). It is a public source snapshot, not a complete Android application build bundle.

## Verified archive findings

### Android application project is absent

The archive contains no Android `AndroidManifest.xml`, Gradle build files, Gradle wrapper, Java sources, or Kotlin sources. The root `android/` directory is absent. Therefore, this archive alone does not contain the Android application/Activity host needed to package and launch ES-DE as an APK.

This finding describes the contents of the supplied archive; it does not establish whether any omitted upstream files are proprietary, available elsewhere, or subject to separate redistribution terms.

### Android-only ES-DE source files are absent

The root `.gitignore` explicitly ignores:

- `/android`
- `es-core/src/InputOverlay.*`
- `es-core/src/utils/PlatformUtilAndroid.*`

The ZIP contains none of these ignored paths. However, `es-core/CMakeLists.txt` adds the following files when `ANDROID` is enabled:

- `es-core/src/InputOverlay.h`
- `es-core/src/InputOverlay.cpp`
- `es-core/src/utils/PlatformUtilAndroid.h`
- `es-core/src/utils/PlatformUtilAndroid.cpp`

These are direct build blockers for the Android branch until their authorized source or compatible replacements are supplied.

### Android native dependency inputs are absent

The Android branch of the root `CMakeLists.txt` references headers under these paths:

- `external/curl/include`
- `external/ffmpeg-kit/src/ffmpeg`
- `external/freeimage/FreeImage/Source`
- `external/freetype/include`
- `external/gettext/gettext-runtime/intl`
- `external/harfbuzz/src`
- `external/icu/icu4c/source/common`
- `external/libgit2/include`
- `external/pugixml/src`
- `external/SDL_Android`

None of these directories are present in the supplied ZIP. The ZIP's `external/` directory contains only the top-level external build file and the included public subprojects such as CImg, GLM, LunaSVG, RapidJSON, rlottie, and utfcpp.

The Android link configuration also references per-ABI libraries under `android/libs/${ANDROID_CPU_ARCH}/`, including FFmpeg, curl, crypto/SSL, FreeImage, FreeType, libgit2, HarfBuzz, ICU, gettext, JPEG, Poppler, pugixml, and SDL2. No `android/libs/<ABI>/` files are present.

In addition, CMake expects `android_${ANDROID_ABI}/liblunasvg.a` and `android_${ANDROID_ABI}/librlottie.a`; these generated per-ABI directories are also absent from the archive.

### Package identifier needs a project-specific patch

The Android CMake branch defines:

```cmake
ANDROID_APPLICATION_ID="org.es_de.frontend"
```

The planned standalone application ID for this project is `org.es_de.frontend.ds`. The build must override or patch this definition consistently with the Android manifest, Gradle namespace/applicationId, providers, and any package-sensitive integration code. It must not overwrite the official ES-DE installation.

## Android native target shape

The inspected `es-app/CMakeLists.txt` has a dedicated Android branch that builds the C++ application sources as a shared module target named `main` (`add_library(main MODULE ...)`), linking the ES-DE core, PDF converter, LunaSVG, and common Android libraries. This is not the desktop executable target. The source archive does not include the Android Gradle/manifest host that would load and manage this native module, nor the referenced Android SDL integration directory. A custom host must therefore be designed around the actual SDL Android lifecycle and the CMake `main` shared-module output; it should not assume that wrapping a desktop executable in JNI is sufficient.

The C++ `main.cpp` includes SDL's main header and calls Android platform helpers during startup, including storage-state checks, resource/font/locale setup, and touch-overlay initialization. The host and platform implementation must satisfy those expectations or provide compatible replacements.

## Functional implications

### Android host and APK assembly

A custom Android host/project is required if no separately authorized Android project source is obtained. It must own the manifest, Activities, application lifecycle, JNI entry points, permissions, storage access, and APK assembly. The C++ CMake project by itself is not an APK project.

### Native linking

The Android CMake configuration cannot be built from this ZIP alone. The complete native dependency graph, exact versions, ABI support, compiler flags, and source/binary provenance must be inventoried. Each dependency must be built from authorized source or obtained as a redistributable artifact after license review.

### Android platform functions

The missing Android platform utility implementation means Android-specific calls required by the frontend need an authorized source counterpart or a compatible implementation based on inspected declarations and call sites.

### Virtual input overlay

The Android developer documentation (section “Touch input overlay”) says the virtual overlay is enabled by default and provides virtual buttons over the ES-DE interface. The corresponding `InputOverlay` source files are absent from the archive and are included by the Android CMake branch, so this functionality must be restored from an authorized source or reimplemented against the inspected input interfaces.

This virtual overlay is distinct from native touch interaction. The user's AYN Thor test confirmed that the stock ES-DE Android build accepts the virtual input overlay but does not directly operate game lists, menu items, or on-screen UI content by tapping. This project plans to retain the overlay and add native touch interaction.

## Important legal and technical boundary

- Do not reverse engineer, decompile, extract, or copy proprietary code from the official Android APK.
- Do not assume that a path omitted by `.gitignore` is necessarily closed-source; verify its origin and license independently.
- Prefer public upstream source, independently written compatible implementations, and dependencies with explicit redistribution permission.
- Keep source notices and license files with imported components as required.
- Do not place official APK payloads, private keys, credentials, or unlicensed binaries in this public repository.

The available C++ call sites also expose the expected Android platform API names and `AndroidVariables` fields. See [Android platform API inventory](ANDROID-PLATFORM-API.md) for the symbol-by-symbol map used to design a compatible replacement.

## Required next investigation

1. Identify the authorized origin and exact versions for the missing Android host and Android-only C++ files, if publicly available.
2. Parse all Android CMake targets and generate a complete file/library dependency manifest.
3. Decide which native dependencies can be built from source in CI and which redistributable artifacts are required.
4. Inspect the pinned public Companion source's Gradle configuration, manifest, providers, services, and package assumptions.
5. Design the new Android host and JNI boundary around the actual ES-DE entry points.
6. Only after the above, add the first real Android CI workflow.

## Project-owned Android host scaffold

A project-owned host scaffold now exists under `android-host/`:

- Gradle application namespace: `org.esde.frontend.ds`
- Application ID: `org.es_de.frontend.ds`
- Minimum API: 29
- Current ABI: `arm64-v8a`
- SDL Java host baseline: SDL 2.30.7
- `EsdeActivity` extends SDLActivity and requests the SDL2 and main native modules.
- `DualDisplayManager` enumerates active Android displays at runtime, persists the logical upper/lower mapping and layout choice, and uses `ActivityOptions.setLaunchDisplayId()` for display-targeted Activity launches.
- `LauncherActivity` launches the ES-DE activity and a temporary secondary-screen placeholder.
- `CompanionPlaceholderActivity` is explicitly temporary and must be replaced by the integrated Companion module.

The host Java/manifest integration has been compiled successfully in GitHub Actions:

- Workflow: [Dual-display host probe run #1](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47591631518)
- Artifact: [esde-dual-display-host-probe](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47591631518/artifacts/15962737362)
- Verified package: `org.es_de.frontend.ds`
- Verified native payload: SDL2 and a test `libmain.so` for `arm64-v8a`.

**Scope limitation:** the probe uses a tiny test `SDL_main`, not ES-DE's C++ sources. It proves that the host activities, manifest, SDL 2.30.7 template and Android packaging compile together. It does not prove that ES-DE's native module builds, that the two activities can be placed correctly on the AYN Thor, or that OEM task/focus policy will preserve both screens. The Companion placeholder is not the Companion application.

The tracked `android-host/` Gradle project itself has also passed a Java-only CI compile using Gradle 8.9, AGP 8.7.3, JDK 17 and the pinned SDL 2.30.7 Java support classes:

- Workflow: [Android host Gradle probe run #1](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47592151334)
- Artifact: [esde-host-gradle-project-probe](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47592151334/artifacts/15963212055)
- Verified package: `org.es_de.frontend.ds`

The host scaffold now also has a basic display-setup screen so a user can select which detected physical display is upper/lower and choose the normal or inverse layout. The first-run mapping is a convenience fallback (Android default display plus the first secondary display), not a permanent numeric-ID assumption.

This Gradle probe deliberately sets `HOST_PROBE` to skip the ES-DE native CMake target. It verifies the tracked Gradle/manifest/Java project, not the native application build.

## Java platform bridge and storage onboarding

The project host now exposes the Java instance methods expected by the adapted C++ JNI bridge. The initial implementation covers:

- internal/external/app-data/ROM directory paths;
- first-run configuration and Android all-files-access onboarding;
- copying bundled fonts, locale, resources and themes from APK assets;
- package/activity checks and installed-app inventory;
- Android intent construction, extras, flags and optional launch on the other logical display;
- battery, Bluetooth, Wi-Fi, cellular and window-size status;
- device information and foreground-resume callback.

The storage setup screen uses a separate project data directory by default (`/storage/emulated/0/ES-DE-DualScreen`) and a default ROM directory (`/storage/emulated/0/ROMs`); both can be edited. It requires Android's special all-files access permission on Android 11 and later. This is a sideload-oriented permission choice and needs a separate distribution/policy review if the app is ever targeted at a store.

The Java layer passed the tracked Gradle project probe and the SDL host probe after integration:

- [Gradle project probe run #11](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593527856)
- [SDL host probe run #15](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593527837)

These are compile/package checks only. Runtime behavior, SAF/all-files access, resource copying, emulator intent compatibility, and the Thor display-routing behavior remain unverified on hardware. The RetroAchievements core query currently returns the non-blocking unknown/timeout code, and the additional-media flag is not yet used by installed-app enumeration.

## Android virtual-input overlay source restoration

The public ES-DE 3.5.0 source archive omits the Android `InputOverlay` files, but the Android CMake branch expects them. This repository now carries an MIT-licensed overlay implementation adapted from ES-DE-Plus commit `ab78beb80bdcfc56c4ec9f9f052f95216fe6da08`, together with its platform-independent model. A staging script copies the files into the ES-DE source tree, adds the model translation unit to CMake, and adds a renderer geometry adapter based on the existing ES-DE renderer state.

The overlay's upstream-only cancellation calls were replaced with releases dispatched through the public ES-DE `InputConfig` and `Window::input()` APIs. The platform bridge, overlay model, and overlay renderer source all pass Android NDK syntax-only compilation:

- Workflow: [Android platform bridge and overlay syntax check run #19](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47595417918)
- Artifact: [compile manifest](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47595417918/artifacts/15964357173)
- ABI: `arm64-v8a`; Android API: 29; NDK: 27.2.12479018.

This is a source-level syntax check only. The ES-DE CMake target has not yet linked with the overlay, and visual behavior, touch routing, and stuck-input recovery have not yet been tested on AYN Thor. Direct manipulation of ES-DE menus and lists is a separate feature and is not provided by the virtual overlay.


## First full ES-DE Android APK build

The first real ES-DE Android debug APK was built successfully by the new full-build workflow:

- Workflow: [Build ES-DE DualScreen Android APK run #3](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311)
- Artifact: [esde-dualscreen-arm64-v8a-debug-apk](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47601964311/artifacts/15967497265)
- Application ID: `org.es_de.frontend.ds`
- ABI: `arm64-v8a`
- Minimum Android API: 29
- APK SHA-256: `7a7ecfa9b8f32862cf5db607c499d4630ea212c648c190da4d74246438f46d4e`

This is the first CI result that compiles the real ES-DE 3.5.0 Android CMake target `main`, rather than a test SDL entry point. The build also links the project Android platform bridge, the restored virtual-input overlay, the PDF converter and the current native dependency candidate set. APK inspection confirmed `libmain.so`, `libSDL2.so`, `libes-pdf-convert.so`, `libpoppler.so`, `libpoppler-cpp.so`, FFmpeg, FreeImage, FreeType, HarfBuzz, curl, libgit2, gettext, ICU, pugixml and the Android C++ runtime are packaged for arm64-v8a. The generated `en_US` and `zh_CN` gettext catalogs, fonts, resources and themes are also present in the APK assets.

### Build-time source preparation

The full build workflow uses the verified ES-DE 3.5.0 source archive and stages the missing Android-specific inputs at build time. It does not commit the unpacked ES-DE source tree or dependency binaries to this repository.

The staging script:
- copies the project-owned `PlatformUtilAndroid.h/.cpp` into `es-core/src/utils`;
- applies the MIT virtual-input overlay/model and renderer-geometry adapter using `prepare-esde-android-overlay.py`;
- changes the Android application-ID compile definition to `org.es_de.frontend.ds`;
- enables host-side gettext catalog generation so the Android APK contains compiled message catalogs;
- stages the pinned/candidate headers and libraries into the exact include and link paths expected by ES-DE 3.5.0;
- packages the ES-DE resources, themes, fonts and locale files as Android assets.

The first full build exposed one packaging-only issue: `libc++_shared.so` was supplied both through `jniLibs` and the NDK CMake output. The staging script now excludes that duplicate and lets the Android Gradle Plugin package the NDK runtime once. The subsequent build, APK package verification and artifact upload all passed.

### Remaining limitations

This build is not yet a completed dual-screen release:

- The second-screen activity is still `CompanionPlaceholderActivity`; the Chinese-localized Companion module is not integrated.
- The dual-display manager and launch routing have not been runtime-tested on AYN Thor.
- The JNI bridge, storage setup, emulator intent launch, and return-from-game lifecycle have only compile/package coverage, not device validation.
- The restored virtual-input overlay is included in the real native build but has not been runtime-tested on Thor.
- Direct native touch interaction with ES-DE game lists, menus and settings is not implemented.
- FFmpeg, FreeImage and pugixml candidates have unresolved exact-upstream Android pin questions; Poppler and other dependency redistribution obligations still require license review.
- The artifact is a CI debug APK, not a signed release build.

The next engineering step is to install this debug APK on AYN Thor, validate startup/resources/storage and both display layouts, then address any runtime defects before integrating Companion.
