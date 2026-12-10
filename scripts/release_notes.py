"""Extrait de CHANGELOG.md la section d'une version : python release_notes.py 2.0.1"""
import re, sys
sys.stdout.reconfigure(encoding="utf-8")

version = sys.argv[1]
text = open("CHANGELOG.md", encoding="utf-8").read()
m = re.search(r"^## v%s \(.*?\)\s*\n(.*?)(?=^## v|\Z)" % re.escape(version), text, re.S | re.M)
body = m.group(1).strip().rstrip("-").strip() if m else "Voir le CHANGELOG."
print(body)
