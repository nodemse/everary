"""Met à jour api/app_config.json (lastVersion + liens de téléchargement) : python update_app_config.py 2.0.1"""
import json, sys

v = sys.argv[1]
dash = v.replace(".", "-")
base = "https://github.com/nodemse/everary/releases/download/v%s/" % v
path = "api/app_config.json"
cfg = json.load(open(path, encoding="utf-8"))
app = cfg["app"]
app["lastVersion"] = v
dl = app["downloads"]
for abi in ("arm64-v8a", "armeabi-v7a", "x86_64"):
    n = "everary-%s-%s.apk" % (dash, abi)
    dl["android"][abi] = {"name": n, "url": base + n}
for osn, ext in (("windows", "msix"), ("linux", "AppImage"), ("macos", "dmg")):
    n = "everary-%s.%s" % (dash, ext)
    dl[osn] = {"name": n, "url": base + n}
json.dump(cfg, open(path, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=2)
open(path, "a", encoding="utf-8").write("\n")
