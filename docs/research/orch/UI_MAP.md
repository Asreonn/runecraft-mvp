# RuneCraft UI Panel, Çerçeve ve Boyut Haritası (Araştırma Raporu — Raund 2)

Tarih: 2026-11-22  
Kapsam: Salt-okunur UI panel/çerçeve analizi, 9-slice uyuşmazlıkları, boyut/alan sabitleri, kayıp yetenek ikonları ve rün detay ekranı mimari haritası.  
Bağlayıcı Kararlar Referansı: `docs/DECISIONS.md`, `work/orch/COMMON.md`, `work/r_ui_map/TASK.md`, `work/r_ui_map/REVIEW_1.md`.

---

## 1. Panel Çerçevesi Çizen Kod Yolları, Dokular ve 9-Slice Analizi

Oyunda panel ve çerçeve çizimi yapan ana altyapı `ui/tex_box.gd` (`StyleBox` türevi) ve onu yapılandıran `ui/skin.gd` dosyasından geçmektedir. Ayrıca `ui/rune_ui.gd`, `ui/hud.gd`, `ui/style_v8.gd`, `ui/spec_web_view.gd`, `ui/card_v8.gd` ve `ui/craft_table.gd` içerisinde doğrudan doku, 9-slice ve bölge çizimleri mevcuttur.

### 1.1. Kod Yolları (Dosya ve Doğrulanmış Satır Referansları)

1. **`ui/tex_box.gd` (StyleBox çizim motoru)**:
   - `L17-21`: `texture`, `margin` (1x tasarım pikseli), `tex_scale` (varsayılan 2.0), `expand` (dışa taşma payı), `modulate`.
   - `L35-79` (`_draw`): 9-slice hesaplaması ve 3×3 ızgara çizimi.
     - `L45-48`: `xs`, `ys` hedef koordinatları; `us`, `vs` doku kaynak koordinatları (`margin * tex_scale`).
     - `L57-69`: Üst kenar (`i=1, j=0`) için `clean_top_u` döşeme ve sol speküler geçiş poligonu (`hi_w = minf(dst.size.x * 0.42, 220.0)`, `Color(1,1,1,0.34) -> Color(1,1,1,0.0)`).
     - `L70-79`: Kenarlar ve merkez için `tile_edges_x`, `tile_details`, `tile_center_*` dallanması. `tile_center_y = false` ve `tile_details = false` olduğunda dikey kenarlar (`i=0, j=1` ve `i=2, j=1`) `_draw_tiles`'a girmeyip `draw_texture_rect_region` ile sündürülür (stretched).
   - `L81-100`: `top_frieze`: Üst 12px taş kenarlık boyunca vektörel rün staves çizimi (`ui/ui_primitives.gd`).
   - `L102-120`: `lit_keystones`: 4 köşeye cyan keystone elmas çizimi.
   - `L122-146` (`_draw_tiles`): `whole_runs` mantığına göre doku tekrarı / sündürme.

2. **`ui/skin.gd` (Doku ve Stil Yöneticisi)**:
   - `L46-58` (`RUNE_PANEL`): Panel anahtarlarının Rün Dili doku haritası:
     - `hud8_craft_panel`: `["rune/panel__hud-tall", Vector4(30, 30, 30, 34), Vector2(429, 464), true, 2, true]`
     - `hud8_merchant_panel`: `["rune/panel__hud-tall", Vector4(30, 30, 30, 34), Vector2(429, 464), true, 2, true]`
     - `hud8_travel_panel`: `["rune/panel__hud-tall", Vector4(30, 30, 30, 34), Vector2(429, 464), true, 2, true]`
     - `hud8_meta_panel`: `["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 2, false]`
     - `hud8_resources`: `["rune/panel__plaque", Vector4(18, 16, 18, 26), Vector2(440, 760), false, 0, false]`
     - `hud8_wave`: `["rune/panel__plaque", Vector4(18, 16, 18, 26), Vector2(440, 760), false, 0, false]`
     - `hud8_tower`: `["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 0, false]`
     - `hud8_inspector`: `["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 2, false]`
     - `panel8`: `["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 2, false]`
     - `panel9_v2`: `["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 0, false]`
     - `panel13_thin`: `["rune/panel__hud-small", Vector4(28, 28, 28, 32), Vector2(318, 362), false, 0, false]`
   - `L64-69` (`SAFE_SLICE`): 9-slice güvenli örnekleme payları (1x):
     - `rune/panel__hud`: `Vector4(34, 34, 34, 46)`
     - `rune/panel__hud-tall`: `Vector4(34, 34, 34, 46)`
     - `rune/panel__hud-small`: `Vector4(34, 34, 34, 46)`
     - `rune/panel__plaque`: `Vector4(22, 21, 22, 28)`
   - `L71-110` (`box`): `SAFE_SLICE` ile `TexBox` oluşturulması.
     - `L80-81`: `rb.expand = Vector4(8, 8, 8, 20)` (`panel__plaque` için) veya `Vector4(8, 8, 8, 8)` (diğer paneller); `rb.tile_edges_x = true`.

