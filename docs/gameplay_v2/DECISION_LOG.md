# Gameplay V2 — decision log

Each entry: decision · reason · deviation from the brief (if any). Contracts are in `GAMEPLAY_V2_DESIGN.md`.

- **User Approvals (2026-12-02 ~02:22–02:26):**
  - **Castle compound radius `r = 5` (FINAL, implemented):** `data/world_v1.json` updated (`compound_radius: 7 -> 5`, `start_reveal_radius: 12 -> 10.5`) and `road_net.gd` parallel spacing adapted (`215/215` tests + 150/150 worlds PASS).
  - **Champion leak rule (FINAL, implemented):** NO champion retry loop. On its first (and only) leak, a camp champion deals heavy archetype-scaled castle damage (`outpost 4`, `camp 6`, `town 8`, `fortress 10` HP in `data/camps_v2.json`), the camp **immediately falls/routs** (`status = "routed"`, `attacks_left = 0`), and pays **zero camp reward** (no stones, no relic).
  - **Water rework Stage F 3-way sandbox race (APPROVED):** benchmark Candidate E (`Hydrostatic Head`) + Candidate B (capped `Waterlog`) + Candidate A (fixed-budget `Basin Share`) vs current Water baseline before final implementation.
- **User Revised Design Review (2026-12-02) — supersedes conflicting earlier V2 recommendations:**
  - **Discovered camp inspection (D16 correction, FINAL):** discovered camps MUST expose remaining attack opportunities
    (`attacks_left`) alongside archetype, location, status, and `seen_kinds`. Exact future wave numbers and all
    undiscovered camp info remain hidden.
  - **Experimental status reaffirmed (NOT final):** castle compound radius 7 (benchmark r=4/5/6/7 with metrics + GPU;
    zero dual-road cells is not the goal), 8/15–9/15–10/16 camp/wave counts, starting mana 120, difficulty curve (do
    not blindly compress wave-25 threat into wave 15), Water **Basin Share** candidate (compare multiple complete G1–G5
    alternatives).
  - **Director additions:** intentional coordinated same-road attacks (not only feasibility fallback), front exhaustion
    guard + expanded schedule metrics, champion retry/rout exploit analysis (leaking champions must never become optimal).
  - **Gameplay testing rebuild (major requirement):** audit old `profile_bot`/`persona_bot`, build fair strategy-oriented
    multi-competence player policies with real crafting intelligence, validate policies on held-out scenarios BEFORE
    balance tuning.
  - **Artifact decisions:** preserve **6 initial / 8 max** artifact slots (do not drop to 3; 5/8 only as controlled
    experiment if needed); **Quiet Watch (N01) REJECTED**; **Mint Licence (N10) REVISED** to unlock a special
    mana→stone conversion offer directly in the castle merchant (traveling discounts never apply); **Ancient Foundation**
    revised to cross-type armory body combining with player-selected surviving target; **Merchant Kingdom (Legendary)**
    revised to additive Royal Offer per merchant without overwriting existing stock; full 21-point specs required.
  - **Structure decisions:** **Watchtower Ruin** reveals 1–2 undiscovered camps (Tribe redesigned for distinct identity);
    **Abandoned Forge** revised to once-per-structure dismantling of a placed tower to recover its complete body into
    the armory (hybrid-body fusion REJECTED); **Shrine of Two Roads REJECTED**; **Echo Stone** expanded/reimagined as
    a validated **Curated Crafted-Rune Discovery Pool**; **Caravan** preserves gambling/high-roll excitement.
  - **Agent policy:** **C2 remains ON HOLD** until explicitly authorized by the user. C1 (`gpt-6.2-sol high`) persistent
    sessions for engineering; isolated free models for ideation/critique/exploit analysis.
- **D4 FINAL (user 2026-12-01): Model A — tactical pause removed entirely** (Space key, HUD pause key, toggle code,
  any budget). Only the Esc pause menu stops the simulation, with all gameplay actions locked. Supersedes the entry
  below.
- **D3/D4 (2026-12-01, superseded for D4) — combat is read-only, pause stays unlimited.** The brief removes tactical pause; the
  30 Nov debate proposed a 60-second pause budget. A budget punishes real-life interruptions (the brief itself forbids
  that) and still allows micro inside the budget. Making combat read-only (no build/sell/craft/socket/policy/merchant/
  structure/scout) removes the *value* of pausing, so pause needs no limit. Deviation: none from the brief; the
  debate's budget proposal is rejected.
- **D6 — passive income removed, not just shortened.** Unlimited prep would otherwise be an idle exploit. The regen's
  measured share moves into wave-clear/kill rewards first, then re-tuned (D20).
- **D8 — routes aligned per principal road.** Camps behind each other share the trunk; enemies of both must form one
  crowd there. Implementation model chosen by C1 and reviewed (ROADS-V1 report).
- **D11 — castle compound instead of directional damage penalties.** The brief forbids arbitrary penalties; geometry
  (non-buildable grounds, separated gates) keeps universal defense expensive, verified by a coverage tool.
- **D15 — schedule precomputed from the seed.** Deterministic, save-friendly (saves store progress only), testable
  for deadlocks over thousands of seeds; recomputed on champion retry.
- **D18 — total threat grows as k^0.4 for k fronts** *(start)*: more enemies overall, fewer per front. To be fitted.
- **D21 — direct grade price = exact manual assembly cost.** No exploit, no discount; removes clicks only. The
  debate's fixed "G2 = 90 mana" ignored the purchase counter and price growth.
- **Rejected (debate 30 Nov):** pause budget (D4); keeping 30-wave maps (the director decouples camp count from
  wave count, D19); fixed-price G2 only (D21). The debate's "already applied" lines came from unauthorized edits and
  were reverted (DECISIONS 1 Dec).
- **Critique round 1 Dec (free models beam-free, big-pickle, nemotron-ultra, deepseek-v4.1; `docs/research/gameplay_v2_critique/`).**
  Adopted after checking: save contract stores per-camp state (`attacks_left`, `status`, `retries`, `seen_kinds`, `completed_wave`), autosave fires only after the resolve pass; champion retry keeps `attacks_left == 1` until champion dies or 2nd leak routs the camp; the map ends when all camps are gone (no empty reward waves); 4 hostile roads keep the ≤ 3 front cap (`parallel_cap` caps distinct fronts, max 1 camp/road unless feasibility forces merge); D18 threat formula unified for `k=1` and `k>1` with per-map `g_m` fit; resolve modals open sequentially (1 at a time); flagless saves keep the legacy wave loop; Watchtower intel is paid, local and one-wave; relic N10 merged with the Money changer; S05/N14 duplicate removed; Runestone capped/cancellable, Altar HP floor (>10) + run-wide cleanse scaling, Forge fusion min G2 + stone units clarified, Smuggler swap adds curse/stone cost; the peaceful road always has a structure.
  Rejected: live targeting/command actions in combat (Model A, user final), revealing camp profiles in prep (brief §5.5:
  learn by observation), a "structure ahead" tell on quiet roads (leaks the peaceful road), Forge "mana arbitrage" (bodies are stone-priced; 75 % stone melt is strictly below 100 %). Open: scout wisp cost per
  discovery instead of per tile (needs the V2 economy measurement first).
- **Older gameplay proposals:** `docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md`/`docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v2.md` (4–5 Nov proposals) are history; for
  V2 the `docs/gameplay_v2/` contracts and DECISIONS entries from 1 Dec win where they conflict.
