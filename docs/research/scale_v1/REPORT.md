# RuneCraft MVP — daha hızlı ve daha kalabalık ölçek çalışması

Ölçüm: 2 Kasım 2026; Godot 4.7.2; bu klasördeki `repo/` anlık görüntüsü.

## Kısa özet

**Önerilen deney adayı: `compensated40` — saldırı ×2, vuruş ×0,40, düşman ×1,50, HP ×0,67; dört ailenin eşik/tavanları ×1,5 ve aşağıdaki süreli hasar telafileri.** 128 tamamlanmış dalgada öldürme oranının ortalama mutlak farkı **3.80 yüzde puanı**, dalga HP’sinden kaldırılan payın farkı 2.53 puan. Kurulumlar üzerindeki medyan oranlar: dalga başına gerçek hasar ×1.007, gerçek DPS ×0.878, saniyelik ana saldırı başlangıcı ×2.18, ortalama canlı düşman ×1.34.

**“Aynı genel denge” tam sağlanmadı.** En büyük öldürme oranı farkı 25.00 puan; kaçanların mutlak sayısı da korunmuyor (ortalama mutlak fark 8.81 düşman/dalga, işaretli fark +8.56). Bu aday bir oynanış deneyi önerisidir; üretim onayı değildir. Yalnızca global ölçek ve eşik değiştirmek özellikle zehir/kan için yeterli olmadı. Render FPS/p95/max **ölçülemedi**: gamescope Vulkan fiziksel aygıtı bulamadı. Aşağıdaki headless süreleri render performansı değildir.

## Eski → yeni değerler

| Ayar | Eski | Önerilen |
|---|---:|---:|
| `scale.attack_speed` | 1 | 2 |
| `scale.hit_damage` | 1 | 0.4 |
| `scale.enemy_count` | 1 | 1.5 |
| `scale.enemy_hp` | 1 | 0.67 |
| `carriers.projectile_hit.coef` | 1 | **1 — koru** |

Eşik/tavan çarpanı dört ailede de **×1,5**; sonuç pozitif en yakın tam sayıya, yarım değer yukarı yuvarlandı. Oyun `int()` kullandığından kesirli 4,5 bırakılmadı. Ana ve donör rünlerde, anahtarı tanımlayan **bütün dereceler** değiştirildi.

| Rün / alan | Dereceler | Eski → yeni |
|---|---|---|
| ice / `cold_threshold` | G3–G5 | 3 → 5 |
| electric / `charge_max` | G4–G5 | 3 → 5 |
| poison / `max_stacks` | G1; G2–G3; G4; G5 | 1 → 2; 3 → 5; 4 → 6; 5 → 8 |
| blood / `max_int` | G1; G2–G4; G5 | 1 → 2; 3 → 5; 4 → 6 |

**Gerekli ek veri telafisi:** fire’ın bütün tanımlı `burn_dps` ve `trail_dps` değerleri ×0,67. Poison’ın bütün tanımlı `dps` değerleri, kanın bütün `per_tile` değerleri aşağıdaki formülle azaltıldı. Bu işlem eşik/tavan büyümesinin azami sürekli hasarı yükseltmesini de hesaba katıyor; saldırı koduna dokunmuyor.

```text
poison dps_yeni = dps_eski × 0,67 × [1 + 0,5 × (tavan_eski−1)] / [1 + 0,5 × (tavan_yeni−1)]
blood per_tile_yeni = per_tile_eski × 0,67 × [1 + 0,25 × (tavan_eski−1)] / [1 + 0,25 × (tavan_yeni−1)]
```

Örnekler: poison G3 DPS 7 → 3,127; G5 11 → 4,913; blood G3/karo 7,5 → 3,769; G5 16 → 8,338. Formül azami yığın gücünü telafi eder; yığının birikme süresini bire bir eşitlemez. Süreler, menzil, paket zamanlaması ve diğer katsayılar korundu. Tam uygulanabilir veri: [recommended_spec_overrides.json](runs/recommended_spec_overrides.json). Deneme kopyası: `runs/copies/candidate/`; eski kopya: `runs/copies/pristine/`.

## Yöntem ve ölçütler

Sabit benchmark: classic dünya, seed 3, 60 sabit işlem karesi/sn, simülasyon hızı ×3. Her tarif tek kuleyle yol mesafesi 8’de ve üç aynı kuleyle 6/10/14’te kuruldu. Aşamalar **3, 8, 13, 20**. Her koşul sıfırdan başladı; gerçek `enemies.mode=waves`, `from=aşama` kullanıldı. Isınma dışlanmadı. İlk dalga tamamen öldürülüp/kaçıp bittiğinde ölçüm sonlandı; ikinci dalga verisi karışmadı. Kullanılan harita ve hücreler JSON çıktılarında kayıtlı.

