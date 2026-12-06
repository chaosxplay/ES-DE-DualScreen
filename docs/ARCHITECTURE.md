# Target architecture

## Design principles

1. Preserve the ES-DE C++ frontend wherever possible; do not rewrite the frontend UI or game-management core.
2. Keep the Android-specific host/platform implementation separate from the portable C++ core.
3. Integrate Companion into the same APK without depending on a second installed Companion package.
4. Treat logical roles (ES-DE / Companion) separately from physical display identifiers.
5. Never hard-code a display ID or assume that a particular numeric ID means upper or lower display.
6. Do not require root, Shizuku, or MacroDroid for normal dual-screen operation.
7. Keep native touch UI interaction separate from the legacy virtual-input overlay.

## Logical components

### ES-DE core

The upstream C++ frontend remains responsible for game systems, game metadata, gamelists, scraping, themes, navigation state, and existing game launch configuration. Android-specific behavior must be connected through explicit platform interfaces rather than scattered device-specific checks.

### Android host

The Android host owns the application process, Activity lifecycle, JNI bridge, storage access/SAF integration, Android permissions, media integration, emulator intents, and platform services required by the C++ core.

The target application ID is `org.es_de.frontend.ds`. This is a planned identifier and must be applied consistently to Gradle, manifests, providers, and any package-sensitive code.

### Companion module

Companion is expected to be integrated as an Android library or equivalent in-process module. The integration must review its Application initialization, launcher Activity declaration, manifest permissions, services, receivers, FileProvider authority, update logic, and assumptions about the original `com.esde.companion` package. Merely changing the Gradle plugin is insufficient.

### DualDisplay manager

Responsibilities:

- Enumerate displays at runtime using Android display APIs.
- Map logical roles to the currently selected physical display arrangement.
- Persist the user's selected layout.
- Launch or move the ES-DE and Companion activities to the selected displays when Android permits it.
- Detect unsupported display-launch behavior and present a safe fallback.
- Re-evaluate display assignments after display changes or process/activity recreation.

The two supported layouts are:

| Layout | Upper display | Lower display |
|---|---|---|
| Default | ES-DE | Companion |
| Inverse | Companion | ES-DE |

The mapping must be derived from runtime display information and device behavior, not fixed numeric IDs.

### Focus and game lifecycle manager

Responsibilities:

- Coordinate game launch from ES-DE.
- Preserve Companion visibility while a game runs when the device's Android task/display policy allows it.
- Track the ES-DE Activity/display assignment.
- Restore interaction focus to ES-DE after game exit.
- Avoid relying on root-shell window inspection.

Android may restrict launching activities onto secondary displays or background tasks. The manager must check capability and handle failure rather than promising behavior that the OS/OEM does not permit.

### Native touch input

Native touch interaction is an ES-DE UI feature, not just a controller overlay. The current Android event path routes SDL finger events to the virtual input overlay; direct UI hit testing needs a new pointer event path in the GUI component hierarchy. See [Native touch investigation](TOUCH-INPUT.md). The input layer should support pointer coordinates, hit testing, tap, scroll/drag, and long-press. It must distinguish a drag from a tap and avoid accidental game activation.

Planned defaults:

- Native touch interaction: enabled.
- Game activation: double-tap.
- Legacy virtual-input overlay: retained and independently configurable.

Touch events must remain scoped to the Activity/display receiving them. Companion retains its own native Android touch behavior.

## Proposed module layout

The final Gradle/CMake layout will be determined after the Android source and dependency inventory. The following is a logical separation, not a claim that these directories already exist:

- `android-host/` — Android application, Activities, lifecycle, permissions, JNI.
- `es-de-core/` — upstream C++ source and narrowly scoped patches.
- `companion/` — integrated Companion module and localization.
- `dual-display/` — display-role mapping and lifecycle coordination.
- `touch-input/` — ES-DE pointer/touch input adaptation.
- `build/` — pinned dependency and build scripts.
- `docs/` — architecture, source provenance, testing, and build instructions.

## Main integration risks

- Missing Android-only ES-DE source files and prebuilt dependencies.
- Differences between the upstream desktop CMake project and the official Android application build.
- SDL Android lifecycle and input integration.
- SAF/storage access and ES-DE's expected directory layout.
- Companion package/manifest/provider assumptions.
- OEM-specific secondary-display Activity/task restrictions.
- Native touch hit testing across the existing ES-DE UI.

## Shared physical display-role contract

The Android host owns the physical upper/lower mapping and the selected application layout. It resolves these into logical ES-DE and Companion display IDs and persists them in the app-private SharedPreferences file:

- Preferences file: `dual_display_settings`
- `esde_display_id`: currently resolved physical display ID for ES-DE
- `companion_display_id`: currently resolved physical display ID for Companion
- `upper_display_id` / `lower_display_id`: user-selected physical mapping
- `layout`: `ESDE_UPPER_COMPANION_LOWER` or `COMPANION_UPPER_ESDE_LOWER`

The integrated Companion module reads `esde_display_id` when resolving its secondary display. If that display is connected and differs from Companion's current display, it is preferred over the upstream "first display other than current" heuristic. If the host mapping is absent, stale, or points at the current display, Companion retains the upstream fallback behavior.

This is a same-application, same-UID preference contract; it does not require an exported provider or privileged permission. It improves multi-display selection determinism but does not itself guarantee Android will honor `ActivityOptions.setLaunchDisplayId()` on every OEM/device policy.
