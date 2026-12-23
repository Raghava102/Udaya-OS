# Udaya app icons (Pro line)

The icon sources in `iso/config/includes.chroot/usr/share/udaya/icon-src/<look>/` are made here:

- `gen7.py OUTDIR` draws the 23 app icons for every look: `default`, `dark`, `clear`,
  `tinted-<blue|purple|pink|orange|green|graphite>`. It needs `gen2.py` (the squircle shape)
  and `glyphs.json` (letter outlines).
- `udaya-logo.svg` in each look is the Udaya logo tile: brand colours in `default` and `dark`,
  white glass in `clear`, the tint colour in `tinted-*`.

While building the ISO, `/usr/lib/udaya/build-icon-themes` renders them to PNG and makes the
`Udaya` and `Udaya-Light` icon themes (they fall back to Papirus for every other icon).
`udaya-icon-style` switches the look for one user.
