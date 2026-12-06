#!/usr/bin/env python3
"""Prepare the pinned, Chinese-localized Companion source as an Android library module."""
from __future__ import annotations

import argparse
import shutil
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ANDROID = "{http://schemas.android.com/apk/res/android}"


def run(command: list[str], cwd: Path | None = None) -> None:
    print("+", " ".join(command))
    subprocess.run(command, cwd=cwd, check=True)


def copy_tree(source: Path, destination: Path) -> None:
    if not source.is_dir():
        raise SystemExit(f"Required source directory is missing: {source}")
    if destination.exists():
        shutil.rmtree(destination)
    shutil.copytree(source, destination)


def merge_localized_strings(base_file: Path, localization_file: Path) -> None:
    base = ET.parse(base_file)
    localized = ET.parse(localization_file)
    root = base.getroot()
    known = {}
    for child in list(root):
        name = child.attrib.get("name")
        if name:
            known[(child.tag, name)] = ET.tostring(child, encoding="unicode")

    added = 0
    for child in list(localized.getroot()):
        name = child.attrib.get("name")
        if not name:
            raise SystemExit(f"Unnamed resource in {localization_file}")
        key = (child.tag, name)
        if key in known:
            existing = next(
                item for item in list(root)
                if item.tag == child.tag and item.attrib.get("name") == name
            )
            if ET.tostring(existing, encoding="unicode") != ET.tostring(child, encoding="unicode"):
                raise SystemExit(f"Conflicting base localization resource: {child.tag}/{name}")
            continue
        root.append(child)
        known[key] = ET.tostring(child, encoding="unicode")
        added += 1

    ET.indent(base, space="    ")
    base.write(base_file, encoding="utf-8", xml_declaration=True)
    print(f"Merged {added} localization fallback resources into {base_file}")


def add_string_resource(resource_file: Path, name: str, value: str) -> None:
    tree = ET.parse(resource_file)
    root = tree.getroot()
    existing = next(
        (item for item in list(root) if item.tag == "string" and item.attrib.get("name") == name),
        None,
    )
    if existing is not None:
        if existing.text != value:
            raise SystemExit(f"Conflicting {name} resource in {resource_file}")
        return
    item = ET.SubElement(root, "string", {"name": name})
    item.text = value
    ET.indent(tree, space="    ")
    tree.write(resource_file, encoding="utf-8", xml_declaration=True)


def add_display_setup_entry(ui_file: Path) -> None:
    source = ui_file.read_text(encoding="utf-8")
    package_line = "package com.esde.companion.ui.settings"
    if source.count(package_line) != 1:
        raise SystemExit("Could not locate Companion UI settings package declaration")

    required_imports = [
        "import android.content.Intent",
        "import androidx.compose.material3.Button",
        "import androidx.compose.ui.res.stringResource",
        "import com.esde.companion.R",
    ]
    for import_line in required_imports:
        if import_line not in source:
            source = source.replace(package_line, package_line + "\n\n" + import_line, 1)

    app_language_anchor = "        AppLanguagePicker()\n"
    if source.count(app_language_anchor) != 1:
        raise SystemExit("Could not locate the localized AppLanguagePicker in UISettingsContent")
    source = source.replace(
        app_language_anchor,
        app_language_anchor + "        DualScreenLayoutSetting()\n",
        1,
    )

    source += """

/** Opens the host-owned screen mapping UI without introducing a reverse module dependency. */
@Composable
private fun DualScreenLayoutSetting() {
    val context = LocalContext.current
    Button(
        modifier = Modifier.fillMaxWidth(),
        onClick = {
            val intent = Intent().setClassName(
                context,
                "org.esde.frontend.ds.DisplaySetupActivity",
            )
            context.startActivity(intent)
        },
    ) {
        Text(text = stringResource(R.string.dual_screen_setup))
    }
}
"""
    ui_file.write_text(source, encoding="utf-8")


