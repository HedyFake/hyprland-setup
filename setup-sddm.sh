#!/usr/bin/env bash
# ==================================================================
#  setup-sddm.sh: login SDDM bertema KooL Hyprland (simple_sddm_2)
#  untuk Ubuntu 26.04, dipasang dengan aman selagi GDM masih berjalan.
#
#  Beda dengan install-scripts/sddm.sh bawaan installer:
#    - GDM TIDAK dimatikan sekarang (sesi GNOME/terminal ini tetap jalan);
#      GDM cuma tidak dipakai lagi mulai boot berikutnya.
#    - /etc/X11/default-display-manager diisi /usr/bin/sddm. Di Ubuntu,
#      sddm.service menolak start kalau file ini masih menunjuk GDM
#      (layar boot jadi hitam).
#    - Modul QML yang dibutuhkan tema dipasang lengkap (Qt5Compat,
#      QtMultimedia, VirtualKeyboard, plugin xcb/svg), plus driver input
#      Xorg supaya keyboard/touchpad bisa dipakai di layar login.
#    - Tema disesuaikan: 1366x768, font JetBrainsMono Nerd, wallpaper +
#      warna wallust dari desktop KooL, sesi Hyprland terpilih otomatis.
#
#  Kembali ke GDM kapan saja: sudo dpkg-reconfigure gdm3  (pilih gdm3), reboot.
# ==================================================================
set -uo pipefail

THEME_NAME="simple_sddm_2"
THEME_REPO="https://github.com/LinuxBeginnings/simple-sddm-2.git"
THEMES_DIR="/usr/share/sddm/themes"
THEME_DIR="$THEMES_DIR/$THEME_NAME"
CONF_D="/etc/sddm.conf.d"
CONF_FILE="$CONF_D/10-kool-hyprland.conf"
HEADER_TEXT="Hyprland"

ok()   { printf '\e[32m[OK]\e[0m %s\n' "$*"; }
note() { printf '\e[33m[NOTE]\e[0m %s\n' "$*"; }
err()  { printf '\e[31m[ERROR]\e[0m %s\n' "$*" >&2; }
die()  { err "$*"; exit 1; }

[ "$(id -u)" -eq 0 ] && die "Jalankan sebagai user biasa (skrip akan memanggil sudo sendiri)."
sudo -v || die "Butuh izin sudo."

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# ---------- ukuran layar ----------
SCREEN_W=1366
SCREEN_H=768
for m in /sys/class/drm/card*-eDP-*/modes; do
  [ -s "$m" ] || continue
  mode="$(head -n1 "$m")"
  if [[ "$mode" =~ ^([0-9]+)x([0-9]+) ]]; then
    SCREEN_W="${BASH_REMATCH[1]}"
    SCREEN_H="${BASH_REMATCH[2]}"
    break
  fi
done
FONT_SIZE=$(( (SCREEN_H + 40) / 80 ))   # rumus bawaan tema: tinggi layar / 80
ok "Layar ${SCREEN_W}x${SCREEN_H}, ukuran font login ${FONT_SIZE}"

# ---------- 1. paket ----------
PKGS=(
  xserver-xorg-input-libinput        # keyboard/touchpad di greeter Xorg
  qt6-qpa-plugins                    # plugin platform xcb untuk Qt6
  qt6-svg-plugins libqt6svg6         # ikon SVG tema
  qt6-image-formats-plugins          # wallpaper webp dsb.
  qml6-module-qtquick-controls qml6-module-qtquick-templates
  qml6-module-qtquick-layouts qml6-module-qtquick-window
  qml6-module-qtquick-effects qml6-module-qt5compat-graphicaleffects
  qml6-module-qtmultimedia
  qml6-module-qtquick-virtualkeyboard qt6-virtualkeyboard-plugin
  qml6-module-qtqml-workerscript
)
note "Memasang SDDM (tanpa paket rekomendasi KDE) dan modul Qt untuk tema..."
sudo apt-get update || die "apt-get update gagal."
# noninteractive: pilihan display manager diatur sendiri di langkah 5.
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends sddm \
  || die "Gagal memasang sddm."
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${PKGS[@]}" \
  || die "Gagal memasang modul Qt untuk tema SDDM."
