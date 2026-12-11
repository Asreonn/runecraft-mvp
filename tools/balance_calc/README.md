# RuneCraft koşu v3 denge hesaplayıcısı

Python 3.10+ ve proje verileri yeterli. Varsayılan komut, altı haritanın dalgalarını güncel ölçek ve taze hesapla değerlendirir. Terminalde harita başına ilk ve son dalga, JSON'da 33 dalganın tamamı yer alır.

```bash
python3 tools/balance_calc/run_calc.py --help
python3 tools/balance_calc/run_calc.py
python3 tools/balance_calc/run_calc.py --maps 1,3-6 --tier-add 0 --tier-add 2 \
  --army focused --army crowd --variant both --out tests/artifacts/balance_calc/karsilastirma.json
python3 tools/balance_calc/run_calc.py --maps 6 --hp-growth 1.35 --army hunter \
  --out tests/artifacts/balance_calc/aday.json
python3 tools/balance_calc/run_calc.py --maps 1 --recipe 'fire3{burn:[ice3:freeze]}' \
  --artifact V3S_BLOOD_OATH --out tests/artifacts/balance_calc/asi.json
python3 tools/balance_calc/calibrate.py
python3 tests/python/test_balance_calc.py
```

- **Ölçek.** `actual` güncel kodu, `pre-fix` kaldırılmış tür başına harita üssünü kullanır. `--tier-add` bütün haritalara aynı sayısal kademe adımını uygular. Mühürlerin özel kuralları ve çift dalga ayrı senaryolardır.
- **Ordu.** `focused` en çok 6 Nöbetçi/Ateş, `crowd` en çok 12 Nöbetçi/Ateş, `hunter` en çok 6 Avcı/Elektrik alır. Tam temizleme geliriyle önce gövde, sonra boş kuleye rün, sonra en ucuz birleştirme alınır. Oyun başındaki raf ve G3 sınırı kullanılır. `--grade-cap 4` veya `5` önceden açılmış dereceyi, `--account veteran` yalnız görülmüş düşman havuzunu varsayar.
- **Talep.** EHP, mevcut zırha karşı sıradan vuruşla tüketilecek can ve kalkan hasarıdır. Ordu sayısı ve EHP, 32 sabit Python örneğinin ortalamasıdır. JSON her kampta tür, elit, temel can, hız, zırh ve planlanan çıkış süresini verir.
- **Kapasite.** Kulelerin menzile giren hedeflere karşı tahmini hasarıdır. EHP/kapasite 1'in üzerine çıkınca bu politikanın tahmini hasarı talebin altında kalır. Şampiyon için ayrı tek hedef oranı vardır. Bu oranlar kaçak, kazanma veya kaybetme öngörüsü vermez.
- **Geometri.** Varsayılan `reference`, canlı şerit verisinin ölçülerine dayalı iki örnek yoldur. Arazi ve gerçek tohum yerleşimi için önceden alınmış bir `strip_geometry_raw.json` dosyasını `--geometry` ile verin. JSON seçilen geometriyi belirtir.
- **Reçete.** `--recipe` Python resolver/sim ile tek hedef ve kalabalık ölçümü ekler. Eser seçimi bu ölçüme uygulanır. Senaryo cüzdanı ve ordu oranı yerli rünlü, esersiz karşılaştırma olarak hesaplanır.
- **Dosyalar.** Varsayılan sonuç `results.json`, ölçüm önbelleği `sim_dps.json`. Mekanik, referans kodu veya ölçüm tanımı değişince araç eski önbelleği kullanmaz. `--refresh-sim` seçili ölçümleri yeniden alır. `--write-cache` bütün yerli rün ve derecelerin önbelleğini günceller. `--out` proje içinde kalır.

Denetim, geçmiş ölçümler ve G3/G4 adayları için [Denge hesabı v2](../../docs/research/BALANCE_CALC_V1.md).
