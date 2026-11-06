# Faz 2 — 19 turun kapsamlı analizi (Claude, 2026-11-06)

Kaynak: `work/balance_p2` içindeki ölçülmüş **238 kampanya** (32 klasör; bütün adaylar ve tabanlar), araç
`tools/phase2_analysis.py`, ham özet `phase2_analysis.json`. Hiçbir oyun sayısı değişmedi. Bu bir **analizdir**;
yeni aday 20c'nin sonucu ayrıca ölçülecek.

## Ana bulgu: sorun büyük ölçüde değiştirdiğimiz sayılarda değil, yapıda

1. **Botların savunma gücü neredeyse aynı.** Aynı aday + aynı tohumda, savunma gücü vekili (grade + aşı):
   uzman/ortalama W15–W20'de **1,00–1,03** (medyan), harcama oranı 1,05. Uzman başta **daha zayıf** (W5 0,57, W10 0,70)
   çünkü derin tarif için para biriktiriyor. Acemi/ortalama başta ~0,9, W20'de 0,71 (3–4 kule eksik). Bütün botlar parasının
   %80–97'sini harcıyor. Kör test oyuncusu ise M1 W15'te 8.394 manayla öldü → bot "acemi", gerçek acemiden çok daha verimli.
2. **Düşman canı dalga başına ~%35–50 büyüyor** (taban 1,22/dalga × sayı × tür artışı; boss dalgaları ×2–4). Bu büyümede
   güç oranı R yalnız ln R / ln 1,4 dalga kazandırır: R = 1,3 → **bir dalgadan az**. Bu yüzden bir sayıyı değiştirmek üç profili
   **birlikte** kaydırıyor; birbirinden ayırmıyor. Ölüm dalgasıyla en güçlü ilişki dalga başına HP büyümesinde (r ≈ −0,6 … −0,7);
   harcama, kule sayısı ve grade ile ilişki zayıf ya da aday karışıklığından ters.
3. **Çöküş bir uçurum.** Botlar 29 dalga 20/20 can ve sıfır kaçakla oynayıp kaleyi 1–2 dalgada kaybediyor (19, ortalama
   tohum 3: W29'da 7, W30'da 13 kaçak). Kale canı kademeli bir kaynak gibi çalışmıyor.
4. **Ölümler birkaç "duvar" dalgada toplanıyor.** 143 ölümün **%48'i boss dalgalarında** (şans %20); yalnız M1 W30'da 31,
   W25'te 17, W6'da (kamp 2'nin ilk hızlı akını) 19 ölüm. Bütün profiller aynı duvara çarpınca ayrışma oluşmuyor.
5. **Tohumdan tohuma zorluk farkı büyük.** v2'de tehdit bütçesi ±%10 tutuyor ama etkin can %9–68 (17'de ort. %11,6, en çok %40)
   değişiyor: tehdit puanları dayanıklılığı yansıtmıyor.

Sonuç: §0 hedefi (acemi K2–3, ortalama M1 sonu, uzman M2) profiller arasında **~15'er dalgalık** ayrım istiyor; bugünkü büyüme ve
bot farkıyla bu ancak şansla oluşuyor. 19 şimdiye kadarki en iyi sonuç (acemi 1/5, ortalama 1/5, **uzman 5/5**, sıra 5/5 = 7/15).

## Ne yapılmalı (öneri)

- **Büyümeyi düzleştir, zorluğu kamp basamaklarına taşı** → Claude adayı **20c** (ölçülecek): `hp_growth` 1,22 → 1,15, tür başına
  kamp artışları yükseltildi; kamp 6 sonu 19 ile aynı, kamp 2–5 ×1,3–1,6 daha zor, kamp içi dalga artışı daha az. Amaç: acemi kamp
  2–3'te zorlansın, kale canı kademeli erisin, verim farkı birikerek ayrışsın.
- **Tehdit puanlarını etkin candan kalibre et** (tohum farkını daralt).
- **Sayı dışı, bot politikası:** profilleri gerçekten farklılaştır (acemi parasını boşa/ geç harcar, karşı strateji kurmaz; ortalama
  sabit tarif; uzman gelen dalgaya karşı kurar, erken rezerv yüzünden aç kalmaz). Bugün zorluk "botlara göre" ayarlanıyor ve botlar
  birbirine çok benziyor.
- Uzun vadede: harita 2 W1'in çok kolay başlaması (M1 W30 ≈ 2,3 M etkin can → M2 W1 ≈ 40) ilk yarıyı boşa harcıyor; ayrıca bak.

## Sınırlar

- Güç vekili kaba (grade ve aşı düğümü sayısı); gerçek savaş gücü değil.
- Erken durdurma, acemiyi kamp 4'te ve ortalamayı M1 sonunda kesiyor: o koşularda nerede öleceğimizi bilmiyoruz (sağ sansür).
- Farklı adaylar farklı bot sürümleriyle ölçüldü (V4–V8); karşılaştırmalar yön gösterir, kesin A/B değildir.
