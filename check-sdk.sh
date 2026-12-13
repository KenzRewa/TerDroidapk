#!/usr/bin/env bash
# Memeriksa APK hasil build: minSdk sesuai permintaan dan targetSdk tidak lebih dari 28.
# targetSdk > 28 membuat Android 10+ menolak eksekusi binary dari folder data aplikasi,
# sehingga terminal tidak bisa menjalankan perintah.
set -euo pipefail

APK_DIR="${1:?Pemakaian: check-sdk.sh <folder apk> <min|keep> [target maksimal, default 28]}"
MIN="${2:-29}"
TARGET_MAX="${3:-28}"

AAPT2="${AAPT2:-}"
if [ -z "$AAPT2" ]; then
  SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  AAPT2="$(find "$SDK/build-tools" -name aapt2 2>/dev/null | sort -V | tail -n1 || true)"
fi
if [ -z "$AAPT2" ] || [ ! -x "$AAPT2" ]; then
  echo "ERROR: aapt2 tidak ditemukan (ANDROID_HOME belum diatur?)." >&2
  exit 1
fi

shopt -s nullglob
apks=("$APK_DIR"/*.apk)
if [ "${#apks[@]}" -eq 0 ]; then
  echo "ERROR: tidak ada APK di $APK_DIR" >&2
  exit 1
fi

bad=0
for apk in "${apks[@]}"; do
  info="$("$AAPT2" dump badging "$apk")"
  got_min="$(printf '%s\n' "$info" | sed -n "s/^sdkVersion:'\([0-9]*\)'.*/\1/p" | head -n1)"
  got_target="$(printf '%s\n' "$info" | sed -n "s/^targetSdkVersion:'\([0-9]*\)'.*/\1/p" | head -n1)"
  echo "$(basename "$apk"): minSdk=${got_min:-?} targetSdk=${got_target:-?}"

  if [ "$MIN" != "keep" ] && [ "$got_min" != "$MIN" ]; then
    echo "ERROR: minSdk APK ($got_min) tidak sama dengan permintaan ($MIN)." >&2
    bad=1
  fi
  if [ -z "$got_target" ] || [ "$got_target" -gt "$TARGET_MAX" ]; then
    echo "ERROR: targetSdk ${got_target:-?} lebih dari $TARGET_MAX; terminal tidak akan bisa menjalankan perintah di Android 10+." >&2
    echo "       Pakai tag rilis stabil termux-app pada input termux_ref." >&2
    bad=1
  fi
done
exit "$bad"
