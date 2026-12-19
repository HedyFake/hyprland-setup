#!/usr/bin/env bash
# ==================================================================
#  pasang-hyprland.sh: Hyprland + KooL's Hyprland Dots untuk laptop ini
#  (Ubuntu 26.04 LTS, AMD A9-9425, Radeon R5 + R7 M440, 1366x768).
#
#  Installer yang dipakai: LinuxBeginnings/Ubuntu-Hyprland branch 26.04,
#  penerus resmi JaKooLit/Ubuntu-Hyprland (repo JaKooLit diarsipkan Maret
#  2026 dan menunjuk ke sini). Dots dan tampilannya sama: KooL's Hyprland.
#
#  Langkah:
#    1. update sistem (opsional, disarankan)
#    2. pasang git + clone installer
#    3. ./install.sh --preset preset-laptop.sh   (interaktif, 1-3 jam)
#    4. tuning-performa.sh   (efek ringan supaya tidak patah-patah)
#    5. setup-sddm.sh        (layar login SDDM bertema Hyprland)
#    6. reboot
#  Aman dijalankan ulang: langkah yang sudah selesai bisa dilewati.
#
#  Cara pakai (di terminal biasa, Ctrl+Alt+T):
#    bash ~/hyprland-setup/pasang-hyprland.sh
# ==================================================================
set -uo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$HOME/Ubuntu-Hyprland"
REPO_URL="https://github.com/LinuxBeginnings/Ubuntu-Hyprland.git"
REPO_BRANCH="26.04"
REVIEWED_COMMIT="e6a7331724b15e5df31c520900acf076dec8790a"
APT_LOCK_CONF="/etc/apt/apt.conf.d/99zz-hyprland-installer-lock-wait"

B=$'\e[1m'; C=$'\e[36m'; Y=$'\e[33m'; G=$'\e[32m'; R=$'\e[31m'; N=$'\e[0m'
ok()   { printf '%s[OK]%s %s\n' "$G" "$N" "$*"; }
note() { printf '%s[NOTE]%s %s\n' "$Y" "$N" "$*"; }
err()  { printf '%s[ERROR]%s %s\n' "$R" "$N" "$*" >&2; }
die()  { err "$*"; exit 1; }
step() { printf '\n%s%s==> %s%s\n' "$B" "$C" "$*" "$N"; }
ask_yes() { # ask_yes "pertanyaan" [Y|N]
  local a
  if [ "${2:-Y}" = "Y" ]; then
    read -r -p "$1 [Y/n]: " a || a=""
    [[ ! "$a" =~ ^[nN] ]]
  else
    read -r -p "$1 [y/N]: " a || a=""
    [[ "$a" =~ ^[yY] ]]
  fi
}

[ "$(id -u)" -eq 0 ] && die "Jangan pakai sudo. Jalankan: bash ~/hyprland-setup/pasang-hyprland.sh"
{ [ -t 0 ] && [ -t 1 ]; } || die "Jalankan dari terminal (Ctrl+Alt+T): installer-nya interaktif."
for f in preset-laptop.sh tuning-performa.sh setup-sddm.sh; do
  [ -f "$SETUP_DIR/$f" ] || die "File $SETUP_DIR/$f tidak ada."
done
# shellcheck source=/dev/null
. /etc/os-release
if [ "${VERSION_ID:-}" != "26.04" ]; then
  note "Skrip ini disiapkan untuk Ubuntu 26.04, sistem ini: ${PRETTY_NAME:-?}"
  ask_yes "Tetap lanjut?" N || exit 1
fi

cat <<EOF

${B}KooL's Hyprland untuk Ubuntu 26.04: setelan khusus laptop ini${N}
  CPU  : AMD A9-9425 (2 core)       GPU : Radeon R5 (utama) + R7 M440
  Layar: 1366x768                    Hyprland dari PPA cppiber (v0.57)

