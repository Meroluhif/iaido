#!/usr/bin/env python3
"""Copy the running desktop into this repository, without anything personal.

usage: collect.py [--check]     --check only searches the repository for personal data
"""
import getpass, json, os, re, shutil, socket, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path.home()
OUT = ROOT / "home"

# copied as they are (the home directory in texts becomes @HOME@)
FILES = """
.local/bin/sunset-audio
.local/bin/sunset-gamemode
.local/share/sunset-rice
.local/share/plasma/plasmoids/sunset.center
.local/share/plasma/plasmoids/sunset.clock
.local/share/plasma/plasmoids/sunset.desk
.local/share/plasma/plasmoids/sunset.launcher
.local/share/plasma/plasmoids/sunset.media
.local/share/plasma/plasmoids/sunset.net
.local/share/plasma/plasmoids/sunset.stats
.local/share/plasma/plasmoids/sunset.weather
.local/share/plasma/plasmoids/AndromedaLauncher
.local/share/plasma/shells/sunset.lock
.local/share/plasma/shells/sunset.power
.local/share/plasma/desktoptheme/sunset-pill
.local/share/plasma/look-and-feel/sunset.splash
.local/share/kwin/effects/kwin4_effect_geometry_change
.local/share/kwin/effects/sunset_open
.local/share/kwin/scripts/sunset_workspaces
.local/share/kwin/tabbox/sunset_tab
.local/share/color-schemes/Sunset1A.colors
.local/share/icons/SunsetRenk
.local/share/sounds/sunset-rock
.local/share/konsole/Sunset.colorscheme
.local/share/konsole/Sunset.profile
.local/share/applications/sunset-gamemode.desktop
.local/share/applications/sunset-mikrofon.desktop
.local/share/applications/sunset-ses.desktop
.local/share/dbus-1/services/org.kde.LogoutPrompt.service
.config/systemd/user/sunset-gamemode.service
.config/systemd/user/sunset-wave.service
.config/systemd/user/plasma-kwin_wayland.service.d/sunset-lock.conf
.config/plasma-workspace/env/sunset-gpu.sh
.config/fish/conf.d/sunset.fish
.config/fish/conf.d/sunset-lock.fish
.config/fastfetch
.config/gamemode.ini
.config/starship.toml
""".split()
SKIP = {"__pycache__", "wallpaper.jpg"}          # wallpapers belong to others; the repository has its own picture

# single settings, merged into the files of the new machine:  file -> group -> keys (None: all)
SETTINGS = {
    "kwinrc": {"Effect-blur": None, "Effect-kwin4_effect_geometry_change": None, "Effect-scale": None,
               "Effect-slidingpopups": None, "Plugins": None, "Round-Corners": None, "TabBox": None,
               "org.kde.kdecoration2": None},
    "kdeglobals": {"ColorEffects:Disabled": None, "ColorEffects:Inactive": None, "WM": None, "Icons": None, "Sounds": None,
                   "KDE": ["AnimationDurationFactor", "contrast", "frameContrast", "widgetStyle"],
                   "General": ["AccentColor", "ColorScheme", "accentColorFromWallpaper", "fixed", "font", "menuFont",
                               "smallestReadableFont", "toolBarFont", "TerminalApplication", "TerminalService"]},
    "plasmarc": {"Theme": None},
    "ksplashrc": {"KSplash": None},
    "krunnerrc": {"General": ["FreeFloating"]},
    "konsolerc": None,
    "darklyrc": None,
    "breezerc": None,
    "gtk-3.0/settings.ini": {"Settings": None},
    "gtk-4.0/settings.ini": {"Settings": None},
}
PANELS = ["3", "30", "46", "50"]                 # top right, dock, top left, clock
DROP = {"city", "lat", "lon", "noMediaText"}      # personal widget settings
DROP_GROUP = "ConfigDialog"


def ini(path):
    """KDE config file -> {group path (tuple): {key: value}}"""
    d, g = {}, ()
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("["):
            g = tuple(re.findall(r"\[([^\]]*)\]", line)); d.setdefault(g, {})
        elif "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1); d.setdefault(g, {})[k] = v
    return d


def copy():
    if OUT.exists():
        shutil.rmtree(OUT)
    for name in FILES:
        src = HOME / name
        if not src.exists():
            sys.exit(f"missing: {src}")
        for f in ([src] if src.is_file() else sorted(p for p in src.rglob("*") if p.is_file() or p.is_symlink())):
            if SKIP & set(f.parts):
                continue
            to = OUT / f.relative_to(HOME)
            to.parent.mkdir(parents=True, exist_ok=True)
            if f.is_symlink():
                to.symlink_to(os.readlink(f)); continue
            data = f.read_bytes()
            to.write_bytes(data.replace(str(HOME).encode(), b"@HOME@") if b"\0" not in data else data)
            to.chmod(0o755 if os.access(f, os.X_OK) else 0o644)
    # links to applications that are not part of this
    for link in OUT.rglob("*Cosmic*"):
        link.unlink()


def settings():
    out = {}
    for file, groups in SETTINGS.items():
        have = ini(HOME / ".config" / file)
        for g, values in have.items():
            name = g[0] if len(g) == 1 else None
            if groups is not None and name not in groups and not (file == "kdeglobals" and name and name.startswith("Colors:")):
                continue
            keys = (groups or {}).get(name)
            pick = {k: v for k, v in values.items() if keys is None or k in keys}
            if pick:
                out.setdefault(file, []).append([list(g), pick])
    text = json.dumps(out, ensure_ascii=False, indent=1).replace(str(HOME), "@HOME@")
    (ROOT / "settings.json").write_text(text + "\n", encoding="utf-8")


