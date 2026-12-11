# Koşu v3 — Kale mektupları v2 (Claude, 9 Aralık 2026)

Önceki sürüm: `EVENTS.md` (zamanlama, ağırlık, gruplar ve motor türleri aynen sürer). Kullanıcı (9 Ara): "Yok say
seçeneği neden var, Vazgeç var zaten; tek seçenekli şey boş hissettirdi; biraz hikâye verilebilir; seçeneklerin altında
şöyle bir sonuç yaşanabilir, ör. borç al: 2 tur sonra −50 mana; birkaç aşamalı olabilir."

## Kararlar
1. **Hikâye:** her mektupta 1–2 kısa cümle (`story_key`). Eski "tek satır durum, hikâye yok" kuralının yerine geçer.
2. **"Yok say" kartı yok.** X/Esc paneli kapatır, mektup sol üstte bekler. Her olayda en az **2 gerçek seçim** var.
3. **Cevapsız kalırsa:** bazı olayların `silence` etkisi harita sonunda uygulanır ve panelin altında tek satır görünür
   (Pazar Yangını, Çatlak Sur, Adak, Göçük, Kaçakçının İntikamı). Diğerleri sessizce kapanır.
4. **Sonuç satırları veriden:** `scripts/events.gd effect_lines()` her etkiyi tonlu satıra çevirir
   (bedel / kazanç / kayıp / gecikmeli / olası). Kart asla motorun yapmadığı bir şey vaat etmez.
5. **Gecikmeli etkiler** (`delayed`): dalga sayar, haritalar arası sürer, gelince bildirim düşer.
   Örnek: Banker — "+120 mana · 3 dalga sonra: −150 mana"; Lonca — "+2 tezgâh yuvası · 3 dalga sonra: −60 mana".
6. **Çok aşamalı olaylar** (`followup`): seçim, N dalga sonra gelecek bir **aşama mektubu** doğurur. Aşamalar rastgele
   çekilmez (`stage: true`). Şanslı devamlar kartta "Olası: …" diye görünür; olasılık yüzdesi gizlidir (eski karar).

| Olay → seçim | Aşama | Gelir | Aşama seçimleri |
|---|---|---|---|
| Mülteciler → Kapıyı aç | Minnettar Köylüler | 3 dalga sonra | +45 mana · G2 rün |
| Hırsız → Affet | Hırsızın Borcu | 4 dalga sonra | 1 nadir eser · +12 taş |
| Kaçakçı → İhbar et | Kaçakçının İntikamı (olası) | 3 dalga sonra | 30 mana haraç · 3 kale canı ile direnip +6 taş (cevapsız: −3 kale) |
| Kabile Elçisi → İttifak | Kabile Savaşçıları | 2 dalga sonra | 3 G2 saldırgandan biri · +10 taş |
| Firari Asker → Saflarına al | Firarinin Sırrı | 2 dalga sonra | İzini sür (olası: G2 saldırgan / pusu −3 kale) · +15 mana |

## Diğer değişiklikler (seçim → etki)
- Gönüllüler: yemek = bu harita kule fiyat artışı −%8 (eskisi yanlışlıkla +%8'di); ustaları işe al = 3 G1 saldırgandan biri.
- Hasat Şenliği'ne "sade ziyafet" (+2 kale), Taş Ustaları'na "yamalarla yetin" (+2 kale), Çatlak Sur'a "destek kirişi",
  Kervan'a "su ver" (2 dalga sonra +25 mana), Simyacı'ya "deneyi finanse et" (olası +8 taş), Kehanet'e "halka duyur",
  Kutsal Ateş'e "külü topla", Arınma'ya "kanla arın", Kristal Damarı, Göçük'e "tüneli kapat", Kararsız Rün'e "parçala",
  Kan Bedeli'ne "manayla pazarlık" (seçilebilir G2), Lanetli Hazine'ye "mührü kır" (olası eser ya da yalnız lanet),
  Kan Ayini'ne "sembolik ayin" (3 kale canı → 3 nadir eserden biri).

## Kaynak ve test
- Tek kaynak: `tools/events_v2_build.py` (veri + TR/EN metin; metinler kilitli `tools/locale_put.py` ile yazılır).
- Motor: `scripts/events.gd` (`delayed`, `followup`, `silence`, `timers()`, `panel_view()`, `effect_lines()`).
- Panel çizimi: `PLAYTEST_2026-12-09.md` D7 (Neon A8).
- Test: `tests/test_events_v3.gd` (619 kontrol: aşama gelişi, gecikmeli borç, cevapsız sonuç, panel satırları, aşamalar
  rastgele çekilmez).
