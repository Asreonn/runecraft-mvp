#!/usr/bin/env python3
"""Free-model SKILL TREE design debate (user 3 Dec 2026: "a coalition that discusses and decides how the skill tree should be made"; based on tools/design_debate.py, user 30 Nov: "side sessions should question the game/play design, research,
loop among themselves and give me a report; Codex must not join this loop").

Several personas (each a free model, run with read-only access to a copy of the game in --repo so they can check
numbers in data/*.json and scripts/) answer the user's questions, then read each other and rebut/update, then a
moderator writes the report: per question the options, where they agree/disagree, a recommendation, and how to test it
with the game log (tools/run_log_report.py). Claude reviews the report before anything changes.

    python3 tools/tree_debate.py --repo <isolated-readonly-copy> --out docs/research/tree_debate_2026-12-03
"""
import argparse
import json
import subprocess
import time
from pathlib import Path

QUESTIONS = """THE USER'S REQUEST (game owner, 3 Dec 2026, translated from Turkish):
"The skill tree should be more readable; meaningful skills like Path of Exile 2 rather than a random tree; nodes must
never overlap; texts/numbers did not fit." After Claude's attempts: "Still overlapping paths, no real branching, the
categories run into each other; like Path of Exile — majestic from afar, ordered by category up close." / "Does PoE2
look like this? It is very bad." / "It should look like a TREE and feel BRANCHED."
Context in this copy: docs/design/SKILL_TREE_V4.md (Claude's design + revision notes), docs/DECISIONS.md (ST3 trees,
2026-12-03 V5 entry), tools/meta/trees_v3.py (the node data: Specialization 84 stones in 10 categories, Grace 71 unlock
stones), ui/meta_trees_view.gd (the view), data/meta/spec_v3.json, grace_v3.json.
Q1. How does the Path of Exile 2 passive tree actually read (shape, start, branching, wheels/orbits, node sizes, labels,
    category identity, zoom)? Which of these must we copy and which must we NOT copy for a 155-stone tree?
Q2. The user wants it to look like a TREE that branches. Propose the overall structure: trunk/boughs/twigs vs PoE web vs a
    hybrid — be concrete (where the root sits, how categories split, how keystones sit, how the two trees — Spec up,
    Grace down — share one view).
Q3. Content: should the 10 thin category chains be restructured (merge duplicates, add small stones, wheels)? Which
    exact changes, using only existing stats? How to keep saves valid?
Q4. Readability rules: labels, sizes, colours, line styles, what is shown at far / mid / close zoom.
Q5. A concrete, testable checklist the implementer must pass (no overlaps, no crossings, ...)."""

PERSONAS = {
    "poe2_veteran": "You have played Path of Exile 1 and 2 for thousands of hours and know the passive tree by heart: its layout, start areas, notables/keystones, how players read and plan it.",
    "ui_ux_designer": "You are a senior game UI/UX designer: information hierarchy, readability at zoom levels, colour and type, never-overlapping layouts.",
    "roguelike_designer": "You are a roguelike/ARPG systems designer: meaningful choices, build identity, keystone trade-offs, grind vs progression.",
    "critic": "You are the devil's advocate: you find why each proposal will still look bad or confuse players, and you push for the simplest design that truly satisfies the user's words.",
}
MODELS = {"poe2_veteran": "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
          "ui_ux_designer": "opencode/deepseek-v4.1-flash-free",
          "roguelike_designer": "openrouter/openrouter/free",
          "critic": "opencode/big-pickle",
          "moderator": "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free"}
FALLBACK = ["openrouter/openrouter/free", "openrouter/baidu/ernie-5.5-flash-preview:free"]

GAME = """OYUN: RuneCraft — Godot ile yapılmış, voksel diyorama görünümlü bir kule savunma oyunu. Oyuncu kule gövdeleri
kurar, kulelere rün takar; rünler birleştirilerek derece atlar (G1–G5) ve başka rünler 'aşı' olarak bir rünün
yeteneklerine eklenir (iç içe aşı ağaçları). Haritalar kamplardan gelen dalgalardan oluşur; yapılar (sunak, mağara,
kervan, kabile, rün taşı), tüccarlar, eserler ve hesap yetenek ağaçları vardır. Bu klasördeki dosyaları OKUYABİLİRSİN
(docs/CODEMAP.md, docs/DECISIONS.md — en yeni kararlar sonda —, data/*.json, scripts/*.gd). Dosya değiştiremezsin."""


