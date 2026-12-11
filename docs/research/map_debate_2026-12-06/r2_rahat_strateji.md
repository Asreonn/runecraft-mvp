<!-- rahat_strateji · openrouter/baidu/ernie-5.5-flash-preview:free -->
I'll verify the key claims against the actual files before writing my cross-examination. Let me explore in parallel.
Let me verify a couple of external reference points with web search so any outside claim I make is sourced.
# TUR 2 — Çapraz Sorgu · rahat_strateji
*(Kafa Yormayan Strateji Tasarımcısı — okunurluk, bilişsel yük, karar yoğunluğu, oturum süresi)*

Kod/veri doğrulaması yapıldı; dosya **değiştirilmedi**. Aşağıdaki her iddia ya `dosya:satır`/sayı ya da kaynak URL ile bağlı.

---

## (a) En zayıf 3 fikir — itiraz

| # | Kim | Ne | Neden yanlış / sıkıcı (kanıt) |
|---|-----|-----|-------------------------------|
| 1 | **harita_td** | Şablon B "4 Kapı + Barikat" | Bugünkü 4-yol sorununun **birebir kopyası**. Ölçüm: 246.738 geçerli hücrenin **0'ı** iki ana yolu kapsıyor (`ROADS_V1_REPORT.md:16`); kullanıcı: "4 yol sıkıcı". Barikat 4 kapıdan **1'ini** kilitler, diğer 3'ü etkilenmez — harita_td bunu kendisi itiraf ediyor. "4 paralel mini oyun" geri gelir. |
| 2 | **seytanin_avukati** | "Kale önündeki ortak gövde / son %50 killbox" + "5–6 harita reddi" | Kale-önü killbox, ölçülen **funnel'ı katlar**: düşmanlar yolun **%14–45'inde** ölüyor, kale yarısı boş; bir dalgada **2 kule hasarın %82'si**; kullanıcının şikâyeti "tek canavar kule + 2 destek AFK". Killbox = AFK makinesi. "5–6 harita reddi" ise kullanıcının **kendi fikrini** veri olmadan çöpe atıyor. |
| 3 | **oyuncu_gozu** | "8 sabit platform, her platforma 1 kule" (erken oyunda) | **Sayı** yanlış: başlangıç 24 taş, kule taban 7 ×1,18 → 3. kule ≈25 taş = **2–3 kule** (`camps_v2.json economy`). 8 platform → **5–6 boş yuva** = "neden buraya kuramıyorum" gürültüsü; "kafa yormayan" ile çelişir. Kendi "kapsam %36 hiç kule görmez"i boşluğu **görünür** kılar. Platform sayısı **alınabilir kule sayısına** eşitlenmeli (3→5), 8 değil. |

---

## (b) Benimsediğim en iyi 3 fikir

| # | Kimden | Ne | Neden (bu oyuna özgü) |
|---|--------|-----|----------------------|
| 1 | **oyuncu_gozu** | **Sınırlı yuva + 4 karoluk zincir penceresi** | Pahalı kulede konum stratejisinin gerçek kaynağı. Sayılar oyundan: menzil **4** (`rune_mechanics_v1.json reference.tower_range_tiles`), hız **1 karo/sn** (`wave.speed_tiles_s`), `wet_dur` **3–4 sn** (water grades 2–4). Islatıcı→patlatıcı arası >4 karo açılırsa zincir kopar → "iyi konum" ölçülebilir olur. Prensibi alıyorum, **platform sayısını 3→5'e** çekiyorum. |
| 2 | **kosu_yapisi** | **Tek yol baseline; "İki giriş" yalnız Mühür değiştiricisi (varsayılan kapalı)** | Doğru: `world_v1.json roads.gates` = 4 (N/E/S/W), `road_net.gd:1` "four grid trees rooted at the castle gates". Çoklu girişi **opt-in** yapmak yığmayı davet etmez. `STRUCTURE_CATALOG_V2.md:16` "Shrine of Two Roads `[Rejected]`" ile de uyumlu — yeni yapı açmıyor. |
| 3 | **harita_td** | **1 harita = 1 kamp döngüsü / 5 dalga, şampiyon son dalgada; harita başına 1 tanıtım türü** | Kodla birebir: `DECISIONS.md #14` "one camp owns five consecutive waves… ends after the final champion (no refill)"; `camps_v2.json archetypes` (outpost→fortress); `kind_first_wave {mage:3, shielded:5, support:5, splitter:9…}`. Bilişsel yük: harita başına **1 yeni düşman**, 8 değil. |

---

## (c) Kanıtsız / oyunla uyuşmayan iddialar (dosyadan düzeltme)

