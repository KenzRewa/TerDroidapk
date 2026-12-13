#!/data/data/com.termux/files/usr/bin/bash
# TerDroid - setup pertama kali.
# Memasang shim `sudo`, update + upgrade paket, lalu Java / Node / Python / tools lain.
#
# Pemakaian (di dalam aplikasi):
#   bash terdroid-setup.sh                 -> semuanya (base java node python c)
#   bash terdroid-setup.sh java node       -> hanya yang dipilih
#   curl -fsSL <url-raw-skrip> | bash -s -- python
#
# Opsi lewat environment:
#   TERDROID_JAVA_PKG=openjdk-21  (default: openjdk-17)

set -o pipefail

if [ -z "${PREFIX:-}" ] || [ ! -d "$PREFIX/bin" ]; then
  echo "Skrip ini harus dijalankan di dalam aplikasi terminal (Termux/TerDroid)." >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
JAVA_PKG="${TERDROID_JAVA_PKG:-openjdk-17}"
FAILED=()

say() { printf '\n==> %s\n' "$*"; }

apt_install() {
  local p
  for p in "$@"; do
    if apt-get install -y -o Dpkg::Options::=--force-confold "$p"; then
      :
    else
      echo "!! gagal memasang: $p" >&2
      FAILED+=("$p")
    fi
  done
}

# Pasang paket pertama yang berhasil dari daftar alternatif.
apt_install_first() {
  local p
  for p in "$@"; do
    if apt-get install -y -o Dpkg::Options::=--force-confold "$p"; then
      return 0
    fi
  done
  echo "!! gagal memasang salah satu dari: $*" >&2
  FAILED+=("$1")
}

install_sudo_shim() {
  if command -v sudo >/dev/null 2>&1; then
    say "sudo sudah tersedia: $(command -v sudo)"
    return
  fi
  say "Memasang shim sudo"
  cat > "$PREFIX/bin/sudo" <<'SHIM'
#!/bin/sh
# Shim sudo untuk Android tanpa root: menjalankan perintah apa adanya.
# Ini BUKAN akses root. apt/pkg di Termux memang tidak butuh root.
while [ $# -gt 0 ]; do
  case "$1" in
    --) shift; break ;;
    -E|-H|-n|-S|-k|-K|-b|-A) shift ;;
    -*) echo "sudo (shim): opsi '$1' tidak didukung" >&2; exit 1 ;;
    *) break ;;
  esac
done
if [ $# -eq 0 ]; then
  echo "pemakaian: sudo [opsi] perintah ..." >&2
  exit 1
fi
exec "$@"
SHIM
  sed -i "1s|.*|#!$PREFIX/bin/sh|" "$PREFIX/bin/sudo"
  chmod 755 "$PREFIX/bin/sudo"
}

install_aliases() {
  local rc="$HOME/.bashrc"
  touch "$rc"
  if grep -q '# >>> terdroid >>>' "$rc"; then
    return
  fi
  cat >> "$rc" <<'RC'

# >>> terdroid >>>
alias aptup='sudo apt update && sudo apt upgrade -y'
# <<< terdroid <<<
RC
}

# ---- pilih profil ----
if [ $# -eq 0 ]; then
  set -- base java node python c
fi
for a in "$@"; do
  case "$a" in
    base|java|node|python|c) ;;
    *) echo "Profil tidak dikenal: $a (pilihan: base java node python c)" >&2; exit 1 ;;
  esac
done

install_sudo_shim

say "apt update"
if ! apt-get update; then
  echo "apt update gagal. Coba ganti mirror dengan: termux-change-repo" >&2
  exit 1
fi

say "apt upgrade"
apt-get -y -o Dpkg::Options::=--force-confold upgrade || FAILED+=("upgrade")

for prof in "$@"; do
  case "$prof" in
    base)   say "Tools dasar";  apt_install git curl wget nano vim zip unzip openssh ;;
    java)   say "Java";         apt_install "$JAVA_PKG" ;;
    node)   say "Node.js";      apt_install_first nodejs-lts nodejs ;;
    python) say "Python";       apt_install python python-pip ;;
    c)      say "Compiler C/C++"; apt_install clang make cmake pkg-config ;;
  esac
done

install_aliases

say "Ringkasan"
command -v java   >/dev/null 2>&1 && java -version 2>&1 | head -n1
command -v node   >/dev/null 2>&1 && echo "node $(node -v)  npm $(npm -v 2>/dev/null)"
command -v python >/dev/null 2>&1 && python --version
command -v pip    >/dev/null 2>&1 && pip --version

if [ "${#FAILED[@]}" -gt 0 ]; then
  echo
  echo "Gagal: ${FAILED[*]}"
  echo "Coba ulang satu per satu, mis.: pkg install <nama-paket>"
  exit 1
fi
echo
echo "Selesai. Buka sesi baru atau jalankan: source ~/.bashrc"
