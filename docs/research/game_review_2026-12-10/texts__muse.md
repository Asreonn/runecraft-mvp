# RuneCraft — Player-facing texts audit (reports/texts__muse.md)

Scope: `scripts/locale/en.json` / `tr.json`, the description engine (`scripts/rune_lib.gd`, `scripts/rune_describe.gd`), keyword glossary (`data/keywords_v1.json`, `ui/keyword_text.gd`), tooltips, tutorial, first-sighting introductions, enemy info, artifact/tree/supporter texts, and the Python text twin. Binding spec: `game/docs/DECISIONS.md`, `game/docs/UI_RULES.md`. No files under `./game` were modified. No tests were executed by this reviewer; green/red status of cited tests is UNVERIFIED unless stated.

## Summary table

| id | type | severity | title | file:line |
|---|---|---|---|---|
| TX-01 | BUG | P1 | EN V3/V3S artifact `_short` texts truncated at decimal point — wrong numbers on reward cards | `scripts/locale/en.json:1478` |
| TX-02 | BUG | P1 | Contagion transform text promises 50% remaining time; runtime copies 100% | `scripts/rune_describe.gd:129` |
| TX-03 | BUG | P1 | Run-v3 kept-artifact param overrides never reach the description text (R02/R04/R07) | `scripts/artifacts.gd:589` |
| TX-04 | BUG | P1 | Transform text shows the patch value, not the merged host value (acid shred proven; pattern broader) | `scripts/rune_describe.gd:139` |
| TX-05 | BUG | P1 | Boss HP in enemy info ignores champion factor (−40%…+25% wrong) | `scripts/enemy_info.gd:17` |
| TX-06 | BUG | P0 | Tutorial `enemy_intro` step can soft-lock: no abort emission, narrator + Skip hidden | `data/tutorial_v1.json:196` |
| TX-07 | BUG | P2 | Structure intro tags survive map travel as ghosts and block the fresh tag | `scripts/intro_director.gd:217` |
| TX-08 | BUG | P2 | Boss first-sighting intro repeats every RunV3 session (`note_seen` skips boss) | `scripts/run_v3.gd:224` |
| TX-09 | BUG | P2 | Child kinds (mudling/mudlet/rattle) each trigger their own HOLD cinematic | `scripts/game.gd:2102` |
| TX-10 | TEXT | P2 | Supporter dwell clock text uses seconds for potency fractions; ramp time hidden | `scripts/locale/en.json:2541` |
| TX-11 | TEXT | P2 | Blind keyword definition promises accuracy/support effects that do not exist in runtime | `data/keywords_v1.json:235` |
| TX-12 | TEXT | P2 | Shred keyword says "physical damage"; code reduces armor against all damage; "%" vs percentage points | `data/keywords_v1.json:163` |
| TX-13 | SPEC | P2 | Tower-details subtitle is a metadata subtitle and contains the rarity word | `ui/tower_details.gd:254` |
| TX-14 | SPEC | P2 | Skill-tree card carries metadata subtitle + explain sentences + control hints vs "title + decision" | `ui/meta_trees_view.gd:478` |
| TX-15 | SPEC | P2 | Every rune tooltip ends with the helper instruction `tip_alt` | `ui/hud_tooltip.gd:97` |
| TX-16 | TEXT | P2 | Keyword glossary missing 11 statuses + Decompression/Fork/Push/Wind-element entries | `data/rune_mechanics_v1.json:657` |
| TX-17 | SPEC | P2 | "tier" keyword collision: JSON (tree node size) silently overwritten by code (enemy step) | `ui/keyword_text.gd:201` |
| TX-18 | TANGLE | P2 | Enemy weak/strong, traits, `intro_<enemy>_line` computed/translated but never rendered | `scripts/enemy_info.gd:85` |
| TX-19 | TANGLE | P2 | Dead locale templates/keys, stale `merchant_recruit`/`controls_help`, dead EN-only `meta_en.json`, heal legacy | `scripts/locale/en.json:824` |
| TX-20 | TANGLE | P2 | Merchant bag dock is unreachable dead code (`if true: return`) still hardcoding artifact cap 16 | `ui/merchant_panel.gd:473` |
| TX-21 | TEXT | P2 | Supporter rune projections (amp/vuln/extend/…) have no player-facing explanation; `SupportData.describe` has no UI caller | `scripts/support/support_data.gd:242` |
| TX-22 | TEXT | P2 | Supporter coverage texts omit cone angle, graph link cap/decay, triangle fallback potency | `scripts/locale/en.json:2535` |
| TX-23 | TEXT | P2 | UA05 focus scaling changes artifact numbers at runtime but never in the description | `scripts/artifacts.gd:99` |
| TX-24 | TEXT | P2 | Tutorial `champion` / `next_wave_preview` coach anchors resolve to invisible legacy controls | `ui/tutorial/hud_anchors.gd:12` |
| TX-25 | TEXT | P2 | Tutorial graft output cannot be taken/socketed until free play — taught craft is left on the table | `scripts/game.gd:3457` |
| TX-26 | TEXT | P2 | Tutorial camera text hardcodes Q/E and misses zoom-at-fit case (rebindable keys) | `scripts/locale/en.json:2666` |
| TX-27 | TANGLE | P2 | Python describe twin is partial and stale (wet, mana_mark radius, crystal key) | `rules/python/resolver.py:1262` |
| TX-28 | TEXT | P2 | Unexplained terms: "income budget", gated abilities in rune identities, wet quantification, ember range, hive phrasing | `scripts/locale/en.json:505` |
| TX-29 | FRAGILE | P2 | `i18n.gd` artifact injection latent breaks: underscore ids sliced, `_desc_roads` skipped, `grants_effect` replaces params | `ui/i18n.gd:52` |
| TX-30 | FRAGILE | P2 | Hardcoded duplicate numbers: recruit "12" first frame, forge melt 0.5 in code, `speed_invalid` omits 5× | `ui/merchant_panel.gd:347` |
| TX-31 | SPEC | P2 | Intro presentation spec conflict: ×0.12/≤4 s/7-tile camera in older docs vs HOLD=0 indefinite wait in code | `scripts/intro_director.gd:10` |
| TX-32 | TEXT | P2 | TR terminology drift: `karo` vs `kare` mixed; `status_ops.frozen/ramp` left in English | `scripts/locale/tr.json:733` |

Severity key (per brief): P0 = crash, softlock or save loss; P1 = wrong gameplay information; P2 = minor. TX-06 is P0 by impact (tutorial cannot finish) but low likelihood.

---

## 1. HOW IT WORKS NOW

**Locale loading and parity enforcement.** `ui/i18n.gd:29-36` (`load_lang`) loads `scripts/locale/<lang>.json` into `_ui`, `_tower_names`, `_runes`. `t()` (`ui/i18n.gd:47-71`) returns the key itself for a missing key (header `ui/i18n.gd:2-4`: "A missing key shows the key itself … never crashes"), and then substitutes `{param}` placeholders. The rune locale is separate: `RuneLib.set_locale` (`scripts/rune_lib.gd:1454-1471`) stores the active locale and rejects a candidate whose schema differs from the first-loaded reference; `_same_locale_schema` (`scripts/rune_lib.gd:1482-1497`) recursively requires identical keys, array sizes, and identical `{placeholder}` sets per string. `tests/test_locale.gd:40-51` asserts the same for EN/TR and that every rune ability `desc`/`short` resolves with no `?` and no `{` at every grade ≥ unlock. Independent sub-audit found both files end at line 3860 with section starts at identical lines and 0 EN-only/TR-only keys (method: full EN read + anchored TR comparison + the enforcing schema above); exact `ui` key count and the current green status of `test_locale` are UNVERIFIED (not run).

**Rune descriptions (static).** `ability_desc`/`ability_short` (`scripts/rune_lib.gd:1526-1534`) format the locale `runes.<id>.abilities.<aid>.desc/short` templates with `_tmpl` (`scripts/rune_lib.gd:1359-1390`). `_tmpl` builds the value table from the rune's grade stats (`grade_stats`): every numeric stat becomes `{stat}` and `{stat}_pct` (×100, `scripts/rune_lib.gd:1373-1374`); op parameters become `op_<op>_<param>` and `op_<op>_<param>_pct` (`scripts/rune_lib.gd:1384-1387`); `freeze_immunity` and the wet-head step/cap are injected from `spec.statuses` (`scripts/rune_lib.gd:1360-1363`); summon `decay_s = life × spec.summon_decay.stretch` (`scripts/rune_lib.gd:1365-1366`). There are no `$N` tier references in locale or data; `$` references are named grade-stat references inside `data/rune_mechanics_v1.json` (e.g. `"$hit"` at `data/rune_mechanics_v1.json:811`), resolved cumulatively by the compiler (`scripts/rune_lib.gd:384-393`) and, for text, inside `_tmpl` when the referenced stat exists (`scripts/rune_lib.gd:1379-1383`). Missing placeholder fields render as `?` (`_format_template`, `scripts/rune_lib.gd:1392-1402`).

