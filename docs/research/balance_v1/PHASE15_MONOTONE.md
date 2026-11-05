# RuneCraft — Monotone Analizi (picked_plus_hit modu)

`work/balance_v15/repo/tests/artifacts/balance_v15/monotone.json` dosyasındaki 5 "advanced monotonicity" düşüşü (drop) incelenmiştir. Her düşüş için: tarif, hasar/mana düşüşü, en çok değişen istatistik, ablasyon sonuçları, neden sınıflandırması ve oyuncu algısı özetlenmiştir.

---

## Düşüş 1
**Tarif:** `fire3{fire_hit:[ice5:frost_nova]}`  
**Yeteneğe eklenen:** fire_hit (ateş isabeti) → ice5:frost_nova (çevreyi dondurma)  
**Hasar düşüşü:** %21.85 (1314.89 → 1027.55) | **Mana düşüşü:** %0

### En çok değişen istatistikler (before → after)
| İstatistik | Before | After | Değişim |
|------------|--------|-------|---------|
| `by_cause.trail` | 1072.96 | 197.23 | **−81.6%** |
| `fields.fire_trail` | 28 | 5 | **−82.1%** |
| `frozen` | 0 | 12 | +12 |
| `nova_frozen` | 0 | 15 | +15 |
| `freeze_immune` | 0 | 11 | +11 |

### Ablasyon sonuçları (after = 1027.55 baz alınır)
| Ablasyon | Hasar | Düşüş etkisi |
|----------|-------|--------------|
| `large_event_budget` | 1027.55 | Değişiklik yok |
| `no_added_wet` | 1027.55 | Değişiklik yok |
| **`no_added_control`** | **1929.57** | **Düşüş tamamen kalkar, hasar before değerini (1314.89) geçer** |
| `no_added_push` | 1027.55 | Değişiklik yok |

### Neden sınıflandırması
**Gerçek mekanik (kasten tasarlanmış takas)** — `frost_nova` yeteneği `cold` (soğuk) status uygular, bu da düşmanları dondurur. Donmuş düşmanlar hareket etmediği için `fire_trail` (ateş izi) bırakmazlar. Trail hasarı %81 oranında düşer. Bu, dondurma kontrolü kazandırırken trail hasarını kaybetmek anlamına gelir.

### Oyuncu algısı
**Adil takas (fair trade-off)** — Oyuncu "çevreyi dondurma" (nova) kazandığında, donma kontrolü alır ama ateş izi hasarını kaybeder. Bu, elementler arası etkileşimin (buz ateşi susturur) doğal bir sonucudur.

---

## Düşüş 2
**Tarif:** `fire3{burn:[ice5:frost_nova]}`  
**Yeteneğe eklenen:** burn (yanma) → ice5:frost_nova  
**Hasar düşüşü:** %18.08 (1314.89 → 1077.22) | **Mana düşüşü:** %0

### En çok değişen istatistikler
| İstatistik | Before | After | Değişim |
|------------|--------|-------|---------|
| `by_cause.trail` | 1072.96 | 481.25 | **−55.1%** |
| `fields.fire_trail` | 28 | 6 | **−78.6%** |
| `frozen` | 0 | 25 | +25 |
| `nova_frozen` | 0 | 40 | +40 |
| `freeze_immune` | 0 | 26 | +26 |

### Ablasyon sonuçları (after = 1077.22)
| Ablasyon | Hasar | Düşüş etkisi |
|----------|-------|--------------|
| `large_event_budget` | 1077.22 | Değişiklik yok |
| `no_added_wet` | 1077.22 | Değişiklik yok |
| **`no_added_control`** | **1868.10** | **Düşüş kalkar, hasar before değerini geçer** |
| `no_added_push` | 1077.22 | Değişiklik yok |

### Neden sınıflandırması
**Gerçek mekanik** — Aynı mekanizma: `frost_nova` → `cold` → donma → trail yürümesi durur. Burn yeteneği yanma statusu verir; donma yanma süresini kısaltmaz ama düşmanı hareketsiz eder, bu da trail tetiklenmesini engeller.

### Oyuncu algısı
**Adil takas** — Yanma (DoT) + dondurma (kontrol) kombinasyonu trail hasarını azaltır ama yanma hasarı (burn_tick: 84 → 58) kısmen korunur.

