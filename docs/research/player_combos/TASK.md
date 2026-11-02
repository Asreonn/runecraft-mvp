# Task: play RuneCraft's rune system like a player and report each combo

You are a curious, creative PLAYER of RuneCraft (3D voxel tower defense). You own every rune (13 kinds, grades G1-G5)
and can graft runes into each other's abilities without limit. Your goal: think up as many DIFFERENT combos as you can
— a single strong rune, a shallow graft, a deep nested chain, summon donors, two or three towers that support each
other — the way a player would ("what if I put X into Y's freeze?"), try each in the game, and write down what
happened. This is NOT a balance study of one combo; breadth and variety matter. Keep the whole session reasonably short
(about 40-50 combos, small runs).

## What a player knows
- `repo/docs/sandbox/catalog.json`: runes, grades, abilities, the ability ids and when they unlock.
- In-game rune text: `godot --headless --path repo --script res://tools/sandbox.gd -- --describe "<recipe>"` prints
  what a recipe does (the same text the game shows). Use it before trying a combo, like reading the tooltip.
- `repo/design/RUNE_MECHANICS.md` (Turkish) only if you need the rules.

## How you play
- `repo/tools/sandbox.sh EXP.json OUT.json` runs the real game headless. Read `repo/docs/SANDBOX.md`.
- Use the game's REAL waves (enemy packs are new: same enemies per wave, but they arrive in packs of one kind):
  `"enemies": {"mode": "waves", "from": N, "break": 3}` with `duration` 120-180, `warmup` 5, `speed` 3, world
  `classic`. Try combos at an early stage (from 3), a mid stage (from 8) and late (from 13) where it makes sense.
- Judge performance against a simple baseline with the SAME number of towers and the same top grade (e.g. the base rune
  alone, or plain runes in each tower). Report kills, leaks, real DPS (and the event counters that prove the combo's
  mechanism happened: freeze, kill_frozen, shard, prop.*.hit, status.*, push, mini_summons, ...).
- No `spec` overrides and no code changes: you are a player, the game is what it is. One exception: if a combo fails
  because a mechanic is missing, you may describe what would fix it (do not implement it).

## Also asked by the player (important)
- **Interesting mechanic stacks.** Look for combos where mechanics pile up on each other in interesting ways
  (statuses feeding other statuses, thresholds triggering spreads, summons carrying effects, fields + pushes, ...).
- **Power fantasy at the end of the game.** Towards the late game (waves 15-25+, use `"from": 15` / `20` / `25`) can a
  player build something that feels overwhelmingly strong: a screen-clearing, satisfying setup? Find the strongest
  ones you can, describe the feeling, say what would make it more spectacular, and what it costs.
- **Cost vs power.** Every combo has a price. `--describe` prints `COST <mana> ...`; every sandbox report lists per
  tower `cost_mana` (rune purchases + combines + graft fees) and `tower_stones` (towers get pricier one by one). For
  what a player can afford by a wave, run the economy probe once:
  `godot --headless --fixed-fps 60 --path repo -- --econ none --seed 3 --waves 15` (mana earned per wave without a
  Mana rune; stones come from kills, see `repo/data/rune_mechanics_v1.json` "economy"). For every combo report the
  cost and power per cost (kills, leaks prevented, real DPS per 100 mana and per stone, vs. the baseline), and judge:
  is it fairly priced, overpriced (weak for its cost) or a bargain (too strong for its cost)? Is the deep-graft fee
  curve (`20 × 1.3^(nodes−2)` mana per graft) fair for deep combos?

## Rules
- Work only inside `docs/research/player_combos/`. Never touch `production/tileset/`. No commits.
- Keep every experiment and output in `runs/` (e.g. `runs/p07_poison_meteor.json` + `.out.json`).

## Deliverable: `PLAYER_REPORT.md` (Turkish, written like a player's notebook, but with numbers)
1. Kısa özet: en eğlenceli / en güçlü / en hayal kırıklığı yaratan 5'er kombo, tek cümle gerekçeyle.
2. Kombo tablosu (hepsi): `#` | Fikir (oyuncu dilinde) | Tarif(ler) / kuleler | Aşama | Çalıştı mı? (evet / kısmen /
   hayır) | Kanıt (hangi sayaç) | Performans (taban çizgisine göre: öldürme, kaçan, DPS ±%) | Maliyet (mana / taş) | Güç/maliyet yargısı (adil / pahalı / ucuz) | Eksik mekanik / ne
   gerekir | Oyuncu hissi (tetik anı anlaşılır mı, görünür mü, değer mi) | Deney dosyası.
3. Oyuncu olarak anlamadığım / şaşırdığım şeyler (tooltip ne dedi, oyunda ne oldu).
4. Tekrar eden eksik mekanikler (birden fazla kombonun takıldığı), hangi kombolarda.
5. İlginç mekanik birikimleri: hangi etkiler birbirini besledi, hangileri boşa düştü.
6. Oyun sonu güç fantezisi (dalga 15–25+): en güçlü kurulumlar, nasıl hissettirdi, maliyeti, oyuncunun o noktada bunu
   karşılayıp karşılayamayacağı, daha gösterişli/tatmin edici olması için ne gerekir.
7. Maliyet dengesi: güç/maliyet tablosu ve öneriler (hangi tarifler fazla ucuz/pahalı, aşı ücreti eğrisi).
8. Yeni paketli dalgalar hakkında izlenim: hangi kombolar paketlerden fayda gördü, hangileri görmedi.
End with a short final message (top findings).
