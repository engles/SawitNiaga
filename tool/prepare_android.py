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


PROGUARD_PATH = os.path.join(ROOT, "android", "app", "proguard-rules.pro")
BACKUP_PROGUARD = os.path.join(ROOT, ".proguard-rules.pro.bak")

DEFAULT_PROGUARD_RULES = """# SawitNiaga Admin ProGuard / R8 rules for Release APK
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.view.** { *; }
-keep class net.nfet.flutter.printing.** { *; }
-keepclasseswithmembernames class net.nfet.flutter.printing.** {
    native <methods>;
}
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-dontwarn io.flutter.plugins.sharedpreferences.**
-keep class androidx.datastore.** { *; }
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**
-keepclassmembers class * extends androidx.work.ListenableWorker {
    <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keepclassmembers class * extends androidx.work.Worker {
    <init>(android.content.Context, androidx.work.WorkerParameters);
}
"""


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


def ensure_proguard_rules():
    os.makedirs(os.path.dirname(PROGUARD_PATH), exist_ok=True)
    if os.path.exists(BACKUP_PROGUARD):
        shutil.move(BACKUP_PROGUARD, PROGUARD_PATH)
    elif not os.path.exists(PROGUARD_PATH):
        with open(PROGUARD_PATH, "w", encoding="utf-8") as f:
            f.write(DEFAULT_PROGUARD_RULES)
    print(f"Ensured ProGuard rules: {PROGUARD_PATH}")


def ensure_android_project():
    if os.path.exists(MANIFEST_PATH):
        shutil.copy2(MANIFEST_PATH, BACKUP_MANIFEST)
    if os.path.exists(PROGUARD_PATH):
        shutil.copy2(PROGUARD_PATH, BACKUP_PROGUARD)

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

    ensure_proguard_rules()
    apply_custom_launcher_icon()


def patch_kts(path: str):
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    def _replace_compile_sdk_kts(match: re.Match) -> str:
        val = match.group(1)
        if val == "flutter.compileSdkVersion":
            return "compileSdk = maxOf(flutter.compileSdkVersion, 36)"
        return f"compileSdk = {max(int(val), 36)}"

    def _replace_min_sdk_kts(match: re.Match) -> str:
        val = match.group(1)
        if val == "flutter.minSdkVersion":
            return "minSdk = maxOf(flutter.minSdkVersion, 24)"
        return f"minSdk = {max(int(val), 24)}"

    text = re.sub(
        r"compileSdk\s*=\s*(flutter\.compileSdkVersion|\d+)",
        _replace_compile_sdk_kts,
        text,
    )
    text = re.sub(
        r"minSdk\s*=\s*(flutter\.minSdkVersion|\d+)",
        _replace_min_sdk_kts,
        text,
    )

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

    release_pattern = r'(buildTypes\s*\{[\s\S]*?(?:release|getByName\("release"\))\s*\{)'
    if "proguard-rules.pro" not in text and re.search(release_pattern, text):
        text = re.sub(
            release_pattern,
            r'\1\n            isMinifyEnabled = true\n            isShrinkResources = true\n            proguardFiles(\n                getDefaultProguardFile("proguard-android-optimize.txt"),\n                "proguard-rules.pro",\n            )',
            text,
            count=1,
        )

    if "desugar_jdk_libs" not in text:
        if re.search(r"dependencies\s*\{", text):
            text = re.sub(
                r"(dependencies\s*\{)",
                r'\1\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")',
                text,
                count=1,
            )
        else:
            text += '\n\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")\n}\n'

    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Patched Kotlin Gradle file: {path}")


def patch_groovy(path: str):
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    def _replace_compile_sdk_groovy(match: re.Match) -> str:
        val = match.group(1)
        if val == "flutter.compileSdkVersion":
            return "compileSdk Math.max(flutter.compileSdkVersion, 36)"
        return f"compileSdk {max(int(val), 36)}"

    def _replace_min_sdk_groovy(match: re.Match) -> str:
        val = match.group(1)
        if val == "flutter.minSdkVersion":
            return "minSdk Math.max(flutter.minSdkVersion, 24)"
        return f"minSdk {max(int(val), 24)}"

    text = re.sub(
        r"compileSdkVersion\s+(flutter\.compileSdkVersion|\d+)",
        _replace_compile_sdk_groovy,
        text,
    )
    text = re.sub(
        r"compileSdk\s*=?\s*(flutter\.compileSdkVersion|\d+)",
        _replace_compile_sdk_groovy,
        text,
    )
    text = re.sub(
        r"minSdkVersion\s+(flutter\.minSdkVersion|\d+)",
        _replace_min_sdk_groovy,
        text,
    )
    text = re.sub(
        r"minSdk\s*=?\s*(flutter\.minSdkVersion|\d+)",
        _replace_min_sdk_groovy,
        text,
    )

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

    if "proguard-rules.pro" not in text and re.search(r"buildTypes\s*\{[\s\S]*?release\s*\{", text):
        text = re.sub(
            r"(buildTypes\s*\{[\s\S]*?release\s*\{)",
            r"\1\n            minifyEnabled true\n            shrinkResources true\n            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'",
            text,
            count=1,
        )

    if "desugar_jdk_libs" not in text:
        if re.search(r"dependencies\s*\{", text):
            text = re.sub(
                r"(dependencies\s*\{)",
                r"\1\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.5'",
                text,
                count=1,
            )
        else:
            text += "\n\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.5'\n}\n"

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
