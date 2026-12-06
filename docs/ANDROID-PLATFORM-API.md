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

## Call-site-derived C++ signatures

The following parameter and return types can now be inferred directly from the available C++ call sites. They are proposed replacement declarations, not recovered original declarations. The Android implementation is still absent, so ownership, threading, error-code conventions, and exact original signatures remain unverified.

```cpp
namespace AndroidVariables {
    extern std::string sExternalDataDirectory;
    extern std::string sInternalDataDirectory;
    extern bool sHold;
    extern bool sIsHomeApp;
    extern std::string sROMDirectory;
    extern bool sResetTouchOverlay;
}

namespace Utils::Platform::Android {
    bool checkConfigurationNeeded();
    void startConfigurator();
    void setDataDirectories();
    void setROMDirectory();

    bool checkEmulatorInstalled(
        const std::string& packageName,
        const std::string& activityName);

    int checkRACoreInstalled(
        const std::string& packageName,
        const std::string& coreFile);

    int launchGame(
        const std::string& packageName,
        const std::string& activityName,
        const std::string& action,
        const std::string& category,
        const std::string& mimeType,
        const std::string& dataUri,
        const std::string& startPath,
        const std::string& romRaw,
        const std::map<std::string, std::string>& stringExtras,
        const std::map<std::string, std::string>& stringArrayExtras,
        const std::map<std::string, std::string>& integerExtras,
        const std::map<std::string, std::string>& booleanExtras,
        const std::vector<std::string>& activityFlags,
        bool launchOnOtherScreen);

    std::string getInternalDirectory();
    std::string getExternalDirectory();

    void getInstalledApps(
        std::vector<std::pair<std::string, std::string>>& appList,
        bool gamesOnly,
        bool importMediaAdditional);

    bool checkNeedResourceCopy(const std::string& buildIdentifier);
    void setupFontFiles();
    void setupLocalizationFiles();
    bool setupResources(const std::string& buildIdentifier);
    bool getCreateSystemDirectories();
    void printDeviceInfo();
    std::pair<int, int> getWindowSize();

    bool getBluetoothStatus();
    int getWifiStatus();
    int getCellularStatus();
    std::pair<int, int> getBatteryStatus();

    void onResume();
}
```

### Return-value evidence and caveats

- `checkConfigurationNeeded()`, `checkEmulatorInstalled()`, `checkNeedResourceCopy()`, and `getCreateSystemDirectories()` are used as boolean conditions.
- `checkRACoreInstalled()` has observed caller handling for `1` (installed), `0` (not installed), `-1` (timeout), and `-2` (exception/unknown failure).
- `setupResources()` is treated as an error flag: a true result logs a resource-copy failure.
- `getWifiStatus()` is compared with `1`; `getCellularStatus()` is considered present at values greater than or equal to `1`.
- `getBatteryStatus()` returns a pair. The caller treats `(-1, -1)` as no battery, first value `1` as charging, and second value as capacity.
- `launchGame()` returns an integer, but the complete caller-side return-code handling must be inspected before assigning meanings to its values.
- The `launchGame()` argument maps are `std::map<std::string, std::string>`; activity flags are `std::vector<std::string>`; the final `launchOnOtherScreen` argument is a bool.
- The two booleans passed to `getInstalledApps()` are the game-only filter and the additional-media import option.

## InputOverlay call-site contract

The absent `InputOverlay.h/.cpp` is used by the Android and iOS branches. The available call sites establish this minimum surface:

```cpp
class InputOverlay {
public:
    enum TriggerButtons {
        TRIGGER_LEFT,
        TRIGGER_RIGHT
    };

    static InputOverlay& getInstance();

    void init();
    void update(float deltaTime);
    void render(const Transform4x4f& transform);

    int getButtonId(
        Uint32 eventType,
        int fingerId,
        float x,
        float y,
        bool* releasedButton = nullptr);

    void createButtons();
    void clearButtons();
    void resetFadeTimer();
    void unselectAllButtons();
};
```

This is an inferred interface only. In particular, the original enum values, transform parameter form, SDL event type alias, internal button layout, rendering assets, and touch-ID lifetime rules are not available in the source archive.

Observed behavior requirements:

- `getButtonId()` is called for `SDL_FINGERDOWN`, `SDL_FINGERUP`, and `SDL_FINGERMOTION`.
- `-2` is the caller-visible sentinel for a touch that is not handled by the overlay.
- `releasedButton` is used during motion to synthesize a release when a finger leaves a pressed control.
- Button IDs map to SDL controller button IDs, with custom left/right trigger IDs.
- `init()` is called at startup and after returning from a game; it should therefore be safe to call more than once.
- `createButtons()`, `clearButtons()`, and `resetFadeTimer()` are called by the Android/iOS touch-overlay settings UI.
- `unselectAllButtons()` is called when the game importer blocks normal rendering/input, to avoid stuck virtual buttons.
- `update()` and `render()` are called only while the existing `InputTouchOverlay` setting is enabled.

A compatible replacement must preserve the virtual controller overlay separately from the new native UI touch path. Do not make the overlay's enabled state control whether normal ES-DE UI touch events are accepted.

## First implementation baseline: Android C++ platform bridge

A clean-room Android platform bridge from the MIT-licensed ES-DE-Plus project has been adapted into:

- `android-host/native/PlatformUtilAndroid.h`
- `android-host/native/PlatformUtilAndroid.cpp`

Source provenance and the retained MIT notice are recorded in `SOURCES.md` and `android-host/native/THIRD_PARTY_NOTICES.md`. The JNI export names were adapted from the ES-DE-Plus Activity package to this project's `org.esde.frontend.ds.EsdeActivity`.

The adapted C++ implementation passed an NDK syntax-only compile against the supplied ES-DE 3.5.0 source headers and SDL 2.30.7 headers:

- Workflow: [Android platform bridge compile check run #4](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593003288)
- NDK: 27.2.12479018
- Target: arm64-v8a, Android API 29
- Result: C++ syntax check passed.

**Current implementation status:** the corresponding Java instance methods are now implemented in `EsdeActivity` and `AndroidPlatformBridge.java` for storage/configuration, resource copying, app discovery, intent launch, device status and lifecycle. `StorageSetupActivity` requests Android all-files access and lets the user choose absolute data/ROM paths. The tracked Java host compiled successfully in the Gradle CI probe: [run #11](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593527856). The SDL native host probe also rebuilt with these Java classes: [run #15](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47593527837).

**Important remaining work:** the bridge has not yet been linked into the actual ES-DE `main` native module or runtime-tested on Android/AYN Thor. Resource/font/locale assets still need to be staged into the APK by the production build workflow. The separate InputOverlay source is also still missing. The bridge's use of atomic state and lifecycle-event handling is an adaptation choice, not recovered official Android implementation detail.
