import csv
import json
import math
from pathlib import Path
import statistics as st
import analyze
import bench

ROOT=bench.ROOT
RUNS=bench.RUNS
CHOSEN='compensated40'
ALL=analyze.results()
BASE=ALL['baseline']
NEW=ALL[CHOSEN]
SUMMARY=analyze.summarize(ALL)
S=SUMMARY[CHOSEN]
assert len(BASE)==len(NEW)==128
COMMON=[k for k in BASE if k.startswith(('s08_','s20_'))]

def metrics(data, keys):
    pairs=[(BASE[k],data[k]) for k in keys if k in data]
    cs=[analyze.compare(a,b) for a,b in pairs]
    return {'n':len(cs),'kill':st.mean(abs(c['kill_pp']) for c in cs),
            'coverage':st.mean(abs(c['coverage_pp']) for c in cs),
            'dps':st.median(c['dps_ratio'] for c in cs if c['dps_ratio'] is not None),
            'real':st.median(c['real_total_ratio'] for c in cs if c['real_total_ratio'] is not None),
            'roots':st.median(c['root_rate_ratio'] for c in cs if c['root_rate_ratio'] is not None),
            'density':st.median(c['density_ratio'] for c in cs if c['density_ratio'] is not None),
            'leak_abs':st.mean(abs(b['enemies']['leaked']-a['enemies']['leaked']) for a,b in pairs),
            'leak_delta':st.mean(b['enemies']['leaked']-a['enemies']['leaked'] for a,b in pairs)}

CM={name:metrics(data,COMMON) for name,data in ALL.items() if all(k in data for k in COMMON) and not name.startswith('replay_')}
(RUNS/'common_stage_summary.json').write_text(json.dumps(CM,indent=2))
F=metrics(NEW,list(BASE))

def cell(d):
    return f"{d['enemies']['killed']} / {d['enemies']['leaked']} / {d['damage']['real_dps']:.2f}"

lines=[]
def add(s=''):lines.append(s)

add('# RuneCraft MVP — daha hızlı ve daha kalabalık ölçek çalışması')
add('\nÖlçüm: 2 Kasım 2026; Godot 4.7.2; bu klasördeki `repo/` anlık görüntüsü.\n')
add('## Kısa özet\n')
add(f'**Önerilen deney adayı: `{CHOSEN}` — saldırı ×2, vuruş ×0,40, düşman ×1,50, HP ×0,67; dört ailenin eşik/tavanları ×1,5 ve aşağıdaki süreli hasar telafileri.** 128 tamamlanmış dalgada öldürme oranının ortalama mutlak farkı **{S["kill_mae_pp"]:.2f} yüzde puanı**, dalga HP’sinden kaldırılan payın farkı {S["coverage_mae_pp"]:.2f} puan. Kurulumlar üzerindeki medyan oranlar: dalga başına gerçek hasar ×{S["real_total_ratio_median"]:.3f}, gerçek DPS ×{S["dps_ratio_median"]:.3f}, saniyelik ana saldırı başlangıcı ×{S["root_rate_ratio_median"]:.2f}, ortalama canlı düşman ×{S["density_ratio_median"]:.2f}.')
add(f'\n**“Aynı genel denge” tam sağlanmadı.** En büyük öldürme oranı farkı {S["kill_max_abs_pp"]:.2f} puan; kaçanların mutlak sayısı da korunmuyor (ortalama mutlak fark {F["leak_abs"]:.2f} düşman/dalga, işaretli fark {F["leak_delta"]:+.2f}). Bu aday bir oynanış deneyi önerisidir; üretim onayı değildir. Yalnızca global ölçek ve eşik değiştirmek özellikle zehir/kan için yeterli olmadı. Render FPS/p95/max **ölçülemedi**: gamescope Vulkan fiziksel aygıtı bulamadı. Aşağıdaki headless süreleri render performansı değildir.\n')

