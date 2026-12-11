# Koşu v3 denge hesabı v2

10 Aralık 2026. `actual` kolu, tür istatistiklerini harita 1 ile hesaplayan güncel kodu izler. `pre-fix` eski harita üssünün etkisini aynı ordu, cüzdan ve yerleşim varsayımlarıyla incelemek için tutuldu. Başlık v2, bağlantıların kullandığı dosya adı v1 olarak kaldı. [Düşman canı kararı](../DECISIONS.md#run-v3-düşman-canı-tek-ölçek-10-aralık-2026)

## Hesap ve ölçüm

- 33 dalganın başlangıç ordusunu, Python'daki ortak `camp_threat.director_wave` ile 32 sabit tohum üzerinde örnekler. Kamp ve açılış şablonları harita boyunca aynı kalır. Godot'un şablon seçen hash'i yerine sabit Python seçimleri kullanılır. Bütçe, refakat, tür tavanları ve S/A kısıtları aynı çekiliş yordamından gelir.
- EHP, zırh aşmayan bir vuruş için `(can + kalkan) / (1 − zırh)`. Şampiyon ve elit çarpanları cana uygulanır. Beklenen öldürme geliri tür ve elit durumuna bağlıdır. Cüzdan, gerçek kasa gövde fiyatı ve taze hesabın G3 sınırıyla, tam temizleme varsayımı altında yürütülür.
- Kapasite, sim.py ile ölçülen menzil içi DPS'nin yol üzerindeki tahmini kullanım süresiyle çarpımıdır. Örnek şerit kullanır. Bir kulenin eşzamanlı iki kampa ateş süresi bir kez sayılır. Şampiyon için ayrıca tüm ilgili kulelerin ona ayrıldığı tek hedef kapasitesi gösterilir.
- Lütuf ve İnanç terimleri farklı hesapları gösterir. 160 öldürme eski XP eğrisinde L4 ve üç Lütuf puanı eder. Koşu v3 açılışlarını İnanç Ağacı belirler. Örnek M2 sonuna kadar tam temizlik yaklaşık 209 öldürme, 324 İnanç ve iki İnanç seviyesi verir. Koşu arası yeni mekanik üst sınırı bir.
- Geçmiş Godot laboratuvarındaki yedi G3 rünün 21 satırından Fire/25 düşman ile ortak DPS katsayısı denendi. Diğer 20 satırda medyan mutlak hata %12,92 → %12,84, en büyük hata yaklaşık %39,5 → %31,1. Bazı satırlar belirgin biçimde kötüleşti. Farklı tarihlere ve koşullara genellenemeyen katsayı koşu v3 hesabına taşınmadı. [Geçmiş Godot DPS ölçümü](vnext_balance/BALANCE_SIMS.md)

## Öneri adayı

Varsayılan referans şeridi, taze hesap, M6D6. Oran EHP / kapasite, parantez içinde şampiyonun ayrı tek hedef oranı.

| HP büyümesi / derece sınırı | Beklenen EHP | 6 Nöbetçi / Ateş | 12 Nöbetçi / Ateş |
|---|---:|---:|---:|
| 1,55 / G3 | 18.642 | 4,52 (3,29) | 2,68 (1,82) |
| 1,35 / G3 | 8.138 | 1,97 (1,44) | 1,17 (0,79) |
| 1,55 / G4 | 18.642 | 1,76 (1,72) | 2,68 (1,82) |
| 1,35 / G4 | 8.138 | 0,77 (0,75) | 1,17 (0,79) |

1,35 adayı son dalga talebini %56,35 azaltıyor. G3 sınırında iki ordu için de 1'in üstünde kalan toplam oran, G4 senaryosunda ise 6 kule için 1'in altına iniyor. Değişiklik öneri olarak duruyor. Gerçek harita, gerçek desteğin etkin süresi, aşılı ordu ve kaçaklar için eşlenmiş koşu v3 ölçümü gerekiyor.

## BA18 ile ilişki

`tools/balance_model.py` klasik kampanyanın ölçülmüş D değerleri ve W13–30 aralığında botlardan öğrenilen K kapasitesiyle `ln D − 4 ln n` sorusunu yanıtlar. Koşu v3'te 5–6 dalga ve farklı ekonomi vardır. Bu araç ilk ordu yükü, cüzdan ve seçili kule politikasını hesaplar. BA18 katalog verisini ve K'yı kendi halinde tutar. [BA18 modeli ve ölçümleri](balance_v1/BALANCE_MODEL.md)

## Yeniden üretim

```bash
python3 tools/balance_calc/run_calc.py --maps 1,6 --army focused --army crowd --variant both
python3 tools/balance_calc/run_calc.py --maps 6 --army focused --army crowd --hp-growth 1.35
python3 tools/balance_calc/run_calc.py --maps 6 --army focused --army crowd --hp-growth 1.35 --grade-cap 4
python3 tools/balance_calc/calibrate.py
python3 tests/python/test_balance_calc.py
```

Eski v1 raporu çift HP ölçeğini ilk kez gösterdi. Eski raporun ordu oranlarının yerini bu sürümün kapsamı açıkça belirtilmiş tahminleri aldı. [Komutlar ve çıktı alanları](../../tools/balance_calc/README.md)

## Ek · 10 Aralık akşamı uygulanan öneriler

- `tier.hp_growth` 1,55 → 1,35 oyuna uygulandı. M6 tablosu artık bu değerle: odaklı 6 kule son dalga oranı 1,97,
  kalabalık 12 kule 1,17 (M1–M4 dalgaları ≤ 1). G4 erişimiyle odaklı ordu 0,77.
- Kale kulesi fiyatı tek kaynak: koşu v3 tahsilatı artık katalog fiyatı. `model.paid_body_price` katalog teklifini
  döndürür, eski yollar fiyatı `roads_body_price` (klasik koşu / tarihsel karşılaştırma) olarak kaldı. Testler 39/39.
