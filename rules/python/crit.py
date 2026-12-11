"""Critical hits — Python twin of scripts/crit.gd (ST3, 2026-11-23). Same contract (data/meta/progression_v1.json
"crit", per-body bases data/tower_bodies_v2.json):
  * one roll when a tower creates an attack (Tower.root_ctx), the snapshot rides in Ctx.crit to every dependent hit;
  * only NATIVE ops (op.depth == 0, not a mini summon) use it unless the world has graft_crit (Total Crit);
  * a DoT stack stores the multiplier of its application (stack_mult, aligned with stack_left); ticks use the mean and
    never roll;
  * off unless World.crit_on (new runs; the reference scenarios stay crit-free).
The roll is a stable hash of (seed, tower, attack number) — independent of every other random stream."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RULES = json.loads((ROOT / "data/meta/progression_v1.json").read_text())["crit"]
BODIES = json.loads((ROOT / "data/tower_bodies_v2.json").read_text())["bodies"]


def base(body_id=""):
    d = RULES["default"]
    b = BODIES.get(body_id or "", {})
    return {"chance": float(b.get("crit_chance", d["chance"])), "mult": float(b.get("crit_mult", d["mult"]))}


def values(world, body_id=""):
    b = base(body_id)
    chance = (b["chance"] + float(world.crit_mods.get("crit_chance_flat", 0.0)))
    if "crit_chance_set" in world.crit_mods:
        chance = float(world.crit_mods["crit_chance_set"])
    mult = b["mult"] + float(world.crit_mods.get("crit_mult_flat", 0.0))
    mods = getattr(world, "mods", None)
    if mods is not None:
        ctx = {"body": body_id, "mechanic": str(BODIES.get(body_id or "", {}).get("mechanic", ""))}
        chance = mods.value("crit_chance", chance, ctx)
        mult = mods.value("crit_mult", mult, ctx)
    return {"chance": min(1.0, max(0.0, chance)), "mult": max(1.0, mult)}


def roll(world, tower_id, serial, body_id=""):
    if not getattr(world, "crit_on", False):
        return None
    v = values(world, body_id)
    h = hashlib.sha256(("%d|%d|%d|crit" % (int(getattr(world, "seed", 0)), int(tower_id), int(serial))).encode()).digest()
    r = int.from_bytes(h[:8], "big") / float(1 << 64)
    world.stats["crit.roll"] = world.stats.get("crit.roll", 0) + 1
    crit = r < v["chance"]
    if crit:
        world.stats["crit.hit"] = world.stats.get("crit.hit", 0) + 1
    return {"aid": "%d:%d" % (tower_id, serial), "crit": crit, "mult": v["mult"], "chance": v["chance"]}


def eligible(world, op, ctx):
    native = int(getattr(op, "depth", 0)) == 0 and not getattr(ctx, "mini_attack", False)
    mods = getattr(world, "mods", None)
    return native or bool(world.crit_mods.get("graft_crit", False)) or (mods is not None and mods.has_flag("graft_crit"))


def hit_mult(world, op, ctx):
    snap = getattr(ctx, "crit", None)
    if not snap or not snap.get("crit"):
        return 1.0
    if not eligible(world, op, ctx):
        world.stats["crit.graft_excluded"] = world.stats.get("crit.graft_excluded", 0) + 1
        return 1.0
    world.stats["crit.applied"] = world.stats.get("crit.applied", 0) + 1
    return float(snap["mult"])


def stack_mult(world, op, ctx):
    m = hit_mult(world, op, ctx)
    if m <= 1.0:
        return 1.0
    mods = getattr(world, "mods", None)
    extra = float(world.crit_mods.get("crit_dot", 0.0)) + (mods.flat("crit_dot") if mods is not None else 0.0)
    return 1.0 + (m - 1.0) * float(RULES.get("dot_mult_share", 1.0)) + extra


def status_dur_mult(world, op, ctx, status):
    sb = RULES["status_bonus"]
    if status not in sb["statuses"] or hit_mult(world, op, ctx) <= 1.0:
        return 1.0
    mods = getattr(world, "mods", None)
    inc = mods.value("crit_status", 1.0) if mods is not None else 1.0
    return 1.0 + float(sb["dur_inc"]) * inc


def stack_mults(v):
    m = list(v.get("stack_mult", []))
    n = len(v.get("stack_left", []))
    m = (m + [1.0] * n)[:n]
    v["stack_mult"] = m
    return m


def stack_mean(v):
    m = stack_mults(v)
    return sum(m) / len(m) if m else 1.0
