#!/usr/bin/env bash
# CLI persistence, bounded combat, terminal state and legacy/native checkpoint admission.
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts/player-cli
python3 - <<'PY'
import json
from pathlib import Path
p=Path('tests/artifacts/player-cli')
(p/'empty.json').write_text('[]')
(p/'wave.json').write_text(json.dumps([{'type':'start_wave'}]))
PY
bash tools/play_turn.sh --new --seed 3 --actions tests/artifacts/player-cli/wave.json --max-seconds 0.2 --out tests/artifacts/player-cli/cap
bash tools/play_turn.sh --load tests/artifacts/player-cli/cap/save.json --actions tests/artifacts/player-cli/empty.json --out tests/artifacts/player-cli/continued
bash tools/play_turn.sh --load tests/artifacts/player-cli/continued/save.json --actions tests/artifacts/player-cli/wave.json --out tests/artifacts/player-cli/lost
bash tools/play_turn.sh --load tests/artifacts/player-cli/lost/save.json --actions tests/artifacts/player-cli/empty.json --out tests/artifacts/player-cli/lost-again
bash tools/play_turn.sh --load tests/artifacts/player-smoke-native.json --actions tests/artifacts/player-cli/empty.json --out tests/artifacts/player-cli/native
python3 - <<'PY'
import json
from pathlib import Path
p=Path('tests/artifacts/player-cli')
def read(name): return json.loads((p/name/'observation.json').read_text())
assert read('cap')['decision']=='simulation_cap'
assert 0 < read('cap')['simulated_seconds'] <= 0.2
assert read('continued')['decision']=='build' and read('continued')['hud']['wave']==1
assert read('continued')['last_wave']['leaks']==18, 'partial turn must retain full-wave counters'
assert read('lost')['decision']=='castle_lost' and read('lost')['hud']['castle_hp']==0 and read('lost')['hud']['wave_plaque']=='LOST'
assert read('lost-again')['decision']=='castle_lost' and read('lost-again')['hud']['castle_hp']==0
assert read('lost')['hud']['mana']==read('lost-again')['hud']['mana'], 'no terminal income'
assert read('native')['hud']['wave']==3 and len(read('native')['towers'])==2
print('PLAYER_CLI 8/8')
PY