**Compiled descriptions (dynamic).** `RuneDescribe.op_text` (`scripts/rune_describe.gd:24-347`) renders one line per compiled op family from `templates.op_*` strings, with limits appended by `_op_limits` (`scripts/rune_describe.gd:28-37`: every-N, ally-only, dedupe). Status ops go through `_status_op_text` (`scripts/rune_describe.gd:152-222`). `describe` (`scripts/rune_describe.gd:354-388`) lists each ability line plus graft kid lines (`_kid_lines`, `scripts/rune_describe.gd:391-426`) using the single graft-line template `graft_line` (`scripts/locale/en.json:928`: `↳ {trigger} → {source}: {body}`). The tree overview truncates graft effects to the first `COMPACT_SENTENCES = 3` sentences + `…` (`scripts/rune_describe.gd:7`, `429-433`, `456-476`); the graft's own detail (`node_story`, `scripts/rune_describe.gd:693-716`) is untruncated. A trigger-rate pressure note is appended when the compiled pressure factor deviates from ×1 by ≥ 0.05 (`PRESSURE_SHOWN`, `scripts/rune_describe.gd:5-6`, `501-516`). `slot_trigger` (`scripts/rune_describe.gd:770-778`) supplies the one localized trigger sentence per graft slot required by DECISIONS.

**Keywords/tooltips.** `KeywordText.format` (`ui/keyword_text.gd:236-278`) decorates tooltip/caption text with BBCode links for glossary aliases (longest-first, whole-word, `ui/keyword_text.gd:219-234`) and colors bare numbers. Alt-hover opens a nested definition panel (`ui/hud_tooltip.gd:261-344`, `KeywordText.definition` at `ui/keyword_text.gd:280-290`). Glossary data lives in `data/keywords_v1.json` plus 13 entries hardcoded in `ui/keyword_text.gd:10-193`, merged in `glossary()` (`ui/keyword_text.gd:196-203`).

**Artifact texts.** Two paths inject `{param}`/`{param_pct}`: caller-side in `Artifacts.text` (`scripts/artifacts.gd:584-597`, from catalog `params`) and callee-side in `I18n.t` for keys ending `_desc`/`_short` (`ui/i18n.gd:52-68`, catalog params, or registry defaults when the artifact `grants_effect`). Reward cards use `card_text` = `_short` if present else `_desc` (`scripts/artifacts.gd:580-582`). V3-only artifact ids (`V3_*`, `V3S_*`) are merged into the catalog by `Artifacts.data()` (`scripts/artifacts.gd:22-28`) with rows built by `V3Artifacts.catalogue_rows` (`scripts/v3_artifacts.gd:18-26`); their locale texts are fully hardcoded numbers (no placeholders), e.g. `scripts/locale/en.json:1477`.

**Enemy info.** `EnemyInfo.info` (`scripts/enemy_info.gd:8-87`) returns `{}` unless `enemy_<kind>_desc` exists (`scripts/enemy_info.gd:12-13`), computes scaled stats via `Enemy.scaled_stats`, merges support/summon/portal/pulse params for the `{param}`s in the desc, and also computes `weak`, `strong`, and `traits`. Renderers: hover card `enemy_tip` (`ui/hud_status.gd:571-589`) uses name/stats/desc only; camp inspector `_extra_lines` (`ui/camp_inspector.gd:269-277`) uses `desc` plus live lines. The test at `tests/test_enemy_info.gd:47-49` explicitly asserts weak/strong are absent from the card.

**Intros.** `IntroDirector` (`scripts/intro_director.gd`) queues first sightings (`_offer`, lines 129-138), deduplicates, drops queued enemies that died/leaked (`_subject_ready`, lines 205-213), waits out menu/reward-modal/wave-state blocks (lines 162-179), marks seen at begin and saves (lines 242-263), freezes simulation via `time_mult = speed × HOLD` with `HOLD = 0.0` (`scripts/intro_director.gd:10`, `scripts/game.gd:887-890`), and waits indefinitely for click/Space/Esc (`scripts/intro_director.gd:194`, `294-301`). Structures in the normal game get a world-anchored tag instead of the cinematic card (`scripts/intro_director.gd:100-103`); in the tutorial they get cards. Enemy card text is `enemy_info.desc`, not `intro_<kind>_line` (`ui/intro_card.gd:129`).

**Tutorial.** Steps are data (`data/tutorial_v1.json:56-326`); the engine consumes run-log events (`scripts/tutorial.gd:92-108`), gates actions through an allow list with per-action detail checks (`scripts/tutorial.gd:36-70`, enforced in `scripts/game.gd:916-934` per the sub-audit; the gate call sites were spot-checked at `scripts/game.gd:3457-3464`), and presents `tut_<step>_title/body` in the narrator panel (`ui/tutorial/narrator_panel.gd:64-89`). All 20 steps have title/body keys in EN at `scripts/locale/en.json:2661-2700` (TR at the same lines per sub-audit).

**Tree/supporter/body texts.** Classic tree lines are generated from effect entries by `TreeText` (`scripts/meta/tree_text.gd:55-92`), with plain-word explanations from `st3_x_*` keys (`scripts/meta/tree_text.gd:95-99`). Faith-tree (v3) node texts are generated `ft_*` locale lines with numbers taken from node data, e.g. `POISON_KEY` flat 0.02 / more −0.3 at `data/meta/faith_tree_v1.json:1678-1696` → `scripts/locale/en.json:3585` "Poison Shreds armour by 0.02 per stack; Poison damage ×0.7." (verified correct). Body mechanic lines are generated from live body values in `MerchantSkin.body_mechanic_line` (`ui/merchant_skin.gd:60-103`) and `_support_text` (`ui/merchant_skin.gd:140-170`). I verified the \%-placement in TR templates is systematically correct (`%{param}`, e.g. `scripts/locale/tr.json:115`, `:181`, `:193`) and that the sampled static numbers bind correctly: poison heal-suppression 20%→40% and corrosion 2/2.5/3% (`data/rune_mechanics_v1.json:1755-1785` → `scripts/locale/en.json:181`, `:193`); water pressure start 1, +1/0.5 s, cap 5, per-point 5/6/7% (`data/rune_mechanics_v1.json:694-697`, `:2042-2054` → `scripts/locale/en.json:229-242` via `scripts/rune_lib.gd:1361-1363`); freeze immunity 0.4 s (`data/rune_mechanics_v1.json:669`).

---

## 2. SPEC vs IMPLEMENTATION

**S1 — "Player explanations use the running numbers from the shared data."** DECISIONS AU (`docs/DECISIONS.md:739-744`): *"Oyuncu açıklamaları ortak verinin çalışan sayılarını kullanır."* Violated in four places, each detailed in §3: EN V3 `_short` truncation (TX-01), contagion 50% text (TX-02), v3 artifact overrides absent from text (TX-03), transform patch-vs-merged values (TX-04).

**S2 — Contagion semantics.** DECISIONS K-V4-04 (`docs/DECISIONS.md:1631`): *"Contagion (Zehir G4) = hedefteki kalan konak yığın/süresini devreder"* — transfers the remaining stacks/time. The transform text instead claims a 50% time fraction (`scripts/locale/en.json:892`), which neither the decision nor the runtime does (TX-02).

**S3 — No metadata subtitles.** DECISIONS decision 11 (`docs/DECISIONS.md:34`): *"No metadata subtitles ("14 runes · depth 3")"*; UI_RULES (`docs/UI_RULES.md:75`): *"No helper or explainer text. A panel is its title plus the decision."* Tower-details subtitle (`ui/tower_details.gd:254-257`) and tree-card subtitle/hints (`ui/meta_trees_view.gd:478-499`) break this (TX-13, TX-14). Note the tree explain lines cite a user request for plain words (`scripts/meta/tree_text.gd:95-96`), and the structure story line was accepted later (`docs/DECISIONS.md:2526`, story line font change) — these are unresolved rule conflicts needing an explicit exception in UI_RULES, not silent coexistence.

**S4 — Rarity word on the selected tower card.** DECISIONS (`docs/DECISIONS.md:351-352`): *"Seçili kule bilgi kartında da nadirlik sözcüğü yoktur, sınıf amblemi nadirlik rengindedir"* (no rarity word on the selected tower card; rarity is colour only). The tower *details* panel subtitle includes the rarity word via `details_body_line` (`scripts/locale/en.json:1833`) at `ui/tower_details.gd:254-257`, and the hover card meta line does the same (`ui/hud_tooltip.gd:161`). The decision names the card specifically; whether details/hover are exempt is UNVERIFIED — flagged as tension (TX-13).

**S5 — Tutorial is the only explanatory text.** DECISIONS (`docs/DECISIONS.md:2831`): *"The tutorial is the only place with explanatory text; normal panels keep "title + decision"."* Counter-examples: tree explain lines (`ui/meta_trees_view.gd:488-490`), `tip_alt` helper line in every rune tooltip (`ui/hud_tooltip.gd:97`), structure story lines (`ui/structure_decision.gd:144-150`, shown at `:577-578`). The event/story exception was later decided for castle letters (`docs/DECISIONS.md:3041`: short story + outcome lines from data), which supersedes the older blanket ban for events specifically; no equivalent later decision was found for tree-card hints or `tip_alt`.

**S6 — Keywords JSON owns the glossary.** DECISIONS tooltips-v2 (`docs/DECISIONS.md:331-332`): *"`data/keywords_v1.json` owns EN/TR glossary names, definitions and aliases"*. Thirteen entries actually live in code (`ui/keyword_text.gd:10-193`) and merge over the JSON (`ui/keyword_text.gd:200-202`), including a forced overwrite of `tier` (TX-17).