def patch_secondary_display_resolver(source_file: Path) -> None:
    """Make Companion prefer the host's configured ES-DE display on multi-display devices."""
    source = source_file.read_text(encoding="utf-8")
    old = """        val currentDisplayId = knownCurrentDisplayId ?: currentDisplayId(context)

        return pickSecondary(displayManager.displays.map { it.displayId }, currentDisplayId)"""
    new = """        val currentDisplayId = knownCurrentDisplayId ?: currentDisplayId(context)
        val connectedDisplayIds = displayManager.displays.map { it.displayId }

        // The host persists the logical ES-DE display role in the same app's
        // SharedPreferences. Prefer that exact display when Companion is on
        // another screen; retain upstream fallback behavior otherwise.
        val configuredEsdeDisplayId = context.getSharedPreferences(
            "dual_display_settings",
            Context.MODE_PRIVATE,
        ).getInt("esde_display_id", Display.INVALID_DISPLAY)

        return pickConfiguredSecondary(
            connectedDisplayIds,
            currentDisplayId,
            configuredEsdeDisplayId,
        )"""
    if source.count(old) != 1:
        raise SystemExit(
            "SecondaryDisplayResolver changed upstream; refusing unsafe display-mapping patch"
        )
    source = source.replace(old, new, 1)
    helper_anchor = """    internal fun pickSecondary(
        displayIds: List<Int>,
        currentId: Int,
    ): Int? = displayIds.firstOrNull { it != currentId }"""
    helper = helper_anchor + """

    internal fun pickConfiguredSecondary(
        displayIds: List<Int>,
        currentId: Int,
        configuredEsdeDisplayId: Int,
    ): Int? {
        return if (
            configuredEsdeDisplayId != Display.INVALID_DISPLAY &&
            configuredEsdeDisplayId != currentId &&
            configuredEsdeDisplayId in displayIds
        ) {
            configuredEsdeDisplayId
        } else {
            pickSecondary(displayIds, currentId)
        }
    }"""
    if source.count(helper_anchor) != 1:
        raise SystemExit("Could not safely add pure display-role selection helper")
    source = source.replace(helper_anchor, helper, 1)
    source_file.write_text(source, encoding="utf-8")

    # Add unit tests for the host-mapping preference while preserving upstream tests.
    test_file = source_file.parents[7] / (
        "src/test/java/com/esde/companion/data/apps/SecondaryDisplayResolverTest.kt"
    )
    test_source = test_file.read_text(encoding="utf-8")
    test_anchor = """    @Test
    fun `returns null for an empty display list`() {
        assertNull(SecondaryDisplayResolver.pickSecondary(emptyList(), currentId = 1))
    }
}"""
    test_replacement = """    @Test
    fun `returns null for an empty display list`() {
        assertNull(SecondaryDisplayResolver.pickSecondary(emptyList(), currentId = 1))
    }

    @Test
    fun `prefers configured ES-DE display on a multi-display device`() {
        assertEquals(
            3,
            SecondaryDisplayResolver.pickConfiguredSecondary(
                listOf(1, 2, 3),
                currentId = 2,
                configuredEsdeDisplayId = 3,
            ),
        )
    }

    @Test
    fun `falls back when configured ES-DE display is not connected`() {
        assertEquals(
            1,
            SecondaryDisplayResolver.pickConfiguredSecondary(
                listOf(1, 2, 3),
                currentId = 2,
                configuredEsdeDisplayId = 9,
            ),
        )
    }

    @Test
    fun `falls back when configured ES-DE display equals current display`() {
        assertEquals(
            1,
            SecondaryDisplayResolver.pickConfiguredSecondary(
                listOf(1, 2, 3),
                currentId = 2,
                configuredEsdeDisplayId = 2,
            ),
        )
    }
}"""
    if test_source.count(test_anchor) != 1:
        raise SystemExit("Companion resolver unit-test baseline changed; refusing unsafe patch")
    test_file.write_text(test_source.replace(test_anchor, test_replacement, 1), encoding="utf-8")


def convert_manifest(manifest: Path) -> None:
    ET.register_namespace("android", "http://schemas.android.com/apk/res/android")
    ET.register_namespace("tools", "http://schemas.android.com/tools")
    tree = ET.parse(manifest)
    root = tree.getroot()
    application = root.find("application")
    if application is None:
        raise SystemExit("Companion manifest has no application element")

    # Application-level identity and presentation belong to the single host APK.
    for attribute in ("name", "allowBackup", "icon", "label", "theme", "requestLegacyExternalStorage"):
        application.attrib.pop(ANDROID + attribute, None)

    main_activity = None
    for activity in application.findall("activity"):
        if activity.attrib.get(ANDROID + "name") == ".ui.MainActivity":
            main_activity = activity
            break
    if main_activity is None:
        raise SystemExit("Could not find Companion .ui.MainActivity in manifest")

    # It becomes an internal screen, not a second launcher/HOME entry point.
    main_activity.attrib[ANDROID + "exported"] = "false"
    for intent_filter in list(main_activity.findall("intent-filter")):
        main_activity.remove(intent_filter)

    ET.indent(tree, space="    ")
    tree.write(manifest, encoding="utf-8", xml_declaration=True)


