> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/VFX_ABILITIES_C2_REJECTED.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# C2 · Rün yeteneklerinin VFX uygulaması

Claude'un `VFX_PER_ABILITY_V1.md` tasarımındaki 14 aile ve 70 yetenek,
derleyicinin yetenek kimliği üzerinden kendi katman tarifini alıyor.
Tarifte karşılığı olmayan görsel olaylar v2 element ve olay şablonunu
kullanıyor. Aşıların taşıdığı renk mevcut derleme kuralına bağlı.

## Aileler ve zoom 24 incelemesi

| Aile | Beş yeteneğin ekran imzası |
| --- | --- |
| Ateş | Yukarı yalayan vuruş ve közler, gövdeye tutunan yanma, yol boyunca alevli ve 1,5 saniyelik is izi, komşulara sıçrayan damlacıklar ve zemini izleyen turuncu ısı cephesi. |
| Buz | Beyaz vuruşla açılan beş kırık, aşağı süzülen üşütme kristalleri, tabandan büyüyen ve çözülürken parçalanan buz, yere yakın ikincil parçalar, kırağı ve dik sivri uçlu nova çeperi. |
| Elektrik | Yukarıdan kısa zikzak ve kıvılcım, hedefler arası 0,12 saniyelik sekmeler, gövde çevresindeki statik elektrik, 0,30 saniye toplanıp beyaz açılan aşırı yük, gelen koldan ayrılan çatallar. |
| Zehir | Patlayan yeşil kabarcıklar, ayak çevresinde birikim başına bir nokta, mor kırık şifa işareti, komşulara yaylanan sporlar ve koyu yeşil toksin kabuğu. |
| Su | Köpüklü sıçrama tacı ve düşen damlalar, ıslak parlaklık, gerçek ıslak basınç seviyesine göre dolan sütun, halka içinde fışkıran dekompresyon ve yol yönünde kayan köpük tepeli basınç dalgası. |
| Taş | Tozlu kaya vuruşu, dökülen gri zırh plakaları, komşu hedeflere uçan taş parçaları, yol boyunca açılan çatlak ve sıçrayan taşlı sersemletme halkası. |
| Işık | Kule namlusundan altın gövdeli ve açık çekirdekli ışın, kamaştıran yıldızlar, geçiş noktasında parlama, kristalden dağılan renkli ışınlar, işaretli hedefe inen sütun ve hale. |
| Kan | Aşağı damlayan kanama, çift atımlı yoğunluk, kavisli yara izi, kızıl damlacık patlaması ve zeminde iz, bağlantı boyunca yürüyen damar darbesi. |
| Meteor | İniş işareti, yanan taş ve krater, gerçek yarıçaplı tozlu çarpma, alev taşıyan parçalar, çatlaklı artçı halka ve aralıklı ufak meteorlar. |
| Volkan | Koyu kabuklu yaylı lav topu, iniş noktasında sıçrama, yükselen patlama sütunu, kabarcıklı lav havuzu, kor ve ısı kırılmasıyla tüten krater. |
| Golem | Toprak tozlu yumruk, yosun tonlu taş plakalar, zemin çatlağı ve sıçrayan kayalar, engelleme flaşı ve toz izi, ayak adımlarından çıkan sarsıntı halkaları. |
| Kovan | Kehribar çene kıvılcımı, kabuğu açılan yumurta ve böcekler, hedefe yönelen sürü, noktalı sekme izi, kovanın kehribar nabzı. |
| Mana | Hedeften kuleye akan camgöbeği parçacıklar, yükselen hasat rünü, havada kalan işaret, gecikmeli saydam vuruş kopyaları ve büyüyen kristaller. |
| Rüzgâr | Kısa girdap, noktada birleşen çizgiler, yolun tersine akan esinti, yol boyunca helezon ve yukarı genişleyen hortum. |

İlk GPU turunda sarı yerleştirme halkası alan kenarlarıyla yarışıyordu.
Son çekim düzeneği yerleştirme efektini temizliyor. Zehir noktaları ve
kabarcıklar, zırh parçaları ve damar bağı ikinci turda kontrast kazandı.
Zoom 8, aynı tarifleri oyunun yakın kamera boyutunda gösteriyor.

## Uygulama ve kapsam

- Savaş olayları derlenmiş yetenek kimliklerini, rün derecesini ve gerçekleşen
  kritik bayrağını iletir. Durum gözlemcisi canlı birikim ve basınç kayıtlarını
  okur. Canlı alanların yarıçapı, yol örnekleri ve iniş konumları simülasyondan
  gelir. Kritik yıldızla birlikte mevcut ses yöneticisi kısa bir pop çalar.
- GL Compatibility kartları tek, sabit kapasiteli GPU MultiMesh halkasında
  yürür. Mevcut flipbook, ışın ve bozulma kiti de kullanılır. Sık temaslar
  yetenek ve hedefe göre birleştirilir. Low ön ayarı mevcut köz kapasitesini
  korur. Ekran bozulması high ve ultra ön ayarlarında çalışır.
- Gatekeeper'dan bir maske alındı. İzin, kaynak yolu ve SHA-256 çalışma zamanı
  klasöründeki makbuzda. Oyun etkileri için mevcut paketler ve prosedürel
  kit kullanıldı. Dağıtım paketinde yeni çalışma zamanı dosyasının PNG'si var.
