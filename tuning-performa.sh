#!/usr/bin/env bash
# ==================================================================
#  tuning-performa.sh: setelan KooL's Hyprland Dots supaya mulus di
#  laptop AMD A9-9425 + Radeon R5 (Stoney), layar 1366x768.
#
#  Tampilan KooL tetap (warna wallust, sudut membulat, border, dim,
#  waybar, rofi, terminal transparan dengan blur tipis). Yang diubah
#  hanya efek yang paling membebani GPU lemah:
#    1. Blur 3 pass -> 1 pass (sama dengan level "Low" di SUPER+ALT+O),
#       xray aktif, tanpa blur popup/special workspace.
#    2. Bayangan jendela dimatikan.
#    3. Jendela tidak aktif tidak lagi transparan (0.95 -> 1.0).
#    4. Animasi dipersingkat; "borderangle" yang berputar terus (memaksa
#       layar digambar ulang tiap frame) dimatikan.
#    5. Kursor hardware dipakai lagi (bawaan dots: kursor software).
#    6. Visualizer cava di waybar tidur saat tidak ada suara.
#    7. Variabel NVIDIA yang aktif di lua/env.lua (LIBVA_DRIVER_NAME=nvidia,
#       __GLX_VENDOR_LIBRARY_NAME=nvidia) diganti nilai AMD/Mesa, supaya
#       decode video hardware (VA-API radeonsi) dan aplikasi GLX berfungsi.
#
#  Aman dijalankan berulang kali. Tidak butuh sudo.
#  Kembalikan ke setelan asli KooL: bash tuning-performa.sh --restore
# ==================================================================
set -euo pipefail

HYPR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
UC="$HYPR_DIR/UserConfigs"
CAVA_SCRIPT="$HYPR_DIR/scripts/WaybarCava.sh"
SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="$SETUP_DIR/backup-dots"
ORIGINAL="$BACKUP_ROOT/original"
MARK_BEGIN="-- >>> tuning-performa (laptop AMD A9-9425) >>>"
MARK_END="-- <<< tuning-performa (laptop AMD A9-9425) <<<"
FILES=(user_decorations.lua user_animations.lua user_settings.lua user_env.lua)

ok()   { printf '\e[32m[OK]\e[0m %s\n' "$*"; }
note() { printf '\e[33m[NOTE]\e[0m %s\n' "$*"; }
err()  { printf '\e[31m[ERROR]\e[0m %s\n' "$*" >&2; }

if [ "$(id -u)" -eq 0 ]; then
  err "Jalankan sebagai user biasa, bukan dengan sudo/root."
  exit 1
fi
if [ ! -f "$HYPR_DIR/hyprland.lua" ] || [ ! -d "$UC" ]; then
  err "KooL dots belum terpasang ($HYPR_DIR/hyprland.lua tidak ditemukan)."
  err "Jalankan installer dulu: bash $SETUP_DIR/pasang-hyprland.sh"
  exit 1
fi

reload_hyprland() {
  if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 && ok "Hyprland di-reload, setelan langsung aktif."
    note "Agar cava ikut berubah, segarkan waybar: SUPER+ALT+R"
  else
    note "Setelan akan aktif saat kamu login ke Hyprland."
  fi
}

# --restore: kembalikan file asli KooL yang dicadangkan saat tuning pertama kali.
if [ "${1:-}" = "--restore" ]; then
  if [ ! -d "$ORIGINAL" ]; then
    err "Cadangan asli tidak ditemukan di $ORIGINAL"
    exit 1
  fi
  for f in "${FILES[@]}"; do
    [ -f "$ORIGINAL/$f" ] && cp -a "$ORIGINAL/$f" "$UC/$f" && ok "Dipulihkan: UserConfigs/$f"
  done
  [ -f "$ORIGINAL/WaybarCava.sh" ] && cp -a "$ORIGINAL/WaybarCava.sh" "$CAVA_SCRIPT" && ok "Dipulihkan: scripts/WaybarCava.sh"
  reload_hyprland
  exit 0
fi

