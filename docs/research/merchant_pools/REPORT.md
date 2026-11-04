# AM8 — Kaleye katılan tüccarlar / c2 teslimi

2026-11-04. Değişiklikler yalnız `work/merchant_pools/repo/` kopyasındadır.
Claude inceleyip birleştirir; commit/push yapılmadı.

## Yapılan iş

Yolda keşfedilen tüccarda **Kaleye kat** eylemi vardır. Katılınca aynı stok,
fiyatlar ve alınmış yuvalar korunur; yol tezgâhı kapanır ve hücresi serbest
kalır. Tüccar kale panelindeki mevcut ‹ › / yıldızlı sayfa seçicisinde kalıcıdır.
Kale ilk sayfadır; B / üst Tüccar sekmesi yine kaleyi açar. Katılmayan ziyaretçi
mevcut üç tamamlanan dalgalık süresini kullanır.

`data/merchants_v1.json` ürün ağırlığı, nadirlik tablosu, stok boyu, yenileme
kuralı/aralığı ve ürün başına fiyat çarpanlarını tanımlar. Ağırlıklar stok
boyuna paylaştırılır ve yuvalar deterministik karıştırılır; tanımlayıcı ürün
rastlantıyla tamamen kaybolmaz. Arketip run seed + POI kimliğiyle seçilir.

| Arketip | Stok / ürün ağırlığı | Nadirlik tablosu | Yenileme | Mevcut ikon |
|---|---|---|---|---|
| Kale | mevcut 4 paket + sınırsız G1 rün / Common gövde rafı | mevcut shop_v1 | her tamamlanan dalga | icon_shop |
| Kule ustası | 4 kule paketi + 2 gövde | epic %50 / legendary %50 | 2 dalga, satılmamış yuvalar | icon_cl_siege |
| Rün ustası | 4 genel paket + 2 rün | rare %25 / epic %50 / legendary %25 | 2 dalga, satılmamış yuvalar | icon_mana |
| Tılsımcı | 4 pasif paketi + 2 pasif | rare %25 / epic %50 / legendary %25 | 3 dalga, satılmamış yuvalar | icon_pa_echo |
| Paket tüccarı | 6 genel paket | rare / epic / legendary eşit | 1 dalga, satılmamış yuvalar | icon_pk_tower_any |
| Artefakt bekçisi | 0, kapalı gelecek alanı | ayrılmış tablo | yenileme yok | icon_pa_harvest |

**ÖNERİ — kullanıcı kararı değildir:** İlk ziyarette ücretsiz katılma; bütün
ürün fiyat çarpanları başlangıçta 1,0; satılan yuvaları tekrar doldurmayan sonlu
stok. Amaç, kalıcı uzmanlara her dalgada fazladan eşya vermeden istenen yapıyı
kurmaktır. Yenileme satılmamış teklifin kimliğini değiştirir; ürün türü, derece,
paket boyutu ve taş fiyatı sabittir. Rünler güncel rün kimliği/alım sayacının
normal mana fiyatını kullanır. Satılmış rünün gerçek ödenmiş fiyatı saklanır.
Kalenin mevcut stok yenilemesi ve temel fiyat eğrileri korunur.

Yeni ziyaretlerde toplam taş fiyat kotası, aynı seed/POI'nin eski ziyaret
kotasıyla **tam eşit** tutulur. Paket fiyatları bu kotanın doğrudan ürünlerden
kalan kısmını oransal paylaşır; yuvarlama kalanı deterministik dağıtılır.
Dolayısıyla paket bazında eski genel fiyatla aynı olma garantisi yoktur. Ürün
çarpanları bu kota içindeki fiyat dağılımına etki eder. Bu yaklaşım da öneridir;
kalıcı denge kararı olarak sunulmuyor.

Her sayfa yalnız sattığı ürün türlerinin başlık ve kartlarını gösterir. İkonlar
mevcut Penpot ihracatlarından, ürün yüzleri ortak `card_v8.gd` bileşenindendir.
Gezgin altındaki “Leaves after the last wave shown.” satırı kaldırıldı. Pasif
kartındaki tier sözcüğü de kaldırıldı; nadirlik renkle okunur. Fiyat yazısı dar
rün kartına sığdırılır. Yeni çizim/PNG veya model üretilmedi.

## Ölçüm: değişen şey arz kotası, gelir değil

