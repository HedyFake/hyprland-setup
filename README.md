# KooL's Hyprland untuk laptop ini

Laptop: HP, AMD A9-9425 (2 core), Radeon R5 (utama) + R7 M440, RAM 14 GB, SSD, layar 1366x768, Ubuntu 26.04 LTS.

## Cara pasang

Buka terminal biasa (Ctrl+Alt+T), colok charger, lalu jalankan:

```bash
bash ~/hyprland-setup/pasang-hyprland.sh
```

Lama prosesnya 1-3 jam, karena waybar, quickshell, wallust, dan awww dikompilasi dari source di CPU 2 core.

Jawaban penting saat installer KooL bertanya:

| Pertanyaan | Jawab |
|---|---|
| Daftar opsi (sudah dicentang dari preset) | Enter, lalu Yes |
| "Active non-SDDM login manager(s) detected" | OK (normal, SDDM dipasang di langkah 5) |
| Resolusi monitor | **1** (< 1440p) |
| 12H (AM/PM) clock? | n |
| **"Would you like to reboot now?"** | **n**, supaya langkah tuning dan SDDM tetap jalan |

Kalau terlanjur reboot, jalankan ulang perintah di atas. Langkah yang sudah selesai bisa dilewati.

## Isi folder

| File | Fungsi |
|---|---|
| `pasang-hyprland.sh` | Skrip utama: update, clone installer, install, tuning, SDDM, reboot |
| `preset-laptop.sh` | Pilihan installer: tanpa NVIDIA/ROG/AGS; Bluetooth, Thunar, zsh, dots aktif |
| `tuning-performa.sh` | Efek ringan supaya tidak patah-patah (bisa di-`--restore`) |
| `setup-sddm.sh` | Layar login SDDM bertema Hyprland (simple_sddm_2) |

Installer yang dipakai adalah [LinuxBeginnings/Ubuntu-Hyprland](https://github.com/LinuxBeginnings/Ubuntu-Hyprland) branch `26.04`. Repo JaKooLit diarsipkan sejak Maret 2026 dan README-nya menunjuk ke sini. Dots dan tampilannya sama: KooL's Hyprland.

## Yang disetel untuk Radeon R5

Tampilan KooL tetap: warna wallust, sudut membulat, border, waybar, rofi, dan terminal transparan. Yang diubah:

- Blur 3 pass menjadi 1 pass, dengan xray. Level ini sama dengan "Low" di SUPER+ALT+O.
- Bayangan dimatikan, dan jendela tidak aktif tidak lagi transparan.
- Animasi lebih singkat. Border yang terus berputar (borderangle) dimatikan.
- Kursor memakai hardware, bukan software.
- Cava di waybar tidur saat tidak ada suara.
- Env NVIDIA dari dots diganti ke AMD (`LIBVA_DRIVER_NAME=radeonsi`, `__GLX_VENDOR_LIBRARY_NAME=mesa`). Ini membuat decode video hardware dan aplikasi GLX berfungsi.

Semua perubahan ada di `~/.config/hypr/UserConfigs/`, yang tidak ditimpa saat dots di-update. File asli KooL disimpan di `~/hyprland-setup/backup-dots/original/`.

## Shortcut penting

| Tombol | Fungsi |
|---|---|
| SUPER+H | Daftar semua shortcut |
| SUPER+Enter / SUPER+D / SUPER+E | Terminal / menu aplikasi / file manager |
| SUPER+A | Overview desktop |
| SUPER+W | Ganti wallpaper (warna ikut berubah) |
| SUPER+SHIFT+E | Quick Settings, termasuk menyamakan wallpaper dan warna layar login SDDM |
| SUPER+SHIFT+G | Game Mode: semua efek mati, paling ringan |
| SUPER+ALT+O | Ganti level blur |
| SUPER+SHIFT+A | Pilih preset animasi |
| SUPER+ALT+R | Refresh waybar |

## Tips supaya tetap mulus

- YouTube: pasang ekstensi **enhanced-h264ify** di browser. Video akan memakai H.264 yang di-decode GPU, karena VP9/AV1 tidak didukung hardware Radeon R5.
- Hindari wallpaper video (mpvpaper) dan Rainbow Borders mode "low_cpu" (animasi terus-menerus).
- Untuk game, gunakan GPU kedua (R7 M440): `DRI_PRIME=1 nama-game`.

## Kalau ada masalah

- **Kursor hilang atau berkedip**: di `~/.config/hypr/UserConfigs/user_settings.lua`, ganti `no_hardware_cursors = 2` menjadi `1`.
- **Kembali ke setelan efek asli KooL**: `bash ~/hyprland-setup/tuning-performa.sh --restore`
- **Layar login bermasalah atau hitam**: tekan Ctrl+Alt+F3, login, jalankan `sudo dpkg-reconfigure gdm3` (pilih gdm3), lalu `sudo reboot`. GDM tetap terpasang sebagai cadangan.
- **Log installer**: `~/Ubuntu-Hyprland/Install-Logs/`
- **Hapus Hyprland**: `cd ~/Ubuntu-Hyprland && ./uninstall.sh --dry-run --all` (lihat dulu), lalu jalankan tanpa `--dry-run`.