`runs/harness/wave_observer.gd`, değişmemiş sandbox’tan türeyen bir **ölçüm sürücüsü**: oyun durumuna/hasarına/eşiklerine atama yapmaz; sayaçları, kule zamanlayıcılarını ve VFX hareketlilerini okur, dalga tamamlanınca rapor yazıp işlemi sonlandırır. Bütün oynanış farkları JSON `spec` değerlerinden gelir. Ana deneylerin Godot kullanıcı/veri dizinleri `runs/environment/` altına yönlendirildi; ilk import/denemede varsayılan kullanıcı yollarına yazma hatası loglarda korunuyor. Aynı süreyle stok sandbox kontrolü ve üç deterministik tekrar (sayısal tolerans 1e-9; deneyin üst süre sınırı karşılaştırma dışı) [validation/checks.json](runs/validation/checks.json) içinde. İlk 240 sn sınırında bitmeyen girdiler/çıktılar `runs/incomplete_240s/` altında korundu; daha uzun sınırla yeniden ölçüldü.

Gerçek DPS = gerçekten eksilen HP / dalganın tamamlanma süresi; overkill hariç. Dalga başına hasar ayrıca `real_total` olarak tutuldu. Öldürme oranı = öldürülen / doğan; HP kapsamı = gerçek hasar / o dalganın toplam başlangıç HP’si. Hata değerleri eşleştirilmiş koşullardaki mutlak farkların ortalamasıdır; oranlar koşul bazındaki oranların medyanıdır. **Mutlak kaçan sayısı, kaçış oranı ve kale hasarı farklı ölçütlerdir.** Aşağıdaki ham sayılar bu farkı görünür tutar.

“Ana saldırı” sayacı projectile/beam/meteor kule zamanlayıcısı sıfırlamalarını, hive ısırıklarını ve volcano püskürme zamanlayıcısı sıfırlamalarını gözler. Bu, başlatılan saldırıların göstergesidir; başarılı isabet sayısı değildir. Volcano boş hedefle de zamanlayıcı sıfırlayabilir. Zincir isabetleri, donmuş öldürmeler ve shard’lar ayrı gerçek savaş sayaçlarıdır. Canlı yoğunluğu headless sahne nüfusudur; görünürlük veya ekran görüntüsü kanıtı değildir.

Düşman sayısını artırmak paket boyutunu artırmıyor: aynı boydaki paketlerin **sayısı** artıyor. Önerilen adayda dalga süresi medyan ×1.096. ×1,50 düşman ve ×0,67 HP çarpımı yaklaşık bir olsa da tür yuvarlaması ve her beşinci dalgadaki tek boss nedeniyle toplam HP tam korunmuyor.

| Aşama | Doğan eski → yeni | Toplam başlangıç HP eski → yeni | Oran |
|---:|---:|---:|---:|
| 3 | 12 → 18 | 279.2 → 286.9 | 1.028 |
| 8 | 22 → 33 | 1447.4 → 1454.6 | 1.005 |
| 13 | 32 → 48 | 5784.0 → 5767.0 | 0.997 |
| 20 | 35 → 52 | 31564.1 → 29824.6 | 0.945 |

## Aday karşılaştırması

Adil tarama karşılaştırması için aşağıdaki bütün satırlar **aynı 64 koşulu** kullanır: 16 tarif × 1/3 kule × aşama 8/20. A/B’nin eşik ×1/×1,5/×2 ana taraması ayrıca bütün dört aşamada 128 koşuldan oluşur. A=(2;0,5;1,5;0,67), B=(2;0,5;2;0,5). `t` dört ailenin ortak eşik çarpanı; `c` projectile-hit katsayısıdır. `mixed`: ice/electric ×1,5, poison/blood ×1. `comp`: yukarıdaki sürekli hasar telafisi. `ice4`: ice eşiği 5 yerine 4. `pace_only`: (2;0,5;1;1), t=1,5.

