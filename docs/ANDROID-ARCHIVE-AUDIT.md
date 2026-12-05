# ES-DE 3.5.0 Android archive audit

## Input

- File: `emulationstation-de-v3.5.0.zip`
- SHA-256: `9dcff4fc296936000b1e05c6dfc353a24db2a5a5ad78a8c851541f1df5741bdd`
- ZIP entries: 6,130
- Project directory in archive: `emulationstation-de-v3.5.0/`
- Tag/commit baseline: `v3.5.0` / `50e4b600ae533d772bae3ff880d11a09b05dbe84`

## Automated audit result

The repository tool `tools/audit_esde_android_archive.py` ran against the supplied archive.

- Checks: 43
- Missing Android build inputs: 39
- Present structural markers: 4

The four present markers are not proof of a complete Android build. They confirm that the source contains an Android CMake target, a package-ID compile definition, SDL Android startup references in `main.cpp`, and a `.gitignore` rule for the Android host.

## Missing input categories

| Category | Missing items | Impact |
|---|---:|---|
| Android host | 2 | No Android app host directory or manifest in the archive |
| Android C++ platform files | 4 | Android CMake branch references missing InputOverlay and PlatformUtilAndroid files |
| Android include/source directories | 10 | Android dependency headers/source trees are absent |
| ABI native libraries | 21 | FFmpeg, SDL2 and other required shared/static libraries are absent under `android/libs/<ABI>/` |
| Generated ABI archives | 2 | CMake expects per-ABI LunaSVG and rlottie static archives |

## Android CMake behavior confirmed

- `es-app/CMakeLists.txt` builds Android C++ sources as `add_library(main MODULE ...)`, not as the desktop executable target.
- `es-core/CMakeLists.txt` adds the missing Android overlay and platform utility files.
- The root Android link configuration names 21 ABI-specific native libraries under `android/libs/${ANDROID_CPU_ARCH}/`.
- The root CMake configuration also expects `android_${ANDROID_ABI}/liblunasvg.a` and `librlottie.a`.
- The Android compile definition currently uses `ANDROID_APPLICATION_ID="org.es_de.frontend"`; the standalone dual-screen package target is `org.es_de.frontend.ds` and requires a consistent project-specific patch.

## Reproduction

Run with Python 3 (standard library only):

```bash
python tools/audit_esde_android_archive.py /path/to/emulationstation-de-v3.5.0.zip
```

Use `--strict` to return a non-zero exit code when required Android inputs are missing.

## Conclusion

The supplied ZIP is a valid ES-DE 3.5.0 source snapshot, but it is not a complete Android APK build input. A real Android build requires an independently prepared Android host, the missing platform source or compatible implementations, and a license-reviewed native dependency set. Do not attempt to bypass these gaps by copying code or binaries out of the official Android APK.
