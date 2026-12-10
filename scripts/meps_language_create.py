import io
import json
import os
import sqlite3
import tempfile
import zipfile
from pathlib import Path

import requests
import urllib3
from bs4 import BeautifulSoup
from Crypto.Cipher import AES
from Crypto.Util.Padding import unpad

urllib3.disable_warnings(
    urllib3.exceptions.InsecureRequestWarning
)

# Remonte à la racine du projet (parent du dossier 'scripts/')
PROJECT_ROOT = Path(__file__).resolve().parent.parent
JWDAT_FILE = PROJECT_ROOT / "assets" / "meps" / "mepsunit.jwdat"

OUTPUT_DIR = PROJECT_ROOT / "lib" / "data" / "meps"
OUTPUT_SCRIPTS_FILE = OUTPUT_DIR / "meps_scripts.dart"
OUTPUT_LANGUAGES_FILE = OUTPUT_DIR / "meps_languages.dart"

HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/152.0.0.0 Safari/537.36"
    ),
    "Accept": "application/json, text/javascript, */*; q=0.01",
    "Accept-Language": "fr-FR,fr;q=0.9",
}


# ==========================================================
# PRNG MARSAGLIA & DÉCHIFFREMENT JWDAT
# ==========================================================

class MarsagliaPRNG:
    def __init__(self, seed_a: int = 1318765823, seed_b: int = 3124051975):
        self.a = seed_a & 0xFFFFFFFF
        self.b = seed_b & 0xFFFFFFFF

    def next(self) -> int:
        self.a = (((self.a & 0xFFFF) * 36969) + (self.a >> 16)) & 0xFFFFFFFF
        self.b = (((self.b & 0xFFFF) * 1800) + (self.b >> 16)) & 0xFFFFFFFF
        return (((self.a << 16) & 0xFFFFFFFF) + (self.b & 0xFFFF)) & 0xFFFFFFFF


def derive_key_and_iv(hash_hex: str) -> tuple[bytes, bytes]:
    raw = bytes.fromhex(hash_hex)
    if len(raw) != 32:
        raise ValueError(f"Hash invalide : attendu 32 octets, obtenu {len(raw)}")

    half = len(raw) // 2  # 16
    key_buf = bytearray(raw[:half])
    iv_buf = bytearray(raw[half:])

    prng = MarsagliaPRNG()
    word = 0

    # XOR première moitié -> clé AES
    for i in range(len(key_buf)):
        if i % 4 == 0:
            word = prng.next()
        key_buf[i] ^= word & 0xFF
        word >>= 8

    # XOR deuxième moitié -> IV (PRNG continue, pas de reset)
    for i in range(len(iv_buf)):
        if i % 4 == 0:
            word = prng.next()
        iv_buf[i] ^= word & 0xFF
        word >>= 8

    return bytes(key_buf), bytes(iv_buf)


def extract_db_from_jwdat(jwdat_path: Path) -> bytes:
    with zipfile.ZipFile(jwdat_path, "r") as outer_zip:
        if "manifest.json" not in outer_zip.namelist():
            raise FileNotFoundError("manifest.json introuvable dans le .jwdat")
        if "contents" not in outer_zip.namelist():
            raise FileNotFoundError("'contents' introuvable dans le .jwdat")

        manifest = json.loads(outer_zip.read("manifest.json").decode("utf-8"))
        hash_hex = manifest["hash"]
        is_protected = manifest.get("protected", False)
        encrypted_bytes = outer_zip.read("contents")

    if is_protected:
        key, iv = derive_key_and_iv(hash_hex)
        cipher = AES.new(key, AES.MODE_CBC, iv)
        inner_zip_bytes = unpad(cipher.decrypt(encrypted_bytes), AES.block_size)
    else:
        inner_zip_bytes = encrypted_bytes

    if not inner_zip_bytes.startswith(b"PK"):
        raise ValueError(
            f"Le résultat déchiffré n'est pas un ZIP valide. Magic bytes : {inner_zip_bytes[:4].hex()}"
        )

    with zipfile.ZipFile(io.BytesIO(inner_zip_bytes), "r") as inner_zip:
        db_files = [name for name in inner_zip.namelist() if name.endswith(".db")]
        if not db_files:
            raise FileNotFoundError("Aucun fichier .db trouvé dans le zip interne")
        return inner_zip.read(db_files[0])


