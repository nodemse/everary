#!/usr/bin/env python3
"""Régénère lib/src/schema_sql.dart à partir d'une base .db de référence : python3 gen_schema.py gwt_F.db"""
import sqlite3, re, sys
c = sqlite3.connect(sys.argv[1])
rows = c.execute("select type,name,sql from sqlite_master where sql is not null and name not like 'sqlite_%' order by case type when 'table' then 0 else 1 end, rowid").fetchall()
out = ["// GÉNÉRÉ par tool/gen_schema.py — ne pas éditer à la main.", "// ignore_for_file: lines_longer_than_80_chars", "",
       "/// Schéma SQLite de référence d'une publication JW (SchemaVersion 9) : tables puis index.", "const List<String> kJwpubSchemaStatements = <String>["]
for t, n, s in rows:
    out.append("  r'''%s''',".format() % re.sub(r'\s+', ' ', s).strip())
out += ["];", "", "const List<String> kJwpubTableNames = <String>[" + ", ".join("'%s'" % n for t, n, s in rows if t == 'table') + "];"]
open('lib/src/schema_sql.dart', 'w').write("\n".join(out) + "\n")
