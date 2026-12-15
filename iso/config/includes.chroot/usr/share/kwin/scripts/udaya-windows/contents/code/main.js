// Udaya: send the list of open windows to the Udaya shell (org.udaya.Shell),
// so the dock can show running apps. Does nothing when the classic desktop runs.

function windowsJson() {
    var list = [];
    var all = workspace.windowList();
    for (var i = 0; i < all.length; i++) {
        var w = all[i];
        if (!w.normalWindow || w.skipTaskbar)
            continue;
        list.push({
            id: w.internalId.toString(),
            title: w.caption,
            app: w.resourceClass,
            desktop: w.desktopFileName,
            active: w === workspace.activeWindow,
            minimized: w.minimized
        });
    }
    return JSON.stringify(list);
}

function report() {
    callDBus("org.udaya.Shell", "/Shell", "org.udaya.Shell", "SetWindows", windowsJson());
}

function watch(w) {
    w.captionChanged.connect(report);
    w.minimizedChanged.connect(report);
    w.desktopFileNameChanged.connect(report);
}

workspace.windowAdded.connect(function (w) { watch(w); report(); });
workspace.windowRemoved.connect(report);
workspace.windowActivated.connect(report);
var start = workspace.windowList();
for (var i = 0; i < start.length; i++)
    watch(start[i]);
report();