ok "SDDM dan dependensi tema terpasang."

# ---------- 2. tema simple_sddm_2 ----------
note "Mengunduh tema $THEME_NAME..."
git clone --depth=1 "$THEME_REPO" "$WORK/$THEME_NAME" || die "Gagal clone $THEME_REPO"
rm -rf "$WORK/$THEME_NAME/.git"
[ -f "$WORK/$THEME_NAME/Main.qml" ] && [ -f "$WORK/$THEME_NAME/theme.conf" ] \
  || die "Isi tema tidak lengkap (Main.qml/theme.conf tidak ada)."
if [ -d "$THEME_DIR" ]; then
  sudo rm -rf "$THEME_DIR.bak"
  sudo mv "$THEME_DIR" "$THEME_DIR.bak"
  note "Tema lama dipindah ke $THEME_DIR.bak"
fi
sudo mkdir -p "$THEMES_DIR"
sudo cp -r "$WORK/$THEME_NAME" "$THEME_DIR" || die "Gagal menyalin tema."
sudo chown -R root:root "$THEME_DIR"
ok "Tema terpasang di $THEME_DIR"

# ---------- 3. font untuk greeter ----------
FONT_SRC="$HOME/.local/share/fonts/JetBrainsMonoNerd"
FONT_FAMILY=""
if [ -d "$FONT_SRC" ]; then
  sudo mkdir -p /usr/local/share/fonts
  sudo cp -rT "$FONT_SRC" /usr/local/share/fonts/JetBrainsMonoNerd && FONT_FAMILY="JetBrainsMono Nerd Font"
  sudo fc-cache -f >/dev/null 2>&1 || true
  ok "Font JetBrainsMono Nerd disalin ke /usr/local/share/fonts"
else
  note "Font JetBrainsMono Nerd belum ada di $FONT_SRC; login memakai font bawaan."
fi

# ---------- 4. kustomisasi tampilan ----------
CONF="$THEME_DIR/theme.conf"
set_conf() { # set_conf KEY VALUE: ganti/isi baris KEY="..." di bagian [General]
  local key="$1" val="$2" esc
  esc="$(printf '%s' "$val" | sed 's/[&|\\]/\\&/g')"
  if sudo grep -qE "^#?${key}=" "$CONF"; then
    sudo sed -i -E "0,/^#?${key}=.*/s||${key}=\"${esc}\"|" "$CONF"
  else
    printf '%s="%s"\n' "$key" "$val" | sudo tee -a "$CONF" >/dev/null
  fi
}
set_conf ScreenWidth "$SCREEN_W"
set_conf ScreenHeight "$SCREEN_H"
set_conf FontSize "$FONT_SIZE"
set_conf HeaderText "$HEADER_TEXT"
set_conf HourFormat "HH:mm"
set_conf DateFormat "dddd, d MMMM yyyy"
[ -n "$FONT_FAMILY" ] && set_conf Font "$FONT_FAMILY"

# Wallpaper desktop KooL saat ini -> latar layar login. Disalin ke
# Backgrounds/default, file yang juga dipakai menu sinkronisasi KooL
# (SUPER+SHIFT+E > SDDM wallpaper), jadi sinkronisasi berikutnya tetap jalan.
is_image() {
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in
  *.jpg | *.jpeg | *.png | *.webp | *.bmp) return 0 ;;
  *) return 1 ;;
  esac
}
WALL=""
for c in "$HOME/.config/hypr/wallpaper_effects/.wallpaper_current" \
         "$HOME/.config/hypr/rofi/.current_wallpaper"; do
  r="$(readlink -f "$c" 2>/dev/null || true)"
  # .wallpaper_current bisa berupa salinan tanpa ekstensi; cek isinya.
  if [ -n "$r" ] && [ -f "$r" ] && { is_image "$r" || file -b --mime-type "$r" 2>/dev/null | grep -q '^image/'; }; then
    WALL="$r"
    break
  fi