# ==========================================================
# HELPERS DART
# ==========================================================

def dart_string(value):
    if value is None:
        return "null"

    value = str(value)
    value = value.replace("\\", "\\\\")
    value = value.replace("'", "\\'")
    value = value.replace("\n", "\\n")
    value = value.replace("\r", "\\r")
    value = value.replace("$", "\\$")

    return f"'{value}'"


def dart_bool(value):
    return "true" if bool(value) else "false"


def dart_int(value):
    if value is None:
        return "null"

    return str(value)


# ==========================================================
# EXTRACTION SQLITE
# ==========================================================

print(f"Déchiffrement et lecture de {JWDAT_FILE}...")
db_bytes = extract_db_from_jwdat(JWDAT_FILE)

tmp_fd, tmp_path = tempfile.mkstemp(suffix=".db")
try:
    with os.fdopen(tmp_fd, "wb") as tmp_file:
        tmp_file.write(db_bytes)

    conn = sqlite3.connect(tmp_path)
    conn.row_factory = sqlite3.Row

    scripts = conn.execute("""
    SELECT
        ScriptId,
        InternalName,
        DisplayName,
        IsBidirectional,
        IsRTL,
        IsCharacterSpaced,
        IsCharacterBreakable,
        SupportsCodeNames,
        HasSystemDigits
    FROM Script
    ORDER BY ScriptId
    """).fetchall()

    languages = conn.execute("""
    SELECT
        LanguageId,
        Symbol,
        EnglishName,
        VernacularName,
        IsoName,
        IsoAlpha2Code,
        IsoAlpha3Code,
        PrimaryIetfCode,
        PrimaryFallbackLanguageId,
        IsSignLanguage,
        ScriptId,
        AssociatedTextLanguageId
    FROM Language
    ORDER BY LanguageId
    """).fetchall()

    conn.close()
finally:
    if os.path.exists(tmp_path):
        os.remove(tmp_path)

print(f"{len(scripts)} scripts")
print(f"{len(languages)} langues")


# ==========================================================
# LECTURE WOL
# ==========================================================

print("Lecture WOL...")

response = requests.get(
    "https://wol.jw.org/fr/wol/sysl/r1/lp-e",
    headers=HEADERS,
    timeout=60,
    verify=False,
)
response.raise_for_status()

soup = BeautifulSoup(response.text, "html.parser")

# Ajout manuel de l'anglais (symbole MEPS "E") absent de la liste de sélection WOL
wol_data = {
    "E": {
        "rsconf": "r1",
        "lib": "lp-e",
    }
}

for a in soup.select("a[data-meps-symbol]"):
    symbol = a.get("data-meps-symbol", "").strip().upper()
    if not symbol:
        continue

    wol_data[symbol] = {
        "rsconf": a.get("data-rsconf", "").strip(),
        "lib": a.get("data-lib", "").strip(),
    }


# ==========================================================
# GÉNÉRATION DART : meps_scripts.dart
# ==========================================================

dart_scripts = [
    "// GENERATED FILE",
    "",
    "import 'package:everary/data/models/meps_script.dart';",
    "",
    "class MepsScripts {",
    "  const MepsScripts._();",
    "",
    "  static const List<MepsScript> all = [",
]

for s in scripts:
    dart_scripts.extend([
        "    MepsScript(",
        f"      scriptId: {s['ScriptId']},",
        f"      internalName: {dart_string(s['InternalName'])},",
        f"      displayName: {dart_string(s['DisplayName'])},",
        f"      isBidirectional: {dart_bool(s['IsBidirectional'])},",
        f"      isRtl: {dart_bool(s['IsRTL'])},",
        f"      isCharacterSpaced: {dart_bool(s['IsCharacterSpaced'])},",
        f"      isCharacterBreakable: {dart_bool(s['IsCharacterBreakable'])},",
        f"      supportsCodeNames: {dart_bool(s['SupportsCodeNames'])},",
        f"      hasSystemDigits: {dart_bool(s['HasSystemDigits'])},",
        "    ),",
    ])