---

## Düşüş 3
**Tarif:** `fire3{fire_hit:[fire1,ice5:frost_nova]}`  
**Yeteneğe eklenen:** fire_hit (zaten fire1 graftlı) → ice5:frost_nova  
**Hasar düşüşü:** %21.57 (1332.17 → 1044.83) | **Mana düşüşü:** %0

### En çok değişen istatistikler
| İstatistik | Before | After | Değişim |
|------------|--------|-------|---------|
| `by_cause.trail` | 1072.96 | 197.23 | **−81.6%** |
| `fields.fire_trail` | 28 | 5 | **−82.1%** |
| `frozen` | 0 | 12 | +12 |
| `nova_frozen` | 0 | 15 | +15 |
| `freeze_immune` | 0 | 11 | +11 |

### Ablasyon sonuçları (after = 1044.83)
| Ablasyon | Hasar | Düşüş etkisi |
|----------|-------|--------------|
| `large_event_budget` | 1044.83 | Değişiklik yok |
| `no_added_wet` | 1044.83 | Değişiklik yok |
| **`no_added_control`** | **1946.85** | **Düşüş kalkar, hasar before değerini geçer** |
| `no_added_push` | 1044.83 | Değişiklik yok |

### Neden sınıflandırması
**Gerçek mekanik** — Düşüş 1 ile aynı mekanizma. Fire1 graftı hasarı biraz artırır (1314 → 1332) ama frost_nova eklendiğinde trail hasarının %81'i yine kaybedilir.

### Oyuncu algısı
**Adil takas** — İkinci graft (frost_nova) güçlü bir kontrol (nova dondurma) verir, trail kaybı beklenen bir maliyettir.

---

## Düşüş 4
**Tarif:** `fire3{fire_hit:[fire1],burn:[ice5:frost_nova]}`  
**Yeteneğe eklenen:** burn → ice5:frost_nova (fire_hit zaten fire1 graftlı)  
**Hasar düşüşü:** %17.84 (1332.17 → 1094.50) | **Mana düşüşü:** %0

### En çok değişen istatistikler
| İstatistik | Before | After | Değişim |
|------------|--------|-------|---------|
| `by_cause.trail` | 1072.96 | 481.25 | **−55.1%** |
| `fields.fire_trail` | 28 | 6 | **−78.6%** |
| `frozen` | 0 | 25 | +25 |
| `nova_frozen` | 0 | 40 | +40 |
| `freeze_immune` | 0 | 26 | +26 |

### Ablasyon sonuçları (after = 1094.50)
| Ablasyon | Hasar | Düşüş etkisi |
|----------|-------|--------------|
| `large_event_budget` | 1094.50 | Değişiklik yok |
| `no_added_wet` | 1094.50 | Değişiklik yok |
| **`no_added_control`** | **1885.38** | **Düşüş kalkar, hasar before değerini geçer** |
| `no_added_push` | 1094.50 | Değişiklik yok |

### Neden sınıflandırması
**Gerçek mekanik** — Düşüş 2 ile aynı. Burn graftına frost_nova eklendiğinde yanma statusu veren mermiler aynı zamanda çevre dondurur; donma trail'i engeller.

### Oyuncu algısı
**Adil takas** — Çift graft (fire_hit→fire1, burn→frost_nova) güçlü bir kombinasyon; trail kaybı kontrol kazancıyla dengelenir.

---

## Düşüş 5
**Tarif:** `fire3{fire_hit:[ice5:frost_nova],burn:[electric3{chain:[ice1]}]}`  
**Yeteneğe eklenen:** fire_hit → ice5:frost_nova (burn zaten electric3 chain graftlı)  
**Hasar düşüşü:** %16.75 (3137.23 → 2611.71) | **Mana düşüşü:** %0

### En çok değişen istatistikler
| İstatistik | Before | After | Değişim |
|------------|--------|-------|---------|
| `by_cause.trail` | 1270.19 | 954.62 | **−24.8%** |
| `fields.fire_trail` | 93 | 28 | **−69.9%** |
| `hops.chain` | 32 | 12 | **−62.5%** |
| `spread_status` | 32 | 12 | **−62.5%** |
| `frozen` | 0 | 12 | +12 |
| `nova_frozen` | 0 | 15 | +15 |
| `freeze_immune` | 0 | 11 | +11 |

