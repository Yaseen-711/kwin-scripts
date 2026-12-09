# KDE Plasma 6 Setup Replication Repo

Distro-agnostic KDE Plasma 6 configuration, KWin scripts, panel/widget layout, and input/gesture settings exported from your current system (works on Arch, Fedora KDE, openSUSE Tumbleweed, Kubuntu/Neon, etc.).

---

## 1. All KWin Scripts on Your System

| Script ID | Source | Location | Status | Purpose |
|---|---|---|---|---|
| `auto-vd-app` | Custom (hardened v2.0) | `~/.local/share/kwin/scripts/auto-vd-app/` (packaged in [`scripts/auto-vd-app/`](scripts/auto-vd-app/)) | **Enabled** | Opens every new app window in its own virtual desktop, switches to it, and removes empty desktops down to 1. Hardened against Plasma/corner/tooltip/popup/system surfaces and duplicate names. |
| `virtualdesktopsonlyonprimary` | Built-in KDE Plasma (`kwin`) | `/usr/share/kwin/scripts/virtualdesktopsonlyonprimary/` | Disabled | Multi-monitor helper that pins non-primary screen windows to all desktops (`onAllDesktops=true`). Not needed on single-screen setups. |

---

## 2. What Differs From Stock KDE Plasma 6

### Window Behavior & Virtual Desktops (`kwinrc`)
- **1 App Per Virtual Desktop**: `auto-vd-appEnabled=true`, `[Desktops] Rows=1` (horizontal strip; desktops are created/removed dynamically).
- **Window Decoration**: Oxygen (`library=org.kde.oxygen`, `theme=Oxygen`).
- **Desktop Effects**:
  - **Cube** (`cubeEnabled=true`): `SkyBox`, `DistanceFactor=1.24`, `BackgroundColor=1,0,39` (active when 3+ apps/desktops are open via `Meta+C`).
  - **Wobbly Windows** (`wobblywindowsEnabled=true`): `Drag=97`, `MoveFactor=25`, `Stiffness=1`, `WobblynessLevel=4`.
  - **Dim Inactive** (`diminactiveEnabled=true`) & **Blur** (`blurEnabled=true`).
  - **Shake Cursor** (`Magnification=2`).
  - **Zoom** (`zoomEnabled=false`, `InitialZoom=1.4028`).
- **Tiling**: 3-column horizontal layout (`0.25 / 0.5 / 0.25`, `padding=4`).
- **Xwayland**: `Scale=1`.
- **Task Switcher (`TabBox`)**: Kept at default `DesktopMode=1` (current desktop only) so KWin's native 3-finger desktop swipe is never hijacked by `libinput-gestures`.

### Panels, Widgets & Task Manager (`plasma-org.kde.plasma.desktop-appletsrc`)
- **Top Panel** (`location=3`):
  - Margins Separator (`org.kde.plasma.marginsseparator`)
  - System Tray (`org.kde.plasma.systemtray`: Network & Battery `%` shown; Clipboard, Brightness, Volume, KScreen, Keyboard Layout hidden in tray popup)
  - Peek at Desktop (`org.kde.plasma.showdesktop`)
  - Lock / Logout (`org.kde.plasma.lock_logout`)
- **Bottom Panel** (`location=4`):
  - Kickoff Application Launcher (`org.kde.plasma.kickoff`)
  - Margins Separator (`org.kde.plasma.marginsseparator`)
  - **Icons-Only Task Manager** (`org.kde.plasma.icontasks`):
    - **`showOnlyCurrentDesktop=false`** — shows active apps across **all** virtual desktops (so clicking any app icon jumps straight to its desktop).
    - Pinned launchers: Konsole, default browser, VS Code, Antigravity, System Settings.
- **Desktop**:
  - Folder View + Digital Clock widget (`dateFormat=isoDate`, `customDateFormat=dd m yyyy`).
  - Optional 3rd-party wallpaper plugin: `luisbocanegra.smart.video.wallpaper.reborn` (installable on any distro via KDE Store / *Get New Plugins* in Desktop Wallpaper settings).

### Theme & Lock Screen
- **Global Theme / Plasma Style**: Breeze Dark (`org.kde.breezedark.desktop` / `breeze-dark`).
- **Lock Screen** (`kscreenlockerrc`): `Timeout=30` min, `LockGrace=60` sec.

### Input, Gestures, Mouse & Keyboard
- **Touchpad & Mouse** (`kcminputrc`):
  - Touchpad: `NaturalScroll=true`, `ScrollFactor=0.5`.
  - Mouse: `NaturalScroll=false`.
- **Touchpad & Mouse Gestures**:
  - **3-finger / 4-finger swipe Left / Right**: KWin Wayland native 1:1 slide between virtual desktops.
  - **4-finger swipe Up / Down**: KWin Overview / Grid View.
  - **`Meta+Alt` + Scroll**: Switch Next / Previous Desktop.
  - Optional [`config/libinput-gestures.conf`](config/libinput-gestures.conf) + [`config/libinput-gestures.service`](config/libinput-gestures.service).
- **Key Shortcuts**:
  - `Meta+C` (Cube), `Meta+W` (Overview), `Meta+G` (Grid View)
  - `Meta+F10` / `Ctrl+F10` (Present Windows — all desktops), `Meta+F9` / `Ctrl+F9` (current desktop), `Meta+F7` / `Ctrl+F7` (current app class)
  - `Meta+Ctrl+Left/Right` (switch desktop), `Meta+Ctrl+Shift+Left/Right` (move window to desktop)
  - `Meta+F1`..`Meta+F4` (jump to Desktop 1–4), `Meta+D` (Peek at Desktop)
  - `Alt+Tab` / `Meta+Tab` (Walk Through Windows), `Meta+Alt+Arrows` (directional window focus)

---

## 3. Replicating on Another Laptop (Any Distro with KDE Plasma 6)

1. Install KDE Plasma 6 (and optionally `smart-video-wallpaper-reborn` from KDE Store + `oxygen` window decoration if not preinstalled).
2. Clone/copy this repo and run:

```bash
chmod +x install.sh
./install.sh
```

### Optional Flags
- `./install.sh --dry-run` — Preview every command without changing anything.
- `./install.sh --with-layout` — Also apply the full 2-panel + desktop widget layout from [`config/plasma-org.kde.plasma.desktop-appletsrc.template`](config/plasma-org.kde.plasma.desktop-appletsrc.template) (without this flag, it safely sets `showOnlyCurrentDesktop=false` on your existing Task Manager).
- `./install.sh --with-gestures` — Also install [`config/libinput-gestures.conf`](config/libinput-gestures.conf) and enable the systemd user service (requires `libinput-gestures` package and `input` group membership).

All existing configs are automatically backed up to `~/.config/kde-setup-backup-<timestamp>/` before any changes are made.