Yang akan dilakukan:
  1. Update sistem (opsional)
  2. Pasang git + ambil installer KooL branch 26.04
  3. Jalankan installer KooL (interaktif, ${B}1-3 jam${N} di CPU 2 core karena
     waybar, quickshell, wallust, awww dikompilasi dari source)
  4. Setelan performa: blur tipis, tanpa bayangan, animasi singkat,
     kursor hardware (tampilan KooL tetap)
  5. Layar login SDDM bertema Hyprland (GDM tetap ada sebagai cadangan)
  6. Reboot

${Y}Sebelum mulai:${N} colok charger, jangan tutup layar laptop, internet stabil.
Sesi GNOME ini tetap jalan selama instalasi; GDM baru diganti SDDM setelah reboot.
EOF
ask_yes "Mulai sekarang?" Y || exit 0

# ---------- sudo sekali, dijaga tetap aktif ----------
sudo -v || die "Butuh izin sudo."
( while kill -0 "$$" 2>/dev/null; do sudo -n true 2>/dev/null; sleep 50; done ) &
KEEPALIVE=$!

# apt menunggu (maks. 10 menit) kalau sedang dipakai unattended-upgrades,
# daripada gagal di tengah instalasi. Dihapus lagi saat skrip selesai.
printf 'DPkg::Lock::Timeout "600";\n' | sudo tee "$APT_LOCK_CONF" >/dev/null
cleanup() {
  kill "$KEEPALIVE" 2>/dev/null
  sudo -n rm -f "$APT_LOCK_CONF" 2>/dev/null || true
}
trap cleanup EXIT

# Cegah laptop sleep selama instalasi panjang.
INHIBIT=()
if command -v systemd-inhibit >/dev/null 2>&1 \
   && systemd-inhibit --what=sleep:idle --who=test --why=test true 2>/dev/null; then
  INHIBIT=(systemd-inhibit --what=sleep:idle --who="Hyprland installer" --why="Instalasi Hyprland sedang berjalan")
fi

# ---------- 1. update sistem ----------
step "1/6 Update sistem"
if ask_yes "Update semua paket dulu? (disarankan oleh installer KooL)" Y; then
  sudo apt-get update && sudo apt-get -y full-upgrade \
    && ok "Sistem ter-update." || note "Update gagal; lanjut saja."
else
  note "Update dilewati."
fi

# ---------- 2. installer ----------
step "2/6 Mengambil installer KooL (branch $REPO_BRANCH)"
if ! command -v git >/dev/null 2>&1; then
  sudo apt-get update && sudo apt-get install -y git || die "Gagal memasang git."
fi
if [ -d "$REPO_DIR/.git" ]; then
  ok "Installer sudah ada di $REPO_DIR"
elif [ -e "$REPO_DIR" ]; then
  die "$REPO_DIR sudah ada tapi bukan clone git. Ganti namanya dulu, lalu jalankan ulang."
else
  git clone --depth=1 -b "$REPO_BRANCH" "$REPO_URL" "$REPO_DIR" || die "Gagal clone $REPO_URL"
fi
head_sha="$(git -C "$REPO_DIR" rev-parse HEAD 2>/dev/null || echo "?")"
if [ "$head_sha" = "$REVIEWED_COMMIT" ]; then
  ok "Versi installer sama dengan yang sudah direview (${head_sha:0:7})."
else
  note "Versi installer ${head_sha:0:7} lebih baru dari versi yang direview (${REVIEWED_COMMIT:0:7})."
fi
chmod +x "$REPO_DIR/install.sh"

# ---------- 3. installer KooL ----------
step "3/6 Installer KooL's Hyprland"
run_installer=1
if command -v Hyprland >/dev/null 2>&1 && [ -f "$HOME/.config/hypr/hyprland.lua" ]; then
  ok "Hyprland dan KooL dots sudah terpasang."
  ask_yes "Jalankan installer KooL lagi (update/ulang)?" N || run_installer=0
fi
if [ "$run_installer" -eq 1 ]; then
  cat <<EOF

