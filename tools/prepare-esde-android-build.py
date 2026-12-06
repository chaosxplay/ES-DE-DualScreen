#!/usr/bin/env python3
"""Stage the pinned ES-DE 3.5.0 tree and Android candidate artifacts for a real CMake build."""
from __future__ import annotations

import argparse
import hashlib
import os
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NATIVE = ROOT / "android-host" / "native"
JAVA_ASSETS = ROOT / "android-host" / "app" / "src" / "main" / "assets"

def copy_contents(source: Path, destination: Path) -> None:
    if not source.is_dir():
        raise SystemExit(f"Required dependency directory missing: {source}")
    destination.mkdir(parents=True, exist_ok=True)
    shutil.copytree(source, destination, dirs_exist_ok=True)

def copy_file(source: Path, destination: Path) -> None:
    if not source.is_file():
        raise SystemExit(f"Required dependency file missing: {source}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, destination)

def patch_once(path: Path, old: str, new: str) -> None:
    content = path.read_text(encoding="utf-8")
    count = content.count(old)
    if count != 1:
        raise SystemExit(f"{path}: expected one patch anchor, found {count}: {old!r}")
    path.write_text(content.replace(old, new, 1), encoding="utf-8")

def compile_locales(source: Path) -> None:
    msgfmt = shutil.which("msgfmt")
    if not msgfmt:
        raise SystemExit("msgfmt is required; install the host gettext package before staging")
    po_dir = source / "locale" / "po"
    output_root = source / "resources" / "locale"
    catalogs = sorted(po_dir.glob("*.po"))
    if not catalogs:
        raise SystemExit(f"No translation catalogs found in {po_dir}")
    for po_file in catalogs:
        locale = po_file.stem
        output = output_root / locale / "LC_MESSAGES" / f"{locale}.mo"
        output.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([msgfmt, "-c", "--statistics", "-o", str(output), str(po_file)],
                       check=True)
    print(f"Compiled {len(catalogs)} gettext catalogs into resources/locale")

def stage_assets(source: Path) -> None:
    if JAVA_ASSETS.exists():
        shutil.rmtree(JAVA_ASSETS)
    JAVA_ASSETS.mkdir(parents=True)
    copy_contents(source / "resources", JAVA_ASSETS / "resources")
    copy_contents(source / "themes", JAVA_ASSETS / "themes")
    copy_contents(source / "resources" / "fonts", JAVA_ASSETS / "fonts")
    copy_contents(source / "locale", JAVA_ASSETS / "locale")

def stage_headers(source: Path, artifacts: Path, sdl: Path) -> None:
    ext = source / "external"

    copy_contents(artifacts / "ffmpeg" / "include",
                  ext / "ffmpeg-kit" / "src" / "ffmpeg")
    copy_contents(artifacts / "freeimage" / "include",
                  ext / "freeimage" / "FreeImage" / "Source")
    copy_contents(artifacts / "freetype" / "include",
                  ext / "freetype" / "include")
    copy_contents(artifacts / "gettext" / "include" / "intl",
                  ext / "gettext" / "gettext-runtime" / "intl")
    copy_file(artifacts / "gettext" / "include" / "libintl.h",
              ext / "gettext" / "gettext-runtime" / "intl" / "libintl.h")
    copy_contents(artifacts / "harfbuzz" / "include" / "harfbuzz",
                  ext / "harfbuzz" / "src")
    copy_contents(artifacts / "icu" / "include",
                  ext / "icu" / "icu4c" / "source" / "common")
    copy_contents(artifacts / "openssl-curl-libgit2" / "include" / "curl",
                  ext / "curl" / "include" / "curl")
    copy_file(artifacts / "openssl-curl-libgit2" / "include" / "git2.h",
              ext / "libgit2" / "include" / "git2.h")
    copy_contents(artifacts / "openssl-curl-libgit2" / "include" / "git2",
                  ext / "libgit2" / "include" / "git2")
    copy_contents(artifacts / "pugixml" / "include",
                  ext / "pugixml" / "src")
    copy_contents(artifacts / "poppler" / "cpp",
                  ext / "poppler" / "cpp")
    copy_contents(artifacts / "poppler" / "build-cpp",
                  ext / "poppler" / "build" / "cpp")

    # ES-DE includes SDL headers as <SDL2/...>; the Android CMake include root
    # is external/SDL_Android, so preserve that exact include layout.
    copy_contents(sdl / "include", ext / "SDL_Android" / "SDL2")

def android_soname(library: Path) -> str:
    ndk = os.environ.get("ANDROID_NDK_HOME")
    if not ndk:
        raise SystemExit("ANDROID_NDK_HOME is required to inspect native library SONAMEs")
    readelf = (Path(ndk) / "toolchains" / "llvm" / "prebuilt" /
               "linux-x86_64" / "bin" / "llvm-readelf")
    if not readelf.is_file():
        raise SystemExit(f"NDK llvm-readelf not found: {readelf}")
    result = subprocess.run([str(readelf), "-d", str(library)], check=True,
                            capture_output=True, text=True)
    match = re.search(r"Library soname: \\[([^]]+)\\]", result.stdout)
    if not match:
        raise SystemExit(f"{library.name}: ELF SONAME is missing")
    soname = match.group(1)
    if Path(soname).name != soname:
        raise SystemExit(f"{library.name}: unsafe non-basename SONAME: {soname}")
    return soname

def stage_runtime_library(source: Path, destination_dir: Path) -> None:
    soname = android_soname(source)
    destination = destination_dir / soname
    if destination.exists():
        if hashlib.sha256(destination.read_bytes()).digest() != hashlib.sha256(source.read_bytes()).digest():
            raise SystemExit(f"Conflicting native libraries claim SONAME {soname}")
        return
    copy_file(source, destination)
    print(f"Runtime library: {source.name} -> {soname}")

def stage_libraries(source: Path, artifacts: Path) -> None:
    abi_root = artifacts / "abi" / "lib" / "arm64-v8a"
    if not abi_root.is_dir():
        raise SystemExit(f"ABI audit libraries missing: {abi_root}")

    cmake_libs = source / "android" / "libs" / "arm64-v8a"
    jni_libs = ROOT / "android-host" / "app" / "libs" / "arm64-v8a"
    if cmake_libs.exists():
        shutil.rmtree(cmake_libs)
    if jni_libs.exists():
        shutil.rmtree(jni_libs)
    cmake_libs.mkdir(parents=True)
    jni_libs.mkdir(parents=True)

    for library in sorted(abi_root.iterdir()):
        if library.suffix == ".so":
            # libmain.so in the audit bundle is the SDL probe, not ES-DE.
            if library.name in {"libmain.so", "libc++_shared.so"}:
                continue
            # Keep the upstream CMake link filename, but package the ELF under
            # its exact DT_SONAME. Android's linker resolves DT_NEEDED names
            # case-sensitively (e.g. libFreeImage.so != libfreeimage.so).
            copy_file(library, cmake_libs / library.name)
            stage_runtime_library(library, jni_libs)
        elif library.suffix == ".a":
            # LunaSVG and rlottie are built from the pinned in-tree source by CMake.
            if library.name in {"liblunasvg.a", "librlottie.a"}:
                continue
            copy_file(library, cmake_libs / library.name)

    # The PDF converter needs the C++ wrapper in addition to Poppler itself.
    for name in ("libpoppler.so", "libpoppler-cpp.so"):
        poppler_library = artifacts / "poppler" / name
        copy_file(poppler_library, cmake_libs / name)
        stage_runtime_library(poppler_library, jni_libs)

    expected = [
        "libavcodec.so", "libavfilter.so", "libavformat.so", "libavutil.so",
        "libswresample.so", "libswscale.so", "libcurl.so", "libcrypto.so",
        "libfreeimage.so", "libfreetype.so", "libgit2.so", "libharfbuzz.so",
        "libicudata.a", "libicui18n.a", "libicuuc.a", "libintl.so",
        "libjpeg.so", "libpoppler.so", "libpugixml.a", "libSDL2.so", "libssl.so",
    ]
    missing = [name for name in expected if not (cmake_libs / name).is_file()]
    if missing:
        raise SystemExit("Missing CMake Android libraries: " + ", ".join(missing))
    print(f"Staged {len(list(cmake_libs.glob('*.so')))} shared and "
          f"{len(list(cmake_libs.glob('*.a')))} static native libraries")

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True,
                        help="ES-DE 3.5.0 source root (CMakeLists.txt at this path)")
    parser.add_argument("--artifacts", type=Path, required=True,
                        help="directory containing the downloaded candidate artifact folders")
    parser.add_argument("--sdl", type=Path, required=True,
                        help="pinned SDL 2.30.7 source checkout")
    args = parser.parse_args()

    source = args.source.resolve()
    artifacts = args.artifacts.resolve()
    sdl = args.sdl.resolve()
    if not (source / "CMakeLists.txt").is_file():
        raise SystemExit(f"Not an ES-DE source root: {source}")

    # The public 3.5.0 archive intentionally omits these Android-only files.
    copy_file(NATIVE / "PlatformUtilAndroid.h",
              source / "es-core" / "src" / "utils" / "PlatformUtilAndroid.h")
    copy_file(NATIVE / "PlatformUtilAndroid.cpp",
              source / "es-core" / "src" / "utils" / "PlatformUtilAndroid.cpp")

    # Keep the custom application ID and build localization catalogs for the APK.
    patch_once(source / "CMakeLists.txt",
               'add_compile_definitions(ANDROID_APPLICATION_ID="org.es_de.frontend")',
               'add_compile_definitions(ANDROID_APPLICATION_ID="${ANDROID_APPLICATION_ID}")')
    patch_once(source / "CMakeLists.txt",
               "    set(COMPILE_LOCALIZATIONS OFF)",
               "    set(COMPILE_LOCALIZATIONS ON)")

    subprocess.run(["python3", str(ROOT / "tools" / "prepare-esde-android-overlay.py"),
                    str(source)], check=True)
    compile_locales(source)
    stage_headers(source, artifacts, sdl)
    stage_libraries(source, artifacts)
    stage_assets(source)

    print("ES-DE Android source staging complete.")
    print("Source tree remains a build-time workspace; generated dependencies are not committed.")

if __name__ == "__main__":
    main()
