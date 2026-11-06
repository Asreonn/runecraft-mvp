# Denge modeli (BA18) — yeni koşu olmadan, ölçülmüş 141 kampanyadan

Kullanıcı isteği (2026-11-06): "Bütün isteklerimi analiz et, en optimali kanıtlarıyla **test yapmadan** bul,
arkasına bir matematik koy ve oyuna direkt ekle." Bu belge o matematiği, kanıtı ve oyuna yazılan sayıyı anlatır.
Yeniden üretmek için: `python3 tools/balance_model.py --waves <tablolar> --new-waves <yeni tablolar>`
(çıktı `balance_model.json`). Dalga tabloları `tools/phase2_waves.gd` ile üretilir; savaş simülasyonu yoktur.

## 1. Kullanıcının hedefleri (sayıya çevrilmiş)

| İstek (kullanıcının sözü, özet) | Sayı |
|---|---|
| İlk birkaç dalgada ölen hiçbir şey deneyemez; build denemeye yetecek kadar yaşa | Acemi W13'ten önce düşmez; ilk 12 dalga değişmez |
| İlk oyunda başarılı olunamamalı (bilgi / eser / build eksik) | Acemi 1. haritada düşer: kamp 5 (W21–25) |
| Tecrübeli de tecrübesiz de 1. haritayı **şansla** bitirebilir | Ortalama ve uzman için 1. haritanın sonu yazı-tura |
| İlk run 2. haritanın ortalarına gelebilir; 3. harita final değil | 2. haritada ölüm W20–28 |
| Tecrübe bir tık öne atsın (botla ölçülemiyor) | Ölçülemediği için hedeflenmedi; bkz. §6 |
| Eser / yetenek ağacı gelince gerçekten ilerle; her şey açıkken finale var ama optimize etmeden bitirme | Meta bütçesi §5 |
| Eğri "diyagonal" olsun, duvar değil | Zorluk endeksi W13→W30 düzenli artar (aşağıda) |

## 2. Model

- **Talep** D(m, n): m. haritanın n. yerel dalgasının toplam etkin canı (zırha göre düzeltilmiş can + kalkan),
  oyunun kendi dalga üretiminden birebir.
