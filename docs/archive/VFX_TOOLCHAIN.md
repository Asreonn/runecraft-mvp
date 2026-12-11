> ARCHIVED 2026-12-11: moved from `docs/VFX_TOOLCHAIN.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX araç zinciri

Oyuncunun hiçbir aracı kurması gerekmez: bütün çıktılar (`assets/vfx/`) projeye girer ve çalışma zamanında
yüklenir (`assets/` `.gdignore` altında; GLB'ler `scripts/glb.gd`, PNG `Image.load_from_file`).

## Kullanılan araçlar

| Araç | Sürüm | Lisans | Kullanım | Durum |
|---|---|---|---|---|
| Godot | 4.7.2.stable (arch) | MIT | çalışma zamanı, shader'lar, GPU testleri | kullanıldı |
| Blender (CLI) | 5.2.3 LTS (`~/.local/bin/blender`, Steam) | GPL-3 (araç); çıktı GLB'ler bizim | VFX mesh kiti | kullanıldı |
| Blender MCP | — | — | bu oturumda bağlantı yok (ECONNREFUSED) | kullanılamadı; CLI ile aynı iş yapıldı |
| Python 3 + numpy 2.5.3 + Pillow 12.3.0 | sistem | BSD / HPND | gürültü atlası | kullanıldı |
| ImageMagick (`magick`) | sistem | ImageMagick lisansı | yalnız test karelerinden temas tabakası | yardımcı |
| gamescope | sistem | BSD-2 | başsız GPU çekimleri | kullanıldı |
| Material Maker | 1.8 (linux tarball, sha256 `8e8eb705…913b3`) | MIT | değerlendirildi | **kullanılmadı** (aşağıda) |

## Üretim komutları (proje kökünden)

```bash
# 1) Gürültü atlası: assets/vfx/vfx_noise.png (256², RGBA; r=fbm, g=hücre, b=akış çizgisi, a=ince tane; hepsi döşenir)
python3 production/vfx/make_vfx_noise.py
#    → production/vfx/receipts/vfx_noise.json (seed 20261108, sha256)

# 2) Mesh kiti: assets/vfx/meshes/{crystal,spike,rock,dome,band,swirl,crescent}.glb
blender --background --factory-startup --python production/vfx/blender/make_vfx_meshes.py
#    → production/vfx/receipts/vfx_meshes.json (Blender sürümü, seed 1108, her GLB için sha256 / köşe / yüz)

# 3) Kapsam matrisi belgesi
python3 tools/vfx_coverage_matrix.py

# 4) GPU vitrin çekimleri (her efekt 2–3 yaşta, deterministik VFX saati)
gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
  res://tests/visual/vfx_showcase.tscn -- --shots tests/artifacts/vfx_showcase/high --quality high

# 5) GPU kare maliyeti (önce/sonra, dört ön ayar, 8 senaryo)
gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
  --script res://tools/vfx_bench.gd -- --out res://tests/artifacts/vfx_bench/after.json
```

Her Godot çalıştırması paylaşılan kilit altında yapıldı:
`flock work/locks/godot.lock timeout … nice -n 10 …` (`work/vfx_overhaul/scratch/*.sh`).

## İncelenen açık kaynak VFX depoları (2026-11-08, GitHub API)

| Depo | Kod lisansı | Varlık lisansı | Karar |
|---|---|---|---|
| RodZill4/material-maker | MIT | — | Araç olarak değerlendirildi (aşağıda). |
| alexnikop/VFEZ-godot | MIT | MIT | Kopyalanmadı. Fikir: "şekil + gürültü aşındırma" shader'ı — kendi `vfx_particle_body` maskelerimizde benzer yaklaşım. |
| Alkaliii/spellbook-gd | MIT | MIT | Kopyalanmadı. Fikir: tek "uber" shader + mod/uniform; `vfx_energy` / `vfx_ribbon` mod tabanlı tasarım. |
| gdquest-demos/godot-4-VFX-assets | MIT (kod) | **CC-BY-NC-SA 4.0 (dokular/modeller)** | **Ticari risk**: varlıkları projeye alınmadı. |
| haowg/GODOT-VFX-LIBRARY | MIT | MIT | Kopyalanmadı; GPUParticles3D sahne kütüphanesi, bizim batch mimarisine uymuyor. |

Projeye hiçbir üçüncü taraf kod/varlık dosyası eklenmedi; bütün shader, mesh ve dokular bu görevde üretildi.

## Material Maker değerlendirmesi

`work/vfx_overhaul/tools/` içine indirildi (99 MB), çalıştırıldı:
- `./material_maker.x86_64 --headless` → tema/HDR uyarıları ardından **core dump** (shader grafiği GL bağlamı ister).
- Dokümantasyonda toplu/CLI dışa aktarma yok; kullanmak GUI otomasyonu gerektirir (kullanıcı kuralı: GUI
  otomasyonu en fazla ~2 deneme). İndirme yerden kazanmak için silindi.
- Yerine: deterministik numpy gürültü atlası (tek dosya, seed'li, makbuzlu). Shader'lar tek 256² atlası 4 kanaldan
  okur; prosedürel gürültüyü her pikselde hesaplamaktan ucuzdur.

## Blender MCP

Oturum başında `blender` MCP sunucusu bağlanamadı (ECONNREFUSED); brief "önce doğrula" diyordu — doğrulandı ve
çalışmıyor. Aynı Blender kurulumunun CLI'ı (`blender --background --python`) çalıştı ve mesh kiti onunla üretildi;
MCP üzerinden canlı mesh testi **yapılamadı** (açık madde).
