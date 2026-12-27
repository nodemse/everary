#!/usr/bin/env bash
# Construit la version web dans docs/app/, publiée par GitHub Pages sur /everary/app/.
#   EVERARY_PROXY=https://….workers.dev scripts/build_web.sh
# Sans relais (voir web_proxy/worker.js), ni le catalogue ni les publications ne se chargent.
set -euo pipefail
cd "$(dirname "$0")/.."

[ -n "${EVERARY_PROXY:-}" ] || echo "Attention : sans EVERARY_PROXY, ni le catalogue ni les publications ne se chargeront."
flutter build web --release --base-href /everary/app/ --dart-define=EVERARY_PROXY="${EVERARY_PROXY:-}"

# CanvasKit vient du CDN de Flutter.
rm -rf build/web/canvaskit build/web/flutter.js.map build/web/.last_build_id
rm -rf docs/app
cp -r build/web docs/app
du -sh docs/app
