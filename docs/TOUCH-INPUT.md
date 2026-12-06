# Native touch interaction investigation

## User-observed baseline

On the user's stock ES-DE Android 3.5.0 installation on AYN Thor:

- The virtual touch-input overlay works.
- Direct tapping on game lists, menus, and visible UI content does not operate those controls.

The Android developer documentation describes the overlay as virtual buttons drawn over the ES-DE interface. This is controller-style input emulation, not direct UI hit testing.

## What the supplied C++ source currently does

### SDL touch events are reserved for the virtual overlay

In `es-core/src/InputManager.cpp`, the Android/iOS event cases are:

- `SDL_FINGERDOWN`
- `SDL_FINGERUP`
- `SDL_FINGERMOTION`

Each case checks `InputTouchOverlay`. If the overlay is disabled, the handler returns false. If enabled, the event is passed to `mInputOverlay.getButtonId(...)`; a matching overlay button is converted into a `DEVICE_TOUCH` / `TYPE_TOUCH` input and sent to `Window::input()`.

This explains the observed behavior: the touch stream is currently used to activate virtual controller buttons rather than hit-test the rendered ES-DE controls.

### The current UI input path is controller/keyboard oriented

`Window::input()` forwards the abstract `InputConfig` / `Input` pair to the active GUI component. `GuiComponent::input()` forwards that same input to child components. The inspected C++ sources contain no general SDL mouse-button or mouse-motion handling path for GUI interaction.

The component hierarchy does expose useful building blocks such as parent/child relationships, component positions, sizes, transforms, visibility, and container cursor state. However, this is not yet a ready-made pointer hit-testing API.

## Required implementation direction

Do not simulate a D-pad direction for every tap. That would not provide reliable direct interaction with menu rows, toggles, selectors, and game entries.

Add a native pointer/touch event path to the GUI layer:

1. **Gesture recognition**
   - Track pointer/finger ID and down position.
   - Distinguish tap, double-tap, drag/scroll, and long-press.
   - Cancel tap activation when movement crosses the drag threshold.
   - Keep gesture timing and distance thresholds centralized and adjustable after device testing.

2. **Coordinate conversion**
   - Convert SDL's normalized finger coordinates to the ES-DE logical render coordinate system.
   - Account for current SDL window size, resize/orientation changes, and any renderer scaling/rotation.
   - Avoid using Android physical display coordinates as GUI coordinates without a verified transform.

3. **Hit testing**
   - Traverse visible GUI components from frontmost/topmost to backmost.
   - Convert the pointer through each component's transform before testing its local bounds.
   - Respect visibility, clipping, scroll offsets, overlays, and modal dialogs.
   - Prefer explicit pointer handlers for interactive containers and controls over a generic “tap means activate current focus” shortcut.

4. **Interactive component behavior**
   - Game list: first tap selects/focuses an entry; second tap on the same entry launches it.
   - System list: tap enters the selected system.
   - Menus: tap the row/control at the touched location.
   - Settings: tap toggles, opens selectors, and activates the appropriate control.
   - Scrollable lists: vertical drag scrolls; it must not accidentally activate the row under the release point.
   - Long press: expose a contextual action where that component supports one; game details/context actions are the initial target.

5. **Compatibility**
   - Native touch interaction defaults to enabled and can be disabled in settings.
   - Existing virtual input overlay remains available and independently configurable.
   - Controller and keyboard input continue through the existing `InputConfig` path.
   - Touch on ES-DE is delivered only to the ES-DE Activity/display; Companion retains its own Android/Compose touch handling.

## Planned defaults

| Setting | Default |
|---|---|
| Native touch UI | Enabled |
| Game activation | Double-tap |
| Virtual input overlay | Retained; user-configurable |
| Long-press actions | Enabled where supported |

A single tap on a game entry selects it; it does not launch it. Other controls use their natural single-tap behavior.

## Verification checklist

- [ ] Game list selection and double-tap launch.
- [ ] System list tap-to-enter.
- [ ] Menu row and settings control hit testing.
- [ ] Dropdowns, sliders, toggles, text fields, and modal dialogs.
- [ ] Smooth vertical scrolling with no accidental activation.
- [ ] Long press does not fire after a drag.
- [ ] Touch overlay still works when enabled.
- [ ] Controller/keyboard input remains unchanged.
- [ ] Both Thor display layouts route touch to the correct app.
- [ ] Game launch and return do not leave a stale pointer or pressed state.

## Virtual input overlay restoration work

The missing Android overlay implementation is now being restored from the public MIT-licensed ES-DE-Plus source at pinned commit `ab78beb80bdcfc56c4ec9f9f052f95216fe6da08`:

- `InputOverlay.h/.cpp`
- `InputOverlayModel.h/.cpp`

The model supplies platform-independent touch geometry, overlay layout, fade behavior, finger tracking, and virtual-button transitions. The renderer adapter obtains the current ES-DE logical viewport, rotation, window height, viewport rectangle, and GL drawable size from the existing renderer fields. The CMake staging script adds the model translation unit and makes the overlay implementation an explicit Android source.

The upstream ES-DE-Plus overlay used additional `InputManager::cancelTouchInput()` calls that do not exist in the supplied ES-DE 3.5.0 public source. Those calls have been replaced with a local release path that sends model-generated release transitions through the existing ES-DE `InputConfig` / `Window::input()` interfaces. This is an adaptation, not a verbatim copy of the upstream event-handling changes.

The Android NDK workflow has now syntax-checked the platform bridge and both overlay translation units using the pinned SDL, FreeType, HarfBuzz, and gettext headers: [run #19](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47595417918). This does not prove full CMake linking, visual correctness, touch-coordinate accuracy, or behavior on AYN Thor.
