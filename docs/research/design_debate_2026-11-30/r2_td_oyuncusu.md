<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# TUR 2 — RuneCraft Oyuncu Deneyimi: Son Kararlar

---

## S1. Duraklatma Tuşu
**Katılıyorum:** **denge_analisti** (sınırlı bütçe 60–90 sn/koşu + build fazında serbest).  
**İtiraz:** *eleştirmen* "sınırsız kalsın" — `game.gd:602` `time_mult=0` simülasyonu tam durdurur; dalga içinde "planla → uygula" gerilimi kalkar. *roguelike_tasarimci* 60 sn sabit çok düşük; erişilebilirlik için 90 sn üst sınır daha güvenli.  
**Yeni öneri:** `pause_budget_s = 90`; build fazında (`wave_state=="build"`) tüketmez. HUD'da "⏸ 1:30" sayacı. Ölç: koşu başına pause sayısı, dalga içi pause süresi, leak oranı.

---

## S2. Harita Uzunluğu
**Katılıyorum:** **roguelike_tasarimci** + **denge_analisti** (kamp sayısı 6→4, toplam 20 dalga).  
**İtiraz:** *eleştirmen* "30 dalga kalsın" — `enemy_camps.gd:63` `last_wave()=camps.size()*5`; 6 kamp = 30 dalga ≈ 35–45 dk. Decision 17 pace sonrası DPS benzer ama dalga süresi uzadı; meta ödüller (HRP, Grace) harita başına veriliyor, 30 dalga sonra sonraki haritaya geçiş yorucu.  
**Yeni öneri:** Büyük dünya `entry.stages` 4 kampla (20 dalga). Klasik 1 kamp (5 dalga) korunsun. Ölç: koşu süresi (dk), G4/G5 rün oranı, HRP alma hızı.

---

## S3. Kule Yerleşimi / Satış İadesi
**Katılıyorum:** **eleştirmen** (iade %50→%30 + **kule taşıma 10 mana/taş maliyetli**).  
**İtiraz:** *denge_analisti* "iade düşürme, menzil +1 ver" — `rune_mechanics_v1.json:20` `tower_range_tiles=4.0` zaten; high-ground +1 var (Decision 9). Menzil +1 early-game'i kolaylatır, power creep. *roguelike_tasarimci* %25 iade + mesafe bonusu — UI karmaşıklığı.  
**Yeni öneri:** `tower_sell_refund = 0.3`; sürükle-bırak taşıma modu (1 hücre = 10 mana). Ölç: koşu başına satış sayısı, ortalama kule ömrü, taş birikimi.

---

## S4. Rün Fiyatları (Dalga Başında Sıfırlama)
**Katılıyorum:** **denge_analisti** + **eleştirmen** (hayır, tam sıfırlama yapma; `decay_keep=0.5` kalsın, `growth=1.09→1.07`).  
**İtiraz:** *roguelike_tasarimci* "her dalga k=0" — `economy.gd:51-58` yarılama zaten 3–4 dalgada nötrleşme sağlıyor. Tam sıfırlama "her dalga G1 spam" dominant stratejisi yapar; combine fee (10→13→17…) ekonomisini bozar.  
**Yeni öneri:** `rune_price_growth = 1.07` (max_mult 2.5 korunsun). Ölç: rün türü başına alım, G4/G5 oranı, mana/taşı oranı.

---

## S5. Rün Birleştirme / Dükkânda Hazır Rün
**Katılıyorum:** **denge_analisti** (sadece **G2** dükkânda, fiyat = 2×G1 + 10 fee = **90 mana**; G3+ yok).  
**İtiraz:** *eleştirmen* G3 de satılsın (143 mana) — combine fee kümülatif (G2:10, G3:13, G4:17…); G3 dükkânda olursa manuel combine %80+ düşer, mana havuzu (fee akışı) boşalır. *roguelike_tasarimci* "toplam mana maliyeti" formülü belirsiz.  
**Yeni öneri:** Merchant pool'a `grade:2` weight 12% ekle; fiyat sabit 90 mana (growth uygulanmaz). Ölç: combine sayısı/koşu, dükkândan G2 alım oranı, rün çeşitlilik entropisi.

---

## S6. Diğer 3 Oynanış Sorunu (Kanıtla Seçilenler)

| # | Sorun | Kanıt | Neden Seçildi |
|---|-------|-------|---------------|
| 1 | **Kule fiyat cap çelişkisi** | `rune_mechanics_v1.json:609` `tower_price_max_mult: 80.0` vs `economy.gd:68` `min(pow(1.5^n), 80)` → 10. kulede ~305 taş; Decision 84 "cap 5× (40 taş)" notuyla çelişiyor. `docs/research/freemodel_reports_2026-11-30/economy.md` wave 10'da 443 taş birikimi rapor edilmiş. | Sayısal çelişki, taş havuzu patlaması kök nedeni. |
| 2 | **Taş havuzu taşması / harcama yeri yok** | Başlangıç 18 taş (`rune_mechanics_v1.json:589-593`), kule maliyeti growth 1.5 → wave 10'da 400+ taş birikiyor (yukarı rapor). Armory 12 slot, paketler taşlı; late-game'de taş "ölü para". | Ekonomi dengesizliğinin en görülebilir sonucu. |
| 3 | **Scout wisp maliyeti vs ödülü dengesiz** | `world_v1.json:13` `mana_per_tile: 2.0`; `start_reveal_radius: 7.5`. 6 kamp × ~15 tile = ~180 tile × 2 = **360 mana** (büyük dünya). Erken oyun mana/sn ≈ 2.5 + kill ~8 → 360 mana = **3–4 dk pasif bekleme**. Ödüller (tüccar, eser) bu maliyeti karşılamıyor. | Fog of war mekanizması "içeride kalıyor", keşif progression kırık. |

**Kanıtsız iddialar işaretlendi:**
- *roguelike_tasarimci* S6.2 "Mana ekonomisi menzile 5× bağımlılık" — Decision 163-164 "Placement matters ~5×" referansı var ama **hangi dosya/satır** ölçüm yapıldığı belirtilmemiş.
- *denge_analisti* S6.3 "Rün envanteri 24 slot doluyor" — `shop_v1.json:185-188` `inventory.size: 24` doğru ama "30-35 dalgada doluyor" claim'i için koşu verisi / log referansı yok.
