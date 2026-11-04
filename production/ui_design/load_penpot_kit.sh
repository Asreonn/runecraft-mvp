#!/usr/bin/env bash
# Serve the Penpot generator kits to the Penpot MCP plugin through the frontend's own origin (the plugin cannot read
# local files and cross-origin fetches are blocked). In execute_code then:
#   for (const f of ['penpot_stone_v4', 'penpot_v8_kit']) {
#     const src = await (await fetch('/images/rcmock/' + f + '.svg')).text();
#     new Function('storage', 'penpot', 'penpotUtils', src)(storage, penpot, penpotUtils);
#   }
# (.svg is the extension nginx serves raw; .txt / .js are redirected.)
set -euo pipefail
cd "$(dirname "$0")"
docker exec penpot-penpot-frontend-1 mkdir -p /var/www/app/images/rcmock
for f in penpot_stone_v4 penpot_v8_kit penpot_repair9 penpot_pack12 penpot_tab12 penpot_thin13 penpot_pack13 penpot_card13; do
  docker cp "$f.js" "penpot-penpot-frontend-1:/var/www/app/images/rcmock/$f.svg"
done
echo "kits served at /images/rcmock/{penpot_stone_v4,penpot_v8_kit,penpot_repair9,penpot_pack12,penpot_tab12,penpot_thin13,penpot_pack13,penpot_card13}.svg"
