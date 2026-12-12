#!/usr/bin/env bash
# Installe Everary pour l'utilisateur courant (sans root) :
# copie le bundle, l'icône et le lanceur dans ~/.local.
# Usage : ./linux/packaging/install.sh   (après `flutter build linux --release`)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
ICON_SRC="$ROOT/assets/icons/everary_desktop.png"

INSTALL_DIR="$HOME/.local/share/everary"
APPS_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/hicolor/512x512/apps"
APP_ID="nodemse.app.everary"   # = APPLICATION_ID dans linux/CMakeLists.txt

[ -x "$BUNDLE/everary" ] || { echo "Bundle introuvable : lance d'abord 'flutter build linux --release'"; exit 1; }

# 1. Application
rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
cp -r "$BUNDLE/." "$INSTALL_DIR/"

# 2. Icône (nom 'everary', celui utilisé par gtk_window_set_icon_name)
mkdir -p "$ICON_DIR"
cp "$ICON_SRC" "$ICON_DIR/everary.png"

# 3. Lanceur (le nom du fichier doit correspondre à l'application-id GTK)
mkdir -p "$APPS_DIR"
sed "s|@INSTALL_DIR@|$INSTALL_DIR|g" "$ROOT/linux/packaging/$APP_ID.desktop" > "$APPS_DIR/$APP_ID.desktop"
chmod +x "$APPS_DIR/$APP_ID.desktop"

# 4. Rafraîchir les caches (ignorer si absents)
update-desktop-database "$APPS_DIR" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

echo "Everary installé. Cherche-le dans le menu des applications."