| Aday | Öldürme hatası (puan) | HP kapsamı hatası (puan) | Gerçek hasar oranı | DPS oranı | Saldırı/sn oranı | Canlı yoğunluğu oranı |
|---|---:|---:|---:|---:|---:|---:|
| A_t1 | 10.30 | 7.01 | 1.262 | 1.229 | 2.18 | 1.29 |
| A_t1.5 | 8.58 | 5.56 | 1.168 | 1.123 | 2.16 | 1.33 |
| A_t2 | 8.70 | 5.71 | 1.173 | 1.116 | 2.16 | 1.33 |
| B_t1 | 11.21 | 9.78 | 1.434 | 1.277 | 2.34 | 1.53 |
| B_t1.5 | 10.49 | 9.08 | 1.379 | 1.207 | 2.34 | 1.55 |
| B_t2 | 10.22 | 9.27 | 1.377 | 1.184 | 2.34 | 1.56 |
| A35_t1.5 | 6.09 | 5.83 | 0.987 | 0.860 | 2.13 | 1.35 |
| A40_t1.5 | 6.85 | 5.05 | 1.024 | 0.935 | 2.13 | 1.35 |
| A45_t1.5 | 7.40 | 4.90 | 1.090 | 1.047 | 2.15 | 1.34 |
| A50_mixed | 8.29 | 5.12 | 1.168 | 1.123 | 2.16 | 1.33 |
| A40_mixed | 6.55 | 4.61 | 1.024 | 0.935 | 2.13 | 1.35 |
| A_hp80_t1.5 | 5.93 | 3.87 | 1.241 | 1.153 | 2.14 | 1.35 |
| A_hp90_t1.5 | 4.18 | 3.66 | 1.338 | 1.163 | 2.13 | 1.35 |
| A_t1.5_c50 | 8.37 | 5.45 | 1.155 | 1.098 | 2.15 | 1.33 |
| A_t1.5_c75 | 8.42 | 5.43 | 1.168 | 1.107 | 2.15 | 1.33 |
| B_t1.5_c50 | 10.29 | 8.92 | 1.376 | 1.188 | 2.34 | 1.56 |
| pace_only | 4.16 | 3.58 | 1.037 | 1.035 | 1.95 | 1.00 |
| compensated40 | 3.61 | 2.43 | 0.968 | 0.877 | 2.13 | 1.35 |
| compensated50 | 5.28 | 2.70 | 1.084 | 1.019 | 2.14 | 1.35 |
| comp40_ice4 | 4.79 | 3.43 | 0.977 | 0.879 | 2.14 | 1.35 |
| comp50_ice4 | 5.45 | 2.96 | 1.090 | 1.019 | 2.14 | 1.34 |

`A35/A40/A45` yalnız vuruşu 0,35/0,40/0,45 yapar. `hp80/hp90` HP’yi 0,80/0,90 yapar. HP’yi yükselten adaylar öldürme oranını yaklaştırabilir; dalga başına gerçek hasarı da yükselttiğinden aynı HP/hasar bütçesi değildir. Öneride düşük öldürme/HP kapsamı hatası ve eskiye yakın dalga başına gerçek hasar birlikte tercih edildi. En büyük örnek sapmalar: aşama 3 / tek volcano3, 5/12 → 12/18 öldürme (+25 puan); aşama 13 / üç poison5, 24/32 → 25/48 (−22,92 puan). Hiçbir aday bütün tarifleri ve mutlak kaçış/kale baskısını bire bir korumuyor.

## Denge tablosu — eski ve önerilen

Her hücre **öldürülen / kaçan / gerçek DPS (HP/sn)**. Bütün satırlar tamamlanmış tek dalgadır; sonda canlı yoktur. 16 tarif × iki kule sayısı × dört aşama = 128 eşleştirme.

