"""RuneCraft VN3 — shared quality/rarity roll reference (data/quality_v1.json).

Direct transcription of docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md:
  * section 2 — pack formats, per-level format frequencies, pack quality,
  * section 3 — the single roll_quality formula, tables and G5 gates,
  * section 4 — single and pack prices,
  * section 6 — the gambler (blank-first packs, single die, risk discount),
plus the roll contract of RuneCraft_Kule_Govdeleri_Kodeksi_V2.md section 9
(same math for rune grade, tower base_rarity, tower grade, pack quality).
The Godot port is checked against this module; keep it readable and exact.

Determinism: this module never seeds or creates a random generator; every
draw comes from the caller's random.Random instance. Pure stdlib.

Reading notes (ambiguity resolutions are also listed in the task report):
  * weights() takes the documented 6 arguments; an optional `biome=1`
    keyword (same default as roll_quality) lets the grade biome gates live
    in one place. Six-argument calls keep working and are still correct:
    at biome 1 the G5/G4 gates really do zero those weights.
  * price_single()'s rank_grade is the 0..4 rank (roll_quality output);
    grade = rank + 1. Artifacts get no grade multiplier (spec section 4).
  * Gambler grade gates apply to kind="grade" only; a Legendary body rarity
    stays reachable for the gambler when unlocked (spec section 6).
"""
from __future__ import annotations

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
QUALITY_PATH = ROOT / "data" / "quality_v1.json"

KINDS = ("grade", "tower_base_rarity", "pack_rarity")
RANKS = ("common", "uncommon", "rare", "epic", "legendary")
GRADES = ("G1", "G2", "G3", "G4", "G5")
LEVELS = (1, 2, 3, 4, 5)


def load_quality(path: Path | str = QUALITY_PATH) -> dict:
    with open(path, "r", encoding="utf-8") as fh:
        return json.load(fh)


QUALITY = load_quality()
FORMAT_BY_ID = {f["id"]: f for f in QUALITY["formats"]}
FORMAT_BY_NK = {(f["n"], f["k"]): f for f in QUALITY["formats"]}
FORMAT_ORDER = tuple(QUALITY["format_frequencies_order"])
RANK_INDEX = {name: i for i, name in enumerate(RANKS)}
CAP_PER_OFFER = QUALITY["g5"]["cap_per_offer"]


# ------------------------------------------------------------------ helpers

def get_format(fmt):
    """Format dict from a format id ('2to1'), an (N, K) pair, or a dict."""
    if isinstance(fmt, dict):
        return fmt
    if isinstance(fmt, (tuple, list)):
        key = (int(fmt[0]), int(fmt[1]))
        if key not in FORMAT_BY_NK:
            raise KeyError(f"unknown pack format N->K {key}")
        return FORMAT_BY_NK[key]
    fid = str(fmt)
    if fid not in FORMAT_BY_ID:
        raise KeyError(f"unknown pack format id {fid!r}")
    return FORMAT_BY_ID[fid]


def _check_kind(kind: str) -> None:
    if kind not in KINDS:
        raise ValueError(f"kind must be one of {KINDS}, got {kind!r}")


def _check_level(level) -> None:
    if not isinstance(level, int) or level < 1:
        raise ValueError(f"merchant level must be an int >= 1, got {level!r}")


def _check_bg(bg: str) -> None:
    if bg not in RANK_INDEX:
        raise ValueError(f"bg_rarity must be one of {RANKS}, got {bg!r}")


def _check_quality(pack_quality: str) -> None:
    if pack_quality not in QUALITY["pack_quality"]:
        raise ValueError(
            f"pack_quality must be one of {tuple(QUALITY['pack_quality'])}, got {pack_quality!r}")


def _eligible_mask(eligible):
    """5-entry 0/1 rank mask; None means every rank is eligible."""
    if eligible is None:
        return (1.0, 1.0, 1.0, 1.0, 1.0)
    mask = tuple(bool(e) for e in eligible)
    if len(mask) != 5:
        raise ValueError("eligible must be a 5-entry rank mask (rank 0..4)")
    return tuple(1.0 if e else 0.0 for e in mask)


# ------------------------------------------------------------ core roll math

