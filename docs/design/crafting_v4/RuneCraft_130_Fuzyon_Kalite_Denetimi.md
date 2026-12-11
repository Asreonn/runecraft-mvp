# RuneCraft 130 Füzyon — Kalite Denetimi / Karar Özeti
> **SUPERSEDED IN PART:** V4 modes are implemented (`scripts/rune_modes.gd`); K-V4-09 amended 24 Nov for status ops (DECISIONS). Poison G3 (`heal_suppression`) rows were renamed to corrosion on 9 Dec. Historical findings below are kept as recorded.

**Denetlenen:** Orijinal 130 kombinasyon / 65 yetenek. **Sonuç:** 130 benzersiz yönlü eşleşme var, 130 benzersiz mekanik yok.

- 65/65 yetenek kapsanmış, her biri 2 farklı konak ile sınanmış.
- 47 satır ilk taramada semantik yakın-tekrar; 19 satır önkoşul/ankraj/eşik bakımından belirsiz olarak işaretlendi (kümeler çakışıyor).
- 95 metin revize, 54 davranışın ciddi mekanik ayrımı yeniden tanımlandı.
- 102 adet `operatör sınıfı × konak olay sınıfı` imzası var. Bu kaba sınıflandırmadır, gerçek oyun içi test metriği değil.

## Karar gerektiren kritik riskler

1. **F083 vs F105:** Crater Impact ve Ground Slam ikisi de Bounce üstünde alan vuruşuna dönüşüyor. İkincide yalnız grounded hedef / yere temas önerisi var; özgünlük için bu ayrım kabul edilmeli veya başka gerçek mekanik bulunmalı.
2. **F019 vs F084 vs F093:** Zehir tick üstünde Frost Ring / Crater Impact / Splash aynı sonucu veriyordu. Büyüyen dış halka, dolu anlık disk ve dar sıçrama olarak ayrıldı.
3. **F037 vs F127:** Contagion, kalan statü yığınlarını taşır; Mana Echo, yeni hedefte yeniden işaret oluşturur. Bunlar kodda farklı olmak zorunda.
4. **F025/F026/F117/F118:** Target-link / relay işaretleri kaynak/target grafı olmadan çalışamaz. Kod en azından lokal mark ağı ya da anlamlı bir fallback sağlamalı.
5. **F077/F078:** Rupture için donor Blood'un kendi bleed/intensity etkisini kopyalamak yasak. Grafted Rupture kendi `valid_event_counter` tutabilir.
6. **F059/F087:** Düşmana tekrar eden kontrol uygulanırken mevcut kontrol direncinin etkili olduğu ve tek kaynakla perma-stun olmadığı kanıtlanmalı.
7. **F001–F130 G1 sınıfı:** G1 yetenek kimliği ile item'in gerçek grade'i aynı değil; farklı kaynak item G2/G3/G4 davranışları korunmalı.
8. **F098:** Bir alanın her frame'de yeni Freeze sayması kolaylıkla kalıcı kilit yaratır. Gerçek `field_enter/tick` kimliği ve zamanlama ayrı tutulmalı.

## Üretime geçme şartları

- Veri kaynaklarında element/status, operatör, geometry, temporal delivery, trigger semantics, host payload açık.
- Her satır için bir kaynak tarif, expected event trace ve failure oracle oluşturulmuş.
- Üç crafting türü (G1, G2–G5, aynı aileden hazırlanmış tam aktarım) korunuyor.
- Pair-specific `if/else` kullanılmıyor.
- Çift hasar, çift kaynak, katlanan alan ve sonsuz lineage hataları özel QA testlerinde engelleniyor.

**Dikkat:** Yeni ayrıştırma kurallarının bir bölümü eski oyunda mevcut değil; üst tarafta belirtilen ilke kararları verilmeden otomatik uygulanmış sayılmamalı.