| Aşama | Kurulum | 1 kule eski | 1 kule yeni | 3 kule eski | 3 kule yeni |
|---:|---|---:|---:|---:|---:|
| 3 | fire3 | 7 / 5 / 2.20 | 14 / 4 / 2.39 | 12 / 0 / 11.83 | 18 / 0 / 9.69 |
| 3 | ice3 | 7 / 5 / 2.15 | 7 / 11 / 1.74 | 12 / 0 / 10.30 | 18 / 0 / 8.75 |
| 3 | electric3 | 7 / 5 / 2.77 | 11 / 7 / 2.81 | 12 / 0 / 12.30 | 18 / 0 / 10.57 |
| 3 | poison3 | 6 / 6 / 2.10 | 13 / 5 / 2.23 | 12 / 0 / 10.23 | 18 / 0 / 7.96 |
| 3 | stone3 | 10 / 2 / 2.94 | 18 / 0 / 7.61 | 12 / 0 / 11.83 | 18 / 0 / 11.14 |
| 3 | hit_graft | 12 / 0 / 16.52 | 18 / 0 / 12.58 | 12 / 0 / 18.49 | 18 / 0 / 15.51 |
| 3 | dot_graft | 11 / 1 / 6.80 | 18 / 0 / 10.43 | 12 / 0 / 14.39 | 18 / 0 / 12.92 |
| 3 | freeze_graft | 12 / 0 / 10.03 | 18 / 0 / 7.40 | 12 / 0 / 14.07 | 18 / 0 / 10.93 |
| 3 | hive3 | 11 / 1 / 6.74 | 16 / 2 / 2.75 | 12 / 0 / 14.54 | 18 / 0 / 10.59 |
| 3 | volcano3 | 5 / 7 / 2.95 | 12 / 6 / 2.52 | 12 / 0 / 11.61 | 18 / 0 / 10.55 |
| 3 | meteor3 | 11 / 1 / 6.79 | 18 / 0 / 7.63 | 12 / 0 / 15.13 | 18 / 0 / 13.53 |
| 3 | user_combo | 12 / 0 / 10.03 | 18 / 0 / 7.40 | 12 / 0 / 14.07 | 18 / 0 / 10.93 |
| 3 | electric5 | 12 / 0 / 12.01 | 18 / 0 / 11.01 | 12 / 0 / 15.05 | 18 / 0 / 13.66 |
| 3 | poison5 | 12 / 0 / 9.68 | 18 / 0 / 7.22 | 12 / 0 / 12.09 | 18 / 0 / 10.17 |
| 3 | blood3 | 7 / 5 / 2.10 | 12 / 6 / 2.14 | 12 / 0 / 9.90 | 18 / 0 / 7.14 |
| 3 | blood5 | 8 / 4 / 3.61 | 16 / 2 / 4.27 | 12 / 0 / 11.73 | 18 / 0 / 9.61 |
| 8 | fire3 | 2 / 20 / 4.88 | 6 / 27 / 4.54 | 12 / 10 / 11.12 | 21 / 12 / 10.34 |
| 8 | ice3 | 1 / 21 / 2.75 | 2 / 31 / 2.31 | 5 / 17 / 7.93 | 10 / 23 / 6.66 |
| 8 | electric3 | 1 / 21 / 4.67 | 3 / 30 / 4.04 | 13 / 9 / 12.42 | 23 / 10 / 10.99 |
| 8 | poison3 | 1 / 21 / 4.85 | 5 / 28 / 4.03 | 10 / 12 / 9.91 | 16 / 17 / 8.62 |
| 8 | stone3 | 3 / 19 / 6.44 | 7 / 26 / 5.68 | 20 / 2 / 22.82 | 31 / 2 / 13.63 |
| 8 | hit_graft | 20 / 2 / 14.43 | 30 / 3 / 12.65 | 22 / 0 / 45.73 | 33 / 0 / 37.35 |
| 8 | dot_graft | 18 / 4 / 13.80 | 29 / 4 / 13.69 | 22 / 0 / 39.28 | 33 / 0 / 34.43 |
| 8 | freeze_graft | 4 / 18 / 5.63 | 9 / 24 / 5.47 | 17 / 5 / 19.79 | 30 / 3 / 20.19 |
| 8 | hive3 | 6 / 16 / 4.44 | 7 / 26 / 4.13 | 18 / 4 / 13.60 | 22 / 11 / 10.68 |
| 8 | volcano3 | 6 / 16 / 8.23 | 3 / 30 / 7.12 | 19 / 3 / 30.44 | 33 / 0 / 25.70 |
| 8 | meteor3 | 4 / 18 / 9.36 | 10 / 23 / 7.41 | 22 / 0 / 35.43 | 33 / 0 / 31.18 |
| 8 | user_combo | 4 / 18 / 5.14 | 9 / 24 / 4.82 | 17 / 5 / 19.79 | 29 / 4 / 12.54 |
| 8 | electric5 | 5 / 17 / 9.47 | 11 / 22 / 7.89 | 22 / 0 / 41.89 | 33 / 0 / 32.95 |
| 8 | poison5 | 15 / 7 / 10.86 | 20 / 13 / 8.88 | 22 / 0 / 36.23 | 33 / 0 / 26.45 |
| 8 | blood3 | 3 / 19 / 4.35 | 9 / 24 / 3.98 | 12 / 10 / 9.20 | 19 / 14 / 8.40 |
| 8 | blood5 | 10 / 12 / 7.77 | 14 / 19 / 6.88 | 20 / 2 / 21.81 | 29 / 4 / 13.34 |
| 13 | fire3 | 0 / 32 / 5.94 | 0 / 48 / 5.78 | 5 / 27 / 15.77 | 8 / 40 / 17.05 |
| 13 | ice3 | 0 / 32 / 3.16 | 0 / 48 / 2.82 | 1 / 31 / 9.55 | 3 / 45 / 9.65 |
| 13 | electric3 | 0 / 32 / 5.55 | 0 / 48 / 4.38 | 2 / 30 / 16.23 | 2 / 46 / 12.75 |
| 13 | poison3 | 0 / 32 / 5.98 | 0 / 48 / 5.28 | 5 / 27 / 14.35 | 7 / 41 / 13.87 |
| 13 | stone3 | 0 / 32 / 7.54 | 0 / 48 / 6.51 | 6 / 26 / 22.15 | 9 / 39 / 21.74 |
| 13 | hit_graft | 6 / 26 / 22.43 | 8 / 40 / 18.92 | 31 / 1 / 51.73 | 44 / 4 / 48.43 |
| 13 | dot_graft | 2 / 30 / 18.16 | 8 / 40 / 23.06 | 22 / 10 / 44.99 | 39 / 9 / 46.59 |
| 13 | freeze_graft | 3 / 29 / 8.52 | 5 / 43 / 9.55 | 9 / 23 / 26.78 | 12 / 36 / 25.40 |
| 13 | hive3 | 1 / 31 / 5.05 | 2 / 46 / 4.27 | 4 / 28 / 14.46 | 3 / 45 / 11.43 |
| 13 | volcano3 | 0 / 32 / 8.66 | 0 / 48 / 8.60 | 6 / 26 / 34.96 | 8 / 40 / 26.70 |
| 13 | meteor3 | 0 / 32 / 13.03 | 0 / 48 / 10.39 | 9 / 23 / 36.53 | 13 / 35 / 30.40 |
| 13 | user_combo | 3 / 29 / 7.51 | 3 / 45 / 5.96 | 8 / 24 / 20.02 | 9 / 39 / 20.39 |
| 13 | electric5 | 0 / 32 / 11.85 | 0 / 48 / 9.41 | 8 / 24 / 35.22 | 14 / 34 / 34.18 |
| 13 | poison5 | 4 / 28 / 13.05 | 5 / 43 / 13.04 | 24 / 8 / 41.31 | 25 / 23 / 33.60 |
| 13 | blood3 | 0 / 32 / 5.35 | 0 / 48 / 4.76 | 5 / 27 / 13.12 | 7 / 41 / 11.53 |
| 13 | blood5 | 5 / 27 / 11.50 | 7 / 41 / 10.88 | 13 / 19 / 25.96 | 23 / 25 / 28.77 |
| 20 | fire3 | 0 / 35 / 5.54 | 0 / 52 / 5.47 | 0 / 35 / 16.65 | 0 / 52 / 15.24 |
| 20 | ice3 | 0 / 35 / 3.11 | 0 / 52 / 2.73 | 0 / 35 / 9.59 | 0 / 52 / 7.93 |
| 20 | electric3 | 0 / 35 / 4.83 | 0 / 52 / 4.19 | 0 / 35 / 14.88 | 0 / 52 / 12.36 |
| 20 | poison3 | 0 / 35 / 5.88 | 0 / 52 / 5.13 | 0 / 35 / 18.01 | 0 / 52 / 14.64 |
| 20 | stone3 | 0 / 35 / 6.59 | 0 / 52 / 6.19 | 0 / 35 / 20.80 | 0 / 52 / 18.53 |
| 20 | hit_graft | 0 / 35 / 18.92 | 0 / 52 / 18.46 | 2 / 33 / 57.37 | 2 / 50 / 53.02 |
| 20 | dot_graft | 0 / 35 / 15.05 | 0 / 52 / 20.79 | 0 / 35 / 45.95 | 1 / 51 / 52.92 |
| 20 | freeze_graft | 0 / 35 / 8.65 | 0 / 52 / 8.71 | 1 / 34 / 26.91 | 1 / 51 / 26.67 |
| 20 | hive3 | 0 / 35 / 5.86 | 0 / 52 / 4.07 | 0 / 35 / 14.37 | 0 / 52 / 11.12 |
| 20 | volcano3 | 0 / 35 / 7.66 | 0 / 52 / 7.67 | 0 / 35 / 31.36 | 0 / 52 / 26.50 |
| 20 | meteor3 | 0 / 35 / 9.74 | 0 / 52 / 9.61 | 0 / 35 / 33.13 | 0 / 52 / 28.61 |
| 20 | user_combo | 0 / 35 / 6.69 | 0 / 52 / 6.01 | 0 / 35 / 20.57 | 0 / 52 / 17.14 |
| 20 | electric5 | 0 / 35 / 9.93 | 0 / 52 / 8.71 | 0 / 35 / 32.25 | 0 / 52 / 28.34 |
| 20 | poison5 | 0 / 35 / 13.56 | 0 / 52 / 11.69 | 1 / 34 / 38.38 | 3 / 49 / 32.35 |
| 20 | blood3 | 0 / 35 / 4.55 | 0 / 52 / 4.26 | 0 / 35 / 14.25 | 0 / 52 / 11.90 |
| 20 | blood5 | 0 / 35 / 12.06 | 0 / 52 / 12.24 | 2 / 33 / 36.21 | 4 / 48 / 33.33 |