dart_scripts.extend([
    "  ];",
    "",
    "  static final Map<int, MepsScript> byId = {",
    "    for (final script in all)",
    "      script.scriptId: script,",
    "  };",
    "}",
])


# ==========================================================
# GÉNÉRATION DART : meps_languages.dart
# ==========================================================

dart_languages = [
    "// GENERATED FILE",
    "",
    "import 'package:everary/data/models/meps_language.dart';",
    "",
    "class MepsLanguages {",
    "  const MepsLanguages._();",
    "",
    "  static const List<MepsLanguage> all = [",
]

for l in languages:
    symbol = (l["Symbol"] or "").upper()
    wol = wol_data.get(symbol, {})

    dart_languages.extend([
        "    MepsLanguage(",
        f"      languageId: {dart_int(l['LanguageId'])},",
        f"      symbol: {dart_string(l['Symbol'])},",
        f"      englishName: {dart_string(l['EnglishName'])},",
        f"      vernacularName: {dart_string(l['VernacularName'])},",
        f"      isoName: {dart_string(l['IsoName'])},",
        f"      isoAlpha2Code: {dart_string(l['IsoAlpha2Code'])},",
        f"      isoAlpha3Code: {dart_string(l['IsoAlpha3Code'])},",
        f"      primaryIetfCode: {dart_string(l['PrimaryIetfCode'])},",
        f"      primaryFallbackLanguageId: {dart_int(l['PrimaryFallbackLanguageId'])},",
        f"      associatedTextLanguageId: {dart_int(l['AssociatedTextLanguageId'])},",
        f"      isSignLanguage: {dart_bool(l['IsSignLanguage'])},",
        f"      scriptId: {dart_int(l['ScriptId'])},",
        f"      rsconf: {dart_string(wol.get('rsconf'))},",
        f"      lib: {dart_string(wol.get('lib'))},",
        "    ),",
    ])

dart_languages.extend([
    "  ];",
    "",
    "  static final Map<int, MepsLanguage> byId = {",
    "    for (final language in all)",
    "      language.languageId: language,",
    "  };",
    "",
    "  static final Map<String, MepsLanguage> bySymbol = {",
    "    for (final language in all)",
    "      language.symbol.toUpperCase(): language,",
    "  };",
    "",
    "  static MepsLanguage? fromId(int? id) => id == null ? null : byId[id];",
    "  static MepsLanguage? fromSymbol(String? s) =>",
    "      (s == null || s.isEmpty) ? null : bySymbol[s.toUpperCase()];",
    "",
    "  /// int (id) | String (symbole) | MepsLanguage -> MepsLanguage?",
    "  static MepsLanguage? resolve(dynamic v) =>",
    "      v is MepsLanguage ? v : v is int ? fromId(v) : v is String ? fromSymbol(v) : null;",
    "",
    "  /// Pour tous les JSON / lignes SQL, quelle que soit la clé utilisée",
    "  static MepsLanguage? fromJson(Map<String, dynamic>? j) {",
    "    if (j == null) return null;",
    "    return resolve(j['MepsLanguageId'])",
    "        ?? resolve(j['MepsLanguageIndex'])",
    "        ?? resolve(j['MepsLanguage'])     // int dans Location, String dans les médias",
    "        ?? resolve(j['LanguageSymbol']);",
    "  }",
    "}",
])

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
OUTPUT_SCRIPTS_FILE.write_text("\n".join(dart_scripts), encoding="utf-8")
OUTPUT_LANGUAGES_FILE.write_text("\n".join(dart_languages), encoding="utf-8")

print(f"✅ Généré : {OUTPUT_SCRIPTS_FILE}")
print(f"✅ Généré : {OUTPUT_LANGUAGES_FILE}")