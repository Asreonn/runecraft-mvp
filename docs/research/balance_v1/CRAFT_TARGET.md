# Hedefli crafting değeri — 12×1 / 6×2 / 4×3 / 3×4 (BA2.6, 2026-11-05)

Kullanıcının onayladığı yöntem: önce satın alınabilirlik, gerçek kamp başı yatırımı bütçeye
katma, 16 hedefli vaka, hepsi kazanırsa yalnız test ortamında düşman dayanıklılığı merdiveni,
eşiklerin 60 Hz doğrulaması. **Oyun sayısı değişmedi.** Ham veri:
`docs/research/balance_v1/craft_target_run1.json`; araç `tools/craft_target.py` / `.gd`.

## Yöntem

- **Bütçe** = bant başındaki nakit + o ana kadar savunmaya yatırılan her şey (kule, rün,
  birleştirme, aşı, paket, tekil teklif). Keşif ve tüccar katılımı hariç. Kaynak: Faz 1.5'in
  60 Hz profil koşuları (`average-3`, `expert-7`, kopyaları sonuç klasöründe).
- **Satın alınabilirlik** Godot'suz hesaplandı: 800 satır, 660'ı alınabilir. Sekiz kurulumun
  hepsinin alınabildiği ilk bant iki koşulda da **harita 1, W16–20** (W11'de sinerji A
  6.158 mana > bütçe 5.217). Bütçe: ortalama-3 **9.729 mana / 1.137 taş**, uzman-7 **9.484 / 1.137**.
- **Kurulum** gerçek oyun çağrılarıyla: G1 alış (fiyat artışıyla), birleştirme, aşı ücreti,
  yerleşim (ortak yol kapsama politikası), common gövde, pasif yok. Kalan bütçe şekil ve aşı
  sayısı bozulmadan **en düşük ana rünün grade'i yükseltilerek** harcanır (gerçek oyuncu o
  noktada yüksek grade'li rünlere sahip); kalan para ayrıca yazılır.
- **Tarifler:** basit = ateş ana rün, ipucundan seçilen G1 taş / ışık / zehir / kan; sinerji =
  elektrik zinciri → ateş izi (G3) → donma (buz G3) → itiş (su G3) → zehir. Katman sayısı
  kuruluma göre (A 1, B 2, C 3, D 4); B/C/D zincir (iç içe derinlik).
- **Savaş:** gerçek 5 dalgalık kamp bandı. Hepsi 1×'te kayıpsız kazandığı için her vaka
  düşman canı çarpanı merdivenini çıktı: 1 · 1,5 · 2 · 3 · 4 · 6 · 8 · 12 · 16 · 24, ilk
  kayıpta durur. Merdiven 0,05 sn adımla 4 paralel işte (≈ 25 dk); son kazanılan ve ilk
  kaybedilen basamaklar 1/60 ile yeniden koşuldu.

## Sonuç tablosu

Çarpanlar düşman canının katıdır (yalnız test). "Kayıp" = bandın kaybedildiği ilk basamak.
1/60 doğrulamasının 0,05'ten ayrıldığı yerde **1/60 sonucu** yazıldı (†).

| Kurulum | Tarif | İlk kaçak (ort. / uzm.) | Kayıp (ort. / uzm.) | Harcanmayan mana | Kontrol payı* | Çalışan aşı düğümü* |
|---|---|---|---|---|---|---|
| A 12×1 | basit | 3× / 3× | **6× / 6×** | 361 / 116 | 0 | %83 / %92 |
| B 6×2 | basit | 3× / 3× | 6× / 8× | 638 / 393 | 0 | %83 |
| C 4×3 | basit | 2× / 3× | 6× / 6× | 2.930 / 2.685 | 0 | %75 / %100 |
| D 3×4 | basit | 1,5× / 2× | **4× / 4×** | 4.438 / 4.193 | 0 | %100 |
| A 12×1 | sinerji | 1,5× / 1,5× | **2× / 2×** | 121 / 266 | %2 | %83 / %92 |
| B 6×2 | sinerji | 6× / 6× | 8×† / 8×† | 506 / 261 | %23–24 | %67 / %50 |
| C 4×3 | sinerji | 6× / 6× | **12× / 16×** | 603 / 358 | %16–19 | %25 |
| D 3×4 | sinerji | 4× / 6× | 8×† / 12× | 2.251 / 2.006 | %16–17 | %33 |

\* 1× basamağında; kontrol = düşmanların donmuş veya yavaşlamış olduğu süre payı (sinerjide
donmuş pay %14–22). 1×'te bütün düşmanlar öldüğü için gerçek hasar her vakada aynı
(143.115 = bandın toplam canı); fark eşiklerde görünür.

60 Hz doğrulama: **32 basamağın 29'u aynı sonuç.** Ayrılan üçü (ortalama-3 sinerji B ve D,
uzman-7 sinerji B, 8×) 0,05'te kale 1–4 canla kazanılıp 60 Hz'de kaybedilen sınır vakalarıdır.