Tarifler:

- `hit_graft` = `fire3{fire_hit:[electric3,electric3,electric3]}`
- `dot_graft` = `fire3{burn:[electric3,electric3,electric3]}`
- `freeze_graft` = `ice5{freeze:[electric3,electric3,electric3]}`
- `user_combo` = `ice5{ice_shards:[electric3{chain:[ice3]}]}`

Tam süreler, gerçek hasar toplamları ve bütün sayaçlar [balance_table.csv](runs/balance_table.csv), [comparisons.csv](runs/comparisons.csv) ve `runs/waves/<aday>/*.json` içinde.

## Aşı gücü ve dengeleyici

Aşıyı izole eden kontrol: değişmemiş stok sandbox, aynı düşman akışı, aşama 20’nin HP’si, tek kule, 75 sn çalışma/15 sn ısınma sonrası 60 sn ölçüm; bütün koşullarda enemy_count=enemy_hp=1 ve eşikler eski değerlerinde. Böylece dalga süresi/HP değişimi bu karşılaştırmaya karışmıyor.

| Tarif | Eski gerçek DPS | Saldırı ×2, hit ×1 | Saldırı ×2, hit ×0,5 | Aynısı + projectile coef ×0,5 |
|---|---:|---:|---:|---:|
| fire3 | 14.58 | 22.56 | 15.87 | 15.87 |
| hit_graft | 56.79 | 102.16 | 61.29 | 49.41 |
| dot_graft | 57.59 | 66.78 | 60.08 | 60.08 |
| freeze_graft | 14.46 | 35.30 | 20.61 | 20.61 |
| poison3 | 15.68 | 24.46 | 24.46 | 24.46 |

