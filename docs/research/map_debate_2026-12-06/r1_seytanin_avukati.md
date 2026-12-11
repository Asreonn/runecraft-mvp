<!-- seytanin_avukati · opencode/flint-40b-free -->
Önce dosya bağlamını ve güncel dış iddiaları kontrol edeyim; sonra konuma bağımsız pozisyonumu savrayım.
BRIEF.md konumunu ve kritik dokümanları bulayım.
Bağlam netleşiyor. Şimdi harita/kamp/direktör tasarımıyla ilgili dokümanları ve TODO/çalışma notlarını okuyayım.
Bir az daha bağlam: kamp/direktör dokümanı ve TODO'daki harita maddeleri.
Coalition geçmişini de kontrol edeyim (TUR formatı ve önceki tur bulguları).
Şeytanın avukatı adına yazılmış önceki tur dosyasını okuyayım — format ve tonu görmem gerekiyor.
İşte **TUR 1 — BAĞIMSIZ POZİSYONUMUM** (Şeytanın Avukatı olarak, kibar değil, dürüst olarak):

## Tezim (kısa)

Sıkıcılık kaynağının **harita sayısı / harita büyüklüğü** değil, **"koşu iskeletinin kararsızlığı"** olduğunu savunuyorum. Bu yüzden benim önerim: **haritaya gelmeden önce koşu iskeletini kapat. En basit çözüm budur; en pahalı olanı değil.**

- **Bu da sıkıcı olur çünkü…** — 5–6 küçük harita önerisi, "küçük harita" problemiyle "koş iskeletinin aynı rampası" problemini karıştırıyor. Küçük harita çözmez; rampa çözer.
- Eğer harita planı gerçekten kule-bet-odaklı olacaksa, en basit yer **harita değil**, **koş başı Mühür profili + Neow üçlüsü slot'u + zincirli kamplar**. Harita üreticisini değil, koş içi veri dağılımını değiştiriyorum.

## H1 — HARİTA BİRİMİ VE GEOMETRİ

- **Benim konumum: tek yollu kampli rota.** `roads_v1` bayrağı olmadan üretici zaten tek yol çıkarıyor (kod var, üretici zaten var); **yeni üretici istemiyorum.** Bu, gereksiz karmaşıklığın ilk kısmı.
- **Dallanma önerisini reddediyorum.** Çünkü en basit yapı zaten tek yoldur; dallanma her yeni map'in yeni üretici + yeni denge yüzeyi demektir. "4 yol sıkıcı"nın karşılığı **4'ten 1'e düşürme**, yeni üretici yazma.
- **Kamplar nerede birleşir:** tek birleşme noktası — **kale önündeki ortak gövde / son %50 killbox**. "Her şeyi oraya yığ" sorunu, tek yolda tek birleşme ile **çözülür**; ikinci birleşme noktası (2 koridor) **gerek kalmaz**, gerekli olanı kaldırıyorum.
- Yerleşim stratejisi: son %50 pay ortak gövde; kule oraya kurulur; kule maliyeti (`economy.tower_price`, gövde taban 7 ×1.18) ile "az ama verimli" uyumu bu kesitte kurulur — geride kalan yol artık boş değil, **tasarım**.

ASCII şemalar (H1):

```
ŞEMA A — tek yol, 2 kamp:
  [ KALE ]
     │
  [ kamp: outpost ] ── [ kamp: fortress ]
     │
  [ KALE ÖNÜ: ORTAK GÖVDE / KILLBOX ]   ← kule buraya kur
```

```
ŞEMA B — tek yol, 3 kamp:
  [ KALE ]
     │
  [ kamp: outpost ] ── [ kamp: town ] ── [ KALE ÖNÜ: ORTAK GÖVDE / KILLBOX ] ── [ kamp: fortress ]
     │                                                        ▲
     └──────────── (tek yoldan, zincirli kamplar) ─────────┘
```

## H2 — KAMP VE DALGA