**S7 — Alt-freeze keyword tooltips (compliant).** DECISIONS (`docs/DECISIONS.md:331-334`) describes Alt freezing the tooltip and enabling keyword hover with a 250 ms grace. This is implemented as described (`ui/hud_tooltip.gd:261-344`). Only the appended `tip_alt` instruction sentence conflicts with UI_RULES:75 (TX-15).

**S8 — One trigger sentence per graft slot (compliant).** DECISIONS mechanics-v3 (`docs/DECISIONS.md:69`): *"Graft slots show one localized trigger sentence … in crafting, inspector and tooltips."* Implemented via `slot_trigger` (`scripts/rune_describe.gd:770-778`) and used in `describe` (`scripts/rune_describe.gd:385-386`). No violation found.

**S9 — Intro presentation.** Older decision (`docs/DECISIONS.md:2828-2830`): simulation at ×0.12, input ignored ≤ 4 s; design (`docs/design/TUTORIAL_V1.md:78-83`): ends after 3.4 s, camera close size ≈ 7 tiles. Code: `HOLD = 0.0`, indefinite wait (`scripts/intro_director.gd:10-11`, `:194`), `follow_intro(..., 14.0)` (`scripts/intro_director.gd:191`), and the `DURATION` constant (3.4) is declared but never used (grep: single occurrence at `scripts/intro_director.gd:11`). A later decision (`docs/DECISIONS.md:2988`): *"enemy / tower intros pause and wait for input"* matches the code. Verdict: code follows the later decision; DECISIONS and TUTORIAL_V1 contradict each other and TUTORIAL_V1 is stale (TX-31).

**S10 — Output description after crafting.** DECISIONS decision 5 (`docs/DECISIONS.md:28`): *"The output rune's description is shown after crafting."* In the tutorial the grafted output cannot even be taken until free play (TX-25), so the taught craft result is never inspected or socketed during the scripted steps.

**S11 — UA05 focus scaling.** DECISIONS (`docs/DECISIONS.md:1548-1549`): head artifact params ×1.2, others ×0.95 (bonus-like params only). Runtime `param()` applies `SpecArtifacts.scale` (`scripts/artifacts.gd:99`, `scripts/meta/spec_artifacts.gd:75-82`); description text uses raw catalog params (`scripts/artifacts.gd:589-597`) — the player is shown unscaled numbers (TX-23).

**S12 — TEXT-V2 graft line pattern (mostly compliant in Godot).** DECISIONS (`docs/DECISIONS.md:2666-2669`) prescribes the single-pattern graft line and states *"Godot (`rune_describe.gd`) and Python (`resolver.py`) [use] the same rule."* Godot complies (`scripts/locale/en.json:928`, `scripts/rune_describe.gd:418`). Python does not fully (TX-27).

**S13 — Mana mark converts only its own victim.** DECISIONS economy-v2 (`docs/DECISIONS.md:99-100`): *"A mark converts only HP removed from its own victim … the old radius no longer collects neighbouring damage."* Godot text complies (`scripts/locale/en.json:517`). The Python twin still describes radius collection (`rules/python/resolver.py:1272`) — stale reference text (TX-27).

**S14 — Developer strings English-only (compliant, with a wrinkle).** DECISIONS (`docs/DECISIONS.md:1348`) keeps dev-lab strings English-only in `ui/dev_lab.gd`. The sub-audit found the audio-lab section additionally mixes `if tr else` literals (`ui/dev_lab.gd:795-805` per sub-audit; not re-opened by this reviewer — UNVERIFIED line range). Dev-only surface; not counted as a player-UI violation.

---

## 3. BUGS / BROKEN / FRAGILE

### TX-01 — EN V3/V3S artifact `_short` truncation (P1)
- **Scenario:** Run V3, English UI. Reward/offer cards prefer `_short` (`scripts/artifacts.gd:580-582`). Cards read: "Every damage-over-time ticks 1" (`scripts/locale/en.json:1478`; desc "1.5×" at `:1477`), "Bleed damage × 1" (`:1487`; desc "× 1.25" at `:1486`), "Meteors fall every × 0" (`:1526`; desc "× 0.75" at `:1525`), "Tower prices grow × 1" (`:1571`), "…stuns 1 tile for 0" (`:1544`; desc "0.5 s" at `:1543`). The pattern is mechanical: every EN short containing a decimal number is cut at the decimal point. TR counterparts are complete (`scripts/locale/tr.json:1478` "× 1,5 sık işler", `:1487` "× 1,25"), so this is also an EN/TR semantic mismatch that placeholder-parity tests cannot see (no placeholders in these strings).
- **file:line:** `scripts/locale/en.json:1478,1487,1490,1493,1496,1502,1505,1526,1529,1532,1538,1541,1544,1571`; correct descs at `:1477,1486,1525,1543`.
- **Severity:** P1 — wrong gameplay numbers shown on cards in EN.

### TX-02 — Contagion transform text 50% vs runtime 100% (P1)
- **Scenario:** Poison G4 Contagion grafted (transform) onto a non-poison status host. The graft detail line reads "…({pct}% of the time left)" with pct from `patch.contagion_frac` default 0.5 (`scripts/rune_describe.gd:129`, `scripts/locale/en.json:892`). Runtime copies remaining stacks and duration verbatim: `duration = source.left` (`scripts/combat_statuses.gd:804`), `stack_left` duplicated (`scripts/combat_statuses.gd:836`), header comment "transfers remaining stacks and remaining duration directly" (`scripts/combat_statuses.gd:751`). `contagion_frac` exists in data (`data/rune_mechanics_v1.json:1801` native op, `:1973` graft patch) but is consumed nowhere in `scripts/` except the describe line. The static poison text contradicts the graft text and matches runtime: "copies of the same Poison stacks with the time they have left" (`scripts/locale/en.json:199`).
- **file:line:** `scripts/rune_describe.gd:129`, `scripts/locale/en.json:892`, `data/rune_mechanics_v1.json:1973`, `scripts/combat_statuses.gd:804`.
- **Severity:** P1 — wrong gameplay number in the graft preview; either the text or both engines must change (decision K-V4-04 supports 100%).

### TX-03 — V3 kept-artifact overrides absent from text (P1)
- **Scenario:** Run V3 (`RunV3.active`), own R02. Gameplay uses override `status_duration_mult = 1.5` (`data/artifacts_v3.json:37`) via `param()` (`scripts/artifacts.gd:96-98`), but `Artifacts.text()` builds values only from classic catalog params (`scripts/artifacts.gd:589-597`) where R02 is 1.2 (`data/artifacts_v1.json:121`), and the desc template is "last ×{status_duration_mult} as long" (`scripts/locale/en.json:1624`). Same for R04: override 1.6 (`data/artifacts_v3.json:44`) vs classic 1.25 (`data/artifacts_v1.json:156`, text `scripts/locale/en.json:1630`). R07: override `shared_target_bonus` 0.25 (`data/artifacts_v3.json:50`) vs classic 0.1 (`data/artifacts_v1.json:208`, text "{shared_target_bonus_pct}%" at `scripts/locale/en.json:1639` → shows 10%, real 25%). The `i18n.gd` injection path has the same blind spot (catalog params only, `ui/i18n.gd:54-68`).
- **file:line:** `scripts/artifacts.gd:96` (runtime) vs `scripts/artifacts.gd:591` (text); `data/artifacts_v3.json:37,44,50`.
- **Severity:** P1 — displayed effect numbers are the classic-run numbers while the v3 run plays by different numbers.

### TX-04 — Transform text describes patch, compiler merges (P1 for acid; pattern P2)
- **Scenario:** Graft Poison G3 Corrosion (`acid_shred` patch 0.02, `data/rune_mechanics_v1.json:1769`, graft patch `:1932`) onto a Poison G5 host (native `acid_shred` 0.03, `data/rune_mechanics_v1.json:1785`). The compiler merges transform patches order-independently with `max` rule (`scripts/rune_modes.gd:254-262`; rule table `data/rune_mechanics_v1.json:6359`), so the effective value is 3%. But `_transform_text` renders the patch value: `pct` from `patch.acid_shred` (`scripts/rune_describe.gd:139-140`, template `scripts/locale/en.json:965` "each Poison stack melts {pct}% armor"). The host status line on the same op shows the merged 3% (`scripts/rune_describe.gd:184-185` → `scripts/locale/en.json:964`) — the same tooltip contradicts itself (2% vs 3%). The same patch-direct pattern is used for contagion/persist/wound/crystal/echo/cadence branches (`scripts/rune_describe.gd:128-146`); for shipped single grafts those values coincide with merged results (sub-audit; other branches UNVERIFIED as player-visible errors). Stacks/intensity/rupture branches correctly read merged host values (`scripts/rune_describe.gd:122-127`, `:144`).
- **file:line:** `scripts/rune_describe.gd:139`, `scripts/rune_modes.gd:262`, `data/rune_mechanics_v1.json:1932`.
- **Severity:** P1 for the proven acid case; P2 latent for sibling branches.