`tools/merchant_economy_probe.gd`: 256 seed × 25 dalga = 6.400 dalga örneği;
her koşuda 1/7/13/19. dalgada dört sentetik ziyaret, toplam 1.024 ziyaret.
Bu kontrollü stok ölçümüdür; gerçek dünya keşif hızı veya savaş botu değildir.
Sınırsız kale rün/gövde rafı sonlu bir stok değeri olmadığı için tablodan hariçtir.
Alım sayacı başlangıç değerindedir; rün satın alımı simüle edilmez.

| Ölçü (dalga başına ortalama) | Önce | Sonra |
|---|---:|---:|
| Kale paketlerinin taş fiyat toplamı | 30,713125 | 30,713125 |
| Yeni ziyaretlerin taş fiyat toplamı | 20,26671875 | 20,26671875 |
| Sonlu taş fiyat toplamı | 50,97984375 | 50,97984375 |
| Yeni ziyaretlerin mana teklif fiyatı | 0 | 58,02375 |
| Alınabilecek/tutulabilecek eşya adedi (iki para birimi birlikte) | 1,28703125 | 1,3234375 |

Ziyaretlerde eski taş fiyat toplamı **129.707**, yeni toplam **129.707**.
Paketleri kota indirimi/artışı olmadan yerel `Packs.price` bedeliyle değerleyince
eski **129.707**, yeni **131.204**: **%1,154140** artış. Tutulabilir toplam eşya
8.237 → 8.470: **%2,828700** artış; buna yeni mana rünleri de dahildir.
Yeni mana teklif toplamı **371.352**; bu oyuncuya verilen mana değildir.
Rünlerin dereceli tek olarak sunulması, mevcut sınırsız G1 alımları ve
birleştirmeyle zaten erişilen ürünleri aynı toplam mana bedeliyle sunar.

Rün fiyatı tüm gerekli G1 alımlarının artan bedeli + bütün birleştirme ücretidir.
Satın alım sayacı `2^(grade−1)` kadar artar; başka mağazadan alım yapınca teklif
canlı güncellenir. G1–G5 fiyatları testte gerçek `buy_rune` / `combine`
işlemleriyle karşılaştırıldı. Gelir, rune mekanikleri, kule satış/iade eğrileri,
kapasiteler ve `shop_v1.json` değişmedi.

**Sınır:** Kota eşitliği aynı savaş gücü/aynı ürün dağılımı kanıtı değildir.
Kalıcı erişim, sınıf/tema seçimi ve kalan ürünlerin tekrar çekilmesi de oyuncu
avantajıdır. Bu görev savaş ya da kazanç dengesi ölçümü iddia etmez. Satılan
ürünlerin tekrar doldurulması ayrıca bütçe ve oyun testi gerektirir.

Makine çıktıları `before.json`, `after.json`; kaynak/probe hash'leri
`receipt.json` içindedir. İlk “önce” ölçümü kod değiştirilmeden de alındı;
tekrar üretilebilir `--legacy` koşusu aynı toplamları verdi.

## Kayıt ve geçiş

Üst kayıt biçimi v7 kaldı. Tüccar durumu isteğe bağlı ve doğrulanan `archetype`,
`joined`, `joined_wave`, `restock_wave`, `stock_cycle` alanlarıyla genişletildi.
Yeni alanlar JSON dönüşünde tam sayıya normalize edilir. Bilinmeyen/kapalı
arketip, bozuk katılım alanları, kimlik uyuşmazlığı ve geçersiz rün teklifi
kaydı canlı oyuna dokunmadan reddedilir.

Eski v6/v7 gezginlerine yalnız eksik arketip ve katılmamış durum eklenir.
Teklifler, fiyatlar, alınmış bayrakları, stok serial'i ve ödenmiş paketin bütün
seçenekleri korunur. Eski stok yeni arketip filtresine zorlanmaz; sözleşmede de
tekrar üretilmez. Eski arketip dışı teklif yenilenirse aynı tür/dereceyi tutar.
v5 ve öncesinin mevcut taze kale/keşfedilmemiş gezgin geçişi korunur. Rünler
rün çantasına, gövde/pasif/paket sonuçları cephaneliğe gider. Dolu çanta,
yetersiz para, ikinci alım/katılma ve açık ücretli paket atomik reddedilir.

## Doğrulama