done
if [ -z "$WALL" ] && [ -d "$HOME/Pictures/wallpapers" ]; then
  WALL="$(find "$HOME/Pictures/wallpapers" -maxdepth 1 -type f \
          \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) | sort | head -n1)"
fi
if [ -n "$WALL" ]; then
  BG="$WORK/background.jpg"
  IM=""
  command -v magick >/dev/null 2>&1 && IM="magick"
  [ -z "$IM" ] && command -v convert >/dev/null 2>&1 && IM="convert"
  if [ -n "$IM" ]; then
    # [0] = frame pertama, jaga-jaga kalau gambarnya animasi.
    "$IM" "${WALL}[0]" -resize "${SCREEN_W}x${SCREEN_H}^" -gravity center \
      -extent "${SCREEN_W}x${SCREEN_H}" -quality 92 "$BG" 2>/dev/null || true
  fi
  [ -s "$BG" ] || BG="$WALL"
  sudo install -m 0644 "$BG" "$THEME_DIR/Backgrounds/default"
  set_conf Background "Backgrounds/default"
  ok "Latar login: $(basename "$WALL")"
else
  note "Wallpaper KooL tidak ditemukan; latar login memakai bawaan tema."
fi

# Warna wallust (sama seperti sddm_wallpaper.sh milik KooL).
RASI="$HOME/.config/hypr/rofi/wallust/colors-rofi.rasi"
if [ -f "$RASI" ]; then
  getc() { grep -oP "$1:\\s*\\K#[A-Fa-f0-9]+" "$RASI" | head -n1; }
  c13="$(getc color13)"; c12="$(getc color12)"; c0="$(getc color0)"
  c10="$(getc color10)"; c14="$(getc color14)"
  if [ -n "$c13" ] && [ -n "$c12" ] && [ -n "$c0" ] && [ -n "$c10" ] && [ -n "$c14" ]; then
    for k in HeaderTextColor DateTextColor TimeTextColor DropdownSelectedBackgroundColor \
             SystemButtonsIconsColor SessionButtonTextColor VirtualKeyboardButtonTextColor \
             HoverSystemButtonsIconsColor HoverSessionButtonTextColor HoverVirtualKeyboardButtonTextColor; do
      set_conf "$k" "$c13"
    done
    for k in HighlightBackgroundColor LoginFieldTextColor PasswordFieldTextColor; do set_conf "$k" "$c12"; done
    set_conf DropdownBackgroundColor "$c0"
    set_conf HighlightTextColor "$c10"
    for k in PlaceholderTextColor UserIconColor PasswordIconColor HoverUserIconColor HoverPasswordIconColor; do
      set_conf "$k" "$c14"
    done
    ok "Warna login mengikuti palet wallust desktop."
  else
    note "Palet wallust tidak lengkap; warna login memakai bawaan tema."
  fi
else
  note "Palet wallust belum ada; warna login memakai bawaan tema."
fi

# ---------- 5. konfigurasi SDDM ----------
sudo mkdir -p "$CONF_D"
CURSOR_LINES=""
if [ -d /usr/share/icons/Bibata-Modern-Ice ] || [ -d "$HOME/.icons/Bibata-Modern-Ice" ] \
   || [ -d "$HOME/.local/share/icons/Bibata-Modern-Ice" ]; then
  if [ ! -d /usr/share/icons/Bibata-Modern-Ice ]; then
    for d in "$HOME/.local/share/icons/Bibata-Modern-Ice" "$HOME/.icons/Bibata-Modern-Ice"; do
      [ -d "$d" ] && sudo cp -r "$d" /usr/share/icons/ && break
    done
  fi
  CURSOR_LINES=$'CursorTheme=Bibata-Modern-Ice\nCursorSize=24'
