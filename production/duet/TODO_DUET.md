# Duet — yeniden çizilecekler (kullanıcı oyun testi, 13 Ara 2026)

Duet'in bir sonraki `duet-*` gönderiminde yapılacak görsel işler. Claude yalnız bağlar; tasarım kararları
`docs/UI_RULES.md` ve `docs/prompts/DUET_UI_POLISH_PROMPT.md` kurallarına uyar. Her teslim 1× ve 2× PNG, manifest
girdisi, boyut ve özetle gelir.

Önceki entegrasyon turlarında Duet gönderimlerinde bulunamayan 25 istek (fiyat glifleri, 48 px rün render'ları,
derece şeritleri, yapı render'ları, ikonlar…) ayrıca açık: [`DUET_REQUESTS.md`](DUET_REQUESTS.md).

## Paneller

- [ ] **"Bir kamp düştü" eser seçim paneli** baştan tasarlanacak. Kartların altındaki boncuk/nokta sırası (◆◆◆◆)
  kötü duruyor; yerine yeni bir derece/nadirlik işareti ya da hiç işaret yok. Kaynak: `ui/relic_reward.gd`,
  `ui/structure_decision.gd` `_relic_card`.
- [ ] **Yükleme ekranı** yeniden tasarlanacak (arka plan, başlık, ilerleme göstergesi). Ekran önceden render
  edilmiş bir video döngüsü olarak oynatılacak; Duet sahneyi/görseli verir, Claude videoyu çekip donmayı çözer.
- [ ] **Kale mektubu ikonları:** her mektup kaynağı için ayrı ikon (nereden geldiğine göre). Renk dili mektubun
  riskli mi sıradan mı olduğunu göstersin. Liste satırı boyutunda (HUD sol üst, `Kale mektubu` satırı).
- [ ] **Üst bar: sonraki dalga düşmanları.** Her düşman türü için küçük ikon (mevcut 164 portreden küçültülmüş
  olabilir) ve sağ alt köşede sayı rozeti ("5" gibi) için rozet plakası.
- [ ] **37 yeni rün eseri ikonu** (`artifact.<id küçük harf>`, mevcut eser ikonlarıyla aynı boyut ve dil). Şimdilik aynı rünün
  mevcut ikonunu kullanıyorlar (`data/artifacts_v3.json` `new`): `V3_GLACIER_EDGE`, `V3_TIDE_CALLER`, `V3_DEEP_CURRENT`, `V3_SPRING_RAIN`, `V3_GRANITE_FIST`, `V3_QUARRY`, `V3_SLINGSTONE`, `V3_SHATTERED_ARMOR`, `V3_SUNSTONE`, `V3_LONG_RAY`, `V3_GLARE`, `V3_DAWN_PRAYER`, `V3_OPEN_VEIN`, `V3_BLOOD_PACT`, `V3_HEAVY_STAR`, `V3_CRATER`, `V3_FAR_SKY`, `V3_EMBER_FALL`, `V3_MAGMA_HEART`, `V3_WIDE_CALDERA`, `V3_RESTLESS_PEAK`, `V3_SCORCH`, `V3_BEDROCK`, `V3_QUAKE_LINE`, `V3_TIRELESS`, `V3_STINGER`, `V3_SWARM_SKY`, `V3_BUSY_HIVE`, `V3_CRYSTAL_LENS`, `V3_DEEP_MARK`, `V3_LONG_HARVEST`, `V3_MANA_SPRING`, `V3_WIDE_SIGHT`, `V3_GALE`, `V3_HIGH_WIND`, `V3_EYE_OF_STORM`, `V3_TAILWIND`.
- [ ] **İnanç ağacı baştan çizilecek.** Projede Duet'in yeni ağaç tasarımı bulunmuyor (oyunda eski
  `ui/faith_tree_view.gd` görünümü); düğümler, kenarlar, rütbe işaretleri ve arka plan yeniden tasarlanacak.
- [ ] **İnanç ağacına "Koşuyu bitir" düğmesi** görseli.

## Dünya

- [ ] **Bütün yollar** yeniden tasarlanacak (yalnız karlı biyom değil; yol kenarlarında parlak sarı/mavi çizgiler
  görünüyor, Claude ışık hatasını ayrıca inceliyor). Nehir, lav ve buz yolları akış efektine uygun olmalı (Claude
  gölgelendiriciyle akıtıyor).
- [ ] **Düşman kampı zemini:** kamp yapılarının tek tek altlıkları kalkacak. Kampın tamamının altına, bütün kamp
  bölgesini belli eden ayrı bir zemin karosu seti (kenar, köşe, iç).
- [ ] **Düşman yolu göstergesi** ve **hangi kamptan çıkacağı ikonları** Duet tarafından henüz yeniden
  tasarlanmadı: yol işaretleri ve kamp çıkış ikonları gösterge varlığı olarak teslim edilecek.

## Metinler (kullanıcı 13 Aralık: "oyundaki tüm açıklamalar Duet'in tek dosyada düzenleyebileceği şekilde elden geçsin")

- [ ] **Metin kitabı:** `production/text/RUNECRAFT_TEXTS.json` — oyundaki 3.791 metnin hepsi tek dosyada (rünler ve yetenekler,
  mekanikler ve durumlar, inanç ağacı, eserler, düşmanlar, kuleler, tüccarlar, yapılar, kale mektupları, mühürler, tanıtımlar,
  arayüz). Kurallar `production/text/README.md`: yalnız `tr` / `en` değişir; `keep` listesindeki `{yer tutucu}` ve
  `[bbcode]` aynen kalır; `max` karakteri aşılmaz; kimlik eklenmez, silinmez. Amaç: anlaşılır, kısa, oyun terimleri her
  yerde aynı, TR ve EN birebir aynı anlam; taşan açıklamaları kısalt (oyun testinde tanıtım kartları ve ipuçları taştı).
  Kontrol: `python3 tools/text_book.py check`. Teslim: düzenlenmiş dosya bir `duet-*` dalında; Claude `import` ile oyuna alır.

## Notlar

- Kaledeki kafatası ikonu ile eski ikon üst üste biniyor; Claude eski ikonu kaldırır, gerekirse tek yeni ikon
  istenir.