- Son kaynakla tam `bash tests/run.sh`: **5.986 / 5.986**, çıkış 0.
  `test_merchant_pools.gd` **102 / 102**, `test_merchants.gd` **84 / 84**;
  paket kontrolleri **519 / 519** geçti. Arketip başına 512 seed × 6
  teklif, toplam **12.288** dağılım örneği; beklentiden en çok 4 yüzde puan sapma
  sınırı içinde (kule 0/0/0/1514/1558; rün ve tılsım 0/0/761/1556/755;
  paket 0/0/1010/1010/1052).
- Python kabulü çıkış 0: crafting **12**, mechanics **202 / 202**,
  mechanics_v3 **10**, field events **13**; monotonluk **403** ekleme, sıfır
  %2 üstü düşüş; compiler parity **2.185 / 2.185**, picked **171 / 171**,
  field **29 / 29**.
- Tam koşuda sıfır Script/Parse Error ve sıfır başarısız kontrol. Test harness'inin
  zaten tolere ettiği kapanış aileleri: **5 ERROR** satırı
  (PagedAllocator 1, RID tahsisi 4); **61 WARNING** satırı
  (bağımlılık/ObjectDB sızıntısı ve bilerek yerleştirilemeyen kayıt fixture'ı).
  Bunlar sessiz/uyarısız motor çıkışı değildir; logda korunmuştur.
- Son loglar: `tests/artifacts/bg/merchant-full-paid-fix.log`,
  `tests/artifacts/bg/merchant-python.log`, `tests/artifacts/bg/merchant-import.log`,
  `tests/artifacts/merchant-layout.log`; stok ölçümü `merchant-*-final.json`.
- Unified patch, taban dosyalarının ayrı artifact kopyasına GNU patch ile
  uygulanıp bütün değişen dosyalar son kaynakla byte düzeyinde karşılaştırıldı.

Bütün Godot süreçleri headless, ortak `godot.lock`, `timeout 1200` ve `nice -n 10`
altında çalıştırıldı. Uzun kabul işleri `tools/bg.sh` ile süreç/sonuç dosyalarına
bağlandı. GPU, gamescope ve `tests/rendered.sh` çalıştırılmadı. Savaş kodu
elle değişmediği için combat sandbox koşusu uygulanmadı.

`tools/import_check.sh` **geçmedi**: dört editör soketi hata satırı
(`_sock == -1` / `ERR_CANT_CREATE`), sıfır Parse/Script Error. Sandbox editör
soketi host doğrulama kapısıdır; import başarı sayılmaz.

`python3 tools/verify_layout.py` **geçmedi**: tek hata `Broken skill link: .cursor`;
görev kopyasında bu bağlantı yok, `repo_base` de aynı durumda. Üç onaylı asset
hash'i doğru, tek oyun/mechanics spec bulundu. Kopyadan dışlanmış boş
`work/`, `_build/` ve artifact `.gdignore` dosyaları yerel kabul için oluşturuldu;
bunlar patch'e taşınan özellik değişiklikleri değildir. İlk yanlış yorumlayıcı
çağrısı kabul sonucu sayılmadı; raporlanan kontrol Python koşusudur.

## Claude / kullanıcıya açık noktalar ve art

- Ücretsiz ilk sözleşme, altı yuvalı uzman profilleri ve **satılan yuvaların
  dolmaması** öneridir; kullanıcı normal tekrar dolan mağaza isterse yeni arz
  bütçesi ölçülerek karar verilmelidir.
- Beş viewport'ta sayfa başlığı, katıl düğmesi, 6 paketli iki sıra, uzun TR adlar,
  dört haneli mana fiyatları, fare etkileşimi ve paket açılışı GPU kabulü bekler.
  Yeni havuzlarda herkes gövde satmadığı için GPU gövde-alım fixture'ı açıkça
  kule ustasını seçer. Katılım/pager yapısı CPU'da doğrulandı; bu görsel kanıt değildir.
- Yeni art gerekmiyor. Portre veya özel artefakt kimliği istenirse yalnız Penpot
  kaynağı/ihracatıyla eklenmeli; şu an kullanılan mevcut ikonlar yukarıdaki tabloda.
- `docs/DECISIONS.md` kullanıcı kararını uygulama önerilerinden ayırır;
  `TODO.md` AM8 genel kabulü GPU/inceleme nedeniyle açık tutar.
