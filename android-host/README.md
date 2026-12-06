# Android host scaffold

This directory contains the project-owned Android application host for the dual-screen build.

- Application ID: org.es_de.frontend.ds
- Minimum Android API: 29
- ABI currently targeted: arm64-v8a
- SDL baseline: SDL 2.30.7
- EsdeActivity is the SDL activity that loads the ES-DE main native module.
- DualDisplayManager discovers displays at runtime and keeps logical upper/lower roles separate from physical display IDs.
- LauncherActivity launches ES-DE and the secondary-screen activity on their assigned displays.
- CompanionPlaceholderActivity is temporary test UI only. It must be replaced by the integrated Chinese-localized Companion activity before release.

The native CMake path points to the ES-DE source root. The full APK build is not enabled yet: the missing Android platform implementation and touch overlay still need to be supplied, and all dependency artifacts must be assembled into the expected source/build layout.

The SDL Java support classes and resources are copied from the pinned SDL 2.30.7 android-project template by CI preparation. They are not copied from the proprietary ES-DE APK.
