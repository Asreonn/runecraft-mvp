# VN3 — Uygulama planı ve Faz 0 denetimi (Claude, 2026-11-18)
> **SUPERSEDED IN PART — 19 Kas.** K1: kulenin kendi temel atışı yoktur; gövde hasarı `rune_mult` olur, rünsüz kule ateş etmez (`DECISIONS.md`, VN3 K1 değişikliği). K8 para birimi: V1 rün tekleri mana ile kalır; V2 tekleri N8 kuruyla taş olur (`DECISIONS.md`, QOL-N). Bu dosya VN3 tasarım kaydı olarak kalır; K1/K8 metinlerinden uygulama yapılmaz.

Kaynak spesifikasyonlar (değiştirilmeden kullanılır): `RuneCraft_Kule_Govdeleri_Kodeksi_V2.md`,
`RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md` (bu klasörde). Kullanıcının VN3 görev metni ek kararları verir;
bu dosya mevcut kodla fark analizini, mimari kararları ve iş sırasını tutar. Durum takibi `TODO.md` "VN3".

## 1. Mevcut sistem (Faz 0 denetimi, kanıt: dosya:satır)

| Alan | Bugün | V2 farkı |
|---|---|---|
| Kule sınıfı | `data/towers_v1.json` 6 sınıf (sharpshooter, volley, siege, nova, focus, trapper); `shape` + `attack`/`power` çarpanı. Gövde **kendi hasarı yok**, rünün olayını çarpar (`scripts/tower.gd:185-196 attack_speed/power_mult`, `:254 root_ctx`). Rünsüz kule ateş etmez (`tower.gd:274`). | 14 gövde, her birinin G1 hasarı + APS, gövdeye özel G1–G5 çarpanları, rünsüz de temel atış. |
| Nadirlik | Kulede `rarity` rastgele roll (common…legendary = grade 1–5, slot sayısı, attack/power aralığı roll) `towers.gd roll_rarity/roll_stats`. | `base_rarity` gövde türünün **sabit** özelliği; G ayrı ve bağımsız. Stat roll'u yok. |
| Pasifler | 10 pasif (`towers_v1.json passives`), slotlar rarity'den; combat'a gömülü: momentum (`tower.gd:186,277`), echo (`root_ctx`), blood_oath (`power_mult/on_kill`), harvest, chain_master, expanse, swift_decay, lingering, breaking_point, soul_tether. Referans sayısı: scripts+ui ≈ 230, testler ≈ 230 (`test_towers.gd` 64, `test_passive_v1/v2`, `test_v8`, `run_ui.gd`). Kayıt: `save_system.gd` (28 ref), `rune_store.gd` (26). | Pasif sistemi tamamen kalkar; mekanik gövdenin kendisidir. |
| Cephanelik | `armory` gövde + pasif, `rune_store.gd put_armory/combine_armory`; kayıt v7+ (`save_system.gd` VERSION 11). | Pasif kalkar; aynı `body_id` + aynı G birleşimi → G+1 (rün aktarımı atomik). |
| Tüccarlar | `data/merchants_v1.json` 6 arketip (castle, tower_smith, runesmith, charm_seller, pack_trader, artifact_keeper), kaleye katılma (`merchants.gd recruit/_join`, 48 taş), finite consignment, paket emaneti `confirm_pack`; paket boyları small 2→1 / large 4→1 / mega 4→2 (`data/shop_v1.json`). Rün tekleri **mana**, gövde/paket **taş**. | 4 tüccar (Rün Taciri, Kule Mimarı, Eser Sahafı, Kumarbaz), L1–L5 + `merchant_rarity`, 8 paket formatı, `pack_rarity`, ortak `roll_quality`, Kumarbaz boş paket. Tüm alışveriş **Mana Taşı**. |
| Kilit/unlock | Yok (yalnız envanter yuvası `inv_unlocked`, kamp `unlock` dalga sayısı). 13 rün ailesi hep açık; derinlik sınırsız. | Merkezi unlock servisi: başlangıçta Ateş/Su/Elektrik/Buz, 1 aşı katmanı, eserler ve Legendary gövde kilitli. |
| Telemetri | `combat.gd:562` `tower.<tid>` hasar sayacı; `stats` içinde `real.*`, `dmg.*`, `tick.*`, `graft_*`; dev sim (balance_sims) kaynak dökümü. | HUD hasar paneli (dalga/koşu, ilk 3/6), Ekstra Detaylar (rün/aşı/gövde/DoT/overkill/kill). |
| Denge simleri | `tools/vnext/balance_sims.gd:134` nötr kule (`sharpshooter`, common, `{}` roll = çarpansız). | Nötr gövde korunur → VN2 rün tabanı kıyaslanabilir kalır; gövde simleri ayrı arm. |

## 2. Mimari kararlar (VN3-K, uygulanan; çelişki çıkarsa en güvenli çözüm + rapor)