${B}Panduan menjawab pertanyaan installer:${N}
  "Do you still want to continue ...?"               -> ${B}y${N}
  Jendela Welcome / "Proceed with Installation?"     -> ${B}OK / Yes${N}
  "Active non-SDDM login manager(s) detected"        -> ${B}OK${N}  (normal, SDDM dipasang di langkah 5)
  "Input Group"                                      -> ${B}OK${N}
  Daftar opsi (centang sudah terisi dari preset)     -> ${B}Enter${N}, lalu ${B}Yes${N}
  Password sudo / password saat ganti shell ke zsh   -> ketik password kamu
  Dots: keyboard "Are these settings correct?"       -> ${B}Y${N}  (layout us)
  Dots: pilihan resolusi monitor                     -> ${B}1${N}  (< 1440p, layarmu 1366x768)
  Dots: "change to 12H (AM/PM) clock format?"        -> ${B}n${N}  (format 24 jam)
  Dots: download wallpaper tambahan (~1 GB)          -> bebas (y kalau internet kencang)
  ${R}"Would you like to reboot now? (y/n)"               -> n${N}  ${B}PENTING${N}: supaya langkah 4-5 jalan

EOF
  read -r -p "Tekan Enter untuk memulai installer KooL..." _ || true
  (cd "$REPO_DIR" && "${INHIBIT[@]}" ./install.sh --preset "$SETUP_DIR/preset-laptop.sh")
  rc=$?
  if ! command -v Hyprland >/dev/null 2>&1 && ! dpkg -s hyprland >/dev/null 2>&1; then
    die "Hyprland belum terpasang (kode keluar $rc). Lihat log di $REPO_DIR/Install-Logs/"
  fi
  [ "$rc" -ne 0 ] && note "Installer selesai dengan kode $rc; cek ringkasan di atas dan $REPO_DIR/Install-Logs/"
  ok "Hyprland terpasang: $(Hyprland --version 2>/dev/null | head -n1)"
fi

# ---------- 4. tuning ----------
step "4/6 Setelan performa untuk Radeon R5"
if [ -f "$HOME/.config/hypr/hyprland.lua" ]; then
  bash "$SETUP_DIR/tuning-performa.sh" || note "Tuning gagal; bisa diulang: bash $SETUP_DIR/tuning-performa.sh"
else
  note "KooL dots tidak terpasang (~/.config/hypr/hyprland.lua tidak ada); tuning dilewati."
fi

# ---------- 5. SDDM ----------
step "5/6 Layar login SDDM bertema Hyprland"
if ask_yes "Pasang dan aktifkan SDDM (berlaku setelah reboot)?" Y; then
  bash "$SETUP_DIR/setup-sddm.sh" || note "Setup SDDM gagal; GDM tetap dipakai. Ulangi: bash $SETUP_DIR/setup-sddm.sh"
else
  note "SDDM dilewati; Hyprland tetap bisa dipilih dari ikon gerigi di login GDM."
fi

# ---------- 6. selesai ----------
step "6/6 Selesai"
cat <<EOF
Setelah reboot:
  - Di layar login, pastikan sesi ${B}Hyprland${N} terpilih, lalu masukkan password.
  - Login pertama agak lama: wallpaper dan warna wallust disiapkan sekali.
  - ${B}SUPER+H${N} = daftar shortcut   ${B}SUPER+Enter${N} = terminal   ${B}SUPER+D${N} = menu aplikasi
  - ${B}SUPER+SHIFT+G${N} = Game Mode (matikan semua efek)   ${B}SUPER+ALT+O${N} = ganti level blur
  - ${B}SUPER+W${N} = ganti wallpaper   ${B}SUPER+SHIFT+E${N} = Quick Settings (termasuk wallpaper SDDM)
EOF
if ask_yes "Reboot sekarang?" Y; then
  cleanup
  trap - EXIT
  systemctl reboot
fi
