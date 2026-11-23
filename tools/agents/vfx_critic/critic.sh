#!/usr/bin/env bash
# VFX critic round (user 2026-11-22: "opencode GLM 5.3 reviews Claude's VFX; Claude fixes until professional").
#   tools/agents/vfx_critic/critic.sh ROUND SHOTS_ROOT
# Builds contact sheets, asks GLM 5.3 (opencode-go → opencode zen → openrouter); when every GLM route is blocked by
# quota/credits it tries the free vision models (MiMo v2.6 Flash, Nemotron 3.5 Super VL), then Codex c1 (gpt-6.1-sol, image input; c2 is reserved for the Wind rune).
# Writes work/vfx_critic/r<ROUND>/CRITIQUE.md (first line "VERDICT: PROFESSIONAL" or "VERDICT: CHANGES") + critic.txt.
set -u
cd "$(dirname "$0")/../../.."; ROOT=$PWD
r=$1; shots=$2; D=$ROOT/work/vfx_critic/r$r; mkdir -p "$D"
python3 -I tools/agents/vfx_critic/make_sheets.py "$shots" "$D/sheets" > "$D/sheets.log"
# No previous critique in the prompt: free models parrot it (r5-r7). Claude's short note of what changed, if any.
prev=""; [ -f "$D/CHANGES.md" ] && prev="What changed since the last round (verify in the images, do not assume): $(cat "$D/CHANGES.md")"
read -r -d '' PROMPT <<P
You are a senior real-time VFX art director (stylized action games: Genshin Impact, Honkai Star Rail, Zelda BotW).
Review the attached contact sheets of in-game VFX from "RuneCraft", a voxel tower-defense game seen from a FIXED 45-degree
isometric camera. Each tile is labelled <group>_<effect>_<time>. Target style (decided): Genshin-like stylized VFX —
hard-edged toon masks, flat two-tone element colours, shapes that erode instead of fading, strong element identity
(fire, ice, electric, poison, water, physical, light, blood, arcane, impact/meteor (magenta by design), lava),
anime impact stars, readable silhouettes, no white wash-out. Constraints you must respect: single-target hit effects are
deliberately capped to the struck enemy's size (do not ask to enlarge them beyond the enemy); area/burst effects may be
large; effects must stay readable with many enemies; performance matters (no full-screen effects). On death the game
removes the enemy body (death captures hide it). Element colours are FIXED by rune identity (keep them, judge
saturation/contrast only): fire orange, ice cyan/blue, electric violet, poison green, water blue, physical stone beige,
light gold, blood crimson, arcane teal, impact/meteor magenta, lava orange-red. Statuses no longer tint the model (except frozen).
$prev
Write in English, concise. FIRST line exactly "VERDICT: PROFESSIONAL" (only if every category scores >= 9 and nothing
important is left) or "VERDICT: CHANGES". Then: a score 1-10 per category (areas, bursts/hits, deaths/status onsets,
projectiles/links/tower/summon), then a numbered list of the most important concrete fixes (max 12), each naming the
tile label(s), what is wrong, and what to change (shape, colour, size, timing, layering, opacity).
P
imgs=("$D"/sheets/*.jpg)
ok=0
for m in ${CRITIC_MODELS:-opencode-go/glm-5.3 opencode/glm-5.3 openrouter/z-ai/glm-5.3 opencode/mimo-v2.6-flash-free opencode/nemotron-3.5-super-vl-free}; do
  fargs=(); for i in "${imgs[@]}"; do fargs+=(-f "$i"); done
  # tool-less "critic" agent (work/vfx_critic/opencode.json): no memory / file tools, judges only the attached images
  (cd "$D" && timeout 900 opencode run --agent critic -m "$m" "${fargs[@]}" -- "$PROMPT" </dev/null > "$D/critic_raw.txt" 2>&1)
  if grep -q "VERDICT:" "$D/critic_raw.txt" && ! grep -qiE "usage limit|insufficient balance|requires more credits|free usage limit" "$D/critic_raw.txt"; then
    echo "$m" > "$D/critic.txt"; ok=1; break
  fi
  echo "$m blocked: $(grep -iE 'error' "$D/critic_raw.txt" | head -1)" >> "$D/routes.log"
done
if [ $ok = 0 ]; then
  iargs=(); for i in "${imgs[@]}"; do iargs+=(-i "$i"); done
  for acc in 1 2; do         # c1 first; c2 when c1 hit its usage limit (22 Nov)
    CODEX_HOME=$HOME/.codex-account$acc timeout 1200 codex --no-daemon exec -C "$D" -m gpt-6.1-sol -s read-only --skip-git-repo-check \
      -c approval_policy=never -c 'mcp_servers={}' "${iargs[@]}" -- "$PROMPT" </dev/null > "$D/critic_raw.txt" 2>&1
    echo "codex$acc:gpt-6.1-sol (GLM routes blocked, see routes.log)" > "$D/critic.txt"
    grep -q '^VERDICT:' <(grep -v 'exactly "VERDICT' "$D/critic_raw.txt" | tail -60) && break
    echo "codex$acc blocked: $(grep -iE 'usage limit|error' "$D/critic_raw.txt" | head -1)" >> "$D/routes.log"
  done
fi
# keep the reply from the VERDICT line on
# keep the reply from the LAST line that starts with "VERDICT:" (the echoed prompt mentions the word too)
last=$(grep -n '^VERDICT:' "$D/critic_raw.txt" | tail -1 | cut -d: -f1)
tail -n +"${last:-1}" "$D/critic_raw.txt" | sed 's/\x1b\[[0-9;]*m//g' > "$D/CRITIQUE.md"
head -1 "$D/CRITIQUE.md"; cat "$D/critic.txt"
