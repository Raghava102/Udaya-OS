// What the lock screen shows behind the clock (Settings > Lock screen):
//   reflection  the sunrise over water (drawn by LockScreen.qml itself)
//   desktop     your wallpaper, softly blurred, slowly drifting closer
//   sky         the living sky of your theme, following the real time of day
//   aurora      northern lights over the mountains
//   stars       flying through the stars
//   waves       the sea at night under the moon
//   glow        your theme's colours, drifting like lamps behind frosted glass
//   photos      your own photos (Pictures, or the folder you chose), one after another
// Lite mode (2 GB PCs) keeps the picture but stops the movement.
import QtQuick
import QtQuick.Shapes
import Qt.labs.folderlistmodel

Item {
    id: bd
    property string style: "reflection"
    property var theme: null
    property bool lite: false
    property bool running: true          // false while nobody sees it
    property string wallpaper: ""
    property string photos: ""           // a folder
    readonly property bool moving: running && !lite
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property color bg: theme ? theme.bg : "#1c1730"
    clip: true

    // ---- desktop: the wallpaper, blurred and drifting --------------------------------
    // (a tiny copy stretched to the screen is a soft blur that costs nothing)
    Item {
        anchors.fill: parent
        visible: bd.style === "desktop" && bd.wallpaper !== ""
        Image {
            anchors.fill: parent
            source: bd.style === "desktop" && bd.wallpaper ? "file://" + bd.wallpaper : ""
            fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true
            sourceSize: Qt.size(160, 90)
            transformOrigin: Item.Center
            SequentialAnimation on scale {
                running: bd.moving && bd.style === "desktop"; loops: Animation.Infinite
                NumberAnimation { from: 1.04; to: 1.16; duration: 40000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.16; to: 1.04; duration: 40000; easing.type: Easing.InOutSine }
            }
        }
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.18 }
    }
    // with no picture, "desktop" is the living sky (that's what the desktop shows then)
    Loader {
        anchors.fill: parent
        active: bd.style === "sky" || (bd.style === "desktop" && bd.wallpaper === "")
        sourceComponent: Sky { lite: !bd.moving; theme: bd.theme }
    }

    // ---- aurora ------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: bd.style === "aurora"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#020611" }
                GradientStop { position: 0.55; color: "#061a2a" }
                GradientStop { position: 1.0; color: "#0b2a34" }
            }
        }
        Stars { anchors.fill: parent; count: 140; upTo: 0.7; twinkle: bd.moving && bd.style === "aurora" }
        Item {
            id: curtains
            anchors.fill: parent
            Repeater {
                model: [
                    { c: "#3dffa8", x: 0.02, w: 0.6, r: -14, d: 17000, o: 0.8 },
                    { c: "#2fe0d0", x: 0.3, w: 0.55, r: 10, d: 21000, o: 0.65 },
                    { c: "#7c5cff", x: 0.52, w: 0.5, r: -6, d: 25000, o: 0.5 },
                    { c: "#9dff6b", x: 0.15, w: 0.4, r: 18, d: 19000, o: 0.45 }]
                SoftBlob {
                    required property var modelData
                    x: bd.width * modelData.x; y: -bd.height * 0.05
                    width: bd.width * modelData.w; height: bd.height * 0.8
                    color: modelData.c; stretch: 2.6; opacity: modelData.o; rotation: modelData.r
                    SequentialAnimation on x {
                        running: bd.moving && bd.style === "aurora"; loops: Animation.Infinite
                        NumberAnimation { to: bd.width * (modelData.x + 0.12); duration: modelData.d; easing.type: Easing.InOutSine }
                        NumberAnimation { to: bd.width * (modelData.x - 0.08); duration: modelData.d; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on opacity {
                        running: bd.moving && bd.style === "aurora"; loops: Animation.Infinite
                        NumberAnimation { to: modelData.o * 0.35; duration: modelData.d * 0.6; easing.type: Easing.InOutSine }
                        NumberAnimation { to: modelData.o; duration: modelData.d * 0.6; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on rotation {
                        running: bd.moving && bd.style === "aurora"; loops: Animation.Infinite
                        NumberAnimation { to: modelData.r + 8; duration: modelData.d * 0.8; easing.type: Easing.InOutSine }
                        NumberAnimation { to: modelData.r - 4; duration: modelData.d * 0.8; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Mountains { anchors.fill: parent; far: "#0b2230"; near: "#03090f" }
    }

    // ---- stars: flying through them -----------------------------------------------------
    Item {
        anchors.fill: parent
        visible: bd.style === "stars"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#03020a" }
                GradientStop { position: 1.0; color: Qt.darker(bd.bg, 1.6) }
            }
        }
        Canvas {
            id: warp
            anchors.fill: parent
            property var pts: []
            property bool on: bd.style === "stars"
            renderStrategy: Canvas.Cooperative
            function seed() {
                const a = []
                for (let i = 0; i < 260; i++) a.push({ x: Math.random() * 2 - 1, y: Math.random() * 2 - 1, z: Math.random() })
                pts = a
            }
            onOnChanged: if (on) { seed(); requestPaint() }
            onWidthChanged: requestPaint()
            onPaint: {
                const g = getContext("2d")
                g.reset()
                const cx = width / 2, cy = height * 0.42, f = Math.max(width, height) * 0.5
                for (const p of pts) {
                    const z = Math.max(0.02, p.z)
                    const sx = cx + p.x / z * f * 0.5, sy = cy + p.y / z * f * 0.5
                    if (sx < -10 || sx > width + 10 || sy < -10 || sy > height + 10) continue
                    const pz = Math.min(1, z + 0.035)
                    const tx = cx + p.x / pz * f * 0.5, ty = cy + p.y / pz * f * 0.5
                    const a = Math.min(1, (1 - z) * 1.4)
                    g.strokeStyle = "rgba(235,240,255," + a.toFixed(3) + ")"
                    g.lineWidth = Math.max(0.6, (1 - z) * 2.6)
                    g.beginPath(); g.moveTo(tx, ty); g.lineTo(sx, sy); g.stroke()
                }
            }
            Timer {
                interval: 33; repeat: true; running: warp.on && bd.moving
                onTriggered: {
                    for (const p of warp.pts) {
                        p.z -= 0.0045
                        if (p.z <= 0.02) { p.x = Math.random() * 2 - 1; p.y = Math.random() * 2 - 1; p.z = 1 }
                    }
                    warp.requestPaint()
                }
            }
            Component.onCompleted: if (on) seed()
        }
    }

    // ---- waves: the sea at night ----------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: bd.style === "waves"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#060b1f" }
                GradientStop { position: 0.5; color: "#13244a" }
                GradientStop { position: 0.62; color: "#2a3f6e" }
                GradientStop { position: 1.0; color: "#0a1430" }
            }
        }
        Stars { anchors.fill: parent; count: 90; upTo: 0.5; twinkle: bd.moving && bd.style === "waves" }
        Rectangle {          // the moon and its glow
            x: bd.width * 0.72; y: bd.height * 0.16
            width: bd.height * 0.11; height: width; radius: width / 2
            color: "#f4f1ff"
            Rectangle { anchors.centerIn: parent; width: parent.width * 3.4; height: width; radius: width / 2; color: "#c9d6ff"; opacity: 0.08; z: -1 }
            Rectangle { anchors.centerIn: parent; width: parent.width * 1.9; height: width; radius: width / 2; color: "#c9d6ff"; opacity: 0.1; z: -1 }
        }
        Canvas {
            id: sea
            anchors.fill: parent
            property real t: 0
            property bool on: bd.style === "waves"
            renderStrategy: Canvas.Cooperative
            onTChanged: requestPaint(); onWidthChanged: requestPaint(); onOnChanged: requestPaint()
            onPaint: {
                const g = getContext("2d")
                g.reset()
                const H = height, W = width
                const layers = [
                    { y: 0.60, a: 0.012, k: 1.6, s: 0.35, c: "rgba(40,62,112,0.95)" },
                    { y: 0.66, a: 0.016, k: 2.3, s: -0.5, c: "rgba(28,46,92,0.95)" },
                    { y: 0.74, a: 0.022, k: 1.9, s: 0.7, c: "rgba(18,32,72,0.97)" },
                    { y: 0.84, a: 0.028, k: 2.8, s: -0.9, c: "rgba(10,20,50,1)" }]
                for (const L of layers) {
                    g.beginPath(); g.moveTo(0, H)
                    for (let x = 0; x <= W; x += 16) {
                        const p = x / W * Math.PI * 2
                        const y = H * (L.y + L.a * Math.sin(p * L.k + t * L.s) + L.a * 0.5 * Math.sin(p * L.k * 2.3 - t * L.s * 1.3))
                        g.lineTo(x, y)
                    }
                    g.lineTo(W, H); g.closePath()
                    g.fillStyle = L.c; g.fill()
                }
                // the moon's path on the water
                for (let i = 0; i < 14; i++) {
                    const yy = H * (0.62 + i * 0.025), ww = W * (0.05 + i * 0.006) * (0.75 + 0.25 * Math.sin(t * 1.4 + i))
                    g.fillStyle = "rgba(230,236,255," + (0.28 - i * 0.017).toFixed(3) + ")"
                    g.fillRect(W * 0.72 + H * 0.055 - ww / 2, yy, ww, 2)
                }
            }
            Timer { interval: 40; repeat: true; running: sea.on && bd.moving; onTriggered: sea.t += 0.04 }
        }
    }

    // ---- glow: theme colours drifting -----------------------------------------------------
    Item {
        anchors.fill: parent
        visible: bd.style === "glow"
        Rectangle { anchors.fill: parent; color: Qt.darker(bd.bg, 1.25) }
        Item {
            id: lamps
            anchors.fill: parent
            Repeater {
                model: [
                    { c: bd.accent, x: 0.05, y: 0.05, s: 0.9, d: 23000 },
                    { c: bd.theme && bd.theme.dock ? bd.theme.dock.launcherTile || "#6b8cff" : "#6b8cff", x: 0.5, y: -0.1, s: 0.85, d: 29000 },
                    { c: bd.theme ? bd.theme.sun || "#ffb347" : "#ffb347", x: 0.35, y: 0.45, s: 0.8, d: 26000 },
                    { c: Qt.lighter(bd.accent, 1.4), x: 0.7, y: 0.5, s: 0.65, d: 31000 },
                    { c: "#c58ad6", x: -0.05, y: 0.55, s: 0.7, d: 27000 }]
                SoftBlob {
                    required property var modelData
                    width: bd.height * modelData.s; height: width
                    x: bd.width * modelData.x; y: bd.height * modelData.y
                    color: modelData.c; opacity: 0.7
                    SequentialAnimation on x {
                        running: bd.moving && bd.style === "glow"; loops: Animation.Infinite
                        NumberAnimation { to: bd.width * (modelData.x + 0.14); duration: modelData.d; easing.type: Easing.InOutSine }
                        NumberAnimation { to: bd.width * (modelData.x - 0.06); duration: modelData.d; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on y {
                        running: bd.moving && bd.style === "glow"; loops: Animation.Infinite
                        NumberAnimation { to: bd.height * (modelData.y - 0.1); duration: modelData.d * 1.3; easing.type: Easing.InOutSine }
                        NumberAnimation { to: bd.height * (modelData.y + 0.08); duration: modelData.d * 1.3; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Rectangle {          // fine grain, like frosted glass
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.05) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.35) }
            }
        }
    }

    // ---- photos: one after another, drifting --------------------------------------------
    Item {
        id: ph
        anchors.fill: parent
        visible: bd.style === "photos"
        Rectangle { anchors.fill: parent; color: "#08070d" }
        FolderListModel {
            id: pics
            folder: bd.style === "photos" && bd.photos ? "file://" + bd.photos : ""
            nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG"]
            showDirs: false
            onCountChanged: if (count > 0 && !pa.source.toString()) pa.source = get(Math.floor(Math.random() * count), "fileUrl")
        }
        property bool flip: false
        Image { id: pa; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(1920, 1080)
                opacity: ph.flip ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 1600 } }
                scale: ph.flip ? 1.0 : 1.08; Behavior on scale { enabled: bd.moving; NumberAnimation { duration: 14000 } } }
        Image { id: pb; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(1920, 1080)
                opacity: ph.flip ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 1600 } }
                scale: ph.flip ? 1.08 : 1.0; Behavior on scale { enabled: bd.moving; NumberAnimation { duration: 14000 } } }
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.28 }
        Timer {
            interval: 12000; repeat: true; running: bd.style === "photos" && bd.running && pics.count > 1
            onTriggered: {
                const url = pics.get(Math.floor(Math.random() * pics.count), "fileUrl")
                if (ph.flip) pa.source = url; else pb.source = url
                ph.flip = !ph.flip
            }
        }
        Text {
            visible: pics.count === 0
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.12
            text: bd.photos; color: Qt.rgba(1, 1, 1, 0.3); font.family: "Inter"; font.pixelSize: 13
        }
    }

    // ---- small pieces used above -------------------------------------------------------------
    component Stars: Item {
        id: st
        property int count: 100
        property real upTo: 0.6             // stars only above this share of the height
        property bool twinkle: false
        Repeater {
            model: st.count
            Rectangle {
                required property int index
                readonly property real r1: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1
                readonly property real r2: Math.abs(Math.sin(index * 78.233) * 12543.123) % 1
                x: r1 * st.width; y: r2 * st.height * st.upTo
                width: 1.2 + (index % 3) * 0.6; height: width; radius: width / 2
                color: "white"
                opacity: 0.25 + 0.55 * ((index * 7) % 10) / 10
                SequentialAnimation on opacity {
                    running: st.twinkle && index % 4 === 0; loops: Animation.Infinite
                    PauseAnimation { duration: 300 * (index % 9) }
                    NumberAnimation { to: 0.1; duration: 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.8; duration: 1800; easing.type: Easing.InOutSine }
                }
            }
        }
    }
    component Mountains: Item {
        id: mt
        property color far: "#1b1638"
        property color near: "#0b0920"
        Item {
            width: 1000; height: 400; y: mt.height - height * mt.height / 1000
            transform: Scale { xScale: mt.width / 1000; yScale: mt.height / 1000 }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 0; strokeColor: "transparent"; fillColor: mt.far
                    startX: 0; startY: 250
                    PathLine { x: 120; y: 170 } PathLine { x: 210; y: 230 } PathLine { x: 330; y: 120 }
                    PathLine { x: 450; y: 220 } PathLine { x: 560; y: 160 } PathLine { x: 700; y: 240 }
                    PathLine { x: 820; y: 140 } PathLine { x: 1000; y: 230 } PathLine { x: 1000; y: 400 } PathLine { x: 0; y: 400 }
                }
                ShapePath {
                    strokeWidth: 0; strokeColor: "transparent"; fillColor: mt.near
                    startX: 0; startY: 320
                    PathQuad { x: 260; y: 300; controlX: 120; controlY: 270 }
                    PathQuad { x: 600; y: 310; controlX: 430; controlY: 340 }
                    PathQuad { x: 1000; y: 290; controlX: 820; controlY: 260 }
                    PathLine { x: 1000; y: 400 } PathLine { x: 0; y: 400 }
                }
            }
        }
    }
    // a soft round glow, painted once (no shader effects, so it works on every graphics chip)
    component SoftBlob: Canvas {
        id: blob
        property color color: "white"
        property real stretch: 1          // > 1: a tall ribbon instead of a round glow
        onColorChanged: requestPaint()
        onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            const r = Math.min(width, height / stretch) / 2
            g.save()
            g.translate(width / 2, height / 2)
            g.scale(1, stretch)
            const grad = g.createRadialGradient(0, 0, 0, 0, 0, r)
            const c = blob.color
            grad.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.85))
            grad.addColorStop(0.45, Qt.rgba(c.r, c.g, c.b, 0.4))
            grad.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0))
            g.fillStyle = grad
            g.beginPath(); g.arc(0, 0, r, 0, 2 * Math.PI); g.fill()
            g.restore()
        }
    }
}