3. **`ui/rune_ui.gd` (Rün Dili Bileşen Fabrikası)**:
   - `L30-33` (`PANEL_RIM`): Panel taş kenarlık kalınlık sabitleri (`hud: (12, 12, 12, 24)`, `plaque: (10, 7, 10, 7)`).
   - `L189-242` (`SectionHeadControl`): Prosedürel başlık kontrolü (22×22 sekizgen rozet, sigil, outline'lı başlık, sayaç ve çizgi; `panel__section-head*.png` dokularını KULLANMAZ).
   - `L250-274` (`lintel`): `panel__header-band` (9-slice margin `Vector4(68, 18, 68, 24)`, `clean_top_u = Vector2(520, 584)`, `tile_center_x = true`).
   - `L276-299` (`title_banner`): `meta__title-banner__*` (9-slice margin `Vector4(78, 20, 78, 26)`, `tile_center_x = true`).
   - `L301-325` (`number_box`): `data__number-box__*` (9-slice margin `Vector4(20, 20, 20, 24)`, `expand = (6,6,6,6)`, `tile_edges_x = true`).
   - `L399-422` (`icon_button`): `button__<family>__<state>` çizimi (`expand_margin = (8, 8, 8, 13)`).
   - `L454-469` (`skin_speed_button`): `button__speed-*` (`region_rect = Rect2(16, 16, 80, 90)`).

4. **Diğer Kod Yollarındaki Dokular ve StyleBox Yapılandırmaları**:
   - `ui/hud.gd:910-919` (`_rune_tab`): `rune/button__tab-craft__*` ve `tab-merchant__*` dokularını `Vector4(52, 18, 52, 22)` 9-slice payları, `expand = Vector4(8, 8, 8, 14)` ve `tile_center_x = true` ile kullanır.
   - `ui/style_v8.gd:40-55` (`skin_button`): `rune/button__<secondary|primary|danger>__*` dokularını `Vector4(26, 18, 26, 22)` 9-slice payları, `expand = Vector4(8, 8, 8, 13)` ve `tile_center_x = true` ile yapılandırır.
   - `ui/spec_web_view.gd:528-540`: Sekme butonu için `rune/button__secondary__normal` dokusunu `Vector4(26, 18, 26, 22)` payları, `expand = Vector4(8, 8, 8, 13)` ve `tile_center_x = true` ile kullanır.
   - `ui/hud_tooltip.gd:34-37`: Tooltip penceresi `panel__tooltip__*.png` dokularını kullanmaz; `RU.flat_box` (`Color("#25283C", 0.97)`, `Color("#9EA6BE")`, köşe 10, kenarlık 2) ile prosedürel çizilir.
   - `ui/card_v8.gd:80-94, 281-292`: `panel__card__normal`, `hover`, `selected`, `disabled` dokularını 9-slice kullanmadan `TextureRect.STRETCH_SCALE` ile doğrudan `base_size + Vector2(8, 8) = 108×158` boyutuna ölçekler.
   - `ui/craft_table.gd:830-844`: `COLLAR_BEAD_REGION` boncuk dokusunu (`card__grade-beads__g1`) sekizgen yaka köşelerindeki 4 diyagonal pah üzerine çizer.

---

### 1.2. Panel Dokuları, PIL Ölçümleri ve Kodda Kullanım Durumu

Tüm dokular `RGBA` modundadır ve `@2x` retina standardında Penpot'tan dışa aktarılmıştır (`tex_scale = 2.0`):

| Doku Dosyası (`assets/ui/rune/`) | PIL Piksel Boyutu (G×Y) | Alfa Dış Boşluk (L, T, R, B) | Katı Taş / Bbox (G×Y) | Kodda Kullanım Durumu ve Notlar |
|---|---|---|---|---|
| `panel__hud.png` | 752 × 576 | (15, 15, 10, 12) [katı pay: B=24] | 727 × 549 | `RUNE_PANEL` (meta, tower, inspector, panel8, panel9_v2) |
| `panel__hud-tall.png` | 632 × 896 | (15, 15, 10, 12) [katı pay: B=24] | 607 × 869 | `RUNE_PANEL` (craft, merchant, travel) |
| `panel__hud-small.png` | 512 × 296 | (15, 15, 10, 12) [katı pay: B=24] | 487 × 269 | `RUNE_PANEL` (panel13_thin) |
| `panel__plaque.png` | 912 × 172 | (16, 16, 10, 14) [katı pay: B=26] | 886 × 142 | `RUNE_PANEL` (resources, wave) |
| `panel__header-band.png` | 800 × 138 | (16, 16, 16, 24) | 768 × 98 | `ui/rune_ui.gd:259` (`lintel`) |
| `panel__center.png` | 1152 × 824 | (13, 16, 10, 16) | 1129 × 792 | **Kodda kullanılmıyor** (eski/yedek varlık) |
| `panel__section-head.png` | 712 × 120 | (16, 40, 14, 40) | 682 × 40 | **Kodda kullanılmıyor** (`SectionHeadControl` prosedürel) |
| `panel__section-head-wide.png` | 1352 × 120 | (16, 40, 14, 40) | 1322 × 40 | **Kodda kullanılmıyor** (`SectionHeadControl` prosedürel) |
| `panel__section-head-count.png`| 752 × 120 | (16, 40, 154, 40) | 582 × 40 | **Kodda kullanılmıyor** (`SectionHeadControl` prosedürel) |
| `panel__title-line.png` | 872 × 120 | (16, 40, 38, 40) | 818 × 40 | **Kodda kullanılmıyor** (`SectionHeadControl` prosedürel) |
| `panel__tooltip__down.png` | 592 × 256 | (16, 16, 11, 20) | 565 × 220 | **Kodda kullanılmıyor** (`RU.flat_box` kullanılıyor) |
| `panel__tooltip__up.png` | 592 × 256 | (16, 20, 11, 4) | 565 × 232 | **Kodda kullanılmıyor** (`RU.flat_box` kullanılıyor) |
| `panel__tooltip__right.png` | 624 × 230 | (16, 16, 20, 6) | 588 × 208 | **Kodda kullanılmıyor** (`RU.flat_box` kullanılıyor) |
| `panel__card__normal.png` (ve hover, pressed, selected, disabled) | 432 × 614 | any=(12, 12, 10, 16), solid=(13, 13, 13, 28) | 410 × 586 | `ui/card_v8.gd`: 9-slice yok, STRETCH_SCALE ile ölçeklenir |
| `panel__card__focus.png` | 432 × 614 | any=(0, 0, 0, 11), solid=(6, 6, 6, 18) | 432 × 603 | Diğer kartlardan farklı padding; odak halkası dışa taşar |

---

### 1.3. 9-Slice ve Kenar Bandı Uyuşmazlıkları Analizi

#### (a) Üst Kenarda Boşluk / Eksik Parça ve Speküler Basamak Kök Nedeni:
1. **Orijinal Dokudaki Speküler Vurgu Durumu**:
   - `panel__hud.png` üst taş kenarlığında (y=16..40) sol köşe diliminde (`x=60..67`, y=21..23) parlak beyaz bir speküler vurgu çizgisi (`RGB=(242, 245, 251)`) bulunur.
   - Sağ köşe diliminde ise (`x=684..752`, y=21..23) bu speküler vurgu **hiç yoktur**; mat gri taş tonu (`RGB=(198, 206, 223)`) yer alır.
2. **`clean_top_u` Şeridinin Dokusal Uyumsuzluğu**:
   - `clean_top_u` değeri (`panel__hud` için `x=612..654`), rün tekrar etmesin diye dokunun yalnızca 42 piksellik (21 tasarım px) düz mat gri (`RGB=(198, 206, 223)`) bir şeridini alır.
   - Sol köşe (x=0..68 px @2x / 0..34 px @1x) biter bitmez `clean_top_u` döşenmeye başlar; bu şeritte speküler çizgi olmadığı için sol köşeden hemen sonra sert bir ton farkı oluşur.
3. **`tex_box.gd:64-68` Yapay Vurgu Poligonunun Basamak Hatası**:
   - `tex_box.gd:64-68`, bu kesintiyi yumuşatmak için `hi_w = minf(dst.size.x * 0.42, 220.0)` uzunluğunda sol tarafa bir poligon çizer. Poligon `Color(1, 1, 1, 0.34)` değerinden `Color(1, 1, 1, 0.0)` değerine alfa geçişi yapar (aniden kesilmez).
   - **Kusur**: Poligonun başlangıçtaki yarı saydam rengi (`Color(1, 1, 1, 0.34)` altındaki `(198, 206, 223)` ile birleştiğinde), sol köşedeki saf parlak `RGB=(242, 245, 251)` değerini tutturamaz. Bu nedenle x=34 tasarım pikseli birleşiminde gözle görülür bir basamak dikişi kalır.
   - Ayrıca poligon panelin en fazla %42'sinde sönümlendiği için, sağ köşeye doğru gidildikçe üst kenar çizgisi tamamen kaybolur ve sağ köşe diliminde de speküler vurgu bulunmadığından kullanıcı tarafından "üst kenarda eksik parça / boşluk" olarak algılanır.
4. **`panel__header-band.png` Speküler Uyuşmazlığı (`ui/rune_ui.gd:259`)**:
   - `lintel` kontrolünde kullanılan `panel__header-band.png` dokusunda sol tarafta (`x=140..150`, y=21..23) `RGB=(242, 245, 251)` parlak speküler vurgusu varken, `clean_top_u = Vector2(520, 584)` şeridinde aynı y hizasında mat `RGB=(198, 206, 223)` rengi mevcuttur. Döşeme başladığında sol köşeden orta banda geçişte belirgin bir dikiş oluşmaktadır.

#### (b) Alt Kenarın ve Dikey Kenarların Sündürülmüş Görünmesinin Kök Nedeni:
1. **`SAFE_SLICE` Alt Payının İç Zemini Dilimlemesi**:
   - `SAFE_SLICE` alt kenar payını HUD panellerinde `46` (dokuda 92 px, y=484..576) olarak belirlemiştir.
   - Oysa dokuda y=484..508 arası (24 px @2x = 12 px @1x) panelin iç koyu lacivert zeminidir (`RGB=(35, 38, 58)`). İç pah eğimi y=508'de, katı taş kenarlık ise ancak y=512'de başlamaktadır.
   - Aynı durum `panel__plaque.png` için de geçerlidir: `SAFE_SLICE` alt payı `28` (dokuda 56 px, y=116..172) verilmiştir; ancak y=104..116 arası iç lacivert alandır ve dilim tam iç zemin ile pah birleşimini kesmektedir.
2. **`_draw_tiles` Tekrarlama Algoritması ve Dikiş Bozulması**:
   - `skin.gd:81` `tile_edges_x = true` yapar; `tex_box.gd:76` alt kenar için `whole_runs = false` modunda `_draw_tiles()` çağırır.
   - Dokunun orta kısmı 616 px (@2x) -> `natural.x = 308 px` (@1x).
   - Panel 308 px'den geniş olduğunda (ör. 426, 440, 456 px): Döngünün 1. adımında dokunun 616 piksellik orta kısmı 308 piksele çizilir. 2. adımda kalan kısım için dokunun sol başı (x=68) tekrar çizilir. Alt kenarlık homojen olmayıp 3D taş derzleri içerdiğinden, x=308 hizasındaki bu dikiş alt kenarlıkta çift görüntü ve sündürülmüş taş etkisi yaratır.
3. **Dikey Kenarların (Sol ve Sağ) Sündürülmesi (`Stretching`)**:
   - `ui/skin.gd:81` yalnızca yatay kenarlar için `rb.tile_edges_x = true` atar; `tile_center_y` ve `tile_details` ise `false` kalır.
   - `ui/tex_box.gd:71-73` içinde:
     - `across = i == 1 and ...` (sol ve sağ sütunlar `i=0` ve `i=2` olduğu için `across = false`).
     - `down = j == 1 and (tile_details or tile_center_y)` (`tile_details` ve `tile_center_y` `false` olduğu için `down = false`).
   - Sonuç olarak sol ve sağ dikey kenarlar (`i=0, j=1` ve `i=2, j=1`) `_draw_tiles()` döngüsüne HİÇ GİRMEZ!
   - `tex_box.gd:79` doğrudan `draw_texture_rect_region` çağırarak bu dikey bölgeleri hedef yüksekliğe sündürür (stretch). Panellerin dikey kenarlarındaki taş dokuları ve derzler panel uzadıkça dikeyde sünmüş görünür.

---

## 2. HUD Bileşenleri: Boyut Sabitleri, Ayrılan Alan ve Tipografi Haritası

### 2.1. Üst Çubuk (Top Bar) — `ui/hud_status.gd`, `ui/hud.gd`

- **3 Bölgeli Bütçe ve Dinamik Düzenleme Motoru (`layout_top_bar`)**:
  - Üst çubuk sabit genişlikte değildir; ekran genişliğine (`vp_w`) ve içerik minimum boyutlarına göre 3 bölgeye dinamik bütçe ayırır:
    - **Sol Bölge (`ResourcesPlaqueV8`)**: Başlangıçta `RES_MIN_W = 324.0` (`ui/hud_status.gd:16, 39`) ve `RU.BAR_H = 44.0`. Ancak `update_counters()` (`ui/hud_status.gd:123-127`) ve `layout_top_bar()` (`ui/hud_status.gd:276-291`) plaket genişliğini `maxf(RES_MIN_W, resources_plaque.get_combined_minimum_size().x)` ile dinamik olarak büyütür.
    - **Sağ Başlangıç**: `right_start = vp_w - RU.EDGE(24) - RU.RP_W(472)`.
    - **Orta Bölge (`WavePlaque` + Başlat Butonu)**: `_top_center()` içinde başlangıçta `offset_left = 700, offset_right = 1220` (520 px, min 460 px) verilir (`ui/hud_status.gd:165-167`). Ancak `layout_top_bar()` (`ui/hud_status.gd:308-328`) genişliği `WAVE_W = 568.0` hedef değerine çeker; metin sığmazsa `620.0` piksele kadar genişletir.
  - **Sıkışıklık Kök Nedeni**:
    - Plaketlerin iç dolgusu `PLAQUE_PAD = 24.0` (sol ve sağdan toplam 48 px) geniştir.
    - `avail_center < 480.0` olduğunda `compact = true` olur; hız butonları 34 px'den 30 px'e, aralıkları 5 px'den 4 px'e düşürülür.
    - `free_center < 400.0` olduğunda `mana_rate` etiketi gizlenir ve kaynak plaketi 212 px'e kadar büzülür.
    - Dalga başlığı etiketi (`hud.wave_lbl`) 17 font boyutundan 11'e (gerekirse 10'a) kadar küçültülür. 1280×720 gibi dar çözünürlüklerde orta alan 340-400 px arasına sıkışarak tipografinin aşırı küçülmesine ve hız butonlarının daralmasına yol açar.