add('## Eski → yeni değerler\n')
add('| Ayar | Eski | Önerilen |\n|---|---:|---:|')
for key,new in [('attack_speed',2),('hit_damage',.4),('enemy_count',1.5),('enemy_hp',.67)]:
    add(f'| `scale.{key}` | 1 | {new:g} |')
add('| `carriers.projectile_hit.coef` | 1 | **1 — koru** |')
add('\nEşik/tavan çarpanı dört ailede de **×1,5**; sonuç pozitif en yakın tam sayıya, yarım değer yukarı yuvarlandı. Oyun `int()` kullandığından kesirli 4,5 bırakılmadı. Ana ve donör rünlerde, anahtarı tanımlayan **bütün dereceler** değiştirildi.\n')
add('| Rün / alan | Dereceler | Eski → yeni |\n|---|---|---|')
add('| ice / `cold_threshold` | G3–G5 | 3 → 5 |')
add('| electric / `charge_max` | G4–G5 | 3 → 5 |')
add('| poison / `max_stacks` | G1; G2–G3; G4; G5 | 1 → 2; 3 → 5; 4 → 6; 5 → 8 |')
add('| blood / `max_int` | G1; G2–G4; G5 | 1 → 2; 3 → 5; 4 → 6 |')
add('\n**Gerekli ek veri telafisi:** fire’ın bütün tanımlı `burn_dps` ve `trail_dps` değerleri ×0,67. Poison’ın bütün tanımlı `dps` değerleri, kanın bütün `per_tile` değerleri aşağıdaki formülle azaltıldı. Bu işlem eşik/tavan büyümesinin azami sürekli hasarı yükseltmesini de hesaba katıyor; saldırı koduna dokunmuyor.\n')
add('```text\npoison dps_yeni = dps_eski × 0,67 × [1 + 0,5 × (tavan_eski−1)] / [1 + 0,5 × (tavan_yeni−1)]\nblood per_tile_yeni = per_tile_eski × 0,67 × [1 + 0,25 × (tavan_eski−1)] / [1 + 0,25 × (tavan_yeni−1)]\n```')
add('\nÖrnekler: poison G3 DPS 7 → 3,127; G5 11 → 4,913; blood G3/karo 7,5 → 3,769; G5 16 → 8,338. Formül azami yığın gücünü telafi eder; yığının birikme süresini bire bir eşitlemez. Süreler, menzil, paket zamanlaması ve diğer katsayılar korundu. Tam uygulanabilir veri: [recommended_spec_overrides.json](runs/recommended_spec_overrides.json). Deneme kopyası: `runs/copies/candidate/`; eski kopya: `runs/copies/pristine/`.\n')

