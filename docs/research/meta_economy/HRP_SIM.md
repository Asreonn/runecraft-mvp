# KRP ekonomisi simülasyonu (F8)

`python3 tools/meta/hrp_sim.py --accounts 3000 --runs 220` — kurallar `data/meta/meta_rules_v1.json` (`rewards`, tablo hrp_v2), maliyetler registry (Lütuf tam 178 KRP, kapasite 48, şu an harcanabilir 102, hepsi 226).

Hedefler (GDD §1): ilk keşif 1–3. koşu · ilk belirgin build 5–10 (≈15 KRP) · iki gelişkin build 15–25 (≈40 KRP) · tamamı ≈45–70 koşu.

| Oyuncu | kart alma | KRP/koşu (ilk 10) | ilk düğüm | 15 KRP | 40 KRP | şu an harcanabilir | hepsi (226) |
|---|---:|---:|---|---|---|---|---|
| novice | %100 | 1.48 | 1 (1–1) | 10 (9–12) | 28 (25–30) | 70 (65–75) | 155 (148–162) |
| novice | %80 | 1.43 | 1 (1–1) | 11 (9–13) | 29 (25–32) | 73 (68–78) | 162 (155–170) |
| average | %100 | 3.06 | 1 (1–1) | 6 (4–7) | 13 (11–16) | 29 (26–32) | 57 (53–61) |
| average | %80 | 2.84 | 1 (1–1) | 6 (4–8) | 14 (11–17) | 31 (27–34) | 61 (56–65) |
| expert | %100 | 4.04 | 1 (1–1) | 4 (3–6) | 10 (9–12) | 23 (21–26) | 46 (43–49) |
| expert | %80 | 3.73 | 1 (1–1) | 5 (3–6) | 11 (9–13) | 25 (22–27) | 50 (46–53) |

Hücreler: medyan koşu (10.–90. yüzdelik). `221` = süre içinde ulaşılamadı.

Varsayımlar (ölçülmedi): harita başına tamamlanan POI (acemi 3, ortalama 5, uzman 6; türler eşit), mağara yarı yarıya 2. kata iner, meta güç kazanılan her 15 KRP için koşuyu +1 dalga uzatır (en çok +10; Lütuf G4/G5 ve uzmanlık bunun kaynağı — ölçülünce düzeltilecek), Hücum yok.
