# Harita ve koşu yapısı tartışması — sonuç (6 Aralık 2026)

**Soru (kullanıcı):** "Slay the Spire gibi savaş savaş: küçük 2–3 kamplık haritalar, belki dallanır, 5–6 harita.
Kaleye tek yol mu, sonra mı dallansın? Kule pahalı (hem mana hem taş), oyuncu 'az ama verimli' psikolojisine giriyor
ve birleşme noktasına yığıyor; belki küçük tek yollu haritalar."

## Süreç

| Üye | Model | Tur 1 | Tur 2 | Not |
|---|---|---|---|---|
| TD harita tasarımcısı | Nemotron 3 Ultra | ✓ | ✓ | Eski "Kor / Rün Ocağı" kavramlarını kullandı; tarif taşımayı "Rün Çekirdeği" adıyla savundu |
| Koşu yapısı | Seaglass alpha | ✓ | ✓ | İçerik iyi, metin dağınık (iç sesi cevaba karıştı) |
| Rahat strateji | ERNIE 5.5 flash | ✓ | ✓ | Web araması çalışmadı; en net çapraz sorgu |
| Oyuncu gözü | Particle 1 | ✓ | ✓ | En somut ve oyunun sayılarına dayalı; sayılarını doğruladım |
| Şeytanın avukatı | Flint 40B | ✓ | ✗ | Tur 2'de Tur 1'i yeniden yapıştırdı |

- Yalnız ücretsiz modeller kullanıldı. DeepSeek, MiMo, Big Pickle ve Hy4'ün opencode ücretsiz kotası o gün bitmişti.
- Çalışma ortamı salt okunur, yalıtılmış kopyaydı. Ana ağaçta beklenmeyen değişiklik yok.
- 3. tur (kırmızı takım) yapılmadı.

## Claude'un doğruladığı sayılar

- Kule menzili 4 karo, düşman hızı saniyede 1 karo, ıslaklık 3 / 3,5 / 4 sn (G2–G4). Kaynak: `data/rune_mechanics_v1.json`
  `reference`, `runes.water.grades`.
- `parallel_cap`, çiftleri `[dalga eşiği, tavan]` olarak okunur (`wave_director.gd`). Nemotron'un "harita başına"
  okuması yanlış.
- Şampiyon kaçışı bugün kalan cana bakmadan tam 4 / 6 / 8 / 10 hasar veriyor. Kalan canla orantılı hasar yalnız bir
  öneri.
- `WAVES_PER_CAMP = 5` (`enemy_camps.gd`); DECISIONS #14'e göre bir kamp art arda beş dalganın sahibidir.
- Harita üreteci zaten bir `buildable` maskesi döndürüyor. Sabit inşa yuvaları bu maskeyi daraltarak yapılabilir.

## Uzlaşı (5 üyenin 4'ü ya da hepsi)

1. **Varsayılan tek yol.** Bugünkü 4 kapı / 4 kol bırakılır. "İki giriş" yalnız Mühür değiştiricisi olarak gelir ve
   varsayılan kapalıdır.
2. **Kalenin dibinde birleşme ve kale önünde tek ölüm bölgesi olmaz.** Yalnız Flint buna karşı çıktı. Reddedildi:
   oraya kurulan kule ölçülen "tek canavar kule + AFK" döngüsünün kendisi.
3. **Kamplar sırayla saldırır.** Eşzamanlılık en fazla haritanın son dalgalarında, kademeli olarak gelir. Örnek
   (Particle): A → B → A+B → A+B+şampiyon.
4. **Konum kararı mekaniklerden gelir, kule sayısından değil:**
   - Islatandan patlatana kadar en çok 4–7 karo "zincir penceresi".
   - U viraj.
   - Destek kümesi.
   - Kollar arasında ≥ 9 karo; böylece tek kule iki kolu birden göremez.
