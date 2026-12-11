#!/usr/bin/env bash
# Pull RuneCraft UI textures exported from Penpot into the game.
# In Penpot (page "HUD v3 · Stone"), every board named "rcui / <name>" is exported at 2x and uploaded as a
# file media object "rcui__<name>". This script reads the newest object per name from Penpot's database
# (read-only SELECT) and copies the stored PNG out of the backend's asset storage.
#   production/ui_design/pull_penpot_exports.sh [out_dir]      (default: assets/ui)
set -euo pipefail
cd "$(dirname "$0")/../.."
# Pull existing image fills used by the current Penpot screen boards, without re-rendering the art.
#   pull_penpot_exports.sh --manifest production/ui_design/hud8_media.json [out_dir]
if [ "${1:-}" = "--manifest" ]; then
  python3 - "${2:?Missing media manifest}" "${3:-assets/ui}" <<'PYMEDIA'
from pathlib import Path
import hashlib,json,subprocess,sys
root=Path.cwd().resolve();manifest=Path(sys.argv[1]).resolve();out=Path(sys.argv[2]).resolve()
if not manifest.is_relative_to(root) or not out.is_relative_to(root):raise SystemExit('Paths must stay inside project')
out.mkdir(parents=True,exist_ok=True);receipts=[]
for name,source in json.loads(manifest.read_text()).items():
    if not name.replace('_','').isalnum():raise SystemExit('Invalid output name')
    quoted=source.replace("'", "''")
    sql="select media_id from file_media_object where name = '"+quoted+"' order by created_at desc limit 1"
    media=subprocess.check_output(['docker','exec','penpot-penpot-postgres-1','psql','-U','penpot','-d','penpot','-At','-c',sql],text=True).strip()
    if not media:raise SystemExit('Missing Penpot media: '+source)
    key=media.replace('-','');target=out/(name+'.png')
    subprocess.run(['docker','cp','-q','penpot-penpot-backend-1:/opt/data/assets/'+key[:2]+'/'+key[2:4]+'/'+key[4:],str(target)],check=True)
    receipts.append({'output':str(target.relative_to(root)),'source_media_name':source,'media_id':media,'sha256':hashlib.sha256(target.read_bytes()).hexdigest()})
manifest.with_suffix('.receipt.json').write_text(json.dumps(receipts,ensure_ascii=False,indent=2)+'\n')
print('pulled',len(receipts),'existing Penpot screen textures into',out.relative_to(root))
PYMEDIA
  exit 0
fi
OUT="${1:-assets/ui}"
mkdir -p "$OUT"
n=0
while IFS='|' read -r name media; do
  [ -z "$name" ] && continue
  hex="${media//-/}"
  docker cp -q "penpot-penpot-backend-1:/opt/data/assets/${hex:0:2}/${hex:2:2}/${hex:4}" "$OUT/${name#rcui__}.png"
  n=$((n + 1))
done < <(docker exec penpot-penpot-postgres-1 psql -U penpot -d penpot -At -c \
  "select distinct on (name) name, media_id from file_media_object where name like 'rcui\_\_%' order by name, created_at desc")
echo "pulled $n textures into $OUT"
