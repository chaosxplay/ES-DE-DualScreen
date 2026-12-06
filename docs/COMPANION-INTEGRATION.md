# Companion integration analysis

## Exact source baseline inspected

- Repository: `RobZombie9043/es-de-companion`
- Commit: `8789c5723e6aa553841f5f0f67840e1c03eff472`
- Companion version: 1.1.2
- License file at this commit: MIT License, copyright 2026 RobZombie9043.

The pinned commit is used here rather than the moving default branch. Keep the upstream MIT notice and any other required notices when integrating or modifying this code. This document does not grant rights to any third-party assets or dependencies bundled by the project; those must be reviewed separately.

## Current Gradle structure

At the pinned commit:

- `settings.gradle.kts` includes only `:app`.
- The module applies `com.android.application`, Kotlin Android, Compose, Kotlin serialization, ktlint, and detekt plugins. The version catalog includes an application plugin alias but no library plugin alias; the integrated root build must add a `com.android.library` alias using the same pinned AGP version.
- Namespace and application ID are both `com.esde.companion`.
- minSdk is 29; targetSdk and compileSdk are 35.
- Java and Kotlin target 17.
- The module enables Compose and BuildConfig.
- Dependencies include AndroidX Compose, Navigation, DataStore, Media3, Coil, coroutines, serialization, security crypto, WebView, and the RetroAchievements API dependency.

The pinned version catalog sets Gradle wrapper 9.5.0, Android Gradle Plugin 9.3.2, Kotlin 2.2.10, and Java/Kotlin bytecode target 17. Its dependency repositories include Google, Maven Central, and JitPack (the RetroAchievements API dependency is fetched from JitPack); the root repository policy is `FAIL_ON_PROJECT_REPOS`.

For a single-APK integration, the module must become a library or be reorganized into an equivalent in-process feature module. Remove application-only configuration such as `applicationId`, application signing configuration, app output naming, and the standalone update APK variant logic. Preserve the namespace/package for existing Kotlin source unless there is a deliberate package migration.

## Manifest integration checklist

The pinned Companion manifest currently declares:

- `CompanionApplication` as the Application class.
- `MainActivity` as an exported launcher Activity with both LAUNCHER and HOME intent filters.
- Storage permissions including `MANAGE_EXTERNAL_STORAGE` and legacy `READ_EXTERNAL_STORAGE`.
- Internet and `REQUEST_INSTALL_PACKAGES` permissions for the update checker.
- Network, Wi-Fi, Bluetooth, and vibration permissions.
- `StorageMountReceiver`.
- Thor-specific `CompanionAccessibilityService`.
- A FileProvider whose authority is `${applicationId}.fileprovider`.

Integration work must decide deliberately which components remain. In particular:

1. The final APK must have one deliberate launcher entry point; Companion must not accidentally remain a second launcher/HOME app.
2. Keep the Companion Activity as an internal activity that the host can start on the selected display. Set its exported state according to the final launch model.
3. Merge receiver and service declarations only if their features are retained and their permissions/exported behavior is correct.
4. Re-check FileProvider authority and paths after the final application ID becomes `org.es_de.frontend.ds`.
5. Review permissions against the combined application's actual behavior; do not blindly copy all permissions.
6. Verify the merged manifest in CI, not just the source manifests.

## Application initialization

`MainActivity` obtains its dependency container through:

```kotlin
(application as CompanionApplication).appContainer
```

`CompanionApplication.onCreate()` creates `AppContainer` and configures the singleton Coil image loader. A combined host must preserve this initialization contract.

One viable approach is to make the Companion Application class extensible and have the host Application subclass it, call `super.onCreate()`, then initialize the ES-DE native host. Another is to refactor the container/image-loader initialization behind an explicit application bootstrap component. The final choice must be made after the ES-DE Android host lifecycle is designed.

## Existing display logic worth reusing

The pinned source already contains useful unprivileged display primitives:

