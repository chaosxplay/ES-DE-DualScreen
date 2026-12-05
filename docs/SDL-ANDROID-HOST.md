# SDL2 Android host investigation

## Verified SDL baseline

The ES-DE 3.5.0 release notes identify **SDL 2.30.7** as the SDL version updated for Android. This project therefore pins the SDL Android host investigation to:

- Repository: https://github.com/libsdl-org/SDL
- Tag: `release-2.30.7`
- Tag commit: `9519b9916cd29a14587af0507292f2bd31dd5752`
- Official SDL Android project template: `android-project/`

This is a compatibility baseline derived from the ES-DE 3.5.0 release notes, not a claim that the missing ES-DE Android project used every file from this template unchanged.

## What the SDL 2.30.7 template confirms

The tagged SDL source contains an Android Gradle project and Java/JNI bridge. Its `SDLActivity`:

1. loads native libraries in this order: `SDL2`, then `main`;
2. invokes the native entry point `SDL_main`;
3. owns SDL's Android Activity lifecycle and dispatches Android events into SDL.

The tagged template's build settings are:

| Setting | SDL 2.30.7 template |
|---|---|
| Android Gradle Plugin | 8.1.1 |
| Gradle wrapper | 8.1.1 |
| Compile SDK | 34 |
| Target SDK | 34 |
| Minimum SDK | 19 |
| Default build mechanism | ndk-build |
| Default ABI filters | armeabi-v7a, arm64-v8a, x86, x86_64 |

These are template defaults only. The final combined application must reconcile them with the pinned Companion project, which has its own newer Gradle/AGP, Kotlin, SDK and minimum-SDK requirements. Do not copy the SDL template's root Gradle files wholesale into the final multi-module build.

## Relationship to the ES-DE CMake target

The supplied ES-DE 3.5.0 source has an Android-specific target:

```cmake
add_library(main MODULE ${ES_SOURCES} ${ES_HEADERS})
```

It links against a prebuilt `libSDL2.so` under `android/libs/${ANDROID_CPU_ARCH}/`. The CMake include path also expects `external/SDL_Android`.

SDL's Java host expects a native library named `libmain.so` and loads it after `libSDL2.so`. The naming and load order are compatible in principle, but the Android packaging details still need verification.

**Important packaging issue:** Android's Gradle external-native-build documentation says shared libraries are packaged by default. CMake distinguishes `SHARED` from `MODULE` library targets. Before wiring the ES-DE target to Gradle, the project must verify whether the existing `MODULE` target is packaged by the selected Android Gradle Plugin. The likely integration patch is to build the Android `main` target as `SHARED`, while preserving the `libmain.so` name expected by SDLActivity. This must be tested rather than assumed.

## Host integration decision

The intended final arrangement is:

- one Android application module and one application ID: `org.es_de.frontend.ds`;
- an ES-DE Activity derived from SDL 2.30.7's `SDLActivity`;
- SDL Java support classes from the pinned public SDL source;
- native SDL2 built for the selected ABI;
- ES-DE's native `main` shared library loaded by SDLActivity;
- Companion exposed as another Activity/screen in the same APK.

The SDL Activity is the native frontend host, not a second application. Companion can be another Activity in the same package. Multi-display placement and task/lifecycle coordination will be implemented above the SDL host; SDLActivity itself does not provide the complete dual-display policy.

## Smoke-test scope

The `SDL2 Android Host Probe` workflow builds a small test APK from the official SDL 2.30.7 Android template and a minimal native `SDL_main` implementation. It is intentionally **not** an ES-DE build and does not validate the missing ES-DE platform layer or third-party dependencies.

The probe verifies only that:

- the pinned SDL Java/JNI host can be built with the cloud Android toolchain;
- SDL2 and a `main` native module can be packaged into an APK;
- the resulting package ID can be set to the project's intended ID.

A passing probe reduces host/toolchain uncertainty but does not mean ES-DE has compiled or launched.

### First successful cloud probe

The first successful run was GitHub Actions run **#5** (run ID `47539651791`) on 2026-12-05, using project commit `88f4cb6b7da7f7ce4248fcaafbe9a2000f140521`.

Verified from the build log:

- Gradle build completed successfully with JDK 17, Android API 34, Build Tools 34.0.0, and NDK 25.2.9519653.
- APK package ID: `org.es_de.frontend.ds`.
- APK contains `lib/arm64-v8a/libSDL2.so` and `lib/arm64-v8a/libmain.so`.
- SHA-256 of the generated probe APK: `f48fc081063a87d31bb687d65dd6a7e260d71869623301bcfd888ef7a3a010e5`.
- GitHub artifact ID: `15941236457`; artifact name: `sdl2-android-host-probe`; expires after 7 days.

This probe uses SDL's ndk-build template. It validates the Java/JNI host and shared-library packaging, but **does not validate ES-DE's existing CMake `MODULE` target**, does not build ES-DE, and has not been installed or tested on the AYN Thor.

## Remaining blockers before a real ES-DE APK

1. Recover or independently implement the missing Android-only ES-DE source files, including `PlatformUtilAndroid.*` and `InputOverlay.*`.
2. Reconstruct the full Android native dependency set from pinned, redistributable sources or approved build artifacts.
3. Produce the exact include and ABI library layout expected by the ES-DE CMake configuration, or patch the build to use imported CMake targets cleanly.
4. Reconcile the ES-DE native target type and the final Gradle packaging configuration.
5. Reconcile SDL 2.30.7 host Java classes with the Companion module's Gradle/manifest/application requirements.
6. Verify the result on an actual AYN Thor.

## References

- ES-DE 3.5.0 release notes: https://git.es-de.org/application/es-de-frontend/releases
- SDL 2.30.7 Android README: https://github.com/libsdl-org/SDL/blob/release-2.30.7/docs/README-android.md
- SDL 2.30.7 Android host: https://github.com/libsdl-org/SDL/tree/release-2.30.7/android-project
- Android external native build packaging: https://developer.android.com/studio/projects/gradle-external-native-builds

### libc++ runtime correction and verified host APK

The first successful probe (run #5) exposed a legacy `libstdc++.so` dependency when its APK was included in the combined ABI audit. The probe script was corrected to set `APP_STL := c++_shared` and `APP_PLATFORM := android-29` in SDL's `Application.mk`.

The corrected probe succeeded:

- Workflow: [SDL2 Android Host Probe run #7](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47545130481)
- Project commit: `56d96e52f0b9e6cbbb65d28858f5de3716074697`
- Package ID: `org.es_de.frontend.ds`
- APK SHA-256: `caebbba3dbf9da6816597dbd1e805d090a731e00e6844a44236bd56fb6fb06c6`
- Artifact: [sdl2-android-host-probe](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47545130481/artifacts/15942454154), expires 2026-12-12.
- Native runtime: `libSDL2.so`, `libmain.so`, and `libc++_shared.so`; no `libstdc++.so` dependency was found in the corrected host libraries.

The earlier run #5 is superseded for future work. The corrected APK is still a host-only smoke test and has not been installed on the AYN Thor.
