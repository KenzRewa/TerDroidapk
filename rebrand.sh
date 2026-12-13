#!/usr/bin/env bash
# Mengganti label aplikasi pada source termux-app.
# Package name SENGAJA tetap com.termux supaya repo paket resmi (apt) tetap cocok.
set -euo pipefail

DIR="${1:?Pemakaian: rebrand.sh <folder termux-app> [nama aplikasi]}"
NAME="${2:-TerDroid}"

re='^[A-Za-z0-9][A-Za-z0-9 ._-]{0,29}$'
if ! [[ $NAME =~ $re ]]; then
  echo "ERROR: nama hanya boleh huruf/angka/spasi/titik/strip, maksimal 30 karakter." >&2
  exit 1
fi

RES="$DIR/app/src/main/res"
mapfile -t FILES < <(grep -rl 'name="application_name"' "$RES" --include=strings.xml 2>/dev/null || true)

if [ "${#FILES[@]}" -eq 0 ]; then
  echo "::warning::string application_name tidak ditemukan; APK tetap dibuild dengan nama bawaan."
  exit 0
fi

for f in "${FILES[@]}"; do
  sed -i -E "s|(<string name=\"application_name\"[^>]*>)[^<]*(</string>)|\1${NAME}\2|" "$f"
  echo "rebrand: $f -> $NAME"
done