## Ana soruya cevap

> Oyuncu 12 basit kule yerine 3–4 akıllıca aşılanmış kule yaptığında hangi koşullarda ve ne
> ölçüde avantaj kazanıyor?

Bu bantta (harita 1, W16–20, aynı ~9,6 bin mana bütçe):

1. **Doğru tarifle derin crafting açıkça üstün.** 4 kule × 3 katman sinerji, 12 basit kulenin
   **2–2,7 katı** düşman canına dayanıyor (kayıp 12–16× ↔ 6×). 3×4 sinerji ve 6×2 sinerji
   1,3–2 katı (8–12× ↔ 6×).
2. **Avantajın bir kısmı davranıştan geliyor.** Sinerjili kurulumlar düşman zamanının
   %16–24'ünü kontrol ediyor (donma %14–22); basit kurulumlarda bu sıfır. *Düzeltme (kullanıcı
   incelemesi):* bu tek başına açıklama değil — 4×3 sinerji 6×2 sinerjiden daha az kontrolle çok
   daha hızlı temizliyor (223 ↔ 369–410 sn); ana rün grade'i, gerçek hasar, hedef seçimi ve tetik
   sıklığı da etkili. 1×'te toplam hasarın eşit olması DPS'lerin eşit olduğunu göstermez.
3. **Derinlik tek başına bir şey kazandırmıyor.** Basit tariflerle derinleşmek eşit (C 6×)
   veya daha kötü (D 4×): az kule, G5 sınırına dayanan ana rünler ve **2,7–4,4 bin mana
   harcanamıyor**.
4. **Doğru tarif tek katmanda işe yaramıyor.** 12 kule × "zincir + ateş izi" en zayıf kurulum
   (2×): pahalı G3 ateş aşısı ana rünleri düşük grade'de bırakıyor, kontrol yok (%2).
   Davranışı ikinci katmandaki **donma** açıyor.
5. **Ekonomi:** 3×4 sinerji, 6×2 sinerjiyle aynı (ortalama 8×) ya da daha iyi (uzman 12× ↔ 8×)
   eşiği **~1,7 bin mana (%19) daha az harcayarak** alıyor (7.478 ↔ 9.223); bütçenin
   %21–24'ü elde kalıyor. Basit derin kurulumların harcanmayan parası ise verim değil,
   bütçeyi kullanamamaktır (daha zayıflar).
6. **Derin katmanlar normal canda az tetikleniyor, bozuk değil.** Sinerji C/D'de 1×'te aşı
   düğümlerinin %25–33'ü tetiklendi; düşman canı arttıkça pay yükseliyor (C: 3–4×'te %75–100, 6×'te
   %100; D: 4×'te %100). Düşman çabuk ölünce derin tetiklere sıra gelmiyor. Tetiklenme payı katkı
   büyüklüğü değildir; düğüm başına gerçek katkı ayrıca ölçülmeli (Faz 2.0) — o ayrım yapılmadan
   derin katman güçlendirilmez.

Kullanıcının güç basamaklarına göre: (1) çok basit kule güvenilir ve adil (6×); (2) tek katmanlı
aşı burada rekabetçi değil (sinerji A 2×); (3) doğru derin crafting açıkça daha iyi ve yeni
davranış (kontrol) getiriyor; yanlış derin tarif zayıf kalıyor. 1×'te her kurulum kayıpsız
kazandığı için oyun bu bantta hâlâ çok kolay (Faz 1.5 ile uyumlu).

## Sınırlar ve açık sorular

- Tek bant (harita 1, W16–20), iki profil/tohum, tek yerleşim politikası, nişancı sınıfı,
  common gövde, pasif yok, doğal düşman karışımı. Hızlı / zırhlı / boss karışımı ve harita 2
  ölçülmedi.
- Dayanıklılık yalnız can çarpanıyla artırıldı; sayı veya hız artışı farklı sonuç verebilir
  (kontrol kurulumları hızlı düşmanda daha da avantajlı olabilir).
- Merdiven 0,05 sn; kayıp eşikleri basamak çözünürlüğündedir (ör. 8× ile 12× arası bilinmiyor).
  60 Hz yalnız eşik basamaklarında koşuldu; 3 sınır vakada 60 Hz sonucu yazıldı, onların 6×
  basamağı 60 Hz'de ayrıca koşulmadı.
- Daha erken bantlarda (W6, W11) 12 aşılı sinerji kurulumları alınamıyor; erken oyun için daha
  küçük (ör. 6 düğümlü) kurulumlar ayrıca ölçülmeli.
- Düğüm başına katkı (hasar / kontrol) ölçülmedi; yalnız "en az bir kez tetiklendi" var.

## Tekrar

```bash
python3 tools/craft_target.py --out tests/artifacts/craft_target/run1 --jobs 4 --ladder 1,1.5,2,3,4,6,8,12,16,24
python3 tools/craft_target.py --out tests/artifacts/craft_target/run1 --validate --jobs 4
```