def weights(kind, level, bg_rarity, pack_quality="common", eligible=None,
            gambler=False, biome=1):
    """Raw weights w[r], r = 0..4, exactly the spec section 3 formula:

        w[r] = base[kind][r] * bias[bg][r]
               * (1 + level_slope * (level - 1) * r)
               * q ** r
               * eligible[r]

    q is the pack-quality weight multiplier; kind="pack_rarity" always uses
    q = 1 (no recursion). Grade-only gates are applied here so they live in
    a single place:
      * non-gambler: rank 4 weight 0 unless level >= 5 and biome >= 3;
      * gambler:     rank 4 always 0; rank 3 zero unless level >= 4 and
                     biome >= 2.
    These are the weights BEFORE normalization; the G5 per-offer probability
    cap operates on the normalized distribution — use probs() for the final
    probabilities.
    """
    _check_kind(kind)
    _check_level(level)
    _check_bg(bg_rarity)
    _check_quality(pack_quality)
    base = QUALITY["kinds"][kind]["base_weights"]
    bias = QUALITY["background_bias"][bg_rarity]
    slope = QUALITY["level_slope"]
    if kind == "pack_rarity":
        q = QUALITY["pack_rarity_roll_q"]
    else:
        q = QUALITY["pack_quality"][pack_quality]["q"]
    mask = _eligible_mask(eligible)
    w = [base[r] * bias[r] * (1.0 + slope * (level - 1) * r) * (q ** r) * mask[r]
         for r in range(5)]
    if kind == "grade":
        g5 = QUALITY["g5"]
        if gambler:
            gates = QUALITY["gambler_grade_gates"]
            w[4] = 0.0
            if level < gates["g4_min_level"] or biome < gates["g4_min_biome"]:
                w[3] = 0.0
        elif level < g5["level"] or biome < g5["biome"]:
            w[4] = 0.0
    return w


def probs(kind, level, bg_rarity, pack_quality="common", biome=1,
          eligible=None, gambler=False):
    """Normalized rank probabilities (sum 1) after the G5 per-offer cap.

    Returns None when the eligible set is empty: no offer is produced and a
    rank is never force-promoted to make one.
    """
    w = weights(kind, level, bg_rarity, pack_quality, eligible, gambler, biome=biome)
    total = sum(w)
    if total <= 0.0:
        return None
    p = [x / total for x in w]
    if kind == "grade" and not gambler and p[4] > CAP_PER_OFFER:
        rest = p[0] + p[1] + p[2] + p[3]
        if rest > 0.0:
            excess = p[4] - CAP_PER_OFFER
            p[4] = CAP_PER_OFFER
            for r in range(4):
                p[r] += excess * p[r] / rest
        # else: degenerate pool where only G5 is eligible — nothing to
        # redistribute into; the cap cannot apply (documented in the report).
    return p


def roll_quality(rng, kind, level, bg_rarity, pack_quality="common", biome=1,
                 eligible=None, gambler=False):
    """One quality roll: rank 0..4, or None when nothing is eligible."""
    _check_kind(kind)
    p = probs(kind, level, bg_rarity, pack_quality, biome, eligible, gambler)
    if p is None:
        return None
    x = rng.random()
    acc = 0.0
    for r in range(5):
        acc += p[r]
        if x < acc:
            return r
    for r in range(4, -1, -1):  # float safety: last rank that can occur
        if p[r] > 0.0:
            return r
    return 0


def pack_format(rng, level):
    """Draw one pack format for a merchant of this level from the per-level
    format frequency table (every row sums to 100)."""
    _check_level(level)
    freqs = QUALITY["format_frequencies"][str(level)]
    total = sum(freqs)
    x = rng.random() * total
    acc = 0.0
    for fid, pct in zip(FORMAT_ORDER, freqs):
        acc += pct
        if x < acc:
            return FORMAT_BY_ID[fid]
    return FORMAT_BY_ID[FORMAT_ORDER[-1]]


# ------------------------------------------------------------------- prices

def price_single(kind, rank_grade, body_rarity=None, markup=1.0):
    """Direct single-item price in Mana Stones (spec section 4).

    rank_grade is the 0..4 rank (roll_quality output; grade = rank + 1).
    rune: no body rarity; tower: body_rarity is the body's fixed base_rarity;
    artifact: the spec assumes no artifact grade, so the grade multiplier is
    not applied (rank_grade is ignored).
    """
    if kind not in QUALITY["unit_price"]:
        raise ValueError(f"kind must be one of {tuple(QUALITY['unit_price'])}, got {kind!r}")
    price = float(QUALITY["unit_price"][kind])
    if kind == "tower":
        _check_bg(body_rarity)
        price *= QUALITY["tower_rarity_price_mult"][RANK_INDEX[body_rarity]]
    elif body_rarity is not None:
        raise ValueError("only tower singles take body_rarity")
    if kind in ("rune", "tower"):
        rg = int(rank_grade)
        if not 0 <= rg <= 4:
            raise ValueError("rank_grade must be an int in 0..4 (grade = rank+1)")
        price *= QUALITY["grade_price_mult"][rg]
    return math.ceil(price * markup)


