"""Met à jour api/app_config.json (lastVersion, changelog + liens de téléchargement) : python update_app_config.py 2.0.1"""
import json, os, re, sys

v = sys.argv[1]
dash = v.replace(".", "-")
base = "https://github.com/nodemse/everary/releases/download/v%s/" % v
path = "api/app_config.json"
cfg = json.load(open(path, encoding="utf-8"))
app = cfg["app"]
app["lastVersion"] = v

# Changelog affiché dans l'app : section de CHANGELOG.md, titres "###" -> "#####"
text = open("CHANGELOG.md", encoding="utf-8").read()
m = re.search(r"^## v%s \((.*?)\)\s*\n(.*?)(?=^## v|\Z)" % re.escape(v), text, re.S | re.M)
if m:
    body = re.sub(r"^### ", "##### ", m.group(2).strip().rstrip("-").strip(), flags=re.M)
    app["changelog"] = "##### \U0001F4E2 Mise à jour – v%s (%s)\n\n%s" % (v, m.group(1), body)
dl = app["downloads"]
for abi in ("arm64-v8a", "armeabi-v7a", "x86_64"):
    n = "everary-%s-%s.apk" % (dash, abi)
    dl["android"][abi] = {"name": n, "url": base + n}
for osn, ext in (("linux", "AppImage"), ("macos", "dmg")):
    n = "everary-%s.%s" % (dash, ext)
    dl[osn] = {"name": n, "url": base + n}
# Version sans .dmg : aucune mise à jour proposée aux Mac
if os.environ.get("MACOS_REPLI"):
    dl.pop("macos", None)
# Windows : 3 variantes (installeur .exe, .exe portable, .msix). name/url (msix) restent le repli des anciennes versions de l'app.
win = {}
for key, fname in (("setup", "everary-%s-windows-setup.exe" % dash), ("portable", "everary-%s-windows-portable.exe" % dash), ("msix", "everary-%s.msix" % dash)):
    win[key] = {"name": fname, "url": base + fname}
dl["windows"] = {"name": win["msix"]["name"], "url": win["msix"]["url"], **win}
json.dump(cfg, open(path, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=2)
open(path, "a", encoding="utf-8").write("\n")
