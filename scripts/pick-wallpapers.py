#!/usr/bin/env python3
"""Pick wallpapers for every Udaya theme from emkcloud/omarchy-wallpapers (MIT).

Writes assets/wallpapers/sources.json: for each theme, 7 wallpapers, all in
the ISO, and NO picture is used by two themes: every theme has its own.
Each theme's own list (PICKS) comes first; where another theme already took a
picture, more come from MORE (words in the picture's name, and countries).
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


# More pictures for each theme, when its own picks are taken by another theme:
# words that may appear in a picture's name, and countries (ISO codes)
MORE = {
    "udaya": (["sunrise", "dawn", "temple", "observatory", "terrace"], ["IN", "NP", "BT", "LK", "PE", "ID"]),
    "tokyo-night": (["neon", "ramen", "izakaya", "capsule", "arcade", "night", "alley"], ["JP", "KR", "TW", "HK", "SG"]),
    "catppuccin": (["cosy", "cozy", "fern", "garden", "greenhouse", "window", "cat"], ["NZ", "CH", "AT", "SI"]),
    "catppuccin-latte": (["bakery", "flower", "orchard", "glasshouse", "cafe", "tea"], ["NL", "BE", "DK", "PT"]),
    "ethereal": (["fog", "mist", "lamp", "dream", "cloud", "moon"], ["FO", "GL", "IS", "SJ"]),
    "everforest": (["forest", "moss", "bamboo", "apiary", "allotment", "seedling", "lookout", "cabin"], ["CR", "GA", "FI", "CA", "EE", "LV"]),
    "flexoki-light": (["bookbinder", "map", "typewriter", "clockmaker", "paper", "studio", "e-ink"], ["ES", "IT", "PT", "GR"]),
    "gruvbox": (["vinyl", "guitar", "roastery", "workshop", "clock", "bakery", "garage"], ["TR", "ES", "FR", "HU"]),
    "hackerman": (["hacker", "terminal", "modem", "bulletin", "demoscene", "unix", "teletype"], []),
    "jade-horse": (["bonsai", "jade", "silk", "yurt", "steppe"], ["MN", "CN", "KG", "KZ", "TJ"]),
    "kanagawa": (["onsen", "wave", "kite", "sampan", "lantern", "shrine"], ["JP", "KR", "TW"]),
    "last-horizon": (["mars", "space", "rocket", "satellite", "orbit", "lunar", "launch"], ["AQ"]),
    "lumon": (["office", "cubicle", "mainframe", "fax", "elevator", "corridor", "email"], []),
    "lupine": (["flower", "orchard", "terrarium", "greenhouse", "garden", "meadow"], ["NL", "FR", "KR", "CH"]),
    "matte-black": (["whisky", "piano", "cinema", "dark", "vinyl-bar", "noir"], ["VA", "MT", "CY", "HR", "JO", "EG"]),
    "miasma": (["mushroom", "chapel", "shipwreck", "ruin", "sluice", "tunnel", "crypt", "swamp"], ["RO", "IE", "SK", "GE", "AM"]),
    "nord": (["ski", "snow", "lighthouse", "cable-car", "fjord", "sauna"], ["NO", "SE", "FI", "DK", "IS", "FO"]),
    "osaka-jade": (["koi", "bamboo", "floating", "market", "garden"], ["MY", "VN", "LA", "CN"]),
    "retro-82": (["arcade", "console", "cartridge", "joystick", "home-computer", "cassette", "8-bit"], []),
    "ristretto": (["coffee", "espresso", "kitchen", "bakery", "whisky", "bar"], ["ET", "CO", "YE", "BR", "IT"]),
    "rose-pine": (["rose", "flower", "canal", "orchard", "painter", "window"], ["FR", "IT", "PT", "GR"]),
    "solitude": (["alone", "last", "empty", "end-of", "lonely", "bus-shelter", "phone-box"], ["MN", "AQ", "GL"]),
    "starship": (["shuttle", "mission", "probe", "cubesat", "guidance", "apollo", "rover", "telescope"], []),
    "vantablack": (["black", "datacenter", "quantum", "dark", "cube", "night"], ["AQ", "IS"]),
    "white": (["snow", "white", "glasshouse", "skylight", "translucent", "ice"], ["GL", "AQ", "FI", "CH"]),
    "deccan": (["rickshaw", "tuk-tuk", "fort", "stone", "radio-parts", "spice"], ["UZ", "OM", "JO", "TR", "AE"]),
    "backwaters": (["houseboat", "stilt", "floating", "canal", "boat", "river"], ["LK", "MV", "KH", "MY", "SC"]),
    "himalaya": (["mountain", "lookout", "peak", "hut", "monastery", "mesh-radio"], ["NP", "BT", "TJ", "BO", "CL", "PE"]),
    "coast": (["pier", "fishing", "oyster", "beach", "boat", "harbour", "harbor"], ["MV", "SC", "MU", "TH", "PH", "FJ", "CV"]),
    "diya": (["lamp", "lantern", "candle", "festival", "bell"], ["KH", "MM", "LA", "BD"]),
    "metro": (["city", "subway", "rooftop", "bus", "skyline", "kiosk", "train"], ["HK", "AE", "QA", "MC", "US"]),
    "gulabi": (["pink", "dovecote", "kite", "map-room", "palace"], ["MA", "JO", "OM", "TN", "SA"]),
    "dunes": (["desert", "dune", "oasis", "caravan"], ["NE", "SA", "NA", "DZ", "MR", "LY", "ML", "OM"]),
    "developer": (["linux", "keyboard", "server", "risc", "cluster", "dev", "open-source", "tiling"], []),
    "cyber": (["cyber", "cable", "network", "colocation", "datacenter", "router", "fiber"], []),
    "student": (["study", "school", "library", "dorm", "classroom", "bookmobile", "reader"], []),
    "designer": (["painter", "studio", "cad", "graphics", "publishing", "photo", "printer", "camera", "plotter"], []),
    "gamer": (["gaming", "lan-party", "handheld", "vr", "overclock", "console", "arcade"], []),
    "medical": (["clinic", "pharmacy", "prosthetic", "seed-bank", "herbalist", "lab", "hospital"], ["NZ", "CH"]),
    "commerce": (["stock", "exchange", "shop", "copy-shop", "airline", "pawn", "bank", "cheque"], ["SG", "GB", "US", "LU"]),
    "music": (["vinyl", "record", "midi", "guitar", "piano", "instrument", "radio", "mp3", "sound"], []),
    "peacock": (["koi", "terrarium", "bamboo", "fern", "garden"], ["ID", "TH", "LK", "MY"]),
    "marigold": (["flower", "market", "tuk-tuk", "rickshaw", "festival"], ["MX", "BD", "NP", "LK"]),
    "monsoon": (["rain", "flood", "laundry", "wet", "umbrella", "stilt"], ["BD", "MM", "VN", "IE"]),
    "lotus": (["lotus", "pond", "koi", "temple", "greenhouse"], ["TH", "KH", "LA", "VN"]),
    "sandalwood": (["sewing", "carpenter", "wood", "bookbinder", "tea"], ["MA", "EG", "JO", "BT"]),
    "neelam": (["telescope", "lighthouse", "signal", "night", "blue"], ["GL", "FO", "IS", "NO"]),
    "chai": (["tea", "chai", "kitchen", "bakery", "coffee"], ["TR", "LK", "BT", "MA"]),
    "nebula": (["quantum", "observatory", "probe", "telescope", "star", "space"], ["IS", "NO", "GL"]),
    "glacier": (["ski", "snow", "cable-car", "ice", "glacier", "cold", "freon", "hovercraft"], ["IS", "NO", "CH", "CA", "AQ", "RU"]),
}
PER_THEME = 7
# beautiful places, for a theme whose own ideas have all been taken
SCENIC_MORE = ["c:" + c for c in ("AT", "SI", "ME", "GE", "EC", "KE", "TZ", "MG", "ZA", "BW", "AU", "PG", "WS", "TO", "PF",
                                    "NC", "CU", "JM", "DO", "GT", "PA", "BZ", "IR", "PK", "LB", "AZ", "UA", "PL", "CZ", "HU",
                                    "RS", "LT", "EE", "LV", "DE", "LU", "SR", "GY", "UY", "PY", "RW", "UG", "ZM", "ZW", "MW")]


# Indian mood themes: India's own master goes 4th, so each opens with its own look
for _t in ("deccan", "backwaters", "himalaya", "coast", "metro", "gulabi", "dunes",
           "peacock", "marigold", "monsoon", "lotus", "sandalwood", "neelam", "chai"):
    _k = PICKS[_t]; _k.remove("c:IN"); _k.insert(3, "c:IN")


def main():
    masters = json.load(open(EMK / "datasets/masters/catalog.json"))["masters"]
    by_key, slug_of = {}, {}
    for m in masters:
        if m["collection"] == "countries":
            by_key["c:" + m["code"]] = m
        else:
            slug = m["id"].split("-", 3)[3].replace("-2K", "")
            k = ("m:" if m["collection"] == "machines" else "s:") + slug
            by_key[k] = m
            slug_of[k] = slug
    themed = {}
    for t in THEMED:
        for w in json.load(open(EMK / f"datasets/{t}/catalog.json"))["wallpapers"]:
            themed[(t, w["id"])] = w

    def wanted(theme):
        """The theme's own picks first, then pictures whose names fit it, then its countries."""
        words, countries = MORE.get(theme, ([], []))
        out = list(PICKS[theme])
        out += ["c:" + c for c in countries]
        # whole words of the picture's name ("ice" mustn't find "office")
        out += [k for k, sl in slug_of.items() if any(("-" + w + "-") in ("-" + sl + "-") for w in words)]
        return [k for i, k in enumerate(out) if k in by_key and k not in out[:i]]

    # in rounds, each theme takes its next favourite that no theme has taken yet;
    # the starting theme turns each round so nobody always chooses first
    want = {t: wanted(t) for t in PICKS}
    order = list(PICKS)
    taken, picks = set(), {t: [] for t in PICKS}
    for r in range(PER_THEME):
        for t in order[r % len(order):] + order[:r % len(order)]:
            k = next((k for k in want[t] if k not in taken), None)
            if k is None:      # nothing left that fits: a scenic country not used yet
                k = next((k for k in SCENIC_MORE if k in by_key and k not in taken), None) \
                    or next(k for k in by_key if k not in taken)
            taken.add(k)
            picks[t].append(k)
    out = {}
    for theme, keys in picks.items():
        items = []
        for k in keys:
            m = by_key[k]
            name = m.get("name") or m["id"].split("-", 3)[3].replace("-2K", "").replace("-", " ")
            item = {"id": m["id"], "name": name, "master": m["url"], "master_sha256": m["sha256"]}
            tw = themed.get((theme, m["id"]))
            if tw:
                item.update({"themed": tw["url"], "themed_sha256": tw["sha256"]})
            items.append(item)
        out[theme] = items
    ids = [i["id"] for v in out.values() for i in v]
    assert len(ids) == len(set(ids)), "a picture is used twice"
    dst = ROOT / "assets/wallpapers/sources.json"
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(json.dumps({"source": "https://github.com/emkcloud/omarchy-wallpapers (MIT, (c) 2026 Massimo Della Rovere)",
                               "in_iso": PER_THEME, "themes": out}, indent=1))
    print(len(out), "themes,", len(ids), "wallpapers, all different")
    for t, v in out.items():
        print(f"  {t:17} " + ", ".join(i["name"] for i in v))


if __name__ == "__main__":
    main()
