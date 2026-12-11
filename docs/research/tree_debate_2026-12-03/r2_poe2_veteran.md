<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# TUR 2 — Değerlendirme ve Yeni Öneriler

---

## Q1 — PoE2 Ağacı Nasıl Okunur, Ne Kopyalanmalı?

**Katılıyorum:** **ui_ux_designer** — en doğru dosya:satır kanıtlarıyla.
- `trees_v3.py:420` `anchor = tier in ("notable","keystone") or len(kids)!=1` → **her notable bir wheel merkezi** oluyor; PoE2'de **her 2-3 notable'da bir ana wheel** var.
- `ORBIT = 92.0` (satır 405) ve `step = 215.0` (satır 553) — yay çapı ve halka aralığı sabit, PoE2 uyumlu.
- Mevcut **17 spec + 20 grace = 37 wheel** (JSON `wheels` dizileri) — PoE2 yoğunluğuna göre **fazla wheel**, az stone.

**İtiraz ederim (roguelike_designer):** "yüzlerce node" iddiası **kanıtsız** — bizde toplam 155 (84+71), PoE2 ~1300. "Çok sıkı olabilir" söylemi ölçüsüz.

**İtiraz ederim (critic):** `SKILL_TREE_V4.md` **dosya yok** (404), satır referansları uydurma. `progression_v1.json` 1-225 aralığı da doğrulanmamış.

**Yeni öneri:** `anchor` kuralını değiştir: **sadece `keystone` + dallanma noktaları (`len(kids)!=1`) wheel merkezi olsun**; notable'lar **orbit taşı** olarak kalacak. Bu wheel sayısını 37 → ~25'ye indirir, PoE2 "az wheel, çok stone" oranına yaklaştırır.

---

## Q2 — Genel Yapı: Trunk/Bough/Twig vs Web vs Hybrid

**Katılıyorum:** **ui_ux_designer** — hibrit yapı zaten kodda var ve doğru.
- `trees_v3.py:552-553` `up=True` (Spec yukarı) / `up=False` (Grace aşağı), `span=(6,174)` / `(8,172)` — **tek kök (S00/G00 paylaşımlı), yarım düzlemler**.
- `meta_trees_view.gd:257-277` `focus_half` ile yarım ağaç kadreleme.
- `BRIDGES` 10 bağlantı (satır 310-311) — **uzun dashed**, PoE2'de **komşu wheel'ler aynı yayda komşu slot** (paylaşılan orbit).

**İtiraz ederim (roguelike_designer):** "çemberin ortasında bir öneki" — PoE2'de wheel merkezi **her zaman notable/keystone DEĞİL**, dallanma noktası da olabilir (`len(kids)!=1`). Mevcut kod bunu zaten yapıyor (satır 420).

**İtiraz ederim (critic):** "kök kökü (trunk) ile 10 kategoriye entry node" — **yok**. `layout_wheels` kökten **doğrudan her sectörün ilk wheel'ine** gider (satır 459-460), trunk yok.

**Yeni öneri:** Trunk **ekleme**; mevcut `layout_wheels` zaten "kısa spoke → wheel" yapıyor. Sadece **BRIDGES'i sil**, yerine **komşu wheel çiftlerinin orbit slotını paylaşmasını** sağla (satır 492-498 `face` açısı hesaplaması zaten buna uygun).

---

## Q3 — 10 İnce Zincir Yeniden Yapılandırma (Sadece Mevcut Stat)

**Katılıyorum:** **ui_ux_designer** — duplicate tespitleri **dosya:satır** ile kanıtlı:
- `SC1` (satır 1346) + `SC3` (satır 1418) = **her ikisi `crit_chance flat 0.03`**
- `ST1` (satır 1681) `damage inc 0.06` + `ST6` (satır 1868) `attack_speed inc 0.06` — farklı stat ama **aynı zincirde tekrarlı small**
- `SK1` (1043) + `SK2` (1079) = **her ikisi `status_duration inc 0.08`**
- `SD1` (223) + `SD4` (334) = **her ikisi `damage inc 0.08 dot=True`**

**İtiraz ederim (roguelike_designer):** "`spec_effects.gd`/`build_mods.gd` içinde zaten tanımlı" — **hangi satır?** Kanıt yok. Yeni small stone eklerken **effect ID çakışmamalı** (generic `fx()` kullanılır, `spec_effects.gd` yok).