def _pack_price_raw(unit_kind, fmt, pack_quality, markup=1.0):
    f = get_format(fmt)
    if unit_kind not in QUALITY["unit_price"]:
        raise ValueError(f"unit_kind must be one of {tuple(QUALITY['unit_price'])}, got {unit_kind!r}")
    _check_quality(pack_quality)
    return (QUALITY["unit_price"][unit_kind] * f["price_mult"]
            * QUALITY["pack_quality"][pack_quality]["price_mult"]
            * QUALITY["assortment_modifier"][unit_kind] * markup)


def price_pack(unit_kind, fmt, pack_quality, markup=1.0):
    """Normal pack price: ceil(raw product), one ceiling at the end."""
    return math.ceil(_pack_price_raw(unit_kind, fmt, pack_quality, markup))


def price_pack_gambler(unit_kind, fmt, pack_quality, markup=1.0):
    """Gambler pack price: the normal formula times the 0.85 risk discount,
    still a single ceil() at the very end (spec section 6)."""
    return math.ceil(_pack_price_raw(unit_kind, fmt, pack_quality, markup)
                     * QUALITY["gambler"]["risk_discount"])


def gambler_single_die(kind):
    """Fixed single-die bet data: {"price": int, "blank": float}."""
    entry = QUALITY["gambler"]["single_die"].get(kind)
    if entry is None:
        raise ValueError(f"no single-die bet for kind {kind!r}")
    return entry


def item_price(cand):
    """Single-sale price of a pack candidate — its value for EV accounting."""
    grade_rank = int(cand["grade"]) - 1
    if cand["kind"] == "rune":
        return price_single("rune", grade_rank)
    if cand["kind"] == "tower":
        return price_single("tower", grade_rank, body_rarity=cand["rarity"])
    raise ValueError(f"unknown candidate kind {cand['kind']!r}")


def pick_best_k(candidates, k):
    """Rational pick: keep the k candidates with the highest single price
    (ties keep generation order; the draw is fully deterministic)."""
    ranked = sorted(candidates, key=item_price, reverse=True)
    return ranked[:k]


def pack_keep_value(candidates, k):
    return sum(item_price(c) for c in pick_best_k(candidates, k))


# ------------------------------------------------------------------- packs

def _pack_pool(kind, pool):
    """pool: [{"item_id"}] for runes, [{"item_id", "rarity"}] for towers.
    Only unlocked items may be in the pool — a locked class is excluded by
    the caller, and the rarity mask is derived from the pool itself so a
    locked class can never leak through a roll."""
    if kind == "rune":
        items, seen = [], set()
        for it in pool:
            iid = str(it["item_id"])
            if iid not in seen:
                seen.add(iid)
                items.append(iid)
        return items, None, None
    if kind == "tower":
        by_rank = [[], [], [], [], []]
        for it in pool:
            rar = str(it["rarity"])
            if rar not in RANK_INDEX:
                raise ValueError(f"pool body {it['item_id']!r} has unknown rarity {rar!r}")
            by_rank[RANK_INDEX[rar]].append(str(it["item_id"]))
        mask = [1.0 if by_rank[r] else 0.0 for r in range(5)]
        return None, by_rank, mask
    raise ValueError(f"pack kind must be 'rune' or 'tower', got {kind!r}")