add('## Yöntem ve ölçütler\n')
add('Sabit benchmark: classic dünya, seed 3, 60 sabit işlem karesi/sn, simülasyon hızı ×3. Her tarif tek kuleyle yol mesafesi 8’de ve üç aynı kuleyle 6/10/14’te kuruldu. Aşamalar **3, 8, 13, 20**. Her koşul sıfırdan başladı; gerçek `enemies.mode=waves`, `from=aşama` kullanıldı. Isınma dışlanmadı. İlk dalga tamamen öldürülüp/kaçıp bittiğinde ölçüm sonlandı; ikinci dalga verisi karışmadı. Kullanılan harita ve hücreler JSON çıktılarında kayıtlı.\n')
add('`runs/harness/wave_observer.gd`, değişmemiş sandbox’tan türeyen bir **ölçüm sürücüsü**: oyun durumuna/hasarına/eşiklerine atama yapmaz; sayaçları, kule zamanlayıcılarını ve VFX hareketlilerini okur, dalga tamamlanınca rapor yazıp işlemi sonlandırır. Bütün oynanış farkları JSON `spec` değerlerinden gelir. Ana deneylerin Godot kullanıcı/veri dizinleri `runs/environment/` altına yönlendirildi; ilk import/denemede varsayılan kullanıcı yollarına yazma hatası loglarda korunuyor. Aynı süreyle stok sandbox kontrolü ve üç deterministik tekrar (sayısal tolerans 1e-9; deneyin üst süre sınırı karşılaştırma dışı) [validation/checks.json](runs/validation/checks.json) içinde. İlk 240 sn sınırında bitmeyen girdiler/çıktılar `runs/incomplete_240s/` altında korundu; daha uzun sınırla yeniden ölçüldü.\n')
add('Gerçek DPS = gerçekten eksilen HP / dalganın tamamlanma süresi; overkill hariç. Dalga başına hasar ayrıca `real_total` olarak tutuldu. Öldürme oranı = öldürülen / doğan; HP kapsamı = gerçek hasar / o dalganın toplam başlangıç HP’si. Hata değerleri eşleştirilmiş koşullardaki mutlak farkların ortalamasıdır; oranlar koşul bazındaki oranların medyanıdır. **Mutlak kaçan sayısı, kaçış oranı ve kale hasarı farklı ölçütlerdir.** Aşağıdaki ham sayılar bu farkı görünür tutar.\n')
add('“Ana saldırı” sayacı projectile/beam/meteor kule zamanlayıcısı sıfırlamalarını, hive ısırıklarını ve volcano püskürme zamanlayıcısı sıfırlamalarını gözler. Bu, başlatılan saldırıların göstergesidir; başarılı isabet sayısı değildir. Volcano boş hedefle de zamanlayıcı sıfırlayabilir. Zincir isabetleri, donmuş öldürmeler ve shard’lar ayrı gerçek savaş sayaçlarıdır. Canlı yoğunluğu headless sahne nüfusudur; görünürlük veya ekran görüntüsü kanıtı değildir.\n')
add('Düşman sayısını artırmak paket boyutunu artırmıyor: aynı boydaki paketlerin **sayısı** artıyor. Önerilen adayda dalga süresi medyan ×%.3f. ×1,50 düşman ve ×0,67 HP çarpımı yaklaşık bir olsa da tür yuvarlaması ve her beşinci dalgadaki tek boss nedeniyle toplam HP tam korunmuyor.\n' % S['duration_ratio_median'])
add('| Aşama | Doğan eski → yeni | Toplam başlangıç HP eski → yeni | Oran |\n|---:|---:|---:|---:|')
for stage in [3,8,13,20]:
    k=f's{stage:02d}_fire3_n1';a,b=BASE[k],NEW[k];h0,h1=analyze.hp_budget(a),analyze.hp_budget(b)
    add(f'| {stage} | {a["enemies"]["spawned"]} → {b["enemies"]["spawned"]} | {h0:.1f} → {h1:.1f} | {h1/h0:.3f} |')

add('\n## Aday karşılaştırması\n')
add('Adil tarama karşılaştırması için aşağıdaki bütün satırlar **aynı 64 koşulu** kullanır: 16 tarif × 1/3 kule × aşama 8/20. A/B’nin eşik ×1/×1,5/×2 ana taraması ayrıca bütün dört aşamada 128 koşuldan oluşur. A=(2;0,5;1,5;0,67), B=(2;0,5;2;0,5). `t` dört ailenin ortak eşik çarpanı; `c` projectile-hit katsayısıdır. `mixed`: ice/electric ×1,5, poison/blood ×1. `comp`: yukarıdaki sürekli hasar telafisi. `ice4`: ice eşiği 5 yerine 4. `pace_only`: (2;0,5;1;1), t=1,5.\n')
add('| Aday | Öldürme hatası (puan) | HP kapsamı hatası (puan) | Gerçek hasar oranı | DPS oranı | Saldırı/sn oranı | Canlı yoğunluğu oranı |\n|---|---:|---:|---:|---:|---:|---:|')
order=['A_t1','A_t1.5','A_t2','B_t1','B_t1.5','B_t2','A35_t1.5','A40_t1.5','A45_t1.5','A50_mixed','A40_mixed','A_hp80_t1.5','A_hp90_t1.5','A_t1.5_c50','A_t1.5_c75','B_t1.5_c50','pace_only','compensated40','compensated50','comp40_ice4','comp50_ice4']
for name in order:
    if name not in CM:continue
    d=CM[name]
    add(f'| {name} | {d["kill"]:.2f} | {d["coverage"]:.2f} | {d["real"]:.3f} | {d["dps"]:.3f} | {d["roots"]:.2f} | {d["density"]:.2f} |')