fi
sudo tee "$CONF_FILE" >/dev/null <<EOF
# Dibuat oleh ~/hyprland-setup/setup-sddm.sh
[General]
DisplayServer=x11
InputMethod=qtvirtualkeyboard

[Theme]
Current=$THEME_NAME
$CURSOR_LINES
EOF
ok "Konfigurasi SDDM: $CONF_FILE"

# Sesi Hyprland terpilih otomatis di login pertama.
SESSION=""
for s in /usr/share/wayland-sessions/hyprland.desktop /usr/share/wayland-sessions/Hyprland.desktop; do
  [ -f "$s" ] && SESSION="$s" && break
done
[ -z "$SESSION" ] && SESSION="$(ls /usr/share/wayland-sessions/*yprland*.desktop 2>/dev/null | grep -v uwsm | head -n1)"
if [ -n "$SESSION" ] && [ -d /var/lib/sddm ] && ! sudo test -f /var/lib/sddm/state.conf; then
  printf '[Last]\nUser=%s\nSession=%s\n' "$USER" "$SESSION" | sudo tee /var/lib/sddm/state.conf >/dev/null
  sudo chown sddm:sddm /var/lib/sddm/state.conf 2>/dev/null || true
  ok "Sesi default di layar login: $(basename "$SESSION")"
elif [ -z "$SESSION" ]; then
  note "File sesi Hyprland tidak ditemukan di /usr/share/wayland-sessions."
fi

# ---------- 6. jadikan SDDM display manager default (berlaku mulai boot berikutnya) ----------
echo "/usr/bin/sddm" | sudo tee /etc/X11/default-display-manager >/dev/null
sudo DEBIAN_FRONTEND=noninteractive dpkg-reconfigure sddm >/dev/null 2>&1 || true
want="/usr/lib/systemd/system/sddm.service"
if [ "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)" != "$want" ]; then
  sudo ln -sf /lib/systemd/system/sddm.service /etc/systemd/system/display-manager.service
fi
sudo systemctl daemon-reload
sudo systemctl set-default graphical.target >/dev/null 2>&1 || true

dm_file="$(cat /etc/X11/default-display-manager 2>/dev/null)"
dm_link="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)"
if [ "$dm_file" = "/usr/bin/sddm" ] && [ "$dm_link" = "$want" ]; then
  ok "SDDM akan dipakai mulai boot berikutnya (GDM tetap terpasang sebagai cadangan)."
else
  die "Gagal menjadikan SDDM default (file: $dm_file, link: $dm_link)."
fi

# ---------- 7. uji tema tanpa membuka jendela ----------
GREETER="$(command -v sddm-greeter-qt6 || command -v sddm-greeter || true)"
if [ -n "$GREETER" ]; then
  out="$(QT_QPA_PLATFORM=offscreen timeout 8 "$GREETER" --test-mode --theme "$THEME_DIR" 2>&1 || true)"
  bad="$(printf '%s\n' "$out" | grep -iE 'is not installed|module .* not found|Cannot assign|ReferenceError|TypeError|failed to load|Type .* unavailable' | head -n 8)"
  if [ -n "$bad" ]; then
    err "Tema SDDM melaporkan masalah:"
    printf '%s\n' "$bad" >&2
    note "Kalau tema gagal dimuat, SDDM memakai tampilan bawaannya (login tetap bisa)."
  else
    ok "Tema SDDM lolos uji muat (semua modul QML ditemukan)."
  fi
  echo
  read -r -p "Lihat preview layar login sekarang? Tutup dengan Alt+F4. [y/N]: " pv || pv=""
  case "$pv" in
  [yY]*) QT_QPA_PLATFORM=xcb "$GREETER" --test-mode --theme "$THEME_DIR" >/dev/null 2>&1 || true ;;
  esac
fi

echo
ok "Selesai. Reboot untuk melihat layar login SDDM bertema Hyprland."
note "Kembali ke GDM kapan saja: sudo dpkg-reconfigure gdm3   (pilih gdm3), lalu reboot."
