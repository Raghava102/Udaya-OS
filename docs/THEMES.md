# Udaya themes

One command (or **Meta+Ctrl+Shift+Space**) changes the whole look: wallpaper,
dock, window colours, accent, icons and the terminal.

```
udaya-theme list              # every theme, grouped
udaya-theme set tokyo-night
udaya-theme next              # Meta+Ctrl+Shift+Space
udaya-theme bg next           # next wallpaper of this theme: Meta+Ctrl+Space
udaya-wallpapers more         # download the other 6 wallpapers of your theme
udaya-wallpapers all          # ...for every theme
```

Every theme has **12 wallpapers**: 6 ship in the ISO, 6 more download with
`udaya-wallpapers`.

## Omarchy themes

Same colours as Omarchy: Tokyo Night, Catppuccin, Catppuccin Latte, Ethereal,
Everforest, Flexoki Light, Gruvbox, Hackerman, Jade Horse, Kanagawa,
Last Horizon, Lumon, Lupine, Matte Black, Miasma, Nord, Osaka Jade, Retro 82,
Ristretto, Rosé Pine, Solitude, Starship, Vantablack, White.

## Indian moods

Deccan (saffron and stone), Backwaters (monsoon green), Himalaya (icy blue),
Coast (beach sunset), Diya (lamp-lit gold), Metro (city nights), Gulabi (pink city)
and Dunes (desert gold): Udaya's own palettes, each with wallpapers graded into its colours.

## Field themes

A field theme changes the look **and** fills the dock with the apps that field needs.
Apps that aren't installed are left out; install them from Udaya Welcome → App packs.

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

## How the wallpapers are made

The pictures come from [omarchy-wallpapers](https://github.com/emkcloud/omarchy-wallpapers)
by Massimo Della Rovere (MIT): AI-generated full-colour masters (countries,
machines, cosy shelters), themed by colour, in the style of Omarchy's own.

- For Tokyo Night, Nord, Gruvbox, Catppuccin, Matte Black, Osaka Jade and
  Solitude we use emkcloud's themed images as they are.
- Every other theme's wallpapers are graded from the masters into that
  theme's colours by `scripts/grade-wallpaper.py` (brightness mapped through
  the theme's palette, light vignette and grain).
- `scripts/pick-wallpapers.py` chooses the 12 per theme →
  `assets/wallpapers/sources.json`; the **Build wallpapers** workflow
  downloads them (sha256-checked) and publishes them to the `wallpapers` branch,
  with a preview sheet per theme in `previews/`.

## Credits

- Omarchy theme colours: Omarchy by David Heinemeier Hansson, MIT (`LICENSES/omarchy-MIT.txt`).
- Wallpapers: emkcloud/omarchy-wallpapers, MIT (`LICENSES/emkcloud-omarchy-wallpapers-MIT.txt`).
- No theme has a wallpaper yet? It falls back to Udaya's living sky.
