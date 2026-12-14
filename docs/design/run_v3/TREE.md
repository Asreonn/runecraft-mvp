# Koşu v3 — İnanç Ağacı (Claude, 7 Aralık 2026)
> **SUPERSEDED IN PART — 9 Ara.** Tüccar sütunu: eser bekçisi kaldırıldı; "çarşı kapasitesi" artık `resident_capacity` (kalıcı tüccar yerleri, MERCHANTS_V4). Ağaç görünümü: tree v2/v3 görünümleri (`DECISIONS.md`, koşu v3 ağaç bölümleri). Düğüm kimlikleri/bedelleri katalog olarak kalır. Düzen kaynağı: `tools/faith_tree_build.py`.

Ana plan: `docs/design/RUN_V3_MASTER_PLAN.md`. Bedeller: `BALANCE.md` § 7.

Kullanıcının tarifi (K3), özetle:
- Önce aile, sonra o ailenin özellik geliştirmeleri (tik hasarı, en çok yük…), sonra ortak eksenler (tikten zehre,
  buzun alanından meteora).
- Bütün rünler ilk açık ana rünlerin etkilerine bağlı.
- Hiçbir yol üst üste binmez, çapraz çizgi yok.
- Kuleler: ilk iki kule açık, kategorilere dallanır, yanlarda kritik / saldırı hızı / güç çarpanları.
- Tüccarlar ve olaylar da öyle.
- Rünler yukarı, diğerleri aşağı.

## Düğüm türleri ve bedel

| Kısaltma | Tür | Bedel |
|---|---|---|
| **k** | Küçük güç düğümü, **dereceli** (K43): yüzde düğümleri 5 derece, tamsayı düğümleri (+ 1 yığın, + 1 sekme…) 1–2 derece | Derece başına 30 / 45 / 60 / 80 / 100 |
| **Ö** | Önemli | 400 |
| **A** | Anahtar, build tanımlayan takas | 1200 (kullanıcı 14 Aralık: "çok daha pahalı olmalı"; eski 250) |
| **M** | Mekanik | 300 + 1 mekanik hakkı |

Kurallar:
- Başta açık: Merkez, Ateş, Buz, Su, Elektrik kökleri, Nöbetçi, Avcı, rün G3 tavanı, aşı derinliği 1.
- Bütün yuvalar baştan açık; yuva düğümü yoktur (K37).
- Güç düğümleri koşular arasında ücretsiz ve tam iadeyle sıfırlanır; M düğümleri kalıcı.
- Koşu sürerken ağacın tamamı kilitli. Koşular arasında en çok **bir** yeni mekanik: pencere bir koşu bittiğinde
  (kazanma, kayıp, bırakma) açılır (14 Ara düzeltmesi; önce yalnız yeni koşu başında açılıyordu).
- Bir anahtar düğümü aldıktan sonra aynı koldaki ikinci anahtar kapanır (aile başına bir anahtar).

## Yerleşim

```
                                     ÜST YARI — RÜNLER
   dış halka:   KAN    ZEHİR    VOLKAN  METEOR    GOLEM  TAŞ    KOVAN  RÜZGÂR    MANA   IŞIK
                  \    /            \    /            \   /         \    /           \   /
   eksen:        [TİK]             [ALAN]            [KONTROL]     [İLETKENLİK]      [SEKME]
                    \              /     \            /     \        /     \          /
   iç halka:         ATEŞ ────────          BUZ ──────        SU ─────        ELEKTRİK
                         \___________________\________________/_______________/
  ZANAAT (sol) ──────────────────────────── MERKEZ ──────────────────────────── ZANAAT (sağ)
                         /                     |                      \
   alt:           TÜCCARLAR             KULELER (Nöbetçi, Avcı)       OLAYLAR & HARİTA
                                     ALT YARI
```

Düzlemsellik:
- Her eksen düğümü yalnız komşu iki iç aile koluna ve kendi iki dış ailesine bağlanır.
- Tik ve Sekme uçta, yalnız tek bir iç aileye (Ateş, Elektrik) bağlanır.
- `tools/tree_layout_check.py` şunları 0 ister: kenar kesişmesi, düğüm çakışması, etiket kutusu çakışması.

---

