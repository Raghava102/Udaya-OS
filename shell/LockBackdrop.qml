// What the lock screen shows behind the clock (Settings > Lock screen):
//   tahoe       your wallpaper, sharp, slowly breathing closer (the default, like a Mac)
//   reflection  the sunrise over water (drawn by LockScreen.qml itself)
//   desktop     your wallpaper, softly blurred, slowly drifting closer
//   sky         the living sky of your theme, following the real time of day
//   aurora      northern lights over the mountains
//   stars       flying through the stars
//   waves       the sea at night under the moon
//   glow        your theme's colours, drifting like lamps behind frosted glass
//   photos      your own photos (Pictures, or the folder you chose), one after another
//   fireflies   fireflies drifting over a dark valley
//   rain        rain running down a window, city lights behind it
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

    // ---- tahoe: the wallpaper as it is, very slowly coming closer -------------------------
    Image {
        anchors.fill: parent
        visible: bd.style === "tahoe" && bd.wallpaper !== ""
        source: bd.style === "tahoe" && bd.wallpaper ? "file://" + bd.wallpaper : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true; mipmap: true
        sourceSize: Qt.size(bd.width > 0 ? bd.width * 1.1 : 1920, bd.height > 0 ? bd.height * 1.1 : 1080)
        transformOrigin: Item.Center
        SequentialAnimation on scale {
            running: bd.moving && bd.style === "tahoe"; loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 1.045; duration: 45000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.045; to: 1.0; duration: 45000; easing.type: Easing.InOutSine }
        }
    }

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
        active: bd.style === "sky" || ((bd.style === "desktop" || bd.style === "tahoe") && bd.wallpaper === "")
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
        // curtains of light: each a band hanging from a slowly waving line, bright at the
        // bottom edge and fading upward, with fine vertical rays. Drawn at half size and
        // stretched, which softens it like real aurora.
        Canvas {
            id: curtains
            width: Math.ceil(bd.width / 2); height: Math.ceil(bd.height / 2)
            scale: 2; transformOrigin: Item.TopLeft; smooth: true
            property real t: 0
            property bool on: bd.style === "aurora"
            renderStrategy: Canvas.Cooperative
            onTChanged: requestPaint(); onOnChanged: requestPaint(); onWidthChanged: requestPaint()
            readonly property var bands: [
                { y: 0.46, a: 0.07, f: 2.2, s: 0.23, h: 0.34, c: [61, 255, 168], o: 0.55 },
                { y: 0.38, a: 0.06, f: 1.5, s: -0.17, h: 0.28, c: [47, 224, 208], o: 0.4 },
                { y: 0.30, a: 0.05, f: 2.9, s: 0.12, h: 0.22, c: [140, 110, 255], o: 0.32 }]
            onPaint: {
                const g = getContext("2d")
                g.reset()
                if (!on) return
                const W = width, H = height
                g.globalCompositeOperation = "lighter"
                for (const b of bands) {
                    const top = H * (b.y - b.h - b.a), bot = H * (b.y + b.a + 0.02)
                    const grad = g.createLinearGradient(0, top, 0, bot)
                    const rgb = b.c[0] + "," + b.c[1] + "," + b.c[2]
                    grad.addColorStop(0, "rgba(" + rgb + ",0)")
                    grad.addColorStop(0.55, "rgba(" + rgb + "," + (b.o * 0.35).toFixed(3) + ")")
                    grad.addColorStop(0.9, "rgba(" + rgb + "," + b.o.toFixed(3) + ")")
                    grad.addColorStop(1, "rgba(" + rgb + ",0)")
                    // the band
                    g.beginPath()
                    const step = 6, pts = []
                    for (let x = -step; x <= W + step; x += step) {
                        const p = x / W * Math.PI * 2
                        const y = H * (b.y + b.a * Math.sin(p * b.f + t * b.s) + b.a * 0.45 * Math.sin(p * b.f * 2.7 - t * b.s * 1.6))
                        pts.push([x, y])
                    }
                    g.moveTo(pts[0][0], pts[0][1])
                    for (const q of pts) g.lineTo(q[0], q[1])
                    for (let i = pts.length - 1; i >= 0; i--) {
                        const q = pts[i]
                        const tall = H * b.h * (0.75 + 0.25 * Math.sin(q[0] * 0.03 + t * 0.4))
                        g.lineTo(q[0], q[1] - tall)
                    }
                    g.closePath()
                    g.fillStyle = grad
                    g.fill()
                    // fine rays, brighter in places that drift along the band
                    g.strokeStyle = grad
                    g.lineWidth = 1.2
                    for (let i = 0; i < pts.length; i += 2) {
                        const q = pts[i]
                        const glow = 0.5 + 0.5 * Math.sin(q[0] * 0.07 - t * 0.9 + b.f)
                        if (glow < 0.55) continue
                        g.globalAlpha = (glow - 0.5) * 1.4
                        g.beginPath(); g.moveTo(q[0], q[1] + 2); g.lineTo(q[0], q[1] - H * b.h * 0.9); g.stroke()
                    }
                    g.globalAlpha = 1
                }
            }
            Timer { interval: 66; repeat: true; running: curtains.on && bd.moving; onTriggered: curtains.t += 0.066 }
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
        Rectangle { anchors.fill: parent; color: "#0c0a14" }
        Item {
            id: lamps
            anchors.fill: parent
            // five lamps in colours that go with your theme: its accent, and the accent
            // turned around the colour wheel each way, plus a deep violet and a teal
            readonly property real hue: Math.max(0, bd.accent.hslHue)
            function spin(d, sat, light) { return Qt.hsla(((hue + d) % 1 + 1) % 1, sat, light, 1) }
            Repeater {
                model: [
                    { c: lamps.spin(0, 0.85, 0.58), x: 0.02, y: 0.05, s: 0.95, d: 23000 },
                    { c: lamps.spin(0.11, 0.8, 0.6), x: 0.45, y: -0.12, s: 0.9, d: 29000 },
                    { c: lamps.spin(-0.12, 0.75, 0.55), x: 0.55, y: 0.42, s: 0.85, d: 26000 },
                    { c: Qt.hsla(0.74, 0.6, 0.45, 1), x: -0.1, y: 0.5, s: 0.85, d: 31000 },
                    { c: Qt.hsla(0.5, 0.65, 0.42, 1), x: 0.8, y: 0.1, s: 0.7, d: 27000 }]
                SoftBlob {
                    required property var modelData
                    width: bd.height * modelData.s; height: width
                    x: bd.width * modelData.x; y: bd.height * modelData.y
                    color: modelData.c; opacity: 0.85
                    SequentialAnimation on x {
                        running: bd.moving && bd.style === "glow" && bd.width > 0; loops: Animation.Infinite
                        NumberAnimation { to: bd.width * (modelData.x + 0.14); duration: modelData.d; easing.type: Easing.InOutSine }
                        NumberAnimation { to: bd.width * (modelData.x - 0.06); duration: modelData.d; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on y {
                        running: bd.moving && bd.style === "glow" && bd.width > 0; loops: Animation.Infinite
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

    // ---- fireflies over a dark valley ------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: bd.style === "fireflies"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#050a12" }
                GradientStop { position: 0.55; color: "#0b1a1f" }
                GradientStop { position: 1.0; color: "#08130f" }
            }
        }
        Stars { anchors.fill: parent; count: 60; upTo: 0.45; twinkle: bd.moving && bd.style === "fireflies" }
        Mountains { anchors.fill: parent; far: "#0c1d1c"; near: "#040b09" }
        Repeater {
            model: bd.style === "fireflies" ? 46 : 0
            Item {
                id: fly
                required property int index
                readonly property real r1: Math.abs(Math.sin(index * 91.7) * 4375.5) % 1
                readonly property real r2: Math.abs(Math.sin(index * 17.3) * 9121.1) % 1
                readonly property real r3: Math.abs(Math.sin(index * 53.9) * 2711.7) % 1
                width: 26 + r3 * 18; height: width
                x: bd.width * r1; y: bd.height * (0.45 + 0.5 * r2)
                SoftBlob { anchors.fill: parent; color: fly.r3 > 0.7 ? "#c8ff8a" : "#f3ff9a" }
                Rectangle { anchors.centerIn: parent; width: 3; height: 3; radius: 1.5; color: "#fbffd9" }
                opacity: 0.25 + 0.65 * r3
                SequentialAnimation on opacity {
                    running: bd.moving && bd.style === "fireflies" && bd.width > 0; loops: Animation.Infinite
                    PauseAnimation { duration: 400 + fly.r1 * 4000 }
                    NumberAnimation { to: 0.95; duration: 900 + fly.r2 * 900; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 300 + fly.r3 * 1400 }
                    NumberAnimation { to: 0.05; duration: 1400 + fly.r1 * 1200; easing.type: Easing.InOutSine }
                }
                SequentialAnimation on x {
                    running: bd.moving && bd.style === "fireflies" && bd.width > 0; loops: Animation.Infinite
                    NumberAnimation { to: bd.width * fly.r1 + 90 * (fly.r2 - 0.5) * 2; duration: 6000 + fly.r3 * 6000; easing.type: Easing.InOutSine }
                    NumberAnimation { to: bd.width * fly.r1; duration: 6000 + fly.r2 * 6000; easing.type: Easing.InOutSine }
                }
                SequentialAnimation on y {
                    running: bd.moving && bd.style === "fireflies" && bd.width > 0; loops: Animation.Infinite
                    NumberAnimation { to: bd.height * (0.45 + 0.5 * fly.r2) - 60 * fly.r3; duration: 5000 + fly.r1 * 5000; easing.type: Easing.InOutSine }
                    NumberAnimation { to: bd.height * (0.45 + 0.5 * fly.r2); duration: 5000 + fly.r3 * 5000; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // ---- rain on the window, the city behind it ---------------------------------------------
    Item {
        anchors.fill: parent
        visible: bd.style === "rain"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#0b1020" }
                GradientStop { position: 0.6; color: "#151a2e" }
                GradientStop { position: 1.0; color: "#1c1726" }
            }
        }
        // out-of-focus city lights
        Repeater {
            model: bd.style === "rain" ? 34 : 0
            SoftBlob {
                required property int index
                readonly property real r1: Math.abs(Math.sin(index * 33.1) * 7391.3) % 1
                readonly property real r2: Math.abs(Math.sin(index * 71.9) * 1931.7) % 1
                width: bd.height * (0.05 + 0.12 * r2); height: width
                x: bd.width * r1 - width / 2; y: bd.height * (0.35 + 0.5 * Math.abs(Math.sin(index * 5.3))) - height / 2
                color: ["#ffb35c", "#ff7a59", "#ffd88a", "#7fb4ff", "#ff5c8a", "#9bf0ff"][index % 6]
                opacity: 0.35 + 0.4 * r1
            }
        }
        Canvas {
            id: rain
            anchors.fill: parent
            property real t: 0
            property bool on: bd.style === "rain"
            property var drops: []
            renderStrategy: Canvas.Cooperative
            function seed() {
                const a = []
                for (let i = 0; i < 70; i++) a.push({ x: Math.random(), y: Math.random(), r: 1.5 + Math.random() * 3.5, v: 0 })
                drops = a
            }
            onOnChanged: if (on) { seed(); requestPaint() }
            onTChanged: requestPaint(); onWidthChanged: requestPaint()
            onPaint: {
                const g = getContext("2d")
                g.reset()
                if (!on) return
                const W = width, H = height
                // streaks falling past the glass
                g.strokeStyle = "rgba(200,215,255,0.16)"; g.lineWidth = 1
                for (let i = 0; i < 140; i++) {
                    const sx = (i * 137.3 % 1000) / 1000 * W + (t * 40) % 30
                    const sy = ((i * 71.7 % 1000) / 1000 * H + t * 900 * (0.7 + (i % 5) * 0.08)) % (H + 80) - 40
                    g.beginPath(); g.moveTo(sx, sy); g.lineTo(sx - 4, sy + 26 + (i % 4) * 8); g.stroke()
                }
                // drops on the glass: a light rim and a bright spot
                for (const d of drops) {
                    const x = d.x * W, y = d.y * H
                    g.fillStyle = "rgba(12,16,30,0.35)"
                    g.beginPath(); g.arc(x, y, d.r, 0, 2 * Math.PI); g.fill()
                    g.strokeStyle = "rgba(220,230,255,0.35)"; g.lineWidth = 0.8
                    g.beginPath(); g.arc(x, y, d.r, 0.2 * Math.PI, 1.1 * Math.PI); g.stroke()
                    g.fillStyle = "rgba(255,255,255,0.7)"
                    g.beginPath(); g.arc(x - d.r * 0.35, y - d.r * 0.35, Math.max(0.6, d.r * 0.22), 0, 2 * Math.PI); g.fill()
                    if (d.v > 0) {      // a running drop leaves a faint trail
                        g.strokeStyle = "rgba(200,215,255,0.12)"; g.lineWidth = d.r * 0.8
                        g.beginPath(); g.moveTo(x, y - d.r); g.lineTo(x, y - d.r - 40); g.stroke()
                    }
                }
            }
            Timer {
                interval: 50; repeat: true; running: rain.on && bd.moving
                onTriggered: {
                    rain.t += 0.05
                    for (const d of rain.drops) {
                        if (d.v === 0 && Math.random() < 0.004) d.v = 0.002 + Math.random() * 0.004
                        if (d.v > 0) { d.y += d.v; d.v *= 1.03 }
                        if (d.y > 1.05) { d.x = Math.random(); d.y = Math.random() * 0.3; d.v = 0; d.r = 1.5 + Math.random() * 3.5 }
                    }
                }
            }
            Component.onCompleted: if (on) seed()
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
