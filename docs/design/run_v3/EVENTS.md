# Koşu v3 — kale olayları, sıfırdan (Claude, 7 Aralık 2026)
> **SUPERSEDED IN PART — 9 Ara.** §1 akış EVENTS_V2 ile değişti (kısa hikâye satırı var, "yok say" kartı yok, ≥2 gerçek seçenek; `DECISIONS.md` olay v2 bölümü). §2 motor/türler `scripts/events.gd`yi anlatmaya devam eder — kullanmadan önce EVENTS_V2 ile doğrula.

Ana plan: `docs/design/RUN_V3_MASTER_PLAN.md`.

**Kullanıcı (K19, K31):** "Düğüm değil; Slay the Spire mekaniği gibi ama farklı. Harita başına bir ya da iki tane
kaleden bildirim gelir, olay adı altında tıklarız: şehirde şöyle bir şey yaşandı, ne tepki vereceksin; ya da
rahipler adak istiyor." Olaylar yeni oynanış döngüsüne göre tamamen baştan yapılır.

## 1. Akış

**Zamanlama:**
- Normal haritada 1. olay W2 temizlenince, 2. olay (% 60, tohumlu) W3 temizlenince gelir.
- Boss haritasında tek olay, W3 temizlenince.

**Bildirim:**
- HUD'da kale simgesinin yanında bir **mühürlü mektup** belirir: hafif sallanma, kısa ses.
- Savaş başlayınca mektup soluklaşır ama kalır.
- Olay yalnız hazırlıkta açılır.

**Panel:**
- Başlık + tek cümlelik durum + 2–3 seçim kartı.
- Kartta bedel solda, sonuç sağda, sayıyla. Kumar kartında olası sonuçlar ikon sırası hâlinde görünür; ağırlıklar
  gizli.

**Süre:**
- Olay harita sonuna kadar bekler. Cevaplanmazsa kartlardan "yok say" uygulanır; her olayda bir "yok say" vardır.

**Tekrar:**
- Aynı koşuda aynı olay tekrar gelmez.
- Hesapta görülen olaylar sayılır; koleksiyon ekranı sonra.

**Ağırlık:**
- Oyuncunun açık ailelerinden ya da sahip olduğu eserlerin ekseninden birini besleyen olay × 2 olasıdır.
- Olay grupları ağaçla açılır: Şehir, Ticaret ve Askerî başta açık; Tapınak, Maden ve Kan M düğümüyle.

**Metin:** açıklama ve hikâye satırı yok. Durum cümlesi tek satır, kararı anlatır.

## 2. Motor

`data/events_v1.json`; kod yalnız genel efekt ve koşul türlerini bilir (`scripts/events.gd`). Karar paneli
`ui/structure_decision.gd` arketiplerinden türetilir.

**Bedel türleri:**
- `mana`, `stones`, `castle_hp`.
- `artifact_sacrifice` (oyuncu seçer).
- `next_map_mult` (bir sonraki haritada bir eksen × k).

**Efekt türleri:**
- Para ve kale: `mana`, `stones`, `castle_hp`, `castle_max_hp_run`.
- Eser: `artifact_offer` (n kart, nadirlik), `artifact_swap`.
- Eşya: `rune` (aile kuralı, derece), `body` (rol, derece), `pack` (boy).
- Çarşı: `catalogue_line`, `catalogue_capacity`.
- Bu harita: `map_buff` (eksen, çarpan, harita sayısı), `map_element` (bu haritaya öğe ekle).
- Sonraki harita: `next_map_mult`, `seal_preview`.
- Diğer: `faith`, `graft_coupon`, `curse` (görünür, 2 harita), `wave_preview` (sonraki 2 dalga).

**Koşul türleri:**
- `biome`, `map_kind`.
- `has_family`, `has_artifact_axis`.
- `castle_hp_below`, `mana_at_least`, `stones_at_least`.
- `tier_at_least`.

**Kumar:** `gamble: [{w, effects}]`, sonuç kümesi ikonla gösterilir.

## 3. Katalog (30)

### Şehir (başta açık)
| Olay | Durum | Kartlar |
|---|---|---|
| Pazar Yangını | Çarşıda yangın çıktı. | 40 mana: söndür → çarşıya + 1 kalıcı satır · 8 taş: yalnız tezgâhları kurtar → + 1 gövde paketi · Yok say: sonraki harita mana × 0,9 |
| Mülteciler | Surun önünde bir köy halkı bekliyor. | Kabul: − 30 mana, kale bu harita + 4 can · Gönder: + 4 taş |
| Hırsız | Hazineden çalan biri yakalandı. | Cezalandır: 3 ortak eserden biri · Affet: sonraki gezgin tüccar − % 25 · Yok say |
| Festival | Halk şenlik istiyor. | 50 mana: bu harita öldürme manası × 1,3 · Yok say |
| Taş Ustaları | Lonca sur için taş istiyor. | 8 taş: kale azami canı + 3 (koşu boyu) · Yok say |
| Kalabalık Meydan | Gönüllüler kule yapmak istiyor. | 30 mana: bu harita kule fiyat büyümesi × 1,08 · Yok say |

