#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
sdk="${ANDROID_SDK_ROOT:-${HOME}/Android/Sdk}"
adb="$sdk/platform-tools/adb"
emulator="$sdk/emulator/emulator"
avd="Medium_Phone_API_37.0"
serial="emulator-5554"
apk="$repo_root/app/build/outputs/apk/debug/app-debug.apk"

if [[ ! -x "$adb" ]]; then
    printf 'Android Debug Bridge was not found at %s\n' "$adb" >&2
    exit 1
fi

if [[ ! -x "$emulator" ]]; then
    printf 'Android emulator was not found at %s\n' "$emulator" >&2
    exit 1
fi

if [[ ! -f "$apk" ]]; then
    printf 'Debug APK was not found at %s; build it first.\n' "$apk" >&2
    exit 1
fi

"$adb" start-server

if [[ "$("$adb" -s "$serial" get-state 2>/dev/null || true)" != "device" ]]; then
    if "$adb" devices | awk -v serial="$serial" '$1 == serial && $2 == "offline" { found = 1 } END { exit !found }'; then
        "$adb" reconnect offline
    else
        if ! "$emulator" -list-avds | grep -Fxq "$avd"; then
            printf 'AVD %s was not found. Create it in Android Studio Device Manager.\n' "$avd" >&2
            exit 1
        fi
        "$emulator" -avd "$avd" -port 5554 -gpu swiftshader_indirect \
            -no-snapshot-load -no-snapshot-save >/dev/null 2>&1 </dev/null &
    fi
fi

connected=false
for ((attempt = 0; attempt < 90; attempt++)); do
    if [[ "$("$adb" -s "$serial" get-state 2>/dev/null || true)" == "device" ]]; then
        connected=true
        break
    fi
    sleep 2
done

if [[ "$connected" != true ]]; then
    printf 'Emulator %s did not become available within 3 minutes.\n' "$serial" >&2
    exit 1
fi

booted=false
for ((attempt = 0; attempt < 90; attempt++)); do
    if [[ "$("$adb" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then
        booted=true
        break
    fi
    sleep 2
done

if [[ "$booted" != true ]]; then
    printf 'Android on %s did not finish booting within 3 minutes.\n' "$serial" >&2
    exit 1
fi

"$adb" -s "$serial" install -r "$apk"
printf 'Vela installed on %s. VS Code will launch the app now.\n' "$serial"
