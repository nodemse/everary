import re
import copy
import json
import zipfile
import urllib.request
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from svgpathtools import svg2paths

# Définition des chemins par rapport à l'emplacement du script (scripts/download_jw_fonts-css.py)
SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent

CUSTOM_SVG_DIR = SCRIPT_DIR / "fonts"
WEBAPP_DIR = PROJECT_ROOT / "assets" / "webapp"
WEBAPP_CSS_PATH = WEBAPP_DIR / "collector.css"
WEBAPP_FONTS_DIR = WEBAPP_DIR / "fonts"
ASSETS_FONTS_DIR = PROJECT_ROOT / "assets" / "fonts"
API_DIR = PROJECT_ROOT / "api"
API_ZIP_PATH = API_DIR / "fonts.zip"
APP_CONFIG_PATH = API_DIR / "app_config.json"
ICONS_DART_PATH = PROJECT_ROOT / "lib" / "core" / "ui" / "icons.dart"

# Polices intégrées en local dans assets/webapp/fonts (en plus de jw-icons-all-<hash>.woff)
WEBAPP_LOCAL_WOFF2 = {
    "NotoSans-Regular.woff2",
    "NotoSans-Italic.woff2",
    "NotoSans-Bold.woff2",
    "NotoSans-BoldItalic.woff2",
}

# Polices .ttf attendues dans assets/fonts/ (en plus de jw-icons-all.ttf)
ASSETS_LOCAL_TTF = {
    "NotoSans-Bold.ttf",
    "NotoSans-BoldItalic.ttf",
    "NotoSans-Italic.ttf",
    "NotoSans-Regular.ttf",
    "NotoNaskhArabic-Medium.ttf",
    "Wt-ClearTextGeorgian-Medium.ttf",
    "Wt-ClearTextJapanese-Medium.ttf",
    "NotoSerifArmenian-Regular.ttf",
    "NotoSerifBengali-Regular.ttf",
    "NotoSerifDevanagari-Regular.ttf",
    "NotoSerifGujarati-Regular.ttf",
    "NotoSerifHebrew-Regular.ttf",
    "NotoSerifKannada-Regular.ttf",
    "NotoSerifSinhala-Regular.ttf",
    "Wt-ClearText-Bold.ttf",
    "Wt-ClearText-Medium.ttf",
    "Wt-ClearText-MediumItalic.ttf",
}

# Icônes nécessitant matchTextDirection: true dans lib/core/ui/icons.dart
MATCH_TEXT_DIRECTION_ICONS = {
    "arrow_to_bar_left",
    "arrow_to_bar_left__bold",
    "arrow_to_bar_right",
    "arrow_to_bar_right__bold",
    "article_stack",
    "article_stack__fill",
    "checklist",
    "checklist__bold",
    "chevron_double_left",
    "chevron_double_left__bold",
    "chevron_double_right",
    "chevron_double_right__bold",
    "chevron_left",
    "chevron_left__bold",
    "chevron_right",
    "chevron_right__bold",
    "document_speaker",
    "list_bulleted",
    "outline",
    "outline__bold",
    "share",
    "share__fill",
    "sheep",
    "sheep__fill",
    "square_arrow_diagonal_up",
    "square_arrow_diagonal_up__fill",
    "triangle_double_left",
    "triangle_double_left__fill",
    "triangle_double_right",
    "triangle_double_right__fill",
    "triangle_to_bar_left",
    "triangle_to_bar_left__fill",
    "triangle_to_bar_right",
    "triangle_to_bar_right__fill",
    "triangles_left_right",
    "triangles_left_right__fill",
}

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
}


def download_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=30) as response:
        return response.read()


