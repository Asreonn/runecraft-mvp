# Wind v2 — QA sonrası engelli tasarım adayı

Kullanıcı talebi: Wind'e, aynı küp rün ailesinin içinde, kendine özgü kalın bir rüzgâr amblemi kazandırmak.
Bu klasör kullanıcı tarafından onaylanmış kaynak değildir.

**Tur 2 durumu:** REVIEW_1 kaynak üretim yöntemini reddetti. Kanonik araçlar bu
kopyada hâlâ yok; Goxel MCP sunulmuyor. Mevcut VOX/GLB dosyaları tur 1'in
kanonik olmayan tarihsel adaylarıdır. Bu turda yeniden üretilmedi. `build.py`
ve `rebuild.sh` yazma işleminden önce rc=2 ile durur; yedek üretim kaldırıldı.
Makbuzdaki eski üretici hash'i tur 1 betiğine aittir; güncel engelli girişin
bu modelleri ürettiği iddia edilmez.

## Görsel dil

- Ortak küpün çerçevesi ve G1–G5 basamakları korunur. Başka rünün GLB'si yeniden boyanarak teslim edilmez:
  mevcut Ateş GLB'lerinin kapalı hacmi yalnız ortak şablonun geometrisini geri okumak içindir; her yüzün
  eski artı işareti kapatılır, Wind'in açık kanca kıvrımı kabartılır.
- Üst ve dört yan yüzde üç voksel genişliğinde, aralarında en az üç voksel boşluk olan açık rüzgâr kancası.
  G1 tek kıvrım; G2 kuyruğu kalın bir dirsekle uzatır; G3 kabartmayı 2'den 3 voksele çıkarır;
  G4 köşelerde bağlı 4 voksel kalınlığında kanatlar; G5 ikinci kanat basamağı.
- Palet doğrudan `data/rune_colors_v4.json` Wind girdisidir: #354A40 çerçeve, #86AF98 çekirdek,
  #F0FFF4 amblem. Rastgele benek veya tek voksellik yeni çubuk eklenmez. Başka rün/palet girdisi değişmez.
- Kaynak Z yukarıdır. Ölçek 0,04 birim/voksel; GLB alt-orta pivotu Y=0'dır. Meshler statiktir.

## İki görsel inceleme

`tests/artifacts/wind_rune/template.png` mevcut Ateş ailesini gösterir.
`preview_round_1.png`: ilk kapalı kıvrım + dar ikinci akım 48 px'de halka gibi okundu.
`preview_round_2.png`: kapalı uç açıldı, dar akım kaldırıldı; kanca ve kalın kuyruk korundu.
`preview.png` aynı ikinci tasarımı doğrudan son optimize runtime GLB’lerinden gösterir.
Her iki panoda Wind G1–G5 ile Ateş G1/G3/G5 vardır; alt satır 48 px CPU görüntülerinin nearest-neighbour 2× büyütmesidir.
Kamera 45° eğim / çapraz yaw'dır. Bu görüntüler UI sanatı değildir ve oyuna ikon diye kopyalanmaz.
Gerçek oyun kamerası, GPU aydınlatması ve ikon renderi Claude'un ayrı görsel kabul kapısıdır.

## Üretim ve sınırlama

Kopyada `production/runes/pipeline/template_kit.py`, `iso_preview.py`,
`production/tools/export/vox_to_glb.py`, `voxcore` ve kanonik rune-voxel-factory skill'i yoktur.
Ana ağaçtan dosya alınmadı. Bunların varmış veya çalıştırılmış olduğu iddia edilmez.
Tur 1'deki Ateş GLB ters örnekleme yöntemi QA tarafından kabul edilmedi.
`build.py` içindeki `recover()`/`model()` yalnız mevcut adayın bağımsız
kaynak/mesh denetimini sürdürebilmek için tutulur. VOX ve ham GLB yazıcıları
kaldırıldı; komut satırından kaynak üretimi kapalıdır.

Salt okunur araç kontrolü (eksik araçlarda beklenen rc=2):

```sh
python3 production/runes/wind_v2/build.py --check-toolchain
```

Doğrudan `--revision 2` çağrısı da `rebuild.sh` de aynı engeli bildirir.
Kanonik dosyalar sağlansa bile eski kurtarma üretimi açılmaz; önce gerçek
`template_kit.build()` ve voxcore API'sine uyarlama gerekir. Ardından
`vox_to_glb.py` ile ham modeller, ortak kilit altında mevcut
`tools/optimize_meshes.gd --best-cover` ile optimize modeller üretilmeli,
beş runtime dosyası ve kaynak/ham/optimize SHA256 makbuzu yenilenmelidir.
Ana ağaçtan dosya okuma/kopyalama yapılmadı.

Geçerli tanı komutları (bunların geçmesi kanonik üretim şartını karşılamaz):

```sh
python3 tests/python/test_wind_model_pipeline.py
python3 production/runes/wind_v2/verify.py --raw-only
python3 production/runes/wind_v2/verify.py
```

`verify.py`: VOX formatı/paleti, tek bağlı kaynak, doğru dış yüzler/renkler, eksik/çift/iç yüz olmaması,
0,04 kafesi, dışa bakan üçgenler, alt pivot, runtime/optimize eşliği, tek yüzey ve her grade'de
Ateş eşdeğerinin ≤1,5 katı üçgen bütçesini ölçer. Motor testlerinin yerini almaz.

Yeni Penpot sanatı gerekmez. Mevcut Wind UI ikonları değiştirilmez; Claude yeni modelden ikon renderini yapmalıdır.
