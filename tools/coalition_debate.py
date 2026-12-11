#!/usr/bin/env python3
"""Gameplay-design COALITION debate: Codex (c1/c2) + free opencode models, each a different designer persona.

User 6 Dec 2026: "Gemini's comments were not good. You, Codex and the free AIs form a coalition and debate; research the
internet as gameplay designers: what is wrong / bad / boring in the current game, how to make it fun, coherent and
retaining — strategic but not hardcore, not mentally taxing."

Every participant runs with READ-ONLY access to an isolated copy of the game (own `git init` + opencode.json deny rules,
see memory 2026-12-01 escape incident) that contains BRIEF.md. Round 1: independent positions with web research.
Round 2: each reads all others and rebuts / adopts / revises. Round 3 (`--round 3 --draft FILE`): red-team Claude's
synthesis draft. Claude is the moderator and writes the final report; this tool only collects the rounds.

    python3 tools/coalition_debate.py --repo work/design_coalition/repo --out docs/research/design_coalition_2026-12-06 --round 1
"""
import argparse
import concurrent.futures as cf
import os
import re
import subprocess
import time
from pathlib import Path

HOME = Path.home()
PERSONAS = {
    "sistem_tasarimcisi": ("codex", "1", "gpt-6.2-sol",
        "Baş sistem tasarımcısısın: Slay the Spire, Monster Train, Balatro ve Hades'in koşu yapısı, seçim tasarımı ve "
        "güç eğrisi uzmanı. Kodu ve veriyi okuyup gerçek sayılarla konuşursun."),
    "oyuncu_arastirmaci": ("codex", "1", "gpt-6-luna",  # c2 quota out until 2 Jan 2027
        "Oyuncu araştırmacısısın: Steam yorumları, Reddit ve inceleme sitelerinden roguelite/TD oyuncularının neyi "
        "sevip neden bıraktığını toplarsın; oyuncunun ilk 2 saatini savunursun. Kaynak URL vermeden iddia kurmazsın."),
    "rahat_strateji": ("opencode", None, "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "Kafa yormayan strateji tasarımcısısın: Kingdom Rush, Bad North, Thronefall, Mini Metro, Dorfromantik ve Into "
        "the Breach'in okunurluğu; bilişsel yük, karar yoğunluğu, oturum süresi uzmanı."),
    "td_ekonomi_harita": ("opencode", None, "opencode/deepseek-v4.1-flash-free",
        "Tower defense ekonomi/harita/dalga tasarımcısısın: BTD6, Defense Grid, Rogue Tower, Kingdom Rush, Infinitode 2, "
        "Thronefall; harita geometrisi, düşman tanıtma ritmi, para akışı uzmanı."),
    "ilerleme_tasarimcisi": ("opencode", None, "opencode/mimo-v2.6-flash-free",
        "Meta ilerleme ve elde tutma (retention) tasarımcısısın: Vampire Survivors, The Tower, Rogue Legacy, Hades, "
        "Ball x Pit; 'bir koşu daha' hissi, kalıcı güç ve açılım temposu uzmanı."),
    "seytanin_avukati": ("opencode", None, "opencode/big-pickle",
        "Acımasız eleştirmensin (şeytanın avukatı): sıkıcı olanı, gereksiz karmaşayı ve kesilmesi gerekenleri bulursun; "
        "her öneriye 'bu da sıkıcı olur çünkü…' diye bakarsın; en basit çözümü savunursun. Kibar değil, dürüst ol."),
}
FALLBACK = ["opencode/hy4-flash-free", "openrouter/openrouter/free", "opencode/deepseek-v4.1-flash-free"]

