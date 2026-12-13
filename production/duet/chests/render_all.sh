#!/bin/sh
# Rebuild every chest (GLB + closed/open renders) and the contact sheet.
cd "$(dirname "$0")"
for id in chest_rune_s chest_rune_l chest_rune_m chest_tower_s chest_tower_l chest_tower_m \
          chest_artifact_s chest_artifact_l chest_artifact_m chest_gambler; do
  python3 $id/$id.py 2>&1 | grep -E "^\[chest|Traceback|Error:"
done
python3 contact_sheet.py contact_sheet.png