add('\n`A35/A40/A45` yalnız vuruşu 0,35/0,40/0,45 yapar. `hp80/hp90` HP’yi 0,80/0,90 yapar. HP’yi yükselten adaylar öldürme oranını yaklaştırabilir; dalga başına gerçek hasarı da yükselttiğinden aynı HP/hasar bütçesi değildir. Öneride düşük öldürme/HP kapsamı hatası ve eskiye yakın dalga başına gerçek hasar birlikte tercih edildi. En büyük örnek sapmalar: aşama 3 / tek volcano3, 5/12 → 12/18 öldürme (+25 puan); aşama 13 / üç poison5, 24/32 → 25/48 (−22,92 puan). Hiçbir aday bütün tarifleri ve mutlak kaçış/kale baskısını bire bir korumuyor.\n')

add('## Denge tablosu — eski ve önerilen\n')
add('Her hücre **öldürülen / kaçan / gerçek DPS (HP/sn)**. Bütün satırlar tamamlanmış tek dalgadır; sonda canlı yoktur. 16 tarif × iki kule sayısı × dört aşama = 128 eşleştirme.\n')
add('| Aşama | Kurulum | 1 kule eski | 1 kule yeni | 3 kule eski | 3 kule yeni |\n|---:|---|---:|---:|---:|---:|')
raw=[]
for stage in [3,8,13,20]:
    for rid in bench.RECIPES:
        keys=[f's{stage:02d}_{rid}_n{n}' for n in [1,3]]
        add(f'| {stage} | {rid} | {cell(BASE[keys[0]])} | {cell(NEW[keys[0]])} | {cell(BASE[keys[1]])} | {cell(NEW[keys[1]])} |')
        for n,key in zip([1,3],keys):
            a,b=BASE[key],NEW[key]
            raw.append({'stage':stage,'setup':rid,'towers':n,'recipe':bench.RECIPES[rid],
                        'old_kills':a['enemies']['killed'],'new_kills':b['enemies']['killed'],
                        'old_leaks':a['enemies']['leaked'],'new_leaks':b['enemies']['leaked'],
                        'old_real_dps':a['damage']['real_dps'],'new_real_dps':b['damage']['real_dps'],
                        'old_real_total':a['damage']['real_total'],'new_real_total':b['damage']['real_total'],
                        'old_duration_s':a['measured_s'],'new_duration_s':b['measured_s']})
with (RUNS/'balance_table.csv').open('w') as f:
    w=csv.DictWriter(f,fieldnames=list(raw[0]));w.writeheader();w.writerows(raw)
add('\nTarifler:\n')
for rid in ['hit_graft','dot_graft','freeze_graft','user_combo']:
    add(f'- `{rid}` = `{bench.RECIPES[rid]}`')
add('\nTam süreler, gerçek hasar toplamları ve bütün sayaçlar [balance_table.csv](runs/balance_table.csv), [comparisons.csv](runs/comparisons.csv) ve `runs/waves/<aday>/*.json` içinde.\n')

add('## Aşı gücü ve dengeleyici\n')
add('Aşıyı izole eden kontrol: değişmemiş stok sandbox, aynı düşman akışı, aşama 20’nin HP’si, tek kule, 75 sn çalışma/15 sn ısınma sonrası 60 sn ölçüm; bütün koşullarda enemy_count=enemy_hp=1 ve eşikler eski değerlerinde. Böylece dalga süresi/HP değişimi bu karşılaştırmaya karışmıyor.\n')
add('| Tarif | Eski gerçek DPS | Saldırı ×2, hit ×1 | Saldırı ×2, hit ×0,5 | Aynısı + projectile coef ×0,5 |\n|---|---:|---:|---:|---:|')
for rid in ['fire3','hit_graft','dot_graft','freeze_graft','poison3']:
    vals=[json.loads((RUNS/'stream'/name/f's20_{rid}_n1.json').read_text())['damage']['real_dps'] for name in ['baseline','attack_only','half_hit','half_hit_c50']]
    add(f'| {rid} | '+' | '.join(f'{v:.2f}' for v in vals)+' |')