### Ablasyon sonuçları (after = 2611.71)
| Ablasyon | Hasar | Düşüş etkisi |
|----------|-------|--------------|
| `large_event_budget` | 2611.71 | Değişiklik yok |
| `no_added_wet` | 2611.71 | Değişiklik yok |
| **`no_added_control`** | **3751.90** | **Düşüş kalkar, hasar before değerini (3137.23) çok geçer** |
| `no_added_push` | 2611.71 | Değişiklik yok |

### Neden sınıflandırması
**Gerçek mekanik (bileşik etki)** — İki ayrı mekanizma birden:
1. **Trail kaybı:** Frost_nova → donma → trail yürüme engellenir (trail %25, field %70 düşer).
2. **Chain kaybı:** Donmuş düşmanlar zincir (chain) transferi için geçerli hedef olmaz; `hops` 32→12, `spread_status` 32→12 düşer. Electric3 chain yeteneği donmuş hedefleri atlayamaz.

Base hasarı zaten çok yüksek (3137) çünkü electric3 chain + fire trail + burn tick bir arada çalışıyor. Frost_nova eklendiğinde her iki ikincil hasar kaynağı da (trail + chain) baskılanır.

### Oyuncu algısı
**Adil takas (ancak hissedilir etki daha büyük)** — Yüzde düşüş %16.7 gibi görünse de, mutlak hasar kaybı 525 birim. Oyuncu "nova dondurma" kazandığında hem trail hem chain hasarını kaybeder. Bu, dondurmanın hem hareketi hem de zincir yayılımını engellemesi sonucu doğal bir cezadır.

---

## Özet Tablo

| # | Tarif | Hasar Düşüşü | En Çok Etkilenen | Ablasyon Çözümü | Neden Sınıfı | Oyuncu Algısı |
|---|-------|--------------|------------------|-----------------|--------------|---------------|
| 1 | `fire3{fire_hit:[ice5:frost_nova]}` | %21.85 | trail −81.6%, field −82% | `no_added_control` | Gerçek mekanik (donma→trail engelleme) | Adil takas |
| 2 | `fire3{burn:[ice5:frost_nova]}` | %18.08 | trail −55.1%, field −79% | `no_added_control` | Gerçek mekanik | Adil takas |
| 3 | `fire3{fire_hit:[fire1,ice5:frost_nova]}` | %21.57 | trail −81.6%, field −82% | `no_added_control` | Gerçek mekanik | Adil takas |
| 4 | `fire3{fire_hit:[fire1],burn:[ice5:frost_nova]}` | %17.84 | trail −55.1%, field −79% | `no_added_control` | Gerçek mekanik | Adil takas |
| 5 | `fire3{fire_hit:[ice5:frost_nova],burn:[electric3{chain:[ice1]}]}` | %16.75 | trail −24.8%, field −70%, chain −62.5% | `no_added_control` | Gerçek mekanik (bileşik: trail + chain) | Adil takas (ancak mutlak kayıp büyük) |

---

## 3 Öneri

1. **Belgeleme / İpucu:** `frost_nova` (ice5) graftı alan ateş/elektrik binaları için tooltip/eşya açıklamasına **"Dondurma, ateş izini ve zincir yayılımı engeller"** notu eklenebilir. Bu, oyuncunun "neden hasar düştü?" sorusunu kendi cevaplamasını sağlar.

2. **Görsel geri bildirim:** Donmuş düşmanların üzerinde "trail durdu" / "zincir koptu" gösteren bir VFX (ör. buz kristalleri + sönük trail) eklenirse, takas hissedilir ve stratejik derinlik artar.

3. **Dengeleme seçeneği (ileride):** Eğer bu takas çok sert gelirse, `frost_nova` graft export'una `trail_dps_modifier: 0.5` gibi bir parametre eklenerek donma sırasında trail hasarının tamamen sıfırlanması yerine azaltılması sağlanabilir. Mevcut durumda `no_added_control` ablasyonu hasarı **before değerinin üzerne** çıkarıyor (ör. Düşüş 1: 1314 → 1929), yani donma sadece trail'i engellemiyor, event budget'ını da tüketiyor. Bu ikinci etki (budget tüketimi) istenmeyen bir yan etki olabilir — ayrı bir inceleme konusudur.