def ask(model, prompt, cwd, log, tries=3):
    models = [model] + [m for m in FALLBACK if m != model]
    for i in range(tries):
        m = models[min(i, len(models) - 1)]
        try:
            r = subprocess.run(["opencode", "run", "-m", m, prompt], cwd=cwd, capture_output=True, text=True, timeout=1800)
            text = r.stdout.strip()
        except subprocess.TimeoutExpired:
            text = ""
        with open(log, "a", encoding="utf-8") as f:
            f.write(f"\n===== {time.strftime('%H:%M:%S')} {m}\n{text[-20000:]}\n")
        # opencode prints a "> build · model" header line; keep what follows
        body = text.split("\n", 1)[1].strip() if text.startswith(">") and "\n" in text else text
        if len(body) > 400 and "Error:" not in body[:200]:
            return body, m
    return "(yanıt alınamadı)", None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    repo = Path(a.repo).resolve()
    log = out / "debate.log"
    r1 = {}
    for name, role in PERSONAS.items():
        p = f"{GAME}\n\nROLÜN: {role}\n\n{QUESTIONS}\n\nTUR 1: Her soruyu (S1–S6) ayrı başlıkla cevapla: önerin (tek cümle), gerekçen (oyundaki gerçek sayılara/dosyalara dayan, dosya:satır ver), riskler, ve bunu oyunda nasıl deneriz (ölçülecek şey). Türkçe, kısa ve net; duvar metin yok. Yalnız cevabı yaz."
        r1[name], m = ask(MODELS[name], p, repo, log)
        (out / f"r1_{name}.md").write_text(f"<!-- {m} -->\n{r1[name]}\n", encoding="utf-8")
        print(f"r1 {name} {m} {len(r1[name])}", flush=True)
    r2 = {}
    for name, role in PERSONAS.items():
        others = "\n\n".join(f"### {o}\n{t[:7000]}" for o, t in r1.items() if o != name)
        p = f"{GAME}\n\nROLÜN: {role}\n\n{QUESTIONS}\n\nTUR 1'DE SENİN CEVABIN:\n{r1[name][:7000]}\n\nDİĞER OTURUMLARIN CEVAPLARI:\n{others}\n\nTUR 2: Her soru için: kime katılıyorsun, neye itiraz ediyorsun (gerekçe + sayı), fikrini değiştirdiysen yeni önerin. Kanıtsız iddiaları işaretle. Türkçe, kısa. Yalnız cevabı yaz."
        r2[name], m = ask(MODELS[name], p, repo, log)
        (out / f"r2_{name}.md").write_text(f"<!-- {m} -->\n{r2[name]}\n", encoding="utf-8")
        print(f"r2 {name} {m} {len(r2[name])}", flush=True)
    allr = "\n\n".join(f"## {n} — tur 1\n{r1[n][:6000]}\n\n## {n} — tur 2\n{r2[n][:5000]}" for n in PERSONAS)
    p = f"{GAME}\n\n{QUESTIONS}\n\nAŞAĞIDA DÖRT OTURUMUN İKİ TURLUK TARTIŞMASI VAR:\n{allr}\n\nMODERATÖR OLARAK oyunun sahibine Türkçe bir rapor yaz. Her soru (S1–S6) için: seçenekler (tablo: seçenek · artı · eksi), oturumların uzlaştığı ve ayrıştığı yerler, ÖNERİ (tek cümle, net), oyunda nasıl test edilir (oyun günlüğünde bakılacak ölçü). En başa 6 satırlık kısa özet koy. Kanıtsız iddiaları ayıkla. Duvar metin yok. Yalnız raporu yaz."
    rep, m = ask(MODELS["moderator"], p, repo, log)
    (out / "REPORT.md").write_text(f"# Oynanış tasarımı tartışması (ücretsiz modeller, 30 Kas)\n\n<!-- moderatör: {m} -->\n\n{rep}\n", encoding="utf-8")
    print("report written", flush=True)


if __name__ == "__main__":
    main()
