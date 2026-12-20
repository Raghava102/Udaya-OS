#!/usr/bin/env python3
"""Pick wallpapers for every Udaya theme from emkcloud/omarchy-wallpapers (MIT).

Writes assets/wallpapers/sources.json: for each theme, 12 wallpapers in
order (the first 6 ship in the ISO, the rest come with `udaya-wallpapers more`).
Where emkcloud already publishes a themed set (Tokyo Night, Nord, Gruvbox,
Catppuccin, Matte Black, Osaka Jade, Solitude) we use their image as is,
same as Omarchy users get. Everything else is graded from the full-colour
master into the Udaya theme by scripts/grade-wallpaper.py.

  pick-wallpapers.py <emkcloud repo checkout>
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EMK = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/emk/r")
THEMED = {"catppuccin", "gruvbox", "matte-black", "nord", "osaka-jade", "solitude", "tokyo-night"}

M = "m:"   # machines
S = "s:"   # shelters
SCENIC = ["c:NO", "c:IS", "c:NZ", "c:CH", "c:PE", "c:NP", "c:JP", "c:CA", "c:IT", "c:GR", "c:MA", "c:VN"]
PICKS = {
    "udaya": ["c:IN", "c:NP", "c:BT", "c:LK", "c:JP", "c:IS", "s:the-observatory-shed", "s:the-telescope-window",
              "c:NZ", "c:PE", "s:the-window-seat", "c:NO"],
    # Omarchy themes
    "tokyo-night": ["c:JP", "c:HK", "c:KR", "c:SG", "s:the-ramen-alley", "s:izakaya-of-wet-lanterns", "m:lcd-gaming-pc-neon",
                    "s:shack-above-the-neon", "c:TW", "s:capsule-hotel-pod", "m:tiling-window-manager-desk", "c:AE"],
    "catppuccin": ["s:the-window-seat", "s:moss-garden-teahouse", "c:JP", "s:the-fern-house", "s:rooftop-koi-pond", "c:NZ",
                   "s:greenhouse-bedroom", "m:tiling-desktop-minimal-setup", "c:IS", "s:the-glasshouse-library", "c:CH", "s:skylight-studio"],
    "catppuccin-latte": ["s:the-fern-house", "s:canal-side-flower-barge", "s:flower-stall-rain", "c:NL", "s:bakery-before-dawn",
                         "s:the-glasshouse-library", "c:GR", "s:rooftop-orchard", "c:IT", "s:the-tea-corner", "c:PT", "s:skylight-studio"],
    "ethereal": ["s:library-in-the-fog", "c:IS", "c:NO", "s:the-observatory-shed", "c:NZ", "s:the-last-tree-and-the-lamp",
                 "c:FO", "m:quantum-computer-chandelier", "c:GL", "s:observatory-dome-inside", "c:AQ", "s:the-telescope-window"],
    "everforest": ["s:bamboo-grove-hut", "s:moss-garden-teahouse", "c:CR", "s:fire-lookout-tower", "c:NZ", "s:the-fern-house",
                   "c:CA", "s:the-apiary-in-the-park", "c:GA", "s:nursery-of-seedlings", "c:FI", "s:the-allotment-shed"],
    "flexoki-light": ["s:the-bookbinder", "s:the-map-shop", "c:IT", "s:painters-studio-north-light", "c:PT", "s:attic-of-maps",
                      "m:e-ink-distraction-free-typewriter", "c:GR", "s:the-clockmakers-window", "c:MA", "s:the-typewriter-hospital", "c:ES"],
    "gruvbox": ["c:IT", "c:MA", "c:GR", "s:the-vinyl-basement", "c:ES", "s:coffee-roastery-night", "c:PT", "s:the-guitar-luthier",
                "c:TR", "s:bakery-back-room", "c:FR", "s:workshop-of-clocks"],
    "hackerman": ["m:hacker-modem-bedroom", "s:hacker-loft-of-monitors", "m:cyberdeck-ammo-case", "m:demoscene-party-hall",
                  "m:text-terminal-university", "s:cyber-cafe-hour-nineteen", "m:hacker-convention-laptop", "s:curtain-of-cables",
                  "m:lan-party-basement", "m:bulletin-board-system-1978", "s:the-radio-pirate", "m:linux-birth-student-room"],
    "jade-horse": ["c:MN", "c:CN", "c:KG", "s:moss-garden-teahouse", "c:BT", "s:bamboo-grove-hut", "c:KZ", "c:VN", "s:the-bonsai-workshop",
                   "c:LA", "c:NP", "s:the-tea-corner"],
    "kanagawa": ["c:JP", "s:moss-garden-teahouse", "s:rooftop-onsen", "s:the-bonsai-workshop", "c:KR", "s:the-kite-workshop",
                 "s:izakaya-of-wet-lanterns", "c:TW", "s:sampan-kitchen", "c:VN", "s:the-tea-corner", "s:bamboo-grove-hut"],
    "last-horizon": ["m:mars-rover-panorama", "m:mars-helicopter", "m:iss-laptops-cupola", "m:shuttle-cockpit-displays",
                     "m:mission-control-consoles", "c:AQ", "m:space-probe-computer-cleanroom", "m:cubesat-cleanroom",
                     "s:observatory-dome-inside", "m:satellite-ground-station-console", "c:GL", "s:the-observatory-shed"],
    "lumon": ["m:office-cubicle-1995", "s:the-empty-office-home", "m:mainframe-computer-room", "m:business-pc-green-monitor",
              "s:control-room-of-nothing", "m:modern-mainframe-glass-doors", "s:the-elevator-machine-room", "m:fax-machine-office",
              "m:office-email-early", "s:stairwell-landing-desk", "m:time-sharing-terminal-room", "s:hotel-room-forever"],
    "lupine": ["s:flower-stall-rain", "s:canal-side-flower-barge", "c:JP", "s:the-fern-house", "c:NL", "s:rooftop-orchard",
               "c:FR", "s:the-window-seat", "c:KR", "s:the-terrarium-wall", "c:CH", "s:greenhouse-bedroom"],
    "matte-black": ["c:IT", "c:VA", "c:GR", "c:JO", "s:whisky-bar-one-seat", "c:EG", "s:the-piano-in-the-dark", "c:MT",
                    "s:the-cinema-marquee-dark", "c:CY", "s:vinyl-bar-two-glasses", "c:HR"],
    "miasma": ["s:the-mushroom-cellar", "s:deconsecrated-chapel", "s:library-in-the-fog", "c:RO", "s:the-shipwreck-room",
               "c:IE", "s:the-ruined-arch", "c:SK", "s:the-sluice-house", "c:GE", "s:tunnel-mouth-camp", "c:AM"],
    "nord": ["c:NO", "c:IS", "c:FI", "c:SE", "c:GL", "c:FO", "s:the-ski-lift-shed", "s:snowplough-shelter", "c:CA",
             "s:lighthouse-lamp-room", "c:DK", "s:the-cable-car-station"],
    "osaka-jade": ["c:JP", "c:CN", "c:VN", "c:KR", "s:bamboo-grove-hut", "s:moss-garden-teahouse", "c:TW", "s:rooftop-koi-pond",
                   "c:LA", "s:the-bonsai-workshop", "c:MY", "s:floating-market-stall"],
    "retro-82": ["m:space-shooter-arcade", "m:racing-arcade-cockpit", "m:pong-cabinet-bar", "m:laserdisc-arcade-cabinet",
                 "m:arcade-fighting-cabinets", "m:handheld-game-brick-1989", "m:breadbox-home-computer-joystick",
                 "s:arcade-of-forgotten-tokens", "m:woodgrain-video-console", "m:home-computer-bedroom", "s:the-cinema-marquee-dark",
                 "m:japanese-family-console"],
    "ristretto": ["s:coffee-roastery-night", "s:cargo-bike-coffee", "s:bakery-back-room", "c:IT", "s:the-kitchen-at-four",
                  "c:ET", "s:the-tea-and-modem", "c:CO", "s:whisky-bar-one-seat", "c:YE", "s:bakery-before-dawn", "c:BR"],
    "rose-pine": ["s:flower-stall-rain", "s:the-window-seat", "c:FR", "s:canal-side-flower-barge", "c:JP", "s:rooftop-orchard",
                  "c:IT", "s:the-tea-corner", "c:PT", "s:painters-studio-north-light", "c:GR", "s:the-fern-house"],
    "solitude": ["s:bus-shelter-alone", "s:the-last-phone-box", "c:IS", "s:the-last-tree-and-the-lamp", "c:GL", "s:the-terminal-at-the-end",
                 "c:MN", "s:tram-at-the-end-of-the-line", "c:AQ", "s:the-one-room-with-a-view", "c:FO", "s:the-last-terrace"],
    "starship": ["m:mars-rover-panorama", "m:shuttle-cockpit-displays", "m:mission-control-consoles", "m:iss-laptops-cupola",
                 "m:mars-pathfinder-rover", "m:space-probe-computer-cleanroom", "m:satellite-ground-station-console",
                 "m:guidance-computer-keypad", "m:cubesat-cleanroom", "m:mars-helicopter", "s:observatory-dome-inside", "c:AQ"],
    "vantablack": ["s:the-piano-in-the-dark", "c:IS", "s:observatory-dome-inside", "m:black-cube-workstation", "c:AQ",
                   "s:the-cinema-marquee-dark", "m:quantum-computer-chandelier", "c:GL", "s:the-telescope-window",
                   "m:hyperscale-datacenter-aisle", "c:NO", "s:whisky-bar-one-seat"],
    "white": ["c:GL", "c:AQ", "c:IS", "s:the-glasshouse-library", "c:CH", "s:skylight-studio", "c:FI", "m:translucent-all-in-one",
              "c:NO", "s:painters-studio-north-light", "c:GR", "s:snowplough-shelter"],
    # Indian places
    "deccan": ["c:IN", "c:UZ", "c:OM", "s:tuk-tuk-tea-stand", "c:JO", "s:rooftop-ramen", "c:TR", "s:the-rickshaw-kitchen",
                  "c:MA", "s:the-radio-parts-stall", "c:AE", "s:dumpling-window"],
    "backwaters": ["c:IN", "s:houseboat-of-lanterns", "c:LK", "c:MV", "s:stilt-house-over-water", "c:KH", "s:floating-market-stall",
               "c:MY", "s:canal-side-flower-barge", "c:VN", "s:sampan-kitchen", "c:SC"],
    "himalaya": ["c:IN", "c:NP", "c:BT", "c:MN", "c:KG", "c:TJ", "s:fire-lookout-tower", "c:PE", "s:the-observatory-shed", "c:BO",
               "m:mesh-radio-node-mountain", "c:CL"],
    "coast": ["c:IN", "c:MV", "s:the-pier-shack", "c:SC", "c:MU", "s:fishing-boat-galley", "c:TH", "c:PH", "s:the-oyster-shed",
            "c:FJ", "c:CV", "s:the-rooftop-bar"],
    "diya": ["s:the-lamp-shop", "s:houseboat-of-lanterns", "s:candle-and-circuit", "c:IN", "s:pigeon-loft-lantern", "c:KH",
             "s:the-bell-tower", "c:MM", "s:izakaya-of-wet-lanterns", "c:LA", "s:the-ramen-alley", "c:BD"],
    "metro": ["s:the-lighthouse-and-the-city", "c:IN", "s:the-rooftop-bar", "c:HK", "s:bathtub-with-a-skyline", "c:AE", "s:the-midnight-bus",
               "c:QA", "s:rooftop-cinema", "c:MC", "s:subway-entrance-kiosk", "c:US"],
    "gulabi": ["c:IN", "c:MA", "c:JO", "s:the-lamp-shop", "c:OM", "c:UZ", "s:the-map-room", "c:EG", "s:the-kite-workshop",
               "c:TN", "s:dovecote-tower", "c:SA"],
    "dunes": ["c:IN", "c:NE", "c:OM", "c:SA", "c:JO", "c:MA", "c:NA", "c:DZ", "s:the-observatory-shed", "c:MR", "c:LY", "c:ML"],
    # Fields
    "developer": ["m:tiling-window-manager-desk", "m:home-lab-server-rack", "m:linux-desktop-3d-cube", "m:mechanical-keyboard-custom",
                  "m:split-ergonomic-keyboard", "s:hacker-loft-of-monitors", "m:risc-v-dev-board", "m:tiling-desktop-minimal-setup",
                  "m:single-board-cluster", "m:open-source-conference-hall", "m:linux-cd-install", "s:loft-of-open-cases"],
    "cyber": ["m:hacker-convention-laptop", "s:hacker-loft-of-monitors", "m:colocation-cage-cabling", "m:cyberdeck-ammo-case",
              "m:linux-phone-kill-switches", "m:home-lab-server-rack", "s:curtain-of-cables", "m:hacker-modem-bedroom",
              "m:network-node-cabinet", "s:the-cable-junction-hut", "m:hyperscale-datacenter-aisle", "s:the-radio-pirate"],
    "student": ["s:study-with-two-chairs", "s:the-glasshouse-library", "m:school-computer-classroom", "s:dormer-window-desk",
                "m:early-web-browser-dorm", "s:attic-of-maps", "m:white-plastic-laptop-dorm", "s:the-bookmobile",
                "m:green-childrens-laptop", "s:the-window-seat", "m:e-ink-reader", "s:library-in-the-fog"],
    "designer": ["s:painters-studio-north-light", "s:skylight-studio", "m:graphics-workstation-vfx-studio", "s:the-kite-workshop",
                 "m:cad-workstation-car-design", "s:the-bookbinder", "m:desktop-publishing-laser-printer", "s:photo-lab-red-light",
                 "m:desktop-3d-printer-maker", "s:the-camera-shop", "m:flatbed-scanner-photos", "c:IT"],
    "gamer": ["m:lcd-gaming-pc-neon", "m:lan-party-basement", "m:racing-arcade-cockpit", "m:handheld-gaming-pc", "m:vr-arcade-pod",
              "m:arcade-fighting-cabinets", "s:arcade-of-forgotten-tokens", "m:water-cooled-overclock-pc", "m:retro-handheld-emulator",
              "m:space-shooter-arcade", "m:hybrid-handheld-console", "s:cyber-cafe-hour-nineteen"],
    "medical": ["s:the-clinic-after-hours", "s:pharmacy-green-light", "s:prosthetics-workshop", "s:the-fern-house", "c:CH",
                "s:seed-bank-room", "s:the-herbalist-and-the-printer", "c:NZ", "s:the-window-seat", "c:FI", "s:the-apiary-in-the-park", "c:IS"],
    "commerce": ["m:stock-exchange-terminals", "c:SG", "s:the-rooftop-bar", "c:HK", "m:dotcom-startup-servers", "c:AE",
                 "s:late-night-copy-shop", "c:GB", "m:airline-reservation-terminal", "c:US", "s:the-pawn-shop-window", "c:CH"],
    "music": ["s:the-vinyl-basement", "s:the-recording-booth", "m:midi-computer-music-studio", "s:the-guitar-luthier",
              "s:the-instrument-rental", "s:record-press-workshop", "s:the-piano-in-the-dark", "m:click-wheel-music-player-subway",
              "s:vinyl-bar-two-glasses", "m:sound-card-pc-bedroom", "s:rooftop-radio-station", "m:early-mp3-player"],
    # nine more (December 2026)
    "peacock": ["c:IN", "s:rooftop-koi-pond", "c:LK", "s:moss-garden-teahouse", "c:VN", "s:the-fern-house", "c:ID",
                "s:bamboo-grove-hut", "c:TH", "s:the-terrarium-wall", "c:MY", "s:canal-side-flower-barge"],
    "marigold": ["c:IN", "s:flower-stall-rain", "c:NP", "s:tuk-tuk-tea-stand", "c:MA", "s:houseboat-of-lanterns", "c:BD",
                 "s:the-lamp-shop", "c:MX", "s:the-rickshaw-kitchen", "c:LK", "s:floating-market-stall"],
    "monsoon": ["c:IN", "s:laundry-terrace", "c:BD", "s:flooded-street-boat", "c:LK", "s:the-window-seat", "c:VN",
                "s:izakaya-of-wet-lanterns", "c:MM", "s:stilt-house-over-water", "c:IE", "s:library-in-the-fog"],
    "lotus": ["c:IN", "s:the-fern-house", "c:JP", "s:rooftop-koi-pond", "c:VN", "s:greenhouse-bedroom", "c:TH",
              "s:canal-side-flower-barge", "c:KH", "s:skylight-studio", "c:LA", "s:the-tea-corner"],
    "sandalwood": ["c:IN", "s:the-bookbinder", "c:MA", "s:the-tea-corner", "c:NP", "s:painters-studio-north-light", "c:BT",
                   "s:bakery-before-dawn", "c:JO", "s:the-glasshouse-library", "c:EG", "s:the-sewing-room"],
    "neelam": ["c:IN", "s:the-telescope-window", "c:NP", "s:observatory-dome-inside", "c:IS", "s:the-observatory-shed", "c:NO",
               "s:lighthouse-lamp-room", "c:GL", "s:the-lighthouse-and-the-city", "c:FO", "s:signal-tower-cabin"],
    "chai": ["c:IN", "s:tuk-tuk-tea-stand", "c:NP", "s:the-tea-and-modem", "c:LK", "s:tea-house-and-server-rack", "c:BT",
             "s:bakery-back-room", "c:TR", "s:coffee-roastery-night", "c:MA", "s:the-kitchen-at-four"],
    "nebula": ["s:observatory-dome-inside", "m:quantum-computer-chandelier", "c:IS", "s:the-telescope-window", "c:NO",
               "m:space-probe-computer-cleanroom", "c:GL", "m:mars-rover-panorama", "c:AQ", "s:the-observatory-shed",
               "m:iss-laptops-cupola", "c:FO"],
    "glacier": ["c:IS", "c:NO", "s:snowplough-shelter", "c:GL", "s:the-ski-lift-shed", "c:CH", "c:AQ", "s:the-cable-car-station",
                "c:FI", "s:the-one-room-with-a-view", "c:NZ", "c:CA"],
}


# Indian mood themes: India's own master goes 4th, so each opens with its own look
for _t in ("deccan", "backwaters", "himalaya", "coast", "metro", "gulabi", "dunes",
           "peacock", "marigold", "monsoon", "lotus", "sandalwood", "neelam", "chai"):
    _k = PICKS[_t]; _k.remove("c:IN"); _k.insert(3, "c:IN")


def main():
    masters = json.load(open(EMK / "datasets/masters/catalog.json"))["masters"]
    by_key = {}
    for m in masters:
        if m["collection"] == "countries":
            by_key["c:" + m["code"]] = m
        else:
            slug = m["id"].split("-", 3)[3].replace("-2K", "")
            by_key[("m:" if m["collection"] == "machines" else "s:") + slug] = m
    themed = {}
    for t in THEMED:
        for w in json.load(open(EMK / f"datasets/{t}/catalog.json"))["wallpapers"]:
            themed[(t, w["id"])] = w
    out, missing = {}, []
    for theme, keys in PICKS.items():
        items = []
        for k in keys:
            m = by_key.get(k)
            if not m:
                missing.append((theme, k)); continue
            name = m.get("name") or m["id"].split("-", 3)[3].replace("-2K", "").replace("-", " ")
            item = {"id": m["id"], "name": name, "master": m["url"], "master_sha256": m["sha256"]}
            tw = themed.get((theme, m["id"]))
            if tw:
                item.update({"themed": tw["url"], "themed_sha256": tw["sha256"]})
            items.append(item)
        out[theme] = items
    dst = ROOT / "assets/wallpapers/sources.json"
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(json.dumps({"source": "https://github.com/emkcloud/omarchy-wallpapers (MIT, (c) 2026 Massimo Della Rovere)",
                               "in_iso": 6, "themes": out}, indent=1))
    print(len(out), "themes,", sum(map(len, out.values())), "wallpapers; missing:", missing)


if __name__ == "__main__":
    main()
