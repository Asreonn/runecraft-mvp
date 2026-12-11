set -e
cd /home/claude/runecraft-mvp
PYTHONPATH=tools python3 -B -c "from pathlib import Path; from asset_factory_2d.core.service import Service; from asset_factory_2d.exporters.runtime import publish; print(publish(Service(jobs=4), output=Path('tests/artifacts/duet_after10')))" | tail -1
IDS=$(cd tests/artifacts/duet_after10 && for d in icon.ui.* icon.ability.* icon.artifact.*; do [ -d "$d" ] || continue; if [ ! -d "../../../assets/ui/f2d/$d" ] || ! diff -rq "../../../assets/ui/f2d/$d" "$d" >/dev/null; then echo $d; fi; done)
echo "count: $(echo $IDS | wc -w)"
for id in $IDS; do rm -rf "assets/ui/f2d/$id"; cp -r "tests/artifacts/duet_after10/$id" assets/ui/f2d/; done
PYTHONPATH=tools python3 -B - $IDS <<'PY'
import json, sys
from pathlib import Path
from asset_factory_2d.core.errors import write_json
m=json.load(open('assets/ui/f2d/manifest.json')); b=json.load(open('tests/artifacts/duet_after10/manifest.json'))
for k in sys.argv[1:]: m['entries'][k]=b['entries'][k]
write_json(Path('assets/ui/f2d/manifest.json'), m); print("manifest", len(m['entries']))
PY
