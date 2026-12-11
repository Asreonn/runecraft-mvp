> ARCHIVED 2026-12-11: moved from `docs/reports/SKILL_TREES_V3.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# İki skill tree v3 (ST3) — uygulama raporu (23 Kas 2026)

Kaynak istek: kullanıcı promptu `RuneCraft_Iki_Skill_Tree_Rework_Uygulama_Promptu.md` (23 Kas 01:45) + 02:49 ek isteği
(aura pasifleri beklesin; ağaçta olup oyunda olmayan mekanik kalmasın; seviye sistemi UI'a). Uygulama: etkileşimli Claude
(01:45–02:49), tamamlama + düzeltmeler + rapor: başsız Claude (05:37–). Kararlar `docs/DECISIONS.md` "İki skill tree v3".

## 1. Uygulandı (Implemented)

**Tek kompozisyon, iki ağaç, iki ekonomi** — `ui/meta_trees_view.gd` (merkez; yukarı Uzmanlık, aşağı Lütuf; zoom/pan/klavye,
tooltip, seçili düğüm kartında ver / geri al / tümünü sıfırla / satın al, çakışma ve önizleme satırları). Ana menüdeki
"Lütuf" ve "Uzmanlık" düğmeleri aynı ekranı ilgili yarıya odaklı açar; eski iki ayrı ekran kaldırıldı.

| Ağaç | Veri | Düğüm | Puan | Durum modeli |
|---|---|---:|---:|---|
| Lütuf (aşağı) | `data/meta/grace_v3.json` | 61 (51 satın alınabilir) | 73 | `grace_v3.owned` + `legacy` (kalıcı, iade yok) |
| Uzmanlık (yukarı) | `data/meta/spec_v3.json` | 82 (15 anahtar taş) | 142 (tavan 60) | profil `active_node_ids` (tahsis = durum) |

Üretici: `tools/meta/trees_v3.py` (veri + EN/TR adları, deterministik). Düğüm listesi: `docs/design/skill_trees_v3_nodes.md`
(`tools/meta/trees_v3_doc.py`). Her düğüm tipli veri: id, tree, category, branch, tier, cost, prerequisites (any-of),
excludes, tags, effects, eligibility, ui, migration_key.

**Lütuf dalları:** Rünler 18 (her rün ayrı düğüm; 13 gerçek aile + Rüzgâr gerçek), Kuleler 17 (her gövde ayrı + rarity
basamakları; Legendary erişimi ayrı kalıcı açılım), Özellikler 3 (hedef seçimi, reroll özelliği, 5× hız), Tüccarlar 6
(Rün Taciri başta açık; Kule Mimarı, Kumarbaz, Eser Sahafı ayrı; kaleye katma kapasitesi ayrı), Eserler 16 (eser aileleri /
nadirlik grupları + yuva erişimi). Destek kulesi düğümü yok (oyunda destek kulesi yok).

**Uzmanlık dalları:** Çürüme ve Tik 13, Alan ve Zemin 8, Kontrol ve Eşik 8, Kritik 9, Kule Mimarisi 9, Zincir ve Sekme 7,
Çağrı ve Aşı 7, Mana 4, Tüccar 9, Eser 7. Dışlama grupları: `dot_tempo` (Hızlı / Ağır Çürüme), `crit_way` (Tam Kritik /
Sabit El), `tower_doctrine` (Tek Taç / Sürü Doktrini), `inventory_focus` (Eksiği Gör / Dar Uzmanlık). Türetilmiş kısıtlar (`requires_derived`): ör. Tam Koleksiyon 8 eser
yuvası ister; yuvayı düşüren tahsis/iade reddedilir. Rün havuzu dışlama (Element Saflığı: çağrı rünleri Volkan/Golem/Kovan çıkmaz, +%12 yerli hasar) alt ağaç kilidini silmez, yalnız
koşunun havuzunu daraltır; dışlanan rüne dayanan düğümle iki yönlü çakışma.

**Değiştirici motoru** `scripts/meta/build_mods.gd`: `value = (base + Σflat) × (1 + Σinc) × Π(1 + more)` → `set` → cap;
bağlam filtreleri (gövde, mekanik, rün ailesi, durum, ürün türü). Tooltip metni ve önizleme aynı fonksiyondan
(`scripts/meta/tree_text.gd`). 45 değiştirici türü + 11 etki bayrağının hepsinin çalışma zamanı tüketicisi var
(denetim 23 Kas 05:50; `tests/test_spec_v3_effects.gd` her türü gerçek oyunda ölçer).

**Oyuncu seviyesi** `scripts/meta/progression.gd`: 1 gerçek öldürme = 1 XP (elit/boss bonusu yok — oyunda da yok),
`xp_to_next(L) = round(38,84 · L^1,1)`, her seviye +1 Lütuf puanı, en yüksek seviye 74 = 1 + 73 (alt ağaç %100 açılır).
Settlement run id ile idempotent: kale düşünce / koşu terk edilince / yeni koşu eskisinin yerini alınca kesinleşir;
menüye dönmek ya da çökme koşuyu açık bırakır (Devam). Koşu sonu ekranı kazanılan XP ve seviyeyi gösterir; ana menü
üst plaketinde seviye rozeti + XP çubuğu (ipucu "Seviye N — X / Y öldürme"), Lütuf düğmesinde harcanmamış puan rozeti,
menü açılışında tek seferlik "+N seviye · +N Lütuf puanı" satırı (GLM 5.3, `work/st3_level_ui`).

| Oyuncu modeli | öldürme/koşu | ilk koşuda seviye | tüm Lütuf ağacı (medyan koşu) |
|---|---:|---:|---:|
| acemi | 1965 | 8 | 79 |
| ortalama | 4944 | 8 | 36 |
| usta | 5413 | 11 | 30 |

Kaynak: `docs/research/meta_economy/LEVEL_SIM.md` (`tools/meta/level_sim.py`, gerçek dalga düşman sayıları).

**HRP / Uzmanlık:** bütçe = min(kazanılan HRP, 60). Yatır / iade / tümünü sıfırla ücretsiz ve sınırsız, yalnız koşu
dışında; koşu başında build anlık görüntüsü (`spec_build`), koşu sırasında ağaç salt okunur. İşlemler atomik
(`scripts/meta/tree_engine.gd`: tüm build üzerinden doğrulama, ret nedeni + bağımlıları birlikte iade planı).

**Kritik** (`scripts/crit.gd`, Python ikizi `rules/python/crit.py`): gövde başına `crit_chance` / `crit_mult`
(`data/tower_bodies_v2.json`); zar saldırı oluşturulurken bir kez (`Tower._begin_attack`), snapshot {aid, crit, mult}
sekme / delme / bölünme / zincir / alan / DoT uygulamasına taşınır, hiçbir yerde yeniden atılmaz. Varsayılan yalnız yerli
işlemler (depth 0); aşı (depth ≥ 1) yalnız "Tam Kritik" ile ve yeni zar olmadan. DoT yığını kendi çarpanını saklar
(`stack_mult`, ekleme / yenileme / süre bitimi / ölüm kopyasında korunur), iki kulenin kayıtları ayrı. Kritik yerli
durum süresini az uzatır (eşik, kontrol direnci, soy değişmez). Şans 0–1 arası, çarpan ≥ 1. Yalnız yeni koşularda
(`crit_v1` modifier): eski kayıtlar ve donmuş fixture'lar birebir.

**Tüccar / eser:** reroll hakkı, teklif sabitleme, ürün türü kalite kayması (tüm tüccarlarda o ürün türü), eksikleri /
sahip olunanları öne çıkarma (dışlayıcı), ilk alım indirimi (yüzde), eser grubu filtresi, Legendary kapasitesi, eser gücü
ve şansı, eser yuvası ↔ Legendary takası (Efsane Taşıyıcısı).

**Kayıt göçü** (hesap v1 → v2, bir kez, `st3_migration` raporu): eski Lütuf alımları `legacy` olarak bedava sahip (hiçbir
rün/gövde/yuva geri alınmaz), eski v1 satın alma harcamaları ledger'da iade; eski build kimlikleri `migration_key` ile
eşlenir, geçerli kalanlar tutulur, eşlenemeyen (ör. UT14 → ST8 bekletildi) puan iadesi alır.

## 2. Test edildi (Tested)

| Kontrol | Sonuç |
|---|---|
| Tam Godot (`bash tests/run.sh`, seviye UI birleşiminden sonra, 07:55) | 22067/22068 — tek kırmızı rastgele run id'li istatistik testi, deterministik yapıldı (126/126) |
| Rendered (5 boyut × EN/TR × UI/dünya) | 20/20 PASS (UI 354/354, dünya 108/108) |
| `test_trees_v3` (motor, seviye, settlement yolları, göç, çakışma) | 100/100 |
| `test_meta_level_ui` (menü seviye rozeti, XP çubuğu, Lütuf puan rozeti, tek bildirim; GLM) | 33/33 |
| `test_spec_v3_effects` (her değiştirici türü gerçek oyunda, 1×/3×/5× tutarlılık) | 79/79 |
| `test_crit_v3` (tek zar/sekme, gövde değerleri, yerli/aşı, Tam Kritik, DoT yığını, eşik, kayıt/yükleme) | 37/37 |
| `meta_*` testleri | 674/674 |
| `meta_account` (harita ödül tablosu deterministik) | 126/126 |
| Python `test_trees_v3.py` / `test_crit_v3.py` | 1220/1220 / OK |
| Çekimler (1080p TR) | `tests/artifacts/claude_st3/shots/` (sığdır, Uzmanlık, Lütuf, yakın, çakışma) |

DevMode build telemetrisi: bölüm 4.

## 3. Bilinen sınırlar (Known Limitation)

- Aura pasifleri kullanıcı kararıyla bekliyor: Uzmanlık ağacında aura düğümü yok (ST8 Komuta Merkezi çıkarıldı).
- Seviye eğrisinin acemi için 79 koşu sürmesi ölçülmüş bir varsayıma dayanır ("her 6 Lütuf puanı +1 dalga"); oyuncu
  testleriyle yeniden ayarlanmalı (`level_sim.py --write`).
- QA (Codex luna, `work/claude_st3/REVIEW_NOTES.md`) kapsam açıkları: kritik testleri 4 hedefli sekme+delme birlikteliğini,
  Ateş/Kan yığın karışımını ve hedefi ölmüş bekleyen mermiyi ayrıca sınamıyor; 1×/5× eşdeğerliği yalnız DoT/saldırı
  fixture'ında ölçülüyor (çağrı/alan/aura ayrı kanıtlanmadı). Bulduğu tek hata (kritik zar sayacının kayda yazılmaması)
  düzeltildi (`crit_v3/save_load`).
- Kritik dalı bu ölçümde Sabit El'den zayıf (bölüm 4) — sayılar kullanıcı denge testine bırakıldı.
- Kritik görsel efekti yalnız mevcut vuruş VFX'inin ölçeği; özel `on_critical` rün efektleri bilerek eklenmedi.
- Ağaç ekranında sığdır görünümünde çakışan bazı küçük düğüm adları gizlenir (yakınlaşınca / üzerine gelince görünür).
- Kullanıcı görsel onayı ve gerçek oyun denge testi bekliyor (kullanıcı: "testleri ben yapacağım").

## 4. DevMode build telemetrisi

Gerçek sahne (`tools/sandbox.gd`), 75 sn, 3× hız, kesintisiz düşman akışı, kritik açık; DoT deneyinde 1500 HP (220 HP'de tüm yapılar akışla sınırlı kalıp aynı 192 dps ölçüyordu), diğerlerinde 220 HP. Tek tohum (3) — eğilim gösterir, denge kararı değildir. Ham veri `tests/artifacts/st3_builds/`, rapor `docs/research/meta_economy/BUILD_TELEMETRY.md` (`python3 tools/meta/build_telemetry.py`).

| Deney | Yapı | gerçek dps | taban | oran | kritik / zar | DoT tik |
|---|---|---:|---:|---:|---:|---:|
| `dot_tick` | Tik Ustalığı + Derin Yara + Zehir Baskısı | 622 | 374 | ×1.66 | 23 / 456 | 2034 |
| `dot_rapid` | Hızlı Çürüme anahtar taşı | 721 | 374 | ×1.93 | 29 / 456 | 4487 |
| `dot_heavy` | Ağır Çürüme anahtar taşı | 587 | 374 | ×1.57 | 27 / 455 | 1375 |
| `area_build` | Alan Mimarisi + Uzun İz + Geniş Yıkım | 62 | 49 | ×1.26 | 11 / 187 | 0 |
| `crit_build` | kritik dalı + Tam Kritik | 162 | 154 | ×1.05 | 68 / 325 | 0 |
| `crit_steady` | Sabit El (kritik yok, +%12) | 178 | 154 | ×1.16 | 0 / 326 | 0 |
| `chain_build` | Ek Halka + Sekme Rotası + Fırtına Ağı | 206 | 173 | ×1.19 | 11 / 306 | 0 |
| `crown_few` | Tek Taç: 4 kule | 95 | 52 | ×1.83 | 26 / 368 | 0 |
| `crown_many` | 7 kule, kök yapı | 90 | 52 | ×1.73 | 31 / 646 | 0 |

Okuma: DoT dalı güçlü ve tik hızı gerçekten tik sayısını değiştiriyor (Hızlı Çürüme 4487 tik, Ağır Çürüme 1375); alan ve zincir dalları anlamlı (×1,26 / ×1,19); Tek Taç 4 kuleyle 7 kulelik kök yapıyı geçiyor (amaçlanan takas). **Kritik dalı + Tam Kritik (×1,05), Sabit El'in (×1,16) gerisinde** — bu tohumda; kritik sayıları oyuncu denge testinde (kullanıcı) yeniden ayarlanmalı (`data/tower_bodies_v2.json` gövde değerleri, `tools/meta/trees_v3.py` SC düğümleri). Aşı hariç tutma bu deneylerde 0 (aşısız kuleler).

## 5. Planlanan (Planned)

- Aura kuleleri dalı (aura pasifleri onunla birlikte).
- Destek kuleleri oyuna girince Lütuf erişimi + Uzmanlık dalı (kayıt şeması kategori eklentisini destekliyor).
- Build ön ayarları (preset).
