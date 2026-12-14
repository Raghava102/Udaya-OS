<p align="center">
  <img src="assets/logo-256.png" width="128" alt="Udaya OS logo">
</p>

<h1 align="center">Udaya OS</h1>
<p align="center"><b>A new dawn for your computer.</b><br>
A free, fast and friendly operating system for everyone: students, families, offices and creators.</p>

<p align="center">
  <a href="../../releases/latest"><b>⬇ Download the ISO</b></a> ·
  <a href="docs/ROADMAP.md">Roadmap</a> ·
  <a href="../../issues">Report a problem</a>
</p>

![Udaya OS desktop design preview](assets/desktop-preview.png)
<p align="center"><sub>Design preview of the Udaya look. Real screenshots coming with the first release.</sub></p>

> **Status: 0.1 "First Light", early preview.** It boots, installs and runs everyday apps,
> but expect rough edges. Try it in a virtual machine first.

## Why Udaya

*Udaya* (ఉదయ / उदय) means **sunrise**. Udaya OS aims to feel like a fresh start for any PC,
including the old one in the corner that Windows made slow.

| | What you get |
|---|---|
| **Fast on low-end PCs** | Made for 2 GB RAM and older CPUs. On PCs with under 3 GB, **Lite mode** turns on by itself: a bigger compressed RAM swap (zram), no blur or animations, fewer background services. Every PC gets no background file indexer, quick boot and shutdown, and a guard that stops one runaway app from freezing the PC. |
| **Easy from the first minute** | Graphical installer in a few clicks. Wi-Fi, printers, Bluetooth and common laptop hardware work out of the box. |
| **Your language** | Telugu, Hindi and other Indian scripts display correctly everywhere. Type in them with `Ctrl + Space`. |
| **Apps you need** | Firefox, LibreOffice, VLC, plus an app store (Discover) with Debian and Flathub apps. |
| **Safe without thinking about it** | Firewall on, security updates installed automatically in the background. |
| **A look of its own** | The Udaya theme: sunrise colours in dark and light, a floating dock, Papirus icons, the Inter font and a sunrise boot splash. |
| **36 themes: 12 places, 16 colours, 8 fields, one command** | `udaya-theme set tokyo-night`: Udaya, Tokyo Night, Catppuccin, Gruvbox, Nord, Everforest, Rosé Pine, Kanagawa, Charcoal, Jade, Synthwave, Holi, Diya and more, plus field themes (Developer, Cyber, Student...) that also set your dock apps. Apps, terminal and icons follow. See [themes](docs/THEMES.md). |
| **Welcome app** | First login walks you through language, look and app packs (Student, Office, Creator, Gaming, Developer, Chat) in English, Telugu or Hindi. |
| **Rock-solid base** | Debian 13 "trixie" with the KDE Plasma 6 desktop. |

## Udaya Welcome

<p align="center"><img src="assets/screenshots/welcome-en.png" width="49%" alt="Udaya Welcome in English, live session"> <img src="assets/screenshots/welcome-te-apps.png" width="49%" alt="Udaya Welcome app packs in Telugu"></p>

### Themes

**Places**: each comes with a living wallpaper of that place (Hyderabad, Kerala, Ladakh, Goa, Varanasi, Mumbai, Jaipur, Thar, Tokyo, Kanagawa, Nord, Everforest):

<p align="center"><img src="assets/screenshots/places-sunrise.png" alt="Place themes at sunrise"></p>
<p align="center"><img src="assets/screenshots/places-night.png" alt="Place themes at night: city lights, lamps and diyas"></p>

Colour themes, each with its own living sky:

<p align="center"><img src="assets/screenshots/themes.png" alt="Udaya colour themes"></p>
<p align="center"><img src="assets/screenshots/more-themes.png" alt="More colour themes: Jade, Espresso, Synthwave, Void, Aurora, Flexoki Light, Snow, Monsoon, Holi, Diya"></p>

**Field themes**: pick your field and the dock fills with the apps you need (Developer, Cyber, Student, Designer, Gamer, Medical, Commerce, Music):

<p align="center"><img src="assets/screenshots/field-themes.png" alt="Field themes"></p>

## Try it

1. Download the `.iso` from [Releases](../../releases/latest) and check it:
   `sha256sum -c udaya-os-*.iso.sha256`
2. Write it to a USB stick with [Ventoy](https://www.ventoy.net), Rufus or Balena Etcher,
   or boot it in VMware / VirtualBox (2 GB RAM minimum, 4 GB recommended; 2 CPUs; 25 GB disk).
3. Boot from it. You land on a live desktop; double-click **Install Udaya OS** to install.

Live session user: `udaya` (no password needed).

## Build it yourself

**On GitHub (no Linux machine needed):** Actions → *Build Udaya OS ISO* → *Run workflow*.
About 30-45 minutes later the ISO is under *Artifacts*. Pushing a tag like `v0.1.0`
publishes it as a Release.

**On Debian 13:**

```bash
sudo apt install live-build
git clone https://github.com/Raghava102/udaya-os && cd udaya-os
sudo ./scripts/build-iso.sh        # -> out/udaya-os-<version>-amd64.iso
```

## How it's put together

```
iso/auto/config                      live-build options (Debian 13, amd64)
iso/config/package-lists/            what's in the image
iso/config/hooks/live/               turns Debian into Udaya (branding, speed, safety)
iso/config/includes.chroot/          files copied into the system as-is
assets/                              logo, wallpaper, previews (make-art.py), colour schemes (make-colors.py)
iso/config/includes.chroot/usr/share/plasma/look-and-feel/org.udaya.desktop/
                                     the Udaya global theme: defaults, dock layout, splash
scripts/build-iso.sh                 local / CI build
scripts/check-packages.sh            CI: every listed package exists in Debian 13
```

## Contributing

Ideas, bug reports and pull requests are welcome. Good first areas: translations,
testing on real (especially old) hardware, and the items in the [roadmap](docs/ROADMAP.md).

## License

Udaya OS's own scripts and artwork are under the [MIT License](LICENSE).
The software in the ISO keeps its own licenses (mostly GPL), as shipped by Debian.
Udaya OS is not affiliated with or endorsed by Debian or KDE.
