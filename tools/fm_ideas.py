#!/usr/bin/env python3
"""Free-model ideation loop for Gameplay V2 (ideas → critique → revision), one topic per chain.

Models run with `cwd` = an isolated bundle folder OUTSIDE the project git tree (its own `git init` + opencode.json
denying edit/bash), so they can read the bundle but never touch the game (2026-12-01 escape incident, DECISIONS).
Output is written by this script, not by the models. Claude verifies every claim before anything is used.

    python3 tools/fm_ideas.py --bundle <scratch>/fm_v2/bundle --out docs/research/gameplay_v2_ideas [--topics a,b]
"""
import argparse
import subprocess
import time
from pathlib import Path

A = "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free"
B = "openrouter/openrouter/free"
FALLBACK = [B, "openrouter/baidu/ernie-5.5-flash-preview:free", A]

CONTEXT = """You are helping design RuneCraft, a voxel diorama roguelike tower defense (Godot). Files in this folder:
GAMEPLAY_V2_DESIGN.md (the new design: prep/combat loop, central castle with four principal roads, independent enemy
camps attacking in parallel, hidden schedule), artifacts_v1.json (current artifacts with numbers), locale_en_subset.json
(their player-facing text), structures_v1.json (altar, cave, caravan, tribe, runestone), merchants_v1.json,
CURSES_V1.md, RUNES_REPORT.md (every rune family and ability: fire, ice, electric, poison, meteor, water, wind, earth,
summons...; abilities can be grafted into other runes as nested mechanics), runes_economy.json.
Read the files you need before answering. Be concrete and game-mechanical. No flavour prose. English."""

TOPICS = {
    "artifacts": """TASK: Artifact pool v2. Goals: every artifact should change how the player wants to play the run
(new strategy, search for an opportunity, combination not considered before, make an unattractive strategy good).
Common = meaningful strategic direction; Rare = strong specialization (available from the start); Epic = rule
modification; Legendary = run-defining transformation (unlocked by meta progression). Domains: direct combat,
mechanical triggers, area fields, damage over time, summons, control, graft interactions, tower architecture,
supporter towers, exploration, traveling merchants (discounts must NOT apply to the castle shop), mana production
from combat (there is NO passive mana over time any more), mana-stone acquisition, resource conversion, risk/curses,
camp and reward interactions, multi-front defense (several roads attacked at once).
1) Audit the current artifacts: list the weak / redundant / now-obsolete ones (e.g. anything scaling passive mana
regen or the countdown) with one-line reasons.
2) Propose 36 artifacts (Common 12, Rare 12, Epic 8, Legendary 4). For each: id-like name, rarity, domain, exact
trigger + effect with numbers, the decision it changes, synergies, counter/limit, abuse risk. Avoid generic +x%
stat bonuses unless they change a decision. Effects must be implementable as generic rules (no rune-pair code).""",
    "structures": """TASK: Structures and exploration v2. Roads now connect everything; structures sit beside roads,
at junctions or dead ends; undiscovered ones show only their tall parts above the fog. Finding a structure should
often be more exciting than a plain mana/stone payout.
1) For each existing structure (altar, cave, caravan, tribe, runestone): current identity in one line, what is weak,
and a redesigned interaction model (risk, decision, unique reward, connection to other systems).
2) Propose 5 new structure types with distinct interaction models (not another three-choice reward screen), each
with placement rule (roadside / junction / dead_end / branch_end), risk, rewards, how it interacts with camps,
merchants, artifacts or runes.
3) Exploration as an artifact source: how often should exploration yield an artifact choice and at which rarity.""",
    "water": """TASK: Water rune rework. Read RUNES_REPORT.md for the current Water and for every other family so you
do NOT reproduce: electric chaining, poison death spreading, fire ember propagation, ice slow/freeze control, plain
push/knockback with other numbers. Propose 6 genuinely distinct Water mechanics (you may borrow from other tower
defense, roguelike, ARPG or strategy games — name the inspiration). For each: native behaviour, G1–G5 progression
(one distinct unlock per grade), how it behaves as a graft donor, as a graft host, deeply nested, single-target vs
multi-target value, value on a supporter tower, interactions with other elements, performance risks (recursion,
unbounded triggers). Then rank them and recommend one with reasons.""",
    "merchants": """TASK: Traveling merchants v2. Merchants appear on the road network. Propose distinct merchant
specializations (at least 6) with unique offer pools and special transactions (e.g. a merchant who converts mana
into mana stones at a variable rate, a rune fence, a grafter, a body smith, a cartographer selling world
information, a curse buyer). For each: what it sells/buys, pricing rules, why the player would detour to find it,
how artifacts interact with it, exploit risks. Traveling-merchant discounts never touch the castle shop.""",
    "enemies": """TASK: Enemy camp compositions for multi-front defense. Camps are independent (outpost 2 attacks,
camp 3, fortified town 4, fortress 5) and several roads can be attacked in the same wave. Using the existing enemy
kinds (normal, fast, brute, shielded, mage aura, support healer, boss champion) propose 8 camp composition profiles
(swarm, raiders, armored, healers...) that make blindly copying the same tower to every road weak, while no profile
requires one specific rune family. For each: kind weights, formation/cadence, what it punishes, what answers it
(at least three different rune families or tower roles), champion variant idea.""",
    "difficulty": """TASK: Critique the difficulty model in GAMEPLAY_V2_DESIGN.md §4: per-wave threat T(w)=T0·g^(w-1),
and a k-front wave gives each front T(w)·k^(-0.6) (total T(w)·k^0.4). Is k^0.4 total reasonable when the player's
towers are split across fronts, but supporters and long-range towers can cover two fronts? Propose a defensible
model (additive / multiplicative / bounded / hybrid) with formulas, what to measure in simulation to fit its
parameters, and pathological cases (all fronts at once, one front starved, camps on the same road merging).
Also check the economy decision D21 (direct-grade price = next 2^(g-1) G1 prices + combine fees 10/40/110/260) for
exploits with the purchase counter decaying by half each cleared wave.""",
}