Hit aşısında saldırı ×2 tek başına DPS’yi 56,79 → 102,16 (+%79,9) yapıyor. Hit ×0,5 bunu 61,29’a (+%7,9) indiriyor; düz fire3 aynı kontrolde +%8,8. Bu örnekte **hit aşısı düz kuleye göre ekstra güç kazanmıyor**: göreli kazanç yaklaşık ×0,992. Zincir isabeti 219 → 453; daha çok olay üretme hedefi gerçekleşiyor. Projectile coef=0,5 DPS’yi 49,41’e düşürüyor (eskiye göre −%13,0); öneride bu ek ceza yok.

DoT aşısı 57,59 → 60,08 (+%4,3) ile yakın kalıyor. Freeze aşısı ise 14,46 → 20,61 (+%42,5); poison3 15,68 → 24,46 (+%56,0). `projectile_hit.coef` bunlara çözüm olmuyor. Kodda anlık kök Damage `ctx.power` ile çarpılırken, DoT tikleri/alanlar ve freeze alt olayları yeni power=1 bağlamı açıyor. Projectile katsayısı yalnız ilgili taşıyıcıdan derlenen anlık donör Damage’ını azaltır; zincir sayısını, statüyü veya süreli DPS’yi azaltmaz. Bu nedenle eşik ve sürekli hasar telafisi gerekiyor. Kaynak: `repo/scripts/tower.gd:169`, `repo/scripts/rune_lib.gd:338`, `repo/scripts/combat.gd:354`.

| Kurulum | Önerilen adayda ortalama öldürme oranı farkı (puan) | Medyan gerçek DPS yeni/eski |
|---|---:|---:|
| fire3 | +4.83 | 0.952 |
| hit_graft | -1.14 | 0.860 |
| dot_graft | +4.90 | 1.094 |
| freeze_graft | +2.46 | 0.981 |
| poison3 | +4.35 | 0.871 |
| blood5 | +3.05 | 0.933 |

## Oyuncunun kombosu

`ice5{ice_shards:[electric3{chain:[ice3]}]}` **bazı aşama/kurulumlarda yeni tempoda çalışıyor; her koşulda değil.** Donma tek başına yeterli değil: düşman donmuşken ölmeli ve shard/zincir için yakında canlı hedef kalmalı. Donmayı sahiplenen op da shard taşımalı; donör ice3 donması bunu sağlamaz. Eski benchmark’ın sekiz koşulunda da donmuş öldürme, shard ve zincir isabeti sıfırdı.

