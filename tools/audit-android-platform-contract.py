#!/usr/bin/env python3
"""Check the clean-room C++ Android bridge against its Java Activity surface."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CPP = ROOT / "android-host/native/PlatformUtilAndroid.cpp"
JAVA = ROOT / "android-host/app/src/main/java/org/esde/frontend/ds/EsdeActivity.java"

cpp = CPP.read_text(encoding="utf-8")
java = JAVA.read_text(encoding="utf-8")

# All bridge calls resolve methods on SDL's current EsdeActivity instance.
lookups = set(re.findall(r'getMethod\(context,\s*"([A-Za-z0-9_]+)"', cpp))
for helper in ("callBool", "callInt", "callString", "callVoid", "callIntPair"):
    lookups.update(re.findall(rf'{helper}\("([A-Za-z0-9_]+)"', cpp))

java_methods = set(re.findall(
    r'public\s+(?:static\s+)?[\w\[\]<>?, ]+?\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(',
    java,
))
missing = sorted(lookups - java_methods)

native_methods = set(re.findall(
    r'public\s+static\s+native\s+\w+\s+(\w+)\s*\(', java
))
jni_exports = set(re.findall(
    r'Java_org_esde_frontend_ds_EsdeActivity_(native[A-Za-z0-9_]+)', cpp
))
missing_jni = sorted(native_methods - jni_exports)
orphan_jni = sorted(jni_exports - native_methods)

print("C++ -> Java instance method lookups:")
for name in sorted(lookups):
    print(f"  {name}: {'OK' if name in java_methods else 'MISSING'}")

print("\nJava native declarations:")
for name in sorted(native_methods):
    print(f"  {name}: {'OK' if name in jni_exports else 'MISSING JNI export'}")

if missing or missing_jni or orphan_jni:
    if missing:
        print("\nMissing Java instance methods: " + ", ".join(missing), file=sys.stderr)
    if missing_jni:
        print("\nMissing JNI exports: " + ", ".join(missing_jni), file=sys.stderr)
    if orphan_jni:
        print("\nJNI exports without Java declarations: " + ", ".join(orphan_jni), file=sys.stderr)
    raise SystemExit(1)

print("\nAndroid platform bridge Java/JNI surface audit passed.")