- **Kaynaklar Plaketi Elemanları**:
  - Mana İkonu: `22×22` px; Mana Değer Etiketi: Font `17` bold, `RU.INK`; Gelir Hızı Etiketi: Font `13` bold, `RU.GOOD`.
  - Ayırıcı Oluk: Sol/sağ 8 px marjin, Oluk `2×22`, Dudak `1×22`.
  - Taş İkonu: `22×22` px; Taş Değer Etiketi: Font `17` bold, `RU.INK`.
- **Dalga Plaketi Elemanları**:
  - Dalga İkonu: `20×20` px; Dalga Başlığı Etiketi: Font `17` head (küçülme sınırı `10`), `RU.INK`.
  - Düşman Sayacı: İkon `18×18` px, Sayı Font `17` bold (min genişlik 28 px).
  - Hız Butonları (4 adet): Normalde `34×26` px (aralık 5 px); kompakt modda `30×26` px (aralık 4 px).
- **Dalgayı Başlat Butonu (`hud.start_btn`)**:
  - Genişlik: Dinamik `clamp(text_w + pad, 196.0, want_w)`, Yükseklik: 40 px, Konum: `offset_top = 76`. Font: `14` head.

---

### 2.2. Tüccar Paneli — `ui/merchant_panel.gd`, `ui/merchant_skin.gd`

