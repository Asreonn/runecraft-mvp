> ARCHIVED 2026-12-11: moved from `docs/design/vfx/reports/ENEMY_VFX_C2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Düşman V3 VFX (Neon) — Uygulama Raporu

Tarih: 4 Aralık 2026  
Durum: Uygulama tamamlandı; çalışma kopyası `work/enemy_vfx/repo/` içinde.

## Uygulama

- `scripts/vfx/enemy_fx.gd` içinde pooled VFX Kit düğümleri, paylaşılan malzemeler ve GPU batch'leri kullanan ayrı bir backend kuruldu. `scripts/vfx.gd` yalnızca ince facade, yaşam döngüsü ve istatistik bağlantılarını içeriyor. `scripts/vfx/vfx_kit.gd` değiştirilmedi.
- `data/vfx_styles_v1.json` altındaki `enemy_fx` bloğu Agnes, Tobias, Ollie, Wanda, Otto, Fergus, Mortimer, Rattle, Mudlark/Mudling ve Rollo efektlerini tanımlıyor. Agnes nefesi üç yükselen altın mote üretir; sürekli efektler scheduler ile seyrek güncellenir.
- Mekanik, hasar, durum uygulama, yol ve düşman davranışı değiştirilmedi. Yeni ikon çizilmedi; sabit düşman durum kimlikleri `blessed` ve `marching` olarak kaldı.
- `tests/test_enemy_fx.gd` facade çağrılarını, aura kapatmayı, süre sonlarını ve 200 tekrarlı çevrimi kontrol ediyor. `tools/vfx/enemy_fx_shot.gd` tek bir 13 başlıklı zoom 24 çekimi hazırlıyor.
- `TODO.md` içindeki Neon kaydı tamamlandı olarak işaretlendi.

## Doğrulama

- Komut: `bash tests/run.sh -- --only enemy_fx,vfx` (Godot kilidi altında).
- Test çalıştırıcısının iç sonucu **6.166/6.166**; `test_enemy_fx.gd` **37/37**, `test_vfx_sizes.gd` **691/691**, `test_vfx_system.gd` **79/79**. Çalıştırıcı son aşamada `HARNESS_ERROR` yazarak **1** ile çıktı. Sebep, seçili VFX paket testleri yüklenirken üçüncü taraf `vfx_packs/BinbunVFX*` dosyalarında **16** çözülemeyen temel sınıf ayrıştırma hatasıdır: `VFXControllerBB` 5, `VFXEmitterBB` 10, `VFXEffect` 1. Bu paket dosyaları bu değişiklik kümesinde yer almıyor.
- Gamescope çekimi `tests/artifacts/enemy_fx_sheet.png` konumuna yazıldı: **1920×1080 PNG**, **3.210.891 bayt**, raporlanan zoom **24**, **13 efekt grubu**. Çekim aracı `ENEMY_FX_SHOT` satırıyla çıktı yolunu doğruladı.
- Çekim sonrasında Compatibility renderer kapanışta RID sızıntı tanılamaları yazdı: 445 ObjectDB örneği, 1 kaynak, 137 mesh, 13 malzeme, 2 shader, 12 doku ve 137 sahne-cull instance RID. Ayrıca PipeWire ekran yakalama kullanılamadı; araç kendi viewport PNG'sini yine de kaydetti. Bunlar görüntü dosyasının oluşturulmasını engellemedi.
- Tam proje kabul komut seti bu görev kapsamındaki kısa son kontrol değildi ve çalıştırılmadı. Değişiklikler `repo_base` ile sınırlandırılmış kod/veri/test/araç karşılaştırmasında tutuldu; `repo_base/` değiştirilmedi.

## Claude incelemesi için açık görsel sorular

- Zoom 24 çekiminde çimen ve sahne nesneleri üzerinde altın/kırmızı küçük cues ile mor kule wispleri kolay seçilmiyor. Bu okunabilirlik seviyesi onaylı mı; Claude'un ekranda farklı bir yerleşim/kontrast tasarımı istemesi gerekiyor mu?
- Çekimde portal çiftinin halkaları izometrik bakışta ince ve düşük kontrastlı görünüyor. Claude'un onayladığı dik duran kapı halkası yönelimi bu kamerada yeterince okunuyor mu?
- Yağ birikintisinin koyu merkezi çekimde neredeyse düz siyah görünüyor. Kahverengi parlaklık ve yavaş sheen mevcut efekt dilinde yeterince belirgin mi?
- Saat yüzü kule tabanında yatay bir halka ve ibrelerle kuruldu. Claude'un “kule çevresinde saat yüzü” tasarımında bu yatay okuma mı amaçlanıyor?

Bu sorulara görsel karar eklenmedi; mevcut çıktı Claude incelemesine bırakıldı.
