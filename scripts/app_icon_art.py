"""Udaya's own app icons: a glossy rounded tile with a solid little object on it
(a folder, a bag, a page and pencil, photos, a book, a box, keys, a chart, a gear).
Only gradients, shapes and opacity, because Qt's SVG renderer (Tiny 1.2) has no filters or masks.
Used by make-app-icons.py: ART[app_id] -> (background top colour, bottom colour, object SVG).
"""

TILE = '''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <defs>
    <linearGradient id="bg" x1="0.1" y1="0" x2="0.9" y2="1"><stop offset="0" stop-color="{c1}" stop-opacity="0.62"/><stop offset="1" stop-color="{c2}" stop-opacity="0.82"/></linearGradient>
    <linearGradient id="gloss" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0.42"/><stop offset="0.55" stop-color="#ffffff" stop-opacity="0.06"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></linearGradient>
    <linearGradient id="rim" x1="0" y1="0" x2="0.3" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0.95"/><stop offset="0.45" stop-color="#ffffff" stop-opacity="0.25"/><stop offset="1" stop-color="#ffffff" stop-opacity="0.55"/></linearGradient>
    <linearGradient id="frost" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0.98"/><stop offset="1" stop-color="#ffffff" stop-opacity="0.72"/></linearGradient>
    <linearGradient id="frost2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0.55"/><stop offset="1" stop-color="#ffffff" stop-opacity="0.28"/></linearGradient>
{defs}
  </defs>
  <rect x="7" y="9" width="114" height="114" rx="30" fill="#000000" opacity="0.14"/>
  <rect x="7" y="7" width="114" height="114" rx="30" fill="url(#bg)"/>
  <rect x="7" y="7" width="114" height="64" rx="30" fill="url(#gloss)"/>
{art}
  <rect x="7.75" y="7.75" width="112.5" height="112.5" rx="29.25" fill="none" stroke="url(#rim)" stroke-width="1.5"/>
</svg>
'''

# a frosted glass object: white body, soft tint shadow, bright top edge
def lg(name, c1, c2, x2="0", y2="1", o1=1, o2=1):
    return (f'    <linearGradient id="{name}" x1="0" y1="0" x2="{x2}" y2="{y2}">'
            f'<stop offset="0" stop-color="{c1}" stop-opacity="{o1}"/><stop offset="1" stop-color="{c2}" stop-opacity="{o2}"/></linearGradient>')


