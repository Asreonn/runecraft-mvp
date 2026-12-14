# VFX görsel rehberi
> **SUPERSEDED — 13 Aralık 2026: VFX V4** (`docs/design/vfx/VFX_V4.md`, Astra). Bu belgedeki sprite/flipbook, paket (Binbun, Vefects, Gatekeeper), `vfx_styles_v1`, packfx ve uber parçacık hattı oyundan kaldırıldı; yalnız tarih için duruyor.

> Heads-up (2026-12-11): element table gained the Wind row from `data/vfx_styles_v1.json`; the depth ×0,72 fading note in §Kompozisyon is superseded by RuneKit pressure scaling (DECISIONS) — read intensities from the data file, not the old coefficients.

Hedef: aydınlık, sıcak, stilize düşük poligon dünyada okunur, kısa ve tatmin edici büyü efektleri
(Gabriel Aguiar tarzı katmanlama), her yerde neon parlaması değil. Çevre sakin, oynanış öğeleri en doygun öğeler
(BD/D8 kuralı).

## Temel kural: renkli gövde + küçük sıcak çekirdek

Parlak gündüz zemininde yalnız additive (toplamalı) beyazımsı katmanlar beyaz "çıkartma" gibi görünür
(ilk GPU çekimlerinde buz yıldızı ve şimşek böyle okunuyordu). Bu yüzden her efektte:
1. **Gövde** (`blend: "mix"`, palet anahtarı `body`): doygun, alfa karışımlı renk — rengi ve silüeti taşır.
2. **Sıcak çekirdek** (additive, `hot` / `core`, `hdr` 1–2,6): küçük, kısa; glow eşiği (1,1) üstünde parlar.
3. **İkincil hareket**: element parçacıkları (kıvılcım, kor, kar, kabarcık, damla, rün, kırık).
4. **Zemin ilişkisi**: zemin deseni (şok halkası, buz yıldızı, sıçrama, dalga halkaları, çatlak, rün çemberi).
5. **Dağılma**: duman/sis/toz (alfa), aşınan kabuk (`dome`), uç boyut/solma eğrileri.

## Element dilleri (data/vfx_styles_v1.json)

| Element | Şekil dili | Hareket | Mermi | Vuruş | Alan |
|---|---|---|---|---|---|
| Ateş | dil dil alev, kor | yükselen, kıvrımlı | parlayan damla + alev izi + kor | yıldız flaş, kor sıçraması, duman | aşınan alev kabuğu, şok halkası, kavrulma |
| Buz | keskin kristal | sert, kısa, düşen kar | dönen altıgen kristal + kar | kristal kırıkları, buz yıldızı deseni | buz yıldızı, kristal dikenler, soğuk sis |
| Elektrik | kırık zigzag | çok hızlı, titrek | beyaz çekirdek + çıtırtı | parlak yıldız, çıtırtı kıvılcım | şok halkası + 7 yay şimşek |
| Zehir | organik, kabarcık | yavaş, yapışkan | yalpalayan top (lob) + kabarcık | balçık, kabarcık, sıçrama lekesi | yayılan leke, yeşil duman, kabarcık |
| Su | akışkan dalga | yuvarlanan | damla + dalgalı iz | damla, dalga halkaları | halkalar, yükselen su duvarı, ıslak iz |
| Taş/fiziksel | ağır, toz | yer çekimi | dönen kaya (lob) + toz | taş kırıkları, toz | parlayan çatlaklar, toz halkası, moloz |
| Işık | ışın bandı | anlık | ışın (kayan bantlar) | yıldız flaş | hexagram |
| Kan | koyu, yoğun (gore yok) | damlayan | koyu top + damla | damla, kızıl sis | sıçrama |
| Mana/arcane | temiz rün | spiral | yörünge parıltılı küre, burgu uçuş, rün izi | rün glifi | rün çemberi |
| Meteor | ağır darbe | düşüş | kaya + iz + **iniş uyarısı** | — | kabuk, çatlak, kavrulma, moloz, toz |
| Volkan/lav | sıcak, ağır | fışkırma | lav topu + kor | kor, duman | lav sıçraması |
| Rüzgâr | savrulan çizgi, burgu | hızlı, yanal | gerilmiş küre baş + sis izi | kesik rüzgâr çizgisi | burgu halkası |

## Kompozisyon ve öncelik

- Ana saldırı tam yoğunlukta; aşılı yüklerin hasarı aynı vurgu yolunu kullanır ama yoğunluk **hasarın maks HP
  payına** bağlıdır (derinlik ×0,72 ve genişlik ×0,75^rank zaten küçültür) → derin küçük tetikler sessiz kalır.
- Aynı düşman + element vurguları 0,09 sn içinde birleşir (30 eşzamanlı zehir vuruşu = 1 vurgu, test edildi).
- Durumlar: düşman başına öncelik sırası donma > sersemleme > yanma > zehir > kanama > yük > soğuk > yavaş > ıslak >
  aydınlatma > kamaşma > zırh aşınması > mana işareti …; kaliteye göre 1/2/3 tür çizilir.
- Durum görselleri gövde içinde kalır; vuruşlar gövdenin en fazla ~1,75 katı (tek hedef okunur, alan gibi
  görünmez); alanlar tam yarıçapta.

## Zamanlama

- Vuruş flaşları 0,13–0,2 sn (ilk karelerde en parlak), parçacıklar 0,2–0,6 sn, duman 0,6–1,5 sn.
- Kule şarjı atıştan 0,22 sn önce başlar (öngörü), namlu flaşı atış anında.
- Meteor iniş uyarısı uçuş süresince dolar; vuruşla birlikte kabuk + çatlak + moloz.
- Çağrılar: rün çemberi + toz ile belirir, parıltılarla söner; golem yumruğunda toz + kıvılcım.

## Ekran görüntüleri

`tests/artifacts/vfx_showcase/high/` (her efekt 2–3 yaşta), `…/high_sheets/part_*.png` temas tabakaları,
`tests/artifacts/vfx_bench/after_shots/` (yoğun sahne, dört ön ayar). Önce/sonra karşılaştırması için
`work/vfx_overhaul/baseline_repo/tests/artifacts/vfx_bench/before_shots/`.