add('\nHit aşısında saldırı ×2 tek başına DPS’yi 56,79 → 102,16 (+%79,9) yapıyor. Hit ×0,5 bunu 61,29’a (+%7,9) indiriyor; düz fire3 aynı kontrolde +%8,8. Bu örnekte **hit aşısı düz kuleye göre ekstra güç kazanmıyor**: göreli kazanç yaklaşık ×0,992. Zincir isabeti 219 → 453; daha çok olay üretme hedefi gerçekleşiyor. Projectile coef=0,5 DPS’yi 49,41’e düşürüyor (eskiye göre −%13,0); öneride bu ek ceza yok.\n')
add('DoT aşısı 57,59 → 60,08 (+%4,3) ile yakın kalıyor. Freeze aşısı ise 14,46 → 20,61 (+%42,5); poison3 15,68 → 24,46 (+%56,0). `projectile_hit.coef` bunlara çözüm olmuyor. Kodda anlık kök Damage `ctx.power` ile çarpılırken, DoT tikleri/alanlar ve freeze alt olayları yeni power=1 bağlamı açıyor. Projectile katsayısı yalnız ilgili taşıyıcıdan derlenen anlık donör Damage’ını azaltır; zincir sayısını, statüyü veya süreli DPS’yi azaltmaz. Bu nedenle eşik ve sürekli hasar telafisi gerekiyor. Kaynak: `repo/scripts/tower.gd:169`, `repo/scripts/rune_lib.gd:338`, `repo/scripts/combat.gd:354`.\n')
add('| Kurulum | Önerilen adayda ortalama öldürme oranı farkı (puan) | Medyan gerçek DPS yeni/eski |\n|---|---:|---:|')
for rid in ['fire3','hit_graft','dot_graft','freeze_graft','poison3','blood5']:
    d=S['recipes'][rid]
    add(f'| {rid} | {d["kill_pp_mean"]:+.2f} | {d["dps_ratio_median"]:.3f} |')

add('\n## Oyuncunun kombosu\n')
add('`ice5{ice_shards:[electric3{chain:[ice3]}]}` **bazı aşama/kurulumlarda yeni tempoda çalışıyor; her koşulda değil.** Donma tek başına yeterli değil: düşman donmuşken ölmeli ve shard/zincir için yakında canlı hedef kalmalı. Donmayı sahiplenen op da shard taşımalı; donör ice3 donması bunu sağlamaz. Eski benchmark’ın sekiz koşulunda da donmuş öldürme, shard ve zincir isabeti sıfırdı.\n')
add('| Aşama / kule | Eski donmuş öldürme / shard / zincir | İlk A_t1 adayı | Önerilen aday | Önerilen shard ıskası |\n|---|---:|---:|---:|---:|')
for stage in [3,8,13,20]:
    for n in [1,3]:
        key=f's{stage:02d}_user_combo_n{n}'
        def combo(d):return ' / '.join(str(int(d['events'].get(k,0))) for k in ['kill_frozen','shard','prop.ChainTransfer.hit'])
        add(f'| {stage} / {n} | {combo(BASE[key])} | {combo(ALL["A_t1"][key])} | {combo(NEW[key])} | {int(NEW[key]["events"].get("shard_miss",0))} |')
add('\nÖrneğin ilk A_t1 adayında aşama 8 / tek kule: 7 donmuş öldürme, 15 shard, 28 zincir isabeti. Eşiği 3 → 5 yapmak erken öldürmelerde donmayı yeniden engelleyebilir. Ölçülen `shard`, başarılı isabet değil üretilmeye çalışılan parça sayısıdır; ıskalar ayrıca gösterildi. `chain` de herhangi bir grafik parıltı değil gerçek `prop.ChainTransfer.hit` sayacıdır.\n')