def ask(model, prompt, cwd, log, tries=3):
    models = [model] + [m for m in FALLBACK if m != model]
    for i in range(tries):
        m = models[min(i, len(models) - 1)]
        try:
            r = subprocess.run(["opencode", "run", "-m", m, prompt], cwd=cwd, capture_output=True, text=True, timeout=2400)
            text = r.stdout.strip()
        except subprocess.TimeoutExpired:
            text = ""
        with open(log, "a", encoding="utf-8") as f:
            f.write(f"\n===== {time.strftime('%H:%M:%S')} {m}\n{text[-30000:]}\n")
        body = text.split("\n", 1)[1].strip() if text.startswith(">") and "\n" in text else text
        if len(body) > 600 and "Error:" not in body[:200]:
            return body, m
    return "(no answer)", None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bundle", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--topics", default=",".join(TOPICS))
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    bundle = str(Path(a.bundle).resolve())
    log = out / "ideas.log"
    for t in a.topics.split(","):
        r1, m1 = ask(A, f"{CONTEXT}\n\n{TOPICS[t]}", bundle, log)
        (out / f"{t}_r1.md").write_text(f"<!-- {m1} -->\n{r1}\n", encoding="utf-8")
        r2, m2 = ask(B, f"{CONTEXT}\n\nAnother designer answered this task:\n{TOPICS[t]}\n\nTHEIR ANSWER:\n{r1[:14000]}\n\n"
                     "Critique it hard: check numbers and claims against the files, flag anything that duplicates an "
                     "existing mechanic, is exploitable, unimplementable as a generic rule, or does not change a player "
                     "decision. Name the 5 best ideas and the 5 worst. Be specific.", bundle, log)
        (out / f"{t}_r2.md").write_text(f"<!-- {m2} -->\n{r2}\n", encoding="utf-8")
        r3, m3 = ask(A, f"{CONTEXT}\n\n{TOPICS[t]}\n\nYOUR FIRST ANSWER:\n{r1[:12000]}\n\nCRITIQUE:\n{r2[:8000]}\n\n"
                     "Write the revised final answer: keep what survived, fix or drop what the critique showed wrong.", bundle, log)
        (out / f"{t}_final.md").write_text(f"<!-- {m3} -->\n{r3}\n", encoding="utf-8")
        print(f"{t}: {m1} / {m2} / {m3}", flush=True)


if __name__ == "__main__":
    main()
