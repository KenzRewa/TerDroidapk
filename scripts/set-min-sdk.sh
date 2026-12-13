#!/usr/bin/env bash
# Menaikkan minSdkVersion pada source termux-app (29 = Android 10).
# targetSdkVersion TIDAK diubah: Termux perlu target 28 agar bisa menjalankan binary di Android 10+.
set -euo pipefail

DIR="${1:?Pemakaian: set-min-sdk.sh <folder termux-app> <angka|keep>}"
MIN="${2:-29}"

if [ "$MIN" = "keep" ]; then
  echo "min_sdk: dibiarkan sesuai bawaan termux-app"
  exit 0
fi

case "$MIN" in
  ''|*[!0-9]*) echo "ERROR: min_sdk harus angka (mis. 29 = Android 10) atau 'keep'." >&2; exit 1 ;;
esac

FILE="$DIR/gradle.properties"
if ! grep -qE '^minSdkVersion=' "$FILE" 2>/dev/null; then
  echo "ERROR: minSdkVersion tidak ditemukan di $FILE. Jalankan ulang dengan min_sdk=keep." >&2
  exit 1
fi

sed -i -E "s/^minSdkVersion=.*/minSdkVersion=${MIN}/" "$FILE"
echo "min_sdk diatur:"
grep -E '^(minSdkVersion|targetSdkVersion)=' "$FILE"