- **harita_td — `parallel_cap [[1,1],[3,2],[9,3]]` = "[harita][min/max]" → YANLIŞ.** Kod `[eşik_dalga, tavan]` çifti: `wave_director.gd:16-18` sondan başa `if wave >= cap[i][0]: return cap[i][1]`. Yani **dalga 1–2 → 1 kamp, 3–8 → 2, 9+ → 3** (aynı harita içinde). "Harita 2'de max 2–3" yorumu hatalı.
- **harita_td — "WAVES_PER_CAMP = 5" sabiti → YOK.** Böyle adlandırılmış sabit yok; kaynak `DECISIONS.md #14` + `director.waves_per_map [15,15,16]`.
- **kosu_yapisi — "D10 building anywhere" → YANLIŞ ATIF.** `DECISIONS.md #10` = **status stacking** (burn/poison/bleed kule başına). "Her yere inşa" diye bir karar yok (grep boş); `buildable` maskesi `world_gen.gd` sonucunda var ama D10 değil.
- **kosu_yapisi — "şampiyon 1 tekrar + routed" → YANLIŞ.** `DECISIONS.md:2768` + `camps_v2.json`: ilk kaçış = ağır kale hasarı (4/6/8/10, kale 20) + **routed, `attacks_left=0`, sıfır ödül**; **tekrar yok**.
- **seytanin_avukati — "10/12/12 dalga" → veriyle çelişiyor.** `director.waves_per_map = [15,15,16]`; bu sessiz bir değişiklik değil, açık karar gerektirir.
- **Doküman içi tutarsızlık (herkesi ilgilendirir):** `DECISIONS.md:2751` "yarıçap 7" der, ama `data/world_v1.json compound_radius = 5` (brief de 5). **Veri otoriter.**
- **oyuncu_gozu / seytan dış yorumları** (Rogue Tower, Nordhold, "This Isn't Just TD") = **Steam kullanıcı yorumu, anekdot** — ölçüm değil; yalnız yön göstergesi olarak kullanılmalı.

---

## (d) Revize 6 maddelik öncelik planı

1. **Baseline tek yol.** `world_v1.json gates` 4→1; gerekçe ölçülmüş (`ROADS_V1_REPORT.md:16` 0/246.738). **Yeni üretici yok** — mevcut tek-yol üreticisi kullanılır.
2. **Yuva kıtlığı = konum stratejisi.** Sabit tipli platform sayısı **erken alınabilir kuleye eşit** (24 taş → 3 yuva, sonra 5); zincir penceresi **4 karo** (menzil 4, hız 1, `wet_dur` 3–4). "Neyi feda ediyorum" sorusu görünür ve sınırlı.
3. **"İki giriş" yalnız Mühür değiştiricisi** (kademe + değiştirici + ödül çarpanı), **varsayılan kapalı**; `Shrine of Two Roads [Rejected]` dokunulmaz.
4. **1 harita = 1 kamp / 5 dalga, şampiyon son dalgada** (`DECISIONS.md #14`); **harita başına 1 tanıtım türü** (`kind_first_wave`) → düşük bilişsel yük.
5. **Yatırım taşınmaz** (kullanıcı reddi). `_next_map` (`game.gd:1221`) **değişmez** — yalnız mana/taş/eser taşır; yeniden kurulum **≤3 satın alım**; kalıcı yatırım = **İnanç→ağaç + Neow 3→1 eser**.
6. **Ölçüm kapısı:** "ikinci kuleyi kaldır" testi (2. kule kurulup 1'i kaldırılınca sonuç değişmemeli), boşta kule **<%20**, en çok vuran kulenin payı **<%50**, ölüm noktası **%14–45 → hedef %55–75**, hazırlık **≤90 sn**, Mühür alma **%50–70**.

---

**Kaynaklar (dış):** [Slay the Spire — Map Generation (17 kat, 1–3 kollu dallanma)](https://slaythespire.wiki.gg/wiki/Map_Generation) · [StS harita/risk analizi, FDG '25](https://dl.acm.org/doi/full/10.1145/3723498.3723846) · [Rogue Tower yorumları — tek noktaya yığma](https://steamcommunity.com/app/1843760/reviews/?browsefilter=toprated) · [Nordhold olumsuz yorumlar](https://steamcommunity.com/app/3028310/negativereviews/?browsefilter=toprated)
**Proje içi:** `data/camps_v2.json` · `data/world_v1.json` · `data/rune_mechanics_v1.json` · `scripts/world/wave_director.gd:16-18` · `scripts/game.gd:1221` · `docs/DECISIONS.md #10/#14` · `docs/gameplay_v2/reports/ROADS_V1_REPORT.md:16` · `docs/research/balance_playtest_2026-12-06.md`
