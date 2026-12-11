#!/usr/bin/env python3
"""Grace Tree / Specialization Web importer (user 2026-11-20): the GDD's node tables are the design source; this turns
them into data so the UI edges, validation and the registry all come from one graph (GDD §10: never hardcode twice).
    python3 tools/meta/import_gdd.py            # writes data/meta/grace_tree_v1.json + data/meta/specialization_v1.json
Revision overrides (v1.1 decisions: start-open grades/rarities, added family/body nodes) live in
tools/meta/revisions.py, applied after parsing, so the GDD text and the data never drift silently. Node names/texts then
go through tools/meta/tr_terms.py (English design jargon → the game's Turkish terms).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GDD = ROOT / "docs/design/archive/GDD_Lutuf_Uzmanlik_v1.md"
sys.path.insert(0, str(Path(__file__).parent))
import revisions  # noqa: E402
import tr_terms  # noqa: E402

ID_G = re.compile(r"^D[A-Z]?\d\d$")
ID_S = re.compile(r"^U[A-Z]?\d\d$")
TYPE_COST = {"Y": 1, "N": 2, "K": 3, "0": 0}
TYPE_NAME = {"Y": "road", "N": "notable", "K": "keystone", "0": "origin"}


def _ids(cell, pat):
    return re.findall(pat, cell)


def _prereq(cell, pat):
    """GDD prerequisite cell: 'A+B' = all, 'A / B' or 'A,B' = any; '—' = none. Returns (all, any)."""
    cell = cell.replace("`", "").strip()
    if cell in ("—", "-", ""):
        return [], []
    if "/" in cell:
        return [], _ids(cell, pat)
    if "+" in cell:
        return _ids(cell, pat), []
    ids = _ids(cell, pat)
    if "," in cell:
        return [], ids
    return ids, []


def parse(text):
    grace, spec = [], []
    section = ""
    for line in text.splitlines():
        if line.startswith("### "):
            section = line[4:].strip()
        if not line.startswith("| `"):
            continue
        c = [x.strip() for x in line.strip().strip("|").split("|")]
        nid = c[0].strip("`")
        if ID_G.match(nid) and len(c) >= 5:
            pa, pany = _prereq(c[2], r"D[A-Z]?\d\d")
            grace.append({"id": nid, "cost": int(c[1]), "parents_all": pa, "parents_any": pany,
                          "name_tr": c[3].replace("*", "").strip(), "text_tr": c[4], "section": section})
        elif ID_S.match(nid) and len(c) >= 6:
            t = c[1].strip()
            hybrid = "+" in c[2]
            nb = _ids(c[2], r"U[A-Z]?\d\d")
            gates = _ids(c[3], r"D[A-Z]?\d\d")
            spec.append({"id": nid, "type": TYPE_NAME[t], "cost": TYPE_COST[t],
                         "neighbors_any": [] if hybrid else nb, "requires_active_all": nb if hybrid else [],
                         "required_discovery_all": gates, "name_tr": c[4].replace("*", "").strip(),
                         "text_tr": c[5], "section": section})
    return grace, spec


def exclusive_groups(text):
    out = {}
    for line in text.splitlines():
        m = re.match(r"\|\s*`([a-z_]+)`\s*\|\s*`(U[A-Z]?\d\d)`.*?/\s*`(U[A-Z]?\d\d)`", line)
        if m:
            out[m.group(1)] = [m.group(2), m.group(3)]
    return out


def main():
    text = GDD.read_text()
    grace, spec = parse(text)
    groups = exclusive_groups(text)
    for g, ids in groups.items():
        for s in spec:
            if s["id"] in ids:
                s["exclusive_group"] = g
    grace, spec = revisions.apply(grace, spec)
    for n in grace + spec:                      # player-facing Turkish: GDD jargon → game terms (tools/meta/tr_terms.py)
        for k in ("name_tr", "text_tr"):
            n[k] = tr_terms.apply(n[k])
    out = ROOT / "data/meta"
    out.mkdir(parents=True, exist_ok=True)
    meta = {"version": 1, "source": "docs/design/archive/GDD_Lutuf_Uzmanlik_v1.md (v1.1)", "currency": "hrp"}
    (out / "grace_tree_v1.json").write_text(json.dumps({**meta, "root": "D00", "nodes": grace}, ensure_ascii=False, indent=1))
    (out / "specialization_v1.json").write_text(json.dumps({**meta, "hub": "U00", "capacity_max": 48,
        "origins": {"oath_rune": "U01", "oath_tower": "U02", "oath_merchant": "U03", "oath_explorer": "U04", "oath_artifact": "U05"},
        "exclusive_groups": groups, "nodes": spec}, ensure_ascii=False, indent=1))
    print(f"grace {len(grace)} nodes, specialization {len(spec)} nodes, exclusive groups {len(groups)}")


if __name__ == "__main__":
    main()
