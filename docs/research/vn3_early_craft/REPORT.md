# VN3-2e — Erken crafting ölçümü (20 Kas 2026)

Soru: başlangıç kilitleriyle (Ateş/Su/Elektrik/Buz, tek aşı katmanı) gerçek yeni bir koşuda oyuncu ilk kampta
(dalga 1–5) anlamlı bir aşı yapabiliyor mu? Zorunlu tarif yok.

Araç: `tools/vn3/early_craft_probe.gd` (gerçek ana sahne, layout v2, V2 tüccarlar, gerçek fiyatlar, 50 ms sabit adım,
hız 1, hiçbir kaynak verilmez). Ham çıktı: `probe.json`. 8 tohum (1000–1007) × 2 başsız oyuncu:

- **builder:** taş yettikçe kule (en çok 3), her kuleye G1 rün; hiç aşı yapmaz, yalnız "aşı alınabilir mi" yazar.
- **grafter:** aynı kuleler; aşı alınabilir olduğu ilk hazırlıkta 1. kulenin rününü söker, başka türden G1 donörü
  `<tür>_hit` yuvasına aşılar, sonucu geri takar (gerçek craft masası API'si: `craft_set_base`/`craft_add`/`do_craft`).

## Sonuç

| | builder | grafter |
|---|---:|---:|
| aşı alınabilir ilk hazırlık | dalga 2 (8/8) | dalga 2 (8/8) |
| W2 hazırlığında mana | 147–152 | 147–152 |
| ilk aşının maliyeti (G1 donör 40 + ücret 20) | — | 60 mana |
| aşıyı yapan | 0/8 | 8/8 (dalga 2) |
| W5 hazırlığında kale canı (ort., min–maks) | 14,6 (13–19) | 17,9 (15–19) |

- Başlangıçtaki 16 G1 aşı çiftinin hepsi geçerli (Python `resolver.compile_recipe`, ret 0): her ana rünün `*_hit`
  yeteneği G1'de açık, her donör oraya takılır.
- Dalga 1'de aşı yapılamaz: 80 mana iki G1 rüne gider. Dalga 2 hazırlığında oyuncunun elinde ~150 mana var, ilk aşı
  bunun %40'ı. Aşı yapan oyuncu W5'e ortalama 3,3 can daha fazla taşıdı (aynı kule sayısı).
- **Değişiklik gerekmedi:** ilk kampta anlamlı bir aşı fırsatı mevcut ekonomiyle zaten var (dalga 2'den itibaren).
  Tanıtım metni eklenmedi (panel başına açıklama yazısı yok kararı).

## Sınırlar

- İki oyuncu da dalga 5'te kaybetti. Sebep botun kendisi: yalnız 2 kule kuruyor (başlangıçtaki 20 taş iki kuleye yetiyor,
  sonra taş yavaş geliyor) ve manayı harcamıyor (W5'te ~600 mana). Bu ölçüm savunma gücünü değil aşı
  yapılabilirliğini ölçer.
- Tek donör seçimi (sıradaki tür) ve tek host denendi. Tüccar/yapı ödülleri kullanılmadı.
