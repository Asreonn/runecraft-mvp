> ARCHIVED 2026-12-11: moved from `docs/reports/2026-11-25_27/05_kule_insa_animasyonu.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# 05 — Voksel voksel kule inşa animasyonu (26 Kasım 2026)

- [x] Kule inşa animasyonu, voksel voksel: `scripts/vfx/voxel_build.gd` modelin yüzey voksellerini çalışma anında çıkarıyor (greedy mesh yüzleri → kafes hücreleri, mesh başına önbellek), 2×2×2 voksellik tuğlalar (tek voksel oyun zoom'unda 2–3 px kalıp kar gibi görünüyordu) yukarıdan düşüp alttan yukarı, katman içinde rastgele sırayla yerine oturuyor; gerçek model her tuğlayı indiği karede gösteriyor (`tower_body.gdshader` build_*; ortak zamanlama `shaders/vfx/voxel_build.gdshaderinc`), inince kısa sıcak parıltı; rün gövde bitince yuvasına iniyor. ~1,45 sn, gerçek zaman, yalnız görüntü (kule ilk andan çalışır). Test `test_voxel_build` 22/22; GPU çekimleri `tests/artifacts/tower_build/v3/`, araç `tools/tower_build_shot.gd`.

- Kod: `scripts/vfx/voxel_build.gd`, `shaders/vfx/voxel_build.gdshader(inc)`, `shaders/tower_body.gdshader` (build_*), `scripts/tower.gd` `pop_in()`.
- Test: `tests/test_voxel_build.gd` 22/22. Çekim aracı: `tools/tower_build_shot.gd`.

![insa_animasyonu.jpg](images/insa_animasyonu.jpg)