### Ticaret (başta açık)
| Olay | Durum | Kartlar |
|---|---|---|
| Kaçakçı | Kapıda mühürsüz sandıklar. | 12 taş: mega paket (% 20 lanetli kart) · 6 taş: büyük paket · Yok say |
| Lonca Teklifi | Tüccarlar loncası yer istiyor. | 10 taş: çarşı kapasitesi + 2 · Yok say |
| Kervan | Yabancı bir kervan kapıda. | 30 mana, kumar: G3 rün · nadir eser · 15 taş · boş sandık · Yok say |
| Kabile Elçisi | Bir kabile gövde satıyor. | Taşla 3 gövdeden biri (satır fiyatı × 0,8) · Yok say |
| Simyacı | Bir simyacı takas öneriyor. | Bu harita mana ↔ taş takası 10 : 1 (iki yönde) · Yok say |
| Borç | Bir banker faizle mana veriyor. | Şimdi + 120 mana, sonraki harita − 150 · Yok say |

### Askerî (başta açık)
| Olay | Durum | Kartlar |
|---|---|---|
| Gözcü Raporu | Öncüler bir şey gördü. | Sonraki 2 dalganın içeriği görünür ve çift dalga ödülü + % 10 · Yok say |
| Firari Asker | Düşman safından bir asker kaçtı. | 20 mana: sonraki dalganın şampiyonu × 0,8 canla gelir · Yok say |
| Sur Onarımı | Batı suru çatladı. | 25 mana: kale + 5 can (bu harita) · Yok say: kale − 2 can |
| Silah Deposu | Eski bir depo bulundu. | 1 G2 saldırgan gövde (rastgele, görünür 3'ten) · + 30 mana |

### Tapınak (M ile açılır)
| Olay | Durum | Kartlar |
|---|---|---|
| Adak | Rahipler adak istiyor. | Bir eser feda et → 3 nadir / destansı eserden biri · 60 mana → bu harita rün gücü × 1,1 · Reddet: kale − 2 can |
| Kehanet | Kâhin bir sonraki yolu görüyor. | Sonraki Mühür seçiminde + 1 seçenek ve İnanç × 1,25 · Yok say |
| Kutsal Ateş | Tapınak ateşi sönmek üzere. | (Ateş açıksa) 1 yanma aşı kuponu · 40 mana: bu harita yanma × 1,2 · Yok say |
| Arınma | Rahipler lanet kaldırabilir. | 40 mana: bir laneti kaldır · Yok say (yalnız lanet varsa gelir) |
| Dua | Halk zafer için dua ediyor. | + % 20 İnanç bu harita · + 1 kale canı |

### Maden (M ile açılır)
| Olay | Durum | Kartlar |
|---|---|---|
| Derin Yarık | Madenciler bir yarık buldu. | 1–3 kat in: her katın ödülü (taş, rün, eser) ve riski (kale − 2 / − 3 / − 4) görünür; istenen katta dur · Yok say |
| Kristal Damarı | Mana kristali çıktı. | 5 taş: bu haritaya bir mana kristali öğesi · + 5 taş |
| Göçük | Maden çöktü, işçiler mahsur. | 30 mana: kurtar → + 1 gövde paketi · Yok say: sonraki harita taş × 0,8 |

### Rün (başta açık)
| Olay | Durum | Kartlar |
|---|---|---|
| Rün Ustası | Bir usta iki tarif gösteriyor. | 2 hazır aşı paketinden biri; tarifler tam görünür (eski rün taşı) |
| Unutulmuş Tarif | Kütüphanede eski bir defter. | Sonraki haritada ilk 2 aşı ücretsiz · + 40 mana |
| Kararsız Rün | Bir rün titriyor. | Bir rün + 1 derece; o rünün kulesi bu harita × 0,85 hız · Yok say |

### Kan (M ile açılır)
| Olay | Durum | Kartlar |
|---|---|---|
| Kan Bedeli | Bir büyücü güç karşılığı kan istiyor. | Kale − 3 can → G3 rün (açık aileden, seçilir) · Reddet |
| Lanetli Hazine | Mühürlü bir sandık fısıldıyor. | Nadir eser + görünür bir lanet (2 harita) · Reddet |
| Kan Ayini | Kale avlusunda kurban taşı. | Kale azami canı − 4 (koşu boyu) → destansı eser teklifi (3'ten 1) · Reddet |

Lanetler: `BALANCE.md` § 6. Olay ve paket dışında lanet kaynağı yok (K26).

## 4. Testler

- Her efekt ve koşul türü için birim testi.
- "Yok say" varsayılanı harita sonunda uygulanıyor mu.
- Aynı olay koşuda tekrar gelmiyor mu.
- Kumar sonuç kümesi görünüyor mu.
- Olay yalnız hazırlıkta açılıyor mu.
- `run_v3` kaydet / yükle (bekleyen olay korunur).