- `SecondaryDisplayResolver` obtains a `DisplayManager`, reads the current display from a visual Activity context on API 30+, and selects a connected display with a different ID.
- `CompanionDisplayHolder` stores the display ID reported by Companion's own Activity in `onStart()`.
- `AppLauncher` uses `ActivityOptions.setLaunchDisplayId()` when a display ID is supplied.

These are useful starting points, but the resolver's “first display other than current” rule is only a two-display shortcut. The new shared DualDisplay manager must own the authoritative logical-to-physical mapping for both supported layouts and handle display changes, missing displays, and failed launch requests.

Do not copy the Thor root-only focus helper into the core dual-display path.

## Root-dependent code that must be isolated or replaced

`GameLaunchOverrideCoordinator` currently uses Thor privileged-shell helpers to:

- wait for an app to obtain display focus,
- reclaim focus,
- force-stop a launched app on game end.

The source comments explicitly describe these operations as Thor-only/best-effort and note the absence of a public unprivileged API for force-stopping another app. `ThorFocusedDisplay` also reads window focus through a root shell.

The integrated application must not make these root-shell operations a requirement. Replace the dual-screen-critical behavior with lifecycle/task coordination that the app is allowed to perform. Keep optional Thor-specific privileged features isolated and disabled when unavailable. Do not claim that Android exposes a general public API for arbitrarily moving focus between unrelated applications.

## ES-DE launch and update assumptions

- `MainActivity` contains the ES-DE package constant `org.es_de.frontend` for its “launch ES-DE when Companion starts” setting. In the integrated APK this must launch the in-process ES-DE host Activity rather than the old standalone package.
- `GitHubUpdateRepository` is hardcoded to check releases from `RobZombie9043/es-de-companion` and download a standalone Companion APK. That self-update path must be disabled, removed, or replaced with the combined project's update/release mechanism. Otherwise users could be offered an APK that replaces the integrated app with the standalone Companion.
- Other App Dock / app launcher paths that target installed external applications can remain, but any self-package or ES-DE package assumptions must be audited.

## ES-DE log integration

The Companion data layer accepts a configured ES-DE folder path and reads:

```text
<configured ES-DE folder>/logs/es_log.txt
```

`EsdeLogFileRepository` tails the log with a parent-directory `FileObserver`, a fallback poll (3 seconds by default), UTF-8 decoding, and startup anchoring so it does not replay the entire historical log into the UI.

This is a useful integration boundary. The combined application should keep the log path configurable and ensure the ES-DE host writes the expected log at the same location. Shared process identity does not remove Android external-storage permission requirements; validate the actual storage mode and SAF/All Files Access behavior on the target Android version.

## Recommended conversion sequence

1. Add the pinned upstream Companion source as a separately tracked integration input; do not copy a moving master snapshot.
2. Apply the existing Chinese localization project's pinned source patches and resources.
3. Convert the Android application module to a library module and remove standalone app-only configuration.
4. Merge the Companion manifest into the host manifest and resolve all authorities/relative class names.
5. Preserve the Companion Application initialization contract.
6. Replace the self-update path and standalone ES-DE package launch with host-aware actions.
7. Connect Companion's display resolver to the shared DualDisplay manager.
8. Remove root-shell dependence from dual-screen-critical behavior.
9. Build the merged manifest and APK in CI; then test on AYN Thor.

## Implemented library integration and CI verification

The pinned Companion source is now staged reproducibly as an Android library module by `tools/prepare-companion-library.py`. The CI workflow checks out exact commits rather than following moving branches:

- Upstream: `RobZombie9043/es-de-companion@8789c5723e6aa553841f5f0f67840e1c03eff472` (1.1.2, MIT)
- Localization: `chaosxplay/ES-DE-Companion-Chinese@919fdf1beaf6b465f79ef7d8b72a77e227b668d8`
- SDL Android Java host: `libsdl-org/SDL@9519b9916cd29a14587af0507292f2bd31dd5752` (2.30.7)

