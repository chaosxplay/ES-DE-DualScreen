# Source provenance and licensing

This file records upstream source baselines. It is not a blanket license for every file, asset, or transitive dependency.

| Component | Repository | Pinned reference | License/provenance note |
|---|---|---|---|
| ES-DE frontend | https://gitlab.com/es-de/emulationstation-de | `v3.5.0` / `50e4b600ae533d772bae3ff880d11a09b05dbe84` | The supplied archive includes an MIT license. Preserve its copyright and permission notice when redistributing covered source. Review third-party components separately. |
| ES-DE Companion | https://github.com/RobZombie9043/es-de-companion | `8789c5723e6aa553841f5f0f67840e1c03eff472` | The pinned upstream commit includes an MIT license. Preserve its notice. Review bundled assets and transitive dependencies separately. |
| ES-DE-Plus Android platform bridge | https://github.com/sayenah/ES-DE-Plus | `ab78beb80bdcfc56c4ec9f9f052f95216fe6da08` | MIT-licensed clean-room Android platform bridge, adapted for this project's SDL Activity/JNI package. See `android-host/native/THIRD_PARTY_NOTICES.md`. Compatibility with ES-DE 3.5.0 is still being checked. Do not treat this bridge as official ES-DE Android source. |
| Companion Chinese localization | https://github.com/chaosxplay/ES-DE-Companion-Chinese | Commit `919fdf1beaf6b465f79ef7d8b72a77e227b668d8` (observed current main head during initial integration review) | This is the project's own localization/patch repository. It currently has no repository-level license declaration. Do not infer a general reuse license for all contents from the upstream Companion MIT license. Preserve attribution and review ownership of each localized resource and patch before copying them here. |

## ES-DE archive

- Supplied archive: `emulationstation-de-v3.5.0.zip`
- Size: 81,714,170 bytes
- Archive entries: 6,130
- Tag: `v3.5.0`
- Commit: `50e4b600ae533d772bae3ff880d11a09b05dbe84`

The archive's root `LICENSE` contains MIT terms and notices for ES-DE. The Android-specific gaps are recorded in [ANDROID-PORT.md](docs/ANDROID-PORT.md).

## Redistribution rules for this repository

1. Retain each upstream component's license and copyright notices.
2. Do not treat an upstream project's license as applying automatically to dependencies, artwork, logos, fonts, codecs, or other bundled assets.
3. Do not commit official ES-DE Android APK contents or proprietary Android-only code.
4. Do not commit signing keys, credentials, or private configuration.
5. Before publishing an APK, generate a third-party notices/license inventory for everything packaged in it.
6. The overall license for this integration repository and its original modifications has not yet been selected. No root-level license is added at this stage.
