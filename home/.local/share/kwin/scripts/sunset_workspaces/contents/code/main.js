"use strict";

function used(desktop) {
    return workspace.windowList().some((w) => !w.skipTaskbar && !w.deleted && !w.onAllDesktops && w.desktops.includes(desktop));
}

function tidy() {
    for (const d of workspace.desktops.slice()) {
        if (workspace.desktops.length > 1 && d !== workspace.currentDesktop && !used(d)) {
            workspace.removeDesktop(d);
        }
    }
}

// wait until the switch animation is over
const later = new QTimer();
later.singleShot = true;
later.interval = 700;
later.timeout.connect(tidy);

function open(window) {
    const n = workspace.desktops.length;
    if (n >= 10) return;
    workspace.createDesktop(n, "");
    const d = workspace.desktops[workspace.desktops.length - 1];
    if (window) window.desktops = [d];
    workspace.currentDesktop = d;
}

registerShortcut("SunsetNewWorkspace", "Yeni çalışma alanı aç", "Meta+N", () => open(null));
registerShortcut("SunsetMoveToNewWorkspace", "Pencereyi yeni çalışma alanına taşı", "Meta+Shift+N", () => {
    const w = workspace.activeWindow;
    if (w && w.normalWindow) open(w);
});
workspace.currentDesktopChanged.connect(() => later.start());
workspace.windowRemoved.connect(() => later.start());
later.start();