def clean_css_font_sources(css_text: str) -> str:
    """
    Remplace chaque propriété `src:` par la meilleure police unique disponible
    selon l'ordre de priorité : woff2 > woff > ttf, et réécrit le chemin en `fonts/<fichier>`.
    """
    def simplify_src_declaration(match: re.Match) -> str:
        src_value = match.group(1)
        urls = re.findall(r'url\(["\']?([^"\')?#]+)(?:\?[^"\')]*)?(?:#[^"\')]*)?["\']?\)', src_value)
        if not urls:
            return match.group(0)

        by_ext = {}
        for u in urls:
            ext = Path(u).suffix.lower().lstrip(".")
            if ext in ("woff2", "woff", "ttf") and ext not in by_ext:
                by_ext[ext] = Path(u).name

        for preferred_ext, fmt_name in (("woff2", "woff2"), ("woff", "woff"), ("ttf", "truetype")):
            if preferred_ext in by_ext:
                filename = by_ext[preferred_ext]
                return f'src: url("fonts/{filename}") format("{fmt_name}")'

        return match.group(0)

    cleaned = re.sub(r'src\s*:\s*([^;}]+)', simplify_src_declaration, css_text)
    cleaned = re.sub(
        r'url\((["\']?)https?://[^"\')?#]+/([^/"\')?#]+\.(?:woff2?|ttf|eot|svg))(?:\?[^"\')]*)?(?:#[^"\')]*)?\1\)',
        r'url(\1fonts/\2\1)',
        cleaned,
    )
    return cleaned


def append_custom_icons_to_css(css_text: str, custom_icons: list[tuple[str, int]]) -> str:
    """
    Ajoute les règles CSS `.jwf-jw-icons-all.jwi-<nom>:before { content: "<glyph>" }`
    juste après le dernier `.jwf-jw-icons-all.jwi-...` existant dans collector.css.
    """
    if not custom_icons:
        return css_text

    new_blocks = []
    for css_name, codepoint in custom_icons:
        char_literal = chr(codepoint)
        new_blocks.append(
            f'.jwf-jw-icons-all.jwi-{css_name}:before {{\n    content: "{char_literal}"\n}}'
        )
    addition = "\n\n" + "\n\n".join(new_blocks)

    matches = list(re.finditer(r'\.jwf-jw-icons-all\.jwi-[a-zA-Z0-9_-]+(?:::?before)?\s*\{[^}]*\}', css_text))
    if matches:
        last_end = matches[-1].end()
        return css_text[:last_end] + addition + css_text[last_end:]

    return css_text.rstrip() + addition + "\n"


def get_svg_viewbox(svg_path: Path) -> tuple[float, float, float, float]:
    """Extrait le viewBox (min_x, min_y, width, height) d'un fichier SVG."""
    tree = ET.parse(svg_path)
    root = tree.getroot()
    viewbox = root.attrib.get("viewBox")
    if viewbox:
        parts = [float(v) for v in re.split(r'[\s,]+', viewbox.strip()) if v]
        if len(parts) == 4:
            return parts[0], parts[1], parts[2], parts[3]
    width = float(re.sub(r'[^0-9.]', '', root.attrib.get("width", "24")) or 24)
    height = float(re.sub(r'[^0-9.]', '', root.attrib.get("height", "24")) or 24)
    return 0.0, 0.0, width, height


def measure_official_glyph_box(font: TTFont) -> tuple[int, int, int, int, int]:
    """
    Mesure la boîte optique réelle (xMin, yMin, xMax, yMax) et l'advanceWidth
    des glyphes existants de la police officielle afin d'adapter les SVG exactement à leur taille.
    """
    glyf_table = font["glyf"]
    hmtx_table = font["hmtx"]
    cmap = font.getBestCmap()

    x_mins, y_mins, x_maxs, y_maxs, advances = [], [], [], [], []
    for gname in cmap.values():
        if gname not in glyf_table or gname not in hmtx_table.metrics:
            continue
        g = glyf_table[gname]
        if g.numberOfContours > 0:
            x_mins.append(g.xMin)
            y_mins.append(g.yMin)
            x_maxs.append(g.xMax)
            y_maxs.append(g.yMax)
            advances.append(hmtx_table[gname][0])

    if not advances:
        upm = font["head"].unitsPerEm
        return int(upm * 0.1), int(upm * -0.1), int(upm * 0.9), int(upm * 0.8), upm

    x_mins.sort()
    y_mins.sort()
    x_maxs.sort()
    y_maxs.sort()
    mid = len(x_mins) // 2

    standard_advance = max(set(advances), key=advances.count)
    return x_mins[mid], y_mins[mid], x_maxs[mid], y_maxs[mid], standard_advance