# ---------- cadangan ----------
mkdir -p "$BACKUP_ROOT"
RUN_BACKUP="$(mktemp -d "$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)-XXXX")"
first_run=0
if [ ! -d "$ORIGINAL" ]; then
  mkdir -p "$ORIGINAL"
  first_run=1
fi
for f in "${FILES[@]}"; do
  if [ -f "$UC/$f" ]; then
    cp -a "$UC/$f" "$RUN_BACKUP/"
    [ "$first_run" -eq 1 ] && cp -a "$UC/$f" "$ORIGINAL/"
  fi
done
if [ -f "$CAVA_SCRIPT" ]; then
  cp -a "$CAVA_SCRIPT" "$RUN_BACKUP/"
  [ "$first_run" -eq 1 ] && cp -a "$CAVA_SCRIPT" "$ORIGINAL/"
fi
ok "Cadangan disimpan di $RUN_BACKUP"

# ---------- 1-3. dekorasi ----------
cat >"$UC/user_decorations.lua" <<'EOF'
-- ==================================================
--  user_decorations.lua: versi ringan (dibuat oleh ~/hyprland-setup/tuning-performa.sh)
--  Laptop AMD A9-9425 + Radeon R5 (Stoney), layar 1366x768.
--  Struktur sama dengan file asli KooL, hanya nilainya yang diubah:
--    blur 3 pass -> 1 pass (level "Low"), xray aktif, tanpa blur popup/special
--    bayangan dimatikan, jendela tidak aktif tidak transparan (0.95 -> 1.0)
--  Ubah level blur sementara: SUPER+ALT+O. Matikan semua efek (Game Mode): SUPER+SHIFT+G.
--  File asli KooL: ~/hyprland-setup/backup-dots/original/user_decorations.lua
-- ==================================================
-- Dynamically loads Wallust generated colors from wallust-hyprland.conf.

local home = os.getenv("HOME") or ""
local helper_path = home .. "/.config/hypr/lua/user_decorations_helper.lua"
local ok, helper = pcall(dofile, helper_path)
local wallust = (ok and helper and helper.load_wallust_colors)
  and helper.load_wallust_colors(home .. "/.config/hypr/wallust/wallust-hyprland.conf")
  or {}

local active_col = wallust.color12 or "rgba(8db4ffff)"
local inactive_col = wallust.color10 or "rgba(5f6578ff)"

hl.config({
  general = {
    border_size = 1,
    gaps_in = 4,
    gaps_out = 6,
    col = {
      active_border = active_col,
      inactive_border = inactive_col,
    },
  },
})

hl.config({
  decoration = {
    rounding = 10,
    active_opacity = 1.0,
    inactive_opacity = 1.0,
    fullscreen_opacity = 1.0,
    dim_inactive = true,
    dim_strength = 0.1,
    dim_special = 0.8,
    shadow = {
      enabled = false,
      range = 2,
      render_power = 1,
      color = active_col,
      color_inactive = inactive_col,
    },
    blur = {
      enabled = true,
      size = 3,
      passes = 1,
      new_optimizations = true,
      xray = true,
      ignore_opacity = true,
      special = false,
      popups = false,
    },
  },
})

hl.config({
  group = {
    col = {
      border_active = wallust.color15 or active_col,
    },
    groupbar = {
      col = {
        active = wallust.color0 or "rgba(0f111aff)",
      },
    },
  },
})
EOF
ok "Dekorasi ringan ditulis ke UserConfigs/user_decorations.lua"

# ---------- 4. animasi ----------
cat >"$UC/user_animations.lua" <<'EOF'
-- ==================================================
--  user_animations.lua: animasi ringan (dibuat oleh ~/hyprland-setup/tuning-performa.sh)
--  Kurva animasi sama dengan bawaan KooL, durasinya dipersingkat supaya tetap mulus
--  di Radeon R5. "borderangle" (border berputar terus-menerus) dimatikan karena
--  memaksa layar digambar ulang setiap frame walau tidak ada yang bergerak.
--  Pilih preset lain kapan saja: SUPER+SHIFT+A (menimpa file ini).
--  File asli KooL: ~/hyprland-setup/backup-dots/original/user_animations.lua
-- ==================================================

