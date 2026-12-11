# VN3-B — Tekrar oynanabilirlik backlog'u (tasarım notu, uygulama yok) — 2026-11-19
> Historical note: never implemented as written; run progression now follows Koşu v3 (`docs/DECISIONS.md`, 6–7 Dec). Kept as design history.

Kaynak: kullanıcının VN3 görevi §11. Bu dosya **karar değil, sıralı not**dur; her madde ayrı onayla iş paketine döner.

## Hedef
Koşunun hedefi: üç biyom boyunca ilerlemek, kamp bosslarını yenmek, son karşılaşmayı kazanmak. Yeni final boss
eklenmeden önce mevcut son oyun akışı (`scripts/world/campaign.gd`, harita geçişleri, kamp zinciri) incelenecek.

## Sıra (öneri)
1. **Koşu sonu özeti** — **durum: yapıldı (F5, 20 Kas; `DECISIONS.md` koşu sonu akışı)**. ulaşılan harita/kamp, toplam ve en güçlü kule (`damage_ledger` koşu toplamı), en başarılı
   rünler ve aşı dalları (`by_rune`, `by_node`), kullanılan önemli tarifler (soketlenmiş kök tarifler), süre,
   öldürme/sızma. Ölüm ya da zafer sonrası tek ekran; zorunlu dalga sonu ekranı değil.
2. **Kule kodeksi** — sonlu 14 gövde: ikon, model, sabit mekanik cümlesi, G1–G5 skalası, edinme/açılma durumu,
   oynanma sayacı. Keşif = satın almak/kullanmak. Tarif tamamlama koleksiyonu **yok**.
3. **Lütuf Ağacı UI** — **durum: ekonomi uygulandı (F2/F3 hesap+KRP ve F4 kilitler, 20 Kas; `DECISIONS.md`)**. altyapı hazır (`scripts/unlocks.gd`, `data/unlocks_v1.json`); ilerleme ekonomisi (puan
   kaynağı, maliyetler) tasarlanmadı. İlkeler: başarı/keşif/ustalıkla ilerleme; her ölümde içerik açılmaz; ölerek
   grind yok; yeni açılan içerik havuzu sulandırmasın (`pool_focus`).
4. **Seed ile tekrar oynama** — koşu seed'i görünür/girilebilir; aynı seed aynı harita + aynı tüccar stoku.
5. **Kişisel Tarif Defteri (isteğe bağlı)** — oyuncunun beğendiği build'leri kaydetmesi; zorunlu değil, ödül yok.
6. **Zorluk kademeleri / Ascension** — kapsam dışı; yalnız ileride değerlendirme notu.

## Yapılmayacaklar
- Bütün aşı kombinasyonlarını tamamlatan kodeks (kombinasyon sayısı ve derinlik çok büyük, eşit değerli değil).
- Ölüme bağlı zorunlu içerik açma / grind döngüsü.
- Yeni genel aktif yetenek sistemi.
