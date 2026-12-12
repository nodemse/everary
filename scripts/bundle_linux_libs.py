"""Copie dans le bundle Linux les bibliothèques partagées dont l'app a besoin (libmpv, ffmpeg,
libsecret, jsoncpp, appindicator...) pour que l'AppImage tourne sans les installer.

Principe : on lit les dépendances (NEEDED) du binaire et des plugins, on résout chaque
bibliothèque via `ldconfig -p`, et on la copie dans <bundle>/lib sauf si elle fait partie de
la « excludelist » officielle des AppImage (glibc, GPU, X11...) ou de la pile GTK / WebKit,
qui doit rester celle du système (les processus d'aide de WebKit ne sont pas relocalisables).

Usage : python3 scripts/bundle_linux_libs.py build/linux/x64/release/bundle
"""
import re
import shutil
import subprocess
import sys
import urllib.request
from pathlib import Path

bundle = Path(sys.argv[1]).resolve()
libdir = bundle / "lib"
libdir.mkdir(exist_ok=True)

EXCLUDELIST = "https://raw.githubusercontent.com/AppImageCommunity/pkg2appimage/master/excludelist"
excluded = set()
for line in urllib.request.urlopen(EXCLUDELIST).read().decode().splitlines():
    line = line.split("#")[0].strip()
    if line:
        excluded.add(line.split()[0])
# Pile graphique / WebKit : on garde celle du système
SYSTEM_PREFIXES = ("libwebkit2gtk", "libjavascriptcoregtk", "libgtk-3", "libgdk-3", "libpango", "libcairo",
                   "libatk", "libgdk_pixbuf", "libsoup", "libwpe", "libmanette", "libgraphene", "libepoxy",
                   # GLib et ses dérivés : la pile GTK / WebKit du système (libgudev, libmanette...) utilise
                   # la glib du système ; en embarquer une plus ancienne (celle du CI) provoque
                   # « undefined symbol: g_once_init_enter_pointer » sur les distributions récentes.
                   "libglib-2.0", "libgobject-2.0", "libgio-2.0", "libgmodule-2.0", "libgthread-2.0",
                   "libgudev", "libudev", "libsystemd")

# nom de bibliothèque -> chemin, d'après ldconfig
paths = {}
for l in subprocess.run(["ldconfig", "-p"], capture_output=True, text=True, check=True).stdout.splitlines():
    m = re.match(r"\s*(\S+) \(.*\) => (\S+)", l)
    if m:
        paths.setdefault(m.group(1), m.group(2))

# libpulse dépend de libpulsecommon-<version>, rangée dans un sous-dossier « pulseaudio » absent de ldconfig
for extra in Path("/usr/lib").glob("*/pulseaudio/libpulsecommon-*.so"):
    paths.setdefault(extra.name, str(extra))


def needed(path):
    out = subprocess.run(["readelf", "-d", str(path)], capture_output=True, text=True).stdout
    return re.findall(r"\(NEEDED\).*\[(.+?)\]", out)


# La excludelist AppImage suppose ces bibliothèques présentes sur l'hôte, mais libmpv/ffmpeg en ont besoin et
# beaucoup de machines n'ont pas JACK (l'app ne démarre alors pas). On les embarque donc quand même : l'AppRun
# ne les utilise que si le système ne les fournit pas.
FORCE_BUNDLE = {"libjack.so.0", "libpipewire-0.3.so.0", "libasound.so.2"}

def skip(name):
    if name in FORCE_BUNDLE:
        return False
    return name in excluded or name.startswith(SYSTEM_PREFIXES)


seen = {p.name for p in libdir.iterdir()}  # libs déjà fournies par Flutter / les plugins
queue = [bundle / "everary"] + sorted(libdir.glob("*.so*"))
copied = []
while queue:
    cur = queue.pop()
    for name in needed(cur):
        if name in seen or skip(name):
            continue
        seen.add(name)
        src = paths.get(name)
        if not src:
            print("  ! introuvable :", name)
            continue
        dst = libdir / name
        shutil.copy2(Path(src).resolve(), dst)
        copied.append(name)
        queue.append(dst)

print(f"{len(copied)} bibliothèques ajoutées à {libdir}")
print("libmpv présente :", any(n.startswith("libmpv") for n in copied) or any(p.name.startswith("libmpv") for p in libdir.iterdir()))

# media_kit ouvre d'abord « libmpv.so » (nom sans version). Si seul libmpv.so.2 est embarqué,
# les machines qui ont libmpv-dev chargent AUSSI la copie du système : deux libmpv dans le même
# processus, ce qui fait planter mpv (assertion m_config_cache_from_shadow). On expose donc la
# copie embarquée sous ce nom pour qu'une seule libmpv soit chargée.
mpv_so = libdir / "libmpv.so"
if (libdir / "libmpv.so.2").exists() and not mpv_so.exists():
    mpv_so.symlink_to("libmpv.so.2")
    print("lien créé : libmpv.so -> libmpv.so.2")
