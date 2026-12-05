#!/usr/bin/env python3
"""Audit an ES-DE source ZIP for files referenced by its Android CMake build."""
from __future__ import annotations
import argparse
import json
import re
import zipfile

ANDROID_SHARED_LIBS = [
    "libavcodec.so", "libavfilter.so", "libavformat.so", "libavutil.so",
    "libswresample.so", "libswscale.so", "libcurl.so", "libcrypto.so",
    "libfreeimage.so", "libfreetype.so", "libgit2.so", "libharfbuzz.so",
    "libicudata.a", "libicui18n.a", "libicuuc.a", "libintl.so",
    "libjpeg.so", "libpoppler.so", "libpugixml.a", "libSDL2.so", "libssl.so",
]
ANDROID_EXTERNAL_PATHS = [
    "external/curl/include",
    "external/ffmpeg-kit/src/ffmpeg",
    "external/freeimage/FreeImage/Source",
    "external/freetype/include",
    "external/gettext/gettext-runtime/intl",
    "external/harfbuzz/src",
    "external/icu/icu4c/source/common",
    "external/libgit2/include",
    "external/pugixml/src",
    "external/SDL_Android",
]
ANDROID_SOURCE_FILES = [
    "es-core/src/InputOverlay.h",
    "es-core/src/InputOverlay.cpp",
    "es-core/src/utils/PlatformUtilAndroid.h",
    "es-core/src/utils/PlatformUtilAndroid.cpp",
]


def find_root(names: set[str]) -> str:
    candidates = [n for n in names if n.endswith("/CMakeLists.txt") and n.count("/") == 1]
    if len(candidates) != 1:
        raise ValueError(f"Expected one project-root CMakeLists.txt, found {candidates}")
    return candidates[0].rsplit("/", 1)[0]


def exists_prefix(names: set[str], path: str) -> bool:
    return any(n == path or n.startswith(path.rstrip("/") + "/") for n in names)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("archive")
    parser.add_argument("--strict", action="store_true", help="exit non-zero if Android build inputs are missing")
    args = parser.parse_args()

    with zipfile.ZipFile(args.archive) as zf:
        names = set(zf.namelist())
        root = find_root(names)
        root_cmake = zf.read(f"{root}/CMakeLists.txt").decode("utf-8", "replace")
        app_cmake = zf.read(f"{root}/es-app/CMakeLists.txt").decode("utf-8", "replace")
        core_cmake = zf.read(f"{root}/es-core/CMakeLists.txt").decode("utf-8", "replace")
        gitignore = zf.read(f"{root}/.gitignore").decode("utf-8", "replace")
        main_cpp = zf.read(f"{root}/es-app/src/main.cpp").decode("utf-8", "replace")

        checks = []

        def add(group: str, path: str, present: bool, detail: str = "") -> None:
            checks.append({"group": group, "path": path, "present": present, "detail": detail})

        add("Android host", "android/", exists_prefix(names, f"{root}/android"),
            "Expected Android application host directory")
        add("Android host", "android/AndroidManifest.xml",
            f"{root}/android/AndroidManifest.xml" in names,
            "Expected manifest if the host is stored under android/")
        for path in ANDROID_SOURCE_FILES:
            add("Android C++ source", path, f"{root}/{path}" in names,
                "Included by the ANDROID branch of es-core/CMakeLists.txt")
        for path in ANDROID_EXTERNAL_PATHS:
            add("Android headers/source", path, exists_prefix(names, f"{root}/{path}"),
                "Referenced by the ANDROID include-directory configuration")
        for library in ANDROID_SHARED_LIBS:
            path = f"android/libs/<ABI>/{library}"
            present = any(
                name.startswith(f"{root}/android/libs/") and name.endswith("/" + library)
                for name in names
            )
            add("Android native library", path, present,
                "Expected under android/libs/${ANDROID_CPU_ARCH}/ by root CMakeLists.txt")
        for library in ["liblunasvg.a", "librlottie.a"]:
            path = f"android_<ABI>/{library}"
            present = any(
                re.fullmatch(re.escape(root) + r"/android_[^/]+/" + re.escape(library), name)
                for name in names
            )
            add("Generated ABI archive", path, present,
                "Expected by root CMakeLists.txt after building per-ABI dependencies")

        add("Android native target", "add_library(main MODULE ...)",
            "add_library(main MODULE" in app_cmake,
            "Android branch in es-app/CMakeLists.txt")
        app_id = re.search(r'ANDROID_APPLICATION_ID\s*=\s*"([^"]+)"', root_cmake)
        add("Package configuration", "ANDROID_APPLICATION_ID", bool(app_id),
            app_id.group(1) if app_id else "Not found")
        add("SDL lifecycle", "SDL_main.h / Android platform startup",
            "SDL_main.h" in main_cpp and "SDL_AndroidGetExternalStorageState" in main_cpp,
            "main.cpp expects SDL Android runtime/platform integration")
        add("Git ignore", "/android", "/android" in gitignore, "Root .gitignore rule")

        missing = [check for check in checks if not check["present"]]
        result = {
            "archive": args.archive,
            "archive_entries": len(names),
            "project_root": root,
            "android_input_checks": len(checks),
            "missing_checks": len(missing),
            "checks": checks,
        }
        print(json.dumps(result, indent=2))
        return 1 if args.strict and missing else 0


if __name__ == "__main__":
    raise SystemExit(main())