**İtiraz ederim (critic):** "10 kategoride 2-3 wheel" — **kategori sayısı 10**, wheel sayısı **sektör başına 1-2** (JSON `wheels` dizisi: dot 4, area 2, control 2, crit 0, towers 2, chain 2, graft 1, mana 1, merchant 1, artifacts 1 = 16). "Her kategoride 2-3 wheel" **mevcut veriyle çelişir**.

**Yeni öneri (somut, mevcut statlarla):**

| Eski Zincir | İşlem | Yeni Yapı (wheel merkezleri bold) |
|---|---|---|
| `dot`: SD1→SD2→**SD3**→SD4→**SD5**→SD6/SD7 | SD1+SD4 merge → **SD1m** (damage inc 0.16 dot) | **SD1m**→SD2→**SD3**→**SD5**→SD6/SD7 (+1 small: `dot_duration inc 0.06`) |
| `crit`: SC1→SC2→SC3→**SC4**/SC5→SC6/SC7→**SC8**/SC9 | SC1+SC3 merge → **SC1m** (crit_chance flat 0.06) | **SC1m**→SC2→**SC4**/SC5→SC6/SC7→**SC8**/SC9 |
| `control`: SK1→SK2→**SK3**→**SK4**→**SK5** | SK1+SK2 merge → **SK1m** (status_duration inc 0.16) | **SK1m**→**SK3**→**SK4**→**SK5** (+1 small: `threshold_reduce flat 1` split) |
| `towers`: ST1→ST2→ST3→**ST4**/ST5→ST6→**ST9**/ST10 | ST1+ST6 merge (damage/attack_speed ayrı) — **merge etme**, ST6'ı ST4/ST5 sonrası small bırak | ST1→ST2→ST3→**ST4**/ST5→**ST6**→**ST9**/ST10 |

**Save geçerliliği:** `migration_key` dizisine **eski id'leri ekle** (ör. `SD1m` → `migration_key: ["U01", "SD1", "SD4"]`). `tree_engine.gd:refund_all_on_migration()` zaten bu diziyi okur.

---

## Q4 — Okunabilirlik Kuralları (Etiket, Boyut, Renk, Çizgi, Zoom)

**Katılıyorum (kısmen):** **ui_ux_designer** — **boyut çakışması** tespiti doğru:
- `trees_v3.py:340` `RADIUS = {"small": 17.0, "notable": 25.0, "keystone": 40.0}` (data)
- `meta_trees_view.gd:28` `R_TIER = {"small": 15.0, "notable": 21.0, "keystone": 28.0}` (draw) — **tek kaynak olmalı**.

**İtiraz ederim (roguelike_designer):** "26px/44px/64px" — **hiçbir dosyada yok**. Kanıtsız.

**İtiraz ederim (critic):** "Eczar/Nunito bold 16px" — **font isimleri kodda yok** (`style.gd` içinde, `meta_trees_view.gd` S.font("medium") kullanıyor).

**Yeni öneri (test edilebilir, koddan çıkarıldı):**

| Zoom | Gösterilenler | Boyut (data=draw) | Etiket | Çizgi |
|---|---|---|---|---|
| **Fit (≈0.6)** | Sadece wheel halkaları + keystone büyük sekizgen | small 17→**10px floor**, notable 25→**14px**, keystone 40→**22px** | **Yok** | Wheel orbit arc (α=0.22), trunk altın |
| **Mid (0.7–1.2)** | Keystone + notable ikon/ isim | ×1.0–1.6 | **Keystone ≥0.7**, Notable ≥0.95 (mevcut satır 665) | Aktif altın, available rune, kapalı gri |
| **Close (≥1.3)** | Tüm stone isimleri | ×1.6 cap | **Tümü** (satır 663) | Hover vurgulu, exclusive rozet |

**Renk çakışması düzeltmesi:** `SEC_COL` (satır 29-32) — `dot` ve `runes` aynı `#E0773A`, `towers` ve `towers_g` aynı `#C9C3D0`. **Her branch benzersiz renk** (15 branch → 15 renk, 4px grid tonlaması).

---

## Q5 — Uygulayıcı Kontrol Listesi (Somut, Test Edilebilir)

**Katılıyorum:** **ui_ux_designer** listesi en tam, `test_skill_tree_layout.gd` ile eşleşen maddelerle.

