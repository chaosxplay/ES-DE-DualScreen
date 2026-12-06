#!/usr/bin/env python3
"""Stage the MIT Android touch overlay into a pristine ES-DE 3.5.0 source tree."""
from __future__ import annotations

import argparse
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OVERLAY = ROOT / "android-host/native/input-overlay"


def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"{path}: expected one patch anchor, found {count}: {old!r}")
    path.write_text(text.replace(old, new, 1), encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path, help="unpacked ES-DE 3.5.0 source root")
    args = parser.parse_args()
    source = args.source.resolve()
    core = source / "es-core"
    for name in ("InputOverlay.h", "InputOverlay.cpp",
                 "InputOverlayModel.h", "InputOverlayModel.cpp"):
        shutil.copy2(OVERLAY / name, core / "src" / name)

    cmake = core / "CMakeLists.txt"
    replace_once(
        cmake,
        "    set(CORE_HEADERS \${CORE_HEADERS} \${CMAKE_CURRENT_SOURCE_DIR}/src/InputOverlay.cpp)\n"
        "    set(CORE_SOURCES \${CORE_SOURCES} \${CMAKE_CURRENT_SOURCE_DIR}/src/utils/PlatformUtilAndroid.cpp)\n",
        "    set(CORE_SOURCES \${CORE_SOURCES} \${CMAKE_CURRENT_SOURCE_DIR}/src/InputOverlay.cpp)\n"
        "    set(CORE_SOURCES \${CORE_SOURCES} \${CMAKE_CURRENT_SOURCE_DIR}/src/utils/PlatformUtilAndroid.cpp)\n"
        "    set(CORE_SOURCES \${CORE_SOURCES} \${CMAKE_CURRENT_SOURCE_DIR}/src/InputOverlayModel.cpp)\n",
    )

    renderer_h = core / "src/renderers/Renderer.h"
    replace_once(
        renderer_h,
        '#include "Log.h"\n',
        '#include "Log.h"\n#if defined(__ANDROID__)\n#include "InputOverlayModel.h"\n#endif\n',
    )
    replace_once(
        renderer_h,
        "    SDL_Window* getSDLWindow() { return mSDLWindow; }\n",
        "    SDL_Window* getSDLWindow() { return mSDLWindow; }\n"
        "#if defined(__ANDROID__)\n"
        "    TouchOverlay::Geometry getTouchGeometry() const;\n"
        "#endif\n",
    )

    renderer_cpp = core / "src/renderers/Renderer.cpp"
    replace_once(
        renderer_cpp,
        '#include "utils/PlatformUtilAndroid.h"\n',
        '#include "utils/PlatformUtilAndroid.h"\n#include <SDL2/SDL.h>\n',
    )
    anchor = "bool Renderer::init()\n"
    text = renderer_cpp.read_text(encoding="utf-8")
    if text.count(anchor) != 1:
        raise SystemExit(f"{renderer_cpp}: expected one Renderer::init anchor")
    implementation = (
        "#if defined(__ANDROID__)\n"
        "TouchOverlay::Geometry Renderer::getTouchGeometry() const\n"
        "{\n"
        "    int drawableWidth {0};\n"
        "    int drawableHeight {0};\n"
        "    if (mSDLWindow)\n"
        "        SDL_GL_GetDrawableSize(mSDLWindow, &drawableWidth, &drawableHeight);\n"
        "    return {getScreenWidth(), getScreenHeight(), mScreenRotation, mWindowHeight, mViewport.x,\n"
        "            mViewport.y, mViewport.w, mViewport.h, drawableWidth, drawableHeight};\n"
        "}\n"
        "#endif\n\n"
    )
    renderer_cpp.write_text(text.replace(anchor, implementation + anchor, 1), encoding="utf-8")

    print("Staged MIT Android touch overlay, renderer geometry bridge and CMake source entry.")


if __name__ == "__main__":
    main()
