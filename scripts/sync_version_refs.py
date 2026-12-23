"""Synchronise tout ce qui affiche la version avec pubspec.yaml :
  - le bloc de téléchargement de README.md et README.en.md
  - le site GitHub Pages (docs/, via docs/_src/build.py)

Usage : python scripts/sync_version_refs.py        (la version est lue dans pubspec.yaml)
Appelé automatiquement par le workflow de release une fois la release publiée.
"""
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "https://github.com/nodemse/everary"

version = next(
    l.split(":", 1)[1].strip().split("+")[0].strip("\"' ")
    for l in (ROOT / "pubspec.yaml").read_text(encoding="utf-8").splitlines()
    if l.startswith("version:")
)
dash = version.replace(".", "-")
dl = f"{REPO}/releases/download/v{version}"

LABELS = {
    "README.md": dict(
        latest="Dernière version : **{v}** — toutes les versions sont sur la page [**Releases**]({repo}/releases).",
        head="| Plateforme | Fichier | Téléchargement |",
        link="Télécharger",
        android="🤖 Android (téléphone / tablette)",
    ),
    "README.en.md": dict(
        latest="Latest version: **{v}** — all versions are on the [**Releases**]({repo}/releases) page.",
        head="| Platform | File | Download |",
        link="Download",
        android="🤖 Android (phone / tablet)",
    ),
}


def table_for(lab):
    # Version sans .dmg : le lien Mac reste sur la précédente
    mac = os.environ.get("MACOS_REPLI") or version
    rows = [
        (lab["android"], f"everary-{dash}-arm64-v8a.apk"),
        ("🪟 Windows", f"everary-{dash}.msix"),
        ("🪟 Windows (installeur .exe)", f"everary-{dash}-windows-setup.exe"),
        ("🪟 Windows (portable, .exe unique)", f"everary-{dash}-windows-portable.exe"),
        ("🍎 macOS", f"everary-{mac.replace('.', '-')}.dmg"),
        ("🐧 Linux", f"everary-{dash}.AppImage"),
    ]
    return "\n".join(
        [lab["latest"].format(v=version, repo=REPO), "", lab["head"], "|---|---|---|"]
        + [f"| {n} | `{f}` | [{lab['link']}]({f'{REPO}/releases/download/v{mac}' if f.endswith('.dmg') else dl}/{f}) |" for n, f in rows]
    )


def replace_block(text, tag, body):
    pat = re.compile(r"(<!-- %s:START[^>]*-->)(.*?)(<!-- %s:END -->)" % (tag, tag), re.S)
    if not pat.search(text):
        sys.exit("Marqueur %s introuvable dans le README" % tag)
    return pat.sub(lambda m: m.group(1) + "\n" + body + "\n" + m.group(3), text)


for name, lab in LABELS.items():
    path = ROOT / name
    raw = path.read_bytes().decode("utf-8")
    crlf = "\r\n" in raw
    text = raw.replace("\r\n", "\n")
    text = replace_block(text, "DOWNLOADS", table_for(lab))
    # Commande de lancement de l'AppImage (bloc de code, donc sans marqueur)
    text = re.sub(r"everary-\d+-\d+-\d+\.AppImage", f"everary-{dash}.AppImage", text)
    path.write_bytes((text.replace("\n", "\r\n") if crlf else text).encode("utf-8"))

subprocess.run([sys.executable, str(ROOT / "docs" / "_src" / "build.py")], check=True)
print("README et site synchronisés sur la version", version)
