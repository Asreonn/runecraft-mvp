# VN3-4b — Gerçek taş geliriyle tüccar satın alma gücü (20 Kas 2026)

Soru: kamp başına kazanılan Mana Taşı, V2 tüccarların stoğunun ne kadarını alabilir?

## Kaynaklar

- Taş geliri: oyunun gerçek dalga takvimi (`tests/artifacts/vn3_wave_mix.json`, `tools/vn3/wave_mix.gd`, 3 tohum × 3 harita
  × 30 dalga) × `economy.stones_per_kill` (normal/hızlı/destek 1, iri 3, boss 10). **Üst sınırdır:** her düşman öldürülmüş
  sayılır; yapı ödüllerindeki taş dahil değildir. Başlangıç 20 taş.
- Fiyatlar: `data/quality_v1.json` ile Python `rules/python/quality.py` (oyun `scripts/quality.gd` ile aynı formül;
  `merchants._base_price` eser/yapı indirimleri dışında bunu kullanır). Tekli fiyat = o seviyedeki derece/nadirlik
  olasılıklarıyla beklenen fiyat; paket = o seviyenin en büyük biçimi, sıradan kalite.
- Kule kurma maliyeti (taş): 8 × 1,5^(sahip olunan), en çok ×5 → 8, 12, 18, 27, 40, 40 …

## Kamp başına taş (bütün öldürmeler)

| Harita | K1 | K2 | K3 | K4 | K5 | K6 | toplam |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 37 | 190 | 405 | 526 | 809 | 1252 | 3219 |
| 2 | 39 | 202 | 439 | 573 | 882 | 1360 | 3495 |
| 3 | 43 | 220 | 473 | 617 | 951 | 1473 | 3777 |

## Tüccarın bütün stoğu (beklenen fiyat)

| Seviye | Rün tekli | Rün paketi | Rün Taciri tüm stok | Kule tekli | Kule paketi | Kule Mimarı tüm stok |
|---:|---:|---:|---:|---:|---:|---:|
| L1 | 67 | 66 | 133 | 137 | 132 | 269 |
| L2 | 68 | 81 | 217 | 142 | 162 | 446 |
| L3 | 69 | 96 | 330 | 146 | 192 | 676 |
| L4 | 70 | 114 | 437 | 150 | 228 | 905 |
| L5 | 70 | 204 | 823 | 153 | 408 | 1684 |

## Okuma

1. **1. kamp: neredeyse sıfır.** 20 + 37 taşın ilk iki kuleden (20) sonra kalanı ~37: G1 rün tekli (60) bile alınamaz.
   İlk kampta tüccar yalnız vitrin. (Rün almanın ana yolu kalenin mana rafı: G1 = 40 mana.)
2. **2. kamp:** ~190 taş, bir L1–L2 Rün Tacirinin stoğu ya da tek bir kule tekli/paketi.
3. **3.–4. kamp:** 400–530 taş, L3 Rün Tacirinin stoğu tamamen ya da kule paketi + birkaç tekli.
4. **5.–6. kamp:** 800–1250 taş, L5 Rün Tacirinin bütün stoğundan fazla. Bu üst sınırda taş birikir (önceki "ölü taş"
   bulgusuyla tutarlı, TODO "Ekonomi konuşması").

Eğri sert: erken kamplarda alım gücü çok düşük, geç kamplarda fazla. Fiyatlar **değiştirilmedi**. Tek tip fiyat ayarı bir
ucu düzeltirken öbürünü bozar; çözüm (kampa göre fiyat, erken taş kaynağı, geç oyunda taş harcama yeri) kullanıcının
açık "ekonomi konuşması" maddesine bırakıldı.

## Sınırlar

Öldürmelerin tamamı sayıldı. Kaybeden ya da sızdıran oyuncu daha az kazanır, yapı ödülleri ise ek taş getirir.
Tüccar seviyelerinin kamp/haritaya dağılımı bu tabloda yok; seviye başına tüm stok gösterildi. Eser Sahafı ve Kumarbaz
dahil edilmedi.
