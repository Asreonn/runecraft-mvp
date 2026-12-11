<!-- oyuncu_gozu · openrouter/particle-ai/particle-1:free -->
<shelllashnullAddedFocus:"b1">&ropread?yes<​/｜DSML｜ parameter>
<​/｜DSML｜ invoke>
# R2 — Oyuncu araştırmacısı, çapraz sorgu

**Duruş (R1'e göre tek revizyon):** "Küçük + şerit + yuva kıtlığı" çekirdeğini koruyorum; ama **tek giriş** fikrimi bırakıyorum. Bugünkü ölçümler iki boğazlı (orta birleşme + kaleye ayrı final kolu) yapıyı daha savunulabilir kılıyor. **Yuva kıtlığı her şeyin önünde**, çünkü asıl hastalık "kule pahalı" değil, "her yere kule konabiliyor".

---

## (a) Diğerlerinin en zayıf 3 fikri

### 1. harita_td — "1 kamp + 1 giriş + tek yol = tek karar"

- **Ne diyor:** 24×24, 1 outpost, 5 dalga, "tek giriş = tek karar, paraliz yok".
- **Neden yanlış:** `tower_range_tiles = 4.0` (`data/rune_mechanics_v1.json:20`), hız `1.0` karo/sn (`:25`) → bir kule düz yolda düşmanı **8 sn**, U-dönemeçte **16 sn** görür. ~40 karoluk tek yolda **2–3 kule tüm güzergâhı kapsar**; bu tam olarak kullanıcının şikâyeti olan "tek canavar kule + 2 destek, AFK" döngüsüdür. Tek giriş, kararı *azaltmaz*, **ortadan kaldırır**.
- **Ölçüm:** Bir oyunda 4–6 kuleden yalnız **1–3'ü hasar veriyor, gerisi boşta** (`docs/research/balance_playtest_2026-12-06.md:19`). Tek giriş bu oranı daha da bozar.
- **Ayrıca:** `parallel_cap`'i yanlış okumuş (bkz. c-1) — yani "harita başına eşzamanlılık" gerekçesi veriye dayanmıyor.

### 2. seytanin_avukati — "hiçbir şey taşınmaz (c)"

- **Ne diyor:** (c) seçeneği, 3 harita, 10/12/12 dalga, "en basit çözüm".
- **Neden yanlış:** Bugün `_next_map` **mana + taş + eser** taşıyor (`scripts/game.gd:1224` `carry = {mana, stones, artifacts}`). "Hiçbir şey" dersen her harita **120 mana / 24 taş**tan başlar → kullanıcının "her koşunun ilk zamanları aynı" şikâyeti **harita başına** geri gelir. Ayrıca sabit kararlarla (Faith kalıcı, eserler taşınır) çelişir.
- **Basitlik değil, kapsam kesintisi:** 3 harita, kullanıcının "5–6 harita" isteğini içerik silerek "basitleştiriyor"; ölçülen sıkıcılığı çözmüyor, sadece kısaltıyor.
- **Yan kanıt:** "W8–W15 tamamı −0 hasar" iddiası da loglarla çelişiyor (bkz. c-4).

### 3. rahat_strateji — "2–3 kamp → 6–8 dalga (dalga = kamp çıktısı)"

- **Ne diyor:** 6–8 dalga, dalga sayısı kamp sayısından türer.
- **Neden zayıf:** `waves_per_map = [15, 15, 16]` (`data/camps_v2.json:313-317`) ve roads_v1 takvimi `Director.plan` ile kuruluyor (`scripts/enemy_camps.gd:98`); 6–8'e inmek `waves_per_map` + takvim + eğri ayarı ister — "bedava" değil.
- **Daha kötüsü:** `hp_curve.growth = 1.095`, `cap_mult = 4.0` (`camps_v2.json:341-350`). 6 dalgada rampa neredeyse yok; G3 aşılar dalga 4–7'de geliyor (`balance_playtest:22`). 6 dalgada **güç fantezisi ilk iki saatte düzleşir** — oyuncunun bırakma nedeni tam bu.
- **ASCII sorunu:** §H1 "Şablon B" satırları kamp→kale fiziksel olarak bağlanmıyor; inşa spesifikasyonu olarak kullanılamaz (R1'deki 44×18 çatal şablonu bu yüzden daha güvenli).

---

## (b) Başkalarından benimsediğim en iyi 3 fikir

| # | Kimden | Fikir | Neden benimsiyorum |
|---|---|---|---|
| 1 | **kosu_yapisi** | Sabit, sınırlı, **tiplenmiş yuva** (serbest inşa kapalı, Kingdom Rush modeli) | `buildable` maskesi zaten dönüyor (`scripts/world/world_gen.gd:408-412`); maskeyi daraltmak yeni sistem değil. "Az ama verimli"yi **gerçek konum kararına** çeviren tek ucuz kaldıraç. Boşta kule oranı (`balance:19`) serbest yerleşimin blob'a yakınsadığını kanıtlıyor. |
| 2 | **rahat_strateji** | Kollar **haritanın ortasında** birleşsin; kaleye **ayrı final kolu** kalsın (iki boğaz) | Ölümler yolun %14–45'inde, kale yarısı boş (`balance:17-18`); 246.738 hücrenin **0'ı** iki yolu görüyor (`ROADS_V1_REPORT.md:16-19`). İki boğaz, "her şeyi kaleye yığ"ı fiziksel olarak engeller; Mühür = opsiyonel çift giriş fikri de buraya oturur. |
| 3 | **harita_td** | **Erken şampiyon kaçış hasarını 2–3'e indir** | Şampiyon sızıntısı koşuyu belirliyor (`balance:17-18`); `castle_leak_debt` zaten var (`scripts/game.gd:121,1012-1019`) → kod değil, `camps_v2.json` `champions.castle_damage` verisi. En yüksek getirili, en düşük maliyetli düzeltme. |

---

## (c) Kanıtsız / dosyayla uyuşmayan iddialar

| İddia (kim) | Dosya kanıtı | Karar |
|---|---|---|
| `parallel_cap [[1,1],[3,2],[9,3]]` = **[harita][min/max eşzamanlı]** (harita_td) | `scripts/world/wave_director.gd:16-18`: `if wave >= parallel_cap[i][0]: return parallel_cap[i][1]` → **[dalga eşiği, kap]** | **YANLIŞ okuma.** Aynı haritada dalga 1→1, 3→2, 9→3. |
| "%11 canla kaçan şampiyon 0.33 hasar yazar" (harita_td) | `scripts/game.gd:1012`: `cost = champion_castle_damage(camp_id)` → tam **4/6/8/10**; kalan HP% ile ölçeklenmiyor. `castle_leak_debt` yalnız art arda sızıntıları yuvarlar (`:1016-1019`). | **YANLIŞ.** Kaçış hasarı kalan cana bağlı değil. |
| `road_net.gd:18` daima `roads_v1:true` kuruyor (kosu_yapisi) | `scripts/world/road_net.gd:18` = `var centre := size / 2`. `roads_v1`, `game.gd:338-341`'de yalnız **büyük dünya + kampanya + `roads!=0`** için set edilir. | **YANLIŞ satır/iddia.** |
| "W8–W15'in tamamı −0 hasarla geçiyor" (seytanin_avukati) | `balance_playtest_2026-12-06.md:11-14`: 4 Ara w8/w11/w12 = 1'er hasar; 5 Ara B w12 = 2. | **YANLIŞ/abartı.** "Boss dışı temiz" doğru; "−0" değil. |
| "Hiçbir şey taşınmaz (c) bugünkü davranış" (seytanin_avukati) | `scripts/game.gd:1224`: `carry = {mana, stones, artifacts}` | **YANLIŞ.** (c) bugünkü değil, yeni ve soğuk başlangıç. |
| "2–3 kamp → 6–8 dalga" (rahat_strateji) | `waves_per_map = [15,15,16]` (`camps_v2.json:313-317`) + `WAVES_PER_CAMP=5` (`enemy_camps.gd:3`) | **Sayı uyuşmuyor**; 6–8 için takvim yeniden yazılmalı (maliyet fiyatlanmamış). |
| "5 dalga = 1 tam kamp döngüsü (WAVES_PER_CAMP=5)" (harita_td) | `scripts/enemy_camps.gd:3` | **DOĞRU.** |
| `coordinated_same_road_chance 0.15` (rahat_strateji) | `data/camps_v2.json:356` | **DOĞRU.** |
| Menzil 4, hız 1, ıslaklık 3–4 sn (harita_td/kosu_yapisi) | `rune_mechanics_v1.json:20,25` + `wet_dur 3.0/3.5/4.0` (`:2029-2038`) | **DOĞRU.** |

> Not: Dış iddialarda yalnız doğrulayabildiklerimi kullanıyorum — StS haritası: **akt başına 17 kat, kat 15 dinlenme, kat 9 hazine** ([wiki](https://slaythespire.wiki.gg/wiki/Map_Generation)); "riskli ya da güvenli yol" ([Steam](https://store.steampowered.com/app/646570/Slay_the_Spire/)). Türde "koşular çok uzun" şikâyeti: [Rogue Tower](https://store.steampowered.com/app/1843760/Rogue_Tower), [BTD6 Rogue Legends](https://vaporlens.app/app/3377850/bloons_td_6_rogue_legends). "İyi oynasan da kaybedebilirsin": [Nordhold](https://store.steampowered.com/app/3028310/Nordhold).

---

## (d) Revize 6 maddelik öncelik planım

1. **P1 — Yuva kıtlığı (en yüksek getiri).** Serbest inşa kapansın; harita başına **8 sabit yuva** (boss haritasında 5), üç tip: saldırgan / destek / plato (+1 menzil, `DECISIONS.md` #9). Uygulama `buildable` maskesinin daraltılması (`world_gen.gd:408-412`) — yeni sistem değil. **Kabul:** boşta kule oranı <%20 (`balance:19`'daki 1–3/4–6'yı tersine çevir).
2. **P2 — Şablon: çatal + iki boğaz.** 44×18 şerit, **2 kamp**, tek yol; kollar **yolun ~%40'ında** birleşir, kaleye **10 karo kala 2 kola ayrılır**. Kuleler arası ≥9 karo (menzil 4 → 8 karo çap) ki tek kule iki kolu birden göremesin. Şablon R1 "Çatal"ın düzeltilmiş hâli; `compound_radius` = 5 (`data/world_v1.json`) korunur.
3. **P3 — Dalga/kamp takvimi.** Harita başına **6 dalga**: W1 A-kampı, W2 B-kampı, W3 **eşzamanlı** (parallel_cap eşiği 3→2, `camps_v2.json:323-336`), W4 A, W5 B, W6 A+B+şampiyon. `waves_per_map` 6'ya çekilir; `WAVES_PER_CAMP` roads_v1'de zaten devre dışı (`enemy_camps.gd:127,282-285`).
4. **P4 — Şampiyon eşiği.** `champions.castle_damage`: light **2**, normal **3**, escorted **4**, warlord **3/4/5** (boss haritası). İlk haritada ilk şampiyon **dalga ≥3**; erken şampiyon kontrol direnci olmasın (denge raporu öneri 2, `balance:38-39`). `castle_leak_debt` aynen kalır.
5. **P5 — Yatırım (H4): (c) + harita başı "ikmal".** Aşılı rün taşınmaz (kullanıcı reddetti). Ama soğuk başlangıcı kırmak için her harita başında **3'ten 1 gövde/rün ikmali** (Neow'un gövde versiyonu). Böylece "her koşunun ilk zamanları aynı" kırılır, taşıma olmaz. Kuleler/rün envanteri silinir (`game.gd:2695-2704`), yalnız mana/taş/eser taşınır (`:1224`).
6. **P6 — Mühür + ölçüm.** Mühür **harita seçim ekranında** (kademe + 1 değiştirici + ödül çarpanı; "Çift Giriş" bir değiştirici). Gri kutu: 2–3 kamp, 20×13 karo, yuvalar işaretli. Metrikler: boşta kule oranı, en çok vuran kulenin payı (<%50), ölüm noktası (spawn'dan %), "ikinci kuleyi kaldır" testi. **Kesinlikle yapmayın:** (1) kule fiyatını düşür / geliri artır (`economy.tower_price` ×1.18 korunur); (2) rün ailesi/eser sayısını çoğalt; (3) savaşa müdahale ekle (Model A sabit).

**Koşu iskeleti (kısa):** 6 harita = 3 biyom × 2 (her biyomun 2. haritası boss). Harita başına **5–7 dk**, koşu **30–40 dk**. StS'in 17 katlık tam grafiği değil; **doğrusal omurga + her 2 haritada 1 ikili varyant seçimi** ([StS "risky or safe path"](https://store.steampowered.com/app/646570/Slay_the_Spire/)). Tanıtım: her haritada **en fazla 1 yeni tür**, ilk çıkışta tek örnek (`kind_first_wave`, `camps_v2.json:230-243`) — ilk iki saatte bilişsel yük harita başına 1 kalır.