- **Panel Boyutları**:
  - Dış Panel Genişliği: `RP_W = 472.0`, Kenar Payı: `RP_PAD = 23.0`.
  - İç Kullanılabilir Genişlik: `INNER_W = 426.0`.
- **Kart Sıkışması ve `CARD_TRIES` Kök Nedeni**:
  - Kart genişlik deneme dizisi: `CARD_TRIES = [96.0, 90.0, 84.0, 78.0, 72.0, 66.0, 60.0]` (`ui/merchant_panel.gd:24`).
  - Başlangıç değeri `96.0` pikseldir: `4 sütun × 96 px + 3 aralık × 14 px = 426 px == INNER_W`. Yani kartlar **yatay genişlik taşması yüzünden değil**, dikey yükseklik kısıtı yüzünden küçültülmektedir!
  - `_layout_stock()` (`ui/merchant_panel.gd:340-354`) dikey tavanı hesaplar: `room = hud.ui_rect().size.y - V8.PANEL_TOP - 20.0 - 58.0`.
  - Döngü, toplam içerik yüksekliği bu sınırı aştığında (`_contents.get_combined_minimum_size().y > room`) kartları sırasıyla 90, 84, 78, 72, 66 ve 60 px'e küçültür. Dikey alana sığdırma çabası kartların küçülerek iç tipografisinin ve rün voksel çizimlerinin ezilmesine yol açar.
  - Özel kural: Kale tüccarında rün sayısı > 8 olduğunda ızgara 5 sütuna geçer (`ui/merchant_panel.gd:330`), `h_separation` 8 px'e indirilir.