- **Kamplar zincirli saldırır.** "Kamplar aynı anda saldırsın" önerisine karşı çıkıyorum: tek yollu plan + zincirli kamp = coordinated merge **gerekli değil**; önceki turun "intentional coordinated same-road" kararı, tek yollar için **fazla mekan**. En basit tutarlı plan: zincirli saldırı.
- **Dalga uzunluğu: 10 / 12 / 12.** 15 / 15 / 16 yerine. Neden: kazanan koşlarda W8–W15'un tamamı **−0** hasarla geçiyor; boş dalga kavramı ölür, kamp sayısı (2–3) dalga planıyla oturur.
- Bitiş koşulu: tüm kamplar yokedildi (zaten kararlı). Şampiyon: her kampın son saldırısı (kararlı, değişiklik önergem yok).

## H3 — KOŞU İSKELETİ

- **"5–6 küçük harita" REDDİYİM.** En basit çözüm değil; StS node haritası (savaş/elite/tüccar/yapı/dinlenme/boss) üretim + denge maliyeti katliyor; düz sıra sığ kalır; Mühür zaten PoE2'de koş içi mekan.
- **En basit varyasyon üretimi:** biome başına **1 map + koş başı profili** (Neow üçlüsü + Mühür profili). 3 map × 2–3 profili ≈ 6–9 koş farklılığı; üretici değişmez, veri değişir.
- **Mühür: koş başına.** Kademe sabit + oyuncu zorlaştıkça ödül artıyor PoE2 okunu; Mühür bu seyri koş başına run modifier gibi besler.
- Koş süresi hedefi: **3 map × ~12 dalga ≈ 25–35 dk.**

## H4 — YATIRIM TAŞINMASI

- **Tek tutarlı cevap: hiçbir şey taşınmaz (seçenek c).** `(a)` her şey taşınır → üretici/savet migration; `(b)` dismantle → yeni mekanik (daha önce reddedildi); `(d)` map genişir → 5–6 map geri dönüşü. **En basit, en tutarlı.**

## H5 — SIS, KEŞİF, YAPILAR, TÜCCARLAR

- Küçük harita kalır. Sis/keşif zaten kararlı (D15/D16). Tüccarlar: koş sonu / kale. Yapılar: **fazlası kesilir** — ritual indirme; her yapı tek "unique opportunity" taşır.

## H6 — RİSK VE ÖLÇÜM

- Metrikler: boşta kule oranı <%20; en çok vuran kulenin payı <%50 (tek-kule); ölüm noktası; **"ikinci kuleyi kaldır" testi** (2. kule kur, 1. kaldır, aynı sonuç mu?); SILENT/aşı oranı.
- **KESİNLEME YAPMAYIN:**
  1. ItB tarzı telegraf/bahis bilgisi (tez: bahis eksikliğinden sıkıcı, bilgi değil);
  2. Kule fiyatı düşürme / gelir artırma;
  3. Rün ailesi / eser sayısını artırma.

## H7 — SONUÇ (BENİM TEK YAPIM)

**Önerdiğim tek yapı:** Her biome için **tek zincirli kampli rota** (kamp zinciri, son kamp her mapin son dalgası), **kale önündeki ortak gövde** (son %50) ile kule yerleşimi, **10/12/12 dalga planı**, **koş başı Mühür profili**, **yatırım taşınmaz** (hiçbir şey taşınmaz). Bu plan, 5–6 küçük harita önerisinin ta kendisini reddediyorum: en basit çözüm değil, en pahalı çözümdür.

---

## Kaynaklar (dış iddialar)

- Slay the Spire map generation: https://slaythespire.wiki.gg/wiki/Map_Generation
- StS map pathing / elites-rest-shops analysis: https://glyphshuffle.com/blog/slay-the-spire-map-pathing-elites-rest-shops
- Procedural map uncertainty (FDG): https://dl.acm.org/doi/full/10.1145/3723498.3723846
- StS map generation steam guide: https://steamcommunity.com/sharedfiles/filedetails?id=2830078257
- Hades god mode (ödül/ilerleme modeli): https://www.rockpapershotgun.com/hades-god-mode-hell-mode
- Tower design (lanes/paths/mazes, choke points): https://www.youtube.com/watch?v=vRXiUqlZZUg ; https://tower-defense.co
- Coalition birincil bulguları (iç kaynak): `docs/research/design_coalition_2026-12-06/`, `docs/research/balance_playtest_2026-12-06.md`, `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md` (D7–D19), `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md`, `docs/DECISIONS.md`.
