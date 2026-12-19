# shellcheck shell=bash
# shellcheck disable=SC2034
# ==================================================================
#  Preset KooL Ubuntu-Hyprland (branch 26.04) untuk laptop ini:
#  HP, AMD A9-9425 (2 core), Radeon R5 (Stoney) + R7 M440, RAM 14 GB,
#  layar 1366x768, Ubuntu 26.04 LTS.
#  Dipakai oleh pasang-hyprland.sh lewat: ./install.sh --preset <file ini>
#  Nilai Y/N di sini hanya mengisi centang awal; menu tetap bisa diubah.
# ==================================================================

# Tidak ada GPU NVIDIA di laptop ini (AMD + AMD, driver amdgpu sudah aktif).
nvidia="N"

# Tema GTK + ikon + kursor Bibata (dibutuhkan untuk mode gelap/terang KooL).
gtk_themes="Y"

# Laptop ini punya Bluetooth (hci0).
bluetooth="Y"

# File manager Thunar, dijadikan default.
thunar="Y"
thunar_choice="Y"

# Perlu untuk modul keyboard-state di waybar.
input_group="Y"

# AGS v1 tidak dipasang: di 26.04 overview desktop (SUPER+A) sudah memakai
# Quickshell yang wajib terpasang. AGS hanya menambah beban CPU/RAM.
ags="N"

# SDDM sengaja "N" di sini: installer menyembunyikan opsi ini selama GDM aktif,
# dan sddm.sh bawaan mematikan GDM seketika (sesi GNOME ikut tertutup).
# SDDM + tema dipasang dengan aman oleh setup-sddm.sh setelah installer selesai.
sddm="N"
sddm_theme="N"

# Bagian dari tampilan KooL di terminal: zsh + oh-my-zsh + pokemon/fastfetch.
# "pokemon" harus ditulis langsung: install.sh sudah mengisi pokemon="OFF"
# sebelum preset dibaca, jadi pokemon_choice saja tidak pernah terpakai.
zsh="Y"
pokemon="Y"
pokemon_choice="Y"

# Bukan laptop Asus ROG.
rog="N"

# Dotfiles KooL's Hyprland (inti tampilannya).
dots="Y"