- **Oyuncu Çanta Rıhtımı (`MerchantBagDock`) ve Dikey Yığılma**:
  - `_sync_bag_dock(room)` (`ui/merchant_panel.gd:383-415`), `_size_cards` ölçümü yapılırken gizlenir (`ui/merchant_panel.gd:342-345`).
  - Kartlar boyutlandırıldıktan sonra kalan boş dikey yer (`used + add_h <= room - 4.0`) taranır; yer kalırsa sırayla Kuleler (16 slot), Rünler (24 slot) ve Eserler (16 slot) çanta bölümleri açılır. Eğer yer kalmazsa çanta bölümleri hiç gösterilmez.
- **Diğer Elemanlar**:
  - Seçici Çubuğu: Yükseklik 44 px; İkon butonları `44×44` px; Tüccar adı Font `19` head.
  - Katıl Butonu (`recruit_button`): `Vector2(232, 40)`, Font `15` head.

---

### 2.3. Hasar Paneli ve Hasar Raporu — `ui/damage_panel.gd`, `ui/damage_report.gd`

- **Bu Dalganın Hasarı Paneli (`DamagePanel`)**:
  - Konum: Sol alt köşe, `offset_left = 24.0`, `offset_right = 344.0` (Genişlik: `W = 320.0`), `offset_bottom = -24.0`.
  - Dinamik Yükseklik: `PAD.y(18) + HEAD_H(26) + 8 + 4*34 + 3*6 + PAD.w(30) = 236.0 px`.
  - Satır Elemanları Doğrulanmış Ölçüleri:
    - Mini Kule Slotu (`MiniTowerSlot`): **`32 × 32` px** (`ui/damage_panel.gd:206`).
    - Kule Adı: Font: **`13` bold**, Renk: **`RU.INK`** (`ui/damage_panel.gd:192`).
    - Parçalı Bar (`SegmentedBar`): Yükseklik **`8` px**, **`5` segment** (`ui/damage_panel.gd:196`).
    - Değer Etiketi: Font: `13` bold, sağa hizalı, minimum genişlik **`52` px** (`offset_left = -54, offset_right = -2`, `ui/damage_panel.gd:215-216`).
  - *Yer Kaplama Kök Nedeni*: 320×236 px boyutundaki bu panel sol alttaki kuleleri ve düşman yolunu sürekli bloke etmektedir.

- **Tüm Kuleler Hasar Raporu Modali (`DamageReport`)**:
  - Konum: Ekran ortasında modal, Genişlik `W = 760.0` px, Kenar Payları: (34, 24, 34, 26).
  - Satır Elemanları Doğrulanmış Ölçüleri:
    - Kule İkonu: **`30 × 30` px** (`ui/damage_report.gd:161`).
    - Kule Adı: Font: **`17` bold** (`ui/damage_report.gd:218`), Genişlik 170 px.
    - Satır İçi Çubuklar (`wave_bar`, `run_bar`): Yükseklik **`30` px**, Font: **`15`** (`ui/damage_report.gd:224-226, 231-233`).
    - Öldürme Sayacı: Font: **`17` bold**, Renk: `S.GOLD`, Genişlik 96 px (`ui/damage_report.gd:238-239`).