| Aşama / kule | Eski donmuş öldürme / shard / zincir | İlk A_t1 adayı | Önerilen aday | Önerilen shard ıskası |
|---|---:|---:|---:|---:|
| 3 / 1 | 0 / 0 / 0 | 1 / 3 / 4 | 0 / 0 / 0 | 0 |
| 3 / 3 | 0 / 0 / 0 | 2 / 6 / 6 | 0 / 0 / 0 | 0 |
| 8 / 1 | 0 / 0 / 0 | 7 / 15 / 28 | 0 / 0 / 0 | 0 |
| 8 / 3 | 0 / 0 / 0 | 10 / 30 / 38 | 0 / 0 / 0 | 0 |
| 13 / 1 | 0 / 0 / 0 | 2 / 6 / 0 | 2 / 6 / 0 | 6 |
| 13 / 3 | 0 / 0 / 0 | 5 / 15 / 6 | 3 / 9 / 8 | 5 |
| 20 / 1 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 |
| 20 / 3 | 0 / 0 / 0 | 1 / 3 / 0 | 0 / 0 / 0 | 0 |

Örneğin ilk A_t1 adayında aşama 8 / tek kule: 7 donmuş öldürme, 15 shard, 28 zincir isabeti. Eşiği 3 → 5 yapmak erken öldürmelerde donmayı yeniden engelleyebilir. Ölçülen `shard`, başarılı isabet değil üretilmeye çalışılan parça sayısıdır; ıskalar ayrıca gösterildi. `chain` de herhangi bir grafik parıltı değil gerçek `prop.ChainTransfer.hit` sayacıdır.

## FPS ve frame-time

İstenen gamescope komutu hem pristine hem candidate kopyasında çalıştırıldı; ikisi de exit=1, `vulkan: failed to find physical device / Failed to create backend` ile Godot başlamadan bitti. Bu sandbox’ta `/dev/dri` yok. PCI/sysfs Intel Raptor Lake-S UHD (8086:a788) ve NVIDIA RTX 4060 Mobile (10de:28a0) gösteriyor; render aygıtına erişim olmadığı için **Intel mi NVIDIA mı kullanıldığını ölçemedik**. Fiziksel GPU modelinin görünmesi render erişimi kanıtı değildir.

| Render ölçümü, 1920×1080 | Eski | Önerilen |
|---|---|---|
| FPS / p95 / max frame time | Alınamadı | Alınamadı |
| Ekranda düşman / mermi | Alınamadı | Alınamadı |

Ham kanıt: [gamescope_baseline.log](runs/environment/gamescope_baseline.log), [gamescope_candidate.log](runs/environment/gamescope_candidate.log), [host.json](runs/environment/host.json). GPU erişimi olan aynı makinede yeniden ölçüm için [render_pair.sh](runs/harness/render_pair.sh) hazır.

**Yalnız headless/CPU referansı:** sandbox işleri bittikten sonra seri, üç eski/yeni çift; aynı 14 G5 kule ve iç içe aşılı stok `stress_probe.gd`, 4 sn ısınma + 10 sn ölçüm, ×3 hız, büyük dünya, dalga 14. Bunlar standart Godot çalıştırması ve dummy renderer sonuçlarıdır; dışa aktarılmış release oyun build’i değildir; GPU maliyetini ve render FPS’ini temsil etmez. Kare süreleri değişmemiş stok probdan alındı; nüfus/mermi/frustum sayıları ayrıca her varyant için bir gözlemci tekrarında kaydedildi. Bu sayım kare süresi ölçümüne yük eklemez.

| Headless (kare süreleri: 3 tekrar medyanı; telemetri: ayrı tekrar) | Eski | Önerilen |
|---|---:|---:|
| İşlem karesi/sn (render FPS değil) | 144.90 | 144.90 |
| Ortalama kare (ms) | 6.90 | 6.90 |
| p95 kare (ms) | 7.08 | 7.08 |
| Maksimum kare (ms; tekrar maksimumlarının medyanı) | 10.16 | 9.61 |
| Bütün tekrarlardaki en yüksek kare (ms) | 15.17 | 16.05 |
| Process monitörü (ms) | 6.53 | 6.01 |
| Sahnedeki düşman tepe sayısı | 25.00 | 26.00 |
| Mermi/blob/shard/meteor tepe sayısı | 13.00 | 5.00 |
| Ayrı telemetri tekrarında ortalama canlı düşman | 18.80 | 20.08 |
| Ayrı telemetri tekrarında ortalama hareketli | 0.91 | 1.21 |

