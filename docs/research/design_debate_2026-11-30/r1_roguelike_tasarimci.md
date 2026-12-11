<!-- openrouter/openrouter/free -->
I'll start by locating the requested files in the project directory.
Found the project root. Now let me read the two documentation files first (Phase 0 discovery).
DECISIONS.md is long; I need the latest entries at the end. Let me check its size and read the tail, plus the key economy/rune source files.
Let me read the rest of DECISIONS.md and the key source files.
Now let me check the spec file for economy parameters and game.gd for pause logic:
# RuneCraft — KOŞU TAŞARIMCI ÖNERİLERİ

## S1. Duraklatma tuşu
**Öneri:** Duraklama tuşu kaldırılmaksın, her koşuda **toplam 60 saniye** duraklama bütçesi kılın; her basalım 10 saniye eklenir, bütçe bittikten sonra durum çubuğu "PAUSED" gösterir ama oyun hızı 1× veya 3× gibi seçenekler tetap aktif kalır.  
**Gerekçen:** `game.gd:147-154` içindeki `_player_paused` ve `_pause_owners` modüllerine dayanır; `DECISIONS.md:1430-1432`'de kullanıcı "3× hızda 15. dalgayı durdurulamaz" bildirimi yapmış. Sınırsız duraklama, dalgaları tek tek yöneterek "hız + duraklama" kombinasyonunun sfruttosunu engeller.  
**Riskler:** Bütçe çok kısıtlıysa oyuncu rahatlığı düşer, dalgaları optimizeleyerek hızlı ilerleme isteği engellenir; çok gevşekse sorun çözilmez.  
**Deneysel:** `game.gd`'ye `_max_pause_time := 60.0` ve `_total_pause_time := 0.0` ekle; `toggle_pause()`'da eğer `_total_pause_time + 10.0 <= _max_pause_time` ise süreç devam eder, aksi takdirde `get_tree().paused = true` kilitlenir; ölçülen: koşu başından sonuna kadar kullanılan toplam duraklama süresi, kullanıcı başvuruları, dalga tamamlama süresi.

## S2. Harita uzunluğu
**Öneri:** Büyük harita kamp sayısını **6'dan 4'e** düşür; dalga sayısı 20 (4×5) olacak, klasik harita aynı 5 wave kalır. Böylece oyun süresi %33 kısalır, sefer beraberinden daha hızlı tamamlanır.  
**Gerekçen:** `enemy_camps.gd:4` ve `WAVES_PER_CAMP := 5` sabiti; `DECISIONS.md:1174-1181` 6 kampı "büyük harita", 1 kampı "klasik" tanımlar. Kullanıcının sorusu "kamp sayısı × 5" formülüne dayanır.  
**Riskler:** Kamp sayısı azalırsa, derinlikli strateji ve kaynak yönetimi odaklı oyun deneyimi zayıflayabilir; yüksek dereceli rün ve yetenekler daha az görülür.  
**Deneysel:** Work/koşularda harita seed'inde kamp sayısını 4 yap; 20 wave'lı deneyi 30 wave'lı ile kıyasla; ölçülen: koşun süresi (dk), alıcı rün/yetenek açılımı sayısı, oyuncu tıbbi geri bildirimi.

## S3. Kule yerleşimi
**Öneri:** Satış iadesini **%50'ten %25'e** düşür; yol tasarımı ve menzile tabanlı bir indirimle değiştir: düşman kule menziline 2 karo içinde girdiğinde satış iadesi %10 artar, 3 karo üzeri %25.  
**Gerekçen:** `economy.gd:76-79` içindeki `tower_refund` fonksiyonu %50'i uygular; `DECISIONS.md:87` ölçümleri "selling always loses stones" demiştir. %50 iadesi satışta "buy/sell loops lose stones" sorunun temel sebebidir.  
**Riskler:** Iadesi %25'e düşürürsek satıştan daha pedra kazanılır, oyuncu "satış yok" endişesine tutunur; yol/tasarım çözümü oyuncu tasarım becerilerine bağlı kalır.  
**Deneysel:** `economy.gd:79`'daki `tower_sell_refund` değerini 0.5'ten 0.25'e düşür; ölçülen: satış sonrası oyuncu parası/stonları, tekrar compra geçiş oranı, kule satışı frekansı.