### TX-05 — Boss HP ignores champion factor (P1)
- **Scenario:** Roads/Run-V3 map, hover a next-wave cell or champion. `EnemyInfo.info` computes HP from wave/campaign only (`scripts/enemy_info.gd:17-23`); the hover stat row uses `info.stats.hp` (`ui/hud_status.gd:578-586`). Actual spawn multiplies `max_hp` by the camp champion `factor` after setup (`scripts/game.gd:2074`, `:2081`), with factors 0.6 / 0.8 / 1.0 / 1.25 by archetype (`data/camps_v2.json:262,270,278,290`). Displayed boss HP can therefore be off by −40%…+25%. The test encodes the same omission: expected HP is recomputed with the identical wave×campaign formula and no champion factor (`tests/test_enemy_info.gd:17-26`). Inspector desc percentages (armor/control) are unaffected.
- **file:line:** `scripts/enemy_info.gd:21`, `scripts/game.gd:2081`, `data/camps_v2.json:262`.
- **Severity:** P1 — wrong stat shown for champions.

### TX-06 — Tutorial `enemy_intro` soft-lock path (P0 impact, low likelihood)
- **Scenario:** Tutorial step `enemy_intro` advances only on `intro_finished {group: enemies, id: normal}` (`data/tutorial_v1.json:196-208`). That event is emitted only on the normal finish path (`scripts/intro_director.gd:283-292`). `_abort()` (run end / map travel / save load, `scripts/intro_director.gd:180-182`) clears the card without emitting it (`scripts/intro_director.gd:222-230`), although `seen` was already marked at begin (`scripts/intro_director.gd:247`). A queued enemy that dies/leaks before its intro begins is dropped and stays unseen (`scripts/intro_director.gd:205-213`), re-offered only by the next specimen of that kind. During this step the narrator — which contains the Skip button (`ui/tutorial/narrator_panel.gd:56-62`) — is force-hidden (`ui/tutorial/coach_overlay.gd:35`), so `tut_enemy_intro_title/body` (`scripts/locale/en.json:2683-2684`) are never even shown, and there is no fallback advance (e.g. on wave-1 `wave_end`). Mitigations make this hard to hit (HOLD=0 freezes the sim once the intro begins; the first normal spawns visible), but the only escape is abandoning the tutorial run via the pause menu (`menu` is always allowed, `scripts/tutorial.gd:37`).
- **file:line:** `data/tutorial_v1.json:201`, `scripts/intro_director.gd:222`, `ui/tutorial/coach_overlay.gd:35`.
- **Severity:** P0 by the brief's definition (softlock of the tutorial), low likelihood.

### TX-07 — Structure tags ghost across map travel (P2)
- **Scenario:** A structure tag is open when the map travels/rebuilds. Tags live in `IntroDirector.tags` and are removed only on X-close, which also marks the kind seen (`scripts/intro_director.gd:107`, `:119-125`). `cancel_all()`/`_abort()` never clear tags (`scripts/intro_director.gd:217-230`), and `rebuild_map` only cancels intros and clears `observed_pois` (`scripts/game.gd:1621-1623`). `discover()` marks the POI observed before creating the tag (`scripts/intro_director.gd:85-103`), and `_tag` early-returns while a tag exists — so after travel the old panel floats at old world coordinates, blocks a fresh correct tag for that kind, and closing it marks the kind seen (intro lost).
- **file:line:** `scripts/intro_director.gd:217`, `scripts/game.gd:1622`.
- **Severity:** P2.

### TX-08 — Boss intro repeats every RunV3 session (P2)
- **Scenario:** Run V3 persists enemy intros via the bestiary (`scripts/intro_director.gd:44-53`, `:249-251`), but `RunV3.note_seen` explicitly returns for `boss` (`scripts/run_v3.gd:223-227`). Boss seen is set in-memory at begin (`scripts/intro_director.gd:247`) yet never written, so the boss cinematic replays next session. Distinct champions exist as data, but the seen key is just `boss`.
- **file:line:** `scripts/run_v3.gd:224`, `scripts/intro_director.gd:249`.
- **Severity:** P2.

### TX-09 — Child kinds get HOLD cinematics (P2)
- **Scenario:** Every spawn calls `intros.enemy(e)` (`scripts/game.gd:2102`), including death-split children (`scripts/enemy_v3_runtime.gd:154-157`) and necromancer summons (`scripts/enemy_v3_runtime.gd:103-106`). `enemy()` offers any visible enemy with no kind/generation exclusion (`scripts/intro_director.gd:70-72`), and the card waits indefinitely (`scripts/intro_director.gd:194`). A first splitter encounter can chain up to three wait-for-input pauses (splitter → mudling → mudlet; necromancer → rattle). RunV3's bestiary order excludes mudling/mudlet/rattle (`data/run_v3.json` bestiary order per sub-audit; not re-opened here — UNVERIFIED line range), but the director has no equivalent exclusion.
- **file:line:** `scripts/game.gd:2102`, `scripts/intro_director.gd:70`.
- **Severity:** P2 (annoyance, dismissable).

### TX-10 — Dwell clock text wrong units (P2)
- **Scenario:** Supporter Accumulator (`support_accumulator`, dwell clock). Locale text: "Build-up: starts after {start} s, peaks after {max} s" (`scripts/locale/en.json:2541`; TR same at `scripts/locale/tr.json:2541`), fed from `clock.start/max` (`ui/merchant_skin.gd:166`). But `start`/`max` are potency fractions, not times: coverage multiplies potency by `lerp(start, max, dwell_time / ramp_s)` (`scripts/support/support_coverage.gd:234`), with data `start 0.4, max 1.8, ramp_s 6.0` (`data/supporter_bodies_v1.json:59`). Actual behavior: support begins immediately at ×0.4 potency and peaks after 6 s — the text invents "0.4 s / 1.8 s" timings and hides the real ramp.
- **file:line:** `scripts/locale/en.json:2541`, `scripts/support/support_coverage.gd:234`, `data/supporter_bodies_v1.json:59`.
- **Severity:** P2 — wrong numbers/units for one supporter body.

### TX-11 — Blind keyword promises nonexistent effects (P2)
- **Scenario:** Alt-hover "Blind" (`data/keywords_v1.json:234-235`): "Blind lowers accuracy, support power and control resistance, and also applies a small Slow." There is no accuracy mechanic anywhere in `scripts/` (grep `accuracy`: no matches). Blind's `support_down` (data `data/rune_mechanics_v1.json:2644`, intended −15%) is stored on the status record (`scripts/combat_statuses.gd:77`) but never consumed — grep `support_down` in `scripts/` returns only that storage line; the Python twin mirrors the dead field (`rules/python/sim_statuses.py:399` per sub-audit). The compiled op text correctly mentions only what exists: control-resistance drop + slow (`scripts/rune_describe.gd:196`, `scripts/locale/en.json:802`). So the glossary promises two effects the game does not apply, while the ability text omits the intended one.
- **file:line:** `data/keywords_v1.json:235`, `scripts/combat_statuses.gd:77`, `data/rune_mechanics_v1.json:2644`.
- **Severity:** P2 for the text; note the underlying dead `support_down` is a gameplay gap outside this area's ownership.

### TX-12 — Shred wording (P2)
- **Scenario:** Keyword "Shred" (`data/keywords_v1.json:163`): "Shred reduces armor, which increases physical damage taken." Shred actually subtracts from effective armor (`scripts/enemy.gd:724`: `armor + armor_up − max(reduction, sup_armor) − acid`), which raises damage taken from *all* armor-respecting sources, not only physical. Separately, static text says "lowers armor by {shred_pct} percentage points" (`scripts/locale/en.json:259`) while compiled text says "Reduces armor by {pct}%" (`scripts/locale/en.json:801`) for the same subtraction of e.g. 0.12 (`data/rune_mechanics_v1.json:2327`). Same ambiguity in corrosion texts ("melts {pct}% armor", `scripts/locale/en.json:193`, `:964`) vs the same subtraction (`scripts/enemy.gd:723-724`).
- **file:line:** `data/keywords_v1.json:163`, `scripts/enemy.gd:724`, `scripts/locale/en.json:259` vs `:801`.
- **Severity:** P2 — unclear/wrong unit wording; numbers themselves bind correctly.

### TX-13 — Tower-details metadata subtitle + rarity word (P2, SPEC)
- **Scenario:** Open tower Details. Under the title sits a metadata subtitle `body · G# · {rarity} · rune power ×… · range …` built at `ui/tower_details.gd:254-257` from `details_body_line` (`scripts/locale/en.json:1833` begins "{rarity} · …"), followed by rune line (`ui/tower_details.gd:274`) and mechanic sentence (`ui/tower_details.gd:263`). This is title + metadata subtitle + explanatory lines, against UI_RULES:75 and DECISIONS:34; the rarity word also tensions DECISIONS:351-352 (see S4). The hover card repeats the pattern (`ui/hud_tooltip.gd:161`).
- **file:line:** `ui/tower_details.gd:254`, `scripts/locale/en.json:1833`.
- **Severity:** P2.

### TX-14 — Tree card subtitle/explain/hints (P2, SPEC — decision needed)
- **Scenario:** Classic skill-tree selected card and hover tip. `_lines_for` appends a dim metadata subtitle `tree · tier · cost` (`ui/meta_trees_view.gd:478-485`), a plain-words explanation line (`ui/meta_trees_view.gd:488-490`, source `scripts/meta/tree_text.gd:97-99` `st3_x_*` keys, e.g. full sentences at `scripts/locale/en.json:2881-2950` per sub-audit), requirement lines, and hover-only control hints "Unlock: double-click / Enter" etc. (`ui/meta_trees_view.gd:499,508,513`; texts `scripts/locale/en.json:2269-2271`). Against UI_RULES:75 / DECISIONS:2831 this is helper text in a panel; against `scripts/meta/tree_text.gd:95-96` it implements a user request ("skill tree'de alt taraftakiler anlaşılır değil" — lower nodes unclear). Needs an explicit rule exception or removal; currently both stand.
- **file:line:** `ui/meta_trees_view.gd:485`, `ui/meta_trees_view.gd:490`.
- **Severity:** P2.