Mermi ve ortalama nüfus sayıları ayrı tek telemetri tekrarındandır. Kamera frustum sorguları iki headless koşulda da 0 verdi; bundan ekranda görünen düşman/mermi sayısı çıkarılamaz. Ayrı telemetri sonunda eski dalga `fighting`, yeni dalga `spawning` durumundaydı; ikisi de dalga 14 ve kale 20 HP idi. Sabit zaman penceresi aynı dalganın farklı geliş evrelerini kapsıyor. Ekran doluluğu veya iki kat görsel olay kanıtlanmadı. `enemies_max` gerçek örnekleme tepesidir; stok probun yanıltıcı isimli `enemies_peak` alanı örnekleme sonundaki sayıdır. Bütün stok tekrarlar yaklaşık 144,9 kare/sn platosunda kaldı; bu sonuç gerçek CPU kapasitesini veya GPU performansını göstermiyor. Tek tek tekrarların FPS/p95/max ve nüfusları `runs/performance/*.json` içinde; uç maksimumlar ve her tekrarın son dalga/kale durumu da oradadır.

## Riskler ve kabul sınırı

- Denge ortalamada yaklaştı; bütün kurulumlarda aynı değil. 3/8/13/20 ve seed 3 dışı haritalar/yerleşimler, karma kule orduları, diğer rünler ve donör dereceleri ayrıca ölçülmedi.
- Mutlak kaçış/kale baskısı korunmadı. Aynı kaçış oranı daha çok kaçan düşman demektir; boss kaçışı iki kale HP’si götürür. Sandbox kaleyi ölümsüz tuttuğundan gerçek oyunda hangi dalgada kaybedileceği doğrulanmadı.
- Daha çok öldürme, mevcut sabit öldürme ödülleriyle daha çok mana/taş getirir. Ekonomi ve gerçek satın alma ilerleyişi dengelenmedi.
- Poison/blood G1 tavanı da 1 → 2 oldu; G1 oynanışı bu benchmark’ta kapsanmadı. Blood rupture, ice death-shard, bazı summon/mini-summon ve G5 alt olayları global hit ile aynı şekilde ölçeklenmeyebilir; yalnız bu benchmark’ın toplam sonucu doğrulandı.
- Paketler değiştirilmedi; kalabalık artışının bir kısmı daha uzun dalgadan gelir. Aynı anda daha sıkı paketler istenirse ayrı bir dalga zamanlaması deneyi gerekir.
- Simülasyon hızı ×3 ve 0,05 sn adımlar zamanlayıcıları kuantize eder; ×1 hız/gerçek görüntü altında eşitlik ve görsel okunabilirlik kanıtlanmadı.
- Headless çıkışlarında mevcut dummy renderer kaynak/ObjectDB sızıntı uyarıları görüldü; oyun kodu değiştirilmedi. Çalışma sırasındaki script/parse hataları ile bu kapanış uyarıları ayrı denetlendi. GPU frame bütçesi açık kabul eksiğidir.

## Dosyalar ve yeniden üretim

`repo/` değiştirilmedi, commit yapılmadı. Başlangıç hash listesi [source_manifest.json](runs/source_manifest.json); kaynak/kopya doğrulaması [validation/checks.json](runs/validation/checks.json). Candidate kopyasında kaynak manifestine göre yalnız `data/rune_mechanics_v1.json` değişti. Her deney girdisi, çıktısı, tam komutu, dönüş kodu ve logu aynı `runs/waves/<aday>/` veya `runs/stream/<aday>/` klasöründe.

```bash
python3 runs/harness/bench.py
python3 runs/harness/search.py
python3 runs/harness/compensate.py
python3 runs/harness/ice_tune.py
python3 runs/harness/complete_comp.py
python3 runs/harness/repair_incomplete.py
python3 runs/harness/isolate.py
python3 runs/harness/validate.py
python3 runs/harness/analyze.py
python3 runs/harness/make_report.py
```

Tamamlanmış çıktılar yeniden çalıştırılmadan kullanılır. [common_stage_summary.json](runs/common_stage_summary.json) eşit 64 koşul karşılaştırması; [summary.json](runs/summary.json) her adayın mevcut bütün tamamlanmış koşullarıdır. Genel çalıştırma günlükleri `runs/*.log` altındadır. Son tutarlılık denetimi: [audit.json](runs/audit.json); 22 adayda 1.984 tamamlanmış dalga, sıfır sayaç/DPS/hash/çalışma hatası. Adayların tam veri kayıtları: [experiment_profiles.json](runs/experiment_profiles.json).