def panels():
    have = ini(HOME / ".config/plasma-org.kde.plasma.desktop-appletsrc")
    views = ini(HOME / ".config/plasmashellrc")
    applets = [[list(g), {k: v for k, v in values.items() if k not in DROP}] for g, values in have.items()
               if len(g) > 1 and g[0] == "Containments" and g[1] in PANELS and DROP_GROUP not in g]
    shell = [[list(g), v] for g, v in views.items() if len(g) > 1 and g[0] == "PlasmaViews" and g[1].removeprefix("Panel ") in PANELS]
    (ROOT / "panels.json").write_text(json.dumps({"applets": applets, "views": shell}, ensure_ascii=False, indent=1).replace(str(HOME), "@HOME@") + "\n", encoding="utf-8")


def system():
    for src, to in (("/usr/share/sddm/themes/sunset", "sddm"), ("/usr/share/plymouth/themes/sunset", "plymouth")):
        to = ROOT / "system" / to
        if to.exists():
            shutil.rmtree(to)
        to.mkdir(parents=True)
        for f in Path(src).iterdir():
            if f.name not in SKIP | {"theme.conf.user", "sea.gif"} and not (to.name == "sddm" and f.suffix in (".jpg", ".jpeg", ".png", ".webp")):
                shutil.copyfile(f, to / f.name)


def calm():
    """The moving lights were drawn for one sunset picture; with any other picture they stay off."""
    lock = OUT / ".local/share/plasma/shells/sunset.lock/contents/lockscreen"
    login = ROOT / "system/sddm"
    for f, old, new in ((lock / "LockScreen.qml", "property real fx: root.own ? 1 : 0", "property real fx: 0"),
                        (login / "Main.qml", "        property real aspect:", "        property real fx: 0\n        property real aspect:")):
        text = f.read_text(encoding="utf-8")
        if text.count(old) != 1:
            sys.exit(f"{f}: not as expected: {old}")
        f.write_text(text.replace(old, new), encoding="utf-8")
    for name in ("living.frag", "living.frag.qsb"):
        shutil.copyfile(lock / name, login / name)


def check():
    """Look for names, addresses, places and keys in every file of the repository."""
    full = next((l.split(":")[4].split(",")[0] for l in Path("/etc/passwd").read_text().splitlines() if l.startswith(getpass.getuser() + ":")), "")
    words = {getpass.getuser(), socket.gethostname(), *full.split()}
    mail = subprocess.run(["git", "config", "--global", "user.email"], capture_output=True, text=True).stdout.strip()
    words |= {mail, mail.split("@")[0]} if mail else set()
    weather = [v for g, v in ini(HOME / ".config/plasma-org.kde.plasma.desktop-appletsrc").items() if "city" in v]
    words |= {v[k] for v in weather for k in ("city", "lat", "lon") if k in v}
    words |= {p.name for p in (HOME / ".local/share/Steam/userdata").glob("*") if p.name.isdigit() and len(p.name) > 4}
    rules = [(rf"(?<![\w]){re.escape(w)}(?![\w])", "personal word") for w in words if len(w) > 2]
    rules += [(re.escape(str(HOME)), "home directory"), (r"\b(?:[0-9A-F]{2}[:_]){5}[0-9A-F]{2}\b", "device address"),
              (r"(?i)\b(?:api[_-]?key|passwd|secret|token)\b\s*[=:]\s*['\"]?[\w-]{12,}", "key"),
              (r"[\w.+-]+@[\w-]+\.[a-z]{2,}", "e-mail"), (r"ghp_\w{20,}|sk-\w{20,}", "key")]
    bad = 0
    for f in sorted(ROOT.rglob("*")):
        rel = f.relative_to(ROOT)
        if not f.is_file() or rel.parts[0] == ".git":
            continue
        text = f.read_bytes().decode("utf-8", "ignore")
        binary = "\0" in text
        for rule, what in rules:
            for m in re.finditer(rule, text, re.I if what == "personal word" else 0):
                if what == "e-mail" and (binary or ALLOWED_MAIL.search(m.group(0)) or "AndromedaLauncher" in rel.parts):
                    continue
                line = text[text.rfind("\n", 0, m.start()) + 1:text.find("\n", m.end())]
                if what == "e-mail" and re.search(r"SPDX|Copyright|author", line, re.I):
                    continue                         # authors named in licence notes
                if binary and len(m.group(0)) < 6:
                    continue                         # chance hits in pictures
                bad += 1
                print(f"  {rel}:{text.count(chr(10), 0, m.start()) + 1}: {what}: {m.group(0)[:60]}")
    print("Kişisel bilgi bulunmadı." if not bad else f"{bad} şüpheli yer var, yüklemeden önce bak.")
    return bad


ALLOWED_MAIL = re.compile(r"@kde\.org$|peter\.fajdiga@|@2x\.|noreply")      # authors named in licence notes

if __name__ == "__main__":
    if "--check" not in sys.argv:
        copy(); settings(); panels(); system(); calm()
    sys.exit(1 if check() else 0)