- **K1 Tek saldırı zamanlayıcısı, tek hasar kredisi.** Gövde temel atışı her saldırıda **ayrı bir yük** olarak aynı
  olayda gider: `body_hit = base_damage[body] × dmg_mult[body][G]` (fiziksel, kaynak `body`), rünün olayı
  (`hit_ops`) aynı saldırıda kendi gücüyle çalışır. Rün hasarı gövde hasarıyla **çarpılmaz**; ikisi ayrı kaynak
  olarak sayılır (`tower_id`, `body_id`, `rune_id`, `graft_source`). Saldırı periyodu =
  `(rune attack_s / reference 1.5) / APS_body(G)` → rünün göreli ritmi korunur, gövde hızı belirleyici olur.
  Rünsüz kule yalnız gövde atışı yapar. Çağırıcı rünler (volkan/golem/kovan/meteor) kendi teslimatını korur;
  gövde temel atışı ayrı zamanlayıcıda yalnız gövde yükü olarak sürer.
- **K2 Gövde mekaniği olay dönüştürücüdür, pasif değildir.** Sekme/Prizma/Delici/Çan/Ritim/Cellat/Avcı tüm
  olayı (gövde + rün) değiştirir; rünün kendi aşı ağacı aynen çalışır. Sekme/Çan/Hasat zinciri mevcut
  `ctx` soy (lineage) ve pressure korumalarından geçer; yankı yankı doğurmaz, ölüm dalgası ölüm dalgası doğurmaz.
- **K3 Destek katkısı ayrı muhasebe.** İşaretçi (+alınan hasar) ve Rezonans (APS aurası) kendi doğrudan
  hasarına eklenmez; `support.<tid>` olarak ayrıca ölçülür (ek hasar = taban hasar × bonus payı).
- **K4 Nötr gövde.** Denge simleri ve eski fixtures için `body_id = ""` nötr gövde (çarpansız, temel atış yok)
  kalır; gerçek oyunda her kule bir gövdedir.
- **K5 Göç (kayıt v12).** Eski sınıf → gövde: sharpshooter→Avcı, focus→Avcı, volley→Prizma, nova→Prizma,
  siege→Nöbetçi, trapper→Tuzakçı. Eski `rarity.grade` (1–5) → gövde G. Gövde `base_rarity` türden gelir
  (eski rarity değil). Pasifler (soketli + cephanelik + paket emaneti) silinmez, **Mana Taşı iadesine**
  çevrilir: iade = pasifin veri fiyatı (`passive_pack_mana`/taş eşdeğeri, belirlenimci) ve göç raporu bir kez
  gösterilir. Kilitli aileye ait sahip olunan rünler **korunur** (kilit yalnız yeni üretimi keser).
- **K6 Unlock servisi.** `data/unlocks_v1.json` + `scripts/unlocks.gd`: `rune_families`, `bodies`,
  `artifacts`, `max_graft_depth`, `rarity_access`, `odds_bonus`, açık uçlu `flags`. Tüm üreticiler (tüccar,
  paket, kumar, yapı ödülü, kamp ödülü, drop) yalnız `Unlocks.filter_pool()` üzerinden aday alır. Geliştirici
  Modu tümünü açabilir; normal akış asla otomatik açmaz. Yeni içerik açılınca havuz genişlemesini sınırlamak
  için havuz başına `pool_cap`/ağırlık normalizasyonu (aile sayısı arttıkça tek aile olasılığı düşmesin diye
  "odak aileler" ağırlığı) servis içinde tutulur.
- **K7 Derinlik kilidi** craft tablosunda uygulanır (`max_graft_depth` 1); kayıttaki mevcut derin rünler
  çalışmaya devam eder, yeni derin aşı engellenir (veri kaybı yok).
- **K8 Para birimi.** Tüccar alışverişi yalnız Mana Taşı; mana şişesi craft/aşı/birleştirme. Bugün mana ile
  satılan rün tekleri taşa geçer; dönüşüm kuru gerçek gelir ölçümüyle (Faz 4) belirlenir, rastgele değil.

## 3. Fazlar ve bağımlılıklar

Faz 0 (bu dosya) → Faz 1 veri (gövdeler + unlock) → Faz 2 combat/crafting/göç → Faz 3 roll_quality + filtre →
Faz 4 tüccarlar → Faz 5 UI (tüccar, kart, HUD hasar, Ekstra Detaylar) → Faz 6 görsel G1–G5 + VFX denetimi →
Faz 7 dalga/ödül analizi → Faz 8 tam regresyon/denge. Bağımsız paralel işler: Monte Carlo odds aracı (Faz 3
spesifikasyonundan, kod bağımsız), pasif referans envanteri (salt okuma), locale anahtarları, HUD hasar paneli
veri modeli (telemetri mevcut).

## 4. Delegasyon (opencode GLM / ds; work/<task>/ kopyaları, dosya kapsamı ayrık)

| Görev | Ajan | Kapsam |
|---|---|---|
| `tools/vn3/odds_mc.py` roll_quality + paket/kumar Monte Carlo (spec §3, §6) | GLM | yeni dosya + `tests/python/test_vn3_odds.py` |
| Pasif referans envanteri ve kaldırma listesi (salt okuma rapor) | GLM | yalnız rapor |
| Locale EN/TR: 14 gövde adı/mekanik cümlesi, tüccar/paket metinleri | GLM | `scripts/locale/*.json` (Faz 5 öncesi, tek oturum) |
| Mimari, combat entegrasyonu, ekonomi algoritması, göç, birleştirme, inceleme | Claude | — |