add('## FPS ve frame-time\n')
add('İstenen gamescope komutu hem pristine hem candidate kopyasında çalıştırıldı; ikisi de exit=1, `vulkan: failed to find physical device / Failed to create backend` ile Godot başlamadan bitti. Bu sandbox’ta `/dev/dri` yok. PCI/sysfs Intel Raptor Lake-S UHD (8086:a788) ve NVIDIA RTX 4060 Mobile (10de:28a0) gösteriyor; render aygıtına erişim olmadığı için **Intel mi NVIDIA mı kullanıldığını ölçemedik**. Fiziksel GPU modelinin görünmesi render erişimi kanıtı değildir.\n')
add('| Render ölçümü, 1920×1080 | Eski | Önerilen |\n|---|---|---|\n| FPS / p95 / max frame time | Alınamadı | Alınamadı |\n| Ekranda düşman / mermi | Alınamadı | Alınamadı |')
add('\nHam kanıt: [gamescope_baseline.log](runs/environment/gamescope_baseline.log), [gamescope_candidate.log](runs/environment/gamescope_candidate.log), [host.json](runs/environment/host.json). GPU erişimi olan aynı makinede yeniden ölçüm için [render_pair.sh](runs/harness/render_pair.sh) hazır.\n')
perf_file=RUNS/'performance/summary.json'
if perf_file.exists():
    perf=json.loads(perf_file.read_text())
    add('**Yalnız headless/CPU referansı:** sandbox işleri bittikten sonra seri, üç eski/yeni çift; aynı 14 G5 kule ve iç içe aşılı stok `stress_probe.gd`, 4 sn ısınma + 10 sn ölçüm, ×3 hız, büyük dünya, dalga 14. Bunlar standart Godot çalıştırması ve dummy renderer sonuçlarıdır; dışa aktarılmış release oyun build’i değildir; GPU maliyetini ve render FPS’ini temsil etmez. Kare süreleri değişmemiş stok probdan alındı; nüfus/mermi/frustum sayıları ayrıca her varyant için bir gözlemci tekrarında kaydedildi. Bu sayım kare süresi ölçümüne yük eklemez.\n')
    add('| Headless (kare süreleri: 3 tekrar medyanı; telemetri: ayrı tekrar) | Eski | Önerilen |\n|---|---:|---:|')
    for key,label in [('fps','İşlem karesi/sn (render FPS değil)'),('frame_ms_avg','Ortalama kare (ms)'),('frame_ms_p95','p95 kare (ms)'),('frame_ms_max','Maksimum kare (ms; tekrar maksimumlarının medyanı)'),('frame_ms_max_worst','Bütün tekrarlardaki en yüksek kare (ms)'),('process_ms','Process monitörü (ms)'),('enemies_max','Sahnedeki düşman tepe sayısı'),('projectiles_movers_peak','Mermi/blob/shard/meteor tepe sayısı'),('enemies_avg','Ayrı telemetri tekrarında ortalama canlı düşman'),('projectiles_movers_avg','Ayrı telemetri tekrarında ortalama hareketli')]:
        add(f'| {label} | {perf["baseline"][key]:.2f} | {perf["candidate"][key]:.2f} |')
    add('\nMermi ve ortalama nüfus sayıları ayrı tek telemetri tekrarındandır. Kamera frustum sorguları iki headless koşulda da 0 verdi; bundan ekranda görünen düşman/mermi sayısı çıkarılamaz. Ayrı telemetri sonunda eski dalga `fighting`, yeni dalga `spawning` durumundaydı; ikisi de dalga 14 ve kale 20 HP idi. Sabit zaman penceresi aynı dalganın farklı geliş evrelerini kapsıyor. Ekran doluluğu veya iki kat görsel olay kanıtlanmadı. `enemies_max` gerçek örnekleme tepesidir; stok probun yanıltıcı isimli `enemies_peak` alanı örnekleme sonundaki sayıdır. Bütün stok tekrarlar yaklaşık 144,9 kare/sn platosunda kaldı; bu sonuç gerçek CPU kapasitesini veya GPU performansını göstermiyor. Tek tek tekrarların FPS/p95/max ve nüfusları `runs/performance/*.json` içinde; uç maksimumlar ve her tekrarın son dalga/kale durumu da oradadır.\n')

