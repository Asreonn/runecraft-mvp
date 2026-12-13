set -e
cd /home/claude/runecraft-mvp
PYTHONPATH=tools python3 -B -c "from pathlib import Path; from asset_factory_2d.core.service import Service; from asset_factory_2d.exporters.runtime import publish; print(publish(Service(jobs=4), output=Path('tests/artifacts/duet_after9')))" | tail -1
IDS=$(cd tests/artifacts && diff -rq duet_after7 duet_after9 | grep -v manifest.json | sed -n 's/^Only in duet_after9: //p'; cd duet_after9 && for d in */; do d=${d%/}; [ -d ../duet_after7/$d ] && ! diff -rq ../duet_after7/$d $d >/dev/null && echo $d; done; true)
echo "ids: $IDS"
for id in $IDS; do rm -rf "assets/ui/f2d/$id"; cp -r "tests/artifacts/duet_after9/$id" assets/ui/f2d/; done
PYTHONPATH=tools python3 -B - $IDS <<'PY'
import json, sys
from pathlib import Path
from asset_factory_2d.core.errors import write_json
m=json.load(open('assets/ui/f2d/manifest.json')); b=json.load(open('tests/artifacts/duet_after9/manifest.json'))
for k in sys.argv[1:]: m['entries'][k]=b['entries'][k]
write_json(Path('assets/ui/f2d/manifest.json'), m); print(len(m['entries']))
PY