## S4. Rün fiyatları
**Öneri:** Fiyatın her dalga başı **tamamen sıfırlanması** (`rune_price_decay_keep := 1.0`) yapılsın; her dalga başı `k := 0` olacak, bu oyuncunun "fiyat yükseltmeyi esirgemek" için sürekli al-sat döngüsü yapmasını engeller.  
**Gerekçen:** `rune_mechanics_v1.json:602` içindeki `rune_price_decay_keep: 0.5` her dalga temizlendiğinde k'yi yarısıne indirir (`floor(k*0.5)`). `DECISIONS.md:83-86` da "clearing a wave retains floor(k × 0.5)" girintisi vardır. Tam sıfırlama, fiyatların dalga başı her zaman düşük başlangıç olması sağlar.  
**Riskler:** Tam sıfırlama, oyuncunun grade-up'leri her dalgada başlamalı yapmasını teşvik eder; bu, yüksek dereceli runerin erken elde edilmesini zorlaştırıp ekonomideyen DPS artışını engelleyebilir.  
**Deneysel:** `rune_mechanics_v1.json`'daki decay_keep değerini 1.0 yap (veya `economy.gd`'deki keep calculation'ı her wave cleared'ta `k := 0` yap); 3 koşu arasında fiyat değişimini izle; ölçülen: her dalgada ortalama rune alım sayısı, yüksek grade rune erişimi, satış döngüsü frequency.

## S5. Sürekli rün birleştirmek
**Öneri:** Dükkâna yüksek dereceli rün **satılabilsin**, fiyat = (G2 grade-up ücreti × G2 rune'nin mevcut kademeli maliyetini) temsil eden toplam mana miktarı; yani oyuncu G2'yi elinde toplam mana miktarı kadar ödeyerek satın alsın.  
**Gerekçen:** `DECISIONS.md:93-94` rune combining, iki aynı derece rünin birleştirilmesiyle ücret (20 × 1.3^(N-1)) gerektirir. Süreli combining tedious; adding shop sale of pre-grade-up runes for total mana cost gives choice without removing core mechanic.  
**Riskler:** Dükkândan yüksek grade satın alındığında, oyuncunun birleştirmeyi pratiği terk etmesi ve rune ekonomisi DPS hızını değiştirebilir; fiyat ayarlanmazsa oyuncu "uçurum" yaratabilir.  
**Deneysel:** Shop'a "sell G2 rune for X mana" seçeneği ekle, fiyat = G2'ye grade-up yapılacak toplam mana maliyetini (base + fees) temsil et; 5 koşu bu seçeneğin kullanım oranını, birleştirme sayısını, elde edilen G2 sayısını ölç.

## S6. Diğer oynanış sorunları (en fazla 3, kanıtla)

1. **Satış her zaman ston kaybı:** `economy.gd:76-79` ve `DECISIONS.md:87` satırlarındaki ölçümler ("448 refund fixtures; selling always loses stones") confirms that selling towers never recovers full cost, trapping players in setups and preventing resource recycling.  
   *Deneysel:* Satış oranını değiştirerek, oyuncu geri bildirimlerini ve satış frekansını ölç.

2. **Mana ekonomisi menzile 5× bağımlılık:** `DECISIONS.md:163-164` "Placement matters ~5×" belirtir; Mana rune'ı yolün önundaki güçlü kulelerle beraber yapıldığında çok daha fazla mana getirir, arkasındaki kulelerle yapıldığında az. Bu, Mana'sız oyuncuların "zayıf" veya "mümkün olmayan" hissederek, dengeyi bozar.  
   *Deneysel:* Farklı kule konumlarıyla Mana G5'li runalar deneyip, mobil ortalama mana Kazanımını ve kule başına hasarı ölç.

3. **30 wave'lı büyük harita grindy hissi:** `enemy_camps.gd:WAVES_PER_CAMP := 5` ve `DECISIONS.md:1174-1181` 6 kamp (30 wave) modeli; her kamp 5 wave içindeki diktatör dolgu, özellikle orta-son dalgalarda düşman sayısı ve zorluk scaling'ı oyuncuyu "temizlemek" yerine "surdurmak" gibi hissedebilir. `DECISIONS.md:172` "Long-horizon economy (more than eight waves, reinvestment, net return of buying high-grade grafts) is not measured yet."  
   *Deneysel:* Büyük harita koşusunda wave 15, 20, 25'te düşman sayısı, mana Kazanım ve kale HP'sini izleyerek, zorluk kaviselliğini ve oyuncuya gelenkeysizliği ölç.
