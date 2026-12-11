"""Reads the game's own rune and tree data (data/rune_mechanics_v1.json, data/meta/*.json, scripts/locale/en.json) so
the round 9 mockups show real names, abilities and numbers."""
import json, re
R = "/home/claude/runecraft-mvp/"
EN = json.load(open(R + "scripts/locale/en.json"))
MECH = json.load(open(R + "data/rune_mechanics_v1.json"))
RUNES = MECH["runes"]

def stats(rid, grade):
    out = {}
    for g in range(1, grade + 1):
        out.update(RUNES[rid]["grades"].get(str(g), {}))
    return out

def _num(v):
    if isinstance(v, float) and v.is_integer(): return str(int(v))
    if isinstance(v, float): return f"{v:.1f}".rstrip("0").rstrip(".")
    return str(v)

def fill(tmpl, st):
    def rep(m):
        k = m.group(1)
        if k in st: return _num(st[k])
        if k.endswith("_pct") and k[:-4] in st: return _num(round(st[k[:-4]] * 100))
        if k.endswith("_pct_pct") and k[:-8] in st: return _num(round(st[k[:-8]] * 100))
        for cand in (k.replace("op_", ""),):
            if cand in st: return _num(st[cand])
        return "?"
    return re.sub(r"\{([a-z0-9_]+)\}", rep, tmpl)

def rune_name(rid): return EN["runes"][rid]["name"]
def identity(rid): return EN["runes"][rid]["identity"]
def abilities(rid): return RUNES[rid]["abilities"]
def ab_name(rid, aid): return EN["runes"][rid]["abilities"][aid]["name"]
def ab_short(rid, aid, grade): return fill(EN["runes"][rid]["abilities"][aid]["short"], stats(rid, max(grade, next(a["grade"] for a in RUNES[rid]["abilities"] if a["id"] == aid))))
def ui(k, default=None): return EN["ui"].get(k, default if default is not None else k)
ROMAN = ["", "I", "II", "III", "IV", "V"]

if __name__ == "__main__":
    for a in abilities("ice"): print(a["grade"], ab_name("ice", a["id"]), "—", ab_short("ice", a["id"], 4))
    for a in abilities("fire"): print(a["grade"], ab_name("fire", a["id"]), "—", ab_short("fire", a["id"], 3))