### TX-15 — `tip_alt` helper line in every rune tooltip (P2, SPEC)
- **Scenario:** Every rune tooltip appends "Hold Alt to explore keywords." (`ui/hud_tooltip.gd:97`, `scripts/locale/en.json:1276`). By the letter of UI_RULES:75 this is helper text in a tooltip panel. Borderline: the Alt-keyword system itself is decided (DECISIONS:331-334), but the standing instruction sentence is not exempted anywhere.
- **file:line:** `ui/hud_tooltip.gd:97`, `scripts/locale/en.json:1276`.
- **Severity:** P2.

### TX-16 — Glossary coverage gaps (P2)
- **Scenario:** Alt-hovering a term in a description/inspector can never open a definition for: prime, static, lit, ramp, conductive, focus, harvest, imprint, guard, held, death_watch (statuses at `data/rune_mechanics_v1.json:679-754`, used in texts e.g. `op_prime` `scripts/locale/en.json:731`, conductive `:157-159`, imprint `:888`), nor Decompression (ability `scripts/locale/en.json:233-237`), Fork (`:647`, `:870`), Push/ForceMove (`:644`, `:810`), or the wind element (`scripts/locale/en.json:605`; damage-type entries cover fire…lava at `data/keywords_v1.json:813-974` but not wind). Covered statuses: burn, slow, cold, freeze, charge, stun, poison, wet, shred, blind, bleed, mana_mark (`data/keywords_v1.json:5-333`, read in full).
- **file:line:** `data/rune_mechanics_v1.json:751` (prime), `data/keywords_v1.json` (absence).
- **Severity:** P2 — mechanics with no explanation at the exact point the Alt system exists to explain.

### TX-17 — "tier" definition collision (P2, SPEC)
- **Scenario:** JSON `tier` means skill-tree node size (`data/keywords_v1.json:462-489`, aliases T1–T5). Code `EXTRA_KEYWORDS.tier` means Run-V3 enemy power step (`ui/keyword_text.gd:53-66`, same T1–T5 aliases), and `glossary()` forcibly overwrites the JSON entry (`ui/keyword_text.gd:200-202`). Hovering "T3" in a tree context therefore shows the enemy-tier definition. The enemy numbers themselves currently match data (`data/run_v3.json:65-70`: hp 1.55, count 1.1 — verified), so the defect is the collision/override, not the numbers.
- **file:line:** `ui/keyword_text.gd:201`, `data/keywords_v1.json:462`.
- **Severity:** P2.

### TX-18 — Enemy weak/strong + traits computed but not rendered (P2, TANGLE)
- **Scenario:** `EnemyInfo.info` computes `weak`/`strong` for every kind (`scripts/enemy_info.gd:85-86`) and `traits` (`scripts/enemy_info.gd:34-71,87`). Neither renderer uses them: hover card uses name/stats/desc (`ui/hud_status.gd:569-589`), inspector uses desc + live lines (`ui/camp_inspector.gd:269-277`), and the test asserts their absence (`tests/test_enemy_info.gd:47-49`). Dead weight: all `enemy_*_weak/strong` keys, `enemy_tip_weak/strong` (`scripts/locale/en.json:2580-2581`), `enemy_support_flat/shorten` fragments (`:2583-2584` — also semantically stale: shipped support data has `hp_regen`/`armor_up` only, `data/rune_mechanics_v1.json:5850-5856`; the generic pulse shorten path at `scripts/enemy_support.gd:45-59` is unused by shipped kinds), the `traits` array (only the test reads it, `tests/test_enemy_info.gd:31-39`), and classic `intro_<enemy>_line` keys (`scripts/locale/en.json:2701-2707`) which enemy cards never use (they use `enemy_info.desc`, `ui/intro_card.gd:129`).
- **file:line:** `scripts/enemy_info.gd:85`, `ui/hud_status.gd:571`.
- **Severity:** P2.

### TX-19 — Dead/stale locale material (P2, TANGLE)
- Dead templates with no `_t` caller in `scripts/`/`ui/` (grep-verified samples): `kid_line` (`scripts/locale/en.json:824`), `title_grafts` (`:820`), `nested_heading` (`:826`), `op_off_carrier` (`:832`, empty), `op_mini_meteor` (`:833`), `op_field_icd` (`:836`), `mana_graft_note` (`:837`; its content survives as `pick_defense_note` usage only), `summary_line`/`summary_graft` (`:838-839`), generic `story_target` (`:848`), `story_effect` (`:852`), `op_target_icd` (`:860`), `op_pressure`/`op_pressure_total` (`:899`, `:906` — replaced by `graft_weaker/stronger`), `op_effect_name` (`:905`), `op_no_damage_here` (`:913`), `graft_upstream_power` (`:931`), templates-section `carrier.decompression_splash` (`:710`; live text is `carriers.decompression_splash` at `:573`). Supplied-but-unused values: Chain `verb` (`scripts/rune_describe.gd:268`), Fork `every` hardcoded `""` (`scripts/rune_describe.gd:286`), pressure `r` (`scripts/rune_describe.gd:511`), `graft_pick_grade` empty template (`scripts/locale/en.json:926`).
- `merchant_recruit` "Join · 12 ◆" (`scripts/locale/en.json:1308`) is dead (only existence-checked at `tests/test_merchant_pools.gd:211`); the live key is `merchant_recruit_price` (`:1044`) fed from data (48 stones, `data/merchants_v1.json:6`). The stale 12 matches a superseded decision value and would mislead any future reuse.
- `controls_help` (`scripts/locale/en.json:1074`) has no caller, and is stale anyway: it omits 5× speed (`scripts/keybinds.gd:21`) and lists fixed keys although bindings are rebindable (`scripts/keybinds.gd:9-25`).
- Unused keys with no code reference found: `empty_tower_hint` (`scripts/locale/en.json:1093`), `summon_class_note` (`:1191`), `v8_travel_footnote` (`:1284`), `set_language_note` (`:1148`).
- `scripts/locale/meta_en.json` is an entire EN-only locale file (351 keys per prior audit `docs/reports/2026-11-25_27/04_kod_denetimi_ve_performance.md:516-523`, cited not re-counted) with no TR counterpart; runtime `i18n.gd` no longer loads it (current `ui/i18n.gd` has no meta loader — read in full). Only the generator `tools/meta/spec_artifacts_v2.py:25` reads it. Dead weight that invites edits to a file the game never reads.
- Heal legacy: no shipped ability has carrier `heal` (carrier definition at `data/rune_mechanics_v1.json:424`; carrier list grep shows no `heal` ability). Unreachable describe branches remain at `scripts/rune_describe.gd:413,701,728,838,865`, plus `op_tf_heal` (`scripts/rune_describe.gd:137-138`; no `heal_supp` patch exists in graft data), `slot_trigger_heal` naming the removed "Healing Suppression" ability (`scripts/locale/en.json:768`), and carrier text (`:588`).
- **file:line:** `scripts/locale/en.json:824`, `scripts/locale/en.json:1308`, `scripts/locale/meta_en.json:1`.
- **Severity:** P2.

### TX-20 — Merchant bag dock dead code with wrong cap (P2, TANGLE)
- **Scenario:** `_sync_bag_dock` hides all bag sections and returns unconditionally (`ui/merchant_panel.gd:470-474`: `# N7 … merchant shows only its stock`, `if true: return`). Everything below is unreachable, including the artifact section that hardcodes 16 slots (`ui/merchant_panel.gd:314`) and heads `"%d / 16"` (`ui/merchant_panel.gd:545`) while its own open cap is `slot_limit()` (`:544`) and data `slots` is 8 (`data/artifacts_v1.json` `slot_count()` at `scripts/artifacts.gd:40-41`). Not player-visible today (dock always hidden) — downgraded from the sub-audit's P1 estimate after verification — but a ready-made wrong number if the early return is ever removed.
- **file:line:** `ui/merchant_panel.gd:473`, `ui/merchant_panel.gd:545`.
- **Severity:** P2.

### TX-21 — Supporter rune projections unexplained (P2)
- **Scenario:** Socket a rune into a supporter tower. The rune tooltip/inspector still describes normal attack damage (no `support` handling in `ui/craft_table.gd` or `ui/rune_inspector.gd` — grep: no matches), while the actual effect is a SupportProgram projection (amp/extend/grant/vuln/jolt/… per DECISIONS supporter section). `SupportData.describe` (`scripts/support/support_data.gd:242-249`) returns branch data (`kind/pct/add/mult/conditional/event_scoped`) built for display ("Branch text for the tower card / craft preview", `:241`) but has no caller under `ui/` (grep). Tower card shows only potency + mode tip "Support: {p} — Click: switch Ally/Enemy (targets are automatic)" (`scripts/locale/en.json:2480`, used at `ui/hud_tower_card.gd:387`), which never says what Ally vs Enemy projections do, nor the depth conditions (depth-1 parent-tag/window conditions, DECISIONS supporter rules). Body-level coverage/clock/potency *is* explained (`ui/merchant_skin.gd:110-112`, `:140-170`) — the rune's contribution is the missing half.
- **file:line:** `scripts/support/support_data.gd:241`, `scripts/locale/en.json:2480`.
- **Severity:** P2 — a whole mechanic (rune→support projection) with no player-facing explanation.