# --topic map (user 6 Dec, second debate): free models only; the opencode free quota of deepseek/mimo/big-pickle/hy4
# was used up that day, these answered a probe.
MAP_PERSONAS = {
    "harita_td": ("opencode", None, "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free",
        "Tower defense harita tasarımcısısın: Kingdom Rush, BTD6, Defense Grid, Rogue Tower, Infinitode 2, Bad North; "
        "yol geometrisi, viraj, inşa hücresi, kavşak ve kule yerleşim stratejisi uzmanı."),
    "kosu_yapisi": ("opencode", None, "opencode/seaglass-alpha-free",
        "Roguelite koşu yapısı tasarımcısısın: Slay the Spire düğüm haritası, Monster Train, Hades, Path of Exile 2 "
        "harita taşları/atlas; koşu iskeleti, dallanma, zorluk-ödül seçimi uzmanı."),
    "rahat_strateji": ("opencode", None, "openrouter/baidu/ernie-5.5-flash-preview:free",
        "Kafa yormayan strateji tasarımcısısın: Kingdom Rush, Thronefall, Bad North, Into the Breach; okunurluk, "
        "bilişsel yük, karar yoğunluğu ve oturum süresi uzmanı."),
    "oyuncu_gozu": ("opencode", None, "openrouter/particle-ai/particle-1:free",
        "Oyuncu araştırmacısısın: TD/roguelite oyuncularının Steam ve Reddit yorumlarından neyi sevip neden bıraktığını "
        "bulursun; kaynak URL vermeden iddia kurmazsın; ilk iki saati savunursun."),
    "seytanin_avukati": ("opencode", None, "opencode/flint-40b-free",
        "Acımasız eleştirmensin (şeytanın avukatı): her öneriye 'bu da sıkıcı olur çünkü…' diye bakarsın; gereksiz "
        "karmaşayı ve kesilmesi gerekeni bulursun; en basit çözümü savunursun. Kibar değil, dürüst ol."),
}
MAP_FALLBACK = ["openrouter/recursive/flint-v1.1:free", "openrouter/nvidia/nemotron-3.5-lightning:free",
                "openrouter/openrouter/free"]

MAP_QUESTIONS = """SORULAR (her birine ayrı başlıkla cevap ver):
H1. HARİTA BİRİMİ VE GEOMETRİ — Küçük bir harita kaç kamp/giriş içersin? Tek yol mu, kamplardan gelen 2–3 kol mu? Kollar
    nerede birleşmeli (kaleden uzak mı, kale dibinde mi) ve birleşme noktası "her şeyi oraya yığ" sorununu nasıl
    doğurur/önler? Kule PAHALI iken (az ama verimli psikolojisi) konumlandırma stratejisi nasıl doğar? En az 2 harita
    şablonunu ASCII ile çiz (karo ölçeği, yol, inşa alanı, kamp/giriş, kale).
H2. KAMP VE DALGA — Kamplar aynı anda mı saldırsın, sırayla mı? Harita kaç dalga, bitiş koşulu ne (tüm kampları yen /
    N dalga)? Şampiyon ne zaman? Hesap düzeyinde düşman tanıtımı (ilk çıkışta tek bir tane) bu yapıya nasıl oturur?
H3. KOŞU İSKELETİ — Kullanıcının "5–6 küçük harita" fikri: StS düğüm haritası mı (savaş / elit / tüccar / yapı /
    dinlenme / boss), düz sıra mı? Dallanma nasıl? PoE tarzı Mühür (kademe + değiştirici + ödül çarpanı) nereye girer?
    Koşu süresi hedefi ve harita başına dakika.
H4. YATIRIM TAŞINMASI — Harita değişince kuleler, aşılı rünler, gövdeler ne olur? StS'de deste taşınır. Seçenekleri
    karşılaştır: (a) her şey taşınır, kuleler yeni haritada yeniden yerleştirilir; (b) kuleler sökülür, rün/gövde
    envantere/cephaneliğe döner; (c) hiçbir şey taşınmaz; (d) tek harita genişler (yeni kamp/kol açılır). Kullanıcının
    "az ama verimli kule" psikolojisiyle ilişkisini ve harita başına yeniden kurma sıkıcılığını tart.
H5. SİS, KEŞİF, YAPILAR, TÜCCARLAR — Küçük haritada mı kalsınlar, haritalar arası düğümlere mi taşınsınlar?
H6. RİSK VE ÖLÇÜM — Gri kutu denemesi nasıl yapılır, hangi metrikler (boşta kule oranı, en çok vuran kulenin payı,
    ölüm noktası, "ikinci kuleyi kaldır" testi)? "Kesinlikle YAPMAYIN" listesi (3 madde).
H7. SONUÇ — Önerdiğin tek yapı: bir paragraf + bir şema."""


def use_topic(topic):
    global PERSONAS, FALLBACK, QUESTIONS
    if topic == "map":
        PERSONAS, FALLBACK, QUESTIONS = MAP_PERSONAS, MAP_FALLBACK, MAP_QUESTIONS