---

### 2.4. Inspector (Kule Kartı, Kamp & Düşman Inspector, Rün Detay)

- **Kule Kartı (`ui/hud_tower_card.gd`)**:
  - Konum: Sol alt köşe, `offset_left = 24.0`, `offset_bottom = -24.0`.
  - Tasarım Boyutu: `CARD_W = RU.BL_W = 456.0`, `CARD_H = RU.BL_H = 372.0`.
  - Ölçekleme: `scale = Vector2.ONE * 0.84` (`RU.BL_SCALE` = 0.84 -> **Efektif Ekran Alanı: 383.04 × 312.48 px**).
  - Doğrulanmış Buton ve Eleman Boyutları:
    - Hero Kule Amblemi: `88 × 88` px; Kule Adı Font: 21 head (küçülme sınırı 14).
    - Rün Çıkar Butonu (`RemoveRuneBtn`): **`26 × 24` px** (`ui/hud_tower_card.gd:315`).
    - Hedefleme İlkesi Butonu (`PolicyBtn`): `68 × 24` px, Font: `11`.
    - DETAYLAR Butonu (`TowerDetailsBtn`): **`176 × 40` px**, Font: `14` (`ui/hud_tower_card.gd:350-351`).
    - SAT Butonu (`TowerSellBtn`): **`176 × 40` px**, Font: `14` (`ui/hud_tower_card.gd:355-356`). (Dosya başı yorumundaki 188 px eski kalıntıdır).

- **Kamp & Düşman Inspector (`ui/camp_inspector.gd`)**:
  - Boyut Davranışı: `WIDTH = 440.0` (`ui/camp_inspector.gd:14`) kodda KULLANILMAZ; `refresh()` (`ui/camp_inspector.gd:94-97`) genişliği doğrudan `Card.CARD_W = 456.0` (efektif **383.04 px**) olarak kule kartı kapsayıcısına eşitler. Yükseklik `clampf(h, 176.0, Card.CARD_H)` arasındadır.
  - Doğrulanmış Eleman Ölçüleri:
    - Düşman Görünümü: Portre `64×64`, İkon `56×56`, Can Çubuğu 20 px, Kalkan Çubuğu 12 px.
    - Durum Etkileri Slotları: **`48 × 48` px** (`ui/camp_inspector.gd:154`, `_slot(..., 48, ...)`). Sayaç Font `12` bold.
    - Kamp Görünümü: Dalga Taşları Pips: **`14 × 14` px** (`ui/camp_inspector.gd:272`, `gem15_common, Vector2(14, 14)`).

- **Rün Detay Ekranı (`ui/rune_inspector.gd`)**:
  - Konum: Ekran ortasında yüzen modal; Genişlik: `w = minf(1060.0, vp.x - 64.0)`, Yükseklik: `h = minf(vp.y - 64.0, maxf(560.0, vp.y * 0.62))`.
  - Ağaç Alanı (`RuneTree`): `Vector2(w - pw - 64, h - 150)` (`pw = clampf(w * 0.34, 300.0, 380.0)`).
  - Açıklama Plaketi: `Vector2(pw, h - 156)`, RichTextLabel Font `15` normal, `16` bold.

---

## 3. Mekanik ve Yetenek İkonları (`icon_ab_*`, `icon_st_*`) Analizi

### 3.1. Varlık Envanteri
- Projede `assets/ui/` altında **65** adet yetenek ikonu (`icon_ab_*.png`) ve **12** adet durum ikonu (`icon_st_*.png`) bulunmaktadır.
- Bunlar Penpot'un monokrom vektör gliflerinden aktarılmıştır ve aile rengiyle (`family_tint`) boyanmaktadır.

### 3.2. Nerede Kullanılıyordu?
1. **Eski Zanaat Masası Ritüel Çemberi (`ui/craft_table.gd`)**:
   - Ritüel çemberinde yer alan yetenek işaretçileri (`markers`) `draw_texture_rect(V8.tex("icon_ab_" + str(marker.id)), ...)` satırıyla çiziliyordu (commit `bd8233f1` öncesi/sırası).
   - *Not*: Mevcut koddaki `ui/craft_table.gd:837-841` satırları yetenek ikonu çizmemekte; sekizgen yakaların 4 köşesine `card__grade-beads__g1` (`COLLAR_BEAD_REGION`) derece incilerini çizmektedir.
2. **Donör Seçme Halkası (`ui/graft_ring.gd:13, 76-80`)**:
   - `GraftRing`, `Slot` olarak `ArenaSlotV8` (`ui/arena_slot_v8.gd`) sınıfını kullanır (`arena_kind` varsayılan `"ability"`).
   - Halka açıldığında her yetenek seçeneği için yuva oluşturulup ikonu atanır:
     `s.glyph = UISkin.tex("icon_ab_" + str(a.id))`
     `s.glyph_tint = S.FAMILY_TINT.get(str(donor.rune), S.ICON_FG)`
3. **Zanaat Masası ve Genişletilmiş Grafik Yuvaları (`ui/craft_table.gd:191`, `ui/craft_graph_expanded.gd:370`)**:
   - `s.glyph = V8.tex("icon_ab_" + str(a.id))` ile yuvalara yetenek ikonu aktarılmaktadır.