### TX-22 — Supporter coverage parameters omitted (P2)
- **Scenario:** Supporter tooltips: cone text gives only reach (`scripts/locale/en.json:2535`) although the body defines `half_deg 35` (`data/supporter_bodies_v1.json:23`); graph text gives link range only (`scripts/locale/en.json:2538`) although the body defines `max_links 4`, `bond_r`, `link_decay 0.85` (`data/supporter_bodies_v1.json:79`); triangle text names partner range only (`scripts/locale/en.json:2539`) although the body defines `fallback_potency 0.3` for missing partners (`data/supporter_bodies_v1.json:100`). `_support_text` only forwards `r/link_r/partner_r` (`ui/merchant_skin.gd:145-157`).
- **file:line:** `scripts/locale/en.json:2535`, `data/supporter_bodies_v1.json:23`.
- **Severity:** P2.

### TX-23 — UA05 focus scaling invisible in text (P2)
- **Scenario:** With `artifact.focus` active, `param()` scales bonus-like params (head ×1.2, others ×0.95) via `SpecArtifacts.scale` (`scripts/artifacts.gd:99`, `scripts/meta/spec_artifacts.gd:75-82`), but `Artifacts.text()` substitutes raw catalog params (`scripts/artifacts.gd:589-597`) and the i18n injection likewise (`ui/i18n.gd:62-68`). The tooltip lexicon line adds only an event counter (`scripts/meta/spec_artifacts.gd:86-92`), never the focus multiplier. Descriptions systematically understate (head) or overstate (others) the effective numbers.
- **file:line:** `scripts/artifacts.gd:99`, `scripts/meta/spec_artifacts.gd:81`.
- **Severity:** P2.

### TX-24 — Dead tutorial coach anchors (P2)
- **Scenario:** Steps `next_wave` (secondary `next_wave_preview`) and `champion` anchor to front chips / boss pip (`ui/tutorial/hud_anchors.gd:12-18`). In roads maps those controls are invisible: `front_chips.visible = false` (`ui/hud_status.gd:481`), `boss_pip.visible = not directed` (`ui/hud_status.gd:455`), and `_children_rect` requires a visible parent (`ui/tutorial/hud_anchors.gd:53-60`). The frame is then skipped (`ui/tutorial/coach_overlay.gd:70-76`). `next_wave` is mitigated by its world marker; `champion` (`data/tutorial_v1.json:313-318`, target only) gets no highlight at all. Chips are still built under the invisible parent (legacy dead work).
- **file:line:** `ui/tutorial/hud_anchors.gd:12`, `ui/hud_status.gd:481`.
- **Severity:** P2.

### TX-25 — Grafted output unreachable in tutorial (P2)
- **Scenario:** The graft step advances on `craft {base: fire2}` (`data/tutorial_v1.json:243-260`). `do_craft`/`store.craft()` leaves the output on the craft table (`scripts/game.gd:3450-3454`); taking it requires `take_output`/`output_to_slot`, both gated (`scripts/game.gd:3457-3464`) and absent from the scout/structure/second_front/champion allow lists (`data/tutorial_v1.json:262-325`). The crafted rune therefore sits unused through three steps until scripted play ends, and no text teaches taking/socketing the crafted rune — although DECISIONS decision 5 expects the output's description to be shown after crafting (S10).
- **file:line:** `scripts/game.gd:3457`, `data/tutorial_v1.json:262`.
- **Severity:** P2 — teaching gap at the game's core verb.

### TX-26 — Camera tutorial text vs rebindable keys / zoom-at-fit (P2)
- **Scenario:** `tut_camera_body` hardcodes "Drag with the middle mouse button or turn with Q/E. Scroll to zoom." (`scripts/locale/en.json:2666`). Rotation actually goes through rebindable actions `rot_left/rot_right` (`scripts/keybinds.gd:14-15`, checked at `scripts/camera_rig.gd:124-127`) — stale after any rebind in Settings → Controls. The step also requires both `camera_moved` and `camera_zoomed` (`data/tutorial_v1.json:75-78`), but zoom emits only when the clamped size actually changes (`scripts/camera_rig.gd:95-97`); zooming out at the fit limit produces no event and no feedback.
- **file:line:** `scripts/locale/en.json:2666`, `scripts/camera_rig.gd:97`.
- **Severity:** P2.

### TX-27 — Python describe twin divergence (P2, TANGLE)
- **Scenario:** `rules/python/resolver.py` loads only the TR locale (`:1160`, `_TEXT = … tr.json`) and implements a partial second describe: wet renders as duration only (`:1262-1263`, omitting resist/chain/freeze effects that Godot quantifies at `scripts/rune_describe.gd:190`), mana_mark still describes radius collection (`:1272`) contrary to DECISIONS (`docs/DECISIONS.md:99-100`), and its crystal sentence keys on `p.get("crystal")` (`:1273`) while compiled ops carry `crystal_chance` (`data/rune_mechanics_v1.json:4611`), so that sentence never appears. Several families fall back to spec `family_tr` names or raw f-strings (`:1220-1223`, `:1286-1293`). DECISIONS TEXT-V2 claims Godot/Python apply the same graft-line rule (`docs/DECISIONS.md:2669-2670`); the Python text layer is a lossy duplicate that will keep drifting, and EN text correctness is never exercised by the Python suite.
- **file:line:** `rules/python/resolver.py:1160`, `rules/python/resolver.py:1272`.
- **Severity:** P2 (reference/diagnostic text, not player-facing in-game).

### TX-28 — Unexplained terms and gated-ability identities (P2)
- **"Income budget"** is used in every mana text (`scripts/locale/en.json:505,511,517`) but defined nowhere in the rune texts; the keyword definition mentions it (`data/keywords_v1.json:313`) yet no alias matches "income budget", so Alt-hover cannot open it.
- **Rune identities promise gated abilities as core identity:** Fire "Their movement and their Burn ticks become attacks…" (`scripts/locale/en.json:69`, trail/ember/heat are G3–G5), Hive "their kills hatch more beetles" (`:465`, Brood is G2), Poison names Contagion (`:177`, G4). A new account holding only G1 abilities is promised behavior it does not have (the desc_audit flagged the ice identity similarly, `docs/research/desc_audit/report.json:102-112`).
- **Static Wet text never quantifies the resistance drop** (`scripts/locale/en.json:223`) although the compiled text does (`:800`, value 0.2 at `data/rune_mechanics_v1.json:2068` per sub-audit).
- **Ember Splash range is stated in no fire text** (`scripts/locale/en.json:91-92` says "nearby"; range 1.5 at `data/rune_mechanics_v1.json:833`).
- **Hive bite phrasing:** "…every {op_summon_bite_s} s before Mother Hive" (`scripts/locale/en.json:469`) is opaque jargon of exactly the kind the Dec 9 desc audit was commissioned to remove (the audit itself is incomplete: `game/TODO.md:60-66` — 11/14 runes audited, Wind/Hive/Mana still open, report flags unverified, golden regeneration pending).
- **file:line:** `scripts/locale/en.json:505`, `scripts/locale/en.json:69`.
- **Severity:** P2.

### TX-29 — `i18n.gd` artifact injection latent breaks (P2, FRAGILE)
- **Scenario:** (a) Artifact id extraction `aid = key.trim_prefix("artifact_").get_slice("_", 0)` (`ui/i18n.gd:53`) cuts underscore ids to the first segment: for `artifact_V3_FAST_TICK_desc`, aid becomes `"V3"`, the catalog lookup (`ui/i18n.gd:55`) misses, and no params are injected. Harmless today only because every V3/V3S desc hardcodes its numbers (which is itself the drift risk behind TX-01/TX-03-style bugs); any future `{param}` in a V3 desc renders literally via `T.t`. (b) The `_desc_roads`/`_short_roads` keys fail the `ends_with("_desc")` test (`ui/i18n.gd:52`); they work only because `Artifacts.text()` passes values explicitly (`scripts/artifacts.gd:587-597`) — a direct `T.t("artifact_C02_desc_roads")` would leak `{traveling_discount_pct}` (no direct caller found; exhaustive search UNVERIFIED). (c) When `grants_effect` is set, artifact params are *replaced* by registry defaults rather than merged (`ui/i18n.gd:58-61`); sampled grants-effect artifacts have empty params, so no current loss is proven, but an artifact with both would silently lose its own placeholders (exhaustive check UNVERIFIED).
- **file:line:** `ui/i18n.gd:52`, `ui/i18n.gd:53`.
- **Severity:** P2 (latent).