## Üst yarı: iç halka (başta açık aileler)

Her kol: kök (açık) → k1 (5 derece) → k2 (5 derece) → k3 (1–2 derece) → Ö → A. Tablodaki değer **derece başınadır**.

| Kol | k1 (× 5) | k2 (× 5) | k3 | Ö (400) | A (1200) |
|---|---|---|---|---|---|
| **Ateş** | Yanma (tik) hasarı + % 6 | Yanma süresi + % 6 | En çok yanma yığını + 1 (× 2) | **Köz Sıçraması:** yanan düşman ölünce 1 karo içine 2 yığın yanma | **Cehennem:** yanma yığılmaz, tek yığın × 2,5 hasar |
| **Buz** | Yavaşlatma + % 3 | Donma süresi + % 8 | Soğuk yığını + 1 / isabet (× 1) | **Buz Kırığı:** donmuş düşman ölünce 3 parça (her biri × 0,5 isabet) | **Mutlak Sıfır:** donma eşiği − 3, donma süresi × 0,5 |
| **Su** | Islaklık süresi + % 8 | Su isabeti + % 6 | Hidrostatik baş hasarı + % 15 (× 2) | **Basınç Dalgası:** boşalma yarıçapı × 1,4 | **Sel:** her su isabeti ıslatır ve iletken iz bırakır, su hasarı × 0,6 |
| **Elektrik** | Elektrik isabeti + % 6 | Sekme gücü + % 4 | Sekme + 1 (× 2) | **Çatal Ark:** ilk sekme iki hedefe çatallanır | **Aşırı Yük:** sekme sayısı × 2, her sekme gücü % 30 düşer |

5 derecenin tamamı: ör. Ateş k1 + % 30 yanma hasarı, 225 İnanç. Bir koşudan çıkan 60–200 İnanç 2–5 derece aldırır;
"her ölümden sonra biraz güçlen" hissi bu.

## Üst yarı: eksenler ve dış aileler

Her eksen: e1 (× 5) → e2 (× 5) → [aile 1 M] → aile 1 kolu (k × 5, k × 5, Ö, A) → [aile 2 M] → aile 2 kolu (k × 5, k × 5, Ö, A).
Yüzdeler derece başınadır.