def make_library_gradle(destination: Path, app_version: str) -> None:
    content = f'''plugins {{
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
}}

android {{
    namespace = "com.esde.companion"
    compileSdk = 35

    defaultConfig {{
        minSdk = 29
        buildConfigField("String", "VERSION_NAME", "\\"{app_version}\\"")
        buildConfigField("int", "VERSION_CODE", "1")
        buildConfigField("String", "UPSTREAM_VERSION", "\\"1.1.2\\"")
    }}

    buildTypes {{
        debug {{}}
        release {{
            isMinifyEnabled = false
        }}
    }}

    compileOptions {{
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }}

    buildFeatures {{
        compose = true
        buildConfig = true
    }}

    kotlinOptions {{
        jvmTarget = "17"
    }}
}}

dependencies {{
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation(libs.androidx.lifecycle.viewmodel.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    implementation(libs.androidx.activity.compose)
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.ui)
    implementation(libs.androidx.ui.graphics)
    implementation(libs.androidx.ui.tooling.preview)
    implementation(libs.androidx.material3)
    implementation(libs.androidx.material.icons.core)
    implementation(libs.androidx.material.icons.extended)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.datastore.preferences)
    implementation(libs.androidx.media3.exoplayer)
    implementation(libs.androidx.media3.ui)
    api(libs.coil.compose)
    implementation(libs.coil.svg)
    implementation(libs.coil.gif)
    implementation(libs.coil.network.okhttp)
    implementation(libs.kotlinx.coroutines.android)
    implementation(libs.kotlinx.serialization.json)
    implementation(libs.androidx.security.crypto)
    implementation(libs.retroachievements.api.kotlin)
    implementation(libs.androidx.webkit)
    debugImplementation(libs.androidx.ui.tooling)
    testImplementation(libs.junit)
    testImplementation(libs.kotlinx.coroutines.test)
    testImplementation(libs.turbine)
    androidTestImplementation("androidx.test.ext:junit:1.3.0")
    androidTestImplementation("androidx.test:runner:1.7.0")
    androidTestImplementation("androidx.test:core:1.7.0")
}}
'''
    (destination / "build.gradle.kts").write_text(content, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--upstream", type=Path, required=True)
    parser.add_argument("--localization", type=Path, required=True)
    parser.add_argument("--destination", type=Path, required=True)
    parser.add_argument("--app-version", required=True)
    args = parser.parse_args()

    upstream = args.upstream.resolve()
    localization = args.localization.resolve()
    destination = args.destination.resolve()

    if not (upstream / "app/build.gradle.kts").is_file():
        raise SystemExit(f"Not a Companion upstream checkout: {upstream}")
    if not (localization / "tools/apply_source_patches.py").is_file():
        raise SystemExit(f"Not a Companion Chinese localization checkout: {localization}")

    # The maintained localization script intentionally targets a sibling ./upstream tree.
    staged_upstream = localization / "upstream"
    copy_tree(upstream, staged_upstream)
    run(["python3", str(localization / "tools/apply_source_patches.py")])

    localization_res = localization / "app/src/main/res"
    upstream_res = staged_upstream / "app/src/main/res"
    merge_localized_strings(
        upstream_res / "values/strings.xml",
        localization_res / "values/strings_localization.xml",
    )
    for qualifier in ("values-zh-rCN", "values-zh-rTW"):
        copy_tree(localization_res / qualifier, upstream_res / qualifier)

    add_string_resource(
        upstream_res / "values/strings.xml",
        "dual_screen_setup",
        "Configure dual-screen layout",
    )
    add_string_resource(
        upstream_res / "values-zh-rCN/strings.xml",
        "dual_screen_setup",
        "配置双屏布局",
    )
    add_string_resource(
        upstream_res / "values-zh-rTW/strings.xml",
        "dual_screen_setup",
        "設定雙螢幕版面",
    )
    add_display_setup_entry(
        staged_upstream / "app/src/main/java/com/esde/companion/ui/settings/UISettingsContent.kt"
    )

    patch_secondary_display_resolver(
        staged_upstream / "app/src/main/java/com/esde/companion/data/apps/SecondaryDisplayResolver.kt"
    )

    # Integrate the application bootstrap with the host Application subclass.
    app_class = staged_upstream / "app/src/main/java/com/esde/companion/CompanionApplication.kt"
    source = app_class.read_text(encoding="utf-8")
    old = "class CompanionApplication : Application(), SingletonImageLoader.Factory {"
    new = "open class CompanionApplication : Application(), SingletonImageLoader.Factory {"
    if source.count(old) != 1:
        raise SystemExit("CompanionApplication class declaration changed; refusing unsafe patch")
    app_class.write_text(source.replace(old, new, 1), encoding="utf-8")

    # The in-app updater must update the integrated DualScreen APK, not install the
    # standalone Companion package as a separate application.
    updater = staged_upstream / "app/src/main/java/com/esde/companion/data/update/GitHubUpdateRepository.kt"
    source = updater.read_text(encoding="utf-8")
    old = 'private const val GITHUB_OWNER = "chaosxplay"\nprivate const val GITHUB_REPO = "ES-DE-Companion-Chinese"'
    new = 'private const val GITHUB_OWNER = "chaosxplay"\nprivate const val GITHUB_REPO = "ES-DE-DualScreen"'
    if source.count(old) != 1:
        raise SystemExit("Could not find the localized Companion updater repository identity")
    updater.write_text(source.replace(old, new, 1), encoding="utf-8")

    main_activity = staged_upstream / "app/src/main/java/com/esde/companion/ui/MainActivity.kt"
    source = main_activity.read_text(encoding="utf-8")
    old = 'private const val ESDE_PACKAGE_NAME = "org.es_de.frontend"'
    new = 'private const val ESDE_PACKAGE_NAME = "org.es_de.frontend.ds"'
    if source.count(old) != 1:
        raise SystemExit("Could not find the upstream ES-DE package name in Companion MainActivity")
    main_activity.write_text(source.replace(old, new, 1), encoding="utf-8")

    convert_manifest(staged_upstream / "app/src/main/AndroidManifest.xml")

    if destination.exists():
        shutil.rmtree(destination)
    copy_tree(staged_upstream / "app", destination)

    # The host Application inherits CompanionApplication so its AppContainer and
    # Coil singleton image loader are initialized exactly once for the shared process.
    host_application = ROOT / "android-host/app/src/main/java/org/esde/frontend/ds/DualScreenApplication.java"
    host_source = host_application.read_text(encoding="utf-8")
    old_application = """import android.app.Application;

public final class DualScreenApplication extends Application {"""
    new_application = """import com.esde.companion.CompanionApplication;

public final class DualScreenApplication extends CompanionApplication {"""
    if host_source.count(old_application) != 1:
        raise SystemExit("Could not safely adapt the host Application superclass")
    host_application.write_text(host_source.replace(old_application, new_application, 1), encoding="utf-8")

    # Preserve the upstream MIT notice in the generated APK assets.
    license_file = staged_upstream / "LICENSE"
    if not license_file.is_file():
        raise SystemExit("Pinned Companion checkout has no root LICENSE file")
    licenses = destination / "src/main/assets/licenses"
    licenses.mkdir(parents=True, exist_ok=True)
    shutil.copy2(license_file, licenses / "ES-DE-Companion-MIT-LICENSE.txt")

    make_library_gradle(destination, args.app_version)

    # Add the library plugin alias to the pinned upstream version catalog.
    catalog_src = staged_upstream / "gradle/libs.versions.toml"
    catalog_dest = destination.parent / "gradle/libs.versions.toml"
    catalog_dest.parent.mkdir(parents=True, exist_ok=True)
    catalog = catalog_src.read_text(encoding="utf-8")
    if "android-library =" not in catalog:
        anchor = 'android-application = { id = "com.android.application", version.ref = "agp" }'
        if catalog.count(anchor) != 1:
            raise SystemExit("Could not locate Android application plugin alias in version catalog")
        catalog = catalog.replace(
            anchor,
            anchor + '\nandroid-library = { id = "com.android.library", version.ref = "agp" }',
            1,
        )
    catalog_dest.write_text(catalog, encoding="utf-8")

    # Record exact source identities alongside the generated module for CI diagnostics.
    (destination / "SOURCE-PROVENANCE.txt").write_text(
        "Upstream: RobZombie9043/es-de-companion@8789c5723e6aa553841f5f0f67840e1c03eff472\n"
        "Localization: chaosxplay/ES-DE-Companion-Chinese@919fdf1beaf6b465f79ef7d8b72a77e227b668d8\n"
        "Upstream version: 1.1.2\n"
        "Localized edition baseline: 1.0.0-zh\n"
        "Generated module: Android library, integrated into org.es_de.frontend.ds\n",
        encoding="utf-8",
    )
    print(f"Prepared localized Companion library module at {destination}")


if __name__ == "__main__":
    main()