- **Kapasite** P(m, n) = K · n⁴: oyuncunun o dalgada temizleyebileceği en büyük talep. K profile ve haritaya göre değişir
  (beceri, bot, eldeki banka); n⁴ ekonomiden gelir (gelir ~n^1,9, güç başına mana da grade'le büyür).
- **Zorluk endeksi** f(m, n) = ln D − 4·ln n. Bir koşu, f'nin kendi ln K'sini ilk aştığı dalgada düşer.
  Endeks bir dalgada ne kadar yükselirse oyuncunun o kadar "bir kademe" daha güçlü olması gerekir.

## 3. Kanıt

1. **Dalga tabloları gerçeğin aynısı.** Sızıntısız 4.659 dalgada gerçekten verilen hasar / tablo canı:
   medyan **1,000**, p10 1,000, p90 1,016.
2. **Kapasite yasası tutuyor.** Acemi botun 15 ölümü üç farklı eğri şeklinde (19, 22, 23; ölümler W5–W29):
   ln D(ölüm) = sabit + **3,8–4,0**·ln n, **R² 0,984–0,986**, artık sapma 0,22 (≈ ±1 dalga).
3. **Kendi içinde tutarlı.** 22'de ölçülen ln K'lerle (acemi 0,62–1,08; ortalama 1. harita ≥ 1,49–1,53, 2. harita 1,28–2,63;
   uzman V10 1. harita ≥ 1,49–1,53, 2. harita 2,31–2,54) her koşunun ölüm dalgası endeksin kesiştiği yere düşüyor.
4. **Sınır bulundu ve dürüstçe kullanıldı:** erken dalgalarda (W ≤ 12) n⁴ yasası tutmuyor; başlangıç kaynakları kapasiteyi
   yükseltiyor. Model 23'ün W5'te herkesi öldüreceğini söylüyor, gerçekte W5 / W13 / W15'te düştüler. Bu yüzden ilk 12
   dalgaya **dokunulmadı**: 22'de 15 acemi, 13 ortalama ve tüm V10 uzman koşusunun hiçbiri W26'dan önce düşmedi.

## 4. Türetme ve oyuna yazılan sayı

22'nin zorluk endeksi (1. harita, medyan): W10 −0,62 · W15 −0,33 · W18 **−0,48** · W20 −0,21 · W23 0,13 · W25 0,56 · W30 1,49.
Ortası çukur (kamp 2–4'te bir şey olmuyor), sonu dik (W20→W30 eğim ≈ 4,2): tam kullanıcının "duvar" dediği şey.

Hedef endeks (her harita aynı şekil):
- W1–W12: değişmez.
- W12 → W23: ln n'de düz çizgi, −0,58'den acemi kapasitesine (0,64). Eğim 1,8: sakin bir rampa, çukur yok.
- W23 → W30: 0,64'ten **1,65**'e. Ortalama ve uzmanın 1. harita kapasitesi için ölçülen alt sınır 1,50; gerçek değer bunun
  biraz üstünde olduğundan 1. haritanın sonu **yazı-tura** olur.

Bunun için gereken can çarpanı = exp(hedef − mevcut), her dalga için; `data/rune_mechanics_v1.json`
`waves.hp_curve = {"mode": "table", "mult": [...]}` (genel kod: `scripts/game.gd` `hp_curve()`, test `tests/test_hp_curve.gd`):

| Dalga | 1–12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 | 24 | 25 | 26 | 27 | 28 | 29 | 30 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ×can | 1,00 | 1,15 | 1,40 | 1,19 | 1,90 | 2,03 | 1,94 | 1,95 | 1,79 | 1,89 | 1,71 | 1,66 | 1,62 | 1,49 | 1,53 | 1,44 | 1,47 | 1,37 | 1,18 |

Kamp 4 (W16–20) en çok artıyor, çünkü 22'de en kolay yer orasıydı. Yeni tablolarla doğrulandı: f(24) − f(22) = ln çarpan,
hata 0,0000.

## 5. Tahmin (aynı botlar, 24 sayıları, koşmadan)

| Bot | 22'de ölçülen | **24 tahmini** |
|---|---|---|
| Acemi (5 tohum) | 1. harita W26–29 | **1. harita W23–26** (kamp 5) |
| Ortalama V10 (3 tohum) | M2 W23 / M2 W30 / M3 W23 | 1. harita sonu yazı-tura; geçerse **2. harita W20–29** |
| Uzman V10 (3 tohum) | M2 W29 / W30 / W30 | 1. harita sonu yazı-tura; geçerse **2. harita W27–28** |

2. harita endeksi W20'de 0,97 → 1,55, W30'da 2,65 → 2,82 (az zorlaştı); 3. harita ulaşanlar için W15–22 civarı.

**Gelecek haritalar ve meta bütçesi.** Harita başına talep ×3,08 büyüyor (tür eğrilerindeki `map` katsayıları); becerikli
botun kapasitesi harita başına ≈ ×2,7 (banka). 6 harita olunca 6. haritanın sonu ln K ≈ 1,65 + 5·ln 3,08 ≈ 7,3 ister;
metasız becerikli oyuncu ≈ 1,6 + 5·1,0 = 6,6'ya ulaşır. Yani **tam açık meta ≈ ×2 (e^0,7) güç** vermeli: o zaman finale
varılır, ama 0,22'lik tohum yayılımı yüzünden ancak iyi build + optimizasyonla biter. 3 haritalık test sürümünde aynı
hesap tam meta için ≈ ×1,4 verir.

## 6. Sınırlar (dürüstçe)

- **Ortalama ve uzmanın 1. harita kapasitesi yalnızca alt sınır** (22'de hepsi haritayı geçti). "Yazı-tura" bu sınıra
  göre ayarlandı; gerçek oran tek bir doğrulama koşusuyla görülebilir (önerilir, koşulmadı).
- **Tecrübenin bir tık öne atması** düşman eğrisiyle yapılamaz: 2. haritada uzman (2,31–2,54) ortalamanın medyanıyla
  (≈ 2,5) aynı güçte. Ayrım oyunun beceriyi ödüllendirmesinden gelir (aşı B/C, karşı-tür, eserler), eğriden değil.
- Kapasitenin düşman canından bağımsız olduğu varsayıldı (gelir öldürme sayısı / temizleme / süre rejeninden gelir, candan
  değil). Daha uzun süren dalgalar biraz fazla rejen verir: tahmin hafif iyimser olabilir (≤ 1 dalga).
- 1. harita zorlaşınca 2. haritaya taşınan banka azalabilir; 2. harita tahmini ±1–2 dalga oynayabilir.
- Ölü kaynak (1. harita sonunda 600–1000 harcanmamış taş) bu modelin dışında; çözüm yeni harcama yerleri (eserler,
  keşif, yapılar). Taş geliri düşürülmedi, çünkü kapasiteye etkisi ölçülmedi.