4. **Kamp / Düşman Inspector (`ui/camp_inspector.gd:17, 253-256`)**:
   - Düşman üzerindeki aktif debuff/status durumlarında `STATUS_ICON` sözlüğü üzerinden `icon_st_*` ve `icon_ab_*` ikonları kullanılmaktadır.

### 3.3. Nerede ve Nasıl Kayboldu?
1. **Kayıp Noktası 1: `ui/arena_slot_v8.gd:42-56`**:
   - `ArenaSlotV8` sınıfında `arena_kind == "ability"` çizim bloğu Rün Dili sekizgen yuva mimarisine geçirilirken, `node != null and node.has("rune")` durumunda köşe rozeti çizimi revize edilmiş; ancak boş yuvalar ve kilitli yuvalar için `glyph` çizim mantığı `GraftRing` gibi dinamik seçim bağlamlarıyla uyumsuz hale gelmiştir.
   - `ui/graft_ring.gd:77` satırında `s.glyph = UISkin.tex("icon_ab_" + str(a.id))` atanmasına rağmen, donör seçme halkasındaki yuvaların `glyph` çizimleri ekranda görünmemekte ve **donör seçme halkasındaki tüm yetenek ikonları kaybolmuş durumdadır**.
2. **Kayıp Noktası 2: `ui/craft_table.gd` Çember İşaretçileri**:
   - Zanaat Masası'nda eski `nested_circles` çiziminde var olan `draw_texture_rect(V8.tex("icon_ab_" + str(marker.id)), ...)` kodu yeni Rün Dili yakaları (`collars`) entegrasyonu sırasında kaldırılmış, yerine yalnızca yaka elmasları (`COLLAR_BEAD_REGION`) bırakılmıştır. Ritüel çemberindeki yetenek glifleri böylece silinmiştir.
3. **Kayıp Noktası 3: Kule Kartındaki Geçici Düzeltmenin İzolasyonu**:
   - `ui/hud_tower_card.gd:112` satırına kullanıcının uyarısıyla bir düzeltme eklenmiş (`# User 2026-11-22: the mechanic icons were gone — every socket shows its ability's own glyph again`); ancak bu düzeltme yalnızca kule kartındaki `MiniRuneRing` ile sınırlı kalmış, asıl zanaat masası yuvalarına (`arena_slot_v8.gd`) ve donör halkasına (`graft_ring.gd`) yansıtılmamıştır.

---

## 4. Rün Detay Ekranı (Inspector) ve Eski Bileşen Haritası

Rün detay ekranı **`ui/rune_inspector.gd`** dosyası tarafından yönetilmektedir. Veri modeli **`ui/rune_view.gd`**, ağaç çizimi ise **`ui/rune_tree.gd`** dosyası içerisindedir.

### 4.1. Kullanılan Eski (Legacy v8) Bileşenler ve Varlıklar

`ui/rune_inspector.gd` ve `ui/rune_tree.gd` projenin güncel "Rün Dili" (Rune Language / V4 Crafting Engine) sistemine güncellenmemiş olup aşağıdaki eski bileşenleri ve varlıkları kullanmaktadır:

1. **Eski Ağaç Çizim Motoru (`ui/rune_tree.gd`)**:
   - `L225`: `UISkin.tex("tree_ring")`: Eski 240px bitmap halka dokusu (`assets/ui/tree_ring.png`). Güncel `CraftGraphLayout` yörüngesi yerine kullanılmaktadır.
   - `L251`: `UISkin.tex("groove_lit" if e.lit else "groove")`: Eski raster oluk dokuları (`assets/ui/groove.png`, `groove_lit.png`). Güncel vektörel derz çizgileri yerine kullanılmaktadır.
   - `L308`: `UISkin.tex("slot5_glow")`: Eski v5 parlama efekti (`assets/ui/slot5_glow.png`).
   - `L309`: `UISkin.tex("node_" + st)`: Eski raster düğüm dokuları (`node_active.png`, `node_empty.png`, `node_locked.png`, `node_selected.png`). Güncel sekizgen taş yuvalar (`rune/slot__*`) yerine kullanılmaktadır.
   - `L320`: `UISkin.tex("icon_lock")`: Eski kilit raster ikonu.
   - `L351`: `UISkin.box("badge_dark")`: Eski rozet StyleBox'ı.
   - `L260`: `UISkin.tex("vfx_spark")`: Eski kıvılcım dokusu.

2. **Eski Veri Modeli (`ui/rune_view.gd`)**:
   - `compile_recipe` çıktısını eski yöntemle gezen, V4 Crafting Engine'in modüler yetenek/donör yapısını ve `CraftGraphLayout` (`ui/craft_graph_layout.gd`) mimarisini kullanmayan bir veri yapısı sunmaktadır.

3. **Güncel Sistemle (`ui/craft_graph_expanded.gd`, `ui/craft_graph_layout.gd`) Ayrışma**:
   - Güncel sistem `craft_graph_layout.gd` üzerinde çalışmakta; sekizgen taş yakalar (`collars`), gerçek 3D voksel rün minyatürleri, beyaz derece incileri (`grade beads`), aile renkli kollar ve `GraftRing` donör seçicisini kullanmaktadır.
   - `rune_inspector.gd` ise ortada eski raster çember ve kare düğümlü `rune_tree.gd`'yi çizmekte, Rün Dili tasarım diline uymamaktadır.

