var SYSTEM_IDS = {
    "plasmashell": true,
    "org.kde.plasmashell": true,
    "kwin": true,
    "kwin_wayland": true,
    "kwin_x11": true,
    "krunner": true,
    "org.kde.krunner": true,
    "xdg-desktop-portal-kde": true,
    "xdg-desktop-portal-gtk": true,
    "polkit-kde-authentication-agent-1": true,
    "org.kde.polkit-kde-authentication-agent-1": true,
    "kscreenlocker_greet": true,
    "org.kde.kscreenlocker_greet": true,
    "ksmserver": true,
    "ksmserver-logout-greeter": true,
    "org.kde.ksmserver-logout-greeter": true,
    "xwaylandvideobridge": true,
    "drkonqi": true
};

var trackedWindows = new Set();

function isAppWindow(win) {
    if (!win || win.deleted || !win.normalWindow) return false;
    if (win.managed === false || win.specialWindow || win.outline) return false;
    if (win.skipTaskbar || win.skipPager || win.skipSwitcher) return false;
    if (win.transient || win.transientFor) return false;
    if (win.modal || win.dialog || win.utility || win.splash) return false;
    if (win.tooltip || win.popupWindow || win.dock || win.desktopWindow ||
        win.notification || win.criticalNotification || win.onScreenDisplay ||
        win.appletPopup || win.menu || win.dropdownMenu || win.popupMenu ||
        win.comboBox || win.toolbar || win.dndIcon || win.inputMethod) {
        return false;
    }

    var cls = (win.resourceClass || "").toLowerCase();
    var name = (win.resourceName || "").toLowerCase();
    var desktopFile = (win.desktopFileName || "").toLowerCase();
    if (SYSTEM_IDS[cls] || SYSTEM_IDS[name] || SYSTEM_IDS[desktopFile]) {
        return false;
    }

    return true;
}

function hasDesktop(win, targetDesk) {
    if (!win || !targetDesk) return false;
    var desks = win.desktops;
    if (!desks || desks.length === 0) return false;
    for (var i = 0; i < desks.length; i++) {
        if (desks[i] === targetDesk || (desks[i] && desks[i].id === targetDesk.id)) {
            return true;
        }
    }
    return false;
}

function nextDesktopName() {
    var usedNames = {};
    var desks = workspace.desktops;
    for (var i = 0; i < desks.length; i++) {
        usedNames[desks[i].name] = true;
    }
    var n = desks.length + 1;
    while (usedNames["App " + n]) {
        n++;
    }
    return "App " + n;
}

function cleanupEmptyDesktops(closingWin) {
    var allDesks = workspace.desktops;
    if (!allDesks || allDesks.length <= 1) return;

    var usedIds = {};
    var wins = workspace.windowList();

    for (var i = 0; i < wins.length; i++) {
        var w = wins[i];
        if (!w || w === closingWin || w.deleted) continue;
        if (!isAppWindow(w) || w.onAllDesktops) continue;
        var dList = w.desktops;
        if (!dList) continue;
        for (var j = 0; j < dList.length; j++) {
            if (dList[j]) {
                usedIds[dList[j].id] = true;
            }
        }
    }

    for (var k = workspace.desktops.length - 1; k >= 0; k--) {
        if (workspace.desktops.length <= 1) break;
        var d = workspace.desktops[k];
        if (d && !usedIds[d.id]) {
            workspace.removeDesktop(d);
        }
    }
}

function trackWindow(win) {
    if (!isAppWindow(win) || trackedWindows.has(win)) return;
    trackedWindows.add(win);
    win.closed.connect(function() {
        trackedWindows.delete(win);
        cleanupEmptyDesktops(win);
    });
}

var existing = workspace.windowList();
for (var i = 0; i < existing.length; i++) {
    trackWindow(existing[i]);
}
cleanupEmptyDesktops(null);

workspace.windowAdded.connect(function(win) {
    if (!isAppWindow(win) || win.onAllDesktops) return;
    trackWindow(win);

    var winDesks = win.desktops;
    var targetDesk = (winDesks && winDesks.length > 0) ? winDesks[0] : workspace.currentDesktop;
    if (!targetDesk) return;

    var targetHasApp = false;
    var wins = workspace.windowList();

    for (var i = 0; i < wins.length; i++) {
        var w = wins[i];
        if (w !== win && !w.deleted && isAppWindow(w) && !w.onAllDesktops) {
            if (hasDesktop(w, targetDesk)) {
                targetHasApp = true;
                break;
            }
        }
    }

    if (targetHasApp) {
        var newIndex = workspace.desktops.length;
        workspace.createDesktop(newIndex, nextDesktopName());
        var newDesk = workspace.desktops[newIndex];
        if (newDesk) {
            win.desktops = [newDesk];
            workspace.currentDesktop = newDesk;
        }
    }
});
