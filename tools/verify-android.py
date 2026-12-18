#!/usr/bin/env python3
"""Validate identity, permissions, architecture and 16 KiB ZIP and ELF alignment."""
import argparse
from pathlib import Path
import re
import struct
import subprocess
import zipfile

PACKAGE = "com.allmighties.coconutoutofoffice"
PERMISSIONS = {"android.permission.VIBRATE"}


def call(*argv):
    return subprocess.check_output([str(arg) for arg in argv], text=True).strip()


def require(condition, explanation):
    if not condition:
        raise SystemExit(explanation)


def native_libraries(path):
    with zipfile.ZipFile(path) as archive:
        files = [entry for entry in archive.namelist() if re.search(r"(?:^|/)lib/[^/]+/[^/]+\.so$", entry)]
        require(files and all("/arm64-v8a/" in entry for entry in files), f"Expected only ARM64 libraries in {path}")
        for name in files:
            elf = archive.read(name)
            require(elf[:6] == b"\x7fELF\x02\x01", f"Expected ELF64 little endian in {name}")
            require(struct.unpack_from("<H", elf, 18)[0] == 183, f"Expected AArch64 native library in {name}")
            phoff = struct.unpack_from("<Q", elf, 32)[0]
            phsize, phnum = struct.unpack_from("<HH", elf, 54)
            alignments = []
            for index in range(phnum):
                p_type, _, offset, virtual, _, _, _, align = struct.unpack_from("<IIQQQQQQ", elf, phoff + index * phsize)
                if p_type == 1:
                    require(align >= 16384 and (virtual-offset) % 16384 == 0, f"Incorrect LOAD alignment in {name}")
                    alignments.append(align)
            require(alignments, f"No LOAD segments in {name}")
            print(f"ELF {name} LOAD alignments {alignments}")


def validate_apk(apk, sdk):
    badging = call(sdk / "aapt", "dump", "badging", apk)
    for value in (f"name='{PACKAGE}'", "versionCode='1'", "versionName='1.0.0'", "sdkVersion:'26'", "targetSdkVersion:'36'"):
        require(value in badging, f"Expected {value} in APK")
    permissions = set(re.findall(r"^uses-permission: name='([^']+)'", badging, re.M))
    require(permissions==PERMISSIONS, f"Unexpected APK permissions {permissions}")
    manifest = call(sdk / "aapt", "dump", "xmltree", apk, "AndroidManifest.xml")
    require(re.search(r"screenOrientation[^\n]*(?:0x(?:6|b)\b|(?:sensor|user)Landscape)", manifest), "Expected both landscape directions")
    call(sdk / "apksigner", "verify", "--verbose", apk)
    call(sdk / "zipalign", "-c", "-P", "16", "4", apk)
    native_libraries(apk)
    print(f"APK verified {apk} ({apk.stat().st_size:,} bytes). API 26–36, both landscape directions, VIBRATE only.")


def validate_bundle(bundle, jar):
    with zipfile.ZipFile(bundle) as archive:
        signatures = [name for name in archive.namelist() if re.match(r"META-INF/.*\.(RSA|DSA|EC|SF)$", name)]
        require(not signatures, "Expected unsigned release bundle")
    bundletool = ["java", "-jar", jar]
    call(*bundletool, "validate", f"--bundle={bundle}")
    manifest = call(*bundletool, "dump", "manifest", f"--bundle={bundle}", "--module=base")
    for value in (f'package="{PACKAGE}"', 'versionCode="1"', 'versionName="1.0.0"', 'minSdkVersion="26"', 'targetSdkVersion="36"'):
        require(value in manifest, f"Expected {value} in bundle")
    require(re.search(r'screenOrientation="(?:6|11|sensorLandscape|userLandscape)"', manifest), "Expected both landscape directions in bundle")
    permissions = set(re.findall(r'<uses-permission android:name="([^"]+)"', manifest))
    require(permissions==PERMISSIONS, f"Unexpected bundle permissions {permissions}")
    config = call(*bundletool, "dump", "config", f"--bundle={bundle}")
    require("PAGE_ALIGNMENT_16K" in config, "Expected PAGE_ALIGNMENT_16K in bundle config")
    native_libraries(bundle)
    print(f"Unsigned AAB verified {bundle} ({bundle.stat().st_size:,} bytes). Bundletool validated and requests 16 KiB APK alignment.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", type=Path, default=Path("builds/Coconut-1.0.0-debug.apk"))
    parser.add_argument("--bundle", type=Path, default=Path("builds/Coconut-1.0.0-unsigned.aab"))
    parser.add_argument("--build-tools", type=Path, default=Path.home()/"Library/Android/sdk/build-tools/36.1.0")
    parser.add_argument("--bundletool", type=Path, required=True)
    args = parser.parse_args()
    validate_apk(args.apk, args.build_tools)
    validate_bundle(args.bundle, args.bundletool)
