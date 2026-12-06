# Roadmap

This roadmap tracks engineering milestones. A milestone is complete only when its stated verification has been performed and recorded.

## M0 — Repository and provenance

- [x] Create the public project repository.
- [x] Record ES-DE 3.5.0 tag and commit baseline.
- [x] Record Companion 1.1.2 and the localization project's pinned source baseline.
- [ ] Add a component-by-component license and redistribution review.
- [ ] Record checksums and provenance for all imported source archives.

**Exit criteria:** source origins and redistribution conditions are documented; no unreviewed proprietary code or binary is committed.

## M1 — Android build feasibility

- [x] Inventory all Android-specific files referenced by the ES-DE 3.5.0 CMake configuration.
- [x] Add a reproducible Python source-archive audit tool and a manually triggered GitHub Actions audit workflow.
- [x] Identify the ES-DE 3.5.0 Android SDL baseline: SDL 2.30.7 (`release-2.30.7`).
- [x] Document SDLActivity loading order, native entry point, template build versions, and the ES-DE target packaging question.
- [x] Add a manually triggered GitHub Actions SDL2 Android host probe workflow.
- [x] Run the SDL2 host probe successfully and retain the APK/checksum artifact.
- [x] Inventory direct Android link artifacts and record dependency versions explicitly listed in the ES-DE 3.5.0 release notes.
- [ ] Resolve the remaining Android FFmpeg, FreeImage, and pugixml version/build provenance gaps.
- [x] Build a maintained FreeImage 3.19.29 alternate candidate and verify its arm64 ELF dependencies; retain the exact ES-DE 3.5.0 FreeImage version as unresolved.
- [x] Build the six FFmpeg 8.1.1 shared-library candidates for arm64-v8a; retain the exact ES-DE Android FFmpeg version as unresolved.
- [x] Build GNU gettext 1.0/libintl and libiconv 1.19 as arm64-v8a shared-library candidates.
- [x] Build Poppler 26.06.0 as an arm64-v8a shared-library candidate; record GPL redistribution review as a release gate.
- [x] Build ICU4C 78.3 static libraries and data for arm64-v8a.
- [x] Build HarfBuzz 14.2.1 for arm64-v8a with ICU 78.3 and FreeType 2.14.3 enabled.
- [x] Build LunaSVG 3.5.0 and rlottie 0.2 as arm64-v8a static libraries from the pinned source archive in GitHub Actions.
- [x] Build pugixml 1.15 as an arm64-v8a candidate; retain the unresolved question of whether it is the exact v3.5.0 Android pin.
- [x] Build FreeType 2.14.3 as an arm64-v8a shared-library candidate.
- [x] Build HarfBuzz 14.2.1 as an arm64-v8a shared-library candidate.
- [x] Cross-compile ICU 78.3 and its static data library for arm64-v8a.
- [x] Build OpenSSL 4.0.1 and curl 8.20.0 as arm64-v8a shared-library candidates.
- [x] Build libgit2 1.9.4 against OpenSSL 4.0.1 for arm64-v8a.
- [x] Build libjpeg-turbo 3.1.4.1 as an arm64-v8a shared-library candidate.
- [x] Build libpng 1.6.58 and OpenJPEG 2.5.4 as arm64-v8a static-library candidates.
- [x] Build libtiff 4.7.1 as an arm64-v8a static-library candidate.
- [x] Assemble current native candidates and verify AArch64 ELF architecture plus all shared-library DT_NEEDED dependencies.
- [ ] Determine which inputs can be built from public source and which may be obtained as redistributable binaries.
- [x] Create the pinned full-application GitHub Actions toolchain workflow for arm64-v8a.
- [x] Produce a reproducible arm64-v8a build of the ES-DE 3.5.0 Android CMake target with the documented Android platform/overlay compatibility additions and pinned dependency candidates; package and verify a debug APK.

**Exit criteria:** CI builds the native core with pinned dependencies; build logs and dependency provenance are retained.

## M2 — Android host and platform layer