ART = {
    # frosted folder, the paper inside tinted blue
    "files": ("#5aa0ff", "#2d5fe0", lg("tint", "#9cc7ff", "#4f86f0"), """
  <path d="M28 36 h22 a6 6 0 0 1 5 2.6 l4 5.4 h41 a8 8 0 0 1 8 8 v44 a8 8 0 0 1 -8 8 H28 a8 8 0 0 1 -8 -8 V44 a8 8 0 0 1 8 -8 z" fill="url(#frost2)"/>
  <rect x="30" y="48" width="68" height="30" rx="5" fill="url(#tint)"/>
  <rect x="20" y="60" width="88" height="46" rx="9" fill="#0a2a70" opacity="0.18"/>
  <path d="M26 57 h76 a6 6 0 0 1 6 6 v33 a8 8 0 0 1 -8 8 H28 a8 8 0 0 1 -8 -8 V63 a6 6 0 0 1 6 -6 z" fill="url(#frost)"/>
  <rect x="26" y="58.5" width="76" height="2" rx="1" fill="#ffffff"/>
  <rect x="53" y="76" width="22" height="5" rx="2.5" fill="#3d74e8" opacity="0.55"/>"""),

    # frosted bag with a warm sparkle
    "store": ("#4fd0ff", "#2163e6", lg("star", "#ffc24d", "#ff6a3d", "1", "1"), """
  <path d="M48 50 v-8 a16 16 0 0 1 32 0 v8" fill="none" stroke="#ffffff" stroke-opacity="0.9" stroke-width="6" stroke-linecap="round"/>
  <rect x="31" y="51" width="66" height="56" rx="14" fill="#0a2f80" opacity="0.2"/>
  <rect x="31" y="46" width="66" height="58" rx="14" fill="url(#frost)"/>
  <rect x="38" y="47.5" width="52" height="2" rx="1" fill="#ffffff"/>
  <circle cx="48" cy="57" r="3" fill="#2b6de6" opacity="0.75"/>
  <circle cx="80" cy="57" r="3" fill="#2b6de6" opacity="0.75"/>
  <path d="M64 64 C65.6 73 67 74.4 76 76 C67 77.6 65.6 79 64 88 C62.4 79 61 77.6 52 76 C61 74.4 62.4 73 64 64 Z" fill="url(#star)"/>"""),

    # a frosted page, green lines, orange pencil
    "text": ("#45e3a0", "#139a62", lg("pen", "#ffd25a", "#ff9a1f", "1", "0"), """
  <rect x="33" y="27" width="58" height="80" rx="10" fill="#05532f" opacity="0.18"/>
  <path d="M41 22 h33 l16 16 v58 a8 8 0 0 1 -8 8 H41 a9 9 0 0 1 -9 -9 V31 a9 9 0 0 1 9 -9 z" fill="url(#frost)"/>
  <path d="M74 22 v10 a6 6 0 0 0 6 6 h10 z" fill="#ffffff" opacity="0.6"/>
  <rect x="42" y="48" width="38" height="4.5" rx="2.25" fill="#1fae70" opacity="0.55"/>
  <rect x="42" y="58" width="38" height="4.5" rx="2.25" fill="#1fae70" opacity="0.55"/>
  <rect x="42" y="68" width="30" height="4.5" rx="2.25" fill="#1fae70" opacity="0.55"/>
  <rect x="42" y="78" width="20" height="4.5" rx="2.25" fill="#1fae70" opacity="0.55"/>
  <g transform="rotate(-45 84 84)">
    <rect x="70" y="78" width="30" height="11" rx="2" fill="url(#pen)"/>
    <rect x="70" y="78" width="30" height="3" rx="1.5" fill="#ffffff" opacity="0.5"/>
    <rect x="100" y="78" width="7" height="11" rx="2.5" fill="#ff86aa"/>
    <path d="M70 78 v11 l-11 -5.5 z" fill="#ffe3b5"/>
    <path d="M62.5 82.2 v2.6 l-3.5 -1.3 z" fill="#3a3a44"/>
  </g>"""),

    # two frosted photo cards, a sunny scene
    "photos": ("#ffc35a", "#ff5a3c", "\n".join([lg("sky", "#7cc8ff", "#d2f0ff"), lg("hill", "#4cc883", "#22834d"),
                                               lg("hill2", "#8fe0a8", "#3aa968")]), """
  <g transform="rotate(-11 64 66)"><rect x="28" y="34" width="70" height="58" rx="10" fill="url(#frost2)"/></g>
  <g transform="rotate(7 64 66)">
    <rect x="31" y="39" width="70" height="58" rx="10" fill="#7a2a10" opacity="0.18"/>
    <rect x="29" y="35" width="70" height="58" rx="10" fill="url(#frost)"/>
    <rect x="35" y="41" width="58" height="40" rx="6" fill="url(#sky)"/>
    <circle cx="79" cy="52" r="6.5" fill="#ffd23f"/>
    <path d="M35 81 L35 72 L48 60 L58 69 L64 64 L76 74 L93 66 L93 81 Z" fill="url(#hill2)"/>
    <path d="M35 81 L35 76 L52 66 L66 76 L80 70 L93 77 L93 81 Z" fill="url(#hill)"/>
  </g>"""),

    # an open frosted book with a ribbon
    "reader": ("#ff8fa6", "#d62a57", lg("pl", "#ffffff", "#ffffff", "1", "0", 0.96, 0.78), """
  <path d="M22 44 C38 40 52 42 64 49 C76 42 90 40 106 44 V100 C90 96 76 98 64 104 C52 98 38 96 22 100 Z" fill="#8f1636" opacity="0.3"/>
  <path d="M26 36 C40 32 54 35 64 42 V98 C54 91 40 89 26 92 Z" fill="url(#frost)"/>
  <path d="M102 36 C88 32 74 35 64 42 V98 C74 91 88 89 102 92 Z" fill="url(#pl)"/>
  <path d="M34 50 C42 48 50 49 56 52 M34 60 C42 58 50 59 56 62 M34 70 C42 68 50 69 56 72 M72 52 C78 49 86 48 94 50 M72 62 C78 59 86 58 94 60" fill="none" stroke="#e0476e" stroke-opacity="0.4" stroke-width="3" stroke-linecap="round"/>
  <path d="M80 33 h10 v31 l-5 -5 l-5 5 z" fill="#ffc53d"/>"""),

    # a frosted box with an amber band
    "archive": ("#ffc06a", "#c26a1c", lg("band", "#ffcf7a", "#e8922e"), """
  <rect x="27" y="56" width="74" height="50" rx="8" fill="#5c3410" opacity="0.2"/>
  <rect x="28" y="50" width="72" height="52" rx="8" fill="url(#frost)"/>
  <rect x="23" y="37" width="82" height="18" rx="7" fill="url(#frost)"/>
  <rect x="26" y="38.5" width="76" height="2" rx="1" fill="#ffffff"/>
  <rect x="58" y="37" width="12" height="65" fill="url(#band)" opacity="0.85"/>
  <rect x="38" y="70" width="16" height="12" rx="3" fill="#e8922e" opacity="0.45"/>"""),

    # glass keys on a smoky tile
    "calculator": ("#6c7487", "#1c1f27", "\n".join([lg("op", "#ffb94a", "#ff7a1a")]), """
  <rect x="24" y="22" width="80" height="26" rx="9" fill="url(#frost2)"/>
  <rect x="64" y="31" width="8" height="9" rx="2" fill="#ffffff"/><rect x="75" y="31" width="8" height="9" rx="2" fill="#ffffff"/>
  <rect x="86" y="31" width="8" height="9" rx="2" fill="#ffffff"/>
  <circle cx="35" cy="64" r="8.5" fill="url(#frost)"/><circle cx="54" cy="64" r="8.5" fill="url(#frost)"/>
  <circle cx="73" cy="64" r="8.5" fill="url(#frost)"/><circle cx="93" cy="64" r="8.5" fill="url(#op)"/>
  <circle cx="35" cy="84" r="8.5" fill="url(#frost2)"/><circle cx="54" cy="84" r="8.5" fill="url(#frost2)"/>
  <circle cx="73" cy="84" r="8.5" fill="url(#frost2)"/><circle cx="93" cy="84" r="8.5" fill="url(#op)"/>
  <rect x="26.5" y="95.5" width="36" height="17" rx="8.5" fill="url(#frost2)"/>
  <circle cx="73" cy="104" r="8.5" fill="url(#frost2)"/><circle cx="93" cy="104" r="8.5" fill="url(#op)"/>
  <rect x="88" y="62.8" width="10" height="2.4" rx="1.2" fill="#ffffff"/>
  <rect x="88" y="82.8" width="10" height="2.4" rx="1.2" fill="#ffffff"/><rect x="91.8" y="79" width="2.4" height="10" rx="1.2" fill="#ffffff"/>
  <rect x="88" y="101" width="10" height="2.2" rx="1.1" fill="#ffffff"/><rect x="88" y="105" width="10" height="2.2" rx="1.1" fill="#ffffff"/>"""),

    # a frosted screen with a live chart
    "monitor": ("#3be6cf", "#0a8a82", lg("area", "#18bfae", "#18bfae", "0", "1", 0.4, 0.02), """
  <rect x="24" y="33" width="80" height="60" rx="12" fill="#03443f" opacity="0.2"/>
  <rect x="24" y="28" width="80" height="60" rx="12" fill="url(#frost)"/>
  <rect x="30" y="29.5" width="68" height="2" rx="1" fill="#ffffff"/>
  <path d="M33 70 L45 62 L55 67 L65 47 L75 57 L85 41 L95 50 L95 80 L33 80 Z" fill="url(#area)"/>
  <path d="M33 70 L45 62 L55 67 L65 47 L75 57 L85 41 L95 50" fill="none" stroke="#0fa595" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="85" cy="41" r="4" fill="#ffffff" stroke="#0fa595" stroke-width="3"/>
  <rect x="57" y="88" width="14" height="9" fill="url(#frost2)"/>
  <rect x="44" y="97" width="40" height="7" rx="3.5" fill="url(#frost)"/>"""),

    # a frosted gear
    "settings": ("#b9c3d6", "#55607a", lg("hole", "#5a6580", "#8892a8"), """
  <g transform="translate(0 3)" opacity="0.18"><circle cx="64" cy="64" r="31" fill="#1d2230"/></g>
  <g fill="url(#frost)">
    <rect x="57" y="22" width="14" height="18" rx="4"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(45 64 64)"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(90 64 64)"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(135 64 64)"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(180 64 64)"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(225 64 64)"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(270 64 64)"/>
    <rect x="57" y="22" width="14" height="18" rx="4" transform="rotate(315 64 64)"/>
    <circle cx="64" cy="64" r="31"/>
  </g>
  <circle cx="64" cy="64" r="20" fill="none" stroke="#6c7793" stroke-opacity="0.35" stroke-width="3"/>
  <circle cx="64" cy="64" r="11" fill="url(#hole)"/>
  <path d="M40 52 A28 28 0 0 1 76 37" fill="none" stroke="#ffffff" stroke-width="2.5" stroke-linecap="round"/>"""),
}


def svg(aid):
    c1, c2, defs, art = ART[aid]
    return TILE.format(c1=c1, c2=c2, defs=defs, art=art)