**İtiraz ederim (hepsi):** Test dosyası **eski layout'ı test ediyor**:
- Satır 18: `layout == "v5_regions"` — **yok**, şu an `"v6_wheels"` (trees_v3.py:403, spec_v3.json:7).
- Satır 9: `R = {"small": 17.0, "notable": 25.0, "keystone": 40.0}` — **data RADIUS** ile uyumlu ama **draw R_TIER** (15/21/28) ile **çelişir**.
- Satır 57: TR sayı formatı `+%25` — **yanlış**, `tree_text.gd` `_pct` `+%25` değil `+25%` üretir (virgül ondalık için `_dec` kullanılır).

**Yeni kontrol listesi (güncellenmiş, `test_skill_tree_layout.gd` yaması için):**

```gdscript
# 1. Layout versiyonu
t.check(STree.data("spec").layout == "v6_wheels" and STree.data("grace").layout == "v6_wheels",
    "both trees use v6_wheels layout")

# 2. Node–node gap ≥ radii_sum + 10 (data RADIUS kullan)
var R = {"small": 17.0, "notable": 25.0, "keystone": 40.0}
# ... mevcut döngü aynen, R_TIER değil R kullan

# 3. Keystone sayısı ≥ 10 (spec) + ≥ 4 (grace) — PoE2 rim yoğunluğu
var spec_ks = STree.nodes("spec").count(n -> str(n.tier) == "keystone")
var grace_ks = STree.nodes("grace").count(n -> int(n.tier) >= 3)
t.check(spec_ks >= 10 and grace_ks >= 4, "keystone count sufficient")

# 4. Wheel sayısı 20–30 arası (her sectör/branch 1-2 wheel)
var spec_wheels = STree.data("spec").wheels.size()
var grace_wheels = STree.data("grace").wheels.size()
t.check(spec_wheels >= 20 and spec_wheels <= 30, "spec wheels 20-30")
t.check(grace_wheels >= 10 and grace_wheels <= 20, "grace wheels 10-20")

# 5. BRIDGES yalnız hover/active'de çiziliyor (meta_trees_view.gd:621-625)
# Manuel görsel kontrol: fit zoom'da köprü çizgisi GÖRÜNMEZ

# 6. Exclusive rozet, dashed çizgi YOK (meta_trees_view.gd:848-856)
# Her excludes grubu için rozet var mı? (kodda var)

# 7. Etiket pill sığdırma (satır 677-680) — font.get_string_size + 14px padding
# Otomatik: _hits_any(lr.grow(3), taken) == false

# 8. Sayı formatı tek formatter (tree_text.gd _pct/_dec)
T.load_lang("tr"); t.check(TT._pct(0.25) == "+25%" and TT._dec(1.5, 2) == "1,50", "TR format")
T.load_lang("en"); t.check(TT._pct(0.25) == "+25%" and TT._dec(1.5, 2) == "1.50", "EN format")

# 9. Toplam maliyet / cap sabit
t.check(sum(n.cost for n in STree.nodes("spec")) == 145, "spec total cost 145 HRP")
t.check(Prog.data().spec.points_cap == 60, "HRP cap 60")

# 10. trees_v3.py --check yeşil + python parity
# CI: bash tests/run.sh && bash tests/python/run.sh
```

---

## Özet: Fikrim Değişenler

| Konu | Eski (Tur 1) | Yeni (kanıtla) |
|---|---|---|
| Wheel merkezi kuralı | "Her notable wheel" | **Sadece keystone + dallanma noktası** (`len(kids)!=1`) |
| Trunk var mı? | "Trunk öner" | **Yok, gerekmez** — `layout_wheels` zaten spoke→wheel yapıyor |
| BRIDGES | "Gizle" | **Sil, orbit paylaşımına çevir** (kod zaten `face` açısı hesaplıyor) |
| Boyut kaynağı | "Draw R_TIER kullan" | **Data RADIUS (17/25/40) tek kaynak**, draw floor sadece zoom clamp |
| Test dosyası | "Mevcut test yeterli" | **Test v5_regions bekliyor, v6_wheels için yamalı** |

**Kanıtsız iddiaları işaretledim:** roguelike_designer pixel boyutları, critic SKILL_TREE_V4.md satırları, progression_v1.json aralığı.
