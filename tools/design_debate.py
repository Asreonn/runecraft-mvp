#!/usr/bin/env python3
"""Free-model gameplay-design debate (user 30 Nov: "side sessions should question the game/play design, research,
loop among themselves and give me a report; Codex must not join this loop").

Several personas (each a free model, run with read-only access to a copy of the game in --repo so they can check
numbers in data/*.json and scripts/) answer the user's questions, then read each other and rebut/update, then a
moderator writes the report: per question the options, where they agree/disagree, a recommendation, and how to test it
with the game log (tools/run_log_report.py). Claude reviews the report before anything changes.

    python3 tools/design_debate.py --repo <isolated-readonly-copy> --out docs/research/design_debate_2026-11-30  # historical run 2026-11-30; work/fm_reports copy deleted after merge
"""
import argparse
import json
import subprocess
import time
from pathlib import Path

QUESTIONS = """KULLANICININ SORULARI (oyunun sahibi, 30 Kasım; kendi sözleriyle özetlendi):
S1. Duraklatma tuşu: tamamen kaldırılsın mı, yoksa sınırlı mı olsun (örneğin koşu başına toplam duraklatma süresi
    bütçesi), yoksa bugünkü gibi sınırsız mı kalsın? Taktik derinlik ve oyuncu rahatlığı açısından.
S2. Harita uzunluğu: haritalar daha mı kısa olsun? (Bugün harita = kamp sayısı × kamp başına 5 dalga; veri ve
    scripts/enemy_camps.gd'ye bakın.)
S3. Kule yerleşimi: düşmanların kulelerin menziline girmesi / kulelerin düşmanları yakalaması uzun sürüyor, oyuncu
    kuleleri satıp yeniden kurarak düşmanın peşinden gidiyor. Satış iadesini (bugün ödenenin %50'si) düşürmek mi doğru,
    yoksa başka bir çözüm mü (ör. menzil, yol tasarımı, taşıma ücreti)?
S4. Rün fiyatları: aynı rünü aldıkça fiyat artıyor (her alışta ×1,09, üst sınır ×2,5) ve her temizlenen dalgada artış
    yarıya iniyor. Fiyatın her tur (dalga) başında tamamen sıfırlanması ekonomi için iyi mi?
S5. Sürekli rün birleştirmek (iki aynı derece → bir üst derece, ücretli) sıkıcı mı? Dükkâna yüksek dereceli rün
    eklemek: ör. otomatik birleştirilmiş G2 rün satılsın, fiyatı normal yoldan harcanacak toplam mana kadar olsun.
S6. Bu sorulara bakarken gördüğünüz başka oynanış sorunu var mı? (En çok 3 tane, kanıtla.)"""

PERSONAS = {
    "td_oyuncusu": "Deneyimli bir kule savunma oyuncususun: türün klasik beklentilerini (yerleşim kararları, dalga ritmi, duraklatıp planlama, gerilim) iyi bilirsin. Oyuncu deneyimi ve akış açısından konuşursun.",
    "roguelike_tasarimci": "Roguelike/deckbuilder koşu tasarımcısısın: koşu içi ekonomi, anlamlı seçimler, risk/ödül, tekrar oynanabilirlik ve sıkıcı tekrarların (grind) temizlenmesi uzmanlığın.",
    "denge_analisti": "Ekonomi ve denge analistisin: data/rune_mechanics_v1.json, data/artifacts_v1.json, scripts/economy.gd gibi dosyalardaki gerçek sayılarla hesap yaparsın; her iddiayı sayıyla ve dosya:satır ile desteklersin.",
    "eleştirmen": "Şeytanın avukatısın: önerilen değişikliklerin yan etkilerini, istismar yollarını ve oyunun kimliğini (rün zanaatı, aşı ağacı) bozma risklerini ararsın. Gerekirse 'değiştirme' dersin.",
}
MODELS = {"td_oyuncusu": "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
          "roguelike_tasarimci": "openrouter/openrouter/free",
          "denge_analisti": "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
          "eleştirmen": "openrouter/openrouter/free",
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
