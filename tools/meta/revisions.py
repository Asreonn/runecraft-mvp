"""v1.1 bookkeeping on top of the GDD tables (user decisions 2026-11-20). The GDD rows already carry the v1.1 costs,
texts and added nodes; this file only records what changed so the data keeps the v1 numbers for reporting."""

import json
from pathlib import Path

# Free, auto-granted start foundations (G1–G3 grades, rare/epic bodies are open in the game): id → GDD v1 cost.
START_OPEN = {"DR11": 1, "DR12": 2, "DT08": 1, "DT09": 2, "DT12": 1, "DT13": 2}
# Nodes added in v1.1 for real content the GDD had no faithful node for (not substitutions).
ADDED = {"DR23", "DR24", "DT20", "DT21"}
# Grade gates (user 2026-11-20): G4/G5 keep their tree links, but the content-specific parent (a family/body purchase,
# a catalyst that does not exist yet) becomes a drawn link and the gate becomes varied-play account stats.
# The single source is data/meta/meta_rules_v1.json "grade_gates"; the GDD rows must still list the original parents.
_RULES = json.loads((Path(__file__).resolve().parents[2] / "data/meta/meta_rules_v1.json").read_text())
GRADE_GATES = {k: v for k, v in _RULES["grade_gates"].items() if k != "doc"}

# v1.2 (user 2026-11-20: "skill tree links look random, not tidy like PoE2 — fix systemic bad links; apply what you
# see fit"): hybrid bridges only join NEIGHBOURING sectors of the web's ring (tools/meta/spec_layout.py order). These
# hybrids were re-parented in the GDD table (one sector of the theme kept); id → GDD v1 parents, for reporting.
HYBRIDS_V12 = {'UX03': 'UC15+UP09', 'UX04': 'UI08+UT09', 'UX09': 'US09+UT13', 'UX10': 'US12+UA11', 'UX11': 'UM09+UC23', 'UX12': 'UC22+UF11', 'UX13': 'UF10+UT20', 'UX14': 'UI06+UA10', 'UX15': 'UE10+UT19', 'UX19': 'US16+UT23'}


def apply(grace, spec):
    for g in grace:
        if g["id"] in START_OPEN:
            assert g["cost"] == 0, g["id"] + " must be free in the GDD v1.1 table"
            g["start_open"] = True
            g["cost_gdd_v1"] = START_OPEN[g["id"]]
        if g["id"] in ADDED:
            g["added_in"] = "v1.1"
        gate = GRADE_GATES.get(g["id"])
        if gate:
            gdd = sorted(g["parents_all"])
            assert gdd == sorted(gate["parents_all"] + gate["links_visual"]), g["id"] + " GDD parents changed: " + str(gdd)
            g["parents_gdd_v1"] = g["parents_all"]
            g["parents_all"] = list(gate["parents_all"])
            g["links_visual"] = list(gate["links_visual"])
            g["requirements"] = [dict(r) for r in gate["requirements"]]
    for n in spec:
        if n["id"] in HYBRIDS_V12:
            n["parents_gdd_v1"] = HYBRIDS_V12[n["id"]]
    return grace, spec