5. **Koşu iskeleti:** tam bir StS düğüm haritası yerine doğrusal omurga + ara sıra ikili seçim. 5–6 harita, harita
   başına 4–7 dk, koşu 30–50 dk. Flint 3 haritada kaldı.
6. **Yapılar ve tüccarlar haritalar arasındaki bir ekrana ("Karargâh") taşınır.** Orada 2–3 seçenek olur ve her birinin
   sonucu seçimden önce yazılı görünür. Kullanıcının "ne seçtiğimi anlamıyorum" şikâyetine doğrudan cevap.
7. **Mühür** harita seçim adımında takılır.
8. **Hesap düzeyinde tanıtım:** harita başına en çok 1 yeni tür. İlk çıkışta 1 tane gelir; aynı haritanın sonraki
   dalgaları o türe verilecek cevabı sınar.
9. **Şampiyon uçurumu küçülür:** kaçış 2–4 hasar, ilk şampiyon dalga 3'ten önce gelmez.
10. **Ölçüm:**
    - Boşta kule oranı < %20.
    - En çok vuran kulenin payı < %45–50.
    - Ölüm noktası medyanı %45–75.
    - "İkinci kuleyi kaldır" testi: ilk 3 kuleden biri çıkarılınca kazanma oranı belirgin düşmeli.
    - "Tek kule + 2 destek" 3. dalgada kaybetmeli.
    - Hazırlık süresi ≤ 90 sn.

## Ayrışma (kullanıcı kararı gerekiyor)

### A. Serbest inşa mı, sabit inşa yuvaları mı?
- **Seaglass ve Particle:** serbest inşa kapansın; haritada sınırlı, türü belli yuvalar olsun (saldırgan / destek /
  plato +1 menzil), her yuvaya 1 kule, kale önüne en çok 1–2 kule. Gerekçe: "kule az + tek yol = yığma;
  kule az + yuva kıt = konum kararı". Particle, Rogue Tower yorumlarında tek noktaya yığma şikâyetini kaynak gösteriyor.
- **ERNIE'nin itirazı:** 8 yuva, alınabilecek 2–3 kuleye göre fazla ve boş yuvalar gürültü yapar; yuva sayısı alınabilir
  kule sayısını izlesin (3 → 5).
- **Claude:** yuva kıtlığı bu tartışmanın en güçlü yeni fikri, ama oyunun "her yere kur" hissini değiştiriyor. Önce
  gri kutuda karşılaştırılsın:
  - V1: 5–6 türlü yuva.
  - V2: bugünkü serbest inşa.
  - Aynı tohum, aynı harita. Particle'ın önerdiği ara çözüm de denenebilir: 6 yuva + 2 serbest.

### B. Harita geçince yatırım
| Seçenek | Kim | Ne taşınır |
|---|---|---|
| Hiçbir şey (bugünkü gibi yalnız mana / taş / eser) | ERNIE, Flint | Harita küçük, 3 alımla yeniden kurulur |
| Gövde döner, rün gider | Seaglass | Gövdeler cephaneliğe döner; rün ve aşılar haritayla silinir |
| %100 iade + tarif kartı | Particle | Kule tam iadeyle sökülür; her harita 1 bedava gövde verir; son tarif dükkânda tam fiyatla tek tıkla yeniden alınır ("hatırlatma, güç değil"); kule fiyat sayacı her haritada sıfırlanır |
| Tarif "Rün Çekirdeği" olarak taşınır | Nemotron | **Reddedildi:** kullanıcının istemediği tarif taşımanın başka adı |

**Claude'un önerisi:** gövde döner, rün gider.
- Gövde koşu boyunca birikir. Ağaçtaki "kuleler" kolu ve gövdenin kule kimliği ile tutarlı.
- Rün ve aşılar her haritada yeniden kurulur. Kale dükkânı her rünü her açık derecede tek tıkla satıyor, yani küçük
  haritada bu bir alışveriş angaryası olmaz.
