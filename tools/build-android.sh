#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

godot_bin=${GODOT_BIN:-godot}
if ! command -v "$godot_bin" >/dev/null 2>&1; then
    godot_bin=/Applications/Godot.app/Contents/MacOS/Godot
fi

if [ -z "${JAVA_HOME:-}" ] && [ -x /usr/libexec/java_home ]; then
    JAVA_HOME=$(/usr/libexec/java_home -v 17)
    export JAVA_HOME
fi

target=${1:-all}
case "$target" in
    all|debug|release) ;;
    *) printf '%s\n' 'Usage: tools/build-android.sh [all|debug|release]' >&2; exit 2 ;;
esac
mkdir -p builds .android android
touch android/.gdignore
if [ ! -f android/build/build.gradle ]; then
    version=$("$godot_bin" --version | cut -d. -f1-4)
    template_dir=${GODOT_EXPORT_TEMPLATES:-"$HOME/Library/Application Support/Godot/export_templates"}
    template="$template_dir/$version/android_source.zip"
    if [ ! -f "$template" ]; then
        printf 'Set GODOT_EXPORT_TEMPLATES to the directory containing %s/android_source.zip.\n' "$version" >&2
        exit 1
    fi
    mkdir -p android/build
    unzip -q "$template" -d android/build
    printf '%s\n' "$version" > android/.build_version
fi
touch android/build/.gdignore
"$godot_bin" --headless --path . --log-file .android/import.log --import

if [ "$target" = all ] || [ "$target" = debug ]; then
    # Dedicated local QA credentials. Android debug signing uses a public test password.
    if [ ! -f .android/coconut-debug.keystore ]; then
        keytool -genkeypair -keystore .android/coconut-debug.keystore -storepass android \
            -keypass android -alias coconutdebug -keyalg RSA -keysize 2048 \
            -dname 'CN=Coconut Local QA,O=AllMighties' -validity 10000
    fi
    GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$PWD/.android/coconut-debug.keystore" \
    GODOT_ANDROID_KEYSTORE_DEBUG_USER=coconutdebug \
    GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android \
        "$godot_bin" --headless --path . --log-file .android/debug.log \
            --export-debug "Android Debug" builds/Coconut-1.0.0-debug.apk
fi
if [ "$target" = all ] || [ "$target" = release ]; then
    "$godot_bin" --headless --path . --log-file .android/release.log \
        --export-release "Android Release" builds/Coconut-1.0.0-unsigned.aab
fi
