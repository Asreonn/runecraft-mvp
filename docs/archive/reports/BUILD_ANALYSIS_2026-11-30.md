> ARCHIVED 2026-12-11: moved from `docs/reports/BUILD_ANALYSIS_2026-11-30.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Kullanıcı build analizi — 30 Kasım 2026

Kaynak: kullanıcının kayıtları (`user://autosave/map1_wave014…018.json`, koşu `run-1795991516-b398fd1c`, tohum
24562) ve önceki koşunun kaydı (`runecraft_last_run.json`, 28 Kas, 21. dalgada düştü). Sayılar oyunun kendi hasar
defterinden (`damage.run`); dalga başına değer = ardışık iki otomatik kaydın farkı. Kayıt oyunda sorunsuz yükleniyor
(`tools/save_load_probe.gd`: dalga 18, 2 kule, kale 14/20).

## Kurulan buildler (30 Kas koşusu)

| Kule | Gövde | Son rün | 18. dalga hasarı | Pay |
|---|---|---|---|---|
| tid 1 | Avcı G3 | `electric5{chain:[fire5:ember_splash{ember_splash:[meteor4:meteor_strike]}], overload:[ice4:freeze], fork_arc:[poison5!:poison_tick]}` | 51 354 (69 öldürme) | %98,7 |
| tid 0 | Nöbetçi G1 | `ice4{chill:[fire4:ember_splash]}` | 674 (1 öldürme) | %1,3 |

Rün değişimleri: 14. dalgada tid 1 = fire5, tid 0 = poison5!; 15'te tid 1 → poison5! (dalga içinde electric5 + aşı
denendi), tid 0 → ice4; 16'da tid 0 boş kaldı (o dalga 0 hasar); 17'den itibaren yukarıdaki son hal.

## Ne kadar işe yaradı (18. dalga, tid 1)

| Parça | Hasar | Pay | Not |
|---|---|---|---|
| `fork_arc` ← poison5! (zehir tiki) | 43 656 | %85 | Asıl taşıyıcı. Çatallanan her ark zehir uyguluyor; 50 286 yayılma kaydı. |
| electric5 kendi (chain + fork + hit + charge) | 5 959 | %11,6 | |
| `chain` ← fire5 (kor sıçraması) | 1 148 | %2,2 | Hasar **elektrik** sayılıyor: aşı davranışı taşır, elementi konaktan alır (DECISIONS "Mode A"). |
| ember_splash ← meteor4 (3. kat) | 591 | %1,2 | Derin aşı neredeyse etkisiz: 4. derece bir rün harcandı, %1 getirdi. |
| `overload` ← ice4 (dondurma) | 0 hasar | — | Kontrol olarak çalışıyor: dalga başına 30 dondurma / 29 sn, 195 soğuk. |

- Güç: 17–18. dalgalarda kale hiç can kaybetmedi; build yeterli. Fakat %20 boşa hasar var (10 112 overkill,
  çoğu ölmekte olan hedeflerdeki zehir).
- İstenen ile olan: zincir → kor → meteor zinciri kurulmuş görünüyor ama hasarın %3,4'ü bu daldan geliyor.
  Build pratikte "elektrik çatalı ile zehir yayan kule"ye dönüşmüş. Ateş ve meteor kısmı görsel olarak var, sayıda yok.
- Önceki koşu (28 Kas) da aynı deseni gösteriyor: en güçlü iki kule elektrik zinciriyle zehir/elektrik yayıyor
  (186 984 ve 115 448), saf ateş/buz kulesi 20 021'de kaldı.

## Bulunan hatalar (düzeltildi)

1. **Kayıt yüklenemedi** — Ana menüdeki "Devam" yalnız elle kaydı (`runecraft_save.json`) okuyordu. O dosyada
   24 Kas'ta biten eski koşu vardı, bu yüzden düğme kapalıydı; canlı koşu yalnız otomatik kayıtlardaydı.
   Düzeltme: Devam en yeni oynanabilir koşuyu (elle kayıt + otomatik kayıtlar) seçiyor (`ui/meta_menu.gd`, test).
2. **Rün değiştirince ipucu hatası (13 kez)** — İpucunun "son dalga olay sayısı" satırı kulenin önceki rününün
   yetenek adlarını yeni rünün içinde arıyordu (`rune_lib._lookup` iddiası). Düzeltme: yalnız mevcut rünün yetenekleri
   (`ui/hud_tooltip.gd`, test).
3. Kapanan panelde bırakılan buton → `get_viewport() null` motor hatası. Düzeltme: ağaç dışındaysa hover sayılmaz
   (`ui/ui_primitives.gd`).

## Denge bulguları (karar bekliyor, değiştirilmedi)

- **Zehir yayma baskın**: iki koşuda da en güçlü parça, elektrik yayıcının (chain/fork) taşıdığı zehir. Tek aşı tüm
  hasarın %85'i. Yayıcı üzerinden zehir uygulamaya baskı normalizasyonu yeterince etki etmiyor olabilir.
- **Derin aşılar zayıf**: 3. katmandaki meteor4 %1 getiriyor. Oyuncu bunu bilmeden yüksek dereceli rün harcıyor.
- **Element mirası görünmüyor**: ateş aşısı elektrik hasarı veriyor. Kural tutarlı ama arayüzde hiç anlatılmıyor
  (oyuncunun "fire G5'i bir rüne asınca ne olacağını anlamıyorum" şikâyetinin kaynağı). Metin yeniden yazımında
  birinci öncelik (TEXT-V2 görevi).