- [x] Add the project-owned Gradle/manifest/Activity host scaffold, runtime display-role manager and display mapping screen.
- [x] Compile the tracked host Gradle project (Java-only probe) and separately compile it with the pinned SDL 2.30.7 native host template using a test native entry point.
- [x] Add the buildable Android host and JNI boundary around the pinned SDL2 template and link it with the real ES-DE native module in the debug APK.
- [x] Add an MIT-licensed clean-room Android C++ platform bridge adapted from ES-DE-Plus and syntax-check it against the ES-DE 3.5.0 headers with the Android NDK.
- [x] Implement the initial Java JNI method surface, storage onboarding, resource-copy hooks, app discovery, game intent launch and device-status queries; compile the tracked host and SDL test APKs in CI.
- [ ] Runtime-validate the JNI calls, storage/resource installation and emulator launch behavior on Android; complete unimplemented app-discovery and RetroAchievements cases.
- [ ] Implement lifecycle, storage/SAF permissions, input, media, and emulator launch integration as required by the inspected source.
- [x] Add the MIT Android virtual-input overlay/model and renderer geometry adapter; pass NDK syntax checks against the ES-DE 3.5.0 source headers.
- [x] Link the restored virtual-input overlay into the real ES-DE Android native target and package it in the debug APK.
- [ ] Runtime-test the restored virtual-input overlay on AYN Thor.
- [ ] Implement direct native touch UI interaction separately from the virtual-input overlay.
- [x] Build a minimal ES-DE Android debug APK in GitHub Actions (arm64-v8a).
- [ ] Install and launch the debug APK on AYN Thor; validate startup, resources, storage and basic navigation.

**Exit criteria:** ES-DE launches on an Android device and core navigation/input/game-launch paths work.

## M3 — Companion integration

- [x] Convert the pinned Companion 1.1.2 app module into an Android library using the pinned AGP/Kotlin toolchain.
- [x] Reconcile manifest components, FileProvider authority, Application initialization, permissions, and ES-DE package-name assumptions for the combined APK.
- [x] Preserve the Chinese localization resources and source patch process using pinned upstream/localization commits.
- [x] Integrate Companion as an internal Activity, not a second separately installed app.
- [x] Build and verify a single APK containing the real ES-DE native module and the Chinese-localized Companion library in GitHub Actions.
- [ ] Runtime-verify that both Activities launch on their assigned AYN Thor displays and that both layouts work.

**Exit criteria:** one APK contains both ES-DE and Companion, and both screens can be opened independently on the target device.

## M4 — Dual-display management

- [x] Discover displays dynamically through Android DisplayManager.
- [x] Provide a physical upper/lower display mapping screen; do not hard-code Thor display IDs.
- [x] Persist the two layout choices (ES-DE upper / Companion lower; inverse).
- [x] Launch the Companion and ES-DE Activities on their assigned displays with launch-failure fallback.
- [ ] Runtime-validate both layouts and task placement on AYN Thor.
- [x] Connect Companion secondary-display resolution to the host's persisted ES-DE display role, preferring the configured target on multi-display devices; compile and merged-APK package checks passed in CI.
- [ ] Coordinate game launch, Companion visibility, lifecycle, and focus restoration without root or Shizuku.

**Exit criteria:** both layouts work on AYN Thor; unsupported display policies fail gracefully on other devices.

## M5 — Native touch interaction

- [ ] Translate Android pointer/touch events into ES-DE UI interaction.
- [ ] Support tap selection, scroll/drag, and long-press without confusing a scroll for a click.
- [ ] Support configurable single-tap or double-tap game activation (default: double-tap).
- [ ] Add an option to enable/disable native touch interaction (default: enabled).
- [ ] Retain the existing virtual input overlay as an independently configurable option.
- [ ] Ensure touch on each display is routed only to the app shown on that display.

**Exit criteria:** game lists, system lists, menus, and settings are directly operable by touch; physical controller operation remains functional.

## M6 — Stabilization and release

- [ ] Test install/update without replacing official ES-DE or standalone Companion.
- [ ] Test both display layouts, game launch/exit, focus restoration, storage access, media, and touch.
- [ ] Verify application ID `org.es_de.frontend.ds`.
- [ ] Publish signed release APKs only after signing and redistribution policies are documented.
- [ ] Publish release notes and known limitations.

**Exit criteria:** reproducible CI build and documented AYN Thor test results.
