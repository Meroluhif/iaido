#!/usr/bin/env python3
"""Put the desktop into a home directory (used by install.sh and uninstall.sh).

usage: setup.py install|uninstall [--home DIR]
Every file that is changed or replaced is kept first, so that uninstall can bring it back.
"""
import json, os, re, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = Path(sys.argv[sys.argv.index("--home") + 1] if "--home" in sys.argv else os.path.expanduser("~")).resolve()
KEEP = HOME / ".local/state/iaido"
LIST = KEEP / "files.json"
WANTS = {".config/systemd/user/graphical-session.target.wants/sunset-gamemode.service": "sunset-gamemode.service",
         ".config/systemd/user/default.target.wants/sunset-wave.service": "sunset-wave.service"}
known = json.loads(LIST.read_text()) if LIST.exists() else {}      # path -> "old" (kept) or "new" (was not there)


def remember(rel):
    if rel in known:
        return                       # a second install must not keep our own files as the old ones
    p = HOME / rel
    if p.is_symlink() or p.exists():
        to = KEEP / "old" / rel
        to.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, to, follow_symlinks=False)
        known[rel] = "old"
    else:
        known[rel] = "new"
    LIST.parent.mkdir(parents=True, exist_ok=True)
    tmp = LIST.with_suffix(".tmp"); tmp.write_text(json.dumps(known, indent=0)); tmp.replace(LIST)


def put(rel, data, mode=0o644, link=None):
    remember(rel)
    p = HOME / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    if p.is_symlink() or link is not None:
        p.unlink(missing_ok=True)
    if link is not None:
        p.symlink_to(link); return
    tmp = p.with_name(p.name + ".iaido"); tmp.write_bytes(data); tmp.chmod(mode); tmp.replace(p)


def ini(text):
    d, g = {}, ()
    for line in text.splitlines():
        if line.startswith("["):
            g = tuple(re.findall(r"\[([^\]]*)\]", line)); d.setdefault(g, {})
        elif "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1); d.setdefault(g, {})[k] = v
    return d


def dump(d):
    out = []
    for g, values in d.items():
        if values:
            out.append("".join(f"[{x}]" for x in g) if g else "")
            out += [f"{k}={v}" for k, v in values.items()] + [""]
    return "\n".join(out).lstrip("\n").encode()


def load(rel):
    p = HOME / rel
    return ini(p.read_text(encoding="utf-8")) if p.exists() else {}


def data(name):
    return json.loads((ROOT / name).read_text(encoding="utf-8").replace("@HOME@", str(HOME)))


def files():
    for f in sorted((ROOT / "home").rglob("*")):
        if f.is_dir() and not f.is_symlink():
            continue
        rel = str(f.relative_to(ROOT / "home"))
        if f.is_symlink():
            put(rel, b"", link=os.readlink(f)); continue
        raw = f.read_bytes()
        put(rel, raw if b"\0" in raw else raw.replace(b"@HOME@", str(HOME).encode()), 0o755 if os.access(f, os.X_OK) else 0o644)
    picture = (ROOT / "art/wallpaper.jpg").read_bytes()
    put(".local/share/plasma/shells/sunset.lock/contents/lockscreen/wallpaper.jpg", picture)
    put(".local/share/wallpapers/iaido.jpg", picture)
    for rel, unit in WANTS.items():
        put(rel, b"", link=str(HOME / ".config/systemd/user" / unit))


def settings():
    for file, groups in data("settings.json").items():
        have = load(".config/" + file)
        for g, values in groups:
            have.setdefault(tuple(g), {}).update(values)
        put(".config/" + file, dump(have), 0o600 if file == "kdeglobals" else 0o644)
    # Alt+Space belongs to the search of the panel; KRunner keeps Alt+F2
    keys = load(".config/kglobalshortcutsrc")
    keys.setdefault(("services", "org.kde.krunner.desktop"), {})["_launch"] = r"Search\tAlt+F2"
    kwin = keys.setdefault(("kwin",), {})
    kwin["SunsetNewWorkspace"] = "Meta+N,none,Yeni çalışma alanı aç"
    kwin["SunsetMoveToNewWorkspace"] = "Meta+Shift+N,none,Pencereyi yeni çalışma alanına taşı"
    put(".config/kglobalshortcutsrc", dump(keys), 0o600)


def installed(launcher):
    if not launcher.startswith("applications:"):
        return True
    name = launcher.split(":", 1)[1]
    places = [HOME / ".local/share", Path("/usr/local/share"), Path("/usr/share"), Path("/var/lib/flatpak/exports/share")]
    return any((p / "applications" / name).exists() for p in places)


def panels():
    """Our panels take the place of the old ones; desktops and wallpapers stay."""
    rc, vrc = ".config/plasma-org.kde.plasma.desktop-appletsrc", ".config/plasmashellrc"
    have, views, new = load(rc), load(vrc), data("panels.json")
    gone = {g[1] for g, v in have.items() if len(g) == 2 and g[0] == "Containments" and v.get("plugin") == "org.kde.panel"}
    have = {g: v for g, v in have.items() if not (len(g) > 1 and g[0] == "Containments" and g[1] in gone)}
    views = {g: v for g, v in views.items() if not (len(g) > 1 and g[0] == "PlasmaViews" and g[1].startswith("Panel "))}
    # numbers must be free on this machine
    used = [int(x) for g in have for x in g if x.isdigit()]
    ours = sorted({int(x) for g, _ in new["applets"] for x in g if x.isdigit()})
    first = max(used, default=0) + 1
    number = {str(n): str(first + i) for i, n in enumerate(ours)}
    for g, v in new["applets"]:
        v = dict(v)
        if "AppletOrder" in v:
            v["AppletOrder"] = ";".join(number[x] for x in v["AppletOrder"].split(";"))
        if "launchers" in v:
            v["launchers"] = ",".join(x for x in v["launchers"].split(",") if installed(x))
        have[tuple(number.get(x, x) for x in g)] = v
    for g, v in new["views"]:
        views[(g[0], "Panel " + number[g[1].removeprefix("Panel ")], *g[2:])] = v
    put(rc, dump(have), 0o600)
    put(vrc, dump(views), 0o600)


def uninstall():
    if not known:
        sys.exit("Geri alınacak bir kurulum bulunamadı.")
    folders = set()
    for rel, state in known.items():
        p, old = HOME / rel, KEEP / "old" / rel
        if state == "old":
            if not (old.exists() or old.is_symlink()):
                print("yedek yok, dokunulmadı:", rel); continue
            p.parent.mkdir(parents=True, exist_ok=True)
            p.unlink(missing_ok=True); shutil.copy2(old, p, follow_symlinks=False)
        else:
            p.unlink(missing_ok=True); folders |= set(p.parents)
    for d in sorted((d for d in folders if HOME in d.parents), key=lambda d: -len(d.parts)):
        try:
            d.rmdir()                # only if empty
        except OSError:
            pass
    n = 1
    while (KEEP.parent / f"iaido-eski-{n}").exists():
        n += 1
    KEEP.rename(KEEP.parent / f"iaido-eski-{n}")
    print(f"Eski masaüstü ayarları geri geldi. Yedekler: {KEEP.parent}/iaido-eski-{n}")


if sys.argv[1:2] == ["install"]:
    files(); settings(); panels()
    print(f"{len(known)} dosya yerinde. Eski hâlleri: {KEEP}/old")
elif sys.argv[1:2] == ["uninstall"]:
    uninstall()
else:
    sys.exit(__doc__)
