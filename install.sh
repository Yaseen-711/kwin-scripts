#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WITH_LAYOUT=false
WITH_GESTURES=false
DRY_RUN=false

for arg in "$@"; do
    case "$arg" in
        --with-layout)   WITH_LAYOUT=true ;;
        --with-gestures) WITH_GESTURES=true ;;
        --dry-run)       DRY_RUN=true ;;
        -h|--help)
            cat <<EOF
Usage: ./install.sh [OPTIONS]

Distro-agnostic KDE Plasma 6 setup script.

Options:
  --with-layout     Replace Plasma panel/widget layout with the template
                    (without this, only updates Task Manager showOnlyCurrentDesktop=false)
  --with-gestures   Install optional libinput-gestures config & systemd user unit
  --dry-run         Print actions without modifying files
  -h, --help        Show this help
EOF
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

for tool in kpackagetool6 kwriteconfig6; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Error: '$tool' not found. KDE Plasma 6 CLI tools are required." >&2
        exit 1
    fi
done

QDBUS_BIN=""
if command -v qdbus6 >/dev/null 2>&1; then
    QDBUS_BIN="qdbus6"
elif command -v qdbus >/dev/null 2>&1; then
    QDBUS_BIN="qdbus"
fi

run() {
    if [ "$DRY_RUN" = true ]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

BACKUP_DIR="$HOME/.config/kde-setup-backup-$(date +%Y%m%d-%H%M%S)"
echo "==> Backing up existing KDE configs to $BACKUP_DIR"
run mkdir -p "$BACKUP_DIR"
for cfg in kwinrc kcminputrc kscreenlockerrc kdeglobals plasmarc plasma-org.kde.plasma.desktop-appletsrc; do
    if [ -f "$HOME/.config/$cfg" ]; then
        run cp -p "$HOME/.config/$cfg" "$BACKUP_DIR/$cfg"
    fi
done

echo "==> Installing KWin script: auto-vd-app"
if kpackagetool6 -t KWin/Script --show auto-vd-app >/dev/null 2>&1; then
    run kpackagetool6 -t KWin/Script -u "$SCRIPT_DIR/scripts/auto-vd-app"
else
    run kpackagetool6 -t KWin/Script -i "$SCRIPT_DIR/scripts/auto-vd-app"
fi

echo "==> Applying KWin behavior, effects, decoration & virtual desktop settings"
# Plugins / effects
run kwriteconfig6 --file kwinrc --group Plugins --key auto-vd-appEnabled true
run kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
run kwriteconfig6 --file kwinrc --group Plugins --key cubeEnabled true
run kwriteconfig6 --file kwinrc --group Plugins --key diminactiveEnabled true
run kwriteconfig6 --file kwinrc --group Plugins --key wobblywindowsEnabled true
run kwriteconfig6 --file kwinrc --group Plugins --key zoomEnabled false

# Effect tuning
run kwriteconfig6 --file kwinrc --group Effect-cube --key Background SkyBox
run kwriteconfig6 --file kwinrc --group Effect-cube --key BackgroundColor "1,0,39"
run kwriteconfig6 --file kwinrc --group Effect-cube --key DistanceFactor "1.24"
if [ -f "$HOME/Pictures/svwr_skybox.png" ]; then
    run kwriteconfig6 --file kwinrc --group Effect-cube --key SkyBox "$HOME/Pictures/svwr_skybox.png"
fi

run kwriteconfig6 --file kwinrc --group Effect-shakecursor --key Magnification 2
run kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key Drag 97
run kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key MoveFactor 25
run kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key Stiffness 1
run kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key WobblynessLevel 4
run kwriteconfig6 --file kwinrc --group Effect-zoom --key InitialZoom "1.4028094015935249"

# Virtual desktops (1 row; auto-vd-app dynamically creates/cleans desktops)
run kwriteconfig6 --file kwinrc --group Desktops --key Rows 1

# Keep TabBox scoped to current desktop so KWin's native 3-finger desktop swipe works cleanly
run kwriteconfig6 --file kwinrc --group TabBox --key DesktopMode --delete

# Window decoration (Oxygen) & Xwayland
run kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.oxygen
run kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Oxygen
run kwriteconfig6 --file kwinrc --group Xwayland --key Scale 1

echo "==> Applying theme & lockscreen settings"
run kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.kde.breezedark.desktop
run kwriteconfig6 --file plasmarc --group Theme --key name breeze-dark
run kwriteconfig6 --file kscreenlockerrc --group Daemon --key Timeout 30
run kwriteconfig6 --file kscreenlockerrc --group Daemon --key LockGrace 60

echo "==> Configuring Task Manager to show apps across all virtual desktops"
APPLETS_RC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [ "$WITH_LAYOUT" = true ]; then
    if [ "$DRY_RUN" = true ]; then
        echo "[dry-run] Write $APPLETS_RC from template"
    else
        sed "s|__HOME__|$HOME|g" "$SCRIPT_DIR/config/plasma-org.kde.plasma.desktop-appletsrc.template" > "$APPLETS_RC"
    fi
elif [ -f "$APPLETS_RC" ] && command -v python3 >/dev/null 2>&1; then
    if [ "$DRY_RUN" = true ]; then
        echo "[dry-run] Patch showOnlyCurrentDesktop=false on org.kde.plasma.icontasks in $APPLETS_RC"
    else
        python3 - "$APPLETS_RC" <<'PY'
import re, sys
path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

# Find any Applet ID using org.kde.plasma.icontasks and ensure showOnlyCurrentDesktop=false
for m in re.finditer(r'^\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]\s*\n(?:[^\[]*\n)*?plugin=org\.kde\.plasma\.icontasks\b', text, re.M):
    c_id, a_id = m.group(1), m.group(2)
    gen_hdr = f"[Containments][{c_id}][Applets][{a_id}][Configuration][General]"
    if gen_hdr in text:
        pattern = re.compile(r'(\[' + re.escape(gen_hdr[1:-1]) + r'\]\n(?:[^\[]*\n)*?)showOnlyCurrentDesktop=(?:true|false)', re.M)
        if pattern.search(text):
            text = pattern.sub(r'\1showOnlyCurrentDesktop=false', text)
        else:
            text = text.replace(gen_hdr + "\n", gen_hdr + "\nshowOnlyCurrentDesktop=false\n", 1)
    else:
        text += f"\n{gen_hdr}\nshowOnlyCurrentDesktop=false\n"

with open(path, "w", encoding="utf-8") as f:
    f.write(text)
PY
    fi
fi

echo "==> Updating Libinput touchpad/mouse scroll settings (if device sections exist)"
if [ -f "$HOME/.config/kcminputrc" ] && command -v python3 >/dev/null 2>&1; then
    if [ "$DRY_RUN" = true ]; then
        echo "[dry-run] Apply NaturalScroll/ScrollFactor to detected Libinput devices in kcminputrc"
    else
        python3 - "$HOME/.config/kcminputrc" <<'PY'
import re, subprocess, sys
path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

for m in re.finditer(r'^\[(Libinput\]\[[^\n]+)\]', text, re.M):
    grp = m.group(1)
    if "Touchpad" in grp:
        subprocess.run(["kwriteconfig6", "--file", "kcminputrc", "--group", grp, "--key", "NaturalScroll", "true"], check=False)
        subprocess.run(["kwriteconfig6", "--file", "kcminputrc", "--group", grp, "--key", "ScrollFactor", "0.5"], check=False)
    elif "Mouse" in grp:
        subprocess.run(["kwriteconfig6", "--file", "kcminputrc", "--group", grp, "--key", "NaturalScroll", "false"], check=False)
PY
    fi
fi

if [ "$WITH_GESTURES" = true ]; then
    echo "==> Installing optional libinput-gestures config & systemd user unit"
    run mkdir -p "$HOME/.config/systemd/user"
    run cp "$SCRIPT_DIR/config/libinput-gestures.conf" "$HOME/.config/libinput-gestures.conf"
    run cp "$SCRIPT_DIR/config/libinput-gestures.service" "$HOME/.config/systemd/user/libinput-gestures.service"
    if command -v systemctl >/dev/null 2>&1; then
        run systemctl --user daemon-reload
        run systemctl --user enable --now libinput-gestures.service || true
    fi
fi

echo "==> Reloading KWin"
if [ -n "$QDBUS_BIN" ]; then
    run "$QDBUS_BIN" org.kde.KWin /KWin reconfigure || true
fi

echo "Done! Log out and back in (or restart plasmashell) if panel/theme changes don't appear immediately."
