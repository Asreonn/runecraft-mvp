# Oyuncu seviyesi / Lütuf puanı ekonomisi (ST3, 23 Kas 2026)

`python3 tools/meta/level_sim.py --write --report docs/research/meta_economy/LEVEL_SIM.md` — girdiler: gerçek dalga düşman sayıları (`tools/meta/wave_kill_probe.gd`, yeni koşu, harita 1–3), oyuncu modelleri (`tools/meta/hrp_sim.py`, ölçülmüş kampanya ölümleri), Lütuf ağacı satın alınabilir puanı (`data/meta/grace_v3.json`).

Kural: 1 gerçek öldürme = 1 XP (oyunda elit/boss ek XP'si yok, eklenmedi); seviye başına +1 Lütuf puanı; eğri `xp_to_next(L) = round(a·L^p)`, a = 37.63, p = 1.00; en yüksek seviye 91 = 1 + 90 puan (ağaç tam açılır); toplam 154096 XP.

| Seviye | sonraki seviyeye XP |
|---:|---:|
| 1 | 38 |
| 2 | 75 |
| 3 | 113 |
| 5 | 188 |
| 10 | 376 |
| 20 | 753 |
| 30 | 1129 |
| 40 | 1505 |
| 50 | 1882 |
| 60 | 2258 |
| 90 | 3387 |

| Oyuncu | öldürme/koşu (medyan) | ilk koşuda seviye | tüm alt ağaç (medyan koşu, %10–%90) |
|---|---:|---:|---|
| novice | 1965 | 9 | 79.0 (79–79) |
| average | 4959 | 9 | 35.0 (33–37) |
| expert | 5472 | 13 | 30.0 (29–32) |

Varsayımlar (ölçülmedi): kaybedilen dalganın %0–60'ı ölmüş sayılır; her 6 Lütuf puanı koşuya +1 dalga ekler (en çok +8). Ağaç büyürse en yüksek seviye ve tablo `grace_v3.json`'dan yeniden hesaplanır.
