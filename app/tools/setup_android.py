#!/usr/bin/env python3
"""
ຕັ້ງຄ່າ Android ອັດຕະໂນມັດ ຫຼັງຈາກ Run "flutter create ."
ວິທີໃຊ້ (ຢູ່ໃນໂຟນເດີ app):   python3 tools/setup_android.py

ສິ່ງທີ່ສະຄຣິບນີ້ເຮັດ:
  1. AndroidManifest.xml: ເພີ່ມສິດ INTERNET + POST_NOTIFICATIONS, ຕັ້ງຊື່ແອັບ, ຕັ້ງ channel ແຈ້ງເຕືອນ
  2. build.gradle(.kts): minSdk 23, ເປີດ core library desugaring (ຈຳເປັນສຳລັບ flutter_local_notifications)
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP_LABEL = "HMS ຊ້ອມສຽງ"
problems = []


def patch_manifest():
    p = ROOT / "android/app/src/main/AndroidManifest.xml"
    if not p.exists():
        problems.append(f"ບໍ່ພົບ {p} — Run 'flutter create .' ກ່ອນ")
        return
    s = p.read_text(encoding="utf-8")
    perms = [
        "android.permission.INTERNET",
        "android.permission.POST_NOTIFICATIONS",
        "android.permission.WAKE_LOCK",
    ]
    for perm in perms:
        if perm not in s:
            s = re.sub(r"(<application\b)", f'<uses-permission android:name="{perm}"/>\n    \\1', s, count=1)
    s = re.sub(r'android:label="[^"]*"', f'android:label="{APP_LABEL}"', s, count=1)
    meta = "com.google.firebase.messaging.default_notification_channel_id"
    if meta not in s:
        s = re.sub(
            r"(<application\b[^>]*>)",
            "\\1\n        <meta-data\n"
            f'            android:name="{meta}"\n'
            '            android:value="hms_reminders" />',
            s,
            count=1,
            flags=re.S,
        )
    p.write_text(s, encoding="utf-8")
    print(f"✅ ແກ້ {p.relative_to(ROOT)}")


def patch_gradle():
    kts = ROOT / "android/app/build.gradle.kts"
    groovy = ROOT / "android/app/build.gradle"
    p = kts if kts.exists() else groovy
    if not p.exists():
        problems.append("ບໍ່ພົບ android/app/build.gradle(.kts)")
        return
    is_kts = p.suffix == ".kts"
    s = p.read_text(encoding="utf-8")

    # minSdk 23
    s, n = re.subn(r"minSdk(?:Version)?\s*=?\s*flutter\.minSdkVersion", "minSdk = 23" if is_kts else "minSdkVersion 23", s)
    if n == 0 and not re.search(r"minSdk(Version)?\s*=?\s*(2[3-9]|3\d)", s):
        problems.append("ບໍ່ສາມາດຕັ້ງ minSdk = 23 ອັດຕະໂນມັດ — ກະລຸນາແກ້ເອງໃນ defaultConfig")

    # desugaring
    flag = "isCoreLibraryDesugaringEnabled = true" if is_kts else "coreLibraryDesugaringEnabled true"
    if "oreLibraryDesugaringEnabled" not in s:
        s, n = re.subn(r"(compileOptions\s*\{)", f"\\1\n        {flag}", s, count=1)
        if n == 0:
            problems.append("ບໍ່ພົບ compileOptions — ກະລຸນາເພີ່ມ desugaring ເອງ (ເບິ່ງ README)")

    dep = ('coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")' if is_kts
           else "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'")
    if "desugar_jdk_libs" not in s:
        if re.search(r"^dependencies\s*\{", s, flags=re.M):
            s = re.sub(r"^(dependencies\s*\{)", f"\\1\n    {dep}", s, count=1, flags=re.M)
        else:
            s = s.rstrip() + f"\n\ndependencies {{\n    {dep}\n}}\n"
    p.write_text(s, encoding="utf-8")
    print(f"✅ ແກ້ {p.relative_to(ROOT)}")


def patch_gradle_properties():
    # Windows: ກັນ error "Could not close incremental caches" ເມື່ອ Project ຢູ່ຄົນລະໄດຣກັບ Pub cache
    p = ROOT / "android/gradle.properties"
    if not p.exists():
        return
    s = p.read_text(encoding="utf-8")
    if "kotlin.incremental" not in s:
        s = s.rstrip() + "\nkotlin.incremental=false\n"
        p.write_text(s, encoding="utf-8")
    print(f"✅ ແກ້ {p.relative_to(ROOT)}")


if __name__ == "__main__":
    patch_manifest()
    patch_gradle()
    patch_gradle_properties()
    if problems:
        print("\n⚠️ ຕ້ອງແກ້ເອງ:")
        for x in problems:
            print("  -", x)
        sys.exit(1)
    print("\n🎉 ຕັ້ງຄ່າ Android ສຳເລັດ")
