"""
Helper CI untuk menyiapkan folder Android (`flutter create`) dan mengaktifkan
core library desugaring + compileSdk 35 yang dibutuhkan `flutter_local_notifications`
pada GitHub Actions tanpa menimpa AndroidManifest.xml kustom SawitNiaga.
"""

import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MANIFEST_PATH = os.path.join(ROOT, "android", "app", "src", "main", "AndroidManifest.xml")
BACKUP_MANIFEST = os.path.join(ROOT, ".AndroidManifest.xml.bak")
ANDROID_RES_DIR = os.path.join(ROOT, "android", "app", "src", "main", "res")
CUSTOM_ICON_RES_DIR = os.path.join(ROOT, "assets", "android_icon", "res")


def apply_custom_launcher_icon():
    if not os.path.isdir(CUSTOM_ICON_RES_DIR):
        print("Info: assets/android_icon/res tidak ditemukan, melewati penggantian ikon.")
        return

    for root, _, files in os.walk(CUSTOM_ICON_RES_DIR):
        rel = os.path.relpath(root, CUSTOM_ICON_RES_DIR)
        dest_dir = os.path.join(ANDROID_RES_DIR, rel) if rel != "." else ANDROID_RES_DIR
        os.makedirs(dest_dir, exist_ok=True)
        for filename in files:
            src_file = os.path.join(root, filename)
            dst_file = os.path.join(dest_dir, filename)
            shutil.copy2(src_file, dst_file)
    print("Applied custom SawitNiaga Android launcher icons.")


def ensure_android_project():
    if os.path.exists(MANIFEST_PATH):
        shutil.copy2(MANIFEST_PATH, BACKUP_MANIFEST)

    cmd = [
        "flutter",
        "create",
        "--platforms=android",
        "--org",
        "com.sawitniaga.admin",
        "--project-name",
        "sawit_niaga_mobile",
        ".",
    ]
    subprocess.run(cmd, cwd=ROOT, check=True)

    if os.path.exists(BACKUP_MANIFEST):
        os.makedirs(os.path.dirname(MANIFEST_PATH), exist_ok=True)
        shutil.move(BACKUP_MANIFEST, MANIFEST_PATH)

    apply_custom_launcher_icon()


def patch_kts(path: str):
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    text = re.sub(
        r"compileSdk\s*=\s*(?:flutter\.compileSdkVersion|\d+)",
        "compileSdk = 36",
        text,
    )
    text = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 21", text)

    if "multiDexEnabled" not in text:
        text = re.sub(
            r"(defaultConfig\s*\{)",
            r"\1\n        multiDexEnabled = true",
            text,
            count=1,
        )

    if "isCoreLibraryDesugaringEnabled" not in text:
        text = re.sub(
            r"(compileOptions\s*\{)",
            r"\1\n        isCoreLibraryDesugaringEnabled = true",
            text,
            count=1,
        )

    if "desugar_jdk_libs" not in text:
        if re.search(r"dependencies\s*\{", text):
            text = re.sub(
                r"(dependencies\s*\{)",
                r'\1\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")',
                text,
                count=1,
            )
        else:
            text += '\n\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'

    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Patched Kotlin Gradle file: {path}")


def patch_groovy(path: str):
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    text = re.sub(
        r"compileSdkVersion\s+(?:flutter\.compileSdkVersion|\d+)",
        "compileSdkVersion 36",
        text,
    )
    text = re.sub(
        r"compileSdk\s*=?\s*(?:flutter\.compileSdkVersion|\d+)",
        "compileSdk 36",
        text,
    )
    text = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 21", text)
    text = re.sub(r"minSdk\s*=?\s*flutter\.minSdkVersion", "minSdk 21", text)

    if "multiDexEnabled" not in text:
        text = re.sub(
            r"(defaultConfig\s*\{)",
            r"\1\n        multiDexEnabled true",
            text,
            count=1,
        )

    if "coreLibraryDesugaringEnabled" not in text:
        text = re.sub(
            r"(compileOptions\s*\{)",
            r"\1\n        coreLibraryDesugaringEnabled true",
            text,
            count=1,
        )

    if "desugar_jdk_libs" not in text:
        if re.search(r"dependencies\s*\{", text):
            text = re.sub(
                r"(dependencies\s*\{)",
                r"\1\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'",
                text,
                count=1,
            )
        else:
            text += "\n\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"

    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Patched Groovy Gradle file: {path}")


def main():
    ensure_android_project()
    kts_path = os.path.join(ROOT, "android", "app", "build.gradle.kts")
    groovy_path = os.path.join(ROOT, "android", "app", "build.gradle")
    if os.path.exists(kts_path):
        patch_kts(kts_path)
    elif os.path.exists(groovy_path):
        patch_groovy(groovy_path)
    else:
        print("Error: android/app/build.gradle(.kts) tidak ditemukan.", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
