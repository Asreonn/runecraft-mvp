<!-- rahat_strateji · openrouter/baidu/ernie-5.5-flash-preview:free -->
I'll ground my position in the actual files first, then research external references. Let me explore the project.
BRIEF.md is missing. Let me find it and read the key data/docs files.
Let me read the core data and design files, and locate BRIEF.md.
Let me read the core design contracts, progression balance, and the run-transition code.
Let me check the run-transition code, world data, and prior research.
Let me read my role's prior positions, the first brief, the survey, and the run-transition code.
Let me read the run-transition code, the synthesis draft, the survey, and my round-2 position for continuity.
Let me read the survey (for citable sources) and my round-2 position, plus structures data for H5.
I have deep context now. Let me research external references to ground my claims with citable URLs.
Search returned empty. Let me retry with simpler queries.
Web search is unavailable. Let me verify a few canonical source URLs directly so any external claim I make is grounded.
The Slay the Spire Steam page confirms the branching "risky or safe path" map. Let me verify two more canonical sources (Into the Breach postmortem, Path of Exile maps) so my external claims are grounded.
# RuneCraft — Harita & Koşu Yapısı, 2. Tartışma · Tur 1 Bağımsız Pozisyon
**(Kafa Yormayan Strateji Tasarımcısı — okunurluk, bilişsel yük, karar yoğunluğu, oturum süresi)**

> Çerçeve: Her öneri bu dosyadaki gerçek sisteme/sayıya bağlıdır. Dış iddialar kaynaklıdır; oyun-içi olgular `dosya:satır` ile verilmiştir.

---

## H1. Harita birimi ve geometri

**Ölçek kararı: 1 harita = 1 cephe, 2–3 kamp, 6–8 dalga.** Bugünkü 8/9/10 kamp–15/15/16 dalga (`data/camps_v2.json` `director`) tek haritada "4 ayrı oyun" hissini üretiyor; bunu üçe/ikiye indirip dalgayı kamp sayısının *çıktısı* yapıyorum.