### TX-30 — Hardcoded duplicate numbers (P2, FRAGILE)
- Recruit button is created with literal `"12"` (`ui/merchant_panel.gd:347`) and overwritten on refresh with the data value (`ui/merchant_panel.gd:1680`; real charge 48 at `data/merchants_v1.json:6` via `scripts/merchants.gd:144-145`). No persistent mismatch found (refresh runs at build), but the literal is a stale second source. Forge melt payout is a code literal `× 0.5` (`scripts/structures.gd:1048`) matching the "50%" texts (`scripts/locale/en.json:2616,2620`) today — number lives in neither data nor `{param}`, so a balance change silently desyncs text. `speed_invalid` says "Speed must be 1, 2 or 3." (`scripts/locale/en.json:1354`) although the tool API accepts 5× when unlocked (`tools/player_session.gd:197-201`); tool-facing only. Initial rune/tower head literals ("0 / 24", "0 / 16") are likewise overwritten from data/constants on refresh (sub-audit; `ui/hud_armory.gd` per-kind constant duplicates `data/shop_v1.json` `per_kind` — currently equal).
- **file:line:** `ui/merchant_panel.gd:347`, `scripts/structures.gd:1048`, `scripts/locale/en.json:1354`.
- **Severity:** P2.

### TX-31 — Intro spec conflict in docs (P2, SPEC)
- Covered in S9. Code follows the later decision (pause-and-wait); `docs/design/TUTORIAL_V1.md:78-83` (×0.12, ≤4 s, 3.4 s end, ≈7-tile camera) and the earlier DECISIONS entry (`docs/DECISIONS.md:2828-2830`) are stale, and `DURATION = 3.4` (`scripts/intro_director.gd:11`) is dead. Camera uses 14.0 (`scripts/intro_director.gd:191`).
- **file:line:** `scripts/intro_director.gd:10`, `docs/design/TUTORIAL_V1.md:78`.
- **Severity:** P2 (documentation).

### TX-32 — TR terminology drift (P2)
- **Scenario:** TR mixes `karo` (tile, standard, e.g. `scripts/locale/tr.json:810`) with `kare` at `scripts/locale/tr.json:733,734,739,908` and UI lines `:2333`, `:2517`. `status_ops.frozen`/`ramp` are untranslated English (`scripts/locale/tr.json:968,970`) unlike the correct `statuses` entries (`:612` "donma", `:622`); the fallback at `scripts/rune_describe.gd:222` would emit them, but no shipped op uses status frozen/static/ramp (sub-audit grep of data) — latent and UNVERIFIED reachable.
- **file:line:** `scripts/locale/tr.json:733`, `scripts/locale/tr.json:968`.
- **Severity:** P2.

### Verified correct (sampled, no action)
- EN/TR key and placeholder parity is structurally enforced (`scripts/rune_lib.gd:1482-1497`, `tests/test_locale.gd:48-51`); no EN-only/TR-only keys found by sub-audit.
- Static/descs bind `?`-free at all open grades (enforced by `tests/test_locale.gd:42-46`; suite status UNVERIFIED here).
- Poison/Water numbers after the Dec 9 changes (corrosion, Su Basıncı rename) bind correctly in both languages (§1).
- Seal keyword/text numbers match `data/run_v3.json:325-377` (hp30 1.3, fast ×2.0, escorts 2, champions 2, castle 15, night −0.5) — texts at `scripts/locale/en.json:3725-3733`.
- Control-resistance keyword numbers (+25%/s, max 75%, fade 4 s, `ui/keyword_text.gd:14`) match `data/rune_mechanics_v1.json:6337-6342`.
- Body mechanic lines bind live values for all 14 attacker mechanics (`ui/merchant_skin.gd:67-103` ↔ `scripts/locale/en.json:1779-1792`; proximity direction verified against `scripts/bodies.gd:342-345`).
- Legacy `class_desc_*` numbers (`scripts/locale/en.json:1194-1209`) still match `data/towers_v1.json:5-41` exactly; they are reachable only via the blind-observer tool fallback (`tools/player_session.gd:291`), not normal UI.
- `msg_intro_wisp` "2 mana per tile" (`scripts/locale/en.json:1112`) matches `data/world_v1.json:13`.

---

## 4. EXPLANATIONS (player-facing text quality)

