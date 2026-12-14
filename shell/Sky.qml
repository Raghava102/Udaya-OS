// Udaya living wallpaper: the sky follows the real time of day.
// Plain QtQuick (no Quickshell types), so it can be previewed anywhere.
import QtQuick
import QtQuick.Shapes

Item {
    id: sky

    // -1 = follow the clock; 0..24 = show this hour (previews, demos)
    property real demoHour: -1
    // Lite mode (2 GB PCs): no moving clouds, birds or twinkling stars
    property bool lite: false
    property real sunrise: 6.58
    property real sunset: 17.68

    property real hour: demoHour >= 0 ? demoHour : _clockHour
    property real _clockHour: _now()

    function _now() {
        const d = new Date();
        return d.getHours() + d.getMinutes() / 60;
    }

    Timer {
        interval: 30000; running: sky.demoHour < 0; repeat: true
        onTriggered: sky._clockHour = sky._now()
    }

    // Theme object from themes/<id>.json; its "keys" replace the default sky
    property var theme: null
    readonly property var keys: theme && theme.keys ? theme.keys : defaultKeys
    // hour, sky stops (top -> horizon), hills (back -> front), glow, star alpha, cloud
    readonly property var defaultKeys: [
        [0,    ["#04030c", "#0b0920", "#120e2c", "#16123a", "#241b4f"], ["#1f1840", "#151030", "#0c0920"], "#9fb4ff", 1.0, "#2a2350"],
        [5.4,  ["#07061a", "#151036", "#2a1f55", "#3d2a66", "#4d3370"], ["#2a1f4a", "#1c1538", "#120d26"], "#c9a0ff", 0.9, "#3a2c5e"],
        [6.5,  ["#120d26", "#2b1f55", "#6b3a7a", "#d9667a", "#ffc48a"], ["#4a2c63", "#2e1d47", "#1a1430"], "#ffcf80", 0.15, "#c9809a"],
        [8.5,  ["#3a5fb8", "#6a8fd8", "#b8a8d8", "#ffc9a0", "#ffe6c4"], ["#5f6fb0", "#3f4f8f", "#2b3770"], "#fff0c8", 0.0, "#f4e8f0"],
        [12.5, ["#2f63c9", "#4b82dc", "#7aa8ea", "#a9cbf3", "#dcecfa"], ["#6d8fd1", "#4a68ab", "#2f4680"], "#fff6d8", 0.0, "#ffffff"],
        [16.3, ["#3d5fb0", "#6e86c8", "#c19ab8", "#f2b08a", "#ffd9a8"], ["#6a6aa8", "#4a4a88", "#2f2f66"], "#ffe0a8", 0.0, "#fbe8e0"],
        [17.7, ["#24184d", "#7a3a78", "#e0566a", "#ff9a52", "#ffd59a"], ["#5b2e5e", "#3a1f49", "#1f1433"], "#ff9a52", 0.1, "#e88a8a"],
        [18.8, ["#0d0a26", "#2a1a4f", "#5a2d6a", "#a2486a", "#d0706a"], ["#2c1c48", "#1e1436", "#120c24"], "#d07a8a", 0.6, "#5a3a6a"],
        [20.2, ["#04030c", "#0b0920", "#120e2c", "#16123a", "#241b4f"], ["#1f1840", "#151030", "#0c0920"], "#9fb4ff", 1.0, "#2a2350"],
        [24,   ["#04030c", "#0b0920", "#120e2c", "#16123a", "#241b4f"], ["#1f1840", "#151030", "#0c0920"], "#9fb4ff", 1.0, "#2a2350"]
    ]

    readonly property int _i: {
        let i = 0;
        while (i < keys.length - 2 && keys[i + 1][0] <= hour) i++;
        return i;
    }
    readonly property real _t: Math.max(0, Math.min(1, (hour - keys[_i][0]) / (keys[_i + 1][0] - keys[_i][0])))

    function mix(a, b, t) { return Qt.tint(a, Qt.alpha(b, t)); }
    function sk(n) { return mix(keys[_i][1][n], keys[_i + 1][1][n], _t); }
    function hl(n) { return mix(keys[_i][2][n], keys[_i + 1][2][n], _t); }

    readonly property real dayP: (hour - sunrise) / (sunset - sunrise)
    readonly property bool sunUp: dayP > -0.04 && dayP < 1.04
    readonly property real starAlpha: keys[_i][4] + (keys[_i + 1][4] - keys[_i][4]) * _t
    readonly property real sx: width / 1440
    readonly property real sy: height / 900

    // ---- sky -------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0;  color: sky.sk(0) }
            GradientStop { position: 0.32; color: sky.sk(1) }
            GradientStop { position: 0.56; color: sky.sk(2) }
            GradientStop { position: 0.76; color: sky.sk(3) }
            GradientStop { position: 1.0;  color: sky.sk(4) }
        }
    }

    // ---- stars -----------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: sky.starAlpha
        visible: opacity > 0.01
        Repeater {
            model: 110
            Rectangle {
                required property int index
                readonly property real r1: (index * 9301 + 49297) % 233280 / 233280
                readonly property real r2: (index * 7919 + 1237) % 104729 / 104729
                readonly property real r3: (index * 6151 + 811) % 3571 / 3571
                x: r1 * sky.width
                y: r2 * sky.height * 0.6
                width: 1 + r3 * 2.4; height: width; radius: width / 2
                color: "white"
                opacity: 0.6
                SequentialAnimation on opacity {
                    running: !sky.lite && sky.starAlpha > 0.05
                    loops: Animation.Infinite
                    PauseAnimation { duration: r3 * 3000 }
                    NumberAnimation { to: 1; duration: 1200 + r1 * 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.25; duration: 1200 + r2 * 1800; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // ---- sun ---------------------------------------------------------------
    readonly property real sunX: (150 + Math.max(-0.04, Math.min(1.04, dayP)) * 1140) * sx
    readonly property real sunY: (620 - Math.sin(Math.PI * Math.max(0, Math.min(1, dayP))) * 470 + (sunUp ? 0 : 220)) * sy
    readonly property color glow: keys[_i][3]

    Shape {
        id: sunGlow
        anchors.fill: parent
        opacity: sky.sunUp ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 1200 } }
        property real breathe: 1
        SequentialAnimation on breathe {
            running: !sky.lite; loops: Animation.Infinite
            NumberAnimation { to: 1.06; duration: 3000; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 3000; easing.type: Easing.InOutSine }
        }
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: sky.sunX; centerY: sky.sunY; centerRadius: 440 * sky.sx * sunGlow.breathe
                focalX: sky.sunX; focalY: sky.sunY
                GradientStop { position: 0.0; color: Qt.alpha(sky.glow, 0.9) }
                GradientStop { position: 0.3; color: Qt.alpha(sky.glow, 0.35) }
                GradientStop { position: 1.0; color: Qt.alpha(sky.glow, 0) }
            }
            PathAngleArc {
                centerX: sky.sunX; centerY: sky.sunY
                radiusX: 440 * sky.sx * sunGlow.breathe; radiusY: radiusX
                startAngle: 0; sweepAngle: 360
            }
        }
    }
    Rectangle {
        width: 92 * sky.sx; height: width; radius: width / 2
        x: sky.sunX - width / 2; y: sky.sunY - height / 2
        color: (sky.dayP < 0.1 || sky.dayP > 0.9) ? (sky.theme ? sky.theme.sunLow : "#ffe2b3") : (sky.theme ? sky.theme.sun : "#fffbe9")
        opacity: sky.sunUp ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 1200 } }
    }

    // ---- moon (a real crescent, no shading disc) -------------------------
    readonly property real nightP: {
        const h = hour < sunrise ? hour + 24 : hour;
        return (h - sunset) / (24 + sunrise - sunset);
    }
    Shape {
        width: 64; height: 64
        opacity: sky.sunUp ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 1200 } }
        x: (1290 - sky.nightP * 1140) * sky.sx - 32
        y: (600 - Math.sin(Math.PI * Math.max(0, Math.min(1, sky.nightP))) * 420) * sky.sy - 32
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: "#f2f0ff"
            startX: 40; startY: 2
            PathArc { x: 40; y: 62; radiusX: 30; radiusY: 30; useLargeArc: true; direction: PathArc.Counterclockwise }
            PathArc { x: 40; y: 2; radiusX: 17; radiusY: 30; direction: PathArc.Clockwise }
        }
    }

    // ---- clouds: soft puffs drifting across ------------------------------
    Repeater {
        model: [[170, 1.0, 70000, 0.10], [250, 0.7, 95000, 0.55], [120, 1.25, 120000, 0.80], [310, 0.55, 85000, 0.33]]
        Item {
            id: cloud
            required property var modelData
            property real phase: modelData[3]
            readonly property real s: modelData[1] * sky.sx
            width: 300 * s; height: 90 * s
            y: modelData[0] * sky.sy
            x: -width + (sky.width + width) * (phase % 1)
            opacity: sky.sunUp ? 0.5 : 0.18
            layer.enabled: true
            Behavior on opacity { NumberAnimation { duration: 1500 } }
            NumberAnimation on phase {
                running: !sky.lite
                from: cloud.modelData[3]; to: cloud.modelData[3] + 1
                duration: cloud.modelData[2]; loops: Animation.Infinite
            }
            Repeater {
                model: [[0, 40, 110, 50], [60, 14, 120, 76], [140, 26, 110, 64], [200, 44, 100, 46]]
                Rectangle {
                    required property var modelData
                    x: modelData[0] * cloud.s; y: modelData[1] * cloud.s
                    width: modelData[2] * cloud.s; height: modelData[3] * cloud.s; radius: height / 2
                    color: sky.mix(sky.keys[sky._i][5], sky.keys[sky._i + 1][5], sky._t)
                }
            }
        }
    }

    // ---- birds (mornings only) ----------------------------------------------
    Item {
        id: birds
        visible: !sky.lite && sky.hour > 6.4 && sky.hour < 9.5
        y: 430 * sky.sy
        NumberAnimation on x {
            running: birds.visible
            from: -120; to: sky.width + 40; duration: 16000; loops: Animation.Infinite
        }
        NumberAnimation on y {
            running: birds.visible
            from: 430 * sky.sy; to: 290 * sky.sy; duration: 16000; loops: Animation.Infinite
        }
        Repeater {
            model: [[0, 0], [36, -18], [28, 20]]
            Shape {
                id: bird
                required property var modelData
                x: modelData[0]; y: modelData[1]
                property real flap: 1
                SequentialAnimation on flap {
                    running: birds.visible; loops: Animation.Infinite
                    NumberAnimation { to: 0.4; duration: 250 }
                    NumberAnimation { to: 1; duration: 250 }
                }
                ShapePath {
                    strokeColor: "#2a1830"; strokeWidth: 2.2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    startX: 0; startY: 0
                    PathQuad { x: 16; y: 0; controlX: 8; controlY: -8 * bird.flap }
                    PathQuad { x: 32; y: 0; controlX: 24; controlY: -8 * bird.flap }
                }
            }
        }
    }

    // ---- landscape ---------------------------------------------------------
    // Place themes bring a scene (scripts/scenes.py): three silhouette layers,
    // water with the sun's reflection, decor in theme colours and lights that
    // switch on after sunset. Other themes get the rolling Udaya hills.
    readonly property var scene: theme && theme.scene ? theme.scene : null
    readonly property var layers: scene ? scene.layers : [
        "M0 610 C 200 560, 380 600, 560 585 S 900 540, 1100 575 S 1340 560, 1440 580 L1440 900 L0 900Z",
        "M0 680 C 220 640, 420 690, 640 660 S 1000 630, 1220 665 S 1400 650, 1440 660 L1440 900 L0 900Z",
        "M0 765 C 260 735, 520 775, 760 750 S 1160 728, 1440 755 L1440 900 L0 900Z"
    ]
    readonly property var water: scene && scene.water ? scene.water : null
    readonly property real lightsOn: Math.max(0, Math.min(1, (starAlpha - 0.04) * 2.4))
    readonly property real dayAmt: 1 - starAlpha * 0.75
    readonly property color lightColor: scene ? (scene.lightColor || scene.lightColorDefault || "#ffd27a") : "#ffd27a"

    Item {
        id: land
        width: 1440; height: 900
        transform: Scale { xScale: sky.sx; yScale: sky.sy }

        Repeater {
            model: sky.layers
            Shape {
                required property var modelData
                required property int index
                z: index * 10
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillRule: ShapePath.WindingFill
                    fillColor: sky.hl(index)
                    PathSvg { path: modelData }
                }
            }
        }

        // lake / sea / river
        Item {
            id: waterItem
            visible: sky.water !== null
            z: (sky.water && sky.water.after !== undefined ? sky.water.after : 0) * 10 + 5
            y: sky.water ? sky.water.top : 0
            width: 1440; height: 900 - y
            clip: true
            readonly property color tint: sky.water && sky.water.tint ? sky.water.tint : "transparent"
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: sky.mix(sky.mix(sky.sk(4), sky.hl(0), 0.3), waterItem.tint, 0.3) }
                    GradientStop { position: 0.35; color: sky.mix(sky.mix(sky.sk(3), sky.hl(1), 0.45), waterItem.tint, 0.3) }
                    GradientStop { position: 1.0; color: sky.mix(sky.mix(sky.sk(1), sky.hl(2), 0.65), waterItem.tint, 0.25) }
                }
            }
            // the sun (or moon) on the water: a column of broken strokes
            Repeater {
                model: 16
                Rectangle {
                    required property int index
                    readonly property real w: (60 - index * 2.6) * (1 + (index % 3) * 0.25)
                    property real drift: 0
                    x: sky.sunX / sky.sx - w / 2 + ((index * 37) % 23 - 11) + drift
                    y: 4 + index * index * 1.1
                    width: w; height: 2.2; radius: 1
                    color: sky.sunUp ? sky.glow : "#cfd8ff"
                    opacity: (sky.sunUp ? 0.55 : 0.25 * sky.starAlpha) * (1 - index / 18)
                    SequentialAnimation on drift {
                        running: !sky.lite && waterItem.visible
                        loops: Animation.Infinite
                        NumberAnimation { to: 6; duration: 1400 + index * 90; easing.type: Easing.InOutSine }
                        NumberAnimation { to: -6; duration: 1400 + index * 90; easing.type: Easing.InOutSine }
                    }
                }
            }
            // ripples
            Repeater {
                model: sky.lite ? 0 : 28
                Rectangle {
                    required property int index
                    readonly property real r1: (index * 9301 + 49297) % 233280 / 233280
                    readonly property real r2: (index * 7919 + 1237) % 104729 / 104729
                    x: r1 * 1440; y: 6 + r2 * r2 * waterItem.height
                    width: 18 + r2 * 60; height: 1.6; radius: 1
                    color: "white"
                    opacity: 0
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        PauseAnimation { duration: r1 * 4000 }
                        NumberAnimation { to: 0.16; duration: 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0; duration: 2200; easing.type: Easing.InOutSine }
                    }
                }
            }
        }

        // decor in theme colours (snow caps, prayer flags, foam, sand), dimmed at night
        Repeater {
            model: sky.scene && sky.scene.decor ? sky.scene.decor : []
            Shape {
                required property var modelData
                z: modelData.layer * 10 + 6
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillRule: ShapePath.WindingFill
                    fillColor: sky.mix(sky.hl(modelData.layer), modelData.color, sky.dayAmt * (modelData.alpha || 1))
                    PathSvg { path: modelData.path }
                }
            }
        }

        // lights: windows, lamps, diyas — on after sunset
        Item {
            z: 25
            anchors.fill: parent
            opacity: sky.lightsOn
            visible: opacity > 0.01
            Repeater {
                model: sky.scene && sky.scene.lights ? sky.scene.lights : []
                Rectangle {
                    required property var modelData
                    required property int index
                    x: modelData[0]; y: modelData[1]
                    width: modelData[2]; height: modelData[3]
                    radius: Math.min(width, height) / 3
                    color: sky.scene.neon && index % 4 === 0 && sky.theme ? sky.theme.accent : sky.lightColor
                    opacity: 0.9
                    SequentialAnimation on opacity {
                        running: !sky.lite && index % 5 === 0
                        loops: Animation.Infinite
                        PauseAnimation { duration: (index * 173) % 3000 }
                        NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.95; duration: 1300; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
}
