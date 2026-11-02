# Gerçek satın alma ekonomi botu

`econ_bot.gd` ana sahneyi çalıştırır; 80 mana, 6 taş ve 20 HP başlangıcını doğrular. Kaynak, ücretsiz rün, kale bağışıklığı, zorunlu nadirlik veya düşman değişikliği vermez. Başarısız satın alma / kurma / birleştirme / aşılama / takma işlemi çıkış kodu 2 üretir. 50 ms sabit adım simülasyon zamanıdır; her 100 adımda sahne ağacının silme ve tween işlemleri yürütülür.

Proje kökünden, bütün çıktıları proje içinde tutarak:

```bash
mkdir -p tests/artifacts/economy_bot
XDG_DATA_HOME="$PWD/tests/artifacts/economy_bot/userdata" godot --headless --path . \
  --script tools/econ_bot.gd -- --world classic --seed 3 --investments 0 \
  --out "$PWD/tests/artifacts/economy_bot/seed3-i0.json"
```

`--investments 0|1|2|3`, `--seed N`, `--waves 1..25`, `--early` (varsayılan) ve `--wait` desteklenir. `--wait` oyunun doğal dalga çağrı sayacını bekler; sınırsız bekleme değildir. Her kombinasyonu ayrı süreçte çalıştırın; örneğin tohumlar 3/17/42 ve yatırım sayıları 0/1/2/3. Bu bir strateji ölçümüdür, bütün oyuncular veya stratejiler için denge ispatı değildir.

Kurulum sırası Electric / Fire / Ice / Poison / Electric / Water / Light / Hive / Electric / Ice / Fire / Volcano. Önce altı savunucu, 8. dalgadan dokuz, 13. dalgadan on iki hedeflenir. Elektrik, buz, zehir ve su kontrolünü yaymak için bazı kulelerde volley; kalanlarda sharpshooter kullanılır. Her kule gerçek tohumlu sınıf/nadirlik istatistiklerini ve sınıfın gerçek menzilini kullanır. Yerleşim deterministik yol kapsaması puanıyla seçilir. Rünler G2 olduktan sonra farklı kulelere satın alınmış Mana G5 aşıları için birikim yapılır; HP 12 altındaysa savunma yükseltmesi önceliği geri alır. G3 savunmadan sonra Electric G3 aşıları, sonra daha yüksek gövde dereceleri alınır. Bu basit sıranın ölmesi geçerli ölçüm sonucudur.

Yalnız bu süreçte geçerli karşılaştırma parametreleri:

- `--g1-price 50`: normal G1 rün fiyatı; summon fiyatı korunur.
- `--passives --passive-price 8`: mana taşıyla gerçek tohumlu pasif paketlerini satın alır ve boş gerçek yuvalara takar. `--passive-price` mana taşı cinsindedir; varsayılan fiyat `data/shop_v1.json` üzerinden temel kule maliyetinden türetilir. `--passives` olmadan fiyat parametresi raporlanır ama paket alınmaz.
- `--graft-base 40 --graft-growth 1.25`: gerçek aşı ücret fonksiyonunun parametreleri. Baseline için bu seçenekleri vermeyin.

JSON; dosya hashlerini, etkin ekonomi/kule/spec scale değerlerini, CLI override'larını, bütün satın almaları, her dalganın brüt/net gelirini, gerçek harcamayı, taşları, HP'yi, gerçek hasarı/DPS'yi, öldürme/kaçışları, kurulumları, kaybedilen dalgayı ve 5/10/15/20/25 anlık görüntülerini kaydeder. Brüt gelir başlangıç 80 manayı içermez; `gross = wallet_change + spending`. Net gelir cüzdan değişimidir. Kaybedilen dalga tamamlanmış sayılmaz. DPS paydası dalga arası zamanı da kapsar. Mana yatırım maliyeti gerçek satın alma/birleştirme/aşı maliyetidir; kaynak geliri satın alma anındaki defterden çıkarılarak takip edilir, geri ödeme ilk yeterli gelirin görüldüğü dalgada raporlanır (dalga hassasiyetinde). Kaybedilmeden önce alınamayan yatırımlar uydurulmaz.

GPU / pencere / editör kabulü bu headless botun kapsamı dışındadır; proje kabul komutları ayrıca yürütülmelidir.

`--mana-mode root` alternatifi 0/4/8 sıra indekslerindeki 1/2/3 savunma kulesinin gövdesini Mana yapar (`graft` yukarıdaki G5 aşı sırasıdır; `hybrid` aşağıdadır; varsayılan `root` bu paragraftaki politikadır). Mana gövdeleri volley sınıfında, yolun ilk %15 noktasına ağırlık veren, Mana kulelerini en az dört hücre ayırmayı puanla tercih eden deterministik yerleşimle kurulur; olağan satın alınmış derece yükseltmelerinden geçer. Her yatırımda `payments` gerçek G1 alımı ve sonraki derece yükseltmelerini ayrı kaydeder; `cost` bunların toplamıdır. `first_break_even_wave` ilk satın alımın geri ödeme dalgasını korur. Her `payments` girdisi kendi kümülatif maliyet eşiği, ödeme anındaki gelir ve geri ödeme dalgasını içerir. `final_upgrade_payback_wave` / `payback_wave` son dereceye kadar ödenen toplam maliyetin geri ödeme dalgasıdır; ödeme anında önceden kazanılmış gelir bu maliyeti karşılıyorsa o dalga kaydedilir. `total_mana_cost` ve `tower_stone_cost` iki para birimini ayrı tutar. Taş kule maliyeti satın alma defterindedir; savaş amaçlı Electric aşıları ayrı harcamadır. Karşılaştırmalarda `mana_mode`, `class_order`, spec hashleri ve gerçek satın alınan yatırım sayısını birlikte kullanın.


`--mana-mode hybrid` alternatifi: ilk yatırım 0. kulede satın alınan Mana gövdesidir. İkinci yatırım 4. Electric kulenin hit yeteneğine, üçüncü yatırım 3. Poison kulenin tick yeteneğine satın alınan Mana G5 aşısıdır. İlk aşı altı G2 savunucudan sonra; üçüncü yatırım bütün gövdeler en az G3 olduktan sonra alınır. Bu sayede ek yatırımlar aynı savunma gövdelerini değiştirmez. `--mana-mode root` ve `graft` araştırma alternatifleridir.

Gelir ayrıştırması `income_sources` ve `cumulative_income_sources` alanlarındadır: `passive` gerçek işlem öncesi dt/countdown koşuluyla toplanır; `early` gerçek erken çağrıdaki cüzdan farkıdır; `kill` gerçek öldürme sayısı × ödül; `clear` gerçek tamamlanma geçişlerinde verilen ödül; `rune` gerçek kaynak defteridir. `residual` geriye kalan gelir (pasif hasat dahil) ve yuvarlama farkıdır. `cumulative_elapsed` ile uzun dövüşün zaman gelirini ayrıca değerlendirin.

Yeniden üretilebilirlik için `runtime_script_sha256`, sahne başlatılmadan önce ana oyun, ekonomi, savaş, kule, düşman, rün derleyici/deposu, kule sınıfları ve bot betiğinin hashlerini kaydeder.