Missing/wrong/unclear texts, consolidated (details in §3): TX-01 (EN card numbers cut at decimals — the single most visible text bug: it fires on the reward cards players actually read), TX-02/TX-03/TX-04/TX-05 (numbers that differ from runtime), TX-10 (dwell wrong units), TX-11/TX-12 (keyword definitions promising effects that don't exist or mis-scoping them), TX-16 (11 statuses + Decompression/Fork/Push/Wind have no glossary definition at all — Alt-hover silently does nothing for them), TX-21/TX-22 (supporter rune projections and coverage parameters unexplained), TX-23 (UA05 scaling invisible), TX-25/TX-26 (tutorial teaches craft but not taking the output; camera text stale under rebind), TX-28 (income budget undefined, identities promise gated abilities, wet quantification and ember range missing from static texts, hive "before Mother Hive" phrasing).

EN/TR mismatches beyond placeholders: TX-01 is EN-only (TR complete) — the truncation bug is language-asymmetric, so placeholder parity (`tests/test_locale.gd:51`) cannot catch it. Semantic TR drift is limited to TX-32 terminology. No EN-only or TR-only keys were found (§1); placeholder sets are identical by construction (`scripts/rune_lib.gd:1497`) and by test (`tests/test_locale.gd:51`).

Mechanics with no explanation at all: the 11 glossary-less statuses (TX-16), supporter rune projections (TX-21), income-budget arbitration (TX-28), and the graft pressure factor's derivation — `_pressure_text` shows only "Power ×{factor}, scaled to how often it triggers" (`scripts/locale/en.json:932-934`) since the detailed contacts line was removed as dead weight (`op_pressure`, TX-19); this simplification is consistent with DECISIONS TEXT-V2 (`docs/DECISIONS.md:2666-2669`) but leaves the factor unpredictable before crafting.

Texts breaking DECISIONS UI rules: TX-13, TX-14, TX-15 (helper/metadata text). The structure story line and event outcome lines are *later-decided exceptions* (`docs/DECISIONS.md:2526`, `:3041`) and are not counted as violations; UI_RULES should say so explicitly.

---

## 5. TANGLED CODE

- **Two artifact-param paths, neither complete:** caller-side (`scripts/artifacts.gd:589-597`, classic params only) and callee-side (`ui/i18n.gd:52-68`, catalog or registry-default params, replaces instead of merges). V3 overrides fall through both (TX-03); UA05 scaling falls through both (TX-23); `_roads` suffixes skip the callee path (TX-29).
- **Transform text reads patch, compiler merges:** `_transform_text` mixes merged-host reads (stacks/intensity/rupture, `scripts/rune_describe.gd:122-144`) with raw patch reads (contagion/acid/persist/…) — same function, two sources of truth (TX-04).
- **Glossary has two homes:** JSON (41 entries, `data/keywords_v1.json`) and code `EXTRA_KEYWORDS` (13 entries, `ui/keyword_text.gd:10-193`) with a forced overwrite for `tier` (TX-17). DECISIONS says JSON owns it (S6).
- **Dead computations kept alive by tests:** `enemy_info` weak/strong/traits are exercised by `tests/test_enemy_info.gd:20-39` but rendered nowhere (TX-18) — deleting the outputs requires updating the test that protects them.
- **Dead UI path with live-looking code:** merchant bag dock (`ui/merchant_panel.gd:465-504`) — 40 lines below an unconditional return, still hardcoding caps (TX-20). Similarly `controls_help`, dead locale keys, and templates (TX-19) persist because locale parity tests require EN/TR symmetry, not usage.
- **Legacy heal carrier:** spec carrier definition + five describe branches + two templates survive with no shipped ability using them (TX-19). The dormant-graft text (`graft_dormant_detail`) is therefore unreachable in shipped content.
- **Duplicated description engines:** Godot `rune_describe.gd` (914 lines) vs Python `resolver._op_text` partial reimplementation with its own f-string texts (TX-27). `graft_transform_status` is dead in Godot but live in Python (sub-audit) — the twins emit different template sets.
- **Intro lifecycle split:** cards are cancelled on travel (`cancel_all`) but tags are not (TX-07); seen-marking happens at begin for cards (`scripts/intro_director.gd:247`) but at close for tags (`:119-124`) — inconsistent loss semantics.
- **`meta_en.json` orphan:** a full EN-only locale that only a generator tool reads (TX-19).
- **`SupportData.describe` built for UI, never wired:** display-shaped branch data with no production caller (TX-21).

---

## 6. REFACTOR OPTIONS

**R1 — Single artifact text param source.** Make `Artifacts.text()` resolve values through the same `param()` path (v3 override + UA05 scale), and make `i18n.gd` merge (not replace) registry defaults, parse the artifact id by stripping known suffixes (`_desc_roads`, `_short_roads`, `_desc`, `_short`) instead of slicing at the first underscore. *Benefit:* fixes TX-03, TX-23, TX-29 in one place; text can never again diverge from `param()`. *Risk:* displayed numbers change in v3/UA05 runs (they become correct); `tests/test_artifact_texts.gd` expectations (which read raw catalog params at `:31-33`) must be updated to the live-param source. *Size:* S–M.

**R2 — Transform text from merged host values.** In `_transform_text`, read contagion/acid/persist/wound/crystal/echo/cadence from the merged host op (as stacks/intensity/rupture already do). Decide contagion semantics once: keep runtime 100% (K-V4-04) and delete `contagion_frac` from text/data, or implement the fraction in both engines. *Benefit:* fixes TX-02/TX-04; preview stops contradicting the host line. *Risk:* if runtime fraction is chosen instead, balance changes in two engines + parity tests. *Size:* S (text-only alignment) / M (runtime change).

**R3 — Regenerate EN V3 `_short` texts decimal-safely + numeric-parity test.** Rebuild shorts from descs without sentence-splitting on `.` (the apparent generator bug), and add a test extracting numbers from desc vs short per artifact in both languages. *Benefit:* fixes TX-01 permanently. *Risk:* low; shorts get slightly longer (test at `tests/test_artifact_texts.gd:30` caps card text at 70 chars — check fit). *Size:* S.

**R4 — One glossary home.** Move `EXTRA_KEYWORDS` into `keywords_v1.json` (keep code entries as generated fallback during migration), split `tier` into distinct ids for tree-tier vs enemy-tier with context-appropriate aliases, and generate missing status entries (prime/conductive/lit/imprint/guard/focus/harvest/held/death_watch/ramp/static + Decompression/Fork/Push) from the spec status list. *Benefit:* fixes TX-16/TX-17 and the DECISIONS ownership breach (S6). *Risk:* alias collisions in tree tooltips (T1–T5) need disambiguation by surface; golden tooltip captures may change. *Size:* M.

**R5 — Intro lifecycle hardening.** Emit `intro_finished` on abort for the tutorial's enemy step (or advance the tutorial on wave-1 `wave_end` as fallback); clear/free tags in `cancel_all()` without marking seen; exclude `generation > 0` and child kinds (mudling/mudlet/rattle) in `_offer`; persist boss seen per champion `name_key` in RunV3 instead of skipping `boss`. *Benefit:* fixes TX-06/07/08/09. *Risk:* tutorial walkthrough test (`tests/test_tutorial_v1.gd` per sub-audit) and intro tests need new abort/travel cases; behavior change is player-visible only in currently-broken paths. *Size:* M.

**R6 — Champion factor in enemy info.** Multiply HP by the camp champion factor in `EnemyInfo.info` when a camp/archetype is known (the name lookup already resolves champion info at `scripts/enemy_info.gd:76-78`), and add a roads-camp test case. *Benefit:* fixes TX-05. *Risk:* low; update `tests/test_enemy_info.gd:17-26` expected formula. *Size:* S.

**R7 — Dead-text purge with a usage sweep.** Add a test that every `ui.*` key referenced via `T.t("…")` literals exists in both locales and (separately, report-only first) that every locale key is referenced; then delete TX-18/TX-19/TX-20 dead material (weak/strong outputs + keys, dead templates, `merchant_recruit`, `controls_help`, unused hint keys, merchant bag dock body, heal branches, `meta_en.json` after migrating the generator tool's input). *Benefit:* removes the stale-number traps (12◆, /16, 50% melt duplication) and shrinks the parity surface. *Risk:* dynamic key construction (`"body_mechanic_" + mech`, `"intro_" + kind + "_line"`, `"st3_fx_" + stat` at `scripts/meta/tree_text.gd:67`) makes naive sweep false-positive — sweep must be allowlist-aware; `class_desc_*` is used by `tools/player_session.gd:291` (keep or migrate). *Size:* M.

**R8 — Python describe: share or retire.** Either generate Python op texts from the same templates for the families it currently f-strings (wet, mana_mark, bleed, …) with a parity test on a recipe corpus, or explicitly mark Python describe as diagnostic-only and delete the stale sentences (radius collection, `crystal` key). *Benefit:* fixes TX-27; EN coverage via Godot tests remains the authority. *Risk:* Python golden-string tests move; corpus parity may surface real Godot/Python text divergences that then need decisions. *Size:* M–L.

**R9 — Tutorial anchor repair.** Point `champion`/`next_wave_preview` anchors at the world front markers / wave plaque tooltip (the live surfaces per DECISIONS front-marker work) instead of invisible chips; add a config-driven test asserting every step target/anchor resolves to a non-empty rect in a tutorial scene. Also add `take_output`/`output_to_slot` to the post-graft allow lists (or a dedicated take-output step) and make camera text use the bound key labels (`Keybinds.label`). *Benefit:* fixes TX-24/TX-25/TX-26. *Risk:* anchor rects depend on live HUD state (directed mode); test needs a real tutorial frame. *Size:* S–M.

**R10 — Supporter explanation surface.** Wire `SupportData.describe` into the tower card / craft preview for supporter towers (branch kind, pct/add/mult, depth condition in words), add cone `half_deg`, graph `max_links`/decay, triangle `fallback_potency` to `_support_text` params, and correct the dwell template to potency fractions + `ramp_s`. *Benefit:* fixes TX-10/TX-21/TX-22; supporters become understandable. *Risk:* UI_RULES "title + decision" tension — this is explanatory text by necessity; keep it in the details panel/tooltip, not a subtitle, and record the exception. *Size:* M.

**R11 — Resolve the helper-text rule conflict.** Either amend UI_RULES:75 with named exceptions (tree explain lines, structure story, `tip_alt`) citing the user requests behind them, or remove TX-13/TX-14/TX-15 elements. *Benefit:* ends silent rule/code drift (S3–S5). *Risk:* design decision, not code. *Size:* S (docs) / M (code removal).

---

## 7. TEST GAPS

1. **No numeric binding test for dynamic descriptions beyond samples.** `tests/test_describe.gd:15-30` checks 11 hand-built ops for "no ?/{ + contains expected substring"; nothing compiles a Contagion transform or a merged-acid case and compares text numbers to the merged op params (TX-02/TX-04 would pass today's suite). `tests/test_locale.gd:42-46` checks resolution, not correctness of values.
2. **No EN/TR semantic number parity for hardcoded texts.** Placeholder equality (`tests/test_locale.gd:51`) cannot see TX-01 (placeholder-free strings) or TX-32. `tests/test_artifact_texts.gd:30,39-53` checks existence, placeholder-vs-param membership, and absence of braces — a short reading "× 1" for a ×1.5 effect passes.
3. **No v3-override text test.** `tests/test_artifact_texts.gd` reads classic catalog params (`:31-33`); nothing asserts `Artifacts.text()` under `RunV3.active` reflects `param_override` (TX-03) or UA05 scaling (TX-23).
4. **No champion-factor enemy-info case.** `tests/test_enemy_info.gd:17-26` recomputes expected HP with the same factor-free formula as the code — the test cannot catch TX-05.
5. **No tutorial anchor or abort-path test.** Nothing asserts coach anchors resolve non-empty for every step in `data/tutorial_v1.json` (TX-24), that the graft output is takeable during scripted play (TX-25), or that aborting an intro still advances `enemy_intro` (TX-06). Grep of `tests/test_intro_director.gd` for `cancel_all|tags|abort` finds no coverage (only `add_child` hits).
6. **No intro-lifecycle tests for tags/travel/children.** Tag clearing on `cancel_all`, boss-seen persistence in RunV3, and child-kind exclusion (TX-07/08/09) have no test (grep evidence as above).
7. **No glossary coverage test.** Nothing compares spec statuses (`data/rune_mechanics_v1.json:657-755`) against `keywords_v1.json` + `EXTRA_KEYWORDS` (TX-16), and nothing detects the `tier` overwrite (TX-17) or alias mislinks such as "shock" → Stun (`data/keywords_v1.json:263`; "shock wave" appears at `scripts/locale/en.json:457,872,902`).
8. **No locale-usage sweep.** Missing-key fallbacks render the raw key (`ui/i18n.gd:50`) and raw stat ids can leak from tree text (`scripts/meta/tree_text.gd:37-39,83`); there is no test that every statically referenced `T.t("…")` key exists in both locales, nor that every locale key is reachable (TX-18/TX-19 dead material accumulates silently under the symmetry test).
9. **Description audit is LLM-only and unfinished.** `tools/desc_audit.py:21-34` is a free-model clarity prompt; its report (`docs/research/desc_audit/report.json`) flags were verified/applied only partially — fire/ice samples I checked are fixed in current text (`scripts/locale/en.json:85,115`), but per `game/TODO.md:60-66` Wind/Hive/Mana remain unaudited, `text_overrides` application is partial (11/14 runes), golden regeneration and the `craft/add` test follow-up are open. There is no deterministic clarity/terminology test (undefined-term detection would have caught "income budget" and the 11 missing keywords).
10. **Python text parity untested for EN and mostly untested for TR content.** `rules/python/resolver.py:1160` loads TR only; Python tests assert compiler/sim parity, not describe-string equality with Godot (TX-27). A corpus test comparing Godot `describe()` vs Python `describe()` on shared recipes (normalizing the known intentional differences) does not exist.
11. **Supporter text untested end-to-end.** `SupportData.describe` has no UI caller and no text test (TX-21); dwell/coverage strings (`ui/merchant_skin.gd:140-170`) have no test binding template params to `support_coverage.gd` semantics (TX-10 would pass any current test).
12. **Blind `support_down` dead field untested.** The locale keyword promises the effect (TX-11) while a grep-level test (`support_down` must have a consumer) would have caught the storage-only field at `scripts/combat_statuses.gd:77`.

UNVERIFIED items: current pass/fail status of every cited test (none were run); exact `ui` key counts; reachability of TX-06's abort path in normal play (mitigations noted); TX-07 ghost-tag visibility after travel in a live GPU session; TX-09's RunV3 bestiary exclusion line range in `data/run_v3.json`; exhaustive `grants_effect` param emptiness (TX-29c); direct `T.t("…_desc_roads")` callers (TX-29b); `ui/dev_lab.gd:795-805` TR-literal lines (sub-audit citation, not re-opened).

REPORT COMPLETE