- Kule fiyat sayacı her haritada tabana döner. Yoksa 5. haritada kule kurulamaz.

### C. Harita sayısı ve biçimi
- **Particle:** 3 biyom × 2 harita = 6 savaş. Her biyomun 2. haritası boss haritası.
- **Seaglass / Nemotron:** harita başına 1 kamp.
- **ERNIE:** harita başına 2–3 kamp.
- **Biçim önerileri:**
  - Particle: 44×18 karoluk "şerit". Kare değil şerit, çünkü küçük kare haritada her yuva her yolu görür.
  - Seaglass: ~20×13 karo.
  - Nemotron: ~24×24 karo.
- **Claude:** 6 harita (3 × 2), harita başına 2 kamp ve 4–6 dalga. Normal haritada iki kol yolun ~%40'ında birleşir,
  sonra kaleye tek koridor kalır. Boss haritası tek kamplı U şeklinde.

### D. Sis
- Particle: savaş haritasından kalksın.
- ERNIE: yalnız ödülleri saklasın.
- Nemotron: kalsın.
- **Claude:** yapılar Karargâh'a taşınırsa sisin saklayacak bir şeyi kalmaz. Savaş haritasında sis kalkar, gözcü kulesi
  yapısı da kalkar.

## Reddedilenler

- **Kale önünde tek ölüm bölgesi (Flint):** "tek canavar kule" makinesi.
- **4 kapı + barikat:** bugünkü 4 kol sorununun kopyası.
- **"Rün Çekirdeği" ile tarif taşıma:** kullanıcı istemedi.
- **Tam StS düğüm grafiği:** 6 savaşlık bir koşuda boş kalır.
- **Kule fiyatını düşürmek, bedava kule dağıtmak:** bizde kule = rün taşıyıcı + aşı gövdesi; bedava kule rünsüz,
  işe yaramayan kuleler üretir.

## Önerilen yapı (Claude sentezi)

```
KOŞU (≈40 dk)
 Neow: 3'ten 1 başlangıç eseri
  │
 [B1-H1] → Karargâh → [B1-H2 boss] → Karargâh → [B2-H1] → … → [B3-H2 boss] ⚑
                 │
                 ├─ Mühür takma (kademe + değiştirici + ödül çarpanı; biri her zaman değiştiricisiz)
                 ├─ 2–3 yapı / tüccar seçeneği (sonuç yazılı)
                 └─ ara sıra ikili harita varyantı seçimi

HARİTA (şerit, ~44×18 karo, sis yok)
  Kamp A ─────┐
              ├── birleşme (~%40) ── tek koridor ── Kale     dalgalar: A, B, A+B, A+B+şampiyon
  Kamp B ─────┘                                              (harita başına 4–6 dalga)
  inşa: gri kutu A/B → 5–6 türlü yuva  vs  serbest
```

Harita geçişi: gövdeler cephaneliğe döner, rünler ve aşılar silinir. Mana, taş ve eserler taşınır. Kule fiyat sayacı
her haritada sıfırlanır.

## Kaynaklar (üyelerden; Claude tek tek doğrulamadı)

- Slay the Spire harita üretimi: https://slaythespire.wiki.gg/wiki/Map_Generation
- StS koşularında yol seçimi ve risk analizi (FDG '25): https://dl.acm.org/doi/full/10.1145/3723498.3723846
- PoE 2 harita taşları: https://www.poe2wiki.net/wiki/Waystone
- Rogue Tower yorumları (tek noktaya yığma): https://steamcommunity.com/app/1843760/reviews/?browsefilter=toprated
- Nordhold olumsuz yorumları (aynı açılış, geri bildirim yok): https://steamcommunity.com/app/3028310/negativereviews/?browsefilter=toprated
- Kingdom Rush seviye tasarımı analizi: https://gameh5reviews.com/blog/an-academic-analysis-of-kingdom-rushs-level-design-examining-fixed-node-topology
