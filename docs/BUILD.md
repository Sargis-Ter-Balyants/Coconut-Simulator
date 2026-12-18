# Android builds

Use Godot 4.7.2, corresponding Android export templates, OpenJDK 17, Android SDK 36 and Build Tools 36.1.0. Set the Java and Android SDK paths in Godot's Editor Settings. Set `GODOT_BIN` for a non-default executable. On hosts with a different template location, set `GODOT_EXPORT_TEMPLATES` to the parent containing the versioned template folder. The script extracts the matching standard Android Gradle project locally. [Godot Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)

```sh
tools/build-android.sh
adb install -r builds/Coconut-1.0.0-debug.apk
adb shell monkey -p com.allmighties.coconutoutofoffice -c android.intent.category.LAUNCHER 1
python3 tools/verify-android.py --bundletool /path/to/bundletool-all.jar
```

The debug APK uses a game-specific local QA key. The AAB is exported unsigned. To prepare an upload, create a dedicated upload key outside the repository and keep its recovery details in the team's credential store. This example prompts for credentials.

```sh
keytool -genkeypair -keystore /secure/path/coconut-upload.jks -alias coconut-upload -keyalg RSA -keysize 2048 -validity 10000
jarsigner -keystore /secure/path/coconut-upload.jks -signedjar builds/Coconut-1.0.0-release.aab builds/Coconut-1.0.0-unsigned.aab coconut-upload
jarsigner -verify -verbose -certs builds/Coconut-1.0.0-release.aab
```

Validate both artifacts after every export. Check phone target requirements and test on a 16 KiB Android instance before submission. [Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en-en) · [Android page sizes](https://developer.android.com/guide/practices/page-sizes)
