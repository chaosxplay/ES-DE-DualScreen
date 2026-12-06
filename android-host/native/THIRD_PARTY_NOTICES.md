# Third-party notices

## ES-DE-Plus Android platform bridge

Files:
- PlatformUtilAndroid.h
- PlatformUtilAndroid.cpp

Source: https://github.com/sayenah/ES-DE-Plus
Pinned commit: ab78beb80bdcfc56c4ec9f9f052f95216fe6da08

The bridge is adapted for this project's SDL Activity class and JNI package. Its C++ translation unit has passed an Android NDK syntax-only compile against the supplied ES-DE 3.5.0 source archive and pinned SDL 2.30.7 headers. This is not a native link or runtime validation. Preserve the upstream copyright and permission notice below.

Copyright (c) 2024-2026 Northwestern Software AB
Copyright (c) 2020-2024 Leon Styhre
Copyright (c) 2014 Alec Lofquist

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.


## Android touch overlay

Files:
- `input-overlay/InputOverlay.h`
- `input-overlay/InputOverlay.cpp`
- `input-overlay/InputOverlayModel.h`
- `input-overlay/InputOverlayModel.cpp`

Source: https://github.com/sayenah/ES-DE-Plus
Pinned commit: `ab78beb80bdcfc56c4ec9f9f052f95216fe6da08`

The overlay is adapted to the ES-DE 3.5.0 Android call surface. The platform-independent geometry/model code is retained; the rendering bridge obtains the current viewport and drawable geometry from the ES-DE renderer. Calls to ES-DE-Plus-only touch cancellation APIs were replaced with a release path using the public ES-DE input/window interfaces. The platform bridge, overlay model, and overlay renderer translation units passed Android NDK syntax-only compilation in [workflow run #19](https://github.com/chaosxplay/ES-DE-DualScreen/actions/runs/47595417918). Full CMake linking and on-device runtime validation remain outstanding.

License: MIT. Copyright and permission notice are the same as the ES-DE-Plus license reproduced above.
