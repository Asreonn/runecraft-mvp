# Loot feel v1 — packs, boss rewards, payouts (Claude design, 2026-12-03)

User (3 Dec): "pack opening, the post-boss reward and so on — increase the looting effects and the reward feeling for the
player, make it release dopamine."

What already works (kept): the pack ritual shakes a chest (more beats for a better best card), bursts, deals face-down
cards with a rarity-coloured tell, flips them in ascending rarity, legendary gets a beam + breathing halo; the warlord relic
screen flips cards; rewards fly into their HUD slot (`ui/reward_fly.gd`). The weak points: the player watches instead of
acting, every flip lands with almost the same weight, nothing happens in the world when a boss drops loot, and currency
jumps instead of paying out.

## Rules (binding)
1. **The player opens the good stuff.** Common/uncommon cards turn by themselves right after the deal. Rare and better stay
   face down with their rarity tell breathing until the player clicks them (or presses Space/Enter = open all). If the
   player does nothing for 3.2 s they turn by themselves, ascending, so the pace never stalls. Tests/skip still finish
   everything at once.
2. **Anticipation scales with rarity.** Clicking a face-down rare+ card first CHARGES it: the card trembles in place with a
   rising amplitude and its tell brightens to full — rare 0.22 s, epic 0.40 s, legendary 0.65 s (plus the anticipation cue
   from epic up). Then the flip.
3. **Payoff scales with rarity.** Rare: landing light + spark burst. Epic: + stronger sparks + panel shake. Legendary: + a
   soft full-screen colour wash in the rarity colour, the light column, the most sparks, then a breathing halo that stays.
   Sparks are additive `vfx8_spark` dots flying out with a little gravity (no rays — user 27 Nov).
4. ~~**The best card is pre-selected** when the pack keeps one card and every card is face up (the player still confirms — never auto-take).~~
   **No pre-selection (user, 9 Dec P4):** cards arrive closed; click selects, Tut confirms. Supersedes the Dec 3 pre-select rule. (Note: `DECISIONS.md` loot section still states pre-selection — flagged under LD-39 for the DECISIONS owner.)
5. **Boss / warlord death drops loot in the world** before the reward screen: a light pillar in the colour of the best
   reward, a ring shockwave and a fountain of small rarity-coloured shards that arc up and fall back sparkling (display
   only; it does not delay the controller). The relic screen uses the same charge-and-flip rules as packs.
6. **Payouts count up.** Mana/stone totals roll up to the new value over ~0.6 s with a pulse on each step instead of
   jumping.
7. Reduced motion skips charges, sparks, wash and count-ups (instant results), as today.
8. All art from existing factory/Penpot textures; 1:1 UI rule unchanged (no scale tweens on UI art; light layers may be
   sized freely as today).

## Status
- [x] 1–4 packs (`ui/pack_stage.gd`, `ui/ui_fx.gd` sparks/wash).
- [x] 5 world loot burst (`scripts/vfx/loot_burst.gd`, hooked in `game.on_enemy_killed`) + relic screen charge (`ui/relic_reward.gd`).
- [x] 6 count-up (`ui/hud.gd` `_update_live`: payouts lerp at 4.5/s instead of 8; the existing per-step pulse in `hud_status.update_counters`).
