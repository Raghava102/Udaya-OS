# Udaya themes

Switch the whole look in one go:

```
udaya-theme list
udaya-theme set tokyo-night
udaya-theme next
```

A theme changes the living wallpaper (each theme has its own sky through the
day), the dock, KDE window colours and accent, icons (dark or light) and the
Konsole terminal colours. The shell switches live, without logging out.

| id | Name | Sky mood |
|---|---|---|
| `udaya` | Udaya (default) | Indigo night, rose dawn, warm sunset |
| `tokyo-night` | Tokyo Night | Neon blue city sky |
| `catppuccin-mocha` | Catppuccin Mocha | Soft pastel mauve and peach |
| `catppuccin-latte` | Catppuccin Latte (light) | Bright, saturated pastel |
| `gruvbox` | Gruvbox | Warm earthy orange and brown |
| `nord` | Nord | Cool arctic blue |
| `everforest` | Everforest | Green forest hills |
| `rose-pine` | Rosé Pine | Dusty rose and iris |
| `kanagawa` | Kanagawa | Ink blue with a wave of orange |
| `charcoal` | Charcoal | Matte grey with an amber sun |

## Making a theme

Add a palette (and optionally a mood) to `scripts/make-themes.py`, then run
`python3 scripts/make-themes.py`. It writes `shell/themes/<id>.json`, the KDE
`.colors` file and the Konsole `.colorscheme`.

## Credits

Colour palettes come from these MIT-licensed projects; Udaya's skies, hills and
KDE/Konsole schemes are derived from them:
[Tokyo Night](https://github.com/enkia/tokyo-night-vscode-theme),
[Catppuccin](https://github.com/catppuccin/catppuccin),
[Gruvbox](https://github.com/morhetz/gruvbox),
[Nord](https://github.com/nordtheme/nord),
[Everforest](https://github.com/sainnhe/everforest),
[Rosé Pine](https://github.com/rose-pine/rose-pine-theme),
[Kanagawa](https://github.com/rebelot/kanagawa.nvim).

## More colour themes

Jade, Espresso, Synthwave, Void, Aurora, Flexoki Light, Snow, Monsoon, Holi and Diya.
Holi and Diya are Udaya's own, inspired by Indian festivals. Flexoki Light uses the
Flexoki palette by Steph Ango (MIT).

## Field themes

A field theme changes the look **and** puts the apps that field needs in the dock.
Apps that aren't installed are simply left out; install them from Udaya Welcome → App packs.

| Theme | Dock apps | Terminal font |
|---|---|---|
| 💻 Developer | Terminal, VS Code, Firefox, Kate, Files, Settings | JetBrains Mono |
| 🛡️ Cyber | Terminal, Wireshark, System Monitor, Firefox, Kate, Files | JetBrains Mono |
| 📚 Student | Okular, Writer, GeoGebra, Anki, Firefox, Calculator | – |
| 🎨 Designer | Krita, GIMP, Inkscape, Gwenview, Firefox, Files | – |
| 🎮 Gamer | Steam, Lutris, Heroic, Discord, OBS Studio, Firefox | – |
| 🩺 Medical | Okular, Writer, Firefox, Thunderbird, Calculator, Files | – |
| 📈 Commerce | Calc, Writer, GnuCash, Thunderbird, Calculator, Firefox | – |
| 🎵 Music | Audacity, LMMS, VLC, Music, Firefox, Files | – |

```
udaya-theme list          # colour themes and field themes
udaya-theme set student
```

## Places

Like Omarchy's Tokyo Night or Kanagawa, a place theme is more than colours:
it brings its own living wallpaper of that place. The scene follows the real
time of day: sunrise, day, sunset, and at night the windows, street lamps and
diyas switch on. Water reflects the sun and moon.

| Theme | Scene |
|---|---|
| Hyderabad | Charminar, the old city, Golconda fort on the rocks, lamps along Hussain Sagar |
| Kerala Backwaters | coconut palms, a houseboat on the backwaters, Western Ghats |
| Ladakh | snow peaks, turquoise Pangong lake, prayer flags and a chorten |
| Goa | beach, palms, a fishing boat and a beach shack |
| Varanasi | ghats and temple spires on the river, boats and floating diyas at night |
| Mumbai | Marine Drive curve: the Queen's Necklace lights up at night |
| Jaipur | the pink city: a Hawa Mahal–style facade and Nahargarh's walls |
| Thar Desert | dunes, a camel caravan, a khejri tree and a campfire |
| Tokyo Night | Tokyo skyline, Tokyo Tower and Skytree, neon windows |
| Kanagawa | Mount Fuji and a great wave, after Hokusai |
| Nord | a fjord with snowy peaks and cabins |
| Everforest | layers of pine forest, fireflies at night |

Scenes are drawn in code (`scripts/scenes.py`), so they are small, sharp on
any screen and cost almost nothing on 2 GB machines.
