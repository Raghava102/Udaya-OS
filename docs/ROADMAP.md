# Udaya OS roadmap

The goal: someone installs Udaya OS and feels *this is the best computer I have used*.
Every release should make that more true for a normal person, not just for Linux fans.

## 0.1 "First Light": a solid, installable base
- [x] Debian 13 + KDE Plasma 6 live ISO, built by GitHub Actions
- [x] Graphical installer (Calamares) branded as Udaya OS
- [x] Logo, wallpaper, login and boot branding
- [x] Speed: zram, no file indexer, earlyoom, fast boot and shutdown
- [x] Lite mode for 2 GB PCs, switched on automatically under 3 GB RAM
- [x] Safety: firewall on, automatic security updates
- [x] Indian scripts display everywhere; fcitx5 typing (Ctrl + Space)
- [x] Flathub in Discover
- [ ] Boot-tested in VMware (2 GB and 4 GB) and on one real low-end laptop
- [ ] Screenshots in the README, first GitHub Release

## 0.2 "Sunrise": our own look
- [x] Udaya Plasma global theme: Udaya Dark/Light colours, floating dock, Papirus icons, Inter font, splash
- [ ] Udaya Light as a one-click switch, matching SDDM login theme, custom Plasma style
- [x] Udaya Welcome app: language (English/Telugu/Hindi), dark/light, app packs from Flathub, safety, tips; Install button in the live session
- [ ] Telugu and Hindi first-boot experience fully translated
- [ ] One-click snapshots before updates (Timeshift / Btrfs) and "undo last update"

## Themes
- [x] 10 themes with their own living skies; `udaya-theme` switches shell, KDE colours, accent, icons, Konsole
- [ ] Theme picker in the launcher and in Udaya Welcome, with live preview

## 0.3 "Morning": apps from everywhere
- [ ] Android apps (Waydroid) with one click from the Welcome app
- [ ] Windows `.exe` support through Bottles, set up with one click
- [ ] Optional packs: Student, Office, Creator, Developer, Gaming, Cyber / SOC

## Later: Raspberry Pi
- [ ] arm64 SD-card image for Raspberry Pi 4 and 5 (separate build, not the ISO)
- [ ] Lite mode tuned for 2 GB Pi boards

## 1.0 "Udaya": ready for everyone
- [ ] Measured: idle RAM under 1 GB (under 800 MB in Lite mode), boot under 20 s on an i3 with SSD
- [ ] Udaya website with download, docs and screenshots
- [ ] Update channel and release notes for every version
- [ ] Tested on 20+ real machines from the community

## Editions

Like Garuda, Udaya will come in more than one flavour, all sharing the same
Udaya shell (Quickshell), themes, Welcome app and installer:

- **Udaya** (main): KWin with floating windows and the Udaya shell. For everyone.
- **Udaya Tile** (planned): Hyprland tiling, keyboard-first, Omarchy-style keys and
  theme switching. For developers and people who live on the keyboard.

## RAM targets

- 2 GB minimum (Lite mode turns on by itself), 4 GB recommended.
- Goal: idle under 1 GB on the Udaya desktop, under 800 MB in Lite mode.