QUESTIONS = """SORULAR (her birine ayrı başlıkla cevap ver):
S1. TEŞHİS — Oyunda ne yanlış, ne kötü, hangi mevcut kararlar SIKICI? En önemli 6 sorunu önem sırasıyla yaz. Her biri
    için kanıt (dosya:satır, sayı veya kullanıcı sözü) ve "oyuncu bunu nasıl yaşar" (bir cümle).
S2. HEDEF KİMLİK — "Strateji yaptıran ama hardcore olmayan, kafa yormayan, oyuncuyu tutan" oyun tam olarak ne demek?
    Hangi 2–3 oyunun neyini örnek alalım (somut mekanik), hangisini almayalım? Oyuncu her dakika neyi düşünmeli?
    Bir koşu kaç dakika, bir dalga arası kaç karar? Kullanıcının "yeni hesap 1. biyomda kaybetmeli" eski kararıyla
    "hardcore olmasın" isteği arasındaki çelişkiye net bir tavır al.
S3. "TEK CANAVAR KULE" DÖNGÜSÜ — kullanıcının şikâyeti (canavar kule + 2 destek, sonra AFK, yetmeyince bir tane daha).
    Kök neden ne (sayılarla)? Model A'yı (savaşta müdahale yok) bozmadan, dalga ARASI kararları ilginç yapan 2–3 somut
    mekanik öner. Gemini'nin "kule susturan düşman / soğuma / kuleler arası kombo" fikirlerini değerlendir.
S4. HARİTA VE KOŞU YAPISI — 4 yol gidiyor; yerine ne? Tek büyük harita mı, harita harita mı, gece-gündüz/üs-sefer
    ayrımı mı? Yeni düşman türleri hangi ritimde tanıtılmalı? Rün aşılarını biriktirmeye zaman nasıl kalır?
S5. EKONOMİ VE İLERLEME — İlk biyomda "ancak 3 kule" sorunu; geç oyunda biriken 300–800 mana; koşu içi güç; kalıcı
    güç (Lütuf/Uzmanlık ağaçları kalsın mı, değişsin mi, kalksın mı?). Somut sayı öner.
S6. KARMAŞIKLIK BÜTÇESİ — Kafa yormaması için neyi KESELİM, gizleyelim, birleştirelim? (14 rün ailesi, 14+14 gövde,
    68 eser, lanetler, sis/keşif, 3 ağaç, yapı çeşitleri, sınırsız aşı derinliği…) Cesur ol; isim ver.
S7. PLAN — Öncelik sırasıyla en fazla 6 değişiklik: ne, neden, nasıl ölçülür (oyun günlüğü / bot / oyuncu testi),
    risk. Ayrıca "kesinlikle YAPMAYIN" listesi (3 madde)."""

RULES = """KURALLAR: Türkçe yaz. Genel TD tavsiyesi verme; her öneri bu oyuna özgü olsun (gerçek sistem/dosya/sayı adı geç).
İnternette araştır (web arama aracın varsa kullan) ve dış iddialarına kaynak URL ver; kaynaksız dış iddia yazma.
Bu klasördeki dosyaları okuyabilirsin (BRIEF.md, docs/, data/, scripts/, playlogs/); dosya DEĞİŞTİREMEZSİN.
Duvar metin yok: madde işaretli, net, gerekirse tablo. Yalnız cevabını yaz."""


def clean(text: str) -> str:
    text = re.sub(r"\x1b\[[0-9;]*m", "", text)
    lines = text.splitlines()
    # opencode prints "> build · model" before each assistant step and tool lines ("◈ …", "→ Read …"); keep prose
    keep = [l for l in lines if not re.match(r"^\s*(> build ·|◈|→ |← |⚙|✱|\$ )", l)]
    return "\n".join(keep).strip()


def run_codex(account, model, prompt, cwd, outfile, log):
    env = dict(os.environ, CODEX_HOME=str(HOME / f".codex-account{account}"))
    cmd = ["codex", "--search", "exec", "-m", model, "-c", "model_reasoning_effort=high", "-s", "read-only",
           "--skip-git-repo-check", "--color", "never", "-C", str(cwd), "-o", str(outfile), "-"]
    try:
        r = subprocess.run(cmd, input=prompt, cwd=cwd, env=env, capture_output=True, text=True, timeout=2700)
        tail = (r.stdout + r.stderr)[-4000:]
    except subprocess.TimeoutExpired:
        tail = "TIMEOUT"
    with open(log, "a", encoding="utf-8") as f:
        f.write(f"\n===== {time.strftime('%H:%M:%S')} codex c{account} {model}\n{tail}\n")
    return outfile.read_text(encoding="utf-8").strip() if outfile.exists() else ""


