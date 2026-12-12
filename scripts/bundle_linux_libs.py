"""Copie dans le bundle Linux les bibliothèques partagées dont l'app a besoin (libmpv, ffmpeg,
libsecret, jsoncpp, appindicator...) pour que l'AppImage tourne sans les installer.

Principe : on lit les dépendances (NEEDED) du binaire et des plugins, on résout chaque
bibliothèque via `ldconfig -p`, et on la copie dans <bundle>/lib sauf si elle fait partie de
la « excludelist » officielle des AppImage (glibc) ou de la pile GTK / WebKit,
qui doit rester celle du système (les processus d'aide de WebKit ne sont pas relocalisables).

Usage : python3 scripts/bundle_linux_libs.py build/linux/x64/release/bundle
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

bundle = Path(sys.argv[1]).resolve()
libdir = bundle / "lib"                 # bibliothèques de Flutter et de ses plugins (RUNPATH de l'exécutable)
syslibdir = bundle / "syslibs"          # bibliothèques de SECOURS : exposées par l'AppRun seulement si le système ne les a pas.
                                        # Séparées de lib/ : sinon le RUNPATH ($ORIGIN/lib) les ferait passer avant celles
                                        # du système (ex. vieille harfbuzz masquant celle que libpango du système exige).
libdir.mkdir(exist_ok=True)
syslibdir.mkdir(exist_ok=True)

# On N'utilise PLUS la « excludelist » des AppImage (libusb, libjack, libasound, libGL... y figurent alors que
# libmpv/ffmpeg en ont besoin et que beaucoup de machines ne les ont pas). L'AppRun d'Everary ne charge une
# bibliothèque embarquée que si le système ne la fournit pas : embarquer « en secours » est donc sans risque.
# Seules restent exclues la glibc / le runtime C++ (toujours présents, jamais substituables).
excluded = {
    "libc.so.6", "libm.so.6", "libdl.so.2", "libpthread.so.0", "librt.so.1", "libutil.so.1", "libresolv.so.2",
    "libnsl.so.1", "libanl.so.1", "libcrypt.so.1", "libBrokenLocale.so.1", "libthread_db.so.1",
    "ld-linux-x86-64.so.2", "ld-linux.so.2", "linux-vdso.so.1", "libstdc++.so.6", "libgcc_s.so.1",
}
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


def skip(name):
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
        dst = syslibdir / name
        shutil.copy2(Path(src).resolve(), dst)
        copied.append(name)
        queue.append(dst)

print(f"{len(copied)} bibliothèques de secours ajoutées à {syslibdir}")
print("libmpv présente :", any(n.startswith("libmpv") for n in copied) or any(p.name.startswith("libmpv") for p in syslibdir.iterdir()))

# media_kit ouvre d'abord « libmpv.so » (nom sans version). Si seul libmpv.so.2 est embarqué,
# les machines qui ont libmpv-dev chargent AUSSI la copie du système : deux libmpv dans le même
# processus, ce qui fait planter mpv (assertion m_config_cache_from_shadow). On expose donc la
# copie embarquée sous ce nom pour qu'une seule libmpv soit chargée.
mpv_so = syslibdir / "libmpv.so"
if (syslibdir / "libmpv.so.2").exists() and not mpv_so.exists():
    mpv_so.symlink_to("libmpv.so.2")
    print("lien créé : libmpv.so -> libmpv.so.2")