The staging script runs the localization repository's verified `tools/apply_source_patches.py`, merges its English fallback resource additions, and copies the Simplified Chinese and Taiwan Traditional Chinese resource sets into the generated module. It then:

- Converts the Companion `app` module into a `com.android.library` module while preserving the `com.esde.companion` namespace.
- Removes the Companion Application class declaration from the library manifest and removes the standalone LAUNCHER/HOME intent filters from `.ui.MainActivity`; the Activity becomes internal (`exported=false`).
- Preserves the receiver, Thor accessibility service, FileProvider and permission declarations for the combined manifest to merge.
- Makes `CompanionApplication` extensible; the host `DualScreenApplication` inherits it so the original `AppContainer` and Coil singleton image loader initialize.
- Redirects the in-app update repository to `chaosxplay/ES-DE-DualScreen`, avoiding the standalone Companion APK updater.
- Changes the Companion "launch ES-DE" package target to `org.es_de.frontend.ds`.
- Includes the upstream MIT license notice in the generated module's APK assets.

The root build now uses the Companion-pinned Gradle 9.5.0 / AGP 9.3.2 / Kotlin 2.2.10 toolchain. The AGP 9 compatibility flags `android.builtInKotlin=false` and `android.newDsl=false` are retained because the pinned Companion build applies the external Kotlin Android plugin and uses the legacy Android DSL.

### Successful CI results

1. [Companion library integration probe](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47606355907) — built a single host APK containing the Companion library, verified the package ID, Companion DEX package and merged internal Activity declaration.
2. [Full ES-DE + Companion APK build](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47606355879) — built the real ES-DE native module and the localized Companion library together into one arm64-v8a debug APK.
3. [Full debug APK artifact](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47606355879/artifacts/15969855547).
4. APK SHA-256: `4f84d3e443c5d031f450b97407236204b921e9d0e4f69cfd792258d1819eff0f`.

This confirms build-time integration, source/resource inclusion and manifest/DEX packaging. It does **not** prove that the activities are correctly placed on the two physical AYN Thor displays, that the Companion UI starts without runtime exceptions, or that its external-storage and accessibility features work in the combined package. Those remain device-validation tasks.

### Remaining integration work

- A visible **Configure dual-screen layout** entry is now injected into Companion's UI settings. It opens the host-owned `DisplaySetupActivity`, where the user can map detected displays to physical upper/lower roles and choose either ES-DE/Companion layout. The localized label is present in English, Simplified Chinese and Taiwan Traditional Chinese.
- Companion's `SecondaryDisplayResolver` still uses its upstream first-other-display rule. On the target two-display Thor this resolves the only other screen; devices with more than two displays will need a direct connection to the host's authoritative mapping.
- Test game start/exit, Companion persistence, focus behavior and optional Thor privileged features on the actual device.
- Verify the Chinese strings in the installed APK on device and review all third-party redistribution obligations before publishing a release.

### Display setup entry and latest combined APK

The preparation script now inserts a `DualScreenLayoutSetting` button into Companion's localized UI settings. It launches the host Activity by explicit component name, avoiding a reverse Gradle dependency from the Companion library to the host app. The button label is merged into the English fallback, Simplified Chinese and Taiwan Traditional Chinese resources.

The host's `DualDisplayManager` discovers active displays through `DisplayManager`, persists the user's physical upper/lower mapping and selected layout, and `LauncherActivity` starts the Companion and ES-DE Activities on the assigned displays using `ActivityOptions.setLaunchDisplayId()`.

Latest full build with this settings entry:

- [Full build run #16](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47607717490)
- [APK artifact](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47607717490/artifacts/15970061584)
- APK SHA-256: `ccab6f61bc40ef33cd0493a5cae57f28c8b1cdda8e7f6d0f0f7e4bf0cbabf2cf`
- CI verified `dual_screen_setup` in the APK resources and both `zh-rCN` and `zh-rTW` resource configurations.

The display manager and launch wiring are compile/package verified only. Actual placement, visibility, touch routing, and focus behavior still require an AYN Thor runtime test.
