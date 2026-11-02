# Deneyleri yeniden çalıştırma

Her oyun girdisi `.json`, sonucu aynı ada ait `.out.json` dosyasıdır. Sonuç tam girdi/spec bilgisini içerir. `e000_user_combo` çalışma başlamadan önce vardı; `e001` aynı girdinin bu çalışmadaki yeniden üretimidir. Diğer id'ler seri adına göre gruplanır; sıralı bir deney numarası gerekmez.

Son araştırma kopyasıyla örnek (önceki sonucu koruyarak):

```bash
XDG_DATA_HOME="$PWD/experiments/replay_runtime/data" \
XDG_CONFIG_HOME="$PWD/experiments/replay_runtime/config" \
XDG_CACHE_HOME="$PWD/experiments/replay_runtime/cache" \
bash repo/tools/sandbox.sh \
  experiments/a_final_hp84_s3.json \
  experiments/a_final_hp84_s3.replay.out.json
```

Bütün girdiler `speed:3`; genel koşu 90 sn, warmup10 (80 sn ölçüm). İlk yeniden üretim 60/8; stres 120/10. Her önemli çözümde seed3/17/42 bulunur. `world:large` doğrulamaları da aynı savaş runtime'ını kullanır; fog bu araçta tamamen açıktır.

## Seriler

- `e001/e002`: ilk sonucun ve davranışsız ölçüm yamasının eşdeğerliği.
- `p_*`: oyuncu tarifinde tek değişkenli sayı/yoğunluk denemeleri.
- `d_*`: eşit akışlı paketler, seyrek/sık kontroller; komşuluk mekaniği karşılaştırmaları.
- `h_*`: sürekli akışta HP/eşik taraması; `q_*`: aynı tarama 8 sn aralıklı hedeflerle. Eşiklerde Mana1 tanık aşısı bulunur.
- `c01..c22`: 22 farklı kombo; `b_*`: saf taşıyıcı kontrolleri. `b_light4` ve `b_light5` farklıdır. Önceki `b_light` çıktısı Işık5'tir; rapor doğru ayrı kontrolleri kullanır.
- `m_*`: P1/P2/P3 bağımsız prototip bayrakları, negatif kontroller.
- `r_*`: ortak soğuk havuzu ve alt eşik karşılaştırmaları.
- `f_*`: Zehir/Meteor spec değişiklikleri ve erişilebilir yuva alternatifleri.
- `v_*`: üç tohumlu tekrarlar, large, HP hassasiyeti, tek hedef, HP eğrisi adayı.
- `w_*`: aşama aşama önerilen karma paketlerin geometri ölçümleri. Sonsuz akış; sonlu dalga zaferi değildir.
- `x_*`: kırık yoğunluğu, itiş sırası tanısı ve sınırlı stres.
- `bub_*`: P5 kök ölüm olayı devralma; aynı son adaya eklenir. Kökte hook olmayan negatif kontroller ve 120 sn stres içerir.
- `a_final_*`: son öneri = P1 + G3–G5 eşik2 + donma1,6/1,7/1,8. Diğer mekanik bayrakları kapalı.

`plan_*.py` kaynakları girdileri oluşturan reçetelerdir; `research.py` gerçek sandbox kabuğunu çağırır, Python içinde oyun simülasyonu yapmaz. Koşular bağımsız ve en çok ikili işlenir. Var olan dosyaları saklamak için yeniden çalıştırmada yukarıdaki gibi farklı çıktı adı kullanın. Süre ölçümleri eşzamanlı çalışmalardan etkilenir; FPS veya performans karşılaştırması değildir.

`results.csv` düzleştirilmiş sayılar, `manifest.json` çıktılar ve SHA256'larıdır. Raporu yeniden üretmek için bütün sonuçlar mevcutken `python3 experiments/build_report.py` çalışır. Test logları ayrı `tests_*.log`; `.spec.json` dosyaları test koşullarının geçici spec durumlarıdır, oyun deney girdisi değildir.

## Ölçüm anlamı

- `real_damage_dps` canı gerçekten azaltan hasar; eski `damage.dps` fazla vuruşu içerir.
- `shard` hedef arayan parça sayısı; `shard_hit` hedef bulan, `shard_miss` bulamayan sayıdır.
- `freeze` eşik, `freeze_nova` çevre uygulamasıdır. Tekil düşman/uptime değildir.
- `freeze.depth2` oyuncu tarifindeki iç Buz; `freeze.depth3` c20'nin derin Buzudur.
- `kill_frozen` yalnız gerçekten donmuş ölümü sayar. P2'nin çözülme sonrası ölümleri `kill_brittle`dır.
- `prop.*.payload_hit` canlı hedef ve kalan bütçede yük uygulama girişini sayar; yalnız hedef seçme/run sayısından daha anlamlıdır.
- Eklenen `mini_spawn.*`, `mana_income.*`, `field_hit.*`, `poison_max`, `rupture`, `discharge`, `forced_bleed_damage` ölçüm penceresine göre farklanır.
- `enemies.spawned` ve `mini_summons` tüm koşu; kill/leak/events ısınma sonrası penceredir. Doğrudan temizleme yüzdesi türetilmez.
- Komşuluk tüm canlı düşmanlarda öklid uzaklığıdır; hedef çevresindeki koşullu ortalama değildir. Durumlar/öldürmeler kendi ölçümlerinin yoğunluğunu da değiştirir.

## Testlerin tekrar çalıştırılması

```bash
bash repo/tests/run.sh > experiments/tests_replay.log 2>&1
```

`prototypes/test_active.py`, `prototypes/test_final.py` ve `prototypes/test_death_hook.py` spec'i geçici değiştirip eski byte'ları `finally` ile geri koyar. **Sandbox koşuları sürerken bu iki test aracını çalıştırmayın.** Aktif prototip testleri başka bir sandbox'ın spec'ini etkileyebilir. Assertion'lar değiştirilmedi. İlk sürümün de verdiği engine kaynak kapanış hatası bazı wrapper çıkışlarını 1 yapar; gerçek exit ve loglar raporda saklıdır.

## Oyuncunun mekanik desteği takip eki

`fu_*` sekiz ek özgün mekanik denemesidir; 90/10 sn, speed3, mevcut sayılar ve bütün davranış prototipleri kapalıdır. `followup/REPORT.before.md` ekten önceki raporu saklar. `followup/combo_support.json` bütün C01–C49 sınıflarını; `mechanics_catalogue.json` mekanik adaylarını; `source_inspection.json` sayaçların ayıramadığı kaynak semantiğini kaydeder.

`build_report.py` artık `extend_report.py` ile ek sütunları, kataloğu ve öncelikleri de yeniden üretir. Destek verilerini yeniden oluşturmak için `python3 experiments/followup/create_support_data.py` ve `python3 experiments/followup/create_catalogue.py`; ardından `python3 experiments/build_report.py`. Bunlar oyun kodunu değiştirmez. Hayır etiketli C42/C43/C49 için mevcut çalıştırılabilir tam tarif bulunmadığından hayali deney sonucu üretilmedi.