| Eksen | e1 (× 5) | e2 (× 5) | Aile 1 → kolu | Aile 2 → kolu |
|---|---|---|---|---|
| **Tik** (Ateş'in solu) | Bütün tik hasarı + % 4 | Bütün tik süresi + % 5 | **Zehir:** hasar + % 6 · en çok yığın + 1 (× 2) · Ö **Salgın:** ölümde yığınlar 2 düşmana geçer · A **Asit:** zehir zırhı her yığında − 0,02 aşındırır, zehir hasarı × 0,7 | **Kan:** kanama hasarı + % 6 · kanama yoğunluğu + 1 (× 2) · Ö **Açık Yara:** yırtılma eşiği − % 25 · A **Atardamar:** kanama yalnız hareket ederken işler, × 2 hasar |
| **Alan** (Ateş–Buz arası) | Bütün alan yarıçapları + % 4 | Bütün alan süreleri + % 5 | **Meteor:** periyot − % 4 · krater yarıçapı + % 5 · Ö **Artçı Halka:** düşüşten 1 sn sonra × 0,5 ikinci halka · A **Gök Kubbe:** meteor en kalabalık noktaya düşer, × 1,6 hasar | **Volkan:** lav süresi + % 6 · lav hasarı + % 6 · Ö **Çift Püskürme:** her çağrıda + 1 sıçrama · A **Kızgın Krater:** volkan kalıcı olur, periyot × 2 |
| **Kontrol** (Buz–Su arası) | Bütün durum süreleri + % 4 | Yavaşlatma etkisi + % 3 | **Taş:** zırh aşındırma + % 8 · + 1 kaya parçası (× 2) · Ö **Çatlak Hat:** aşınmış düşmanlar arasında çatlak, × 0,5 isabet · A **Granit:** taş isabeti 0,4 sn sersemletir, saldırı hızı × 0,7 | **Golem:** golem canı + % 10 · darbe + % 6 · Ö **Deprem Adımı:** her 3. adım 1,2 karo yavaşlatma · A **Kaya Duvar:** golem yolu tıkar; can × 3, hasar × 0,4 |
| **İletkenlik** (Su–Elektrik arası) | Islak hedefe elektrik + % 6 | İletken iz süresi + % 8 | **Rüzgâr:** toplama yarıçapı + % 6 · rüzgâr isabeti + % 6 · Ö **Rüzgâr Tüneli:** toplanan düşmanlar 1 sn ıslak sayılır · A **Hortum:** toplama × 2 güç, rüzgâr hasarı × 0,5 | **Kovan:** ısırık + % 6 · + 1 böcek (× 2) · Ö **Sürü Odağı:** böcekler aynı hedefe, × 1,3 · A **Ana Kovan:** tek dev böcek, × 4 can ve ısırık |
| **Sekme** (Elektrik'in sağı) | Bütün sekme ve delme gücü + % 4 | + 1 delme (× 2) | **Işık:** ışın isabeti + % 6 · kamaşma süresi + % 10 · Ö **Prizma:** ışın her 4. saldırıda 3'e bölünür · A **Güneş Mızrağı:** ışın tek hedefi sonsuz deler, kamaşma kalkar | **Mana:** sifon + % 8 · hasat vuruşu + % 6 · Ö **Kristalleşme:** işaretli düşman ölünce + 3 mana · A **Mana Fırtınası:** mana rünü vuruş başına 5 mana harcar, × 2 hasar |

Bu eşleşmeler ailelerin veri tanımına dayanır (`rune_mechanics_v1.json runes.*.grades`). Uygulamada her düğümün
etkilediği stat anahtarı veride doğrulanır.

## Zanaat (yatay eksen, Merkez'in iki yanı)

| Taraf | Düğümler (sırayla) |
|---|---|
| Sol (rün) | k birleştirme ücreti − % 20 → **M** rün G4 tavanı → k aşı ücreti − % 15 → **M** rün G5 tavanı |
| Sağ (aşı ve gövde) | **M** aşı derinliği 2 → k gövde birleştirme − % 20 → **M** gövde G3 tavanı → **M** aşı derinliği 3 |

---

## Alt yarı: kuleler (orta)

**Kök:** Nöbetçi + Avcı, açık. Beş kategori koluna dallanır. Her kolda gövdeler M düğümüdür; aralarında kategori
çarpanları (k ve Ö) vardır.

| Kategori kolu | Sıra |
|---|---|
| **Nişancı** (Avcı'dan) | k kritik şansı + % 5 (tek hedef gövdeleri) → **M** Delici → k kritik hasarı + % 25 → Ö **Avlanma:** kritik isabet hedefi 2 sn işaretler, × 1,15 → **M** Cellat |
| **Sekme / çoklu** | k saldırı hızı + % 8 (çoklu gövdeler) → **M** Sekme → **M** Prizma → k saldırı hızı + % 8 → **M** Akım → Ö **Akış:** çoklu gövdeler her isabet zincirinde + % 5 hız (en çok 5) |
| **Kuşatma / alan** (Nöbetçi'den) | k saldırı gücü + % 10 (alan gövdeleri) → **M** Çan → **M** Kapan → k saldırı gücü + % 10 → **M** Rezonans → Ö **Yer Sarsıntısı:** alan gövdelerinin isabeti 0,3 sn yavaşlatır |
| **Özel** | k menzil + 0,5 (özel gövdeler) → **M** İşaretçi → **M** Ritim → k + % 10 güç → **M** Hasat → **M** Bozucu |
| **Destekler** | **M** Temel destekler (Çekirdek + Nabız) → k destek aurası + % 10 → **M** Alan destekleri (Ufuk + Yön Taşı + Çember Mührü) → k + % 10 → **M** Birikim (Biriktirici + Alan Rezonatörü + İkiz) → Ö **Bağ:** iki destek aynı saldırganı besliyorsa × 1,15 → **M** Ustalık (Kavşak + İz Sürücü + Bağ Dokuyucu) → **M** Efsane (Eşik + Fedakârlık + Takımyıldız) |

- Destek gövdeleri gruplar hâlinde açılır. Böylece 14 destek, 14 ayrı mekanik hakkı yemez; her grup tek bir rol
  fikridir.
- Saldırgan gövde başına bir M sayısı 12'dir: 14 saldırgandan Nöbetçi ve Avcı açık.

## Alt yarı: tüccarlar (sol)

| Sıra | Düğüm |
|---|---|
| Kök | Demirci gezgin tüccarı (başta açık) |
| 1 | k çarşı + 2 satır |
| 2 | **M** Rün ustası tüccarı |
| 3 | k ticarete açma − % 25 |
| 4 | **M** Paketçi tüccarı |
| 5 | k vitrine + 1 paket |
| 6 | k çarşı + 2 satır |
| 7 | **M** Eser bekçisi tüccarı |
| 8 | Ö **Eski Dost:** her haritada + 1 gezgin tüccar |
| 9 | k bütün fiyatlar − % 10 |
| 10 | k çarşı + 2 satır |

8 başlangıç satırı + 3 × 2 düğümü = en çok 14 satır. Olaylar (Lonca) + 2 ile 16.

## Alt yarı: olaylar ve harita (sağ)

| Sıra | Düğüm |
|---|---|
| Kök | Kale olayları + harita öğeleri: rün pınarı, mana kristali (başta açık) |
| 1 | k başlangıç manası + 25 |
| 2 | k kale + 2 can |
| 3 | **M** Harita öğesi: eski temel + kaya sırtı |
| 4 | k başlangıç taşı + 4 |
| 5 | **M** Olay grubu: Tapınak |
| 6 | k olaylarda + 1 seçenek |
| 7 | **M** Harita öğesi: geçit + akım taşı |
| 8 | k başlangıç manası + 25 |
| 9 | **M** Olay grubu: Maden + Kan |
| 10 | Ö **Kâhin:** şampiyon eser teklifinde + 1 kart |
| 11 | **M** Harita öğesi: kül toprağı + elemental araziler (`MAPS.md` § 3) |
| 12 | k kale + 2 can |
| 13 | k başlangıç eseri yenileme + 1 |
| 14 | Ö **Yükseklik Bilgisi:** yükseltide + 1 ek menzil |

---

## Sayım ve hız

- **Düğüm sayısı ≈ 131:** k ≈ 66 (çoğu 5 dereceli), Ö 20, A 14, M 31.
- **Toplam bedel ≈ 54.000 İnanç** (14 Ara bedelleri, `data/meta/faith_tree_v1.json`: 47 beş dereceli k × 315, Ö 21 × 400,
  A 14 × 1200, M 43 × 300; önce ≈ 31.000). Dereceler ucuz başlar; anahtar taşlar birkaç koşuluk hedeftir.

Örnek yol: yanma build'i.

| Koşu | İnanç | Alınanlar |
|---|---|---|
| 1 | 80 | Ateş k1 |
| 2 | 150 | Ateş k2 + Tik e1 |
| 3 | 200 | Ateş k3 + Tik e2 |
| 4 | — | **M** Zehir (1. seviye hakkı) |
| 5 | — | Köz Sıçraması |
| 6 | — | Zehir k1–k2 |
| 7 | — | Cehennem ya da Salgın |

Yedi koşuda build'in ana kolu tamam.

## Veri ve kod

- `data/meta/faith_tree_v1.json`. Düğüm alanları:
  - `id`, `kind` (k / Ö / A / M), `cost`, `edges`.
  - `pos` (yörünge yarıçapı, açı yuvası).
  - `effects`: bugünkü `build_mods.gd` / `spec_*.gd` stat anahtarlarıyla.
  - `unlock`: aile, gövde, gövde grubu, tüccar türü, olay grubu, harita öğesi, tavan.
- **Motor:** `scripts/meta/tree_engine.gd` tek ağaç + iki para (İnanç, mekanik hakkı).
- **Göç:** eski Lütuf ve Uzmanlık açılımları M düğümlerine eşlenir; harcanmış puanlar İnanç olarak iade edilir.
- **Görünüm:** `ui/meta_trees_view.gd`. PoE 2 yörünge kümeleri, `SKILL_TREE_V4.md` § 2 yerleşim kuralları. Her
  düğüm: ikon, ad, tek satır etki. Etkiler ailenin rengiyle.