hl.config({
  animations = {
    enabled = true,
  },
})

hl.curve("wind", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("winIn", { type = "bezier", points = { { 0.1, 1.1 }, { 0.1, 1.1 } } })
hl.curve("winOut", { type = "bezier", points = { { 0.3, -0.3 }, { 0, 1 } } })
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })
hl.curve("overshot", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("smoothOut", { type = "bezier", points = { { 0.5, 0 }, { 0.99, 0.99 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 3.5, bezier = "wind", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "winIn", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "smoothOut", style = "slide" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "wind", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 2, bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = false, speed = 1, bezier = "liner" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.5, bezier = "smoothOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "overshot" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 3, bezier = "winIn", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 3, bezier = "winOut", style = "slide" })
EOF
ok "Animasi ringan ditulis ke UserConfigs/user_animations.lua"

# ---------- 5. kursor hardware ----------
SETTINGS="$UC/user_settings.lua"
touch "$SETTINGS"
if grep -qF -e "$MARK_BEGIN" "$SETTINGS"; then
  note "Blok tuning di user_settings.lua sudah ada, dilewati."
else
  cat >>"$SETTINGS" <<EOF

$MARK_BEGIN
-- Kursor hardware. Bawaan dots = 1 (kursor software), yang membuat layar
-- digambar ulang setiap kali mouse bergerak: terasa berat di GPU lemah.
-- Radeon R5 (amdgpu) mendukung kursor hardware. 2 = otomatis (bawaan Hyprland).
-- Kalau kursor hilang atau berkedip, ganti 2 menjadi 1 lalu simpan.
hl.config({
  cursor = {
    no_hardware_cursors = 2,
  },
})
$MARK_END
EOF
  ok "Kursor hardware diaktifkan (UserConfigs/user_settings.lua)"
fi

# ---------- 7. env AMD/Mesa (menimpa nilai NVIDIA dari lua/env.lua) ----------
# user_env.lua dimuat setelah configs/system_env.lua (yang memuat lua/env.lua),
# jadi nilai di sini yang berlaku, dan file ini tidak ditimpa saat dots di-update.
ENVF="$UC/user_env.lua"
touch "$ENVF"
if grep -qF -e "$MARK_BEGIN" "$ENVF"; then
  note "Blok env AMD di user_env.lua sudah ada, dilewati."
elif lspci 2>/dev/null | grep -qi nvidia; then
  note "GPU NVIDIA terdeteksi; env NVIDIA dari dots dibiarkan."
else
  cat >>"$ENVF" <<EOF

$MARK_BEGIN
-- lua/env.lua bawaan dots mengaktifkan variabel NVIDIA untuk semua GPU.
-- Laptop ini AMD (Radeon R5 + R7 M440), jadi pakai driver Mesa:
--   VA-API radeonsi = decode video H.264/HEVC lewat GPU (YouTube/film ringan)
--   GLX mesa        = aplikasi X11/XWayland yang memakai OpenGL tetap jalan
hl.env("LIBVA_DRIVER_NAME", "radeonsi")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")
$MARK_END
EOF
  ok "Env video/GL diarahkan ke driver AMD (UserConfigs/user_env.lua)"
fi

# ---------- 6. cava tidur saat hening ----------
if [ -f "$CAVA_SCRIPT" ]; then
  if grep -q "sleep_timer" "$CAVA_SCRIPT"; then
    note "WaybarCava.sh sudah punya sleep_timer, dilewati."
  elif grep -q '^\[general\]$' "$CAVA_SCRIPT"; then
    sed -i '0,/^\[general\]$/s//[general]\nsleep_timer = 3/' "$CAVA_SCRIPT"
    ok "Cava di waybar sekarang tidur setelah 3 detik tanpa suara"
  else
    note "Format WaybarCava.sh berbeda dari perkiraan, cava tidak diubah."
  fi
fi

reload_hyprland
echo
ok "Tuning selesai. Kembalikan ke setelan asli KooL: bash $SETUP_DIR/tuning-performa.sh --restore"
