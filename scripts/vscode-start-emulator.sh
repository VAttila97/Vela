#!/usr/bin/env bash
set -euo pipefail

SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [[ -z "$SDK_ROOT" ]]; then
  echo "Set ANDROID_SDK_ROOT or ANDROID_HOME to the Android SDK." >&2
  exit 1
fi

EMULATOR="$SDK_ROOT/emulator/emulator"
ADB="$SDK_ROOT/platform-tools/adb"
APK="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/app/build/outputs/apk/debug/app-debug.apk"
for executable in "$EMULATOR" "$ADB"; do
  if [[ ! -x "$executable" ]]; then
    echo "Required Android SDK executable not found: $executable" >&2
    exit 1
  fi
done
if [[ ! -f "$APK" ]]; then
  echo "Debug APK not found: $APK. Build :app:assembleDebug first." >&2
  exit 1
fi

serial="${ANDROID_SERIAL:-}"
if [[ -n "$serial" ]]; then
  if [[ "$serial" != emulator-* ]]; then
    echo "ANDROID_SERIAL must name an emulator, not a physical device: $serial" >&2
    exit 1
  fi
elif device="$( "$ADB" devices | awk '$1 ~ /^emulator-/ { print $1; exit }' )"; [[ -n "$device" ]]; then
  serial="$device"
else
  avd_output="$("$EMULATOR" -list-avds)"
  avds=()
  while IFS= read -r avd; do
    [[ -n "$avd" ]] && avds+=("$avd")
  done <<< "$avd_output"

  avd_name="${VELA_AVD_NAME:-}"
  if [[ -z "$avd_name" ]]; then
    if [[ "${#avds[@]}" -ne 1 ]]; then
      echo "Set VELA_AVD_NAME to choose an AVD. Available AVDs: ${avds[*]:-(none)}" >&2
      exit 1
    fi
    avd_name="${avds[0]}"
  elif [[ ! " ${avds[*]} " =~ " ${avd_name} " ]]; then
    echo "AVD '$avd_name' is not configured. Available AVDs: ${avds[*]:-(none)}" >&2
    exit 1
  fi

  emulator_log="$(mktemp)"
  nohup "$EMULATOR" -avd "$avd_name" -no-boot-anim >"$emulator_log" 2>&1 </dev/null &
  emulator_pid=$!
  echo "Starting AVD $avd_name (emulator PID $emulator_pid)."
  deadline=$((SECONDS + 300))
  while (( SECONDS < deadline )); do
    serial="$("$ADB" devices | awk '$1 ~ /^emulator-/ && $2 == "device" { print $1; exit }')"
    if [[ -n "$serial" ]] && [[ "$("$ADB" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then
      break
    fi
    sleep 2
  done
  if [[ -z "$serial" ]] || [[ "$("$ADB" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]]; then
    echo "Emulator did not finish booting within 300 seconds." >&2
    cat "$emulator_log" >&2
    rm -f "$emulator_log"
    exit 1
  fi
  rm -f "$emulator_log"
fi

deadline=$((SECONDS + 300))
until [[ "$("$ADB" -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; do
  if (( SECONDS >= deadline )); then
    echo "Emulator $serial did not finish booting within 300 seconds." >&2
    exit 1
  fi
  sleep 2
done

echo "Installing $APK on $serial without removing existing app data."
"$ADB" -s "$serial" install -r "$APK"
"$ADB" -s "$serial" shell monkey -p app.vela -c android.intent.category.LAUNCHER 1
echo "Vela is ready on $serial."