**Varsayılan şablon = tek kıvrımlı yol (Şablon B).** "İki giriş" varsayılan değil, **Mühür değiştiricisi** (Claude'un önceki önerisiyle uyumlu): oyuncu isterse haritayı "Çift Giriş" ile mühürler, ikinci kol açılır, ödül çarpanı artar.

**Kollar nerede birleşir: haritanın ORTASINDA, kale dibinde DEĞİL.**
- Kale dibi birleşme = tek killbox → ölçülen sorun aynen sürer: düşmanlar yolun **%14–45'inde** ölüyor, kale yarısı boş; kale çevresi `compound_radius = 5` zaten inşa dışı.
- Orta boğaz (T) ile final kolu **≥5 karo** tutulur (kule menzili 4). Böylece boğazdaki kule hem boğazı hem kale yaklaşımını birden göremez → kale dibi killbox doğmaz.
- "Her şeyi boğaza yığ" sorunu: boğaz **evrensel** değil, **bitirici** konum olsun. Önündeki iki kol ayrı profiller taşır (biri ıslatır, diğeri zırh kırar); boğaza gelen düşman **yumuşatılmış** gelir. Boğaz tek başına iki kolu da çözemez çünkü kollar farklı menzil/yön ister.

**Pahalı kulede (az ama verimli) konum stratejisi kule sayısından değil, 3 mekanikten doğar:**
| Mekanik | Nasıl konum doğurur | Gerçek sistem |
|---|---|---|
| **Sıra (önce ıslat → sonra çarp)** | Su/oiler kolu + elektrik boğazı = zorunlu ikili; tek kule hem ıslatıp hem çarpamaz | `wet_conducts` (`rune_mechanics_v1.json`), `support_*` aurası |
| **U dönemeç (tek kule 2 kesit)** | İç cep hücresi iki kolu birden görür → "premium hücre" kol-spesifik, evrensel değil | Ölçüm: tohum 2'de tek yol **17 karo** kapsaması (`ROADS_V1_REPORT.md`) |
| **Destek kümesi** | Boğaza 1 destek (11/14 destek `capacity: 0` alan aurası) → 2–3 saldırganı besler | `supporter_bodies_v1.json` |

**Şablon A — Çift Giriş (Mühür), orta boğaz, 6 karo final** *(1 karakter = 1 karo = 2 unit; `#` inşa, `·` yol, `T` boğaz, `C` kale, `1/2` kamp)*
```
# # 1 · · · # # # # # · · 2 #
# # # · # # # # # # # · # # #
# # # · # # # # # # # · # # #
# # # · · · · · T · · · · # #
# # # # # # # # · # # # # # #
# # # # # # # # · # # # # # #
# # # # # # # # · # # # # # #
# # # # # # # # · # # # # # #
# # # # # # # # · # # # # # #
# # # # # # # C C C # # # # #
# # # # # # # # # # # # # # #
```

**Şablon B — Tek kıvrım / U dönemeç (varsayılan), 2 kamp** *(★ = U içi premium hücre, iki kesiti birden görür)*
```
1 · · · · · · · · · · · · · 3
# # # # # # # # # # # # # # ·
# # # # ★ # # # # # # # # # ·
· · · · · · · · · · · · · · ·   ← geri dönüş kolu
# # # # # # # # # # # # # # #
# # # # # # # # # # # # # # #
· · · · · · · · · · · · · · ·
# # # # # # # # # # # # # # #
# # # # # # # # C C C # # # #
```

---

## H2. Kamp ve dalga

- **Sırayla, eşzamanlı DEĞİL.** Eşzamanlı çok cephe = aynı anda 4 oyun (kullanıcı şikâyeti). Varsayılan **dalga başına 1 aktif cephe**.
- **Tek istisna:** aynı koldaki iki kampın birlikte saldırması (`coordinated_same_road_chance 0.15`, `camps_v2.json`) — ama bu da **tek cephe** sayılır (tek yön, tek rozet). Çift giriş (Şablon A) ancak Mühür ile açılır.
- **Dalga sayısı = kamp sayısının çıktısı.** 2–3 kamp × 2–3 saldırı = **6–8 dalga**. Sabit 15/16 kaldırılır (D19 zaten "experimental").
- **Bitiş koşulu:** mevcut kural korunur — "tüm kamplar `destroyed` ya da `routed` olunca harita biter" (`CAMP_AND_WAVE_DIRECTOR.md` §3.9). Boş "bedava ödül" dalgası olmaz.
- **Şampiyon:** her kampın **son saldırısında** (mevcut kural). 2–3 kamp = harita başına 2–3 sayılabilir şampiyon anı → "Kuzey kampı şampiyonu: 2 dalga sonra" rozeti okunur kalır.
- **Hesap düzeyi tanıtım (ilk çıkışta 1 tane):** küçük haritaya birebir oturur — **harita başına 1 yeni tür** tanıtılır (kampa bağlı), ilk görünüş **tek örnek + "ilk görülme" bandı** (`intros` sistemi zaten var). Sonraki koşularda tam grup/tam dalga. Böylece bilişsel yük: harita başına 1 yeni düşman, 8 değil.

---

## H3. Koşu iskeleti

- **Tam StS düğüm haritası DEĞİL** (kullanıcı "StS olmuş" şikâyeti; ikinci bir oyun = bilişsel aşırı yük). **Doğrusal omurga + tek dallanma.**
- **5–6 harita (bölge) düz sırayla**, arada **tek ikili seçim**: 2. haritadan sonra 3. harita için iki varyanttan biri (ör. "Kül Ovası" / "Donmuş Geçit"). StS'in "riskli ya da güvenli yol" fikrinden alınan tek nokta budur ([Slay the Spire, Steam](https://store.steampowered.com/app/646570/Slay_the_Spire/): "Choose a risky or safe path").
- **Mühür (PoE tarzı) harita-seçim adımında:** her haritadan önce oyuncu haritayı **mühürleyebilir** → kademe +1, 1 değiştirici (ör. "Çift Giriş", "Sisli", "Şampiyon+1"), ödül çarpanı +%X. Sabit kararın (kademe sabit, oyuncu öndeyse rahat / gerideyse zor, zorlaştıkça ödül) birebir karşılığı. **İnanç** bu çarpanla ölçeklenir.
- **Süre hedefi:** koşu **30–40 dk** = 5–6 harita × **5–7 dk**. Türün "koşular çok uzun" şikâyeti yaygın (kaynak: `docs/research/roguelike_td_survey_2026-12-06.md`); kısa harita bunu çözer. Dalga ~40–70 sn (1×–5×), hazırlık sınırsız ama oyuncu 60 sn'de başlatabilmeli.

---

## H4. Yatırım taşınması

Kullanıcı tarifi (aşılı rün) taşınmasını **istemedi** → (a) ve (b) büyük ölçüde elenir. Soğuk başlangıç (c) ise "Map 2 dalga 1: 12 rün alımı + 6 birleştirme" (`SYNTHESIS_DRAFT.md`) sıkıcısını doğurur.

| Seçenek | "Az ama verimli" psikolojisiyle ilişki | Yeniden kurma sıkıcılığı | Karar |
|---|---|---|---|
| (a) Her şey taşınır, kuleler yeniden yerleşir | Tarif kalıcı → yine "bir kuleye yığ" | Yerleştirme işi, strateji değil | **RED** (kullanıcı reddetti) |
| (b) Kuleler sökülür, rün/gövde envantere döner | Envanter yönetimi = kafa yorma | Orta; ama tarif yine taşınır | **RED** |
| (c) Hiçbir şey (tarif) taşınmaz | Tahta = **tüketilebilir bulmaca**; asıl yatırım hesap + eser | Soğuk ama küçük harita + taşınan mana/taş ile **≤3 alımda** kurulur | **SECİLDİ** |
| (d) Tek harita genişler (yeni kol/kamp) | Az kule korunur | Yok | **YALNIZ "Mühür/sonsuz" mod** |

**Çözüm (c + hızlı kurulum):**
- Kalıcı yatırım **tahta değil**: **İnanç → yeni ağaç** (sabit karar) + **koşu başı 3'ten 1 eser** (Neow örneği).
- `_next_map` bugün yalnız `mana/stones/artifacts` taşıyor, `_clear_run` gerisini siliyor (`game.gd:1224`, `2695`). **Kod değişmez**; bunun yerine küçük harita (2–3 kamp) + taşınan mana/taş + hesap bonusu ile yeniden kurulum **≤3 satın alım** olur (bugünkü 12 değil).
- **QoL (strateji değil):** son 3 kurulumun "hayalet planı" tek tıkla yeniden yerleştirilir (otomatik değil). "İnanç ağacı + 3'ten 1 eser" her haritada **gerçek karar** verir; tahta sadece o kararın sahnesi olur.

---

## H5. Sis, keşif, yapılar, tüccarlar

- **Sis: küçük haritada KALSIN ama yalnız ödül/yapı keşfini saklasın** — kamplar ve sonraki dalga niyeti sis altında bile görünür (D16 kararı). Küçük haritada keşif 5–10 sn'lik bir "açılma", angarya değil. Keşif ışığı **otomatik** (dalga temizinde açılır), elle tıklama yok.
- **Yapılar ve gezgin tüccarlar: haritalar ARASI düğümlere TAŞINSIN.** Gerekçe kullanıcının sözü: "yapılar anlaşılır değil, ne seçtiğimi ve ne çıkabileceğini anlamıyorum." Savaş haritasında yapı, dikkat savaşıyla yarışır; düğüm olunca **net ikili seçim + önizlenen sonuç** olur ("Rün Taşı mı, Demirhane mi?"). Bu, bilişsel yükü düşürür ve "ne buldum?"i "ne seçtim?"e çevirir.
- **Kale dükkânı (D21) harita-içi taban olarak kalır**; seyyar tüccar/düğüm çeşitliliği olur.
- **Net ayrım:** savaş haritaları = saf saf bulmaca (kamp/dalga/kurulum); haritalar arası omurga = roguelike "harita" katmanı (savaş / elit / tüccar / yapı / dinlenme / boss; Mühür burada).

---

## H6. Risk ve ölçüm

**Gri kutu denemesi (mevcut araçlar + 1 yeni):**
- `tools/road_coverage.gd` (kapsama) + yeni `tools/map_greybox.gd`: Şablon A/B'yi tek biyomda üret, `tools/strategy_bot.gd` ile N tohum koş, dalga başına dök: kurulan kule, **boşta kule oranı**, **en çok vuran kulenin hasar payı (Gini)**, **ölüm dalgası**, **ölüm-mesafe dağılımı** (kale yarısı boş mu?), **"2. kuleyi kaldır" ablasyonu**.

| Metrik | Hedef | Bugün |
|---|---|---|
| Boşta kule oranı | **< %20** | 6 kulenin 4–5'i boşta |
| En çok vuran kulenin payı | **< %60** | bir dalgada **%82** (2 kule) |
| Ölüm-mesafe dağılımı | kale yarısı dolu | %14–45'te ölüyor, kale yarısı boş |
| "2. kuleyi kaldır" testi | koşu **zorlaşmalı** (2. kulenin işi var) | değişmiyor → konum önemsiz |
| Harita süresi / koşu | 5–7 dk / 30–40 dk | 15–16 dalga, uzun |

**"Kesinlikle YAPMAYIN (3):**
1. **Kale dibinde birleşme** — evrensel killbox + boş kale yarısını geri getirir (ölçülü sorun).
2. **4+ paralel / eşzamanlı çok cephe** — "aynı anda 4 oyun", bilişsel aşırı yük; tek cephe varsayılan.
3. **Tarifi taşı + 12 alımlık yeniden kurulum** — ne taşı ne uzun kur; kurulum **≤3 alım** olmalı, yoksa envanter angaryası olur.

---

## H7. Sonuç

**Tek yapı:** 5–6 küçük, **tek cepheli** "kıvrım/lens" harita; varsayılan **tek yol**, "Çift Giriş" yalnız **Mühür** değiştiricisi; kamplar **sırayla** saldırır (harita başına 2–3 kamp, 6–8 dalga, **orta boğaz + ≥5 karo final**, kale dibi killbox yok); **şampiyon kamp finalinde**, tür tanıtımı **hesap düzeyinde (ilk çıkışta 1)**; haritalar arası **doğrusal omurga + tek ikili dallanma** (savaş / yapı / tüccar / dinlenme / elit-boss düğümleri), **Mühür** ve **yapı/tüccar** bu düğümlerde; kalıcı yatırım **İnanç ağacı + koşu başı 3'ten 1 eser** (tahta değil), tahta her haritada **tüketilebilir 3–5 kule bulmacası**; koşu **30–40 dk**, harita **5–7 dk**.

**Şema:**
```
KOŞU (≈35 dk)
 [Neow: 3'ten 1 eser]
   │
 Harita1 ── Harita2 ──◇── Harita3 ── Harita4 ── Harita5(boss)
 (savaş)    (savaş)  ikili  (savaş)    (savaş)    (savaş)
   │          │      seçim    │          │          │
 her harita: Mühür? →(+kademe,+değiştirici,+ödül) → 2-3 kamp →
             6-8 dalga (tek cephe, sırayla) → orta boğaz → kale
             |  arada düğüm: yapı / tüccar / dinlenme (net seçim)
 KALICI: İnanç → ağaç | 3'ten 1 eser | görünür rekor
 TAHTA: her haritada yeniden (ama ≤3 alım) — tarifler tüketilir
```

**Kaynaklar (dış):** [Slay the Spire — Steam](https://store.steampowered.com/app/646570/Slay_the_Spire/) · [Into the Breach Postmortem (GDC 2019)](https://media.gdcvault.com/gdc2019/presentations/Into%20the%20Breach%20Postmortem%20Final.pdf) · [Into the Breach UI/netlik (Game Developer)](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-) · [Thronefall — Steam](https://store.steampowered.com/app/2239150) · [Kingdom Rush level design analizi](https://gameh5reviews.com/blog/an-academic-analysis-of-kingdom-rushs-level-design-examining-fixed-node-topology) · iç tarama: `docs/research/roguelike_td_survey_2026-12-06.md`.
