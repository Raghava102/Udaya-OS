// The Control Center, laid out like a Mac's (macOS 26): one glass panel under the top bar,
// on the right, made of controls you choose (controls.js). Edit Controls, like a Mac:
// the tiles jiggle, − takes one away, a click picks its size, drag to move it, and the
// Controls gallery on the left adds more, to the Control Center or to the menu bar.
// The layout lives in ~/.config/udaya/control-center.json (shell.qml reads and writes it).
import QtQuick
import "icons.js" as Ic
import "controls.js" as K

Item {
    id: cc
    property string userName: ""
    property string face: ""
    property date now: new Date()
    property var theme: null
    property var tr: function (k) { return k }
    property var loc: Qt.locale()
    property bool lite: false
    property real brightness: -1
    property real volume: 0.5
    property bool muted: false
    property var media: null                // { title, artist, playing, art }
    property var layout: K.DEFAULT          // [{ id, size }]
    property var bar: []                    // control ids in the menu bar
    property var states: ({})               // id -> { on, sub, hidden }

    signal hit(string id)                   // click a control
    signal more(string id)                  // the words of a pill: its menu
    signal setBrightness(real v)
    signal setVolume(real v)
    signal media_(string what)
    signal action(string what)              // menu:sound | ...
    signal saveLayout(var items, var barIds)
    signal closed()

    property string phase: "hidden"
    property bool editing: false
    property string sel: ""
    property bool gallery: false
    property var work: []                   // the layout being edited
    property var workBar: []
    readonly property var items: editing ? work : layout

    readonly property bool light: theme ? theme.dark === false : false
    readonly property color ink: light ? "#1d1d1f" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }
    readonly property color glass: lite ? (light ? "#f2f2f4" : "#28282c") : (light ? Qt.rgba(0.965, 0.965, 0.972, 0.74) : Qt.rgba(0.15, 0.15, 0.165, 0.62))
    readonly property color tile: light ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.1)
    readonly property color tileHover: light ? Qt.rgba(0, 0, 0, 0.1) : Qt.rgba(1, 1, 1, 0.16)
    readonly property color blue: "#0a7aff"

    function name(id) { return cc.tr("ctl_" + id) }
    function st(id) { return cc.states[id] || { on: false, sub: "" } }

    function open() { phase = "open"; editing = false; gallery = false; if (lite) { panel.opacity = 1; panel.scale = 1; return } openFx.restart() }
    function close() {
        if (phase !== "open") return
        if (editing) done()
        phase = "closing"
        if (lite) { phase = "hidden"; closed(); return }
        closeFx.restart()
    }
    // ---- editing
    function edit() { work = layout.slice(); workBar = bar.slice(); sel = work.length ? work[0].id : ""; editing = true; gallery = true }
    function done() { saveLayout(work, workBar); editing = false; gallery = false }
    function reset() { work = K.DEFAULT.slice(); workBar = []; sel = "wifi" }
    function remove(id) { work = work.filter(t => t.id !== id); if (sel === id) sel = work.length ? work[0].id : "" }
    function setSize(id, size) { work = work.map(t => t.id === id ? { id: t.id, size: size } : t) }
    function add(id, toBar) {
        if (toBar) { if (workBar.indexOf(id) < 0) workBar = workBar.concat([id]); return }
        if (work.some(t => t.id === id)) return
        work = work.concat([{ id: id, size: K.BY[id].size }]); sel = id
    }
    function unbar(id) { workBar = workBar.filter(b => b !== id) }
    function moveTo(id, index) {
        const t = work.find(x => x.id === id); if (!t) return
        const rest = work.filter(x => x.id !== id)
        rest.splice(Math.max(0, Math.min(rest.length, index)), 0, t)
        work = rest
    }

    ParallelAnimation {
        id: openFx
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "scale"; from: 0.94; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
    }
    SequentialAnimation {
        id: closeFx
        ParallelAnimation {
            NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "scale"; to: 0.96; duration: 140; easing.type: Easing.InCubic }
        }
        ScriptAction { script: { cc.phase = "hidden"; cc.closed() } }
    }

    MouseArea { anchors.fill: parent; onClicked: cc.close() }

    readonly property int pad: 14
    readonly property int gap: 12
    readonly property int rowH: 60
    readonly property real cell: (panel.width - 2 * pad - 3 * gap) / 4
    readonly property var placed: K.place(items.filter(t => K.BY[t.id] && !(st(t.id).hidden && !editing)))
    readonly property var shownItems: items.filter(t => K.BY[t.id] && !(st(t.id).hidden && !editing))

    Rectangle {
        id: panel
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.top: parent.top; anchors.topMargin: 38
        width: 344
        // a long Control Center scrolls instead of running off the screen
        height: Math.min(body.implicitHeight + 2 * cc.pad, cc.height - 50)
        radius: 30
        color: cc.glass
        border.color: cc.light ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.16)
        transformOrigin: Item.TopRight
        opacity: 0; scale: 0.94
        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }
        Rectangle { x: 30; y: 1; width: parent.width - 60; height: 1; color: Qt.rgba(1, 1, 1, cc.light ? 0.9 : 0.22) }

        Flickable {
            id: scroller
            // a little room inside the clip for the − badges at the tiles' corners
            anchors.fill: parent; anchors.margins: 4
            contentHeight: body.implicitHeight + 2 * (cc.pad - 4)
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
        Column {
            id: body
            x: cc.pad - 4; y: cc.pad - 4
            width: scroller.width - 2 * (cc.pad - 4)
            spacing: cc.gap

            // the tiles
            Item {
                id: grid
                width: parent.width
                height: Math.max(cc.rowH, cc.placed.rows * cc.rowH + Math.max(0, cc.placed.rows - 1) * cc.gap)
                Repeater {
                    model: cc.shownItems
                    Tile {
                        required property var modelData
                        required property int index
                        cid: modelData.id; size: modelData.size
                        idx: index
                        cellX: cc.placed.cells[index] ? cc.placed.cells[index].col : 0
                        cellY: cc.placed.cells[index] ? cc.placed.cells[index].row : 0
                        spanW: cc.placed.cells[index] ? cc.placed.cells[index].w : 1
                        spanH: cc.placed.cells[index] ? cc.placed.cells[index].h : 1
                    }
                }
            }

            // editing: the size of the picked control
            Rectangle {
                visible: cc.editing && cc.sel !== ""
                width: parent.width; height: 78; radius: 18
                color: cc.tile
                Text { x: 12; y: 9; text: cc.tr("ce_size").replace("{name}", cc.name(cc.sel)); color: cc.ink_(0.7); font.family: "Inter"; font.pixelSize: 12 }
                Row {
                    x: 10; y: 30; spacing: 6
                    Repeater {
                        model: cc.sel && K.BY[cc.sel] ? K.BY[cc.sel].sizes.split("") : []
                        Rectangle {
                            required property var modelData
                            readonly property bool on: (cc.work.find(t => t.id === cc.sel) || {}).size === modelData
                            width: (panel.width - 2 * cc.pad - 20 - 18) / 4; height: 40; radius: 10
                            color: on ? cc.blue : (szM.containsMouse ? cc.tileHover : cc.ink_(0.06))
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter; y: 6
                                width: modelData === "s" ? 12 : modelData === "x" ? 34 : 24
                                height: modelData === "l" ? 16 : 10; radius: 3
                                color: parent.on ? "#ffffff" : cc.ink_(0.7)
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 3
                                   text: cc.tr("ce_sz_" + modelData); font.family: "Inter"; font.pixelSize: 10
                                   color: parent.on ? "#ffffff" : cc.ink_(0.8) }
                            MouseArea { id: szM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.setSize(cc.sel, modelData) }
                        }
                    }
                }
            }

            // Edit Controls | Reset + Done
            Item {
                width: parent.width; height: 28
                Rectangle {
                    visible: !cc.editing
                    anchors.centerIn: parent
                    width: edT.implicitWidth + 26; height: 26; radius: 13
                    color: edM.containsMouse ? cc.tileHover : cc.tile
                    Text { id: edT; anchors.centerIn: parent; text: cc.tr("cc_edit"); color: cc.ink_(0.8); font.family: "Inter"; font.pixelSize: 12 }
                    MouseArea { id: edM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.edit() }
                }
                Row {
                    visible: cc.editing
                    anchors.centerIn: parent; spacing: 8
                    Btn { text: cc.tr("ce_reset"); onHit: cc.reset() }
                    Btn { text: cc.gallery ? cc.tr("ce_hide") : cc.tr("ce_add"); onHit: cc.gallery = !cc.gallery }
                    Btn { text: cc.tr("ce_done"); primary: true; onHit: cc.done() }
                }
            }
        }
        }
    }

    // ---- the Controls gallery, to the left of the panel
    Rectangle {
        id: gal
        visible: cc.editing && cc.gallery
        anchors.right: panel.left; anchors.rightMargin: 14
        anchors.top: panel.top
        width: Math.min(760, panel.x - 30)
        height: Math.min(cc.height - 70, 720)
        radius: 26
        color: cc.lite ? (cc.light ? "#f2f2f4" : "#202024") : (cc.light ? Qt.rgba(0.965, 0.965, 0.972, 0.86) : Qt.rgba(0.125, 0.125, 0.14, 0.86))
        border.color: cc.light ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.14)
        clip: true
        MouseArea { anchors.fill: parent }
        property string cat: "all"
        property bool toBar: false
        property string q: ""

        // categories
        Rectangle {
            id: side
            width: 190; height: parent.height
            color: cc.ink_(0.04)
            Column {
                x: 10; y: 16; width: parent.width - 20; spacing: 2
                Text { leftPadding: 8; bottomPadding: 10; text: cc.tr("ce_controls"); color: cc.ink; font.family: "Inter"; font.pixelSize: 20; font.weight: Font.DemiBold }
                Repeater {
                    model: ["all"].concat(K.CATS)
                    Rectangle {
                        required property var modelData
                        readonly property bool on: gal.cat === modelData
                        width: parent.width; height: 32; radius: 8
                        color: on ? cc.blue : (ctM.containsMouse ? cc.tileHover : "transparent")
                        Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: cc.tr("ce_cat_" + modelData)
                               color: parent.on ? "#ffffff" : cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: parent.on ? Font.DemiBold : Font.Normal }
                        Text { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                               text: modelData === "all" ? K.LIST.length : K.LIST.filter(r => r[1] === modelData).length
                               color: parent.on ? "#ffffff" : cc.ink_(0.5); font.family: "Inter"; font.pixelSize: 12 }
                        MouseArea { id: ctM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: gal.cat = modelData }
                    }
                }
            }
        }
        // search + where to add
        Item {
            id: head
            x: side.width + 20; y: 16; width: gal.width - side.width - 40; height: 76
            Text { text: cc.tr("ce_sub"); color: cc.ink_(0.65); font.family: "Inter"; font.pixelSize: 13; y: 8
                   width: parent.width - 214; elide: Text.ElideRight }
            Rectangle {
                anchors.right: parent.right; width: 200; height: 32; radius: 16; color: cc.ink_(0.08)
                LineIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; d: Ic.I.search; color: cc.ink_(0.6) }
                TextInput {
                    id: qIn
                    x: 30; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter
                    color: cc.ink; font.family: "Inter"; font.pixelSize: 13; clip: true
                    onTextChanged: gal.q = text.toLowerCase()
                    Text { visible: !qIn.text; text: cc.tr("ce_search"); color: cc.ink_(0.45); font: qIn.font }
                }
            }
            Row {
                y: 44; spacing: 8
                Text { anchors.verticalCenter: parent.verticalCenter; text: cc.tr("ce_addto"); color: cc.ink_(0.6); font.family: "Inter"; font.pixelSize: 12 }
                Rectangle {
                    width: segRow.implicitWidth + 6; height: 28; radius: 9; color: cc.ink_(0.08)
                    Row {
                        id: segRow; x: 3; y: 3; spacing: 0
                        Repeater {
                            model: [false, true]
                            Rectangle {
                                required property var modelData
                                width: segT.implicitWidth + 22; height: 22; radius: 7
                                color: gal.toBar === modelData ? cc.blue : "transparent"
                                Text { id: segT; anchors.centerIn: parent; text: cc.tr(modelData ? "ce_menubar" : "ce_cc")
                                       color: gal.toBar === modelData ? "#ffffff" : cc.ink; font.family: "Inter"; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: gal.toBar = modelData }
                            }
                        }
                    }
                }
            }
        }
        // the cards
        Flickable {
            x: side.width + 20; y: head.y + head.height + 6
            width: gal.width - side.width - 40; height: gal.height - y - 16
            contentHeight: cards.height; clip: true
            boundsBehavior: Flickable.StopAtBounds
            Grid {
                id: cards
                width: parent.width; columns: Math.max(2, Math.min(5, Math.floor((parent.width + 10) / 140))); columnSpacing: 10; rowSpacing: 10
                Repeater {
                    model: K.LIST.filter(r => (gal.cat === "all" || r[1] === gal.cat)
                                              && (!gal.q || cc.name(r[0]).toLowerCase().indexOf(gal.q) >= 0 || r[0].indexOf(gal.q) >= 0))
                    Rectangle {
                        required property var modelData
                        readonly property string cid: modelData[0]
                        readonly property bool added: gal.toBar ? cc.workBar.indexOf(cid) >= 0 : cc.work.some(t => t.id === cid)
                        width: (cards.width - (cards.columns - 1) * 10) / cards.columns; height: 150; radius: 16
                        color: cc.ink_(0.06); border.color: cc.ink_(0.05)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter; y: 14
                            width: 44; height: 44; radius: 22; color: K.BY[parent.cid].color
                            LineIcon { anchors.centerIn: parent; width: 21; height: 21; d: K.BY[parent.parent.cid].d; color: "#ffffff"; stroke: 2 }
                        }
                        Text { y: 66; width: parent.width - 12; x: 6; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                               text: cc.name(parent.cid); color: cc.ink; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.Medium }
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                            width: adT.implicitWidth + 24; height: 26; radius: 13
                            color: parent.added ? "transparent" : (adM.containsMouse ? "#3395ff" : cc.blue)
                            Text { id: adT; anchors.centerIn: parent; text: parent.parent.added ? "✓ " + cc.tr("ce_added") : "+ " + cc.tr("ce_addone")
                                   color: parent.parent.added ? "#30d158" : "#ffffff"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                            MouseArea { id: adM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: parent.parent.added ? (gal.toBar ? cc.unbar(parent.parent.cid) : cc.remove(parent.parent.cid)) : cc.add(parent.parent.cid, gal.toBar) }
                        }
                    }
                }
            }
        }
    }

    // ---- one control
    component Tile: Item {
        id: t
        property string cid: ""
        property string size: "s"
        property int idx: 0
        property int cellX: 0
        property int cellY: 0
        property int spanW: 1
        property int spanH: 1
        readonly property var def: K.BY[cid] || { kind: "action", color: cc.blue, d: "" }
        readonly property var s: cc.st(cid)
        readonly property bool picked: cc.editing && cc.sel === cid
        x: cellX * (cc.cell + cc.gap)
        y: cellY * (cc.rowH + cc.gap)
        width: spanW * cc.cell + (spanW - 1) * cc.gap
        height: spanH * cc.rowH + (spanH - 1) * cc.gap
        Behavior on x { enabled: !dragArea.drag.active; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !dragArea.drag.active; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        z: dragArea.drag.active ? 10 : 1

        // jiggle while editing, like a Mac
        rotation: 0
        SequentialAnimation on rotation {
            running: cc.editing && !dragArea.drag.active && !cc.lite
            loops: Animation.Infinite
            NumberAnimation { to: t.spanW > 1 ? -0.6 : -1.4; duration: 140 + (t.idx % 3) * 20 }
            NumberAnimation { to: t.spanW > 1 ? 0.6 : 1.4; duration: 140 + (t.idx % 3) * 20 }
            onRunningChanged: if (!running) t.rotation = 0
        }

        readonly property bool round: size === "s"
        readonly property color fill: def.kind === "toggle" && s.on && round ? def.color : (area.containsMouse && !cc.editing ? cc.tileHover : cc.tile)

        Rectangle {
            id: face
            anchors.centerIn: parent
            width: t.round ? Math.min(60, t.width) : t.width
            height: t.round ? 60 : t.height
            radius: t.round ? 30 : (t.spanH > 1 ? 26 : 30)
            color: t.fill
            border.width: t.picked ? 2 : 0; border.color: cc.blue
            Behavior on color { ColorAnimation { duration: 160 } }
            scale: area.pressed && !cc.editing ? 0.95 : 1
            Behavior on scale { NumberAnimation { duration: 100 } }

            // small: just the icon
            LineIcon { visible: t.round && t.def.kind !== "slider"; anchors.centerIn: parent; width: 22; height: 22; d: t.def.d; stroke: 2
                       color: t.def.kind === "toggle" && t.s.on ? "#ffffff" : cc.ink }

            // wide / large: a round orb and the words
            Rectangle {
                id: orb
                visible: !t.round && t.def.kind !== "slider" && t.def.kind !== "music"
                x: 10; y: t.spanH > 1 ? 12 : (parent.height - height) / 2
                width: 40; height: 40; radius: 20
                color: t.s.on ? (t.def.kind === "pill" ? "#ffffff" : t.def.color) : cc.ink_(cc.light ? 0.1 : 0.18)
                Behavior on color { ColorAnimation { duration: 180 } }
                LineIcon { anchors.centerIn: parent; width: 20; height: 20; d: t.def.d; stroke: 2.1
                           color: t.s.on ? (t.def.kind === "pill" ? t.def.color : "#ffffff") : cc.ink }
                MouseArea { anchors.fill: parent; enabled: !cc.editing && t.def.kind === "pill"; cursorShape: Qt.PointingHandCursor; onClicked: cc.hit(t.cid) }
            }
            Column {
                visible: orb.visible
                x: t.spanH > 1 ? 12 : orb.x + orb.width + 9
                width: parent.width - x - 10
                y: t.spanH > 1 ? parent.height - height - 12 : (parent.height - height) / 2
                Text { width: parent.width; text: cc.name(t.cid); color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                       elide: Text.ElideRight; wrapMode: Text.WordWrap; maximumLineCount: t.s.sub ? 1 : 2 }
                Text { visible: !!t.s.sub; width: parent.width; elide: Text.ElideRight; text: t.s.sub || ""; color: cc.ink_(0.62); font.family: "Inter"; font.pixelSize: 12 }
            }

            // sliders: Display and Sound
            Text { visible: t.def.kind === "slider" && t.size === "x"; x: 14; y: 7; text: cc.name(t.cid); color: cc.ink
                   font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
            MacSlider {
                visible: t.def.kind === "slider"
                x: 12; width: parent.width - 24 - (t.cid === "sound" && t.size === "x" ? 36 : 0)
                y: t.size === "x" ? 27 : (parent.height - height) / 2
                height: t.size === "x" ? 26 : 28
                enabled: !cc.editing
                value: t.cid === "sound" ? (cc.muted ? 0 : cc.volume) : Math.max(0, cc.brightness)
                icon: t.cid === "sound" ? (cc.muted ? Ic.I.mute : Ic.I.volume) : Ic.I.sun
                ink: cc.ink; light: cc.light
                onMoved: (v) => t.cid === "sound" ? cc.setVolume(v) : cc.setBrightness(Math.max(0.03, v))
            }
            Rectangle {
                visible: t.cid === "sound" && t.size === "x"
                anchors.right: parent.right; anchors.rightMargin: 10; y: 25
                width: 30; height: 30; radius: 15
                color: outM.containsMouse ? cc.tileHover : cc.ink_(0.14)
                LineIcon { anchors.centerIn: parent; width: 16; height: 16; d: "M5 17a8 8 0 1 1 14 0M8.5 15a4 4 0 1 1 7 0M12 14v7"; color: cc.ink }
                MouseArea { id: outM; anchors.fill: parent; hoverEnabled: true; enabled: !cc.editing; cursorShape: Qt.PointingHandCursor; onClicked: cc.action("menu:sound") }
            }

            // Now Playing
            Item {
                visible: t.def.kind === "music"
                anchors.fill: parent
                Rectangle {
                    id: art
                    x: 12; y: t.spanH > 1 ? 14 : (parent.height - height) / 2
                    width: t.spanH > 1 ? 44 : 38; height: width; radius: 9; clip: true
                    color: cc.ink_(0.12)
                    Image { anchors.fill: parent; source: cc.media && cc.media.art ? cc.media.art : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                    LineIcon { visible: !(cc.media && cc.media.art); anchors.centerIn: parent; width: 18; height: 18; d: K.P.music; color: cc.ink_(0.6) }
                }
                Column {
                    x: t.spanH > 1 ? 14 : art.x + art.width + 10
                    y: t.spanH > 1 ? parent.height - height - 12 : (parent.height - height) / 2
                    width: parent.width - x - (t.spanH > 1 ? 14 : (t.size === "x" ? 106 : 76)); spacing: 1
                    visible: width > 44
                    Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? (cc.media.title || "") : cc.tr("cc_notplaying")
                           color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text { width: parent.width; elide: Text.ElideRight; visible: text !== ""; text: cc.media ? (cc.media.artist || "") : ""
                           color: cc.ink_(0.6); font.family: "Inter"; font.pixelSize: 12 }
                    Row {
                        visible: t.spanH > 1
                        topPadding: 6; spacing: 18; opacity: cc.media ? 1 : 0.45
                        Repeater { model: ["previous", "toggle", "next"]; MediaBtn { required property var modelData; what: modelData } }
                    }
                }
                Row {
                    visible: t.spanH === 1
                    anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                    spacing: 14; opacity: cc.media ? 1 : 0.45
                    Repeater { model: t.size === "x" ? ["previous", "toggle", "next"] : ["toggle", "next"]; MediaBtn { required property var modelData; what: modelData } }
                }
            }

            MouseArea {
                id: area
                anchors.fill: parent
                z: -1
                hoverEnabled: true
                enabled: t.def.kind !== "slider" || cc.editing
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (cc.editing) { cc.sel = t.cid; return }
                    if (t.def.kind === "pill") cc.more(t.cid)
                    else if (t.def.kind !== "music") cc.hit(t.cid)
                }
            }
        }
        // editing: drag to move
        MouseArea {
            id: dragArea
            anchors.fill: parent
            visible: cc.editing
            drag.target: cc.editing ? t : null
            drag.threshold: 8
            preventStealing: true
            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onClicked: cc.sel = t.cid
            onReleased: {
                if (!drag.active) return
                // the tile under the middle of this one takes this place
                const cx = t.x + t.width / 2, cy = t.y + t.height / 2
                const col = Math.max(0, Math.min(3, Math.floor(cx / (cc.cell + cc.gap))))
                const row = Math.max(0, Math.floor(cy / (cc.rowH + cc.gap)))
                let to = cc.work.length - 1
                for (let i = 0; i < cc.placed.cells.length; i++) {
                    const c = cc.placed.cells[i]
                    if (row < c.row + c.h && (row < c.row || col < c.col + c.w)) { to = i; break }
                }
                cc.sel = t.cid
                cc.moveTo(t.cid, to)
                t.x = Qt.binding(() => t.cellX * (cc.cell + cc.gap)); t.y = Qt.binding(() => t.cellY * (cc.rowH + cc.gap))
            }
        }
        // − takes it away
        Rectangle {
            visible: cc.editing
            x: -7; y: t.round ? (t.height - 60) / 2 - 7 : -7
            width: 22; height: 22; radius: 11
            color: rmM.containsMouse ? "#a1a1a6" : "#8e8e93"
            z: 5
            Rectangle { anchors.centerIn: parent; width: 10; height: 2.4; radius: 1.2; color: "#1c1c1e" }
            MouseArea { id: rmM; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.remove(t.cid) }
        }
    }

    component MediaBtn: Item {
        property string what: "toggle"
        width: 22; height: 22
        scale: mbM.pressed ? 0.85 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        LineIcon { anchors.fill: parent; color: cc.ink; stroke: parent.what === "toggle" ? 2.6 : 2
                   d: parent.what === "previous" ? "M11 7v10L4 12zM20 7v10l-7-5z"
                    : parent.what === "next" ? "M13 7v10l7-5zM4 7v10l7-5z"
                    : (cc.media && cc.media.playing ? "M8 6v12M16 6v12" : "M8 5v14l11-7z") }
        MouseArea { id: mbM; anchors.fill: parent; anchors.margins: -6; enabled: cc.media !== null && !cc.editing; onClicked: cc.media_(parent.what) }
    }

    component Btn: Rectangle {
        property string text: ""
        property bool primary: false
        signal hit()
        width: bT.implicitWidth + 26; height: 28; radius: 14
        color: primary ? (bM.containsMouse ? "#3395ff" : cc.blue) : (bM.containsMouse ? cc.tileHover : cc.tile)
        Text { id: bT; anchors.centerIn: parent; text: parent.text; color: parent.primary ? "#ffffff" : cc.ink
               font.family: "Inter"; font.pixelSize: 12; font.weight: parent.primary ? Font.DemiBold : Font.Normal }
        MouseArea { id: bM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.hit() }
    }
}