def run_opencode(model, prompt, cwd, log):
    env = dict(os.environ, OPENCODE_ENABLE_EXA="1")
    for m in [model] + [x for x in FALLBACK if x != model]:
        try:
            r = subprocess.run(["opencode", "run", "-m", m, prompt], cwd=cwd, env=env, capture_output=True, text=True,
                               timeout=1800)
            raw = r.stdout
        except subprocess.TimeoutExpired:
            raw = ""
        body = clean(raw)
        with open(log, "a", encoding="utf-8") as f:
            f.write(f"\n===== {time.strftime('%H:%M:%S')} {m}\n{raw[-30000:]}\n")
        if len(body) > 800 and "Error:" not in body[:200]:
            return body, m
    return "", None


def ask(name, prompt, cwd, out, rnd, log):
    kind, account, model, _ = PERSONAS[name]
    dest = out / f"r{rnd}_{name}.md"
    if kind == "codex":
        text, used = run_codex(account, model, prompt, cwd, out / f".r{rnd}_{name}.last", log), f"codex c{account} {model}"
    else:
        text, used = run_opencode(model, prompt, cwd, log)
    if not text:
        text = "(yanıt alınamadı)"
    dest.write_text(f"<!-- {name} · {used} -->\n{text}\n", encoding="utf-8")
    return name, used, len(text)


def read_round(out, rnd, cap):
    res = {}
    for name in list(PERSONAS) + ["claude"]:  # r1_claude.md = the moderator's own position (written by hand)
        p = out / f"r{rnd}_{name}.md"
        if p.exists():
            res[name] = p.read_text(encoding="utf-8")[:cap]
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--round", type=int, required=True)
    ap.add_argument("--draft", help="round 3: Claude's synthesis draft to red-team")
    ap.add_argument("--only", help="comma list of personas")
    ap.add_argument("--topic", default="general", choices=["general", "map"],
                    help="map: free-model map/run-structure debate, brief MAP_BRIEF.md")
    a = ap.parse_args()
    use_topic(a.topic)
    out = Path(a.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    repo = Path(a.repo).resolve()
    brief = (repo / ("MAP_BRIEF.md" if a.topic == "map" else "BRIEF.md")).read_text(encoding="utf-8")
    log = out / "debate.log"
    names = a.only.split(",") if a.only else list(PERSONAS)
    prompts = {}
    for name in names:
        role = PERSONAS[name][3]
        head = f"ROLÜN: {role}\n\nSen bir oynanış tasarımı koalisyonunun üyesisin (Claude moderatör; Codex ve başka modeller de var).\n\n{brief}\n\n"
        if a.round == 1:
            prompts[name] = head + QUESTIONS + "\n\nTUR 1: Bağımsız pozisyonunu yaz. " + RULES
        elif a.round == 2:
            mine = read_round(out, 1, 9000).get(name, "")
            others = "\n\n".join(f"### {o}\n{t}" for o, t in read_round(out, 1, 7000).items() if o != name)
            prompts[name] = (head + QUESTIONS + f"\n\nTUR 1'DE SENİN CEVABIN:\n{mine}\n\nDİĞER ÜYELERİN TUR 1 CEVAPLARI:\n{others}\n\n"
                "TUR 2 (çapraz sorgu): (a) Diğerlerinin en zayıf 3 fikrine itiraz et — kim, ne, neden yanlış/sıkıcı (sayı ya "
                "da kaynakla). (b) Başkasından benimsediğin en iyi 3 fikir — kimden, neden. (c) Kanıtsız ya da oyunla "
                "uyuşmayan iddiaları işaretle (dosyadan doğrula). (d) Revize edilmiş 6 maddelik öncelik planın. " + RULES)
        else:
            draft = Path(a.draft).read_text(encoding="utf-8")
            prompts[name] = (head + f"MODERATÖR (Claude) TARTIŞMANIN SENTEZ TASLAĞINI YAZDI:\n{draft}\n\n"
                "TUR 3 (kırmızı takım): Bu taslağa saldır. (a) Oyuncuyu sıkacak ya da kaçıracak en zayıf 3 nokta. "
                "(b) Taslağın kaçırdığı en önemli şey. (c) Uygulama sırasına itirazın. (d) Taslakta kesinlikle kalması "
                "gereken 3 şey. (e) Bir oyuncunun bu tasarımla ilk 30 dakikasını adım adım anlat (ne görür, ne karar verir, "
                "nerede sıkılır). " + RULES)
    with cf.ThreadPoolExecutor(max_workers=len(prompts)) as ex:
        futs = [ex.submit(ask, n, p, repo, out, a.round, log) for n, p in prompts.items()]
        for f in cf.as_completed(futs):
            n, used, size = f.result()
            print(f"r{a.round} {n} {used} {size}", flush=True)


if __name__ == "__main__":
    main()
