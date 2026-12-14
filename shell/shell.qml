// udaya-shell: the Udaya OS desktop, run by Quickshell on top of KWin.
// Start: qs -p /usr/share/udaya-shell
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

ShellRoot {
    id: root

    // Lite mode, decided at boot by udaya-lowmem.service
    property bool lite: false
    FileView {
        path: "/run/udaya-lowmem"
        onLoaded: root.lite = true
        onLoadFailed: root.lite = false
    }

    // Theme: ~/.config/udaya/theme holds an id (udaya-theme set <id>).
    // UDAYA_THEME overrides it (previews). Changes apply live.
    property string themeId: Quickshell.env("UDAYA_THEME") || _savedTheme || "udaya"
    property string _savedTheme: ""
    property var theme: null

    FileView {
        path: Quickshell.env("HOME") + "/.config/udaya/theme"
        watchChanges: true
        printErrors: false
        onLoaded: root._savedTheme = text().trim()
        onLoadFailed: root._savedTheme = ""
        onFileChanged: reload()
    }
    FileView {
        path: Qt.resolvedUrl("themes/" + root.themeId + ".json").toString().replace("file://", "")
        printErrors: false
        onLoaded: {
            try { root.theme = JSON.parse(text()); } catch (e) { root.theme = null; }
        }
        onLoadFailed: root.theme = null
    }

    function launch(appId) {
        Quickshell.execDetached(["gtk-launch", appId]);
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData

            // The living sky, behind every window
            PanelWindow {
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.namespace: "udaya-wallpaper"
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "black"
                Sky {
                    anchors.fill: parent
                    lite: root.lite
                    theme: root.theme
                    // UDAYA_DEMO_HOUR=17.6 shows that hour instead of the clock (previews)
                    demoHour: Quickshell.env("UDAYA_DEMO_HOUR") ? Number(Quickshell.env("UDAYA_DEMO_HOUR")) : -1
                }
            }

            // The dock, floating at the bottom
            PanelWindow {
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "udaya-dock"
                anchors { bottom: true }
                exclusiveZone: 84
                implicitWidth: dock.implicitWidth
                implicitHeight: dock.implicitHeight
                color: "transparent"
                Dock {
                    id: dock
                    anchors.fill: parent
                    lite: root.lite
                    theme: root.theme
                    iconSource: function (name) { return Quickshell.iconPath(name, true); }
                    onLaunch: (appId) => root.launch(appId)
                    onLauncherRequested: Quickshell.execDetached(["krunner"]) // Sunrise launcher comes in step 2
                }
            }
        }
    }
}