def draw_svg_into_ttglyph(
    svg_path: Path,
    glyph_set,
    target_box: tuple[int, int, int, int],
):
    """
    Convertit un SVG en glyphe TrueType en l'adaptant exactement à la boîte optique
    des icônes officielles de la police (taille, centrage X et ligne de base Y).
    """
    min_x, min_y, vb_w, vb_h = get_svg_viewbox(svg_path)
    box_x_min, box_y_min, box_x_max, box_y_max = target_box

    target_w = box_x_max - box_x_min
    target_h = box_y_max - box_y_min

    scale = min(target_w / vb_w, target_h / vb_h)
    scaled_w = vb_w * scale
    scaled_h = vb_h * scale

    x_offset = box_x_min + (target_w - scaled_w) / 2.0
    y_top = box_y_max - (target_h - scaled_h) / 2.0

    def transform_pt(pt: complex) -> tuple[int, int]:
        x = round(x_offset + (pt.real - min_x) * scale)
        y = round(y_top - (pt.imag - min_y) * scale)
        return x, y

    paths, _ = svg2paths(str(svg_path))
    pen = TTGlyphPen(glyph_set)

    for path in paths:
        if len(path) == 0:
            continue
        subpaths = path.continuous_subpaths()
        for sub in subpaths:
            start_pt = transform_pt(sub[0].start)
            pen.moveTo(start_pt)
            for seg in sub:
                steps = 1 if seg.__class__.__name__ == "Line" else 12
                for s in range(1, steps + 1):
                    t = s / steps
                    pt = transform_pt(seg.point(t))
                    pen.lineTo(pt)
            pen.closePath()

    return pen.glyph()


