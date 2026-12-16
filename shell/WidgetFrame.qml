// A desktop widget's frame: drag it anywhere, right-click for Remove / Put back.
// Its place is kept as a share of the screen, so it fits any screen or monitor.
import QtQuick
import Quickshell
import "icons.js" as Ic

Item {
    id: wf
    required property string wid
    property var host: null        // the shell (widgets, widgetPos, placeWidget, removeWidget, tr)
    property Item desk: null
    property var menu: null        // a ContextMenu
    property real defaultY: 56
    default property alias content: inner.data

    readonly property var place: host && host.widgetPos[wid] ? host.widgetPos[wid] : null
    readonly property bool shown: host ? host.widgets.indexOf(wid) >= 0 : false
    // the next widget in the stack goes under this one (while this one is still in the stack)
    readonly property real stackBottom: shown && !place ? defaultY + height + 16 : defaultY
    visible: shown
    // sized by the card inside (childrenRect lags behind cards that grow after loading)
    readonly property Item card: inner.children.length > 0 ? inner.children[0] : null
    width: card ? card.width : 0
    height: card ? card.height : 0
    readonly property real dw: desk ? desk.width : 1920
    readonly property real dh: desk ? desk.height : 1080
    readonly property real baseX: place ? place.x * dw : 56
    readonly property real baseY: place ? place.y * dh : defaultY
    x: Math.max(0, Math.min(dw - width, baseX + (drag.active ? drag.activeTranslation.x : 0)))
    y: Math.max(0, Math.min(dh - height - 90, baseY + (drag.active ? drag.activeTranslation.y : 0)))
    z: drag.active ? 10 : 0
    opacity: drag.active ? 0.92 : 1

    Item { id: inner }

    DragHandler {
        id: drag
        target: null
        cursorShape: Qt.ClosedHandCursor
        onActiveChanged: if (!active && host) host.placeWidget(wf.wid, wf.x / wf.dw, wf.y / wf.dh)
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: (pt) => wf.showMenu(pt.position.x, pt.position.y)
    }
    function showMenu(px, py) {
            if (!menu || !host) return
            const p = wf.mapToItem(desk, px, py)
            const items = [
                { label: host.tr("m_movehint"), icon: Ic.I.move, run: () => {} },
                { label: host.tr("m_widgets"), icon: Ic.I.grid, run: () => Quickshell.execDetached(["udaya-settings", "--page", "widgets"]) }
            ]
            if (wf.place) items.push({ label: host.tr("m_putback"), icon: Ic.I.restart, run: () => host.placeWidget(wf.wid, -1, -1) })
            items.push({ sep: true })
            items.push({ label: host.tr("m_remove"), icon: Ic.I.trash, danger: true, run: () => host.removeWidget(wf.wid) })
            menu.openAt(p.x, p.y, items)
    }
}
