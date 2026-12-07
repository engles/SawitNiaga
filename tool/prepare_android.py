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


def patch_kts(path: str):
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    text = re.sub(r"compileSdk\s*=\s*flutter\.compileSdkVersion", "compileSdk = 35", text)
    text = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 21", text)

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

    text = re.sub(r"compileSdkVersion\s+flutter\.compileSdkVersion", "compileSdkVersion 35", text)
    text = re.sub(r"compileSdk\s*=?\s*flutter\.compileSdkVersion", "compileSdk 35", text)
    text = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 21", text)
    text = re.sub(r"minSdk\s*=?\s*flutter\.minSdkVersion", "minSdk 21", text)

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