- Python ve Godot aynı mekanik tanımını okur. Kabulde mevcut kayıt testleri,
  derleyici paritesi ve başlangıç ile adayın savaş izi kullanıldı.

## Kabul kayıtları

- GPU çekimi Intel RPL-S, Mesa 26.2.4 ve GL Compatibility ile çalıştı.
  70 yetenek, 34 kritik varyantı, iki derece ve iki kamera boyutu toplam
  416 vaka oluşturdu. Üç zaman örneğiyle 1.248 PNG doğrulandı. 14 aile
  panosunun tamamı zoom 24'te incelendi. Godot süreç kapanışındaki GL kaynak
  temizleme uyarıları ham logda. Çekimde betik veya shader derleme hatası
  görülmedi.
- Yetenek kataloğu 737/737, v2 motoru 292/292, VFX savaş izleri 79/79 ve
  element taşıma 1.158/1.158. G5/G1 tarif görsel kütlesi en az 2,050.
  Hedefli ses ve kalkan tekrarında 312/312.
- Python tam koşu son teste ulaştı. 50 unittest grubunda 561 deneme, 557
  başarılı ve 4 atlama kaydedildi. Ek kontroller arasında 203/203 mekanik
  karşılaştırması ve 1.299/1.299 denetim var. Derleyici paritesi 3.098/3.098
  genel, 219/219 seçilmiş aşı, 31/31 test alanı ve 650/650 yönlü Rüzgâr tarifinde
  geçti.
- Sandbox 52 simülasyon saniyesi ölçtü. 71 doğan düşman, 60 öldürme, 0
  kaçak, 1.846,7 gerçek hasar ve 35,51 gerçek DPS. Sonuç `SANDBOX_RESULT_OK`.
- Godot editör içe aktarımı ve yerleşim denetimi geçti. Yalıtılmış kopyaya
  doğrulama için ana ağaçtan alınan üç onaylı varlık, proje işaretleri ve
  görsel baseline dosyaları yama dışında tutuldu.
- Tam Godot başlatması süreç sınırına düşman şeridi testinde ulaştı. O ana
  kadar 48 dosya sonuç üretti. İlk çalıştırmadaki iki ses denetimi eski
  olay sayısını ve her olay için bir Ogg dosyasını varsayıyordu. Test,
  projeye eklenen üretilmiş kritik pop'u doğrudan sınayacak şekilde düzeltildi.
  Kalan dosyaların ve tekrarların sonuçları aşağıya eklenecek.

Ham çekimler ve sayısal sonuçlar `repo/tests/artifacts/vfx_abilities/` altında.


## CPU kıyası

`tools/vfx_bench.gd --cpu-only`, her satırda 600 örnek, sekiz senaryo ×
dört ön ayar. Başlangıç ve aday 69/69 araç kontrolünden geçti. W25 savaş izi
tüm ön ayarlarda `772068cec9bec1954ccd464df15c082ce1b8bef74c2a462cb7823b3df26d8a7f`.
Bu kısa W25 örneği beş Volkan tarifini canlı oyunda çalıştırdı. Yapay saldırı,
durum ve alan yükleri mevcut genel VFX girişlerinden geçiyor.

### İlk tam eşleme, p95 (ms)

| Senaryo | Low | Medium | High | Ultra |
| --- | ---: | ---: | ---: | ---: |
| wave | 15.559 → 13.022 (-2.537) | 13.186 → 12.368 (-0.818) | 14.028 → 13.612 (-0.416) | 14.193 → 11.666 (-2.527) |
| attacks1 | 6.277 → 4.923 (-1.354) | 6.548 → 5.163 (-1.385) | 6.943 → 6.428 (-0.515) | 7.949 → 6.163 (-1.786) |
| attacks10 | 10.697 → 7.991 (-2.706) | 9.627 → 8.878 (-0.749) | 9.844 → 8.162 (-1.682) | 11.411 → 9.094 (-2.317) |
| attacks30 | 17.776 → 15.163 (-2.613) | 17.295 → 17.467 (+0.172) | 16.500 → 18.390 (+1.890) | 17.735 → 17.478 (-0.257) |
| attacks50 | 22.586 → 27.585 (+4.999) | 24.924 → 23.596 (-1.328) | 24.215 → 23.198 (-1.017) | 24.948 → 24.108 (-0.840) |
| attacks100 | 38.696 → 37.696 (-1.000) | 37.822 → 38.692 (+0.870) | 38.459 → 39.884 (+1.425) | 36.449 → 41.765 (+5.316) |
| statuses | 9.269 → 8.825 (-0.444) | 7.764 → 10.125 (+2.361) | 7.405 → 9.241 (+1.836) | 6.889 → 13.378 (+6.489) |
| aoe | 4.815 → 5.075 (+0.260) | 4.797 → 5.154 (+0.357) | 5.377 → 6.293 (+0.916) | 5.255 → 5.760 (+0.505) |

İlk tam kıyasta 32 satırdan altısı +1,5 ms sınırını aştı. Bu satırlar,
aynı senaryo ve ön ayar için başlangıç/adayı sırayla çalıştıran tekrar
ölçümüne alındı.

## Claude incelemesi

Aile sayfaları `sheets/<aile>.png` altında. Claude'un birleştirme öncesi görsel
onayı açık. Özellikle yüksek dereceli Zehir işaretlerinin kalabalıkta birbirini
örtme eşiği ve yüksek/ultra kırılmasının yoğunluğu oynanışta değerlendirilebilir.