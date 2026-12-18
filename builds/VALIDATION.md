# Coconut 1.0.0 Android validation

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `Coconut-1.0.0-debug.apk` | 81,860,857 | `3716d9385844d41553eaaae335daae413f0c5ed1d31fed07738c9c3ffe5622ae` |
| `Coconut-1.0.0-unsigned.aab` | 28,194,378 | `99a3c65487e7bae6414548362ddacc9208000400a1701a1eed136f3c08d18b31` |

- Package `com.allmighties.coconutoutofoffice`, version name `1.0.0` and code `1`.
- API 26 minimum, API 36 target, AArch64 native libraries and a user-landscape request for both landscape directions.
- VIBRATE is the only requested permission. Adaptive foreground and background are present in the project export definitions.
- Debug APK signature verified with Android Build Tools 36.1.0. The bundle has no upload signature.
- Bundletool 1.18.3 validation passed. Bundle config specifies `PAGE_ALIGNMENT_16K`. Both artifacts contain only `arm64-v8a` libraries, and every ELF LOAD segment has 16 KiB alignment. APK ZIP alignment passed for the debug APK and a separately generated, locally signed universal APK from the bundle.
- ADB showed no connected device. Install and launch, touch and Vulkan checks, and execution on an Android runtime using 16 KiB pages remain pending. No Play state was changed.