def process_font_and_generate_icons(
    ttf_path: Path, woff_path: Path | None
) -> list[tuple[str, int]]:
    """
    1. Ouvre jw-icons-all.ttf avec recalcBBoxes=False pour ne jamais altérer les glyphes existants.
    2. Ajoute les SVG de scripts/fonts/ directement dans jw-icons-all.ttf (et .woff)
       calibrés sur la boîte optique médiane des icônes officielles.
    3. Génère lib/core/ui/icons.dart avec une seule famille (_kFontFam = 'jw-icons-all').
    """
    print(f"\n🎨 Traitement de {ttf_path.relative_to(PROJECT_ROOT)} et des SVG personnalisés...")

    if not ttf_path.exists():
        print(f"  ❌ Police introuvable : {ttf_path}")
        return []

    # recalcBBoxes=False et recalcTimestamp=False préservent les données binaires existantes
    font = TTFont(str(ttf_path), recalcBBoxes=False, recalcTimestamp=False)

    # Sauvegarde des métriques globales d'origine
    orig_head = copy.deepcopy(font["head"])
    orig_hhea = copy.deepcopy(font["hhea"])
    orig_os2 = copy.deepcopy(font["OS/2"]) if "OS/2" in font else None

    # Sauvegarde des métriques individuelles (advanceWidth, lsb) de tous les glyphes existants
    orig_hmtx = dict(font["hmtx"].metrics)

    cmap = font.getBestCmap()
    parsed_icons: dict[str, int] = {}
    for codepoint, raw_name in cmap.items():
        if raw_name in (".notdef", ".null", "nonmarkingreturn", "space"):
            continue
        clean_name = re.sub(r'^jw-icon-', '', raw_name).replace("-", "_")
        if clean_name not in parsed_icons or codepoint < parsed_icons[clean_name]:
            parsed_icons[clean_name] = codepoint

    box_x_min, box_y_min, box_x_max, box_y_max, standard_advance = measure_official_glyph_box(font)
    next_codepoint = (max(parsed_icons.values()) + 1) if parsed_icons else 0xE600
    added_custom_icons: list[tuple[str, int]] = []

    CUSTOM_SVG_DIR.mkdir(parents=True, exist_ok=True)
    svg_files = sorted(CUSTOM_SVG_DIR.glob("*.svg"), key=lambda p: p.stem.lower())

    if svg_files:
        print(f"  ➕ {len(svg_files)} icône(s) SVG trouvée(s) dans {CUSTOM_SVG_DIR.relative_to(PROJECT_ROOT)} :")
        glyph_order = list(font.getGlyphOrder())
        glyph_set = font.getGlyphSet()
        glyf_table = font["glyf"]
        hmtx_table = font["hmtx"]

        for svg_file in svg_files:
            raw_stem = svg_file.stem
            glyph_name = raw_stem
            css_name = raw_stem.replace("_", "-")
            dart_name = re.sub(r'[^a-zA-Z0-9_]', '_', raw_stem.replace("-", "_"))

            try:
                tt_glyph = draw_svg_into_ttglyph(
                    svg_path=svg_file,
                    glyph_set=glyph_set,
                    target_box=(box_x_min, box_y_min, box_x_max, box_y_max),
                )

                if glyph_name not in glyph_order:
                    glyph_order.append(glyph_name)
                    font.setGlyphOrder(glyph_order)

                glyf_table[glyph_name] = tt_glyph
                tt_glyph.recalcBounds(glyf_table)
                lsb = getattr(tt_glyph, "xMin", 0)
                hmtx_table[glyph_name] = (standard_advance, lsb)

                for subtable in font["cmap"].tables:
                    if subtable.isUnicode():
                        subtable.cmap[next_codepoint] = glyph_name

                parsed_icons[dart_name] = next_codepoint
                added_custom_icons.append((css_name, next_codepoint))
                print(f"    • {svg_file.name} -> JwIcons.{dart_name} / .jwi-{css_name} (0x{next_codepoint:04X})")
                next_codepoint += 1
            except Exception as e:
                print(f"    ❌ Erreur lors de l'import de {svg_file.name} : {e}")

        # Restaure les advanceWidth et lsb exacts de chaque glyphe d'origine
        for gname, metric_val in orig_hmtx.items():
            hmtx_table[gname] = metric_val

        # Restaure les métriques globales d'origine (head, hhea, OS/2)
        font["head"] = orig_head
        font["hhea"] = orig_hhea
        if orig_os2 is not None:
            font["OS/2"] = orig_os2

        if "post" in font:
            font["post"].formatType = 2.0
            font["post"].extraNames = []
            font["post"].mapping = {}

        # Sauvegarde sans recalculer les bboxes ni réordonner les tables
        font.save(str(ttf_path), reorderTables=False)
        print(f"  ✅ {ttf_path.relative_to(PROJECT_ROOT)} sauvegardé (1 seul fichier, métriques verrouillées).")

        if woff_path and woff_path.exists():
            font.flavor = "woff"
            font.save(str(woff_path), reorderTables=False)
            print(f"  ✅ {woff_path.relative_to(PROJECT_ROOT)} mis à jour.")

    font.close()

    # Génération de lib/core/ui/icons.dart trié par code hexadécimal croissant
    sorted_icons = sorted(parsed_icons.items(), key=lambda item: item[1])

    lines = [
        "import 'package:material_ui/material_ui.dart';",
        "",
        "class JwIcons {",
        "  static const _kFontFam = 'jw-icons-all';",
        "",
    ]

    for name, code_int in sorted_icons:
        hex_formatted = f"0x{code_int:04X}"
        if name in MATCH_TEXT_DIRECTION_ICONS:
            lines.append(
                f"  static const IconData {name} = IconData({hex_formatted}, fontFamily: _kFontFam, matchTextDirection: true);"
            )
        else:
            lines.append(
                f"  static const IconData {name} = IconData({hex_formatted}, fontFamily: _kFontFam);"
            )

    lines.append("}")
    lines.append("")

    ICONS_DART_PATH.parent.mkdir(parents=True, exist_ok=True)
    ICONS_DART_PATH.write_text("\n".join(lines), encoding="utf-8")
    print(f"  ✅ {len(sorted_icons)} icônes générées dans {ICONS_DART_PATH.relative_to(PROJECT_ROOT)}")

    return added_custom_icons