add('## Riskler ve kabul sınırı\n')
add('- Denge ortalamada yaklaştı; bütün kurulumlarda aynı değil. 3/8/13/20 ve seed 3 dışı haritalar/yerleşimler, karma kule orduları, diğer rünler ve donör dereceleri ayrıca ölçülmedi.\n- Mutlak kaçış/kale baskısı korunmadı. Aynı kaçış oranı daha çok kaçan düşman demektir; boss kaçışı iki kale HP’si götürür. Sandbox kaleyi ölümsüz tuttuğundan gerçek oyunda hangi dalgada kaybedileceği doğrulanmadı.\n- Daha çok öldürme, mevcut sabit öldürme ödülleriyle daha çok mana/taş getirir. Ekonomi ve gerçek satın alma ilerleyişi dengelenmedi.\n- Poison/blood G1 tavanı da 1 → 2 oldu; G1 oynanışı bu benchmark’ta kapsanmadı. Blood rupture, ice death-shard, bazı summon/mini-summon ve G5 alt olayları global hit ile aynı şekilde ölçeklenmeyebilir; yalnız bu benchmark’ın toplam sonucu doğrulandı.\n- Paketler değiştirilmedi; kalabalık artışının bir kısmı daha uzun dalgadan gelir. Aynı anda daha sıkı paketler istenirse ayrı bir dalga zamanlaması deneyi gerekir.\n- Simülasyon hızı ×3 ve 0,05 sn adımlar zamanlayıcıları kuantize eder; ×1 hız/gerçek görüntü altında eşitlik ve görsel okunabilirlik kanıtlanmadı.\n- Headless çıkışlarında mevcut dummy renderer kaynak/ObjectDB sızıntı uyarıları görüldü; oyun kodu değiştirilmedi. Çalışma sırasındaki script/parse hataları ile bu kapanış uyarıları ayrı denetlendi. GPU frame bütçesi açık kabul eksiğidir.\n')
add('## Dosyalar ve yeniden üretim\n')
add('`repo/` değiştirilmedi, commit yapılmadı. Başlangıç hash listesi [source_manifest.json](runs/source_manifest.json); kaynak/kopya doğrulaması [validation/checks.json](runs/validation/checks.json). Candidate kopyasında kaynak manifestine göre yalnız `data/rune_mechanics_v1.json` değişti. Her deney girdisi, çıktısı, tam komutu, dönüş kodu ve logu aynı `runs/waves/<aday>/` veya `runs/stream/<aday>/` klasöründe.\n')
add('```bash\npython3 runs/harness/bench.py\npython3 runs/harness/search.py\npython3 runs/harness/compensate.py\npython3 runs/harness/ice_tune.py\npython3 runs/harness/complete_comp.py\npython3 runs/harness/repair_incomplete.py\npython3 runs/harness/isolate.py\npython3 runs/harness/validate.py\npython3 runs/harness/analyze.py\npython3 runs/harness/make_report.py\n```')
add('\nTamamlanmış çıktılar yeniden çalıştırılmadan kullanılır. [common_stage_summary.json](runs/common_stage_summary.json) eşit 64 koşul karşılaştırması; [summary.json](runs/summary.json) her adayın mevcut bütün tamamlanmış koşullarıdır. Genel çalıştırma günlükleri `runs/*.log` altındadır. Son tutarlılık denetimi: [audit.json](runs/audit.json); 22 adayda 1.984 tamamlanmış dalga, sıfır sayaç/DPS/hash/çalışma hatası. Adayların tam veri kayıtları: [experiment_profiles.json](runs/experiment_profiles.json).\n')
(ROOT/'REPORT.md').write_text('\n'.join(lines)+'\n')
print('REPORT.md written;',len(raw),'paired rows;',len(CM),'complete common-set profiles')
