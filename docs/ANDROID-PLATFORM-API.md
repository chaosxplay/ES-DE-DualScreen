# Android platform API inventory

## Purpose

The ES-DE 3.5.0 archive omits `es-core/src/utils/PlatformUtilAndroid.h/.cpp`, but public C++ call sites still show the Android platform contract expected by the frontend. This inventory records observed symbols and call sites so a compatible implementation can be designed without copying code from the official Android APK.

The exact original declarations and implementation details are unavailable in the supplied archive. Do not treat inferred signatures or behavior as verified.

## AndroidVariables fields referenced by available source

| Field | Observed use |
|---|---|
| `sExternalDataDirectory` | Logged during startup; returned by Android branch of `FileSystemUtil::getHomePath()` |
| `sInternalDataDirectory` | Logged during startup; returned by Android branch of `FileSystemUtil::getAppDataDirectory()` |
| `sHold` | Startup loop waits while this is true |
| `sIsHomeApp` | Controls home-app-specific quit/back behavior and menu entries |
| `sROMDirectory` | Returned by Android branch of `FileData::getROMDirectory()` |
| `sResetTouchOverlay` | Checked during startup to reset/reinitialize the overlay |

These fields must be given safe initialization and lifecycle semantics in a replacement. Their original types and ownership are not present in the archive.

## Android platform functions observed at call sites

| Function | Call-site area | Required responsibility indicated by call site |
|---|---|---|
| `checkConfigurationNeeded()` | `es-app/src/main.cpp` | Decide whether first-run configuration is required |
| `startConfigurator()` | `es-app/src/main.cpp` | Launch the Android configuration/onboarding flow |
| `setDataDirectories()` | `es-app/src/main.cpp` | Populate internal/external data directory variables |
| `setROMDirectory()` | `es-app/src/main.cpp` | Resolve/set the ROM directory |
| `checkEmulatorInstalled(package, activity)` | `es-app/src/FileData.cpp` | Verify an Android package/activity exists before launch/configuration |
| `checkRACoreInstalled(package, coreFile)` | `es-app/src/FileData.cpp` | Check RetroAchievements core availability |
| `launchGame(..., launchOnOtherScreen)` | `es-app/src/FileData.cpp` | Launch native Android game/emulator intent and honor ES-DE's screen-target argument |
| `getInternalDirectory()` | `es-app/src/FileData.cpp` | Supply Android internal data directory |
| `getExternalDirectory()` | `es-app/src/FileData.cpp` | Supply Android external data directory |
| `getInstalledApps(appList, gamesOnly, ...)` | `es-app/src/guis/GuiGameImporter.cpp` | Enumerate installed Android apps/games for the importer |
| `checkNeedResourceCopy(buildIdentifier)` | `es-app/src/main.cpp` | Decide whether bundled Android resources need copying/updating |
| `setupFontFiles()` | `es-app/src/main.cpp` | Install/copy font files needed by Android rendering/text |
| `setupLocalizationFiles()` | `es-app/src/main.cpp` | Install/copy localization files |
| `setupResources(buildIdentifier)` | `es-app/src/main.cpp` | Prepare/copy bundled Android resources and theme |
| `getCreateSystemDirectories()` | `es-app/src/main.cpp` | Read whether initial system directory creation was requested |
| `printDeviceInfo()` | `es-app/src/main.cpp` | Log Android device information |
| `getWindowSize()` | `Renderer.cpp`, `ViewController.cpp` | Return the effective Android window size |
| `getBluetoothStatus()` | `es-core/src/SystemStatus.cpp` | Provide Bluetooth status for the system status UI |
| `getWifiStatus()` | `es-core/src/SystemStatus.cpp` | Provide Wi-Fi status |
| `getCellularStatus()` | `es-core/src/SystemStatus.cpp` | Provide cellular status |
| `getBatteryStatus()` | `es-core/src/SystemStatus.cpp` | Provide battery level/status |
| `onResume()` | `es-app/src/main.cpp` | Respond to SDL/Android foreground-resume lifecycle |

## SDL Android dependencies visible in available source

The C++ application:

- includes `SDL2/SDL_main.h`;
- checks `SDL_AndroidGetExternalStorageState()` during startup;
- handles `SDL_APP_WILLENTERFOREGROUND`;
- handles Android SDL window resize events;
- initializes the Android virtual input overlay;
- reads Android internal/external storage directory values through `AndroidVariables`.

The Android host must use a compatible SDL2 Android lifecycle and provide the Java/native bridge expected by the selected SDL2 version. The CMake Android branch builds a shared module named `main`, so the host must load that native module using the SDL Android integration model.

## Dual-screen extension points

The existing `launchGame` call receives a `launchOnOtherScreen` boolean. This is the natural seam for the new display manager:

1. Keep the existing per-system/per-game screen-selection decision in ES-DE C++.
2. Convert the boolean into a logical target role (primary/other), not a numeric display ID.
3. Resolve that role to a currently connected display ID in the Android host.
4. Launch the target emulator/activity using Android display-launch options when supported.
5. Report failures back to ES-DE and fall back safely.

The C++ call site currently supplies only the boolean, not a display ID. Keep Android display IDs inside the Android layer.

## Implementation order

1. Recover all exact argument lists and expected return types from every call site.
2. Define a new `PlatformUtilAndroid.h` contract with explicit ownership/threading/lifecycle rules.
3. Implement the Android side through JNI and the custom SDL host.
4. Add unit tests for pure path/selection helpers and Android instrumentation tests for platform services.
5. Verify startup, storage onboarding, resource copy, emulator launch, and return-from-game on AYN Thor.
