<!-- seytanin_avukati · openrouter/openrouter/free -->
Türkçe, madde işaretli, dosya/değişiklik öneri yok (salt okunur). Önce dosyaları okuyup web'de destek arayayım.
# TUR 3 — KIRMIZI TAKIM ELEŞTİRİSİ

## (a) Taslağın en zayıf 3 noktası — oyuncuyu kaçıracak

**1. "Tarif haritalar arası taşınır" önerisi (Adım 0a) — YALAN BİR GÜVENLİK Hissi**

- Taslak: "Envanter ve cephanelik korunur. Yeni haritada ilk karar 'eski tarifi nereye kurarım' olur."
- Gerçek: `game.gd` `_next_map` yalnız `carry.mana`, `carry.stones` ve `artifacts` taşıyor; `_clear_run` envanteri, cephaneliği, kuleleri ve rünleri siliyor. Taslak bunu "düzeltmek" istiyor ama **nasıl yapılacağını söylemiyor**.
- Sorun: Oyuncu 15 dalga boyunca `electric3{chain:[poison3:poison_tick]}` gibi 5-6 aşılı bir canavar yapıyor. Harita 2'de "onu nereye kurarım" kararı **sadece 2-3 kule yuvası varsa** anlamlı. 14 gövde + 14 rün ailesi ile oyuncu zaten 4-6 kule kuruyor; envantere dönünce 12+ rün birikir, cephanelikte 6+ gövde. Yeni haritada ilk 3 dalga "eski çöpler nereye" temizliği olur — eğlenceli değil, angarya.
- **Alternatif:** Tarif taşınmasın. Harita geçişi **yeni bir başlangıç** olsun; taşınan tek şey oyuncunun *öğrendiği* desen (rune codex'e işlenir, güç vermez). 2 Aralık kararına geri dön: "yeni harita = taze başlangıç". Taslağın Adım 0d'si ("Dikkatli ilk koşu biyom 1'i geçebilir") zaten bunu gerektiriyor.

**2. "İki giriş → ortak orta kesit → iki son yaklaşım" harita önerisi (Adım 2) — Sıkıcı Bir Zorunluluk Yaratır**

- Taslak: "Ortak kesit yolun ortasında, iki girişin düşmanını görür. Son yaklaşımlar kısa/uzun, farklı yerleşim ister."
- Gerçek: `data/camps_v2.json` `director` 8/9/10 kampı 3-4 düşman yoluna dağıtıyor; `roads_v1` 4 kapıdan çıkıyor. Ortak kesit = **tek bir killbox**. Oyuncu 4-6 kulesini oraya yığar, 9 dalga boyunca hiçbir şey yapmaz. Bugün zaten "1-3 kule hasar yapıyor, gerisi boşta" (playlog T0/T1/T2 IDLE). Ortak kesit bunu **resmileştirir**: 4 kule ortada, 2 kule son yaklaşımlarda, gerisi yine boşta.
- **Alternatif:** 4 yolu koru ama **kale çevresini daralt** (D11 r=5 zaten var). Kulelerin çoğu hâlâ tek yol görür; oyuncu her yol için ayrı yatırım yapar. "Tek canavar kule" sorunu harita topolojisiyle değil, **kule başına etki alanı** ile çözülür: Sentinel'in kale yakınındaki bonusu kaldır, menzili 2 karo azalt — oyuncu 4 ayrı yola 4 ayrı kule kurmak zorunda kalır.

**3. "Şampiyon kaçışı kalan canla orantılı" önerisi (Adım 0b) — Erken Oyunu Kurtarmaz, Geç Oyunu Kolaylaştırır**

- Taslak: "`ceil(taban × kalan_can_oranı)`, biyom 1'de taban 3 (4-10 yerine). Kamp ödülü yalnız öldürmede. İlk şampiyon en erken dalga 5."
- Gerçek: Playlog'lara göre erken şampiyonlar (dalga 3-4) canının %8-67'si alınmış kaçıyor. `ceil(3 × 0.67) = 3` hasar — hâlâ kaleyi %15 yaralar. Taslak "yumuşatma" diyor ama **sayısal olarak hâlâ sert**. Ayrıca "ilk şampiyon dalga 5" = oyuncu 4 dalga boyunca hiçbir tehdit görmez, sıkılır.
- **Alternatif:** Şampiyon kaçış hasarını **sıfıra indir** (kale hasarı almaz, sadece kampı yeniden saldırıya sokar). "Kamp ödülü yalnız öldürmede" zaten var — şampiyon kaçarsa ödül yok, ama kale de hasar almaz. Oyuncu "bir daha dene" der, cezalandırılmaz. Hardcore olmayan oyun sözü burada tutulur.

---

## (b) Taslağın kaçırdığı en önemli şey

**Ekonomi hâlâ "kule al, rün tak, bitir" döngüsünde sıkışmış.**

- Taslak Adım 0-5'in hiçbiri **mana fazlasını** (300-800 biriken) nereye harcayacağını söylemiyor. "Kule seviyesiyle mana eritme" reddedilmiş, "ücretsiz kule taşıma" reddedilmiş, "aşı kapasitesi" geri çekilmiş.
- Gerçek: Oyuncu dalga 10'da 533 mana, 91 taş biriktiriyor (4 Dec playlog). Dalga 15'te 785 mana, 150 taş. Hiçbir şey alınmıyor çünkü **doğru şey yok**: kule fiyatı ×1.18 ile büyüyor, rün fiyatı 40×1.08^k ile büyüyor, 6 kule + 6 G3 rün = ~400 mana, gerisi çöp.
- **Öneri:** "Mana fazlası" için **tek bir şey** ekle: kale duvarına **kalıcı hasar azaltma** (her 100 mana = kale hasarı −%1, tavan −%30). Taslağın Adım 5 "Kader Desteği" benzeri ama **koşu içi**, kalıcı ilerleme değil. Oyuncu "bu dalga 800 mana biriktirdim, kaleyi güçlendireyim mi yoksa yeni kule mi alayım" kararı verir. Bu, "güç kazanmak kolay ama kontrol etmek zor" sorununu gerçekten çözer.

---

## (c) Uygulama sırasına itiraz

Taslak sıra: Adım 0 (veri) → Adım 1 (bilgi) → Adım 2 (harita) → Adım 3 (tempo) → Adım 4 (karmaşıklık) → Adım 5 (ilerleme).

**İtiraz:** Adım 0a (tarif taşıma) **en son** yapılmalı, çünkü:
- Harita topolojisi (Adım 2) değişmeden tarif taşınamaz — hangi yola kurulacağı belli değil.
- Ekonomi (yukarıdaki öneri) eklenmeden "300-800 mana" sorunu çözülmez; oyuncu yine biriktirir.
- **Doğru sıra:** Adım 0b (şampiyon hasarı) + Adım 0d (2 Aralık sözleşmesi) → Adım 1 (bilgi) → Adım 2 (harita) → **ekonomi** → Adım 3 → Adım 4 → Adım 5 → Adım 0a (tarif taşıma, eğer hâlâ gerekliyse).

---

## (d) Taslakta kesinlikle kalması gereken 3 şey

1. **"2 Aralık kararı kalkar" (Adım 0d)** — "Dikkatli ilk koşu biyom 1'i geçebilir. Kayıp olası, hedef değil." Bu, oyuncunun %90'ının ilk biyomu görmesini sağlar. Mevcut "yeni hesap 0/57 harita 1 temizlemesi" (bot ölçümü) kabul edilemez.

2. **"Sonraki dalga rozeti: yön + tek baskın tehdit ikonu + şampiyon sayacı" (Adım 1)** — Oyuncu "kuzeyden geliyorlar, aralarında kalkanlı var, şampiyon 2 dalga sonra" biliyor. Bu, Model A'da (savaşta müdahale yok) **tek hazırlık bilgisi**. `enemy_camps.gd` bugün boş plan geçiyor; düzeltilmeli.

3. **"İlk 3 koşuda mağara, kervan, lanet kapalı" (Adım 4)** — Oyuncu 14 rün ailesi, 14 gövde, 68 eser ile boğuşuyor. İlk 3 koşu = 4 aile, 2 saldırı + 1 destek gövdesi. Bu, öğrenme eğrisini düzeltir. "Hardcore olmayan" sözü burada başlar.

---

## (e) Bir oyuncunun ilk 30 dakikası — adım adım

| Dakika | Ne görür | Ne karar verir | Nerede sıkılır |
|--------|----------|----------------|----------------|
| 0-2 | Ana menü, "Yeni oyun" | Başlat | — |
| 2-5 | Öğretici: kale, 4 yol, sis, wisp | "Sağ tık keşif" | Sis çok yavaş açılıyor (keşif %3, 2 mana/karo) |
| 5-8 | İlk dalga hazırlık: 120 mana, 24 taş, kale tüccarı | "Sentinel + electric2 al" | Tüccar paneli 604px sağda, "ne alacağım?" belirsiz |
| 8-10 | Dalga 1: 5 düşman, soldan | "Start" | 3 saniye bitti, hiçbir şey olmadı |
| 10-15 | Dalga 2-3: su/ateş rünleri, combine | "water3 yap, electric2'yi güçlendir" | T1 IDLE (playlog: 0 dmg) — "diğer kule neden boşta?" |
| 15-20 | Dalga 4: ilk şampiyon (boss) kuzeyden | "Acaba bu kule onu durdurur mu?" | Şampiyon %67 canla kaçıyor, kale −4 (playlog w3) — "ne yaptım da kaybettim?" |
| 20-25 | Keşif: wisp ile batıya, mağara/cervan | "Bir yapı açayım" | Mağara 3 kat, "hangisi daha iyi?" — 3 seçenek, hepsi gizemli |
| 25-30 | Dalga 6-7: electric3{chain:[ice3:freeze]} craft | "Aşı yapayım mı, G4'e yükselteyim mi?" | Craft ekranı 2.46 sn animasyon, "her seferinde bu kadar bekler miyim?" — **evet, her craft'ta** |

**En büyük sıkılma:** Dakika 15-20 arası şampiyon kaçışı. Oyuncu "bir kule daha alsaydım" der ama 120 mana'dan 40'ı gitti, 80 kaldı, yeni kule 6 taş + rün 40 mana = 46 mana, alamıyor. "Bir sonraki dalgada alırım" der, ama sonraki dalgada su rünü alması gerektiğini görür (su G1 → G2 → G3). Döngü: **eksik para, eksik bilgi, eksik etki**.

---

**Sonuç:** Taslak doğru yöne bakıyor ama **ekonomiyi çözmeden** ve **harita topolojisini değiştirmeden** "tarif taşıma" önerisi anlamsız. Önce "neden 300-800 mana birikiyor" sorusunu cevapla, sonra "nereye kurarım" sorusuna geç.
