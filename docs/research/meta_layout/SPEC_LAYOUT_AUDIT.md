# Uzmanlık Ağı — yerleşim ve bağlantı denetimi

`python3 tools/meta/spec_layout.py` (deterministik). Kaynak graf: `data/meta/specialization_v1.json`; çıktı `data/meta/specialization_layout_v1.json`.

- Düğüm 202, bağlantı 270; sektörler arası 53 bağ köprü halkası üzerinden (radyal çıkış + yay), düz çizilen 217 bağ arasında kesişen çift **17**.
- Sektör sırası (saat yönü, tepeden): 4.2 Rün — Ateş ve Yanma → 4.3 Rün — Buz, Chill ve Donma → 4.6 Rün — Zehir ve DoT → 4.10 Yapılar — Keşif ve Kamp Okuma → 4.9 Tüccar — Ekonomi ve Teklif Stratejisi → 4.11 Artifact — Eser Kombinasyonları → 4.8 Kule — Savunma Mimarisi → 4.7 Crafting — Olay Grafiği ve Simya → 4.4 Rün — Elektrik ve Zincir → 4.5 Rün — Su, Islaklık ve Akış
- Sıra maliyeti (Σ bağ × halka uzaklığı): 93.0

## Komşu olmayan sektörleri birleştiren hibritler (yeniden bağlanma adayı)

- yok

## En uzun 12 bağlantı

- `UC21`–`UI11` 1766
- `UC15`–`UP11` 1506
- `UC14`–`UF11` 1389
- `UC22`–`UW11` 1289
- `UE11`–`UX22` 1031
- `UM05`–`UX08` 1003
- `US09`–`UX09` 986
- `UC19`–`UE11` 974
- `UA11`–`UX10` 966
- `UA08`–`UX07` 962
- `UT22`–`UX17` 955
- `UP06`–`UX16` 934