---

## 5. Düzeltilmiş Özet Bulgular Tablosu

| Sorun Alanı | İlgili Dosyalar | Doğrulanmış Temel Neden |
|---|---|---|
| **(a) Çerçeve Üst Kenar Boşluk / Basamak** | `ui/tex_box.gd:57-69`, `ui/skin.gd:46-58, 64-69` | `clean_top_u` mat gri `(198, 206, 223)` iken sol köşe `x=60..67`'de parlak `(242, 245, 251)` speküler vurgunun bulunması; `hi_w` poligonunun bu parlaklığı tutturamayıp basamak bırakması ve sağ köşe diliminde speküler çizginin hiç olmaması. `panel__header-band` dokusunda da benzer dikiş mevcuttur. |
| **(a) Alt Kenar ve Dikey Kenar Sündürülmesi** | `ui/tex_box.gd:70-79, 122-146`, `ui/skin.gd:64-69, 80-81` | `SAFE_SLICE` alt payının (46 ve 28) iç lacivert zemini (`(35, 38, 58)`) dilimlemesi; `_draw_tiles` döngüsünün `natural.x` (308px) sonrası sol ucu tekrarlaması; sol/sağ dikey kenarlarda `tile_center_y=false` ve `tile_details=false` olduğu için kenarların `draw_texture_rect_region` ile sündürülmesi (stretch). |
| **(b) Üst Çubuk Sıkışıklığı** | `ui/hud_status.gd:16-18, 123-127, 276-328` | Plaketler sabit genişlikte değildir (`RES_MIN_W = 324.0` alt sınırdır, dinamik büyür; dalga plağı 520->568->620 px olur); ancak dar ekranlarda orta bölge bütçesi (340-480 px) daraldığında hız butonları küçülür, dalga etiketi 11 fonta büzülür ve mana geliri gizlenir. |
| **(b) Tüccar Paneli Sıkışıklığı** | `ui/merchant_panel.gd:20-25, 322-358, 383-415` | Kartlar yatay genişlikten değil (`CARD_TRIES` zaten 96px ile 426px'e tam oturur), dikey `room` sınırını aşan içerik yüksekliği nedeniyle `CARD_TRIES` tarafından 60px'e kadar küçültülür. Çanta bölümleri yalnız boş dikey yer kalırsa açılır. |
| **(c) Hasar Paneli ve Inspector Alanı**| `ui/damage_panel.gd:185-225`, `ui/hud_tower_card.gd:20-21, 310-360`, `ui/camp_inspector.gd:94-97, 154, 272` | Hasar paneli 320×236 px sabit bloktur (MiniTowerSlot 32×32, kule adı 13 bold RU.INK, SegmentedBar 8px 5 segment, değer etiketi 52px). Inspector 383×312 px efektif alan kaplar (RemoveRuneBtn 26×24, butonlar 176×40; camp inspector CARD_W 456'yı devralır, durum slotu 48×48, dalga taşı 14×14). Sol alt izometrik sahayı sürekli kapatırlar. |
| **(d) Kayıp Yetenek İkonları** | `ui/arena_slot_v8.gd:42-56`, `ui/graft_ring.gd:13, 76-80`, `ui/craft_table.gd:191, 830-844` | Toplam 65 `icon_ab_*` ve 12 `icon_st_*` vardır. `ui/craft_table.gd:837-841` boncuk çizer, ikon çizmez (eski marker çizimi kaldırıldı). `GraftRing` `ArenaSlotV8` kullanır ve `glyph` atar; `arena_slot_v8.gd:42-56` içinde `glyph` çizilmediği için donör halkasındaki yetenek ikonları da kaybolmuştur. |
| **(e) Rün Detay Ekranı** | `ui/rune_inspector.gd`, `ui/rune_tree.gd:225, 251, 308-309`, `ui/rune_view.gd` | Yeni `CraftGraphLayout` mimarisi yerine eski raster varlıkları (`tree_ring`, `groove`, `node_*`) ve eski veri modelini kullanmaktadır. |

---

## 6. Claude değerlendirmesi (22 Kas 06:45)

QA (REVIEW_2) haklı: (d) satırı yanlıştı — `arena_slot_v8.gd` ve `graft_ring.gd` yetenek glifini çiziyor. Gerçek eksik
glifler 18 vNext yeteneğinin hiç ikonu olmamasıydı; C4'te Penpot'tan eklendi (`icons_vnext_2026-11-22.json`), craft
yuvaları da boşta/kilitli/dolu hâllerde glifi gösteriyor. Diğer bulguların durumu:
- (a) çerçeve dikiş/sündürme → C1 (`ui/skin.gd` SAFE_SLICE, `ui/tex_box.gd` kenar döşeme) — kod bitti, GPU görüntü kabulü C8'de.
- (b) üst çubuk + tüccar sıkışıklığı → C2. (c) hasar paneli + inspector boyutu → C3.
- (e) rün detay ekranı → C5; ağaç grafiğinin `CraftGraphLayout`'a geçişi `work/inspector_graph` (Codex c2).
Rapordan yeni ajan görevi çıkmadı (hepsi Claude görevlerinde ya da kuyrukta).
