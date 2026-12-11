# Sentez taslağı (Claude, tur 2 sonrası) — kırmızı takıma açık

## Tez

Oyun tek bir kötü karar yüzünden değil, **dört kopukluk** yüzünden sıkıcı:
1. **Yatırım kopukluğu:** 4 ayrı yol; harita geçişinde rün envanteri, aşılar ve cephanelik siliniyor
   (`game.gd` `_next_map` yalnız mana/taş/eser taşıyor, `_clear_run` gerisini boşaltıyor). Map 2 dalga 1: 12 rün alımı
   + 6 birleştirme ile eski tarif yeniden satın alındı. "300–800 biriken mana" bunun park yeri.
2. **Bilgi–karar kopukluğu:** hazırlıkta yalnız yön görünüyor. Aşının ne kattığı görünmüyor (günlükte SILENT
   donörler). Oyuncu ne bildiğini bir karara çeviremiyor.
3. **Risk eğrisi kopukluğu:** 9 dalga film, sonra tek bir şampiyon uçurumu (4–10/20 kale). Düşmanlar yolun
   %14–45'inde ölüyor, kale tarafındaki yarı boş.
4. **İlerleme kopukluğu:** kayıp hiçbir şey bırakmıyor (Uzmanlık KRP'si şansa bağlı, genel güç +%6).

"Tek canavar kule" bunların ortak sonucu: ikinci kulenin ayrı bir işi yok, yatırım haritalar ve yollar arasında
taşınmıyor.

## Geri çekilen / reddedilen öneriler

- **Aşı kapasitesi / derinlik tavanı (Claude T1):** geri çekildi. Yeni hesapta derinlik zaten 1, yuva zaten derece
  başına 1. Sınır ikinci kuleye iş vermiyor, oyunun kimliğini kesiyor.
- **Destek = alan aurası (Claude T1):** zaten öyle; 11/14 destek `capacity: 0` ile alandaki tüm saldırganları
  besliyor.
- **Etiketli tehdit + sert karşı-sayaç (Claude T1):** reddedildi. Doucet'nin "kilit-anahtar vergisi" eleştirisi
  ([Defender's Quest notu](https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/)).
  Model A'da yanlış tahminin telafisi yok.
- **Ücretsiz kule taşıma:** reddedildi. Rozet + bedava taşıma = "topu rozetin peşinden taşı" oyunu.
- **Kule seviyesiyle mana eritme:** reddedildi. Baskın kuleye yeni basamak veriyor. Mana fazlası tarif taşınınca
  zaten küçülür.
- **Kule susturan düşman / aşırı ısınma:** reddedildi (Model A'da telafi yok; `clockwright` zaten var).
- **Tam dalga kompozisyonu listesi:** reddedildi. Yerine tek baskın tehdit + şampiyon sayacı.
- **Summon ailelerini (meteor/volkan/golem/kovan) kesmek:** reddedildi. Kesim değil kademeli açılım.

## Plan (öncelik sırası)

**Adım 0 — ucuz, veri/kural düzeyinde, hemen:**
- a. **Tarif haritalar arası taşınır.** Kulelerdeki aşılı rünler envantere, gövdeler cephaneliğe döner. Envanter
  ve cephanelik korunur. Yeni haritada ilk karar "eski tarifi nereye kurarım" olur, "yeniden satın al" değil.
- b. **Şampiyon kaçışı kalan canla orantılı:** `ceil(taban × kalan_can_oranı)`, biyom 1'de taban 3 (4–10 yerine).
  Kamp ödülü yalnız öldürmede. İlk şampiyon en erken dalga 5.
- c. **Başlangıç rafında Nöbetçi + Avcı garantili.** Hedefleme (ilk / en güçlü) baştan açık; Lütuf DT15 başka bir
  şeye dönüşür.
- d. **2 Aralık kararı kalkar.** Yeni sözleşme: "Dikkatli bir ilk koşu biyom 1'i geçebilir. Kayıp olası, hedef
  değil. Biyom 3 ustalık ister."

**Adım 1 — hazırlıkta karar verdiren bilgi:**
- Sonraki dalga rozeti: yön + **tek baskın tehdit ikonu** (sürü / kalkanlı / hızlı / ağır) + **şampiyon sayacı**
  ("Kuzey kampının şampiyonu: 2 dalga sonra"). Yönetmen dalga n+1'i yan etkisiz önceden taahhüt etmeli
  (`enemy_camps.gd` roads_v1'de bugün boş plan geçiyor).
- Dalga sonu **en fazla 2 bulgu:** "Avcı şampiyona yetişemedi", "Islatma 7 elektrik vuruşunu güçlendirdi". SILENT
  donörler oyuncuya görünür olur.

**Adım 2 — harita:** 4 paralel yol yerine **"iki giriş → ortak orta kesit → iki son yaklaşım"**. Ortak kesit yolun
ortasında (kale dibinde değil), iki girişin düşmanını görür. Son yaklaşımlar kısa/uzun, farklı yerleşim ister.
Gri kutu tek biyomda denenir. Ölçüm: boşta kule oranı, en çok vuran kulenin hasar payı < %60, ölüm noktası medyanı.
Kaleye yakın tek killbox'ı engellemek için kale çevresi inşa alanı küçük kalır.

**Adım 3 — koşu temposu:** 3 harita × 8/9/10 dalga (hedef 25–35 dk). Harita geçişi kayıt noktası. Kale canı her
haritada yenilenir (kalsın: her harita taze bir başlangıç).

**Adım 4 — karmaşıklık:** ilk 3 koşuda mağara, kervan, lanet kapalı. İlk biyom eser havuzu 12. Başlangıç: 4 aile,
2 saldırı + 1 destek gövdesi. Hiçbir sistem silinmez, Lütuf ile kademeli açılır.

**Adım 5 — kalıcı ilerleme, yeni para olmadan:** Uzmanlık ağacı (rastgele KRP) ana akıştan çıkar. Mevcut **oyuncu
seviyesine** garantili, görünür kilometre taşları bağlanır (ör. +2 kale canı, +20 başlangıç manası, başlangıçta 1
G1 rün seçimi). Koşu sonunda görünür rekor ("En uzak: Harita 2 · Dalga 7"). İsteğe bağlı "Kader Desteği": her
yenilgide kale hasarı −%2, tavan −%40 (Hades God Mode benzeri, kapalı başlar).

## Açık sorular (kırmızı takım bunlara tavır alsın)

1. Sis kalsın mı (keşif %8–18'de kalıyor), yoksa kamp/yol hep görünür olsun mu?
2. Harita: sabit birleşen havza mı, yoksa 4 kapı + paralı barikat (bir kapıyı bir dalga kapat) mı?
3. Tarif taşınırken bütün gövdeler mi dönsün, yoksa yalnız 2 seçili gövde mi?