def main():
    asset_id = input("Entrez l'identifiant (ex: 111f35ab7d) : ").strip()
    if not asset_id:
        print("❌ Identifiant invalide.")
        return

    base_url = f"https://www.jw.org/assets/ct/{asset_id}"
    css_url = f"{base_url}/collector.css"

    WEBAPP_DIR.mkdir(parents=True, exist_ok=True)
    WEBAPP_FONTS_DIR.mkdir(parents=True, exist_ok=True)
    ASSETS_FONTS_DIR.mkdir(parents=True, exist_ok=True)
    API_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Téléchargement de collector.css brut
    print(f"\n📥 Téléchargement de {css_url}...")
    try:
        css_bytes = download_bytes(css_url)
        raw_css_text = css_bytes.decode("utf-8")
    except Exception as e:
        print(f"❌ Erreur lors du téléchargement du CSS : {e}")
        return

    # 2. Extraction des .ttf depuis le CSS pour assets/fonts/
    print("\n📂 Mise à jour de assets/fonts/...")
    raw_ttf_urls = re.findall(r'url\(["\']?([^"\')?#]+\.ttf)["\']?\)', raw_css_text)
    ttf_map = {}
    for raw_url in raw_ttf_urls:
        full_url = raw_url if raw_url.startswith("http") else f"{base_url}/{raw_url.lstrip('/')}"
        filename = Path(raw_url).name
        if filename.startswith("jw-icons-all-") and filename.endswith(".ttf"):
            filename = "jw-icons-all.ttf"
        ttf_map[filename] = full_url

    expected_ttfs = {"jw-icons-all.ttf"} | ASSETS_LOCAL_TTF
    for filename in sorted(expected_ttfs):
        if filename in ttf_map:
            try:
                target_ttf = ASSETS_FONTS_DIR / filename
                target_ttf.write_bytes(download_bytes(ttf_map[filename]))
                print(f"  ✅ {filename}")
            except Exception as e:
                print(f"  ❌ Échec pour {filename} : {e}")
        else:
            print(f"  ⚠️ {filename} introuvable dans le CSS (conservé si déjà présent localement).")

    # 3. Mise à jour de jw-icons-all-<hash>.woff dans assets/webapp/fonts/
    print("\n📂 Mise à jour de assets/webapp/fonts/...")
    target_woff = None
    woff_match = re.search(r'url\(["\']?(fonts/jw-icons-all-[a-zA-Z0-9]+\.woff)["\']?\)', raw_css_text)
    if woff_match:
        woff_rel_url = woff_match.group(1)
        woff_filename = Path(woff_rel_url).name
        woff_url = f"{base_url}/{woff_rel_url}"

        for old_file in WEBAPP_FONTS_DIR.glob("jw-icons-all-*.woff"):
            old_file.unlink()

        target_woff = WEBAPP_FONTS_DIR / woff_filename
        target_woff.write_bytes(download_bytes(woff_url))
        print(f"  ✅ {woff_filename}")
    else:
        print("  ⚠️ Aucun fichier jw-icons-all-*.woff trouvé dans le CSS.")

    # 4. Extraction de toutes les URLs .woff2 depuis le CSS
    raw_woff2_urls = re.findall(r'url\(["\']?([^"\')?#]+\.woff2)["\']?\)', raw_css_text)
    woff2_map = {}
    for raw_url in raw_woff2_urls:
        full_url = raw_url if raw_url.startswith("http") else f"{base_url}/{raw_url.lstrip('/')}"
        filename = Path(raw_url).name
        woff2_map[filename] = full_url

    print(f"\n🔍 {len(woff2_map)} polices .woff2 uniques détectées dans le CSS.")

    for filename in sorted(WEBAPP_LOCAL_WOFF2):
        if filename in woff2_map:
            target_path = WEBAPP_FONTS_DIR / filename
            target_path.write_bytes(download_bytes(woff2_map[filename]))
            print(f"  ✅ {filename} (webapp)")
        else:
            print(f"  ⚠️ {filename} introuvable dans le CSS !")

    # 5. Fusion des SVG de scripts/fonts/ dans jw-icons-all.ttf + génération de icons.dart
    added_custom_icons = process_font_and_generate_icons(
        ASSETS_FONTS_DIR / "jw-icons-all.ttf", target_woff
    )

    # 6. Nettoyage du CSS + ajout des règles `.jwf-jw-icons-all.jwi-...` des SVG personnalisés
    cleaned_css_text = clean_css_font_sources(raw_css_text)
    cleaned_css_text = append_custom_icons_to_css(cleaned_css_text, added_custom_icons)
    WEBAPP_CSS_PATH.write_text(cleaned_css_text, encoding="utf-8")
    print(f"\n✅ CSS nettoyé et enrichi sauvegardé dans : {WEBAPP_CSS_PATH.relative_to(PROJECT_ROOT)}")

    # 7. Création de api/fonts.zip (toutes les .woff2 SAUF celles de assets/webapp/fonts)
    existing_webapp_fonts = {f.name for f in WEBAPP_FONTS_DIR.iterdir() if f.is_file()}
    zip_candidates = {
        name: url for name, url in woff2_map.items()
        if name not in existing_webapp_fonts
    }

    print(f"\n📦 Création de {API_ZIP_PATH.relative_to(PROJECT_ROOT)} ({len(zip_candidates)} polices)...")
    with zipfile.ZipFile(API_ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for idx, (filename, url) in enumerate(sorted(zip_candidates.items()), start=1):
            try:
                print(f"  [{idx}/{len(zip_candidates)}] Téléchargement de {filename}...")
                font_data = download_bytes(url)
                zf.writestr(filename, font_data)
            except Exception as e:
                print(f"  ❌ Échec pour {filename} ({url}) : {e}")

    print("✅ Archive api/fonts.zip générée avec succès.")

    # 8. Mise à jour de api/app_config.json
    if APP_CONFIG_PATH.exists():
        print(f"\n📝 Mise à jour de {APP_CONFIG_PATH.relative_to(PROJECT_ROOT)}...")
        config = json.loads(APP_CONFIG_PATH.read_text(encoding="utf-8"))

        fonts_cfg = config.setdefault("resources", {}).setdefault("fonts", {})
        old_version = fonts_cfg.get("version", 0)
        new_version = old_version + 1
        now_iso = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

        fonts_cfg["version"] = new_version
        fonts_cfg["updatedAt"] = now_iso

        APP_CONFIG_PATH.write_text(
            json.dumps(config, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        print(f"  ✅ Version : {old_version} -> {new_version}")
        print(f"  ✅ updatedAt : {now_iso}")
    else:
        print(f"\n⚠️ Fichier introuvable : {APP_CONFIG_PATH}")

    print("\n🎉 Terminé !")


if __name__ == "__main__":
    main()