def _draw_candidate(rng, kind, level, bg_rarity, pack_quality, biome, eligible,
                    gambler, items, by_rank, rar_mask):
    """One candidate, fixed draw order (determinism contract):
    rune  -> grade roll, then uniform family pick;
    tower -> base_rarity roll, uniform body pick of that class, grade roll."""
    if kind == "rune":
        grank = roll_quality(rng, "grade", level, bg_rarity, pack_quality,
                             biome=biome, eligible=eligible, gambler=gambler)
        assert grank is not None  # support pre-checked by the caller
        return {"kind": "rune", "item_id": items[rng.randrange(len(items))],
                "grade": grank + 1}
    rr = roll_quality(rng, "tower_base_rarity", level, bg_rarity, pack_quality,
                      biome=biome, eligible=rar_mask, gambler=gambler)
    assert rr is not None
    ids = by_rank[rr]
    body = ids[rng.randrange(len(ids))]
    grank = roll_quality(rng, "grade", level, bg_rarity, pack_quality,
                         biome=biome, eligible=eligible, gambler=gambler)
    assert grank is not None
    return {"kind": "tower", "item_id": body, "rarity": RANKS[rr],
            "grade": grank + 1}


def open_pack(rng, kind, fmt, level, bg_rarity, pool, pack_quality="common",
              biome=1, eligible=None, gambler=False, max_draws_per_candidate=400):
    """Open one N->K pack and return its N candidates (the player picks K).

    Returns:
      * None — the format cannot be offered at all: the unique pool cannot
               fill N, or nothing is eligible (never force-promote);
      * []   — gambler pack came up fully blank: zero items, no refund;
      * list — the N candidates, each {"kind", "item_id", "grade"[, "rarity"]},
               with no duplicate (item_id, grade) pair inside the pack.

    Gambler packs draw the whole-pack blank event FIRST, before any quality
    roll, using blank_chance[N]. Uniqueness is enforced by redrawing the
    whole candidate (spec section 3: the 5th candidate "uses a different
    grade or the format is not shown").
    """
    _check_level(level)
    _check_bg(bg_rarity)
    _check_quality(pack_quality)
    f = get_format(fmt)
    n = int(f["n"])
    items, by_rank, rar_mask = _pack_pool(kind, pool)

    grade_w = weights("grade", level, bg_rarity, pack_quality, eligible,
                      gambler, biome=biome)
    support_gr = [r for r in range(5) if grade_w[r] > 0.0]
    if not support_gr:
        return None                                   # nothing eligible
    if kind == "rune":
        if not items:
            return None
        combos = len(items) * len(support_gr)
    else:
        rarity_w = weights("tower_base_rarity", level, bg_rarity, pack_quality,
                           rar_mask, gambler, biome=biome)
        support_rr = [r for r in range(5) if rarity_w[r] > 0.0]
        if not support_rr:
            return None
        combos = sum(len(by_rank[r]) for r in support_rr) * len(support_gr)
    if combos < n:
        return None                                   # pool cannot fill N

    if gambler:
        blank = QUALITY["gambler"]["blank_chance"][str(n)]
        if rng.random() < blank:
            return []                                 # fully blank, no refund

    out, used = [], set()
    for _ in range(n):
        for _attempt in range(max_draws_per_candidate):
            cand = _draw_candidate(rng, kind, level, bg_rarity, pack_quality,
                                   biome, eligible, gambler, items, by_rank,
                                   rar_mask)
            key = (cand["item_id"], cand["grade"])
            if key not in used:
                used.add(key)
                out.append(cand)
                break
        else:
            # Defensive: unreachable when combos >= n and pools are sane.
            return None
    return out


def open_single_die(rng, kind, level, bg_rarity, pool, pack_quality="common",
                    biome=1, eligible=None):
    """Gambler single-die bet (spec section 6): one option, auto-won.

    The blank event is drawn first with the fixed 45% chance. Returns [] on
    blank, or a one-element candidate list. The grade roll runs with the
    gambler gates (G5 never, G4 only level >= 4 and biome >= 2).
    """
    _check_level(level)
    _check_bg(bg_rarity)
    die = gambler_single_die(kind)
    items, by_rank, rar_mask = _pack_pool(kind, pool)
    if kind == "rune" and not items:
        return None
    if kind == "tower" and not any(by_rank):
        return None
    grade_w = weights("grade", level, bg_rarity, pack_quality, eligible,
                      True, biome=biome)
    if not any(grade_w):
        return None
    if kind == "tower":
        rarity_w = weights("tower_base_rarity", level, bg_rarity, pack_quality,
                           rar_mask, True, biome=biome)
        if not any(rarity_w):
            return None
    if rng.random() < die["blank"]:
        return []
    cand = _draw_candidate(rng, kind, level, bg_rarity, pack_quality, biome,
                           eligible, True, items, by_rank, rar_mask)
    return [cand]
