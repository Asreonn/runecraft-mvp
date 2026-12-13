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

## Notlar

- Kaledeki kafatası ikonu ile eski ikon üst üste biniyor; Claude eski ikonu kaldırır, gerekirse tek yeni ikon
  istenir.
